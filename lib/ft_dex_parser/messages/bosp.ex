defmodule FtDexParser.Messages.BOSP do
  @moduledoc """
  Parser and struct for `BOSP` (version `001`) — Open Transaction Stock Balance Response
  (Template `CT0037`, Chapter 18.2.4 of FTDex V29.0).

  Returned by CREST in response to `BOSQ` with matched/unmatched debit and credit stock balance sums per ISIN. `account_id` (`:83C:`) is marked `Y/N`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0001

  @enforce_keys [
    :header,
    :security_category_id,
    :isin,
    :matched_debit_stock_balance,
    :matched_credit_stock_balance,
    :unmatched_debit_stock_balance,
    :unmatched_credit_stock_balance
  ]
  defstruct [
    :header,
    :security_category_id,
    :account_id,
    :isin,
    :matched_debit_stock_balance,
    :matched_credit_stock_balance,
    :unmatched_debit_stock_balance,
    :unmatched_credit_stock_balance
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          security_category_id: String.t(),
          account_id: String.t() | nil,
          isin: String.t(),
          matched_debit_stock_balance: Decimal.t(),
          matched_credit_stock_balance: Decimal.t(),
          unmatched_debit_stock_balance: Decimal.t(),
          unmatched_credit_stock_balance: Decimal.t()
        }

  @template [
    {{"79", "CSCI"}, :security_category_id, :required,
     {:enum, {:max_an, 3}, CT0001.security_categories()}},
    {{"83C", nil}, :account_id, :required_nullable, {:max_s, 8}},
    {{"35B", nil}, :isin, :required, :isin},
    {{"79", "VMDS"}, :matched_debit_stock_balance, :required, {:decimal, 15}},
    {{"79", "VMCS"}, :matched_credit_stock_balance, :required, {:decimal, 15}},
    {{"79", "VUDS"}, :unmatched_debit_stock_balance, :required, {:decimal, 15}},
    {{"79", "VUCS"}, :unmatched_credit_stock_balance, :required, {:decimal, 15}}
  ]

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `BOSP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "BOSP",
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
          sub_message_type: "BOSP",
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
