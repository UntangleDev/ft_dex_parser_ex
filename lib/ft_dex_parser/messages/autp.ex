defmodule FtDexParser.Messages.AUTP do
  @moduledoc """
  Parser and struct for `AUTP` (versions `001` and `002`) — Unmatched Transaction Response
  (Template `CT0039`, Chapter 18.4.7 / 18.4.9 of FTDex V29.0).

  Returned by CREST in response to `AUTQ` (`001` or `002`) for each unmatched open transaction. Both versions share the same wire template; version `002` includes complex deliveries.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.{ABTP, ASMP, CT0018, CT0020}

  @enforce_keys [
    :header,
    :intended_settlement_date,
    :transaction_id,
    :transaction_type,
    :party_transaction_status,
    :counterparty_transaction_status,
    :transaction_status
  ]
  defstruct [
    :header,
    :counterparty_id,
    :intended_settlement_date,
    :transaction_id,
    :transaction_reference,
    :transaction_type,
    :party_transaction_status,
    :counterparty_transaction_status,
    :transaction_status,
    :isin,
    :stock_debit_or_credit,
    :quantity,
    :consideration,
    :cash_debit_or_credit
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          counterparty_id: String.t() | nil,
          intended_settlement_date: Date.t(),
          transaction_id: String.t(),
          transaction_reference: String.t() | nil,
          transaction_type: String.t(),
          party_transaction_status: String.t(),
          counterparty_transaction_status: String.t(),
          transaction_status: String.t(),
          isin: String.t() | nil,
          stock_debit_or_credit: String.t() | nil,
          quantity: Decimal.t() | nil,
          consideration: Money.t() | nil,
          cash_debit_or_credit: String.t() | nil
        }

  @template [
    {{"79", "ICOP"}, :counterparty_id, :optional, {:max_an, 5}},
    {{"79", "EISD"}, :intended_settlement_date, :required, :date},
    {{"79", "ITXN"}, :transaction_id, :required, {:max_an, 16}},
    {{"20", nil}, :transaction_reference, :optional, {:max_Q, 16}},
    {{"79", "CTXT"}, :transaction_type, :required,
     {:enum, {:fixed_a, 3}, CT0018.transaction_types()}},
    {{"79", "CPTS"}, :party_transaction_status, :required,
     {:enum, {:fixed_a, 1}, CT0020.party_transaction_statuses()}},
    {{"79", "CCTS"}, :counterparty_transaction_status, :required,
     {:enum, {:fixed_a, 1}, CT0020.party_transaction_statuses()}},
    {{"79", "CTXS"}, :transaction_status, :required,
     {:enum, {:fixed_a, 1}, ABTP.transaction_statuses()}},
    {{"35B", nil}, :isin, :optional, :isin},
    {{"79", "CSDC"}, :stock_debit_or_credit, :optional,
     {:enum, {:max_a, 6}, ASMP.debit_or_credit_values()}},
    {{"35A", nil}, :quantity, :optional, {:decimal, 15}},
    {{"32B", nil}, :consideration, :optional, :unsigned_amount},
    {{"79", "CCDC"}, :cash_debit_or_credit, :optional,
     {:enum, {:max_a, 6}, ASMP.debit_or_credit_values()}}
  ]

  @doc false
  def __template__(version) when version in [1, 2], do: @template

  @doc """
  Parses an `AUTP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "AUTP",
             versions: [1, 2],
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
          sub_message_type: "AUTP",
          version: version,
          item_response_number: rsq,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when version in [1, 2] and not is_nil(rsq) and not is_nil(fpi) and not is_nil(dpi) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
