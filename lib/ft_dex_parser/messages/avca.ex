defmodule FtDexParser.Messages.AVCA do
  @moduledoc """
  Parser and struct for `AVCA` (version `001`) — Tax Voucher Amend (Template
  `CT0205`, Chapter 15.7.2 of FTDex V29.0).

  Allows the receiving agent for an income distribution to add, amend, or clear
  tax voucher details prior to settlement of the associated transaction. Most
  fields are marked `O/P` (`:optional_nullable`), so empty tags (used to blank
  previously entered values) decode to `nil`, whereas `transaction_id`,
  `transaction_reference`, `payment_date`, `holding_on_record_date`, and
  `dividend_rate` are marked `O` (require data when the tag is present).

  Notes on Annex A formats:

    * `tax_rate` (`:79:/VTXR/`, Annex A2.1754) prints the Interactive notation
      `3n.2n` in the v29.0 PDF without a separate `(ft)` line; per Section
      3.5.7.1(b) and 3.5.7.2, all File Transfer decimals use a mandatory decimal
      comma (`,`), so it is decoded as `{:fixed_decimal, 3, 2}` alongside
      `withholding_tax_rate` (`:79:/VWTR/`, `3n,2n`).
    * `charge_amount` (`:79:/VCGA/`, Annex A2.196) is a Type 1 signed monetary
      amount (`3a[N]15d`), whereas the other monetary fields are Type 2 unsigned
      amounts (`3a15d`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}

  @enforce_keys [:header]
  defstruct [
    :header,
    :transaction_id,
    :transaction_reference,
    :payment_date,
    :tax_voucher_base_currency,
    :exchange_rate,
    :holding_on_record_date,
    :dividend_rate,
    :gross_dividend_payable,
    :tax_credit_or_deducted,
    :withholding_tax,
    :withholding_tax_rate,
    :tax_rate,
    :notional_tax,
    :scrip_drip_price,
    :cash_brought_forward,
    :notional_dividend_payable,
    :cost_of_shares_allotted,
    :cash_carried_forward,
    :bargain_date,
    :bargain_settlement_date,
    :stamp_amount,
    :charge_amount
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_id: String.t() | nil,
          transaction_reference: String.t() | nil,
          payment_date: Date.t() | nil,
          tax_voucher_base_currency: String.t() | nil,
          exchange_rate: Decimal.t() | nil,
          holding_on_record_date: Decimal.t() | nil,
          dividend_rate: Decimal.t() | nil,
          gross_dividend_payable: Money.t() | nil,
          tax_credit_or_deducted: Money.t() | nil,
          withholding_tax: Money.t() | nil,
          withholding_tax_rate: Decimal.t() | nil,
          tax_rate: Decimal.t() | nil,
          notional_tax: Money.t() | nil,
          scrip_drip_price: Money.t() | nil,
          cash_brought_forward: Money.t() | nil,
          notional_dividend_payable: Money.t() | nil,
          cost_of_shares_allotted: Money.t() | nil,
          cash_carried_forward: Money.t() | nil,
          bargain_date: Date.t() | nil,
          bargain_settlement_date: Date.t() | nil,
          stamp_amount: Money.t() | nil,
          charge_amount: Money.t() | nil
        }

  @template [
    {{"79", "ITXN"}, :transaction_id, :optional, {:max_an, 16}},
    {{"20", nil}, :transaction_reference, :optional, {:max_Q, 16}},
    {{"31C", nil}, :payment_date, :optional, :date},
    {{"79", "CTVB"}, :tax_voucher_base_currency, :optional_nullable, {:fixed_a, 3}},
    {{"36", nil}, :exchange_rate, :optional_nullable, {:decimal, 15}},
    {{"79", "VHDG"}, :holding_on_record_date, :optional, {:decimal, 15}},
    {{"79", "VSIR"}, :dividend_rate, :optional, {:decimal, 15}},
    {{"79", "VGDP"}, :gross_dividend_payable, :optional_nullable, :unsigned_amount},
    {{"79", "VTCD"}, :tax_credit_or_deducted, :optional_nullable, :unsigned_amount},
    {{"79", "VWHT"}, :withholding_tax, :optional_nullable, :unsigned_amount},
    {{"79", "VWTR"}, :withholding_tax_rate, :optional_nullable, {:fixed_decimal, 3, 2}},
    {{"79", "VTXR"}, :tax_rate, :optional_nullable, {:fixed_decimal, 3, 2}},
    {{"79", "VNTT"}, :notional_tax, :optional_nullable, :unsigned_amount},
    {{"79", "VSDP"}, :scrip_drip_price, :optional_nullable, :unsigned_amount},
    {{"79", "VCBF"}, :cash_brought_forward, :optional_nullable, :unsigned_amount},
    {{"79", "VNDP"}, :notional_dividend_payable, :optional_nullable, :unsigned_amount},
    {{"79", "VCSA"}, :cost_of_shares_allotted, :optional_nullable, :unsigned_amount},
    {{"79", "VCCF"}, :cash_carried_forward, :optional_nullable, :unsigned_amount},
    {{"79", "EBGD"}, :bargain_date, :optional_nullable, :date},
    {{"79", "EBSD"}, :bargain_settlement_date, :optional_nullable, :date},
    {{"79", "VSTP"}, :stamp_amount, :optional_nullable, :unsigned_amount},
    {{"79", "VCGA"}, :charge_amount, :optional_nullable, :signed_amount}
  ]

  @doc """
  Parses an `AVCA` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "AVCA",
             versions: [1],
             direction: :request,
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
          sub_message_type: "AVCA",
          version: 1,
          item_response_number: nil,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(fpi) and not is_nil(dpi) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
