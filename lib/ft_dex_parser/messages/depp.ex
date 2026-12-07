defmodule FtDexParser.Messages.DEPP do
  @moduledoc """
  Parser and struct for `DEPP` (version `001`) — Escrow Posting Response
  (Template `CT0005`, Chapter 17.3.6 of FTDex V29.0).

  Returned by CREST in response to `DEPQ` with summary details of current-date
  stock postings to escrow accounts under the escrow agent's control.
  `account_id` (`:83C:`) is marked `Y/N` (empty decodes to `nil`, all spaces
  preserved verbatim), whereas `escrow_account_id` (`:79:/UEWA/`) is marked `Y`
  (mandatory non-empty) in `CT0005`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.ASMP

  @enforce_keys [
    :header,
    :value_timestamp,
    :participant_id,
    :isin,
    :transaction_id,
    :debit_or_credit,
    :quantity,
    :escrow_account_id
  ]
  defstruct [
    :header,
    :value_timestamp,
    :participant_id,
    :account_id,
    :isin,
    :transaction_id,
    :transaction_reference,
    :debit_or_credit,
    :quantity,
    :escrow_account_id
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          value_timestamp: NaiveDateTime.t(),
          participant_id: String.t(),
          account_id: String.t() | nil,
          isin: String.t(),
          transaction_id: String.t(),
          transaction_reference: String.t() | nil,
          debit_or_credit: String.t(),
          quantity: Decimal.t(),
          escrow_account_id: String.t()
        }

  @template [
    {{"79", "SVAL"}, :value_timestamp, :required, :timestamp},
    {{"79", "IPRT"}, :participant_id, :required, {:max_an, 5}},
    {{"83C", nil}, :account_id, :required_nullable, {:max_s, 8}},
    {{"35B", nil}, :isin, :required, :isin},
    {{"79", "ITXN"}, :transaction_id, :required, {:max_an, 16}},
    {{"20", nil}, :transaction_reference, :optional, {:max_Q, 16}},
    {{"23", nil}, :debit_or_credit, :required,
     {:enum, {:max_a, 6}, ASMP.debit_or_credit_values()}},
    {{"35A", nil}, :quantity, :required, {:decimal, 15}},
    {{"79", "UEWA"}, :escrow_account_id, :required, {:max_s, 8}}
  ]

  defdelegate debit_or_credit_values(), to: ASMP

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `DEPP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "DEPP",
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
          sub_message_type: "DEPP",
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
