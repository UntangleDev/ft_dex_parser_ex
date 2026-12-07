defmodule FtDexParser.Messages.APYN do
  @moduledoc """
  Parser and struct for `APYN` (version `001`) — Payment Input (Template `CT0020`,
  Chapter 10.2.18 of FTDex V29.0).

  Used by receiving agents to deliver income distribution benefits together with optional tax voucher details.

  Note: `tax_rate` (`:79:/VTXR/`, Annex A2.1754) is decoded with the File
  Transfer decimal comma (`{:fixed_decimal, 3, 2}`) per Section 3.5.7.2.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.CT0020
  alias FtDexParser.Messages.CT0020.{CashMovement, Participant, StockMovement}

  @enforce_keys [
    :header,
    :transaction_reference,
    :intended_settlement_date,
    :participants,
    :stock_movements,
    :cash_movements,
    :corporate_action_number,
    :corporate_action_isin,
    :payment_date,
    :holding_on_record_date,
    :dividend_rate
  ]
  defstruct [
    :header,
    :transaction_reference,
    :intended_settlement_date,
    :participant_note,
    :priority,
    :corporate_action_number,
    :corporate_action_isin,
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
    :charge_amount,
    participants: [],
    stock_movements: [],
    cash_movements: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_reference: String.t(),
          intended_settlement_date: Date.t(),
          participant_note: String.t() | nil,
          priority: non_neg_integer() | nil,
          participants: [Participant.t()],
          stock_movements: [StockMovement.t()],
          cash_movements: [CashMovement.t()],
          corporate_action_number: non_neg_integer(),
          corporate_action_isin: String.t(),
          payment_date: Date.t(),
          tax_voucher_base_currency: String.t() | nil,
          exchange_rate: Decimal.t() | nil,
          holding_on_record_date: Decimal.t(),
          dividend_rate: Decimal.t(),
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

  @template CT0020.build_template([
              {:transaction_reference, :required},
              {:intended_settlement_date, :required},
              {:participant_note, :optional},
              {:priority, :optional},
              {:block, :participants, 1,
               [
                 {:participant_id, :required},
                 {:shared_note, :optional},
                 {:account_id, :required_nullable},
                 {:nationality_declaration, :optional}
               ]},
              {:block, :stock_movements, 0,
               [
                 {:debit_party_stock_id, :optional_nullable},
                 {:credit_party_stock_id, :optional_nullable},
                 {:isin, :required},
                 {:quantity, :required}
               ]},
              {:block, :cash_movements, 0,
               [
                 {:debit_party_cash_id, :optional_nullable},
                 {:credit_party_cash_id, :optional_nullable},
                 {:consideration, :required},
                 {:cash_movement_type, :required},
                 {:payment_type, :optional}
               ]},
              {:corporate_action_number, :required},
              {:corporate_action_isin, :required},
              {:payment_date, :required},
              {:tax_voucher_base_currency, :optional},
              {:exchange_rate, :optional},
              {:holding_on_record_date, :required},
              {:dividend_rate, :required},
              {:gross_dividend_payable, :optional},
              {:tax_credit_or_deducted, :optional},
              {:withholding_tax, :optional},
              {:withholding_tax_rate, :optional},
              {:tax_rate, :optional},
              {:notional_tax, :optional},
              {:scrip_drip_price, :optional},
              {:cash_brought_forward, :optional},
              {:notional_dividend_payable, :optional},
              {:cost_of_shares_allotted, :optional},
              {:cash_carried_forward, :optional},
              {:bargain_date, :optional},
              {:bargain_settlement_date, :optional},
              {:stamp_amount, :optional},
              {:charge_amount, :optional}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses an `APYN` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "APYN",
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
      {:ok,
       struct!(
         __MODULE__,
         Map.put(attrs, :header, header)
         |> CT0020.cast_blocks([:participants, :stock_movements, :cash_movements])
       )}
    end
  end

  Compiler.defbody(:parse_body, @template,
    blocks: %{
      participants: {:struct, Participant},
      stock_movements: {:struct, StockMovement},
      cash_movements: {:struct, CashMovement}
    }
  )

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "APYN",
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
