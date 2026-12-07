defmodule FtDexParser.Messages.BFGP do
  @moduledoc """
  Parser and struct for `BFGP` (version `001`) — Funds Group 1 and 2 Balance
  Response (Template `CT0216`, Chapter 17.6.2 of FTDex V29.0).

  Returned by CREST in response to `BFGQ` with the total funds unit balance
  (`:79:/V12T/`), optional registrar-supplied Group 1 (`:79:/VG1B/`) and Group
  2 (`:79:/VG2B/`) unit breakdown, and the date (`:79:/EGBD/`) that the group
  breakdown relates to.

  `data_participant_id` (`:79:/HDPI/`, paired with `:79:/HFPI/`) is optional in
  the CREST Header. `account_id` (`:83C:`) is marked `Y/N`: the tag is
  mandatory, an empty value decodes to `nil`, and all-space CREST undesignated
  account IDs are preserved verbatim.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [
    :header,
    :balance_date,
    :participant_id,
    :isin,
    :group_1_group_2_balance_total,
    :group_balances_date
  ]
  defstruct [
    :header,
    :balance_date,
    :participant_id,
    :account_id,
    :isin,
    :group_1_group_2_balance_total,
    :group_1_balance,
    :group_2_balance,
    :group_balances_date
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          balance_date: Date.t(),
          participant_id: String.t(),
          account_id: String.t() | nil,
          isin: String.t(),
          group_1_group_2_balance_total: Decimal.t(),
          group_1_balance: Decimal.t() | nil,
          group_2_balance: Decimal.t() | nil,
          group_balances_date: Date.t()
        }

  @template [
    {{"67A", nil}, :balance_date, :required, :date},
    {{"79", "IPRT"}, :participant_id, :required, {:max_an, 5}},
    {{"83C", nil}, :account_id, :required_nullable, {:max_s, 8}},
    {{"35B", nil}, :isin, :required, :isin},
    {{"79", "V12T"}, :group_1_group_2_balance_total, :required, :signed_quantity},
    {{"79", "VG1B"}, :group_1_balance, :optional, :signed_quantity},
    {{"79", "VG2B"}, :group_2_balance, :optional, :signed_quantity},
    {{"79", "EGBD"}, :group_balances_date, :required, :date}
  ]

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `BFGP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "BFGP",
             versions: [1],
             direction: :response,
             participant_id: :optional,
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
          sub_message_type: "BFGP",
          version: 1,
          item_response_number: rsq
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
