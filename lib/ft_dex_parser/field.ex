defmodule FtDexParser.Field do
  @moduledoc """
  Tokenizes raw CREST FT DEX wire data into tagged fields (Chapter 3.4).

  Each field has the form `:tag:value` or, for tag `79`, `:79:/codeword/value`,
  terminated by CRLF (`\\r\\n`).
  """

  alias FtDexParser.Error

  @enforce_keys [:tag, :value, :line]
  defstruct [:tag, :codeword, :value, :line]

  @type field_key :: {String.t(), String.t() | nil}

  @type t :: %__MODULE__{
          tag: String.t(),
          codeword: String.t() | nil,
          value: String.t(),
          line: pos_integer()
        }

  # Code word group letters per Section 3.4.2.3(e).
  @codeword_groups ~c"ACDEFHIMNRSTUV"

  defguardp is_digit(c) when c in ?0..?9
  defguardp is_upper(c) when c in ?A..?Z
  defguardp is_upper_alnum(c) when is_upper(c) or is_digit(c)

  @doc """
  Returns the `{tag, codeword}` lookup key for a field.
  """
  @spec key(t()) :: field_key()
  def key(%__MODULE__{tag: tag, codeword: codeword}), do: {tag, codeword}

  @doc """
  Formats a field or `{tag, codeword}` key for diagnostic messages.
  """
  @spec format_key(t() | field_key()) :: String.t()
  def format_key(%__MODULE__{tag: tag, codeword: codeword}), do: format_key({tag, codeword})
  def format_key({"79", codeword}) when is_binary(codeword), do: ":79:/#{codeword}/"
  def format_key({tag, nil}), do: ":#{tag}:"

  @doc """
  Tokenizes a CREST FT DEX binary into a list of `%FtDexParser.Field{}` structs.

  ## Options

    * `:line_endings` - `:crlf` (default, strict per Section 3.4.1.3) or `:any`
      (accepts `\\r\\n` or `\\n`, with an optional final line terminator).
  """
  @spec tokenize(binary(), keyword()) :: {:ok, [t()]} | {:error, Error.t()}
  def tokenize(binary, opts \\ []) when is_binary(binary) do
    line_endings = get_line_endings!(opts)

    with {:ok, lines} <- split_lines(binary, line_endings) do
      parse_lines(lines, 1, [])
    end
  end

  @doc """
  Groups a flat list of fields into sub-messages delimited by `:79:/HSMT/`.

  Handles `ONKP` (CT0015), whose body embeds `:79:/HSMT/` and `:79:/HVRN/` to
  identify the rejected sub-message: inside an `ONKP` sub-message, a subsequent
  `:79:/HSMT/` starts a new sub-message only when followed by `:79:/HVRN/` and
  `:79:/HMDE/` (the mandatory CREST / envelope header prefix).
  """
  @spec split_sub_messages([t()]) :: {:ok, [[t()]]} | {:error, Error.t()}
  def split_sub_messages([]) do
    {:error, Error.new(:empty_input, "expected at least one sub-message")}
  end

  def split_sub_messages([%__MODULE__{tag: "79", codeword: "HSMT", value: type} = first | rest]) do
    {:ok, do_split_sub_messages(rest, type, [first], [])}
  end

  def split_sub_messages([%__MODULE__{} = first | _]) do
    {:error,
     Error.new(
       :expected_sub_message_type,
       "expected sub-message to start with :79:/HSMT/, got #{format_key(first)}",
       line: first.line,
       field: format_key(first)
     )}
  end

  defp do_split_sub_messages([], _current_type, current, acc) do
    Enum.reverse([Enum.reverse(current) | acc])
  end

  defp do_split_sub_messages(
         [
           %__MODULE__{tag: "79", codeword: "HSMT", value: next_type} = field,
           %__MODULE__{tag: "79", codeword: "HVRN"} = _hvrn,
           %__MODULE__{tag: "79", codeword: "HMDE"} = _hmde | _
         ] = [_ | rest],
         "ONKP",
         current,
         acc
       ) do
    do_split_sub_messages(rest, next_type, [field], [Enum.reverse(current) | acc])
  end

  defp do_split_sub_messages(
         [%__MODULE__{tag: "79", codeword: "HSMT"} = field | rest],
         "ONKP",
         current,
         acc
       ) do
    do_split_sub_messages(rest, "ONKP", [field | current], acc)
  end

  defp do_split_sub_messages(
         [%__MODULE__{tag: "79", codeword: "HSMT", value: next_type} = field | rest],
         _current_type,
         current,
         acc
       ) do
    do_split_sub_messages(rest, next_type, [field], [Enum.reverse(current) | acc])
  end

  defp do_split_sub_messages([field | rest], current_type, current, acc) do
    do_split_sub_messages(rest, current_type, [field | current], acc)
  end

  defp split_lines("", _mode) do
    {:error, Error.new(:empty_input, "input is empty")}
  end

  defp split_lines(binary, :crlf) do
    if String.ends_with?(binary, "\r\n") do
      trimmed = binary_part(binary, 0, byte_size(binary) - 2)
      lines = :binary.split(trimmed, "\r\n", [:global])
      validate_crlf_lines(lines, 1)
    else
      case first_bare_lf_line(binary) do
        nil ->
          {:error,
           Error.new(
             :missing_trailing_crlf,
             "every field must be terminated by CRLF (\\r\\n) per Section 3.4.1.3",
             line: count_crlf(binary) + 1
           )}

        line ->
          {:error,
           Error.new(
             :invalid_line_ending,
             "expected CRLF (\\r\\n) line endings per Section 3.4.1.3; pass line_endings: :any to allow LF",
             line: line
           )}
      end
    end
  end

  defp split_lines(binary, :any) do
    trimmed =
      cond do
        String.ends_with?(binary, "\r\n") -> binary_part(binary, 0, byte_size(binary) - 2)
        String.ends_with?(binary, "\n") -> binary_part(binary, 0, byte_size(binary) - 1)
        true -> binary
      end

    if trimmed == "" do
      {:error, Error.new(:empty_input, "input is empty")}
    else
      lines =
        trimmed
        |> :binary.split("\n", [:global])
        |> Enum.map(fn line ->
          if String.ends_with?(line, "\r") do
            binary_part(line, 0, byte_size(line) - 1)
          else
            line
          end
        end)

      validate_no_bare_cr(lines, 1)
    end
  end

  defp get_line_endings!(opts) do
    case Keyword.get(opts, :line_endings, :crlf) do
      mode when mode in [:crlf, :any] ->
        mode

      other ->
        raise ArgumentError,
              "invalid :line_endings option #{inspect(other)}, expected :crlf or :any"
    end
  end

  defp validate_crlf_lines(lines, start_line) do
    lines
    |> Enum.with_index(start_line)
    |> Enum.reduce_while({:ok, []}, fn {line, line_num}, {:ok, acc} ->
      cond do
        line == "" ->
          {:halt, {:error, Error.new(:empty_line, "unexpected empty line", line: line_num)}}

        :binary.match(line, "\n") != :nomatch ->
          {:halt,
           {:error,
            Error.new(
              :invalid_line_ending,
              "bare LF (\\n) found; expected CRLF (\\r\\n) per Section 3.4.2.3(f); pass line_endings: :any to allow LF",
              line: line_num
            )}}

        :binary.match(line, "\r") != :nomatch ->
          {:halt,
           {:error,
            Error.new(
              :invalid_line_ending,
              "bare CR (\\r) found inside field per Section 3.4.2.3(f)",
              line: line_num
            )}}

        true ->
          {:cont, {:ok, [line | acc]}}
      end
    end)
    |> case do
      {:ok, reversed} -> {:ok, Enum.reverse(reversed)}
      error -> error
    end
  end

  defp validate_no_bare_cr(lines, start_line) do
    lines
    |> Enum.with_index(start_line)
    |> Enum.reduce_while({:ok, []}, fn {line, line_num}, {:ok, acc} ->
      cond do
        line == "" ->
          {:halt, {:error, Error.new(:empty_line, "unexpected empty line", line: line_num)}}

        :binary.match(line, "\r") != :nomatch ->
          {:halt,
           {:error,
            Error.new(
              :invalid_line_ending,
              "bare CR (\\r) found inside field per Section 3.4.2.3(f)",
              line: line_num
            )}}

        true ->
          {:cont, {:ok, [line | acc]}}
      end
    end)
    |> case do
      {:ok, reversed} -> {:ok, Enum.reverse(reversed)}
      error -> error
    end
  end

  defp first_bare_lf_line(binary) do
    binary
    |> :binary.split("\n", [:global])
    |> Enum.drop(-1)
    |> Enum.with_index(1)
    |> Enum.find_value(fn {part, idx} ->
      if not String.ends_with?(part, "\r"), do: idx
    end)
  end

  defp count_crlf(binary) do
    length(:binary.matches(binary, "\r\n"))
  end

  defp parse_lines([], _line_num, acc), do: {:ok, Enum.reverse(acc)}

  defp parse_lines([line | rest], line_num, acc) do
    case parse_line(line, line_num) do
      {:ok, field} -> parse_lines(rest, line_num + 1, [field | acc])
      {:error, _} = err -> err
    end
  end

  defp parse_line(<<":79:", rest::binary>>, line_num) do
    case rest do
      <<"/", g, c1, c2, c3, "/", value::binary>>
      when g in @codeword_groups and is_upper_alnum(c1) and is_upper_alnum(c2) and
             is_upper_alnum(c3) ->
        {:ok,
         %__MODULE__{
           tag: "79",
           codeword: <<g, c1, c2, c3>>,
           value: value,
           line: line_num
         }}

      _ ->
        {:error,
         Error.new(
           :invalid_codeword,
           "tag :79: must be qualified with /yxxx/ where y is a valid group letter and xxx is uppercase alphanumeric",
           line: line_num,
           field: ":79:"
         )}
    end
  end

  defp parse_line(<<":", d1, d2, ":", value::binary>>, line_num)
       when is_digit(d1) and is_digit(d2) do
    {:ok, %__MODULE__{tag: <<d1, d2>>, codeword: nil, value: value, line: line_num}}
  end

  defp parse_line(<<":", d1, d2, letter, ":", value::binary>>, line_num)
       when is_digit(d1) and is_digit(d2) and is_upper(letter) do
    {:ok, %__MODULE__{tag: <<d1, d2, letter>>, codeword: nil, value: value, line: line_num}}
  end

  defp parse_line(line, line_num) do
    {:error,
     Error.new(
       :invalid_field_syntax,
       "invalid field syntax #{inspect(line)}; expected :NN:value or :NNA:value",
       line: line_num
     )}
  end
end
