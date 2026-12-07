defmodule FtDexParser.Messages.BSCP do
  @moduledoc """
  Parser and struct for `BSCP` (version `001`) — Changed Balance Response
  (Template `CT0003`, Chapter 17.2.14 of FTDex V29.0).

  Returned by CREST in response to `BSCQ` with balance details for accounts
  whose balance changed on the specified date. `account_id` (`:83C:`) is marked
  `Y/N` and `escrow_account_id` (`:79:/UEWA/`) is marked `O/P`; empty values
  decode to `nil` while all-space CREST undesignated account IDs are preserved
  verbatim.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0020

  @enforce_keys [
    :header,
    :balance_date,
    :isin,
    :balance_type,
    :balance
  ]
  defstruct [
    :header,
    :balance_date,
    :escrow_account_id,
    :escrow_agent_id,
    :account_id,
    :isin,
    :balance_type,
    :balance,
    :intended_settlement_date,
    :stock_deposit_link_drop_number
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          balance_date: Date.t(),
          escrow_account_id: String.t() | nil,
          escrow_agent_id: String.t() | nil,
          account_id: String.t() | nil,
          isin: String.t(),
          balance_type: String.t(),
          balance: Decimal.t(),
          intended_settlement_date: Date.t() | nil,
          stock_deposit_link_drop_number: non_neg_integer() | nil
        }

  @template [
    {{"67A", nil}, :balance_date, :required, :date},
    {{"79", "UEWA"}, :escrow_account_id, :optional_nullable, {:max_s, 8}},
    {{"79", "IEWG"}, :escrow_agent_id, :optional, {:max_an, 5}},
    {{"83C", nil}, :account_id, :required_nullable, {:max_s, 8}},
    {{"35B", nil}, :isin, :required, :isin},
    {{"79", "CBLT"}, :balance_type, :required, {:enum, {:fixed_a, 1}, CT0020.balance_types()}},
    {{"60B", nil}, :balance, :required, :signed_quantity},
    {{"79", "EISD"}, :intended_settlement_date, :optional, :date},
    {{"79", "NSDN"}, :stock_deposit_link_drop_number, :optional, {:max_n, 4}}
  ]

  defdelegate balance_types(), to: CT0020

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `BSCP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "BSCP",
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
          sub_message_type: "BSCP",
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
