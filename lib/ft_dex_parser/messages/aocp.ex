defmodule FtDexParser.Messages.AOCP do
  @moduledoc """
  Parser and struct for `AOCP` (version `001`) — Open Collateral Returns
  Response (Template `CT0005`, Chapter 17.3.8 of FTDex V29.0).

  Returned by CREST in response to `AOCQ` with expected future postings
  resulting from the settlement of overnight DBV returns, term DBV returns, and
  repo returns. `account_id` (`:83C:`) is marked `Y/N`: the tag is mandatory,
  an empty value decodes to `nil`, and all-space CREST undesignated account IDs
  are preserved verbatim.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.{ASMP, CT0018}

  @enforce_keys [
    :header,
    :participant_id,
    :isin,
    :transaction_id,
    :debit_or_credit,
    :quantity,
    :counterparty_id,
    :transaction_type,
    :origin_transaction_id
  ]
  defstruct [
    :header,
    :participant_id,
    :account_id,
    :isin,
    :transaction_id,
    :transaction_reference,
    :debit_or_credit,
    :quantity,
    :counterparty_id,
    :intended_settlement_date,
    :consideration,
    :transaction_type,
    :origin_transaction_id
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          participant_id: String.t(),
          account_id: String.t() | nil,
          isin: String.t(),
          transaction_id: String.t(),
          transaction_reference: String.t() | nil,
          debit_or_credit: String.t(),
          quantity: Decimal.t(),
          counterparty_id: String.t(),
          intended_settlement_date: Date.t() | nil,
          consideration: Money.t() | nil,
          transaction_type: String.t(),
          origin_transaction_id: String.t()
        }

  @template [
    {{"79", "IPRT"}, :participant_id, :required, {:max_an, 5}},
    {{"83C", nil}, :account_id, :required_nullable, {:max_s, 8}},
    {{"35B", nil}, :isin, :required, :isin},
    {{"79", "ITXN"}, :transaction_id, :required, {:max_an, 16}},
    {{"20", nil}, :transaction_reference, :optional, {:max_Q, 16}},
    {{"23", nil}, :debit_or_credit, :required,
     {:enum, {:max_a, 6}, ASMP.debit_or_credit_values()}},
    {{"35A", nil}, :quantity, :required, {:decimal, 15}},
    {{"79", "ICOP"}, :counterparty_id, :required, {:max_an, 5}},
    {{"79", "EISD"}, :intended_settlement_date, :optional, :date},
    {{"32B", nil}, :consideration, :optional, :unsigned_amount},
    {{"79", "CTXT"}, :transaction_type, :required,
     {:enum, {:fixed_a, 3}, CT0018.transaction_types()}},
    {{"79", "IOTX"}, :origin_transaction_id, :required, {:max_an, 16}}
  ]

  defdelegate debit_or_credit_values(), to: ASMP
  defdelegate transaction_types(), to: CT0018

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses an `AOCP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "AOCP",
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
          sub_message_type: "AOCP",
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
