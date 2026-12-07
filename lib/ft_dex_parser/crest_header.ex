defmodule FtDexParser.CrestHeader do
  @moduledoc """
  Common CREST Header present at the start of every data sub-message (Section 3.3.2).
  """

  alias FtDexParser.{Cursor, Error, Field, Template, Types}

  @valid_modes Map.keys(Types.modes()) |> Enum.sort()

  @enforce_keys [:sub_message_type, :version, :mode, :item_number]
  defstruct [
    :sub_message_type,
    :version,
    :mode,
    :item_number,
    :item_response_number,
    :function_participant_id,
    :data_participant_id
  ]

  @type t :: %__MODULE__{
          sub_message_type: String.t(),
          version: non_neg_integer(),
          mode: String.t(),
          item_number: non_neg_integer(),
          item_response_number: non_neg_integer() | nil,
          function_participant_id: String.t() | nil,
          data_participant_id: String.t() | nil
        }

  @template [
    {{"79", "HSMT"}, :sub_message_type, :required, {:fixed_a, 4}},
    {{"79", "HVRN"}, :version, :required, {:fixed_n, 3}},
    {{"79", "HMDE"}, :mode, :required, {:enum, {:fixed_a, 1}, Types.modes()}},
    {{"79", "HSEQ"}, :item_number, :required, {:fixed_n, 8}},
    {{"79", "HRSQ"}, :item_response_number, :optional, {:fixed_n, 8}},
    {{"79", "HFPI"}, :function_participant_id, :optional, {:max_an, 5}},
    {{"79", "HDPI"}, :data_participant_id, :optional, {:max_an, 5}}
  ]

  @doc """
  Parses the CREST Header prefix from `fields`, returning `{:ok, header, body_fields}`.

  Enforces Section 3.3.2(a)(vi): `:79:/HFPI/` and `:79:/HDPI/` must either both be
  present or both be omitted.
  """
  @spec parse([Field.t()]) :: {:ok, t(), [Field.t()]} | {:error, Error.t()}
  def parse(fields) when is_list(fields) do
    first_line =
      case fields do
        [%Field{line: line} | _] -> line
        [] -> nil
      end

    with {:ok, attrs, rest} <- Template.parse_prefix(fields, @template),
         :ok <- validate_participant_pair(attrs, first_line) do
      {:ok, struct!(__MODULE__, attrs), rest}
    end
  end

  @doc false
  def parse_bin(<<":79:/HSMT/", rest::binary>>, line) do
    with {:ok, type, <<":79:/HVRN/", rest::binary>>} <- Cursor.fixed_a(rest, 4),
         {:ok, version, <<":79:/HMDE/", rest::binary>>} <- Cursor.fixed_n(rest, 3),
         {:ok, mode, <<":79:/HSEQ/", rest::binary>>} when mode in @valid_modes <-
           Cursor.fixed_a(rest, 1),
         {:ok, item_number, rest} <- Cursor.fixed_n(rest, 8),
         {:ok, rsq, rest, line} <- parse_optional_hrsq(rest, line + 4),
         {:ok, fpi, dpi, rest, line} <- parse_optional_participants(rest, line) do
      header = %__MODULE__{
        sub_message_type: type,
        version: version,
        mode: mode,
        item_number: item_number,
        item_response_number: rsq,
        function_participant_id: fpi,
        data_participant_id: dpi
      }

      {:ok, header, rest, line}
    else
      _ -> :error
    end
  end

  def parse_bin(_, _line), do: :error

  defp parse_optional_hrsq(<<":79:/HRSQ/", rest::binary>>, line) do
    case Cursor.fixed_n(rest, 8) do
      {:ok, rsq, rest} -> {:ok, rsq, rest, line + 1}
      :error -> :error
    end
  end

  defp parse_optional_hrsq(rest, line), do: {:ok, nil, rest, line}

  defp parse_optional_participants(<<":79:/HFPI/", rest::binary>>, line) do
    with {:ok, fpi, <<":79:/HDPI/", rest::binary>>} <- Cursor.max_an(rest, 5),
         {:ok, dpi, rest} <- Cursor.max_an(rest, 5) do
      {:ok, fpi, dpi, rest, line + 2}
    else
      _ -> :error
    end
  end

  defp parse_optional_participants(<<":79:/HDPI/", _::binary>>, _line), do: :error
  defp parse_optional_participants(rest, line), do: {:ok, nil, nil, rest, line}

  @doc """
  Validates a parsed `%FtDexParser.CrestHeader{}` against message-specific rules.

  ## Options

    * `:type` (required) - expected 4-letter sub-message type (e.g. `"LPPP"`).
    * `:versions` (required) - list of supported integer versions (e.g. `[1]`).
    * `:direction` (required) - `:request` (forbids `:79:/HRSQ/`) or `:response`
      (requires `:79:/HRSQ/`).
    * `:participant_id` - `:required`, `:optional` (default), or `:forbidden`.
    * `:line` - fallback line number for error reporting.
  """
  @spec validate(t(), keyword()) :: :ok | {:error, Error.t()}
  def validate(%__MODULE__{} = header, opts) do
    expected_type = Keyword.fetch!(opts, :type)
    versions = Keyword.fetch!(opts, :versions)
    direction = Keyword.fetch!(opts, :direction)
    participant_id = Keyword.get(opts, :participant_id, :optional)
    line = Keyword.get(opts, :line)

    with :ok <- check_type(header, expected_type, line),
         :ok <- check_version(header, versions, line),
         :ok <- check_direction(header, direction, line) do
      check_participant_id(header, participant_id, line)
    end
  end

  defp check_type(%__MODULE__{sub_message_type: type}, type, _line), do: :ok

  defp check_type(%__MODULE__{sub_message_type: other, item_number: item}, expected, line) do
    {:error,
     Error.new(
       :invalid_message_type,
       "expected #{expected} sub-message, got #{inspect(other)}",
       line: line,
       field: ":79:/HSMT/",
       item_number: item
     )}
  end

  defp check_version(
         %__MODULE__{version: version, item_number: item, sub_message_type: type},
         versions,
         line
       ) do
    if version in versions do
      :ok
    else
      allowed = versions |> Enum.map(&Integer.to_string/1) |> Enum.join(" or ")

      {:error,
       Error.new(
         :unsupported_version,
         "unsupported #{type} version #{version}; expected #{allowed}",
         line: line,
         field: ":79:/HVRN/",
         item_number: item
       )}
    end
  end

  defp check_direction(
         %__MODULE__{item_response_number: nil, item_number: item, sub_message_type: type},
         :response,
         line
       ) do
    {:error,
     Error.new(
       :missing_item_response_number,
       "#{type} is a response message and requires :79:/HRSQ/ in the CREST Header (Section 3.3.2)",
       line: line,
       field: ":79:/HRSQ/",
       item_number: item
     )}
  end

  defp check_direction(
         %__MODULE__{item_response_number: n, item_number: item, sub_message_type: type},
         :request,
         line
       )
       when not is_nil(n) do
    {:error,
     Error.new(
       :unexpected_item_response_number,
       "#{type} is a request/action message and must omit :79:/HRSQ/ in the CREST Header (Section 3.3.2)",
       line: line,
       field: ":79:/HRSQ/",
       item_number: item
     )}
  end

  defp check_direction(_header, _direction, _line), do: :ok

  defp check_participant_id(
         %__MODULE__{
           data_participant_id: dpi,
           function_participant_id: fpi,
           item_number: item,
           sub_message_type: type
         },
         :required,
         line
       )
       when is_nil(dpi) or is_nil(fpi) do
    {:error,
     Error.new(
       :missing_mandatory_field,
       "#{type} requires :79:/HFPI/ and :79:/HDPI/ in the CREST Header",
       line: line,
       field: ":79:/HDPI/",
       item_number: item
     )}
  end

  defp check_participant_id(
         %__MODULE__{
           data_participant_id: dpi,
           function_participant_id: fpi,
           item_number: item,
           sub_message_type: type
         },
         :forbidden,
         line
       )
       when not is_nil(dpi) or not is_nil(fpi) do
    {:error,
     Error.new(
       :unexpected_field,
       "#{type} must omit :79:/HFPI/ and :79:/HDPI/ in the CREST Header",
       line: line,
       field: ":79:/HDPI/",
       item_number: item
     )}
  end

  defp check_participant_id(_header, _mode, _line), do: :ok

  defp validate_participant_pair(attrs, line) do
    has_fpi? = Map.has_key?(attrs, :function_participant_id)
    has_dpi? = Map.has_key?(attrs, :data_participant_id)

    cond do
      has_fpi? == has_dpi? ->
        :ok

      has_fpi? ->
        {:error,
         Error.new(
           :missing_mandatory_field,
           ":79:/HFPI/ is present without matching :79:/HDPI/ (Section 3.3.2)",
           line: line,
           field: ":79:/HDPI/",
           item_number: attrs.item_number
         )}

      true ->
        {:error,
         Error.new(
           :missing_mandatory_field,
           ":79:/HDPI/ is present without matching :79:/HFPI/ (Section 3.3.2)",
           line: line,
           field: ":79:/HFPI/",
           item_number: attrs.item_number
         )}
    end
  end
end
