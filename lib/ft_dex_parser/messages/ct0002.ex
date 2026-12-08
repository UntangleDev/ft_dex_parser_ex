defmodule FtDexParser.Messages.CT0002 do
  @moduledoc """
  Shared repeating-block struct, Annex A component definitions, and code tables
  for corporate action and dividend election messages in **Chapter 9 — Corporate
  Actions and Proxy Voting** (Templates `CT0002`, `CT0048`, and `CT0204` of
  FTDex V29.0).
  """

  alias FtDexParser.Messages.{ASMP, CT0018, CT0020}

  defmodule Benefit do
    @moduledoc """
    A single benefit detail entry inside the `benefit_details` repeating block
    of `KCAP` (Template `CT0002`, Chapter 9.2 of FTDex V29.0; up to 20 per
    corporate action).
    """

    @enforce_keys [
      :corporate_action_option,
      :benefit_type,
      :benefit_ratio,
      :debit_or_credit,
      :benefit_percentage,
      :option_status
    ]
    defstruct [
      :corporate_action_option,
      :benefit_type,
      :benefit_security,
      :benefit_ratio,
      :debit_or_credit,
      :benefit_percentage,
      :currency_code,
      :escrow_account_id,
      :assented_line,
      :option_status,
      :technical_issuer_option_number
    ]

    @type t :: %__MODULE__{
            corporate_action_option: non_neg_integer(),
            benefit_type: String.t(),
            benefit_security: String.t() | nil,
            benefit_ratio: Decimal.t(),
            debit_or_credit: String.t(),
            benefit_percentage: Decimal.t(),
            currency_code: String.t() | nil,
            escrow_account_id: String.t() | nil,
            assented_line: String.t() | nil,
            option_status: String.t(),
            technical_issuer_option_number: String.t() | nil
          }
  end

  # Annex A2.274 CORPORATE ACTION TYPE (:79:/CCAT/, 3a)
  @corporate_action_types %{
    "CAP" => "Capitalisations",
    "CHD" => "Cash Dividends",
    "CPP" => "Call Payments/Partly Paids",
    "CRP" => "Capital Repayments",
    "CSL" => "Consolidations",
    "CVN" => "Conversions",
    "DRW" => "Drawings",
    "DWO" => "Dividends With Options",
    "ENF" => "Enfranchisements",
    "ESD" => "Enhanced Scrip Dividends",
    "ITP" => "Interest Payments",
    "OOE" => "Open Offer (Entitlements)",
    "OOO" => "Other Types Of Open Offer",
    "PPU" => "Pari Passu",
    "RDM" => "Redemptions",
    "RII" => "Rights Issues",
    "RNM" => "Redenominations and Renominalisations",
    "SCD" => "Scrip Dividends",
    "SDV" => "Sub-divisions",
    "SOA" => "Schemes of Arrangement",
    "SUB" => "Subscriptions",
    "TKO" => "Take Over"
  }

  # Annex A2.272 CORPORATE ACTION STATUS (:79:/CCAS/, 1a)
  @corporate_action_statuses %{
    "D" => "Deleted",
    "E" => "Enabled",
    "N" => "New",
    "P" => "Pre-authorised",
    "S" => "Disabled"
  }

  # Annex A2.118 BENEFIT TYPE (:79:/CBNT/, 1a)
  @benefit_types %{
    "C" => "Cash",
    "S" => "Stock"
  }

  # Annex A2.1153 OPTION STATUS (:79:/COST/, 1a)
  @option_statuses %{
    "E" => "Enabled",
    "S" => "Disabled, elections valid",
    "W" => "Disabled, elections invalid"
  }

  # Annex A2.881 MANDATORY OR VOLUNTARY IND (:79:/CMVI/, 1a)
  @mandatory_or_voluntary_indicators %{
    "C" => "Mandatory with choice of distribution",
    "M" => "Mandatory",
    "V" => "Voluntary"
  }

  # Annex A2.541 DIVIDEND TYPE (:79:/CDVT/, 1a)
  @dividend_types %{
    "F" => "Final",
    "I" => "Interim",
    "R" => "Regular",
    "S" => "Special"
  }

  # Annex A2.712 GROSS OR NET INDICATOR (:79:/CGON/, 1a)
  @gross_or_net_indicators %{
    "G" => "Gross",
    "N" => "Net"
  }

  # Annex A2.559 ELECTION TRANSACTION TYPE (:79:/CETT/, 3a)
  @election_transaction_types %{
    "ESA" => "Escrow account adjustment",
    "MTM" => "Many to many",
    "TTE" => "Transfer to escrow",
    "USE" => "Unmatched stock event"
  }

  # Annex A2.139 CA DISTRIBUTION TYPE (:79:/CCDT/, 1a)
  @ca_distribution_types %{
    "R" => "Rolling",
    "S" => "Static"
  }

  # Annex A2.551 ELECTION (:79:/CELF/, 4a incl. spaces)
  @election_forms %{
    "BOTH" => "Paper form and electronic",
    "ELON" => "Electronic only",
    "PAON" => "Paper form only",
    "    " => "Not applicable"
  }

  # Annex A2.1622 SRDII ELIGIBLE INDICATOR (:79:/FSEL/, 1a incl. space — not a boolean flag)
  @srdii_eligible_indicators %{
    "Y" => "Eligible and message chain started by issuer",
    "N" => "Eligible and message chain not started by issuer",
    " " => "Not SRDII eligible or not supplied"
  }

  # Annex A2.1853 TRANSACTION CA OPTION STATUS (:79:/CTCO/, 1a)
  @transaction_ca_option_statuses %{
    "A" => "Alleged to you",
    "I" => "Option input by you",
    "M" => "Matched",
    "N" => "Neither",
    "S" => "Mismatch"
  }

  # Annex A2.532 DISTRIBUTION TYPE (:79:/CDTT/, 1a)
  @distribution_types %{
    "C" => "Currency",
    "D" => "Drip",
    "S" => "Scrip"
  }

  # Annex A2.497 DELETION REQUEST STATUS (:79:/CDRS/, 1a)
  @deletion_request_statuses %{
    "G" => "Accepted",
    "H" => "Rejected",
    "N" => "Not Requested",
    "Q" => "Requested"
  }

  # Annex A2.537 DIVIDEND ELECTION STATUS (:79:/CDVE/, 1a)
  @dividend_election_statuses %{
    "A" => "Available",
    "C" => "Deleted",
    "G" => "Accepted",
    "H" => "Rejected",
    "X" => "Expired",
    "Z" => "Archived"
  }

  # Annex A2.536 DIVIDEND ELECTION REJECTION REASON (:79:/CERR/, 1a)
  @dividend_election_rejection_reasons %{
    "A" => "Evergreen elections not permitted by company",
    "B" => "Once only scrip/DRIP elections not permitted by company",
    "C" => "Partial elections not permitted by company",
    "D" => "Company does not offer a scrip facility",
    "E" => "Company does not offer a DRIP facility",
    "F" => "Company does not offer a currency election facility",
    "G" => "Currency election type not permitted by company",
    "H" => "Member not present on register",
    "I" => "Scrip election received but it is a DRIP",
    "J" => "DRIP election received but it is a scrip",
    "K" => "Election not held by registrar",
    "L" => "Too late",
    "M" => "Other"
  }

  defdelegate debit_or_credit_values(), to: ASMP
  defdelegate dependent_trades(), to: CT0020
  defdelegate transaction_types(), to: CT0018

  @doc "Valid `:79:/CCAT/` corporate action type codes (Annex A2.274)."
  @spec corporate_action_types() :: %{String.t() => String.t()}
  def corporate_action_types, do: @corporate_action_types

  @doc "Valid `:79:/CCAS/` corporate action status codes (Annex A2.272)."
  @spec corporate_action_statuses() :: %{String.t() => String.t()}
  def corporate_action_statuses, do: @corporate_action_statuses

  @doc "Valid `:79:/CBNT/` benefit type codes (Annex A2.118)."
  @spec benefit_types() :: %{String.t() => String.t()}
  def benefit_types, do: @benefit_types

  @doc "Valid `:79:/COST/` corporate action option status codes (Annex A2.1153)."
  @spec option_statuses() :: %{String.t() => String.t()}
  def option_statuses, do: @option_statuses

  @doc "Valid `:79:/CMVI/` mandatory/voluntary indicator codes (Annex A2.881)."
  @spec mandatory_or_voluntary_indicators() :: %{String.t() => String.t()}
  def mandatory_or_voluntary_indicators, do: @mandatory_or_voluntary_indicators

  @doc "Valid `:79:/CDVT/` dividend type codes (Annex A2.541)."
  @spec dividend_types() :: %{String.t() => String.t()}
  def dividend_types, do: @dividend_types

  @doc "Valid `:79:/CGON/` gross/net indicator codes (Annex A2.712)."
  @spec gross_or_net_indicators() :: %{String.t() => String.t()}
  def gross_or_net_indicators, do: @gross_or_net_indicators

  @doc "Valid `:79:/CETT/` election transaction type codes (Annex A2.559)."
  @spec election_transaction_types() :: %{String.t() => String.t()}
  def election_transaction_types, do: @election_transaction_types

  @doc "Valid `:79:/CCDT/` corporate action distribution type codes (Annex A2.139)."
  @spec ca_distribution_types() :: %{String.t() => String.t()}
  def ca_distribution_types, do: @ca_distribution_types

  @doc "Valid `:79:/CELF/` election form codes (Annex A2.551, includes 4 spaces)."
  @spec election_forms() :: %{String.t() => String.t()}
  def election_forms, do: @election_forms

  @doc "Valid `:79:/FSEL/` SRDII eligible indicator codes (Annex A2.1622, includes space)."
  @spec srdii_eligible_indicators() :: %{String.t() => String.t()}
  def srdii_eligible_indicators, do: @srdii_eligible_indicators

  @doc "Valid `:79:/CTCO/` transaction CA option status codes (Annex A2.1853)."
  @spec transaction_ca_option_statuses() :: %{String.t() => String.t()}
  def transaction_ca_option_statuses, do: @transaction_ca_option_statuses

  @doc "Valid `:79:/CDTT/` income distribution type codes (Annex A2.532)."
  @spec distribution_types() :: %{String.t() => String.t()}
  def distribution_types, do: @distribution_types

  @doc "Valid `:79:/CDRS/` deletion request status codes (Annex A2.497)."
  @spec deletion_request_statuses() :: %{String.t() => String.t()}
  def deletion_request_statuses, do: @deletion_request_statuses

  @doc "Valid `:79:/CDVE/` dividend election status codes (Annex A2.537)."
  @spec dividend_election_statuses() :: %{String.t() => String.t()}
  def dividend_election_statuses, do: @dividend_election_statuses

  @doc "Valid `:79:/CERR/` dividend election rejection reason codes (Annex A2.536)."
  @spec dividend_election_rejection_reasons() :: %{String.t() => String.t()}
  def dividend_election_rejection_reasons, do: @dividend_election_rejection_reasons

  @fields %{
    # CT0002
    isin: {{"35B", nil}, :isin},
    corporate_action_type: {{"79", "CCAT"}, {:enum, {:fixed_a, 3}, @corporate_action_types}},
    receiving_agent_id: {{"79", "IRCA"}, {:max_an, 5}},
    special_ex_date: {{"79", "ESXD"}, :date},
    ex_date: {{"31X", nil}, :date},
    record_date: {{"79", "EREC"}, :date},
    payment_date: {{"31C", nil}, :date},
    corporate_action_number: {{"79", "UCAN"}, {:max_n, 4}},
    corporate_action_status: {{"79", "CCAS"}, {:enum, {:fixed_a, 1}, @corporate_action_statuses}},
    generates_claims: {{"79", "FGNC"}, :flag},
    corporate_action_description: {{"79", "DCAC"}, {:max_W, 35}},
    corporate_action_description_2: {{"79", "DCA2"}, {:max_W, 35}},
    corporate_action_description_3: {{"79", "DCA3"}, {:max_W, 35}},
    corporate_action_description_4: {{"79", "DCA4"}, {:max_W, 35}},
    dbv_exclusion: {{"79", "FSTF"}, :flag},
    corporate_action_option: {{"79", "NCAO"}, {:max_n, 2}},
    benefit_type: {{"79", "CBNT"}, {:enum, {:fixed_a, 1}, @benefit_types}},
    benefit_security: {{"79", "IBSC"}, :isin},
    benefit_ratio: {{"79", "VBNR"}, {:decimal, 15}},
    debit_or_credit: {{"23", nil}, {:enum, {:max_a, 6}, ASMP.debit_or_credit_values()}},
    benefit_percentage: {{"79", "VBPC"}, {:decimal, 15}},
    currency_code: {{"32E", nil}, {:fixed_a, 3}},
    escrow_account_id: {{"79", "UEWA"}, {:max_s, 8}},
    assented_line: {{"79", "IASL"}, :isin},
    option_status: {{"79", "COST"}, {:enum, {:fixed_a, 1}, @option_statuses}},
    technical_issuer_option_number: {{"79", "NMON"}, {:max_an, 3}},
    transformation_date: {{"79", "ETFD"}, :date},
    last_acceptance_date: {{"79", "ELAD"}, :date},
    last_acceptance_time: {{"79", "TLAT"}, :time},
    mandatory_or_voluntary_ind:
      {{"79", "CMVI"}, {:enum, {:fixed_a, 1}, @mandatory_or_voluntary_indicators}},
    dividend_type: {{"79", "CDVT"}, {:enum, {:fixed_a, 1}, @dividend_types}},
    gross_or_net_indicator: {{"79", "CGON"}, {:enum, {:fixed_a, 1}, @gross_or_net_indicators}},
    corporate_action_reference: {{"79", "UCAR"}, {:max_Q, 16}},
    corporate_action_tax_exempt: {{"79", "FCTE"}, :flag},
    stripped_isin: {{"79", "ISTI"}, :isin},
    election_transaction_type:
      {{"79", "CETT"}, {:enum, {:fixed_a, 3}, @election_transaction_types}},
    withdrawable_election: {{"79", "FWDE"}, :flag},
    ca_distribution_type: {{"79", "CCDT"}, {:enum, {:fixed_a, 1}, @ca_distribution_types}},
    foreign_tax_override: {{"79", "VFTO"}, {:fixed_decimal, 3, 6}},
    allow_tax_exemption: {{"79", "FATE"}, :flag},
    default_option_number: {{"79", "NDON"}, {:max_n, 2}},
    first_close_date: {{"79", "EFCD"}, :date},
    extended_close_date: {{"79", "ESCD"}, :date},
    final_close_date: {{"79", "EFLC"}, :date},
    lapse_date: {{"79", "ELPS"}, :date},
    unconditional_date: {{"79", "EUCD"}, :date},
    wholly_unconditional_date: {{"79", "EWUC"}, :date},
    compulsory_purchase_start_date: {{"79", "ECPS"}, :date},
    compulsory_purchase_end_date: {{"79", "ECPE"}, :date},
    last_ccp_instruction_date: {{"79", "ELCI"}, :date},
    last_ccp_instruction_time: {{"79", "TLCI"}, :time},
    market_deadline_date: {{"79", "EMDD"}, :date},
    market_deadline_time: {{"79", "TMDD"}, :time},
    linked_ca_isin: {{"79", "ILCI"}, :isin},
    linked_ca_number: {{"79", "ULCN"}, {:max_n, 4}},
    election: {{"79", "CELF"}, {:enum, {:max_s, 4}, @election_forms}},
    fractions_paid_by_issuer: {{"79", "FFPI"}, :flag},
    link_to_web_page: {{"79", "ILWP"}, {:max_x, 200}},
    start_of_election_period_date: {{"79", "ESEP"}, :date},
    last_participation_date: {{"79", "ELPD"}, :date},
    srdii_eligible_indicator: {{"79", "FSEL"}, {:enum, {:max_s, 1}, @srdii_eligible_indicators}},
    # CT0048
    transaction_id: {{"79", "ITXN"}, {:max_an, 16}},
    transaction_reference: {{"20", nil}, {:max_Q, 16}},
    dependent_trade: {{"79", "CDPT"}, {:enum, {:fixed_a, 1}, CT0020.dependent_trades()}},
    skip_transformation: {{"79", "FSKT"}, :flag},
    counterparty_option: {{"79", "NCPO"}, {:max_n, 2}},
    counterparty_skip_transform: {{"79", "FCST"}, :flag},
    counterparty_id: {{"79", "ICOP"}, {:max_an, 5}},
    transaction_type: {{"79", "CTXT"}, {:enum, {:fixed_a, 3}, CT0018.transaction_types()}},
    transaction_ca_option_status:
      {{"79", "CTCO"}, {:enum, {:fixed_a, 1}, @transaction_ca_option_statuses}},
    # CT0204
    dividend_election_id: {{"79", "IDVE"}, {:max_an, 16}},
    dividend_election_reference: {{"79", "UDER"}, {:max_W, 16}},
    participant_id: {{"79", "IPRT"}, {:max_an, 5}},
    account_id: {{"83C", nil}, {:max_s, 8}},
    evergreen: {{"79", "FEVG"}, :flag},
    distribution_type: {{"79", "CDTT"}, {:enum, {:fixed_a, 1}, @distribution_types}},
    number_of_shares_elected: {{"79", "NNOS"}, {:decimal, 15}},
    non_crest_election: {{"79", "FNCE"}, :flag},
    deletion_request_status: {{"79", "CDRS"}, {:enum, {:fixed_a, 1}, @deletion_request_statuses}},
    contact_details: {{"79", "DCTD"}, {:max_w, 80}},
    dividend_election_status:
      {{"79", "CDVE"}, {:enum, {:fixed_a, 1}, @dividend_election_statuses}},
    dividend_election_rejection_reason:
      {{"79", "CERR"}, {:enum, {:fixed_a, 1}, @dividend_election_rejection_reasons}},
    dividend_election_rejection_note: {{"79", "DERN"}, {:max_w, 35}},
    input_timestamp: {{"79", "SINP"}, :timestamp},
    last_amended_timestamp: {{"79", "SLAT"}, :timestamp}
  }

  @block_configs %{
    benefit_details: {:struct, Benefit},
    link_to_web_pages: {:unwrap, :link_to_web_page}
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
