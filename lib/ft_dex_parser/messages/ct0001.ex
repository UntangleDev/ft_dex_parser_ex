defmodule FtDexParser.Messages.CT0001 do
  @moduledoc """
  Shared Annex A component definitions and code tables for **Chapter 5 —
  Securities** (Templates `CT0001`, `CT0049`, `CT0050`, `CT0051`, `CT0063`,
  `CT0088`, and `CT0200` of FTDex V29.0).
  """

  alias FtDexParser.Messages.FSRP

  # Annex A2.1469 SECURITY CATEGORY ID (:79:/CSCI/, 3an)
  @security_categories %{
    "BB" => "Eligible Bank Bills",
    "BEB" => "Bank of England Bills",
    "CD0" => "Certificates of Deposit guaranteed under CGS",
    "CD1" => "Certificates of Deposit rated in CREST Credit Band 1",
    "CD2" => "Certificates of Deposit rated in CREST Credit Band 2",
    "CD3" => "Certificates of Deposit rated in CREST Credit Band 3",
    "CD4" => "Certificates of Deposit rated in CREST Credit Band 4",
    "CP0" => "Commercial Paper guaranteed under CGS",
    "CP1" => "Commercial Paper rated in CREST Credit Band 1",
    "CP2" => "Commercial Paper rated in CREST Credit Band 2",
    "CP3" => "Commercial Paper rated in CREST Credit Band 3",
    "CP4" => "Commercial Paper rated in CREST Credit Band 4",
    "E30" => "Eurotop 300",
    "EGS" => "ECB qualifying Tier 1 collateral outside UK and Ireland",
    "F10" => "FTSE 100",
    "F25" => "FTSE mid 250",
    "FOR" => "Reporting only (international non-CREST settling securities)",
    "I10" => "Irish Equivalent 100",
    "I25" => "Irish Equivalent 250",
    "LAB" => "Local Authority Bills",
    "NBG" => "Non-British Government Stock",
    "OIS" => "Other International settleable equities and corporate instruments",
    "OMM" => "Other Bills including ineligible bank bills",
    "OTH" => "Other CREST settleable UK and Irish securities",
    "RES" => "Residual securities (non-CREST settleable UK and Irish)",
    "SBG" => "Stripped British Government Stock",
    "TSY" => "Treasury Bills",
    "UBG" => "Unstripped British Government Stock",
    "USS" => "United States Security",
    "UTF" => "Settleable Investment Fund",
    "UTO" => "Non-settling Unit Trusts and OEICs",
    "UTS" => "Settling Unit Trusts and OEICs"
  }

  # Annex A2.1682 STRIP INDICATOR (:79:/CSTR/, 1a)
  @strip_indicators %{
    "B" => "Strippable",
    "D" => "Stripped",
    "O" => "Other (neither strippable nor stripped)"
  }

  # Annex A2.540 DIVIDEND RATE TYPE (:79:/CDRT/, 1a)
  @dividend_rate_types %{
    "A" => "Fixed rate",
    "B" => "Index linked",
    "C" => "Floating rate",
    "D" => "Zero coupon",
    "E" => "Discounted"
  }

  # Annex A2.1283 PRINCIPAL INTEREST INDICATOR (:79:/CPRI/, 1a)
  @principal_interest_indicators %{
    "P" => "Principal",
    "I" => "Interest"
  }

  # Annex A2.1491 SECURITY TYPE (:79:/CSCT/, 2a)
  @security_types %{
    "EQ" => "Equity",
    "DI" => "Debt instrument excluding Money Market Instruments",
    "CI" => "Collective instrument",
    "MM" => "Money Market Instrument"
  }

  # Annex A2.1924 UNITS OR NOMINAL VALUE (:79:/CUON/, 1a)
  @units_or_nominal_values %{
    "F" => "Face or nominal value",
    "U" => "Units"
  }

  # Annex A2.1219 PAYMENT FREQUENCY (:79:/CPFQ/, 1a)
  @payment_frequencies %{
    "A" => "Annually",
    "H" => "Half yearly",
    "I" => "Irregularly (not valid for MMI payments)",
    "M" => "Monthly (not valid for MMI payments)",
    "Q" => "Quarterly",
    "R" => "Redemption only"
  }

  # Annex A2.754 INSTRUMENT TYPE (:79:/CINT/, 3an)
  @instrument_types %{
    "TSY" => "Treasury Bills",
    "LAB" => "Local Authority Bills",
    "BB" => "Bank Bills",
    "CD" => "Certificates of Deposit",
    "CP" => "Commercial Paper",
    "BEB" => "Bank of England Bills"
  }

  # Annex A2.108 BASIS (:79:/CDCC/, 4an)
  @day_count_bases %{
    "A004" => "Actual/360",
    "A005" => "Actual/365",
    "A006" => "Actual/actual"
  }

  # Annex A2.1178 OTHER SECURITY DISABLE DETAIL (:79:/COSD/, 1a)
  @other_security_disable_details %{
    "C" => "Corporate action",
    "I" => "Insolvency",
    "L" => "Requested by Legal",
    "R" => "Transfer of Registrar"
  }

  # Annex A2.1421 RESTRICTION TYPE (:79:/CRTT/) & A2.1081 NEXT RESTRICTION TYPE (:79:/CNRT/, 1a)
  @restriction_types %{
    "N" => "No Restriction",
    "R" => "Regulation S Category 3 Security"
  }

  # Annex A2.807 ISSUER LEI STATUS (:79:/CILS/, 1a)
  @issuer_lei_statuses %{
    "C" => "Captured",
    "P" => "Not Applicable",
    "U" => "Not Set",
    "V" => "Not Available"
  }

  # Annex A2.366 CSDR SECURITY TYPE (:79:/CCSY/, fixed 4a)
  @csdr_security_types %{
    "DEBT" => "Transferable securities (debt / bonds)",
    "EMAL" => "Emission allowances",
    "ETFS" => "Exchange traded funds",
    "MMKT" => "Money market instruments other than sovereign debt",
    "OTHR" => "Others",
    "SECU" => "Other transferable securities",
    "SHRS" => "Shares and equivalent transferable securities",
    "SOVR" => "Sovereign debt",
    "UCIT" => "Units in collective investment undertakings other than ETFs"
  }

  # Annex A2.350 CROSS BORDER PROTOCOL (:79:/CPRO/, 3an)
  @cross_border_protocols %{
    "DVP" => "Enhanced Delivery versus Payment",
    "FOP" => "Free of Payment",
    "SWX" => "Swiss Exchange",
    "TPF" => "Third Party FOP",
    "VTX" => "Virt-X"
  }

  defdelegate security_statuses(), to: FSRP

  @doc "Valid `:79:/CSCI/` security category codes (Annex A2.1469)."
  @spec security_categories() :: %{String.t() => String.t()}
  def security_categories, do: @security_categories

  @doc "Valid `:79:/CSTR/` strip indicator codes (Annex A2.1682)."
  @spec strip_indicators() :: %{String.t() => String.t()}
  def strip_indicators, do: @strip_indicators

  @doc "Valid `:79:/CDRT/` dividend rate type codes (Annex A2.540)."
  @spec dividend_rate_types() :: %{String.t() => String.t()}
  def dividend_rate_types, do: @dividend_rate_types

  @doc "Valid `:79:/CPRI/` principal/interest indicator codes (Annex A2.1283)."
  @spec principal_interest_indicators() :: %{String.t() => String.t()}
  def principal_interest_indicators, do: @principal_interest_indicators

  @doc "Valid `:79:/CSCT/` security type codes (Annex A2.1491)."
  @spec security_types() :: %{String.t() => String.t()}
  def security_types, do: @security_types

  @doc "Valid `:79:/CUON/` units or nominal value codes (Annex A2.1924)."
  @spec units_or_nominal_values() :: %{String.t() => String.t()}
  def units_or_nominal_values, do: @units_or_nominal_values

  @doc "Valid `:79:/CPFQ/` payment frequency codes (Annex A2.1219)."
  @spec payment_frequencies() :: %{String.t() => String.t()}
  def payment_frequencies, do: @payment_frequencies

  @doc "Valid `:79:/CINT/` MMI instrument type codes (Annex A2.754)."
  @spec instrument_types() :: %{String.t() => String.t()}
  def instrument_types, do: @instrument_types

  @doc "Valid `:79:/CDCC/` day count convention basis codes (Annex A2.108)."
  @spec day_count_bases() :: %{String.t() => String.t()}
  def day_count_bases, do: @day_count_bases

  @doc "Valid `:79:/COSD/` other security disable detail codes (Annex A2.1178)."
  @spec other_security_disable_details() :: %{String.t() => String.t()}
  def other_security_disable_details, do: @other_security_disable_details

  @doc "Valid `:79:/CRTT/` and `:79:/CNRT/` restriction type codes (Annex A2.1421 / A2.1081)."
  @spec restriction_types() :: %{String.t() => String.t()}
  def restriction_types, do: @restriction_types

  @doc "Valid `:79:/CILS/` issuer LEI status codes (Annex A2.807)."
  @spec issuer_lei_statuses() :: %{String.t() => String.t()}
  def issuer_lei_statuses, do: @issuer_lei_statuses

  @doc "Valid `:79:/CCSY/` CSDR security type codes (Annex A2.366)."
  @spec csdr_security_types() :: %{String.t() => String.t()}
  def csdr_security_types, do: @csdr_security_types

  @doc "Valid `:79:/CPRO/` cross border protocol codes (Annex A2.350)."
  @spec cross_border_protocols() :: %{String.t() => String.t()}
  def cross_border_protocols, do: @cross_border_protocols

  @fields %{
    isin: {{"35B", nil}, :isin},
    security_abbreviation: {{"79", "DSEA"}, {:max_X, 18}},
    registrar_id: {{"79", "IRGS"}, {:max_an, 5}},
    next_registrar_id: {{"79", "INRG"}, {:max_an, 5}},
    # Annex A2.1472: :35B: 4*35x (File Transfer only). Single tagged line up to 140x per Section 3.4.2.3(f).
    security_description: {{"35B", nil}, {:max_x, 140}},
    nationality_declaration_reqd: {{"79", "FNDR"}, :flag},
    security_start_date: {{"79", "ESSD"}, :date},
    security_end_date: {{"79", "ESED"}, :date},
    settlement_allowed: {{"79", "FSTA"}, :flag},
    dbv_allowed: {{"79", "FDVA"}, :flag},
    rur_required: {{"79", "FRUR"}, :flag},
    security_bid_price: {{"33B", nil}, :unsigned_amount},
    security_offer_price: {{"79", "VSOP"}, :unsigned_amount},
    next_bid_price: {{"79", "VNBP"}, :unsigned_amount},
    next_offer_price: {{"79", "VNOP"}, :unsigned_amount},
    security_category_id: {{"79", "CSCI"}, {:enum, {:max_an, 3}, @security_categories}},
    security_status: {{"79", "CSCS"}, {:enum, {:fixed_a, 1}, FSRP.security_statuses()}},
    security_bid_price_timestamp: {{"79", "SBPT"}, :timestamp},
    security_offer_price_timestamp: {{"79", "SSCP"}, :timestamp},
    next_prices_timestamp: {{"79", "SNPR"}, :timestamp},
    security_reconciliation_date: {{"79", "ESRD"}, :date},
    security_stamp_exempt: {{"79", "FSSE"}, :flag},
    balance_decimal_places: {{"79", "NBDP"}, {:max_n, 2}},
    full_reconciliation_timestamp: {{"79", "SFRC"}, :timestamp},
    balance_reconciliation_timestamp: {{"79", "SBRC"}, :timestamp},
    account_reconciliation_timestamp: {{"79", "SARC"}, :timestamp},
    stamp_country: {{"79", "CSTC"}, {:fixed_a, 2}},
    security_margin_currency: {{"79", "CSMC"}, {:fixed_a, 3}},
    security_disable_reason: {{"79", "RSDR"}, {:max_a, 4}},
    security_holiday_group: {{"79", "CSHG"}, {:fixed_a, 2}},
    strip_indicator: {{"79", "CSTR"}, {:enum, {:fixed_a, 1}, @strip_indicators}},
    dividend_rate_type: {{"79", "CDRT"}, {:enum, {:fixed_a, 1}, @dividend_rate_types}},
    principal_interest_indicator:
      {{"79", "CPRI"}, {:enum, {:fixed_a, 1}, @principal_interest_indicators}},
    strip_multiple: {{"79", "VSTM"}, {:decimal, 15}},
    minimum_strip_quantity: {{"79", "VMSQ"}, {:decimal, 15}},
    total_stripped: {{"79", "VNTS"}, {:decimal, 15}},
    total_reconstituted: {{"79", "VNTR"}, {:decimal, 15}},
    withdrawable_indicator: {{"79", "FWBL"}, :flag},
    electronic_transfer_of_title: {{"79", "FESR"}, :flag},
    security_type: {{"79", "CSCT"}, {:enum, {:max_a, 2}, @security_types}},
    last_date_for_stock_deposits: {{"79", "ELSD"}, :date},
    units_of_transfer: {{"79", "VUOT"}, {:decimal, 15}},
    issuer_csd: {{"79", "CCSD"}, {:max_a, 4}},
    dividend_rate: {{"79", "VSIR"}, {:decimal, 15}},
    units_or_nominal_value: {{"79", "CUON"}, {:enum, {:fixed_a, 1}, @units_or_nominal_values}},
    international_isin: {{"79", "IINI"}, :isin},
    nominal_amount_of_issue: {{"79", "VNAI"}, :unsigned_amount},
    nominal_amount_per_unit: {{"79", "VNAU"}, :unsigned_amount},
    price_at_issue: {{"79", "VPAI"}, :unsigned_amount},
    date_of_issue: {{"79", "EDOI"}, :date},
    first_payment_date: {{"79", "EFPD"}, :date},
    payment_frequency: {{"79", "CPFQ"}, {:enum, {:fixed_a, 1}, @payment_frequencies}},
    maturity_call_date: {{"79", "ECLD"}, :date},
    depositable_indicator: {{"79", "FDPL"}, :flag},
    certificates_issued: {{"79", "FCIS"}, :flag},
    settlement_period: {{"79", "VSPD"}, {:max_n, 2}},
    last_date_of_transfer: {{"79", "ELDT"}, :date},
    intra_day_balances: {{"79", "FIDB"}, :flag},
    msv_category: {{"79", "CMSC"}, {:max_an, 3}},
    tax_country: {{"79", "CTXC"}, {:fixed_a, 2}},
    nil_paid_rights: {{"79", "FNPR"}, :flag},
    minimum_transfer_amount: {{"79", "VMTA"}, {:decimal, 15}},
    repo_indicator: {{"79", "FRPI"}, :flag},
    central_bank_category: {{"79", "CCBG"}, {:max_an, 3}},
    allow_settlement_netting: {{"79", "FASN"}, :flag},
    allow_direct_input: {{"79", "FADI"}, :flag},
    announcement_agent_id: {{"79", "IAAI"}, {:max_an, 5}},
    exchange_of_quotation: {{"79", "CEOQ"}, {:max_a, 4}},
    country_of_quotation: {{"79", "CCOQ"}, {:fixed_a, 2}},
    mmi_issue_reference: {{"79", "UMMR"}, {:max_an, 10}},
    mmi_primary_issuer_id: {{"79", "IPIS"}, {:max_an, 8}},
    mmi_secondary_issuer_id: {{"79", "ISEI"}, {:max_an, 8}},
    mmi_issuing_agent_id: {{"79", "IISA"}, {:max_an, 5}},
    next_mmi_issuing_agent_id: {{"79", "INIA"}, {:max_an, 5}},
    # Annex A2.969 prints ":79:/IPAI 5an" (missing trailing slash typo in PDF p. 396).
    mmi_paying_agent_id: {{"79", "IPAI"}, {:max_an, 5}},
    next_mmi_paying_agent_id: {{"79", "INPA"}, {:max_an, 5}},
    instrument_type: {{"79", "CINT"}, {:enum, {:max_an, 3}, @instrument_types}},
    actual_maturity_date: {{"79", "EAMD"}, :date},
    previous_payment_date: {{"79", "EPPD"}, :date},
    early_redemption: {{"79", "FEAR"}, :flag},
    basis: {{"79", "CDCC"}, {:enum, {:max_an, 4}, @day_count_bases}},
    guarantor: {{"79", "DGUA"}, {:max_w, 35}},
    london_cd: {{"79", "FLCD"}, :flag},
    pay_dividend_in_crest: {{"79", "FPDC"}, :flag},
    election_allowed: {{"79", "FEAW"}, :flag},
    other_security_disable_detail:
      {{"79", "COSD"}, {:enum, {:fixed_a, 1}, @other_security_disable_details}},
    product_provider: {{"79", "IPRP"}, {:max_an, 5}},
    next_product_provider: {{"79", "INPP"}, {:max_an, 5}},
    restriction_type: {{"79", "CRTT"}, {:enum, {:fixed_a, 1}, @restriction_types}},
    next_restriction_type: {{"79", "CNRT"}, {:enum, {:fixed_a, 1}, @restriction_types}},
    ois_allowed: {{"79", "FOIA"}, :flag},
    issuer_lei: {{"79", "IILE"}, {:fixed_an, 20}},
    issuer_lei_status: {{"79", "CILS"}, {:enum, {:fixed_a, 1}, @issuer_lei_statuses}},
    issuer_country_of_incorporation: {{"79", "CICN"}, {:fixed_a, 2}},
    country_of_law: {{"79", "CCOL"}, {:fixed_a, 2}},
    csdr_security_type: {{"79", "CCSY"}, {:enum, {:fixed_a, 4}, @csdr_security_types}},
    # Companion Chapter 5 fields
    correspondent_csd: {{"79", "CCPC"}, {:max_a, 4}},
    cross_border_protocol: {{"79", "CPRO"}, {:enum, {:max_an, 3}, @cross_border_protocols}},
    clean_bid_price: {{"79", "VCBP"}, :unsigned_amount},
    clean_bid_price_timestamp: {{"79", "SCBP"}, :timestamp},
    clean_offer_price: {{"79", "VCOP"}, :unsigned_amount},
    clean_offer_price_timestamp: {{"79", "SCOP"}, :timestamp},
    accrued_interest: {{"79", "VACI"}, :signed_amount},
    accrued_interest_timestamp: {{"79", "SACI"}, :timestamp},
    next_clean_bid_price: {{"79", "VNCB"}, :unsigned_amount},
    next_clean_offer_price: {{"79", "VNCO"}, :unsigned_amount},
    next_accrued_interest: {{"79", "VNAC"}, :signed_amount},
    quantity: {{"35A", nil}, {:decimal, 15}},
    account_id: {{"83C", nil}, {:max_s, 8}},
    balances_requested: {{"79", "FBRQ"}, :flag},
    balance: {{"60B", nil}, :signed_quantity},
    stripped_isin: {{"79", "ISTI"}, :isin},
    corporate_action_number: {{"79", "UCAN"}, {:max_n, 4}},
    benefit_ratio: {{"79", "VBNR"}, {:decimal, 15}},
    payment_date: {{"31C", nil}, :date},
    stripped_quantity: {{"79", "VSTQ"}, {:decimal, 15}},
    stripped_balance: {{"79", "VSTB"}, :signed_quantity},
    ccp_id: {{"79", "ICCP"}, {:max_an, 5}},
    ccp_security_price_date: {{"79", "ECPD"}, :date},
    ccp_security_bid_price: {{"79", "VCSB"}, :unsigned_amount},
    ccp_security_mid_price: {{"79", "VCSM"}, :unsigned_amount},
    ccp_security_offer_price: {{"79", "VCSO"}, :unsigned_amount},
    mmi_description: {{"79", "DMMD"}, {:max_w, 35}},
    actual_payment_date: {{"79", "EAPD"}, :date}
  }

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
end
