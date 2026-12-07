defmodule FtDexParser.Template do
  @moduledoc """
  Sequential field-template matcher for CREST FT DEX headers and sub-messages.

  Enforces Section 3.4.1 and Section 4.3.1 rules:
    * fields must appear in exact template order
    * mandatory fields (`:required`, `:required_nullable`) must be present
    * tags without data are accepted only for `:required_nullable` (`Y/N`) and
      `:optional_nullable` (`O/P`)
    * repeating blocks (`{:block, attr, min_count, item_template}`) are
      terminated by a mandatory `:18A:` (`BLOCK COUNT`, `2n`) whose value must
      match the number of parsed occurrences
    * duplicate and unspecified fields are rejected

  Happy-path matching performs no `MapSet` allocations; key sets used to
  distinguish `:duplicate_field`, `:out_of_order_field`,
  `:missing_mandatory_field`, and `:unexpected_field` are derived lazily only
  when a mismatch occurs.
  """

  alias FtDexParser.{Error, Field, Types}

  @type presence :: :required | :required_nullable | :optional | :optional_nullable
  @type field_entry :: {Field.field_key(), atom(), presence(), Types.spec()}
  @type block_entry :: {:block, atom(), non_neg_integer(), [field_entry()]}
  @type entry :: field_entry() | block_entry()

  @block_count_key {"18A", nil}

  @doc """
  Parses an entire list of fields against `template`, ensuring no trailing fields remain.
  """
  @spec parse([Field.t()], [entry()], keyword()) :: {:ok, map()} | {:error, Error.t()}
  def parse(fields, template, opts \\ []) do
    item_number = Keyword.get(opts, :item_number)
    fallback_line = Keyword.get(opts, :fallback_line)

    do_parse(fields, template, template, %{}, item_number, fallback_line)
  end

  @doc """
  Parses the leading fields matching `template` and returns `{:ok, values, rest_fields}`.

  Used for headers (`FtDexParser.CrestHeader`) that immediately precede a sub-message body.
  """
  @spec parse_prefix([Field.t()], [field_entry()], keyword()) ::
          {:ok, map(), [Field.t()]} | {:error, Error.t()}
  def parse_prefix(fields, template, opts \\ []) do
    item_number = Keyword.get(opts, :item_number)

    fallback_line =
      case fields do
        [%Field{line: line} | _] -> line
        [] -> Keyword.get(opts, :fallback_line)
      end

    do_parse_prefix(fields, template, %{}, item_number, fallback_line)
  end

  # --- Main sequential template pass (zero MapSet allocations on valid input) ---

  defp do_parse([], [], _full_template, acc, _item_number, _last_line) do
    {:ok, acc}
  end

  defp do_parse(
         [],
         [{:block, _attr, _min_count, _item_template} | _],
         _full_template,
         _acc,
         item_number,
         last_line
       ) do
    {:error,
     Error.new(
       :missing_mandatory_field,
       "missing mandatory block count :18A:",
       line: last_line,
       field: ":18A:",
       item_number: item_number
     )}
  end

  defp do_parse(
         [],
         [{key, _attr, presence, _type} | rest_specs],
         full_template,
         acc,
         item_number,
         last_line
       ) do
    if optional?(presence) do
      do_parse([], rest_specs, full_template, acc, item_number, last_line)
    else
      {:error,
       Error.new(
         :missing_mandatory_field,
         "missing mandatory field #{Field.format_key(key)}",
         line: last_line,
         field: Field.format_key(key),
         item_number: item_number
       )}
    end
  end

  defp do_parse([field | _], [], full_template, acc, item_number, _last_line) do
    {:error, classify_template_mismatch(field, nil, full_template, [], acc, item_number)}
  end

  defp do_parse(
         fields,
         [{:block, attr, min_count, item_template} | rest_specs] = remaining_specs,
         full_template,
         acc,
         item_number,
         last_line
       ) do
    with {:ok, items, rest_fields, new_last_line} <-
           parse_block(
             fields,
             attr,
             min_count,
             item_template,
             rest_specs,
             full_template,
             remaining_specs,
             acc,
             item_number,
             last_line
           ) do
      do_parse(
        rest_fields,
        rest_specs,
        full_template,
        Map.put(acc, attr, items),
        item_number,
        new_last_line
      )
    end
  end

  defp do_parse(
         [%Field{tag: tag, codeword: cw, line: line} = field | rest_fields],
         [{{tag, cw}, attr, presence, type_spec} | rest_specs],
         full_template,
         acc,
         item_number,
         _last_line
       ) do
    with {:ok, value} <- decode_field(field, presence, type_spec, item_number) do
      do_parse(
        rest_fields,
        rest_specs,
        full_template,
        Map.put(acc, attr, value),
        item_number,
        line
      )
    end
  end

  defp do_parse(
         [field | _] = fields,
         [{spec_key, _attr, presence, _type_spec} | rest_specs] = remaining_specs,
         full_template,
         acc,
         item_number,
         last_line
       ) do
    if optional?(presence) do
      do_parse(fields, rest_specs, full_template, acc, item_number, last_line)
    else
      {:error,
       classify_template_mismatch(
         field,
         spec_key,
         full_template,
         remaining_specs,
         acc,
         item_number
       )}
    end
  end

  # --- Repeating blocks terminated by :18A: ---

  defp parse_block(
         fields,
         attr,
         min_count,
         item_template,
         rest_specs,
         full_template,
         remaining_specs,
         outer_acc,
         item_number,
         last_line
       ) do
    {first_key, _attr, first_presence, _type} = hd(item_template)
    first_required? = not optional?(first_presence)

    do_parse_block(
      fields,
      attr,
      min_count,
      item_template,
      first_key,
      first_required?,
      rest_specs,
      full_template,
      remaining_specs,
      outer_acc,
      nil,
      [],
      0,
      item_number,
      last_line
    )
  end

  defp do_parse_block(
         [],
         _attr,
         _min_count,
         _item_template,
         _first_key,
         _first_required?,
         _rest_specs,
         _full_template,
         _remaining_specs,
         _outer_acc,
         _prev_item,
         _items,
         _count,
         item_number,
         last_line
       ) do
    {:error,
     Error.new(
       :missing_mandatory_field,
       "missing mandatory block count :18A:",
       line: last_line,
       field: ":18A:",
       item_number: item_number
     )}
  end

  defp do_parse_block(
         [%Field{tag: "18A", codeword: nil, line: line} = count_field | rest_fields],
         attr,
         min_count,
         _item_template,
         _first_key,
         _first_required?,
         _rest_specs,
         _full_template,
         _remaining_specs,
         _outer_acc,
         _prev_item,
         items,
         count,
         item_number,
         _last_line
       ) do
    with {:ok, declared} <- decode_field(count_field, :required, {:max_n, 2}, item_number) do
      cond do
        declared != count ->
          {:error,
           Error.new(
             :block_count_mismatch,
             "block #{attr} count :18A: is #{declared}, but found #{count} occurrence(s)",
             line: line,
             field: ":18A:",
             item_number: item_number
           )}

        count < min_count ->
          {:error,
           Error.new(
             :missing_mandatory_block,
             "block #{attr} requires at least #{min_count} occurrence(s), got #{count}",
             line: line,
             field: ":18A:",
             item_number: item_number
           )}

        true ->
          {:ok, Enum.reverse(items), rest_fields, line}
      end
    end
  end

  # Fast path: incoming field starts a new occurrence with the block's first key.
  defp do_parse_block(
         [%Field{tag: f_tag, codeword: f_cw} | _] = fields,
         attr,
         min_count,
         item_template,
         {f_tag, f_cw} = first_key,
         first_required?,
         rest_specs,
         full_template,
         remaining_specs,
         outer_acc,
         _prev_item,
         items,
         count,
         item_number,
         last_line
       ) do
    with {:ok, item, rest_fields, new_last_line} <-
           parse_block_item(
             fields,
             item_template,
             item_template,
             first_key,
             %{},
             item_number,
             last_line
           ) do
      do_parse_block(
        rest_fields,
        attr,
        min_count,
        item_template,
        first_key,
        first_required?,
        rest_specs,
        full_template,
        remaining_specs,
        outer_acc,
        item,
        [item | items],
        count + 1,
        item_number,
        new_last_line
      )
    end
  end

  # When the block's first field is required and didn't match, classify the error lazily.
  defp do_parse_block(
         [next_field | _],
         attr,
         _min_count,
         item_template,
         first_key,
         true,
         rest_specs,
         full_template,
         remaining_specs,
         outer_acc,
         prev_item,
         _items,
         _count,
         item_number,
         _last_line
       ) do
    {:error,
     classify_block_boundary_mismatch(
       next_field,
       attr,
       item_template,
       first_key,
       rest_specs,
       full_template,
       remaining_specs,
       outer_acc,
       prev_item,
       item_number
     )}
  end

  # General path for blocks whose first template field is optional.
  defp do_parse_block(
         [next_field | _] = fields,
         attr,
         min_count,
         item_template,
         first_key,
         false,
         rest_specs,
         full_template,
         remaining_specs,
         outer_acc,
         prev_item,
         items,
         count,
         item_number,
         last_line
       ) do
    case check_block_boundary_error(
           next_field,
           attr,
           item_template,
           first_key,
           false,
           rest_specs,
           full_template,
           remaining_specs,
           outer_acc,
           prev_item,
           item_number
         ) do
      {:error, _} = err ->
        err

      :ok ->
        with {:ok, item, rest_fields, new_last_line} <-
               parse_block_item(
                 fields,
                 item_template,
                 item_template,
                 first_key,
                 %{},
                 item_number,
                 last_line
               ) do
          if rest_fields == fields do
            label = Field.format_key(next_field)

            {:error,
             Error.new(
               :unexpected_field,
               "unexpected field #{label} in repeating block #{attr}",
               line: next_field.line,
               field: label,
               item_number: item_number
             )}
          else
            do_parse_block(
              rest_fields,
              attr,
              min_count,
              item_template,
              first_key,
              false,
              rest_specs,
              full_template,
              remaining_specs,
              outer_acc,
              item,
              [item | items],
              count + 1,
              item_number,
              new_last_line
            )
          end
        end
    end
  end

  defp parse_block_item(fields, [], _item_template, _first_key, acc, _item_number, last_line) do
    {:ok, acc, fields, last_line}
  end

  defp parse_block_item(
         [],
         [{key, _attr, presence, _type} | rest_specs],
         item_template,
         first_key,
         acc,
         item_number,
         last_line
       ) do
    if optional?(presence) do
      parse_block_item([], rest_specs, item_template, first_key, acc, item_number, last_line)
    else
      {:error,
       Error.new(
         :missing_mandatory_field,
         "missing mandatory field #{Field.format_key(key)}",
         line: last_line,
         field: Field.format_key(key),
         item_number: item_number
       )}
    end
  end

  defp parse_block_item(
         [%Field{tag: tag, codeword: cw, line: line} = field | rest_fields],
         [{{tag, cw}, attr, presence, type_spec} | rest_specs],
         item_template,
         first_key,
         acc,
         item_number,
         _last_line
       ) do
    with {:ok, value} <- decode_field(field, presence, type_spec, item_number) do
      parse_block_item(
        rest_fields,
        rest_specs,
        item_template,
        first_key,
        Map.put(acc, attr, value),
        item_number,
        line
      )
    end
  end

  defp parse_block_item(
         [field | _] = fields,
         [{spec_key, _attr, presence, _type_spec} | rest_specs] = remaining_specs,
         item_template,
         first_key,
         acc,
         item_number,
         last_line
       ) do
    if optional?(presence) do
      parse_block_item(fields, rest_specs, item_template, first_key, acc, item_number, last_line)
    else
      key = Field.key(field)

      if key == @block_count_key or (key == first_key and map_size(acc) > 0) do
        expected_label = Field.format_key(spec_key)

        {:error,
         Error.new(
           :missing_mandatory_field,
           "missing mandatory field #{expected_label} before #{Field.format_key(field)}",
           line: field.line,
           field: expected_label,
           item_number: item_number
         )}
      else
        {:error,
         classify_template_mismatch(
           field,
           spec_key,
           item_template,
           remaining_specs,
           acc,
           item_number
         )}
      end
    end
  end

  # --- Header prefix pass ---

  defp do_parse_prefix(fields, [], acc, _item_number, _fallback_line) do
    {:ok, acc, fields}
  end

  defp do_parse_prefix([], [{key, _attr, presence, _type} | rest_specs], acc, item_number, line) do
    if optional?(presence) do
      do_parse_prefix([], rest_specs, acc, item_number, line)
    else
      {:error,
       Error.new(
         :missing_mandatory_field,
         "missing mandatory header field #{Field.format_key(key)}",
         line: line,
         field: Field.format_key(key),
         item_number: item_number
       )}
    end
  end

  defp do_parse_prefix(
         [%Field{tag: tag, codeword: cw, line: line} = field | rest_fields],
         [{{tag, cw}, attr, presence, type_spec} | rest_specs],
         acc,
         item_number,
         _line
       ) do
    with {:ok, value} <- decode_field(field, presence, type_spec, item_number) do
      next_item = if attr == :item_number, do: value, else: item_number
      do_parse_prefix(rest_fields, rest_specs, Map.put(acc, attr, value), next_item, line)
    end
  end

  defp do_parse_prefix(
         [field | _] = fields,
         [{spec_key, _attr, presence, _type_spec} | rest_specs],
         acc,
         item_number,
         _line
       ) do
    if optional?(presence) do
      do_parse_prefix(fields, rest_specs, acc, item_number, field.line)
    else
      {:error,
       Error.new(
         :missing_mandatory_field,
         "expected mandatory header field #{Field.format_key(spec_key)}, got #{Field.format_key(field)}",
         line: field.line,
         field: Field.format_key(spec_key),
         item_number: item_number
       )}
    end
  end

  # --- Field value decoding ---

  defp decode_field(%Field{value: ""} = field, presence, _type_spec, item_number) do
    if nullable?(presence) do
      {:ok, nil}
    else
      {:error,
       Error.new(
         :empty_field_value,
         "field #{Field.format_key(field)} requires a value",
         line: field.line,
         field: Field.format_key(field),
         item_number: item_number
       )}
    end
  end

  defp decode_field(%Field{value: raw} = field, _presence, type_spec, item_number) do
    case Types.parse(raw, type_spec) do
      {:ok, parsed} ->
        {:ok, parsed}

      {:error, reason} ->
        {:error,
         Error.new(
           :invalid_field_value,
           "invalid value for #{Field.format_key(field)}: #{reason}",
           line: field.line,
           field: Field.format_key(field),
           item_number: item_number
         )}
    end
  end

  # --- Cold error-classification helpers (only run on invalid messages) ---

  defp classify_template_mismatch(
         field,
         expected_key,
         full_template,
         remaining_specs,
         acc,
         item_number
       ) do
    {seen, skipped} = partition_prefix_keys(full_template, remaining_specs, acc)
    all_keys = collect_keys(full_template)
    classify_mismatch(field, expected_key, all_keys, seen, skipped, item_number)
  end

  defp classify_block_boundary_mismatch(
         next_field,
         attr,
         item_template,
         first_key,
         rest_specs,
         full_template,
         remaining_specs,
         outer_acc,
         prev_item,
         item_number
       ) do
    case check_block_boundary_error(
           next_field,
           attr,
           item_template,
           first_key,
           true,
           rest_specs,
           full_template,
           remaining_specs,
           outer_acc,
           prev_item,
           item_number
         ) do
      {:error, err} ->
        err

      :ok ->
        item_keys = collect_keys(item_template)

        classify_mismatch(
          next_field,
          first_key,
          item_keys,
          MapSet.new(),
          MapSet.new(),
          item_number
        )
    end
  end

  defp check_block_boundary_error(
         next_field,
         attr,
         item_template,
         first_key,
         first_required?,
         rest_specs,
         full_template,
         remaining_specs,
         outer_acc,
         prev_item,
         item_number
       ) do
    next_key = Field.key(next_field)
    item_keys = collect_keys(item_template)
    later_keys = collect_keys(rest_specs)
    {outer_seen, outer_skipped} = partition_prefix_keys(full_template, remaining_specs, outer_acc)

    {prev_seen, prev_skipped} =
      if first_required? and prev_item != nil do
        partition_prefix_keys(item_template, [], prev_item)
      else
        {MapSet.new(), MapSet.new()}
      end

    cond do
      first_required? and next_key != first_key and MapSet.member?(prev_seen, next_key) ->
        label = Field.format_key(next_field)

        {:error,
         Error.new(
           :duplicate_field,
           "duplicate field #{label} in repeating block #{attr}",
           line: next_field.line,
           field: label,
           item_number: item_number
         )}

      first_required? and MapSet.member?(prev_skipped, next_key) ->
        label = Field.format_key(next_field)

        {:error,
         Error.new(
           :out_of_order_field,
           "field #{label} appeared out of template order in repeating block #{attr}",
           line: next_field.line,
           field: label,
           item_number: item_number
         )}

      not MapSet.member?(item_keys, next_key) and MapSet.member?(outer_seen, next_key) ->
        label = Field.format_key(next_field)

        {:error,
         Error.new(
           :duplicate_field,
           "duplicate field #{label}",
           line: next_field.line,
           field: label,
           item_number: item_number
         )}

      not MapSet.member?(item_keys, next_key) and MapSet.member?(outer_skipped, next_key) ->
        label = Field.format_key(next_field)

        {:error,
         Error.new(
           :out_of_order_field,
           "field #{label} appeared out of template order",
           line: next_field.line,
           field: label,
           item_number: item_number
         )}

      not MapSet.member?(item_keys, next_key) and MapSet.member?(later_keys, next_key) ->
        {:error,
         Error.new(
           :missing_mandatory_field,
           "missing mandatory block count :18A: for block #{attr} before #{Field.format_key(next_field)}",
           line: next_field.line,
           field: ":18A:",
           item_number: item_number
         )}

      true ->
        :ok
    end
  end

  defp partition_prefix_keys(full_template, remaining_specs, acc) do
    prefix_len = length(full_template) - length(remaining_specs)

    full_template
    |> Enum.take(prefix_len)
    |> Enum.reduce({MapSet.new(), MapSet.new()}, fn
      {:block, _attr, _min_count, item_template}, {seen, skipped} ->
        {MapSet.union(seen, collect_keys(item_template)), skipped}

      {key, attr, _presence, _type}, {seen, skipped} ->
        if Map.has_key?(acc, attr) do
          {MapSet.put(seen, key), skipped}
        else
          {seen, MapSet.put(skipped, key)}
        end
    end)
  end

  defp classify_mismatch(field, expected_key, all_keys, seen, skipped, item_number) do
    key = Field.key(field)
    label = Field.format_key(field)

    cond do
      MapSet.member?(seen, key) ->
        Error.new(
          :duplicate_field,
          "duplicate field #{label}",
          line: field.line,
          field: label,
          item_number: item_number
        )

      MapSet.member?(skipped, key) ->
        Error.new(
          :out_of_order_field,
          "field #{label} appeared out of template order",
          line: field.line,
          field: label,
          item_number: item_number
        )

      expected_key != nil and MapSet.member?(all_keys, key) ->
        expected_label = Field.format_key(expected_key)

        Error.new(
          :missing_mandatory_field,
          "missing mandatory field #{expected_label} before #{label}",
          line: field.line,
          field: expected_label,
          item_number: item_number
        )

      true ->
        Error.new(
          :unexpected_field,
          "unexpected field #{label} for this message template",
          line: field.line,
          field: label,
          item_number: item_number
        )
    end
  end

  defp collect_keys(entries) do
    Enum.reduce(entries, MapSet.new(), fn
      {:block, _attr, _min_count, item_template}, acc ->
        acc
        |> MapSet.union(collect_keys(item_template))
        |> MapSet.put(@block_count_key)

      {key, _attr, _presence, _type}, acc ->
        MapSet.put(acc, key)
    end)
  end

  defp optional?(presence), do: presence in [:optional, :optional_nullable]
  defp nullable?(presence), do: presence in [:required_nullable, :optional_nullable]
end
