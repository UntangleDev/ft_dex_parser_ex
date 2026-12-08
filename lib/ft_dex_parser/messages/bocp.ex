defmodule FtDexParser.Messages.BOCP do
  @moduledoc """
  Parser and struct for `BOCP` (version `001`) — Open Transaction Cash Balance Response
  (Template `CT0038`, Chapter 18.3.3 of FTDex V29.0).

  Returned by CREST in response to `BOCQ` with matched/unmatched debit and credit cash balances per currency and stock account (or unattributable cash). `account_id` (`:83C:`) is marked `Y/N`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.CT0001

  @enforce_keys [
    :header,
    :unattributable_cash,
    :matched_debit_cash_balance,
    :matched_credit_cash_balance,
    :unmatched_debit_cash_balance,
    :unmatched_credit_cash_balance
  ]
  defstruct [
    :header,
    :security_category_id,
    :account_id,
    :isin,
    :unattributable_cash,
    :matched_debit_cash_balance,
    :matched_credit_cash_balance,
    :unmatched_debit_cash_balance,
    :unmatched_credit_cash_balance
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          security_category_id: String.t() | nil,
          account_id: String.t() | nil,
          isin: String.t() | nil,
          unattributable_cash: boolean(),
          matched_debit_cash_balance: Money.t(),
          matched_credit_cash_balance: Money.t(),
          unmatched_debit_cash_balance: Money.t(),
          unmatched_credit_cash_balance: Money.t()
        }

  @template [
    {{"79", "CSCI"}, :security_category_id, :optional,
     {:enum, {:max_an, 3}, CT0001.security_categories()}},
    {{"83C", nil}, :account_id, :required_nullable, {:max_s, 8}},
    {{"35B", nil}, :isin, :optional, :isin},
    {{"79", "FUAC"}, :unattributable_cash, :required, :flag},
    {{"79", "VMDC"}, :matched_debit_cash_balance, :required, :unsigned_amount},
    {{"79", "VMCC"}, :matched_credit_cash_balance, :required, :unsigned_amount},
    {{"79", "VUDC"}, :unmatched_debit_cash_balance, :required, :unsigned_amount},
    {{"79", "VUCC"}, :unmatched_credit_cash_balance, :required, :unsigned_amount}
  ]

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `BOCP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "BOCP",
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
          sub_message_type: "BOCP",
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
