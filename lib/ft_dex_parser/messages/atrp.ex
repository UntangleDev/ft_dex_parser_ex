defmodule FtDexParser.Messages.ATRP do
  @moduledoc """
  Parser and struct for `ATRP` (version `001`) — Transaction Report Response
  (Template `CT0212`, Chapter 30.3 of FTDex V29.0).

  Returned by CREST in response to `ATRQ` with full FCA reporting details,
  CREST input fields, and an optional unwrapped `report_validation_errors`
  repeating block (`0+`, up to 10 entries per Section 30.3.1.2).

  Note that `account_id` (`:83C:`) is marked `O` (non-nullable when present),
  and `unit_price` (`:79:/VUTP/`) uses the signed fixed decimal format
  `[N]13n,5n`. The FCA date/time strings `fca_trading_date` (`:79:/EFTD/`,
  `10y`), `fca_trading_time` (`:79:/TFTT/`, `8y`), and
  `maturity_exercise_delivery_date` (`:79:/EMED/`, `10y`) are kept as `y`-set
  strings per Annex A.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.CT0212

  @enforce_keys [
    :header,
    :transaction_reference_number,
    :fca_report_status,
    :transaction_report_status,
    :creation_date,
    :status_changed_timestamp,
    :report_validation_errors
  ]
  defstruct [
    :header,
    :transaction_reference_number,
    :fca_report_status,
    :transaction_report_status,
    :creation_date,
    :status_changed_timestamp,
    :reporting_firm_identification,
    :reporting_firm_code_type,
    :fca_trading_date,
    :fca_trading_time,
    :fca_buy_sell_indicator,
    :trading_capacity,
    :instrument_identification,
    :instrument_identifier_type,
    :instrument_description,
    :underlying_instrument_identification,
    :fca_instrument_type,
    :maturity_exercise_delivery_date,
    :derivative_type,
    :put_call_identifier,
    :strike_price,
    :price_multiplier,
    :unit_price,
    :price_notation,
    :fca_quantity,
    :counterparty_code,
    :counterparty_code_type,
    :venue_identification,
    :client_code,
    :client_code_type,
    :settlement_firm_id,
    :buying_client_id_shared,
    :selling_client_id_shared,
    :account_id,
    :trade_date,
    :trade_time,
    :credit_party_stock_id,
    :debit_party_stock_id,
    :sundry_transaction_information,
    :dealing_capacity,
    :isin,
    :trade_price,
    :quantity,
    :transaction_id,
    :transaction_reference,
    :buying_client_id_hidden,
    :selling_client_id_hidden,
    :counterparty_settlement_firm_id,
    :counterparty_id,
    report_validation_errors: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_reference_number: String.t(),
          fca_report_status: String.t(),
          transaction_report_status: String.t(),
          creation_date: Date.t(),
          status_changed_timestamp: NaiveDateTime.t(),
          reporting_firm_identification: String.t() | nil,
          reporting_firm_code_type: String.t() | nil,
          fca_trading_date: String.t() | nil,
          fca_trading_time: String.t() | nil,
          fca_buy_sell_indicator: String.t() | nil,
          trading_capacity: String.t() | nil,
          instrument_identification: String.t() | nil,
          instrument_identifier_type: String.t() | nil,
          instrument_description: String.t() | nil,
          underlying_instrument_identification: String.t() | nil,
          fca_instrument_type: String.t() | nil,
          maturity_exercise_delivery_date: String.t() | nil,
          derivative_type: String.t() | nil,
          put_call_identifier: String.t() | nil,
          strike_price: Decimal.t() | nil,
          price_multiplier: Decimal.t() | nil,
          unit_price: Decimal.t() | nil,
          price_notation: String.t() | nil,
          fca_quantity: Decimal.t() | nil,
          counterparty_code: String.t() | nil,
          counterparty_code_type: String.t() | nil,
          venue_identification: String.t() | nil,
          client_code: String.t() | nil,
          client_code_type: String.t() | nil,
          settlement_firm_id: String.t() | nil,
          buying_client_id_shared: String.t() | nil,
          selling_client_id_shared: String.t() | nil,
          account_id: String.t() | nil,
          trade_date: Date.t() | nil,
          trade_time: Time.t() | nil,
          credit_party_stock_id: String.t() | nil,
          debit_party_stock_id: String.t() | nil,
          sundry_transaction_information: String.t() | nil,
          dealing_capacity: String.t() | nil,
          isin: String.t() | nil,
          trade_price: Money.t() | nil,
          quantity: Decimal.t() | nil,
          transaction_id: String.t() | nil,
          transaction_reference: String.t() | nil,
          buying_client_id_hidden: String.t() | nil,
          selling_client_id_hidden: String.t() | nil,
          counterparty_settlement_firm_id: String.t() | nil,
          counterparty_id: String.t() | nil,
          report_validation_errors: [String.t()]
        }

  @template CT0212.build_template([
              {:transaction_reference_number, :required},
              {:fca_report_status, :required},
              {:transaction_report_status, :required},
              {:creation_date, :required},
              {:status_changed_timestamp, :required},
              # FCA reporting fields
              {:reporting_firm_identification, :optional},
              {:reporting_firm_code_type, :optional},
              {:fca_trading_date, :optional},
              {:fca_trading_time, :optional},
              {:fca_buy_sell_indicator, :optional},
              {:trading_capacity, :optional},
              {:instrument_identification, :optional},
              {:instrument_identifier_type, :optional},
              {:instrument_description, :optional},
              {:underlying_instrument_identification, :optional},
              {:fca_instrument_type, :optional},
              {:maturity_exercise_delivery_date, :optional},
              {:derivative_type, :optional},
              {:put_call_identifier, :optional},
              {:strike_price, :optional},
              {:price_multiplier, :optional},
              {:unit_price, :optional},
              {:price_notation, :optional},
              {:fca_quantity, :optional},
              {:counterparty_code, :optional},
              {:counterparty_code_type, :optional},
              {:venue_identification, :optional},
              {:client_code, :optional},
              {:client_code_type, :optional},
              # CREST input fields
              {:settlement_firm_id, :optional},
              {:buying_client_id_shared, :optional},
              {:selling_client_id_shared, :optional},
              {:account_id, :optional},
              {:trade_date, :optional},
              {:trade_time, :optional},
              {:credit_party_stock_id, :optional},
              {:debit_party_stock_id, :optional},
              {:sundry_transaction_information, :optional},
              {:dealing_capacity, :optional},
              {:isin, :optional},
              {:trade_price, :optional},
              {:quantity, :optional},
              {:transaction_id, :optional},
              {:transaction_reference, :optional},
              {:buying_client_id_hidden, :optional},
              {:selling_client_id_hidden, :optional},
              {:counterparty_settlement_firm_id, :optional},
              {:counterparty_id, :optional},
              # Error fields (up to 10 occurrences)
              {:block, :report_validation_errors, 0,
               [
                 {:report_validation_error, :required}
               ]}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses an `ATRP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ATRP",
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
      {:ok,
       struct!(
         __MODULE__,
         attrs
         |> Map.put(:header, header)
         |> CT0212.cast_blocks([:report_validation_errors])
       )}
    end
  end

  Compiler.defbody(:parse_body, @template,
    blocks: %{report_validation_errors: {:unwrap, :report_validation_error}}
  )

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "ATRP",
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
