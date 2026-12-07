defmodule FtDexParser.Trailer do
  @moduledoc """
  File transfer trailer sub-message (`ZTLR`), per Section 3.2.3.
  """

  alias FtDexParser.{Cursor, Error, Field, Template, Types}

  @valid_modes Map.keys(Types.modes()) |> Enum.sort()

  @enforce_keys [:sub_message_type, :version, :mode, :item_number, :item_count]
  defstruct [:sub_message_type, :version, :mode, :item_number, :item_count]

  @type t :: %__MODULE__{
          sub_message_type: String.t(),
          version: non_neg_integer(),
          mode: String.t(),
          item_number: non_neg_integer(),
          item_count: non_neg_integer()
        }

  @template [
    {{"79", "HSMT"}, :sub_message_type, :required, {:fixed_a, 4}},
    {{"79", "HVRN"}, :version, :required, {:fixed_n, 3}},
    {{"79", "HMDE"}, :mode, :required, {:enum, {:fixed_a, 1}, Types.modes()}},
    {{"79", "HSEQ"}, :item_number, :required, {:fixed_n, 8}},
    {{"79", "NFTC"}, :item_count, :required, {:fixed_n, 8}}
  ]

  @doc """
  Parses a `ZTLR` sub-message from a list of tokenized fields.
  """
  @spec parse([Field.t()]) :: {:ok, t()} | {:error, Error.t()}
  def parse([%Field{tag: "79", codeword: "HSMT", value: "ZTLR"} | _] = fields) do
    with {:ok, attrs} <- Template.parse(fields, @template) do
      {:ok, struct!(__MODULE__, attrs)}
    end
  end

  def parse([%Field{} = first | _]) do
    {:error,
     Error.new(
       :invalid_trailer,
       "expected file transfer trailer ZTLR, got #{inspect(first.value)}",
       line: first.line,
       field: Field.format_key(first)
     )}
  end

  def parse([]) do
    {:error, Error.new(:invalid_trailer, "missing file transfer trailer ZTLR")}
  end

  @doc false
  def parse_bin(<<":79:/HSMT/ZTLR\r\n:79:/HVRN/", rest::binary>>, line) do
    with {:ok, version, <<":79:/HMDE/", rest::binary>>} <- Cursor.fixed_n(rest, 3),
         {:ok, mode, <<":79:/HSEQ/", rest::binary>>} when mode in @valid_modes <-
           Cursor.fixed_a(rest, 1),
         {:ok, item_number, <<":79:/NFTC/", rest::binary>>} <- Cursor.fixed_n(rest, 8),
         {:ok, item_count, rest} <- Cursor.fixed_n(rest, 8) do
      trailer = %__MODULE__{
        sub_message_type: "ZTLR",
        version: version,
        mode: mode,
        item_number: item_number,
        item_count: item_count
      }

      {:ok, trailer, rest, line + 5}
    else
      _ -> :error
    end
  end

  def parse_bin(_, _line), do: :error
end
