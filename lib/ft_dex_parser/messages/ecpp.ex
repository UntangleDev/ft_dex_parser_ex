defmodule FtDexParser.Messages.ECPP do
  @moduledoc """
  Parser and struct for `ECPP` (versions `001` and `002`) — Cash Posting Response
  (Template `CT0013`, Chapter 16.3.4 / 16.3.6 of FTDex V29.0).

  Returned by CREST in response to `ECPQ` (`001` or `002`). Version `002` adds mandatory `transaction_type` (`:79:/CTXT/`). `consideration` may be zero as a result of netting. `account_id` (`:83C:`) is marked `Y/N`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.{ASMP, CT0018, CT0020}

  @enforce_keys [
    :header,
    :participant_id,
    :payment_type,
    :consideration,
    :cash_movement_type,
    :debit_or_credit,
    :value_timestamp,
    :transaction_id
  ]
  defstruct [
    :header,
    :participant_id,
    :payment_type,
    :consideration,
    :cash_movement_type,
    :debit_or_credit,
    :value_timestamp,
    :account_id,
    :counterparty_id,
    :transaction_id,
    :transaction_reference,
    :transaction_type
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          participant_id: String.t(),
          payment_type: String.t(),
          consideration: Money.t(),
          cash_movement_type: String.t(),
          debit_or_credit: String.t(),
          value_timestamp: NaiveDateTime.t(),
          account_id: String.t() | nil,
          counterparty_id: String.t() | nil,
          transaction_id: String.t(),
          transaction_reference: String.t() | nil,
          transaction_type: String.t() | nil
        }

  @template_v1 [
    {{"79", "IPRT"}, :participant_id, :required, {:max_an, 5}},
    {{"79", "CPYT"}, :payment_type, :required, {:enum, {:fixed_a, 1}, CT0020.payment_types()}},
    {{"32B", nil}, :consideration, :required, :unsigned_amount},
    {{"79", "CCMT"}, :cash_movement_type, :required,
     {:enum, {:fixed_a, 1}, CT0020.cash_movement_types()}},
    {{"23", nil}, :debit_or_credit, :required,
     {:enum, {:max_a, 6}, ASMP.debit_or_credit_values()}},
    {{"79", "SVAL"}, :value_timestamp, :required, :timestamp},
    {{"83C", nil}, :account_id, :required_nullable, {:max_s, 8}},
    {{"79", "ICOP"}, :counterparty_id, :optional, {:max_an, 5}},
    {{"79", "ITXN"}, :transaction_id, :required, {:max_an, 16}},
    {{"20", nil}, :transaction_reference, :optional, {:max_Q, 16}}
  ]

  @template_v2 [
    {{"79", "IPRT"}, :participant_id, :required, {:max_an, 5}},
    {{"79", "CPYT"}, :payment_type, :required, {:enum, {:fixed_a, 1}, CT0020.payment_types()}},
    {{"32B", nil}, :consideration, :required, :unsigned_amount},
    {{"79", "CCMT"}, :cash_movement_type, :required,
     {:enum, {:fixed_a, 1}, CT0020.cash_movement_types()}},
    {{"23", nil}, :debit_or_credit, :required,
     {:enum, {:max_a, 6}, ASMP.debit_or_credit_values()}},
    {{"79", "SVAL"}, :value_timestamp, :required, :timestamp},
    {{"83C", nil}, :account_id, :required_nullable, {:max_s, 8}},
    {{"79", "ICOP"}, :counterparty_id, :optional, {:max_an, 5}},
    {{"79", "ITXN"}, :transaction_id, :required, {:max_an, 16}},
    {{"20", nil}, :transaction_reference, :optional, {:max_Q, 16}},
    {{"79", "CTXT"}, :transaction_type, :required,
     {:enum, {:fixed_a, 3}, CT0018.transaction_types()}}
  ]

  defdelegate payment_types(), to: CT0020
  defdelegate cash_movement_types(), to: CT0020
  defdelegate debit_or_credit_values(), to: ASMP
  defdelegate transaction_types(), to: CT0018

  @doc false
  def __template__(1), do: @template_v1
  def __template__(2), do: @template_v2

  @doc """
  Parses an `ECPP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ECPP",
             versions: [1, 2],
             direction: :response,
             participant_id: :required,
             line: fallback_line
           ),
         template = __template__(header.version),
         {:ok, attrs} <-
           Template.parse(body_fields, template,
             item_number: header.item_number,
             fallback_line: fallback_line
           ) do
      {:ok, struct!(__MODULE__, Map.put(attrs, :header, header))}
    end
  end

  Compiler.defbody(:parse_body_v1, @template_v1)
  Compiler.defbody(:parse_body_v2, @template_v2)

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "ECPP",
          version: 1,
          item_response_number: rsq,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) and not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v1(header, bin, line)
  end

  def parse_bin(
        %CrestHeader{
          sub_message_type: "ECPP",
          version: 2,
          item_response_number: rsq,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) and not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v2(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
