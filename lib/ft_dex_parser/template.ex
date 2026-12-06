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
    all_keys = collect_keys(template)
    item_number = Keyword.get(opts, :item_number)

    last_line =
      case List.last(fields) do
        %Field{line: line} -> line
        nil -> Keyword.get(opts, :fallback_line)
      end

    do_parse(fields, template, all_keys, MapSet.new(), MapSet.new(), %{}, item_number, last_line)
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

  defp do_parse([], [], _all_keys, _seen, _skipped, acc, _item_number, _last_line) do
    {:ok, acc}
  end

  defp do_parse(
         [],
         [{:block, _attr, _min_count, _item_template} | _],
         _all_keys,
         _seen,
         _skipped,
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
         all_keys,
         seen,
         skipped,
         acc,
         item_number,
         last_line
       ) do
    if optional?(presence) do
      do_parse(
        [],
        rest_specs,
        all_keys,
        seen,
        MapSet.put(skipped, key),
        acc,
        item_number,
        last_line
      )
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

  defp do_parse([field | _], [], all_keys, seen, skipped, _acc, item_number, _last_line) do
    {:error, classify_mismatch(field, nil, all_keys, seen, skipped, item_number)}
  end

  defp do_parse(
         fields,
         [{:block, attr, min_count, item_template} | rest_specs],
         all_keys,
         seen,
         skipped,
         acc,
         item_number,
         last_line
       ) do
    later_keys = collect_keys(rest_specs)

    with {:ok, items, rest_fields} <-
           parse_block(
             fields,
             attr,
             min_count,
             item_template,
             later_keys,
             seen,
             skipped,
             item_number,
             last_line
           ) do
      block_keys = collect_keys(item_template)

      do_parse(
        rest_fields,
        rest_specs,
        all_keys,
        MapSet.union(seen, block_keys),
        skipped,
        Map.put(acc, attr, items),
        item_number,
        last_line
      )
    end
  end

  defp do_parse(
         [field | rest_fields] = fields,
         [{spec_key, attr, presence, type_spec} | rest_specs],
         all_keys,
         seen,
         skipped,
         acc,
         item_number,
         last_line
       ) do
    if Field.key(field) == spec_key do
      with {:ok, value} <- decode_field(field, presence, type_spec, item_number) do
        do_parse(
          rest_fields,
          rest_specs,
          all_keys,
          MapSet.put(seen, spec_key),
          skipped,
          Map.put(acc, attr, value),
          item_number,
          last_line
        )
      end
    else
      if optional?(presence) do
        do_parse(
          fields,
          rest_specs,
          all_keys,
          seen,
          MapSet.put(skipped, spec_key),
          acc,
          item_number,
          last_line
        )
      else
        {:error, classify_mismatch(field, spec_key, all_keys, seen, skipped, item_number)}
      end
    end
  end

  defp parse_block(
         fields,
         attr,
         min_count,
         item_template,
         later_keys,
         outer_seen,
         outer_skipped,
         item_number,
         last_line
       ) do
    item_keys = collect_keys(item_template)
    first_key = item_template |> hd() |> elem(0)

    do_parse_block(
      fields,
      attr,
      min_count,
      item_template,
      item_keys,
      first_key,
      later_keys,
      outer_seen,
      outer_skipped,
      MapSet.new(),
      MapSet.new(),
      [],
      item_number,
      last_line
    )
  end

  defp do_parse_block(
         [],
         _attr,
         _min_count,
         _item_template,
         _item_keys,
         _first_key,
         _later_keys,
         _outer_seen,
         _outer_skipped,
         _prev_seen,
         _prev_skipped,
         _items,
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
         [%Field{tag: "18A", codeword: nil} = count_field | rest_fields],
         attr,
         min_count,
         _item_template,
         _item_keys,
         _first_key,
         _later_keys,
         _outer_seen,
         _outer_skipped,
         _prev_seen,
         _prev_skipped,
         items,
         item_number,
         _last_line
       ) do
    actual = length(items)

    with {:ok, declared} <- decode_field(count_field, :required, {:max_n, 2}, item_number) do
      cond do
        declared != actual ->
          {:error,
           Error.new(
             :block_count_mismatch,
             "block #{attr} count :18A: is #{declared}, but found #{actual} occurrence(s)",
             line: count_field.line,
             field: ":18A:",
             item_number: item_number
           )}

        actual < min_count ->
          {:error,
           Error.new(
             :missing_mandatory_block,
             "block #{attr} requires at least #{min_count} occurrence(s), got #{actual}",
             line: count_field.line,
             field: ":18A:",
             item_number: item_number
           )}

        true ->
          {:ok, Enum.reverse(items), rest_fields}
      end
    end
  end

  defp do_parse_block(
         [next_field | _] = fields,
         attr,
         min_count,
         item_template,
         item_keys,
         first_key,
         later_keys,
         outer_seen,
         outer_skipped,
         prev_seen,
         prev_skipped,
         items,
         item_number,
         last_line
       ) do
    next_key = Field.key(next_field)

    cond do
      next_key != first_key and MapSet.member?(prev_seen, next_key) ->
        label = Field.format_key(next_field)

        {:error,
         Error.new(
           :duplicate_field,
           "duplicate field #{label} in repeating block #{attr}",
           line: next_field.line,
           field: label,
           item_number: item_number
         )}

      MapSet.member?(prev_skipped, next_key) ->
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
        with {:ok, item, seen, skipped, rest_fields} <-
               parse_block_item(
                 fields,
                 item_template,
                 item_keys,
                 first_key,
                 MapSet.new(),
                 MapSet.new(),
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
              item_keys,
              first_key,
              later_keys,
              outer_seen,
              outer_skipped,
              seen,
              skipped,
              [item | items],
              item_number,
              last_line
            )
          end
        end
    end
  end

  defp parse_block_item(
         fields,
         [],
         _item_keys,
         _first_key,
         seen,
         skipped,
         acc,
         _item_number,
         _last_line
       ) do
    {:ok, acc, seen, skipped, fields}
  end

  defp parse_block_item(
         [],
         [{key, _attr, presence, _type} | rest_specs],
         item_keys,
         first_key,
         seen,
         skipped,
         acc,
         item_number,
         last_line
       ) do
    if optional?(presence) do
      parse_block_item(
        [],
        rest_specs,
        item_keys,
        first_key,
        seen,
        MapSet.put(skipped, key),
        acc,
        item_number,
        last_line
      )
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
         [field | rest_fields] = fields,
         [{spec_key, attr, presence, type_spec} | rest_specs],
         item_keys,
         first_key,
         seen,
         skipped,
         acc,
         item_number,
         last_line
       ) do
    key = Field.key(field)

    if key == spec_key do
      with {:ok, value} <- decode_field(field, presence, type_spec, item_number) do
        parse_block_item(
          rest_fields,
          rest_specs,
          item_keys,
          first_key,
          MapSet.put(seen, spec_key),
          skipped,
          Map.put(acc, attr, value),
          item_number,
          last_line
        )
      end
    else
      if optional?(presence) do
        parse_block_item(
          fields,
          rest_specs,
          item_keys,
          first_key,
          seen,
          MapSet.put(skipped, spec_key),
          acc,
          item_number,
          last_line
        )
      else
        if key == @block_count_key or (key == first_key and MapSet.size(seen) > 0) do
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
          {:error, classify_mismatch(field, spec_key, item_keys, seen, skipped, item_number)}
        end
      end
    end
  end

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
         [field | rest_fields] = fields,
         [{spec_key, attr, presence, type_spec} | rest_specs],
         acc,
         item_number,
         _line
       ) do
    if Field.key(field) == spec_key do
      with {:ok, value} <- decode_field(field, presence, type_spec, item_number) do
        next_item = if attr == :item_number, do: value, else: item_number
        do_parse_prefix(rest_fields, rest_specs, Map.put(acc, attr, value), next_item, field.line)
      end
    else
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
  end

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
