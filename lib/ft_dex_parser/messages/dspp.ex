defmodule FtDexParser.Messages.DSPP do
  @moduledoc """
  Parser and struct for `DSPP` (versions `001` and `002`) — Stock Posting
  Response (Template `CT0005`, Chapter 17.3.2 / 17.3.4 of FTDex V29.0).

  Returned by CREST in response to `DSPQ` (`001` or `002`) with summary
  information for each settled stock movement. Version `002` adds the mandatory
  `transaction_type` (`:79:/CTXT/`) field (omitted and `nil` in version `001`).
  As a result of netting, `quantity` (`:35A:`) may be zero (`"0,"`).

  Per the `CT0005` matrix (page 182 of FTDex V29.0), `escrow_agent_id`
  (`:79:/IEWG/`) precedes `escrow_account_id` (`:79:/UEWA/`) and is marked
  `O/P` (optional nullable), while `escrow_account_id` is marked `O` (optional
  non-empty). `account_id` (`:83C:`) is marked `Y/N`: the tag is mandatory, an
  empty value decodes to `nil`, and all-space CREST undesignated account IDs
  are preserved verbatim.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.{ASMP, CT0018, CT0020}

  @enforce_keys [
    :header,
    :value_timestamp,
    :participant_id,
    :isin,
    :transaction_id,
    :debit_or_credit,
    :quantity,
    :balance_type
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
    :counterparty_id,
    :balance_type,
    :escrow_agent_id,
    :escrow_account_id,
    :stock_deposit_link_drop_number,
    :intended_settlement_date,
    :transaction_type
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
          counterparty_id: String.t() | nil,
          balance_type: String.t(),
          escrow_agent_id: String.t() | nil,
          escrow_account_id: String.t() | nil,
          stock_deposit_link_drop_number: non_neg_integer() | nil,
          intended_settlement_date: Date.t() | nil,
          transaction_type: String.t() | nil
        }

  @template_v2 [
    {{"79", "SVAL"}, :value_timestamp, :required, :timestamp},
    {{"79", "IPRT"}, :participant_id, :required, {:max_an, 5}},
    {{"83C", nil}, :account_id, :required_nullable, {:max_s, 8}},
    {{"35B", nil}, :isin, :required, :isin},
    {{"79", "ITXN"}, :transaction_id, :required, {:max_an, 16}},
    {{"20", nil}, :transaction_reference, :optional, {:max_Q, 16}},
    {{"23", nil}, :debit_or_credit, :required,
     {:enum, {:max_a, 6}, ASMP.debit_or_credit_values()}},
    {{"35A", nil}, :quantity, :required, {:decimal, 15}},
    {{"79", "ICOP"}, :counterparty_id, :optional, {:max_an, 5}},
    {{"79", "CBLT"}, :balance_type, :required, {:enum, {:fixed_a, 1}, CT0020.balance_types()}},
    {{"79", "IEWG"}, :escrow_agent_id, :optional_nullable, {:max_an, 5}},
    {{"79", "UEWA"}, :escrow_account_id, :optional, {:max_s, 8}},
    {{"79", "NSDN"}, :stock_deposit_link_drop_number, :optional, {:max_n, 4}},
    {{"79", "EISD"}, :intended_settlement_date, :optional, :date},
    {{"79", "CTXT"}, :transaction_type, :required,
     {:enum, {:fixed_a, 3}, CT0018.transaction_types()}}
  ]

  @template_v1 Enum.reject(@template_v2, fn {_key, attr, _presence, _type} ->
                 attr == :transaction_type
               end)

  defdelegate balance_types(), to: CT0020
  defdelegate debit_or_credit_values(), to: ASMP
  defdelegate transaction_types(), to: CT0018

  @doc false
  def __template__(1), do: @template_v1
  def __template__(2), do: @template_v2

  @doc """
  Parses a `DSPP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "DSPP",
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
          sub_message_type: "DSPP",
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
          sub_message_type: "DSPP",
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
