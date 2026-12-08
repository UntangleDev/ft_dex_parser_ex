defmodule FtDexParser.Messages.CT0007 do
  @moduledoc """
  Shared repeating-block struct, Annex A component definitions, and code tables
  for **Chapter 6 — Participants** (Templates `CT0007`, `CT0054`, `CT0055`,
  `CT0071`, `CT0074`, and `CT0201` of FTDex V29.0).
  """

  alias FtDexParser.Messages.{CT0001, CT0018, CT0020}

  defmodule InvestorName do
    @moduledoc """
    A single investor name entry inside the `investor_details` repeating block
    of `CT0007` (`GPAN`, `GPAP`, and `GPRP`).

    Unlike `CT0018.Investor`, `CT0007` holds only `investor_type` (`:79:/CIVT/`)
    and `name_investor` (`:79:/MINV/`) inside the repeating block (up to 4 joint
    holders per Section 6.2.3.2); the single shared investor address follows
    outside the block.
    """

    @enforce_keys [:investor_type, :name_investor]
    defstruct [:investor_type, :name_investor]

    @type t :: %__MODULE__{
            investor_type: String.t(),
            name_investor: String.t()
          }
  end

  # Annex A2.1203 PARTICIPANT TYPE (:79:/CPRT/, 1a)
  @participant_types %{
    "A" => "Statistical agency",
    "B" => "Payment bank",
    "C" => "Central Security Depository (CSD)",
    "D" => "Central Counterparty",
    "E" => "Central Bank",
    "F" => "Clearing Member",
    "G" => "Issuing and Paying Agent (IPA)",
    "I" => "Information provider",
    "M" => "Member",
    "N" => "Network provider",
    "P" => "Product Provider",
    "R" => "Registrar",
    "S" => "System Manager",
    "T" => "CCSS (the CREST counter)",
    "U" => "Regulator",
    "V" => "Trade System",
    "W" => "Voting Service Provider",
    "Y" => "Correspondent Bank"
  }

  # Annex A2.1202 PARTICIPANT STATUS (:79:/CPRS/, 1a)
  @participant_statuses %{
    "D" => "Deleted",
    "E" => "Enabled",
    "N" => "New",
    "S" => "Disabled",
    "X" => "Expired"
  }

  # Annex A2.1645 STAMP OVERRIDE (:79:/FSTO/, 1a — 4-value code, not boolean flag)
  @stamp_overrides %{
    "Y" => "UK only",
    "I" => "Irish only",
    "B" => "Both",
    "N" => "Neither"
  }

  # Annex A2.1687 STRIPPER (:79:/FSTP/, 1a — 4-value code, not boolean flag)
  @stripper_codes %{
    "B" => "Both",
    "G" => "Only index-linked",
    "N" => "None",
    "X" => "Not index-linked"
  }

  # Annex A2.538 DIVIDEND MANDATE (:79:/FDVM/, 1a — 8-value code, not boolean flag)
  @dividend_mandates %{
    "A" => "All paid outside CREST",
    "B" => "Only equities paid in CREST",
    "C" => "Equities and gilt interest payments paid in CREST",
    "D" => "All paid in CREST",
    "E" => "Equities and redemptions paid in CREST",
    "F" => "Only gilt interest payments paid in CREST",
    "G" => "Gilt interest payments and redemptions paid in CREST",
    "H" => "Only redemptions paid in CREST"
  }

  # Annex A2.1399 REPORTING FIRM CODE TYPE (:79:/CRFC/, 1a)
  @reporting_firm_code_types %{
    "B" => "BIC",
    "R" => "FRN"
  }

  # Annex A2.1700 SUPPRESS GROSS TXN ISO CHANGES (:79:/CSGT/, 1a incl. space)
  @suppress_gross_txn_iso_changes %{
    " " => "Not set (Participant level only)",
    "A" => "Suppress all MTCH and CAND status values",
    "C" => "Suppress CAND status value only",
    "M" => "Suppress MTCH status value only",
    "N" => "Suppress none"
  }

  # Annex A2.1840 TRADE FEED PARTY STATUS (:79:/CTFP/) & A2.1887 TSO PARTICIPANT STATUS (:79:/CTPS/)
  @enabled_deleted_statuses %{
    "D" => "Deleted",
    "E" => "Enabled"
  }

  # Annex A2.164 CCP CLEARING STATUS (:79:/CCCS/) & A2.965 MMI ISSUER STATUS (:79:/CMIS/)
  @clearing_and_issuer_statuses %{
    "D" => "Deleted",
    "E" => "Enabled",
    "N" => "New",
    "S" => "Disabled"
  }

  defdelegate investor_types(), to: CT0018
  defdelegate tso_dealing_capacities(), to: CT0020
  defdelegate house_client_indicators(), to: CT0020
  defdelegate lei_statuses(), to: CT0001, as: :issuer_lei_statuses

  @doc "Valid `:79:/CPRT/` participant type codes (Annex A2.1203)."
  @spec participant_types() :: %{String.t() => String.t()}
  def participant_types, do: @participant_types

  @doc "Valid `:79:/CPRS/` participant status codes (Annex A2.1202)."
  @spec participant_statuses() :: %{String.t() => String.t()}
  def participant_statuses, do: @participant_statuses

  @doc "Valid `:79:/FSTO/` stamp override codes (Annex A2.1645)."
  @spec stamp_overrides() :: %{String.t() => String.t()}
  def stamp_overrides, do: @stamp_overrides

  @doc "Valid `:79:/FSTP/` stripper capability codes (Annex A2.1687)."
  @spec stripper_codes() :: %{String.t() => String.t()}
  def stripper_codes, do: @stripper_codes

  @doc "Valid `:79:/FDVM/` dividend mandate codes (Annex A2.538)."
  @spec dividend_mandates() :: %{String.t() => String.t()}
  def dividend_mandates, do: @dividend_mandates

  @doc "Valid `:79:/CRFC/` reporting firm code types (Annex A2.1399)."
  @spec reporting_firm_code_types() :: %{String.t() => String.t()}
  def reporting_firm_code_types, do: @reporting_firm_code_types

  @doc "Valid `:79:/CSGT/` suppress gross transaction ISO change codes (Annex A2.1700)."
  @spec suppress_gross_txn_iso_changes() :: %{String.t() => String.t()}
  def suppress_gross_txn_iso_changes, do: @suppress_gross_txn_iso_changes

  @doc "Valid `:79:/CTFP/` trade feed party status codes (Annex A2.1840)."
  @spec trade_feed_party_statuses() :: %{String.t() => String.t()}
  def trade_feed_party_statuses, do: @enabled_deleted_statuses

  @doc "Valid `:79:/CTPS/` TSO participant status codes (Annex A2.1887)."
  @spec tso_participant_statuses() :: %{String.t() => String.t()}
  def tso_participant_statuses, do: @enabled_deleted_statuses

  @doc "Valid `:79:/CCCS/` CCP clearing status codes (Annex A2.164)."
  @spec ccp_clearing_statuses() :: %{String.t() => String.t()}
  def ccp_clearing_statuses, do: @clearing_and_issuer_statuses

  @doc "Valid `:79:/CMIS/` MMI issuer status codes (Annex A2.965)."
  @spec mmi_issuer_statuses() :: %{String.t() => String.t()}
  def mmi_issuer_statuses, do: @clearing_and_issuer_statuses

  @fields %{
    participant_id: {{"79", "IPRT"}, {:max_an, 5}},
    participant_type: {{"79", "CPRT"}, {:enum, {:fixed_a, 1}, @participant_types}},
    user_id: {{"79", "IUSE"}, :bic},
    stock_holder: {{"79", "FSTH"}, :flag},
    cash_holder: {{"79", "FCSH"}, :flag},
    participant_name: {{"79", "MPRT"}, {:max_x, 150}},
    participant_address_line_1: {{"79", "APL1"}, {:max_x, 35}},
    participant_address_line_2: {{"79", "APL2"}, {:max_x, 35}},
    participant_address_line_3: {{"79", "APL3"}, {:max_x, 35}},
    participant_address_line_4: {{"79", "APL4"}, {:max_x, 35}},
    participant_address_line_5: {{"79", "APL5"}, {:max_x, 35}},
    participant_post_code: {{"79", "APPC"}, {:max_X, 8}},
    participant_country_of_addressee: {{"79", "APCY"}, {:fixed_a, 2}},
    participant_short_name: {{"79", "MPSN"}, {:max_X, 18}},
    participant_status: {{"79", "CPRS"}, {:enum, {:fixed_a, 1}, @participant_statuses}},
    liability_limit: {{"79", "VLLT"}, {:decimal, 15}},
    liability_position: {{"79", "VLPN"}, :signed_quantity},
    stamp_override: {{"79", "FSTO"}, {:enum, {:fixed_a, 1}, @stamp_overrides}},
    investor_type: {{"79", "CIVT"}, {:enum, {:fixed_a, 1}, CT0018.investor_types()}},
    name_investor: {{"79", "MINV"}, {:max_y, 150}},
    address_line_1: {{"79", "ALN1"}, {:max_y, 35}},
    address_line_2: {{"79", "ALN2"}, {:max_y, 35}},
    address_line_3: {{"79", "ALN3"}, {:max_y, 35}},
    address_line_4: {{"79", "ALN4"}, {:max_y, 35}},
    address_line_5: {{"79", "ALN5"}, {:max_y, 35}},
    post_code: {{"79", "APCD"}, {:max_Y, 8}},
    country_of_addressee: {{"79", "ACTY"}, {:fixed_a, 2}},
    regulator_id: {{"79", "IRGL"}, {:max_an, 5}},
    market_firm: {{"79", "FMKT"}, :flag},
    allow_tolerance_match: {{"79", "FTOL"}, :flag},
    stripper: {{"79", "FSTP"}, {:enum, {:fixed_a, 1}, @stripper_codes}},
    receive_cross_border_settlement: {{"79", "FCBC"}, :flag},
    default_payment_currency: {{"79", "CDPC"}, {:fixed_a, 3}},
    payment_currency_override: {{"79", "FPCO"}, :flag},
    default_member_account: {{"79", "IDMA"}, {:max_s, 8}},
    clearing_member_code: {{"79", "MCMC"}, {:max_X, 11}},
    settlement_netting_principal_indicator: {{"79", "FSNP"}, :flag},
    dividend_mandate: {{"79", "FDVM"}, {:enum, {:fixed_a, 1}, @dividend_mandates}},
    reporting_firm_identification: {{"79", "IRFI"}, {:max_an, 11}},
    reporting_firm_code_type:
      {{"79", "CRFC"}, {:enum, {:fixed_a, 1}, @reporting_firm_code_types}},
    country_of_residence: {{"79", "CCRD"}, {:fixed_a, 2}},
    next_suppress_open_positions: {{"79", "FNSO"}, :flag},
    suppress_gross_txn_iso_changes:
      {{"79", "CSGT"}, {:enum, {:max_s, 1}, @suppress_gross_txn_iso_changes}},
    allow_utf_tolerance_match: {{"79", "FUTM"}, :flag},
    participant_lei: {{"79", "IPLI"}, {:fixed_an, 20}},
    participant_lei_status:
      {{"79", "CPLS"}, {:enum, {:fixed_a, 1}, CT0001.issuer_lei_statuses()}},
    participant_country_of_incorporation: {{"79", "CPCN"}, {:fixed_a, 2}},
    natural_person_id: {{"79", "INPI"}, {:max_w, 200}},
    # Annex A2.995.1 (p. 402)
    natural_person_id_status:
      {{"79", "CNPS"}, {:enum, {:fixed_a, 1}, CT0001.issuer_lei_statuses()}},
    csd_custodian_indicator: {{"79", "FCUS"}, :flag},
    # Companion Chapter 6 fields
    central_sponsor_id: {{"79", "ICSI"}, :bic},
    settlement_firm_id: {{"79", "ISFI"}, {:max_an, 11}},
    tso_dealing_capacity:
      {{"79", "CTDC"}, {:enum, {:fixed_a, 1}, CT0020.tso_dealing_capacities()}},
    settlement_party_id: {{"79", "ISPI"}, {:max_an, 5}},
    account_id: {{"83C", nil}, {:max_s, 8}},
    trade_feed_party_status: {{"79", "CTFP"}, {:enum, {:fixed_a, 1}, @enabled_deleted_statuses}},
    ccp_id: {{"79", "ICCP"}, {:max_an, 5}},
    trade_system_of_origin: {{"79", "CTSU"}, {:fixed_an, 1}},
    dealing_firm_id: {{"79", "IDFI"}, {:max_an, 11}},
    house_client_indicator:
      {{"79", "CHCI"}, {:enum, {:max_s, 1}, CT0020.house_client_indicators()}},
    clearing_member_id: {{"79", "ICLM"}, {:max_an, 5}},
    next_clearing_member_id: {{"79", "INCM"}, {:max_an, 5}},
    ccp_trade_input_allowed: {{"79", "FTIA"}, :flag},
    ccp_clearing_status: {{"79", "CCCS"}, {:enum, {:fixed_a, 1}, @clearing_and_issuer_statuses}},
    tso_participant_id: {{"79", "ITPI"}, {:max_an, 11}},
    tso_participant_status: {{"79", "CTPS"}, {:enum, {:fixed_a, 1}, @enabled_deleted_statuses}},
    mmi_issuer_id: {{"79", "IMII"}, {:max_an, 8}},
    mmi_issuer_name: {{"79", "MMIN"}, {:max_W, 35}},
    mmi_issuer_status: {{"79", "CMIS"}, {:enum, {:fixed_a, 1}, @clearing_and_issuer_statuses}}
  }

  @block_configs %{
    investor_details: {:struct, InvestorName},
    regulator_ids: {:unwrap, :regulator_id}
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
