defmodule FtDexParser.Messages.CT0212 do
  @moduledoc """
  Shared repeating-block struct, Annex A component definitions, and code tables
  for **Chapter 30 — Transaction Report Messages** (Templates `CT0209`,
  `CT0210`, `CT0211`, `CT0212`, and `CT0213` of FTDex V29.0).
  """

  alias FtDexParser.Messages.{CT0007, CT0020}

  defmodule Selection do
    @moduledoc """
    A single transaction report selector inside the `selections` repeating block
    of `ATRQ` (Template `CT0211`, Chapter 30.2 of FTDex V29.0).
    """

    @enforce_keys [:transaction_reference_number, :fca_report_status]
    defstruct [:transaction_reference_number, :fca_report_status]

    @type t :: %__MODULE__{
            transaction_reference_number: String.t(),
            fca_report_status: String.t()
          }
  end

  # Annex A2.612 FCA REPORT STATUS (:79:/CFRT/, 1a)
  @fca_report_statuses %{
    "C" => "Cancellation",
    "N" => "New"
  }

  # Annex A2.1861 TRANSACTION REPORT STATUS (:79:/CTRP/, 1a)
  @transaction_report_statuses %{
    "I" => "Input",
    "X" => "Rejected by CREST",
    "S" => "Sent",
    "R" => "Reported",
    "Y" => "Rejected by FCA",
    "D" => "Deleted",
    "P" => "Cancel Pending",
    "C" => "Cancelled",
    "Z" => "Cancellation Rejected"
  }

  # Annex A2.609 FCA BUY SELL INDICATOR (:79:/CFBS/, 1a)
  @fca_buy_sell_indicators %{
    "B" => "Buy",
    "S" => "Sell"
  }

  # Annex A2.1850 TRADING CAPACITY (:79:/CTCP/, 1a)
  @trading_capacities %{
    "A" => "Agency",
    "C" => "Principal cross",
    "P" => "Principal",
    "X" => "Agency cross"
  }

  # Annex A2.753 INSTRUMENT IDENTIFIER TYPE (:79:/CIIT/, 1y)
  @instrument_identifier_types %{
    "I" => "ISIN code",
    "O" => "Any other identification code"
  }

  # Annex A2.610 FCA INSTRUMENT TYPE (:79:/CFIT/, 1a)
  @fca_instrument_types %{
    "A" => "Equity",
    "B" => "Bond or other debt instrument",
    "I" => "Index or basket",
    "O" => "Option",
    "X" => "Other"
  }

  # Annex A2.507 DERIVATIVE TYPE (:79:/CDRV/, 1a)
  @derivative_types %{
    "D" => "Contract for difference",
    "F" => "Future",
    "O" => "Option",
    "S" => "Other types of swap agreements",
    "W" => "Warrant",
    "X" => "Spreadbet",
    "Z" => "Credit default swap"
  }

  # Annex A2.1301 PUT CALL IDENTIFIER (:79:/CPCI/, 1a)
  @put_call_identifiers %{
    "C" => "Call",
    "P" => "Put"
  }

  # Annex A2.285 COUNTERPARTY CODE TYPE (:79:/CCUC/, 1a) &
  # Annex A2.220 CLIENT CODE TYPE (:79:/CCLT/, 1a)
  @party_code_types %{
    "B" => "BIC",
    "I" => "Firm internal reference code",
    "R" => "FRN"
  }

  defdelegate reporting_firm_code_types(), to: CT0007
  defdelegate dealing_capacities(), to: CT0020

  @doc "Valid `:79:/CFRT/` FCA report status codes (Annex A2.612)."
  @spec fca_report_statuses() :: %{String.t() => String.t()}
  def fca_report_statuses, do: @fca_report_statuses

  @doc "Valid `:79:/CTRP/` transaction report status codes (Annex A2.1861)."
  @spec transaction_report_statuses() :: %{String.t() => String.t()}
  def transaction_report_statuses, do: @transaction_report_statuses

  @doc "Valid `:79:/CFBS/` FCA buy/sell indicator codes (Annex A2.609)."
  @spec fca_buy_sell_indicators() :: %{String.t() => String.t()}
  def fca_buy_sell_indicators, do: @fca_buy_sell_indicators

  @doc "Valid `:79:/CTCP/` trading capacity codes (Annex A2.1850)."
  @spec trading_capacities() :: %{String.t() => String.t()}
  def trading_capacities, do: @trading_capacities

  @doc "Valid `:79:/CIIT/` instrument identifier type codes (Annex A2.753)."
  @spec instrument_identifier_types() :: %{String.t() => String.t()}
  def instrument_identifier_types, do: @instrument_identifier_types

  @doc "Valid `:79:/CFIT/` FCA instrument type codes (Annex A2.610)."
  @spec fca_instrument_types() :: %{String.t() => String.t()}
  def fca_instrument_types, do: @fca_instrument_types

  @doc "Valid `:79:/CDRV/` derivative type codes (Annex A2.507)."
  @spec derivative_types() :: %{String.t() => String.t()}
  def derivative_types, do: @derivative_types

  @doc "Valid `:79:/CPCI/` put/call identifier codes (Annex A2.1301)."
  @spec put_call_identifiers() :: %{String.t() => String.t()}
  def put_call_identifiers, do: @put_call_identifiers

  @doc "Valid `:79:/CCUC/` counterparty code types (Annex A2.285)."
  @spec counterparty_code_types() :: %{String.t() => String.t()}
  def counterparty_code_types, do: @party_code_types

  @doc "Valid `:79:/CCLT/` client code types (Annex A2.220)."
  @spec client_code_types() :: %{String.t() => String.t()}
  def client_code_types, do: @party_code_types

  @fields %{
    transaction_reference_number: {{"79", "ITRN"}, {:max_y, 40}},
    fca_report_status: {{"79", "CFRT"}, {:enum, {:fixed_a, 1}, @fca_report_statuses}},
    transaction_report_status:
      {{"79", "CTRP"}, {:enum, {:fixed_a, 1}, @transaction_report_statuses}},
    creation_date: {{"79", "ECDT"}, :date},
    status_changed_timestamp: {{"79", "SSCH"}, :timestamp},
    reporting_firm_identification: {{"79", "IRFI"}, {:max_an, 11}},
    reporting_firm_code_type:
      {{"79", "CRFC"}, {:enum, {:fixed_a, 1}, CT0007.reporting_firm_code_types()}},
    fca_trading_date: {{"79", "EFTD"}, {:max_y, 10}},
    fca_trading_time: {{"79", "TFTT"}, {:max_y, 8}},
    fca_buy_sell_indicator: {{"79", "CFBS"}, {:enum, {:fixed_a, 1}, @fca_buy_sell_indicators}},
    trading_capacity: {{"79", "CTCP"}, {:enum, {:fixed_a, 1}, @trading_capacities}},
    instrument_identification: {{"79", "IIST"}, {:max_an, 12}},
    instrument_identifier_type:
      {{"79", "CIIT"}, {:enum, {:max_y, 1}, @instrument_identifier_types}},
    instrument_description: {{"79", "DINS"}, {:max_y, 120}},
    underlying_instrument_identification: {{"79", "IUII"}, {:max_an, 12}},
    fca_instrument_type: {{"79", "CFIT"}, {:enum, {:fixed_a, 1}, @fca_instrument_types}},
    maturity_exercise_delivery_date: {{"79", "EMED"}, {:max_y, 10}},
    derivative_type: {{"79", "CDRV"}, {:enum, {:fixed_a, 1}, @derivative_types}},
    put_call_identifier: {{"79", "CPCI"}, {:enum, {:fixed_a, 1}, @put_call_identifiers}},
    strike_price: {{"79", "VSTK"}, {:fixed_decimal, 13, 5}},
    price_multiplier: {{"79", "NPMX"}, {:fixed_decimal, 13, 5}},
    unit_price: {{"79", "VUTP"}, {:signed_fixed_decimal, 13, 5}},
    price_notation: {{"79", "CPNT"}, {:fixed_a, 3}},
    fca_quantity: {{"79", "VFQY"}, {:fixed_decimal, 13, 5}},
    counterparty_code: {{"79", "DCPC"}, {:max_an, 40}},
    counterparty_code_type: {{"79", "CCUC"}, {:enum, {:fixed_a, 1}, @party_code_types}},
    venue_identification: {{"79", "IVNI"}, {:max_Y, 11}},
    client_code: {{"79", "DCLC"}, {:max_an, 40}},
    client_code_type: {{"79", "CCLT"}, {:enum, {:fixed_a, 1}, @party_code_types}},
    settlement_firm_id: {{"79", "ISFI"}, {:max_an, 11}},
    buying_client_id_shared: {{"79", "DBCS"}, {:max_x, 30}},
    selling_client_id_shared: {{"79", "DSCS"}, {:max_x, 30}},
    account_id: {{"83C", nil}, {:max_s, 8}},
    trade_date: {{"31P", nil}, :date},
    trade_time: {{"79", "TTRD"}, :time},
    credit_party_stock_id: {{"79", "ICPS"}, {:max_an, 5}},
    debit_party_stock_id: {{"79", "IDPS"}, {:max_an, 5}},
    sundry_transaction_information: {{"79", "NSTI"}, {:fixed_an, 2}},
    dealing_capacity: {{"79", "CDCP"}, {:enum, {:fixed_a, 1}, CT0020.dealing_capacities()}},
    isin: {{"35B", nil}, :isin},
    trade_price: {{"79", "VTRP"}, :unsigned_amount},
    quantity: {{"35A", nil}, {:decimal, 15}},
    transaction_id: {{"79", "ITXN"}, {:max_an, 16}},
    transaction_reference: {{"20", nil}, {:max_Q, 16}},
    buying_client_id_hidden: {{"79", "DBCH"}, {:max_x, 30}},
    selling_client_id_hidden: {{"79", "DSCH"}, {:max_x, 30}},
    counterparty_settlement_firm_id: {{"79", "ICSB"}, {:max_an, 11}},
    counterparty_id: {{"79", "ICOP"}, {:max_an, 5}},
    report_validation_error: {{"79", "DRVE"}, {:max_y, 120}},
    selection_date: {{"79", "ESEL"}, :date}
  }

  @block_configs %{
    selections: {:struct, Selection},
    report_validation_errors: {:unwrap, :report_validation_error}
  }

  @doc false
  def block_configs, do: @block_configs

  @doc false
  def field(attr, presence) do
    {key, type_spec} = Map.fetch!(@fields, attr)
    {key, attr, presence, type_spec}
  end

  @doc false
  def build_template(entries) do
    Enum.map(entries, fn
      {:block, attr, min_count, item_entries} ->
        {:block, attr, min_count, Enum.map(item_entries, fn {a, p} -> field(a, p) end)}

      {attr, presence} ->
        field(attr, presence)
    end)
  end

  @doc false
  def cast_blocks(attrs, block_names) do
    Enum.reduce(block_names, attrs, fn name, acc ->
      case Map.fetch!(@block_configs, name) do
        {:struct, mod} -> Map.update!(acc, name, &Enum.map(&1, fn m -> struct!(mod, m) end))
        {:unwrap, key} -> Map.update!(acc, name, &Enum.map(&1, fn m -> Map.fetch!(m, key) end))
      end
    end)
  end
end
