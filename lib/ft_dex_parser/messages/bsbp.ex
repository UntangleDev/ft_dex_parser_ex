defmodule FtDexParser.Messages.BSBP do
  @moduledoc """
  Parser and struct for `BSBP` (versions `003`, `004`, and `005`) — Stock
  Account Balance Response (Template `CT0003`, Chapter 17.2.2 / 17.2.4 / 17.2.6
  of FTDex V29.0).

  Returned by CREST in response to `BSBQ` (`003`, `004`, or `005`) with the
  requested stock account balances:

    * Version `004` adds `repo_balance_collateral_out` (`:79:/VRTO/`) and
      `repo_balance_collateral_in` (`:79:/VRTI/`).
    * Version `005` further adds `unencumbered_balance` (`:79:/VUCB/`).

  `data_participant_id` (`:79:/HDPI/`, paired with `:79:/HFPI/`) is optional in
  the CREST Header. `account_id` (`:83C:`) is marked `Y/N` and
  `escrow_account_id` (`:79:/UEWA/`) is marked `O/P`; empty values decode to
  `nil` while all-space CREST undesignated account IDs are preserved verbatim.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0020

  @enforce_keys [
    :header,
    :balance_date,
    :participant_id,
    :isin,
    :balance_type,
    :balance
  ]
  defstruct [
    :header,
    :balance_date,
    :escrow_account_id,
    :escrow_agent_id,
    :participant_id,
    :account_id,
    :isin,
    :balance_type,
    :balance,
    :balance_timestamp,
    :repo_balance_scr,
    :repo_balance_collateral_out,
    :repo_balance_collateral_in,
    :unencumbered_balance,
    :intended_settlement_date,
    :stock_deposit_link_drop_number
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          balance_date: Date.t(),
          escrow_account_id: String.t() | nil,
          escrow_agent_id: String.t() | nil,
          participant_id: String.t(),
          account_id: String.t() | nil,
          isin: String.t(),
          balance_type: String.t(),
          balance: Decimal.t(),
          balance_timestamp: NaiveDateTime.t() | nil,
          repo_balance_scr: Decimal.t() | nil,
          repo_balance_collateral_out: Decimal.t() | nil,
          repo_balance_collateral_in: Decimal.t() | nil,
          unencumbered_balance: Decimal.t() | nil,
          intended_settlement_date: Date.t() | nil,
          stock_deposit_link_drop_number: non_neg_integer() | nil
        }

  @v4_only_fields [:repo_balance_collateral_out, :repo_balance_collateral_in]
  @v5_only_fields [:unencumbered_balance]

  @template_v5 [
    {{"67A", nil}, :balance_date, :required, :date},
    {{"79", "UEWA"}, :escrow_account_id, :optional_nullable, {:max_s, 8}},
    {{"79", "IEWG"}, :escrow_agent_id, :optional, {:max_an, 5}},
    {{"79", "IPRT"}, :participant_id, :required, {:max_an, 5}},
    {{"83C", nil}, :account_id, :required_nullable, {:max_s, 8}},
    {{"35B", nil}, :isin, :required, :isin},
    {{"79", "CBLT"}, :balance_type, :required, {:enum, {:fixed_a, 1}, CT0020.balance_types()}},
    {{"60B", nil}, :balance, :required, :signed_quantity},
    {{"79", "SBAL"}, :balance_timestamp, :optional, :timestamp},
    {{"79", "VRPB"}, :repo_balance_scr, :optional, :signed_quantity},
    {{"79", "VRTO"}, :repo_balance_collateral_out, :optional, :signed_quantity},
    {{"79", "VRTI"}, :repo_balance_collateral_in, :optional, :signed_quantity},
    {{"79", "VUCB"}, :unencumbered_balance, :optional, :signed_quantity},
    {{"79", "EISD"}, :intended_settlement_date, :optional, :date},
    {{"79", "NSDN"}, :stock_deposit_link_drop_number, :optional, {:max_n, 4}}
  ]

  @template_v4 Enum.reject(@template_v5, fn {_key, attr, _presence, _type} ->
                 attr in @v5_only_fields
               end)

  @template_v3 Enum.reject(@template_v4, fn {_key, attr, _presence, _type} ->
                 attr in @v4_only_fields
               end)

  defdelegate balance_types(), to: CT0020

  @doc false
  def __template__(3), do: @template_v3
  def __template__(4), do: @template_v4
  def __template__(5), do: @template_v5

  @doc """
  Parses a `BSBP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "BSBP",
             versions: [3, 4, 5],
             direction: :response,
             participant_id: :optional,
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

  Compiler.defbody(:parse_body_v3, @template_v3)
  Compiler.defbody(:parse_body_v4, @template_v4)
  Compiler.defbody(:parse_body_v5, @template_v5)

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "BSBP",
          version: 3,
          item_response_number: rsq
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) do
    parse_body_v3(header, bin, line)
  end

  def parse_bin(
        %CrestHeader{
          sub_message_type: "BSBP",
          version: 4,
          item_response_number: rsq
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) do
    parse_body_v4(header, bin, line)
  end

  def parse_bin(
        %CrestHeader{
          sub_message_type: "BSBP",
          version: 5,
          item_response_number: rsq
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) do
    parse_body_v5(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
