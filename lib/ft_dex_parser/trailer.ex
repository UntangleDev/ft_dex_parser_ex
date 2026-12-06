defmodule FtDexParser.Trailer do
  @moduledoc """
  File transfer trailer sub-message (`ZTLR`), per Section 3.2.3.
  """

  alias FtDexParser.{Error, Field, Template, Types}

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
end
