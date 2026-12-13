defmodule FtDexParser.Template.Compiler do
  @moduledoc false

  # Compiles a declarative `@template` list into a linear chain of private
  # binary-matching tail-call functions that construct the target struct in a
  # single literal allocation—zero intermediate `%Field{}` structs, zero
  # `Map.put` flatmap growth, zero `Kernel.struct!/2`, and zero exponential AST
  # duplication on optional fields.

  alias FtDexParser.Cursor

  @doc """
  Generates a private `fun_name(header, bin, line)` matcher from `template`.

  Returns `{:ok, %__MODULE__{...}, rest, next_line}` or `:error`.

  ## Options

    * `:blocks` - map of `attr => {:struct, Mod} | {:unwrap, item_attr}` to
      transform each repeating-block occurrence inline.
    * `:exclusive` - `{group_a_attrs, group_b_attrs}` enforcing that fields from
      both groups cannot appear together (even when present as empty tags).
  """
  defmacro defbody(fun_name, template_ast, opts \\ []) do
    quote do
      Code.eval_quoted(
        FtDexParser.Template.Compiler.__build__(
          __MODULE__,
          unquote(fun_name),
          unquote(template_ast),
          unquote(opts)
        ),
        [],
        __ENV__
      )
    end
  end

  @doc false
  defmacro __before_compile__(env) do
    specs =
      env.module
      |> Module.get_attribute(:__ft_dex_encode_specs__, [])
      |> Enum.reverse()

    struct_map = Module.get_attribute(env.module, :struct)

    spec_clauses =
      for {ver, spec} <- specs do
        pat = if ver == :any, do: quote(do: _version), else: ver

        quote do
          def __encode_spec__(unquote(pat)), do: unquote(Macro.escape(spec))
        end
      end

    plan_clauses =
      for {ver, {template, blocks_cfg, exclusive}} <- specs do
        pat = if ver == :any, do: quote(do: _version), else: ver
        plan = build_encode_plan(struct_map, template, blocks_cfg, exclusive)

        quote do
          def __encode_plan__(unquote(pat)), do: unquote(Macro.escape(plan))
        end
      end

    quote do
      @doc false
      unquote_splicing(spec_clauses)

      @doc false
      unquote_splicing(plan_clauses)
    end
  end

  @doc false
  def __build__(struct_mod, fun_name, template, opts_val) do
    blocks_cfg = Keyword.get(opts_val, :blocks, %{})
    exclusive = Keyword.get(opts_val, :exclusive)
    register_encode_spec(struct_mod, fun_name, template, blocks_cfg, exclusive)

    tracked_attrs =
      case exclusive do
        {a, b} -> MapSet.new(a ++ b)
        nil -> MapSet.new()
      end

    block_defs =
      for {:block, attr, min_count, item_template} <- template do
        loop_fun = :"__#{fun_name}_block_#{attr}__"
        item_cfg = Map.fetch!(blocks_cfg, attr)
        build_block_loop(loop_fun, min_count, item_template, item_cfg)
      end

    header_var = Macro.var(:header, __MODULE__)
    bin_var = Macro.var(:bin, __MODULE__)
    line_var = Macro.var(:line, __MODULE__)

    final_expr =
      fn acc_vars ->
        field_bindings =
          for entry <- template do
            attr = entry_attr(entry)
            {attr, Map.fetch!(acc_vars, {:val, attr})}
          end

        struct_expr =
          {:%, [], [struct_mod, {:%{}, [], [{:header, header_var} | field_bindings]}]}

        case exclusive do
          nil ->
            quote do
              {:ok, unquote(struct_expr), unquote(bin_var), unquote(line_var)}
            end

          {group_a, group_b} ->
            cond_a = presence_or_expr(group_a, acc_vars)
            cond_b = presence_or_expr(group_b, acc_vars)

            quote do
              if unquote(cond_a) and unquote(cond_b) do
                :error
              else
                {:ok, unquote(struct_expr), unquote(bin_var), unquote(line_var)}
              end
            end
        end
      end

    step_defs =
      build_step_chain(
        fun_name,
        template,
        [header_var],
        tracked_attrs,
        bin_var,
        line_var,
        final_expr
      )

    entry_call =
      if template == [] do
        struct_expr = {:%, [], [struct_mod, {:%{}, [], [{:header, header_var}]}]}

        quote do
          defp unquote(fun_name)(unquote(header_var), unquote(bin_var), unquote(line_var)) do
            {:ok, unquote(struct_expr), unquote(bin_var), unquote(line_var)}
          end
        end
      else
        first_step = step_name(fun_name, 0)

        quote do
          defp unquote(fun_name)(unquote(header_var), unquote(bin_var), unquote(line_var)) do
            unquote(first_step)(unquote(bin_var), unquote(line_var), unquote(header_var))
          end
        end
      end

    quote do
      unquote(entry_call)
      unquote_splicing(step_defs)
      unquote_splicing(block_defs)
    end
  end

  defp build_block_loop(loop_fun, min_count, item_template, item_cfg) do
    bin_var = Macro.var(:bin, __MODULE__)
    line_var = Macro.var(:line, __MODULE__)
    acc_var = Macro.var(:acc, __MODULE__)
    count_var = Macro.var(:count, __MODULE__)
    start_line_var = Macro.var(:start_line, __MODULE__)

    all_optional? =
      Enum.all?(item_template, fn {_key, _attr, presence, _type} ->
        presence in [:optional, :optional_nullable]
      end)

    fixed_vars =
      if all_optional? do
        [acc_var, count_var, start_line_var]
      else
        [acc_var, count_var]
      end

    final_expr = fn acc_vars ->
      item_expr =
        case item_cfg do
          {:struct, mod} ->
            bindings =
              for {_key, attr, _presence, _type} <- item_template do
                {attr, Map.fetch!(acc_vars, {:val, attr})}
              end

            {:%, [], [mod, {:%{}, [], bindings}]}

          {:unwrap, attr} ->
            Map.fetch!(acc_vars, {:val, attr})
        end

      recurse_expr =
        quote do
          unquote(loop_fun)(
            unquote(bin_var),
            unquote(line_var),
            [unquote(item_expr) | unquote(acc_var)],
            unquote(count_var) + 1
          )
        end

      if all_optional? do
        quote do
          if unquote(line_var) == unquote(start_line_var) do
            :error
          else
            unquote(recurse_expr)
          end
        end
      else
        recurse_expr
      end
    end

    step_defs =
      build_step_chain(
        loop_fun,
        item_template,
        fixed_vars,
        MapSet.new(),
        bin_var,
        line_var,
        final_expr
      )

    first_step = step_name(loop_fun, 0)

    count_guard =
      if min_count == 0 do
        quote(do: declared == unquote(count_var))
      else
        quote(do: declared == unquote(count_var) and unquote(count_var) >= unquote(min_count))
      end

    start_args =
      if all_optional? do
        [bin_var, line_var, acc_var, count_var, line_var]
      else
        [bin_var, line_var, acc_var, count_var]
      end

    quote do
      defp unquote(loop_fun)(
             <<":18A:", after_tag::binary>>,
             unquote(line_var),
             unquote(acc_var),
             unquote(count_var)
           ) do
        case Cursor.max_n(after_tag, 2) do
          {:ok, declared, rest} when unquote(count_guard) ->
            {:ok, :lists.reverse(unquote(acc_var)), rest, unquote(line_var) + 1}

          _ ->
            :error
        end
      end

      defp unquote(loop_fun)(
             unquote(bin_var),
             unquote(line_var),
             unquote(acc_var),
             unquote(count_var)
           ) do
        unquote(first_step)(unquote_splicing(start_args))
      end

      unquote_splicing(step_defs)
    end
  end

  defp build_step_chain(_base_name, [], _fixed_vars, _tracked, _bin_var, _line_var, _final_expr) do
    []
  end

  defp build_step_chain(base_name, entries, fixed_vars, tracked, bin_var, line_var, final_expr) do
    total = length(entries)

    {defs, _carry_list, _carry_map} =
      entries
      |> Enum.with_index()
      |> Enum.reduce({[], [], %{}}, fn {entry, idx}, {defs_acc, prev_vars, prev_map} ->
        cur_fun = step_name(base_name, idx)
        attr = entry_attr(entry)
        val_var = Macro.var(:"v_#{attr}", __MODULE__)
        tracked? = MapSet.member?(tracked, attr)
        p_var = Macro.var(:"p_#{attr}", __MODULE__)

        new_vars =
          if tracked? do
            prev_vars ++ [val_var, p_var]
          else
            prev_vars ++ [val_var]
          end

        new_map =
          prev_map
          |> Map.put({:val, attr}, val_var)
          |> then(fn m -> if tracked?, do: Map.put(m, {:present, attr}, p_var), else: m end)

        next_call = fn next_bin, next_line, next_val, next_present ->
          if idx + 1 == total do
            bound_map =
              prev_map
              |> Map.put({:val, attr}, next_val)
              |> then(fn m ->
                if tracked?, do: Map.put(m, {:present, attr}, next_present), else: m
              end)

            quote do
              unquote(bin_var) = unquote(next_bin)
              unquote(line_var) = unquote(next_line)
              unquote(final_expr.(bound_map))
            end
          else
            nxt_fun = step_name(base_name, idx + 1)

            tail_args =
              if tracked? do
                prev_vars ++ [next_val, next_present]
              else
                prev_vars ++ [next_val]
              end

            quote do
              unquote(nxt_fun)(
                unquote(next_bin),
                unquote(next_line),
                unquote_splicing(fixed_vars),
                unquote_splicing(tail_args)
              )
            end
          end
        end

        step_def =
          build_step_def(
            cur_fun,
            base_name,
            entry,
            fixed_vars,
            prev_vars,
            bin_var,
            line_var,
            next_call
          )

        {[step_def | defs_acc], new_vars, new_map}
      end)

    Enum.reverse(defs)
  end

  defp build_step_def(
         cur_fun,
         base_name,
         {:block, attr, _min_count, _item_template},
         fixed_vars,
         prev_vars,
         bin_var,
         line_var,
         next_call
       ) do
    loop_fun = :"__#{base_name}_block_#{attr}__"
    val_var = Macro.var(:items, __MODULE__)
    rest_var = Macro.var(:rest, __MODULE__)
    next_line_var = Macro.var(:next_line, __MODULE__)

    quote do
      defp unquote(cur_fun)(
             unquote(bin_var),
             unquote(line_var),
             unquote_splicing(fixed_vars),
             unquote_splicing(prev_vars)
           ) do
        case unquote(loop_fun)(unquote(bin_var), unquote(line_var), [], 0) do
          {:ok, unquote(val_var), unquote(rest_var), unquote(next_line_var)} ->
            unquote(next_call.(rest_var, next_line_var, val_var, true))

          :error ->
            :error
        end
      end
    end
  end

  defp build_step_def(
         cur_fun,
         _base_name,
         {key, _attr, :required, type_spec},
         fixed_vars,
         prev_vars,
         bin_var,
         line_var,
         next_call
       ) do
    prefix = format_prefix(key)
    after_var = Macro.var(:after_tag, __MODULE__)
    val_var = Macro.var(:val, __MODULE__)
    rest_var = Macro.var(:rest, __MODULE__)
    scan_call = scan_expr(type_spec, after_var)

    quote do
      defp unquote(cur_fun)(
             <<unquote(prefix), unquote(after_var)::binary>>,
             unquote(line_var),
             unquote_splicing(fixed_vars),
             unquote_splicing(prev_vars)
           ) do
        case unquote(scan_call) do
          {:ok, unquote(val_var), unquote(rest_var)} ->
            unquote(next_call.(rest_var, quote(do: unquote(line_var) + 1), val_var, true))

          :error ->
            :error
        end
      end

      defp unquote(cur_fun)(
             unquote(underscore_var(bin_var)),
             _line,
             unquote_splicing(underscore_list(fixed_vars)),
             unquote_splicing(underscore_list(prev_vars))
           ) do
        :error
      end
    end
  end

  defp build_step_def(
         cur_fun,
         _base_name,
         {key, _attr, :required_nullable, type_spec},
         fixed_vars,
         prev_vars,
         bin_var,
         line_var,
         next_call
       ) do
    prefix = format_prefix(key)
    after_var = Macro.var(:after_tag, __MODULE__)
    val_var = Macro.var(:val, __MODULE__)
    rest_var = Macro.var(:rest, __MODULE__)
    scan_call = scan_expr(type_spec, after_var)

    quote do
      defp unquote(cur_fun)(
             <<unquote(prefix), "\r\n", unquote(rest_var)::binary>>,
             unquote(line_var),
             unquote_splicing(fixed_vars),
             unquote_splicing(prev_vars)
           ) do
        unquote(next_call.(rest_var, quote(do: unquote(line_var) + 1), nil, true))
      end

      defp unquote(cur_fun)(
             <<unquote(prefix), unquote(after_var)::binary>>,
             unquote(line_var),
             unquote_splicing(fixed_vars),
             unquote_splicing(prev_vars)
           ) do
        case unquote(scan_call) do
          {:ok, unquote(val_var), unquote(rest_var)} ->
            unquote(next_call.(rest_var, quote(do: unquote(line_var) + 1), val_var, true))

          :error ->
            :error
        end
      end

      defp unquote(cur_fun)(
             unquote(underscore_var(bin_var)),
             _line,
             unquote_splicing(underscore_list(fixed_vars)),
             unquote_splicing(underscore_list(prev_vars))
           ) do
        :error
      end
    end
  end

  defp build_step_def(
         cur_fun,
         _base_name,
         {key, _attr, :optional, type_spec},
         fixed_vars,
         prev_vars,
         bin_var,
         line_var,
         next_call
       ) do
    prefix = format_prefix(key)
    after_var = Macro.var(:after_tag, __MODULE__)
    val_var = Macro.var(:val, __MODULE__)
    rest_var = Macro.var(:rest, __MODULE__)
    scan_call = scan_expr(type_spec, after_var)

    quote do
      defp unquote(cur_fun)(
             <<unquote(prefix), unquote(after_var)::binary>>,
             unquote(line_var),
             unquote_splicing(fixed_vars),
             unquote_splicing(prev_vars)
           ) do
        case unquote(scan_call) do
          {:ok, unquote(val_var), unquote(rest_var)} ->
            unquote(next_call.(rest_var, quote(do: unquote(line_var) + 1), val_var, true))

          :error ->
            :error
        end
      end

      defp unquote(cur_fun)(
             unquote(bin_var),
             unquote(line_var),
             unquote_splicing(fixed_vars),
             unquote_splicing(prev_vars)
           ) do
        unquote(next_call.(bin_var, line_var, nil, false))
      end
    end
  end

  defp build_step_def(
         cur_fun,
         _base_name,
         {key, _attr, :optional_nullable, type_spec},
         fixed_vars,
         prev_vars,
         bin_var,
         line_var,
         next_call
       ) do
    prefix = format_prefix(key)
    after_var = Macro.var(:after_tag, __MODULE__)
    val_var = Macro.var(:val, __MODULE__)
    rest_var = Macro.var(:rest, __MODULE__)
    scan_call = scan_expr(type_spec, after_var)

    quote do
      defp unquote(cur_fun)(
             <<unquote(prefix), "\r\n", unquote(rest_var)::binary>>,
             unquote(line_var),
             unquote_splicing(fixed_vars),
             unquote_splicing(prev_vars)
           ) do
        unquote(next_call.(rest_var, quote(do: unquote(line_var) + 1), nil, true))
      end

      defp unquote(cur_fun)(
             <<unquote(prefix), unquote(after_var)::binary>>,
             unquote(line_var),
             unquote_splicing(fixed_vars),
             unquote_splicing(prev_vars)
           ) do
        case unquote(scan_call) do
          {:ok, unquote(val_var), unquote(rest_var)} ->
            unquote(next_call.(rest_var, quote(do: unquote(line_var) + 1), val_var, true))

          :error ->
            :error
        end
      end

      defp unquote(cur_fun)(
             unquote(bin_var),
             unquote(line_var),
             unquote_splicing(fixed_vars),
             unquote_splicing(prev_vars)
           ) do
        unquote(next_call.(bin_var, line_var, nil, false))
      end
    end
  end

  defp step_name(base_name, idx), do: :"__#{base_name}_s#{idx}__"

  defp underscore_var(_var), do: {:_, [], __MODULE__}
  defp underscore_list(vars), do: Enum.map(vars, fn _ -> {:_, [], __MODULE__} end)

  defp scan_expr({:fixed_n, len}, var), do: quote(do: Cursor.fixed_n(unquote(var), unquote(len)))
  defp scan_expr({:max_n, max}, var), do: quote(do: Cursor.max_n(unquote(var), unquote(max)))
  defp scan_expr({:fixed_a, len}, var), do: quote(do: Cursor.fixed_a(unquote(var), unquote(len)))
  defp scan_expr({:max_a, max}, var), do: quote(do: Cursor.max_a(unquote(var), unquote(max)))

  defp scan_expr({:fixed_an, len}, var),
    do: quote(do: Cursor.fixed_an(unquote(var), unquote(len)))

  defp scan_expr({:max_an, max}, var), do: quote(do: Cursor.max_an(unquote(var), unquote(max)))
  defp scan_expr({:max_s, max}, var), do: quote(do: Cursor.max_s(unquote(var), unquote(max)))
  defp scan_expr({:max_x, max}, var), do: quote(do: Cursor.max_x(unquote(var), unquote(max)))

  defp scan_expr({:max_X, max}, var),
    do: quote(do: Cursor.max_upper_x(unquote(var), unquote(max)))

  defp scan_expr({:max_y, max}, var), do: quote(do: Cursor.max_y(unquote(var), unquote(max)))

  defp scan_expr({:max_Y, max}, var),
    do: quote(do: Cursor.max_upper_y(unquote(var), unquote(max)))

  defp scan_expr({:max_w, max}, var), do: quote(do: Cursor.max_w(unquote(var), unquote(max)))

  defp scan_expr({:max_W, max}, var),
    do: quote(do: Cursor.max_upper_w(unquote(var), unquote(max)))

  defp scan_expr({:max_q, max}, var),
    do: quote(do: Cursor.max_lower_q(unquote(var), unquote(max)))

  defp scan_expr({:max_Q, max}, var), do: quote(do: Cursor.max_q(unquote(var), unquote(max)))
  defp scan_expr({:decimal, max}, var), do: quote(do: Cursor.decimal(unquote(var), unquote(max)))

  defp scan_expr({:fixed_decimal, max_int, max_frac}, var),
    do: quote(do: Cursor.fixed_decimal(unquote(var), unquote(max_int), unquote(max_frac)))

  defp scan_expr({:signed_fixed_decimal, max_int, max_frac}, var),
    do: quote(do: Cursor.signed_fixed_decimal(unquote(var), unquote(max_int), unquote(max_frac)))

  defp scan_expr(:flag, var), do: quote(do: Cursor.flag(unquote(var)))
  defp scan_expr(:date, var), do: quote(do: Cursor.date(unquote(var)))
  defp scan_expr(:time, var), do: quote(do: Cursor.time(unquote(var)))
  defp scan_expr(:timestamp, var), do: quote(do: Cursor.timestamp(unquote(var)))
  defp scan_expr(:isin, var), do: quote(do: Cursor.isin(unquote(var)))
  defp scan_expr(:bic, var), do: quote(do: Cursor.bic(unquote(var)))
  defp scan_expr(:signed_amount, var), do: quote(do: Cursor.signed_amount(unquote(var)))
  defp scan_expr(:unsigned_amount, var), do: quote(do: Cursor.unsigned_amount(unquote(var)))
  defp scan_expr(:signed_quantity, var), do: quote(do: Cursor.signed_quantity(unquote(var)))
  defp scan_expr(:response_split, var), do: quote(do: Cursor.response_split(unquote(var)))
  defp scan_expr(:sequence_number, var), do: quote(do: Cursor.sequence_number(unquote(var)))

  defp scan_expr({:enum, base_spec, valid_map}, var) do
    inner = scan_expr(base_spec, var)
    allowed_keys = valid_map |> Map.keys() |> Enum.sort()

    quote do
      case unquote(inner) do
        {:ok, code, rest} when code in unquote(allowed_keys) -> {:ok, code, rest}
        _ -> :error
      end
    end
  end

  defp format_prefix({"79", cw}), do: ":79:/#{cw}/"
  defp format_prefix({tag, nil}), do: ":#{tag}:"

  defp entry_attr({:block, attr, _, _}), do: attr
  defp entry_attr({_, attr, _, _}), do: attr

  defp presence_or_expr([single], acc_vars), do: Map.fetch!(acc_vars, {:present, single})

  defp presence_or_expr([first | rest], acc_vars) do
    quote do
      unquote(Map.fetch!(acc_vars, {:present, first})) or
        unquote(presence_or_expr(rest, acc_vars))
    end
  end

  defp build_encode_plan(struct_map, template, blocks_cfg, exclusive) do
    struct_check = build_struct_check(struct_map, template, [:__struct__, :header])

    entries =
      Enum.map(template, fn
        {:block, attr, min_count, item_template} ->
          item_cfg = Map.fetch!(blocks_cfg, attr)

          compiled_items =
            Enum.map(item_template, fn {key, iattr, pres, spec} ->
              {format_prefix(key), iattr, pres, spec}
            end)

          all_optional? =
            Enum.all?(item_template, fn {_, _, pres, _} ->
              pres in [:optional, :optional_nullable]
            end)

          block_struct_check =
            case item_cfg do
              {:struct, smod} ->
                smap =
                  case Code.ensure_compiled(smod) do
                    {:module, ^smod} ->
                      if function_exported?(smod, :__struct__, 0),
                        do: smod.__struct__(),
                        else: nil

                    _ ->
                      nil
                  end

                build_struct_check(smap, item_template, [:__struct__])

              {:unwrap, _} ->
                nil
            end

          {:block, attr, min_count, item_cfg, block_struct_check, all_optional?, compiled_items}

        {key, attr, presence, spec} ->
          {:field, format_prefix(key), attr, presence, spec}
      end)

    exclusive_check =
      case exclusive do
        nil ->
          nil

        {group_a, group_b} ->
          labels =
            Map.new(group_b, fn b ->
              label =
                Enum.find_value(template, ":79:/IDPS/", fn
                  {key, ^b, _, _} -> format_prefix(key)
                  _ -> nil
                end)

              {b, label}
            end)

          {group_a, group_b, labels}
      end

    {entries, struct_check, exclusive_check}
  end

  defp build_struct_check(struct_map, template, ignored_keys) do
    template_attrs = MapSet.new(template, &entry_attr/1)
    allowed_map = Map.new(ignored_keys ++ MapSet.to_list(template_attrs), &{&1, true})

    case struct_map do
      map when is_map(map) ->
        omitted =
          map
          |> Map.keys()
          |> Enum.reject(&(&1 in ignored_keys or MapSet.member?(template_attrs, &1)))
          |> Enum.sort()

        {map_size(map), omitted, allowed_map}

      nil ->
        {:dynamic, allowed_map}
    end
  end

  defp register_encode_spec(mod, fun_name, template, blocks_cfg, exclusive) do
    unless Module.has_attribute?(mod, :__ft_dex_encode_specs__) do
      Module.register_attribute(mod, :__ft_dex_encode_specs__, accumulate: true)
      Module.put_attribute(mod, :before_compile, __MODULE__)
    end

    spec = {template, blocks_cfg, exclusive}
    Module.put_attribute(mod, :__ft_dex_encode_specs__, {encode_spec_version(fun_name), spec})
  end

  defp encode_spec_version(:parse_body), do: :any

  defp encode_spec_version(fun_name) do
    "parse_body_v" <> ver = Atom.to_string(fun_name)
    String.to_integer(ver)
  end
end
