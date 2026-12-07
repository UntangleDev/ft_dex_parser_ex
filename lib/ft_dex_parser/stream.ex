defmodule FtDexParser.Stream do
  @moduledoc false

  # Chunk-boundary-safe streaming parser for CREST FT DEX files.
  # Emits `{:ok, %Header{} | sub_message() | %Trailer{}}` items lazily in O(1)
  # memory and halts immediately after emitting `{:error, %Error{}}`.

  alias FtDexParser.{CrestHeader, Cursor, Error, Field, Header, RawSubMessage, Trailer}

  @default_chunk_size 65_536

  def stream_file(path, opts) do
    chunk_size = Keyword.get(opts, :chunk_size, @default_chunk_size)

    unless is_integer(chunk_size) and chunk_size > 0 do
      raise ArgumentError,
            "invalid :chunk_size option #{inspect(chunk_size)}, expected a positive integer"
    end

    # Validate parser options eagerly before opening/reading the file.
    line_endings = FtDexParser.validate_line_endings!(opts)
    unknown_mode = FtDexParser.validate_unknown_mode!(opts)

    path
    |> Elixir.File.stream!(chunk_size)
    |> do_parse_stream(line_endings, unknown_mode)
  end

  def parse_stream(chunks, opts) do
    line_endings = FtDexParser.validate_line_endings!(opts)
    unknown_mode = FtDexParser.validate_unknown_mode!(opts)
    do_parse_stream(chunks, line_endings, unknown_mode)
  end

  defp do_parse_stream(chunks, line_endings, unknown_mode) do
    init = %{
      buffer: "",
      line: 1,
      phase: :header,
      line_endings: line_endings,
      unknown_mode: unknown_mode
    }

    Stream.transform(
      chunks,
      fn -> init end,
      fn
        _chunk, %{phase: :halted} = state ->
          {:halt, state}

        "", state ->
          {[], state}

        chunk, state when is_binary(chunk) ->
          buffer = if state.buffer == "", do: chunk, else: state.buffer <> chunk
          drain(%{state | buffer: buffer}, false, [])
      end,
      fn
        %{phase: :halted} = state ->
          {[], state}

        state ->
          {events, next_state} = drain(state, true, [])
          {events, next_state}
      end,
      fn _state -> :ok end
    )
  end

  # --- Draining complete sub-messages from the current buffer ---

  defp drain(%{phase: :halted} = state, _eof?, acc) do
    {Enum.reverse(acc), state}
  end

  defp drain(%{phase: :done, buffer: ""} = state, _eof?, acc) do
    {Enum.reverse(acc), state}
  end

  defp drain(%{phase: :done, buffer: buffer, line: line} = state, eof?, acc) do
    if eof? or byte_size(buffer) >= 16 do
      err =
        Error.new(
          :unexpected_control_message,
          "unexpected trailing data after ZTLR trailer",
          line: line,
          field: ":79:/HSMT/"
        )

      {Enum.reverse([{:error, err} | acc]), %{state | phase: :halted, buffer: ""}}
    else
      {Enum.reverse(acc), state}
    end
  end

  defp drain(%{buffer: "", phase: :header} = state, true, acc) do
    err = Error.new(:empty_input, "input is empty")
    {Enum.reverse([{:error, err} | acc]), %{state | phase: :halted}}
  end

  defp drain(%{buffer: "", phase: {:body, 2, _}, line: line} = state, true, acc) do
    err =
      Error.new(
        :missing_trailer,
        "file transfer message is missing data sub-messages and ZTLR trailer",
        line: max(line - 1, 1)
      )

    {Enum.reverse([{:error, err} | acc]), %{state | phase: :halted}}
  end

  defp drain(%{buffer: "", phase: {:body, _, _}, line: line} = state, true, acc) do
    err =
      Error.new(
        :invalid_trailer,
        "missing file transfer trailer ZTLR",
        line: max(line - 1, 1)
      )

    {Enum.reverse([{:error, err} | acc]), %{state | phase: :halted}}
  end

  defp drain(%{buffer: ""} = state, false, acc) do
    {Enum.reverse(acc), state}
  end

  # Fast CRLF binary-cursor drain (zero :binary.match scan on valid input).
  defp drain(
         %{line_endings: :crlf, phase: :header, buffer: buffer, line: line} = state,
         eof?,
         acc
       ) do
    case Header.parse_bin(buffer, line) do
      {:ok, %Header{item_number: 1} = header, <<":79:/HSMT/", _::binary>> = rest, next_line} ->
        next_state = %{
          state
          | buffer: rest,
            line: next_line,
            phase: {:body, 2, Header.response?(header)}
        }

        drain(next_state, eof?, [{:ok, header} | acc])

      _ ->
        drain_by_boundary(state, eof?, acc)
    end
  end

  defp drain(
         %{
           line_endings: :crlf,
           phase: {:body, expected_item, _response?},
           buffer: <<":79:/HSMT/ZTLR\r\n", _::binary>> = buffer,
           line: line
         } = state,
         eof?,
         acc
       ) do
    cond do
      expected_item == 2 and eof? ->
        drain_by_boundary(state, true, acc)

      expected_item == 2 ->
        case find_boundary(buffer, :crlf, false) do
          :need_more -> {Enum.reverse(acc), state}
          {:ok, _slice, _rest} -> drain_by_boundary(state, false, acc)
        end

      true ->
        case Trailer.parse_bin(buffer, line) do
          {:ok, %Trailer{item_number: ^expected_item, item_count: ^expected_item} = trailer, <<>>,
           next_line}
          when eof? ->
            {Enum.reverse([{:ok, trailer} | acc]),
             %{state | buffer: "", line: next_line, phase: :done}}

          {:ok, _trailer, <<>>, _next_line} ->
            # Wait for EOF to be sure no trailing garbage follows ZTLR.
            {Enum.reverse(acc), state}

          {:ok, _trailer, <<":79:/HSMT/", _::binary>>, _next_line} ->
            err =
              Error.new(
                :unexpected_control_message,
                "unexpected control sub-message ZTLR where a data sub-message was expected",
                line: line,
                field: ":79:/HSMT/"
              )

            {Enum.reverse([{:error, err} | acc]), %{state | phase: :halted, buffer: ""}}

          _ ->
            drain_by_boundary(state, eof?, acc)
        end
    end
  end

  defp drain(
         %{
           line_endings: :crlf,
           phase: {:body, expected_item, response?},
           buffer: buffer,
           line: line,
           unknown_mode: unknown_mode
         } = state,
         eof?,
         acc
       ) do
    case parse_body_item_fast(buffer, line, expected_item, response?, unknown_mode) do
      {:ok, msg, <<":79:/HSMT/", _::binary>> = rest, next_line} ->
        next_state = %{
          state
          | buffer: rest,
            line: next_line,
            phase: {:body, expected_item + 1, response?}
        }

        drain(next_state, eof?, [{:ok, msg} | acc])

      :error ->
        drain_by_boundary(state, eof?, acc)

      {:ok, _msg, _rest, _next_line} ->
        drain_by_boundary(state, eof?, acc)
    end
  end

  # `:any` line-ending mode drains one sub-message slice at a time.
  defp drain(%{line_endings: :any} = state, eof?, acc) do
    drain_by_boundary(state, eof?, acc)
  end

  defp parse_body_item_fast(buffer, line, expected_item, response?, unknown_mode) do
    case CrestHeader.parse_bin(buffer, line) do
      {:ok, %CrestHeader{sub_message_type: type}, _rest, _body_line}
      when type in ["ZHDR", "ZTLR"] ->
        :error

      {:ok, %CrestHeader{item_number: ^expected_item, item_response_number: rsq} = header,
       body_rest, body_line}
      when (response? and not is_nil(rsq)) or (not response? and is_nil(rsq)) ->
        case FtDexParser.parser_for(header.sub_message_type) do
          {:ok, mod} ->
            mod.parse_bin(header, body_rest, body_line)

          :error when unknown_mode == :raw ->
            case Cursor.read_raw_fields(body_rest, body_line, []) do
              {:ok, fields, rest, next_line} ->
                {:ok, %RawSubMessage{header: header, fields: fields}, rest, next_line}

              :error ->
                :error
            end

          :error ->
            :error
        end

      _ ->
        :error
    end
  end

  # --- Boundary-based slice parsing (used for `:any` mode and cold errors) ---

  defp drain_by_boundary(%{buffer: buffer, line_endings: line_endings} = state, eof?, acc) do
    case find_boundary(buffer, line_endings, eof?) do
      :need_more ->
        {Enum.reverse(acc), state}

      {:ok, slice, rest} ->
        slice_eof? = eof? and rest == ""
        line_count = count_lines(slice, line_endings)

        case decode_slice(slice, slice_eof?, state) do
          {:ok, event, next_phase} ->
            next_state = %{
              state
              | buffer: rest,
                line: state.line + line_count,
                phase: next_phase
            }

            drain(next_state, eof?, [{:ok, shift_event_lines(event, state.line)} | acc])

          {:error, %Error{} = err} ->
            {Enum.reverse([{:error, shift_error_line(err, state.line)} | acc]),
             %{state | phase: :halted, buffer: ""}}
        end
    end
  end

  defp decode_slice(slice, slice_eof?, %{phase: :header, line_endings: line_endings}) do
    with {:ok, fields} <- Field.tokenize(slice, line_endings: line_endings),
         {:ok, [single]} <- single_group(fields),
         {:ok, header} <- Header.parse(single),
         :ok <- check_item_number(header.item_number, 1, hd(single).line) do
      if slice_eof? do
        {:error,
         Error.new(
           :missing_trailer,
           "file transfer message is missing data sub-messages and ZTLR trailer",
           line: List.last(single).line
         )}
      else
        {:ok, header, {:body, 2, Header.response?(header)}}
      end
    end
  end

  defp decode_slice(
         slice,
         true,
         %{phase: {:body, expected_item, _response?}, line_endings: line_endings}
       ) do
    with {:ok, fields} <- Field.tokenize(slice, line_endings: line_endings),
         {:ok, [single]} <- single_group(fields),
         {:ok, trailer} <- Trailer.parse(single) do
      cond do
        expected_item == 2 ->
          {:error,
           Error.new(
             :missing_data_messages,
             "file transfer message must contain at least one data sub-message (Section 2.4.1)",
             line: hd(single).line
           )}

        trailer.item_number != expected_item ->
          check_item_number(trailer.item_number, expected_item, hd(single).line)

        trailer.item_count != expected_item ->
          {:error,
           Error.new(
             :item_count_mismatch,
             "ZTLR item count :79:/NFTC/ is #{trailer.item_count}, but file contains #{expected_item} items",
             line: hd(single).line,
             field: ":79:/NFTC/",
             item_number: expected_item
           )}

        true ->
          {:ok, trailer, :done}
      end
    end
  end

  defp decode_slice(
         slice,
         false,
         %{
           phase: {:body, expected_item, response?},
           line_endings: line_endings,
           unknown_mode: unknown_mode
         }
       ) do
    with {:ok, fields} <- Field.tokenize(slice, line_endings: line_endings),
         {:ok, [single]} <- single_group(fields),
         {:ok, msg} <- FtDexParser.decode_data_sub_message_fields(single, response?, unknown_mode),
         :ok <- check_item_number(msg.header.item_number, expected_item, hd(single).line) do
      {:ok, msg, {:body, expected_item + 1, response?}}
    end
  end

  defp single_group(fields) do
    case Field.split_sub_messages(fields) do
      {:ok, [single]} ->
        {:ok, [single]}

      {:ok, [_first, second | _]} ->
        {:error,
         Error.new(
           :multiple_sub_messages,
           "unexpected sub-message boundary at line #{hd(second).line}",
           line: hd(second).line,
           field: ":79:/HSMT/"
         )}

      {:error, _} = err ->
        err
    end
  end

  defp check_item_number(actual, expected, _line) when actual == expected, do: :ok

  defp check_item_number(actual, expected, line) do
    {:error,
     Error.new(
       :invalid_item_sequence,
       "expected sequential item number #{expected}, got #{actual} (Annex A2.635)",
       line: line,
       field: ":79:/HSEQ/",
       item_number: actual
     )}
  end

  # --- Sub-message boundary discovery (ONKP-aware across arbitrary chunk splits) ---

  defp find_boundary(buffer, :crlf, eof?) do
    cond do
      not eof? and byte_size(buffer) < 16 ->
        :need_more

      String.starts_with?(buffer, ":79:/HSMT/ONKP\r\n") ->
        find_onkp_boundary(buffer, "\r\n:79:/HSMT/", 2, 14, :crlf, eof?)

      true ->
        case :binary.match(buffer, "\r\n:79:/HSMT/") do
          {pos, _len} ->
            split_at = pos + 2

            {:ok, binary_part(buffer, 0, split_at),
             binary_part(buffer, split_at, byte_size(buffer) - split_at)}

          :nomatch ->
            if eof?, do: {:ok, buffer, ""}, else: :need_more
        end
    end
  end

  defp find_boundary(buffer, :any, eof?) do
    cond do
      not eof? and byte_size(buffer) < 16 ->
        :need_more

      String.starts_with?(buffer, ":79:/HSMT/ONKP\n") or
          String.starts_with?(buffer, ":79:/HSMT/ONKP\r\n") ->
        find_onkp_boundary(buffer, "\n:79:/HSMT/", 1, 14, :any, eof?)

      true ->
        case :binary.match(buffer, "\n:79:/HSMT/") do
          {pos, _len} ->
            split_at = pos + 1

            {:ok, binary_part(buffer, 0, split_at),
             binary_part(buffer, split_at, byte_size(buffer) - split_at)}

          :nomatch ->
            if eof?, do: {:ok, buffer, ""}, else: :need_more
        end
    end
  end

  defp find_onkp_boundary(buffer, marker, sep_len, offset, mode, eof?) do
    total = byte_size(buffer)

    if offset >= total do
      if eof?, do: {:ok, buffer, ""}, else: :need_more
    else
      case :binary.match(buffer, marker, scope: {offset, total - offset}) do
        :nomatch ->
          if eof?, do: {:ok, buffer, ""}, else: :need_more

        {pos, _len} ->
          split_at = pos + sep_len
          tail = binary_part(buffer, split_at, total - split_at)

          case header_prefix_status(tail, mode, eof?) do
            :yes ->
              {:ok, binary_part(buffer, 0, split_at), tail}

            :need_more ->
              :need_more

            :no ->
              find_onkp_boundary(buffer, marker, sep_len, split_at + 10, mode, eof?)
          end
      end
    end
  end

  # Checks whether `tail` (starting with ":79:/HSMT/") begins with the 3-line
  # CREST/envelope header prefix (:79:/HSMT/, :79:/HVRN/, :79:/HMDE/).
  defp header_prefix_status(tail, mode, eof?) do
    case next_line(tail, mode, eof?) do
      :need_more ->
        :need_more

      {:ok, _line1, rest1} ->
        case next_line(rest1, mode, eof?) do
          :need_more ->
            :need_more

          {:ok, line2, rest2} ->
            if String.starts_with?(line2, ":79:/HVRN/") do
              cond do
                String.starts_with?(rest2, ":79:/HMDE/") ->
                  :yes

                not eof? and byte_size(rest2) < 10 and String.starts_with?(":79:/HMDE/", rest2) ->
                  :need_more

                true ->
                  :no
              end
            else
              :no
            end

          :eof ->
            :no
        end

      :eof ->
        :no
    end
  end

  defp next_line("", _mode, true), do: :eof
  defp next_line("", _mode, false), do: :need_more

  defp next_line(bin, :crlf, eof?) do
    case :binary.match(bin, "\r\n") do
      {pos, 2} ->
        {:ok, binary_part(bin, 0, pos), binary_part(bin, pos + 2, byte_size(bin) - pos - 2)}

      :nomatch ->
        if eof?, do: {:ok, bin, ""}, else: :need_more
    end
  end

  defp next_line(bin, :any, eof?) do
    case :binary.match(bin, "\n") do
      {pos, 1} ->
        line = binary_part(bin, 0, pos)

        line =
          if String.ends_with?(line, "\r"),
            do: binary_part(line, 0, byte_size(line) - 1),
            else: line

        {:ok, line, binary_part(bin, pos + 1, byte_size(bin) - pos - 1)}

      :nomatch ->
        if eof?, do: {:ok, bin, ""}, else: :need_more
    end
  end

  defp count_lines(slice, :crlf) do
    length(:binary.matches(slice, "\r\n"))
  end

  defp count_lines(slice, :any) do
    newlines = length(:binary.matches(slice, "\n"))
    if String.ends_with?(slice, "\n"), do: newlines, else: newlines + 1
  end

  defp shift_event_lines(%RawSubMessage{fields: fields} = raw, base_line) when base_line > 1 do
    offset = base_line - 1
    %{raw | fields: Enum.map(fields, &%{&1 | line: &1.line + offset})}
  end

  defp shift_event_lines(event, _base_line), do: event

  defp shift_error_line(%Error{line: nil} = err, _base_line), do: err

  defp shift_error_line(%Error{line: line} = err, base_line) do
    %{err | line: base_line + line - 1}
  end
end
