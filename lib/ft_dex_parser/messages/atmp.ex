defmodule FtDexParser.Messages.ATMP do
  @moduledoc """
  Parser and struct for `ATMP` (version `001`) — Tolerance Match Transaction
  Response (Template `CT0040`, Chapter 15.5.3 of FTDex V29.0).

  Returned by CREST in response to `ATMQ`, giving the matched `consideration`
  (`:32B:`) and `original_consideration` (`:79:/VOGC/`) for a transaction that
  matched within tolerance.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.CT0018

  @enforce_keys [
    :header,
    :transaction_id,
    :transaction_reference,
    :transaction_type,
    :intended_settlement_date,
    :consideration,
    :original_consideration
  ]
  defstruct [
    :header,
    :transaction_id,
    :transaction_reference,
    :transaction_type,
    :intended_settlement_date,
    :counterparty_id,
    :consideration,
    :original_consideration
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_id: String.t(),
          transaction_reference: String.t(),
          transaction_type: String.t(),
          intended_settlement_date: Date.t(),
          counterparty_id: String.t() | nil,
          consideration: Money.t(),
          original_consideration: Money.t()
        }

  @template [
    {{"79", "ITXN"}, :transaction_id, :required, {:max_an, 16}},
    {{"20", nil}, :transaction_reference, :required, {:max_Q, 16}},
    {{"79", "CTXT"}, :transaction_type, :required,
     {:enum, {:fixed_a, 3}, CT0018.transaction_types()}},
    {{"79", "EISD"}, :intended_settlement_date, :required, :date},
    {{"79", "ICOP"}, :counterparty_id, :optional, {:max_an, 5}},
    {{"32B", nil}, :consideration, :required, :unsigned_amount},
    {{"79", "VOGC"}, :original_consideration, :required, :unsigned_amount}
  ]

  defdelegate transaction_types(), to: CT0018

  @doc """
  Parses an `ATMP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ATMP",
             versions: [1],
             direction: :response,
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
          sub_message_type: "ATMP",
          version: 1,
          item_response_number: rsq,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) and not is_nil(fpi) and not is_nil(dpi) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
