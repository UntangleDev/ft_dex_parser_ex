defmodule FtDexParser.Messages.BSCQ do
  @moduledoc """
  Parser and struct for `BSCQ` (version `001`) — Changed Balance Request
  (Template `CT0003`, Chapter 17.2.13 of FTDex V29.0).

  Initiates `BSCP` responses for stock accounts belonging to
  `data_participant_id` whose balance changed on the requested date (or current
  date if `balance_date` is omitted). All three selection criteria are optional
  and may be combined freely (Section 17.2.13.3).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0020

  @enforce_keys [:header]
  defstruct [
    :header,
    :balance_date,
    :isin,
    :balance_type
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          balance_date: Date.t() | nil,
          isin: String.t() | nil,
          balance_type: String.t() | nil
        }

  @template [
    {{"67A", nil}, :balance_date, :optional, :date},
    {{"35B", nil}, :isin, :optional, :isin},
    {{"79", "CBLT"}, :balance_type, :optional, {:enum, {:fixed_a, 1}, CT0020.balance_types()}}
  ]

  defdelegate balance_types(), to: CT0020

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `BSCQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "BSCQ",
             versions: [1],
             direction: :request,
             participant_id: :required,
             line: fallback_line
           ),
         {:ok, attrs} <-
           Template.parse(body_fields, @template,
             item_number: header.item_number,
             fallback_line: fallback_line
           ) do
      {:ok, struct!(__MODULE__, Map.put(attrs, :header, header))}
    end
  end

  Compiler.defbody(:parse_body, @template)

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "BSCQ",
          version: 1,
          item_response_number: nil,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(fpi) and not is_nil(dpi) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
