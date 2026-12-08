defmodule FtDexParser.Messages.CT0031 do
  @moduledoc """
  Shared repeating-block struct, Annex A component definitions, and code tables
  for **Chapter 11 — Deliveries By Value** (Templates `CT0031`, `CT0047`, and
  `CT0215` of FTDex V29.0).
  """

  alias FtDexParser.Messages.{ABTP, CT0018, CT0020}

  defmodule Participant do
    @moduledoc """
    A single participant entry inside the `participants` repeating block of
    `CT0031` (`NDDN`, `NDDA`, `NDDP`, `NSDQ`, and `NSDP`).
    """

    defstruct [
      :participant_id,
      :account_id,
      :nationality_declaration,
      :shared_note,
      :giver_or_taker,
      :dbv_party_status,
      :csdr_transaction_type
    ]

    @type t :: %__MODULE__{
            participant_id: String.t() | nil,
            account_id: String.t() | nil,
            nationality_declaration: String.t() | nil,
            shared_note: String.t() | nil,
            giver_or_taker: String.t() | nil,
            dbv_party_status: String.t() | nil,
            csdr_transaction_type: String.t() | nil
          }
  end

  # Annex A2.416 DBV CLASS (:79:/CDBC/, 3an — 37 classes)
  @dbv_classes %{
    "F10" => "FTSE 100",
    "F25" => "FTSE 250",
    "OTH" => "Other Equities",
    "F35" => "FTSE 350",
    "UKE" => "All UK equity",
    "C10" => "Combined 100",
    "C25" => "Combined 250",
    "C35" => "Combined 350",
    "UBG" => "Unstripped BGS",
    "BGS" => "All BGS",
    "UBN" => "Unstripped BGS and NBG",
    "GIL" => "All Gilts",
    "UGO" => "Unstripped Gilts Only",
    "E30" => "Eurotop 300",
    "EGS" => "EGS",
    "OIS" => "Other International",
    "INT" => "All international",
    "USS" => "US Security",
    "TSY" => "Treasury Bill",
    "ELG" => "OMO Eligible Securities",
    "BEB" => "Bank of England Bills",
    "TSB" => "Treasury and Bank of England Bills",
    "BB" => "Eligible Bank Bills",
    "OMM" => "Other Bills",
    "CD0" => "CDs guaranteed under CGS",
    "CD1" => "CDs Band 1",
    "CD2" => "CDs Band 2",
    "CD3" => "CDs Band 3",
    "CD4" => "CDs Band 4",
    "CP0" => "CP guaranteed under CGS",
    "CP1" => "CP Band 1",
    "CP2" => "CP Band 2",
    "CP3" => "CP Band 3",
    "CP4" => "CP Band 4",
    "CD" => "All CDs (issuer required)",
    "CP" => "All CP (issuer required)",
    "ISS" => "All CDs and all CP (issuer required)"
  }

  # Annex A2.757 INTEREST CREDIT PARTY (:79:/CICP/) & A2.702 GIVER OR TAKER (:79:/CGOT/)
  @giver_or_taker %{
    "G" => "Giver",
    "T" => "Taker"
  }

  # Annex A2.427 DBV STATUS (:79:/CDVS/, 1a)
  @dbv_statuses %{
    "A" => "Not completed",
    "C" => "Will not be actioned",
    "E" => "Ready to action",
    "F" => "Fully met",
    "R" => "Rejected",
    "Z" => "Archived"
  }

  # Annex A2.423 DBV REASON CODE (:79:/CDRC/, 1a — 22 codes)
  @dbv_reason_codes %{
    "A" => "Account disabled",
    "B" => "Bank disabled",
    "C" => "Cap disabled",
    "D" => "Participant disabled",
    "E" => "MMI Issuer disabled",
    "F" => "Currency payment type disabled",
    "H" => "Frozen by giver",
    "I" => "Frozen by taker",
    "J" => "Security not enabled",
    "K" => "Security zero price",
    "L" => "Would breach repo limit",
    "M" => "Would breach repo limit for taker",
    "N" => "Would breach repo limit for giver",
    "O" => "Would breach cap limit",
    "P" => "Would breach liability limit",
    "Q" => "Would exceed 99 movements",
    "R" => "Would breach concentration limit",
    "S" => "Would violate DBV exclusion",
    "T" => "Insufficient stock",
    "U" => "Insufficient liquidity for taker",
    "V" => "Insufficient liquidity for giver",
    "X" => "Other"
  }

  # Annex A2.422 DBV PARTY STATUS (:79:/CDPS/, 1a)
  @dbv_party_statuses %{
    "A" => "Alleged to you",
    "B" => "Alleged to counterparty",
    "D" => "Deleted by you (unmatched)",
    "E" => "Deleted by counterparty (unmatched)",
    "F" => "Fully deleted",
    "I" => "Fully input (matched)",
    "X" => "Term DBV transaction generated (TDO)",
    "Y" => "Overnight DBV transaction generated (DBV)",
    "Z" => "Archived"
  }

  # Annex A2.596 EXCLUSION REASON (:79:/CEXR/, 1a)
  @exclusion_reasons %{
    "A" => "Not enabled",
    "B" => "Corporate action by return date",
    "C" => "Bid price is zero",
    "D" => "Will expire by return date",
    "E" => "Not available for DBVs",
    "F" => "Security holiday",
    "G" => "Excluded by counterparty",
    "H" => "Not regularly traded on TSO",
    "I" => "Last date of transfer before return date",
    "J" => "Will mature before return date",
    "K" => "Not traded on any regulated market",
    "L" => "US participant cannot hold US stock"
  }

  defdelegate payment_types(), to: CT0020
  defdelegate dealing_capacities(), to: CT0020
  defdelegate transaction_report_markers(), to: CT0020
  defdelegate csdr_transaction_types(), to: CT0020
  defdelegate transaction_statuses(), to: ABTP
  defdelegate transaction_types(), to: CT0018

  @doc "Valid `:79:/CDBC/` DBV class codes (Annex A2.416)."
  @spec dbv_classes() :: %{String.t() => String.t()}
  def dbv_classes, do: @dbv_classes

  @doc "Valid `:79:/CICP/` interest credit party codes (Annex A2.757)."
  @spec interest_credit_parties() :: %{String.t() => String.t()}
  def interest_credit_parties, do: @giver_or_taker

  @doc "Valid `:79:/CGOT/` giver or taker role codes (Annex A2.702)."
  @spec giver_or_taker_roles() :: %{String.t() => String.t()}
  def giver_or_taker_roles, do: @giver_or_taker

  @doc "Valid `:79:/CDVS/` DBV status codes (Annex A2.427)."
  @spec dbv_statuses() :: %{String.t() => String.t()}
  def dbv_statuses, do: @dbv_statuses

  @doc "Valid `:79:/CDRC/` DBV reason codes (Annex A2.423)."
  @spec dbv_reason_codes() :: %{String.t() => String.t()}
  def dbv_reason_codes, do: @dbv_reason_codes

  @doc "Valid `:79:/CDPS/` DBV party status codes (Annex A2.422)."
  @spec dbv_party_statuses() :: %{String.t() => String.t()}
  def dbv_party_statuses, do: @dbv_party_statuses

  @doc "Valid `:79:/CEXR/` DBV stock exclusion reason codes (Annex A2.596)."
  @spec exclusion_reasons() :: %{String.t() => String.t()}
  def exclusion_reasons, do: @exclusion_reasons

  @fields %{
    dbv_id: {{"79", "IDBV"}, {:max_an, 16}},
    dbv_reference: {{"79", "UDBV"}, {:max_Q, 16}},
    intended_settlement_date: {{"79", "EISD"}, :date},
    trade_system_of_origin: {{"79", "CTSU"}, {:fixed_an, 1}},
    dbv_class: {{"79", "CDBC"}, {:enum, {:max_an, 3}, @dbv_classes}},
    mmi_issuer_id: {{"79", "IMII"}, {:max_an, 8}},
    dbv_concentration_limit: {{"79", "FDCL"}, :flag},
    dbv_margin: {{"37L", nil}, {:fixed_decimal, 3, 2}},
    dbv_value_sought: {{"79", "VDVS"}, :unsigned_amount},
    dbv_settled_value: {{"79", "VDTV"}, :unsigned_amount},
    payment_type: {{"79", "CPYT"}, {:enum, {:fixed_a, 1}, CT0020.payment_types()}},
    consideration: {{"32B", nil}, :unsigned_amount},
    dbv_settled_consideration: {{"79", "VDTC"}, :unsigned_amount},
    dbv_interest_rate: {{"79", "VDBI"}, {:fixed_decimal, 4, 10}},
    interest_credit_party: {{"79", "CICP"}, {:enum, {:fixed_a, 1}, @giver_or_taker}},
    return_date: {{"79", "ERET"}, :date},
    mark_to_market: {{"79", "FMTM"}, :flag},
    apply_boe_haircut: {{"79", "FABH"}, :flag},
    participant_note: {{"79", "DPRT"}, {:max_x, 35}},
    dbv_status: {{"79", "CDVS"}, {:enum, {:fixed_a, 1}, @dbv_statuses}},
    status_changed_timestamp: {{"79", "SSCH"}, :timestamp},
    dbv_reason_code: {{"79", "CDRC"}, {:enum, {:fixed_a, 1}, @dbv_reason_codes}},
    priority: {{"26E", nil}, {:max_n, 2}},
    dealing_capacity: {{"79", "CDCP"}, {:enum, {:fixed_a, 1}, CT0020.dealing_capacities()}},
    transaction_report_marker:
      {{"79", "CTRM"}, {:enum, {:fixed_a, 1}, CT0020.transaction_report_markers()}},
    sundry_transaction_information: {{"79", "NSTI"}, {:fixed_an, 2}},
    place_of_trade_mic: {{"79", "IPOT"}, {:max_an, 4}},
    # Participant repeating block fields
    participant_id: {{"79", "IPRT"}, {:max_an, 5}},
    account_id: {{"83C", nil}, {:max_s, 8}},
    nationality_declaration: {{"79", "CNAD"}, {:fixed_a, 2}},
    shared_note: {{"79", "DSHN"}, {:max_x, 200}},
    giver_or_taker: {{"79", "CGOT"}, {:enum, {:fixed_a, 1}, @giver_or_taker}},
    dbv_party_status: {{"79", "CDPS"}, {:enum, {:fixed_a, 1}, @dbv_party_statuses}},
    csdr_transaction_type:
      {{"79", "CCTT"}, {:enum, {:fixed_a, 4}, CT0020.csdr_transaction_types()}},
    # CT0047 fields
    currency_code: {{"32E", nil}, {:fixed_a, 3}},
    counterparty_id: {{"79", "ICOP"}, {:max_an, 5}},
    valuation_time: {{"79", "TVAL"}, :time},
    total_stock_value: {{"79", "VTSV"}, :unsigned_amount},
    concentrated_stock_value: {{"79", "VCSV"}, :unsigned_amount},
    unconcentrated_stock_value: {{"79", "VUSV"}, :unsigned_amount},
    available_stock_value: {{"79", "VASV"}, :unsigned_amount},
    isin: {{"35B", nil}, :isin},
    available_balance: {{"79", "VAVB"}, :signed_quantity},
    security_bid_price: {{"33B", nil}, :unsigned_amount},
    stock_line: {{"79", "NSTL"}, {:max_n, 2}},
    exclusion_reason: {{"79", "CEXR"}, {:enum, {:fixed_a, 1}, @exclusion_reasons}},
    # CT0215 fields
    origin_transaction_id: {{"79", "IOTX"}, {:max_an, 16}},
    origin_transaction_reference: {{"79", "UOTR"}, {:max_W, 16}},
    selection_date_from: {{"79", "ESDF"}, :date},
    selection_date_to: {{"79", "ESDO"}, :date},
    selection_inactive_returns: {{"79", "FSIT"}, :flag},
    current_market_value: {{"79", "VCMV"}, :unsigned_amount},
    base_value_sought: {{"79", "VBVS"}, :unsigned_amount},
    last_equivalent_value_sought: {{"79", "VLEV"}, :unsigned_amount},
    base_consideration: {{"79", "VBCD"}, :unsigned_amount},
    transaction_id: {{"79", "ITXN"}, {:max_an, 16}},
    transaction_reference: {{"20", nil}, {:max_Q, 16}},
    transaction_status: {{"79", "CTXS"}, {:enum, {:fixed_a, 1}, ABTP.transaction_statuses()}},
    transaction_type: {{"79", "CTXT"}, {:enum, {:fixed_a, 3}, CT0018.transaction_types()}},
    next_base_value_sought: {{"79", "VNBV"}, :unsigned_amount},
    next_consideration: {{"79", "VNCN"}, :unsigned_amount}
  }

  @doc false
  def block_configs, do: %{participants: {:struct, Participant}}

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
  def cast_blocks(attrs) do
    Map.update!(attrs, :participants, &Enum.map(&1, fn m -> struct!(Participant, m) end))
  end
end
