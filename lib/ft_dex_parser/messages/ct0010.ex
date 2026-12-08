defmodule FtDexParser.Messages.CT0010 do
  @moduledoc """
  Shared Annex A component definitions and code tables for **Chapter 7 —
  Member Accounts** (Templates `CT0010`, `CT0068`, `CT0072`, `CT0073`,
  `CT0077`, `CT0078`, and `CT0208` of FTDex V29.0).
  """

  alias FtDexParser.Messages.{CT0007, CT0020}

  # Annex A2.931 MEMBER ACCOUNT TAX STATUS (:79:/CMAX/, 1a)
  @tax_statuses %{
    "A" => "Standard rate (default)",
    "C" => "1.5%",
    "Z" => "Tax exempt"
  }

  # Annex A2.925 MEMBER ACCOUNT CATEGORY (:79:/CMAC/, 1a)
  @account_categories %{
    "A" => "Individuals",
    "B" => "Charity, church etc.",
    "C" => "Insurance company",
    "D" => "Pension fund",
    "E" => "Investment trust",
    "F" => "Unit trust",
    "G" => "Bank",
    "H" => "Building society",
    "I" => "Other financial",
    "J" => "Non-financial company",
    "K" => "Central Government",
    "L" => "Local Government",
    "M" => "Public corporation",
    "N" => "Overseas: owner in EU",
    "O" => "Overseas: owner outside EU",
    "P" => "Multiple ownership (including pooled nominees)"
  }

  # Annex A2.932 MEMBER ACCOUNT TYPE (:79:/CMAT/, 1a)
  @account_types %{
    "O" => "Ordinary account"
  }

  # Annex A2.930 MEMBER ACCOUNT STATUS (:79:/CMAS/, 1a)
  @account_statuses %{
    "D" => "Deleted",
    "E" => "Enabled",
    "S" => "Disabled",
    "X" => "Expired"
  }

  # Annex A2.928 MEMBER ACCOUNT DELETION STATUS (:79:/CADS/, 1a)
  @deletion_statuses %{
    "D" => "Deleted",
    "F" => "Failed",
    "R" => "Requested",
    "X" => "Expired"
  }

  # Annex A2.927 MEMBER ACCOUNT DELETION FAILURE REASON (:79:/CADF/, 1a)
  @deletion_failure_reasons %{
    "A" => "Non-zero Available balance",
    "B" => "Non-zero Deposit Link balance",
    "C" => "Non-zero Escrow balance",
    "D" => "Non-zero Escrow Hold balance",
    "E" => "Open transaction exists",
    "F" => "Trade Feed Party relationship exists",
    "G" => "Open instruction exists",
    "H" => "Escrow account on open transaction",
    "I" => "Corporate action exists with benefit for this member account"
  }

  # Annex A2.360 CSDR ACCOUNT TYPE (:79:/CCAY/, fixed 2a)
  @csdr_account_types %{
    "IS" => "Individually Segregated Account",
    "OM" => "Omnibus Account",
    "OW" => "Own Account"
  }

  # Annex A2.526 DIRECT INPUT INDICATOR (:79:/CDIP/, 1a)
  @direct_input_indicators %{
    "B" => "Both gross and net trades created",
    "G" => "Gross trades only created",
    "N" => "Net trades only created",
    "X" => "Neither gross nor net trades created"
  }

  # Annex A2.933 MEMBER ACCOUNT VOTING OPTION STATUS (:79:/CMVO/, 1a)
  @voting_option_statuses %{
    "D" => "Deleted",
    "E" => "Enabled",
    "N" => "New"
  }

  defdelegate reporting_firm_code_types(), to: CT0007
  defdelegate transaction_report_markers(), to: CT0020

  @doc "Valid `:79:/CMAX/` member account tax status codes (Annex A2.931)."
  @spec tax_statuses() :: %{String.t() => String.t()}
  def tax_statuses, do: @tax_statuses

  @doc "Valid `:79:/CMAC/` member account category codes (Annex A2.925)."
  @spec account_categories() :: %{String.t() => String.t()}
  def account_categories, do: @account_categories

  @doc "Valid `:79:/CMAT/` member account type codes (Annex A2.932)."
  @spec account_types() :: %{String.t() => String.t()}
  def account_types, do: @account_types

  @doc "Valid `:79:/CMAS/` member account status codes (Annex A2.930)."
  @spec account_statuses() :: %{String.t() => String.t()}
  def account_statuses, do: @account_statuses

  @doc "Valid `:79:/CADS/` member account deletion status codes (Annex A2.928)."
  @spec deletion_statuses() :: %{String.t() => String.t()}
  def deletion_statuses, do: @deletion_statuses

  @doc "Valid `:79:/CADF/` member account deletion failure reasons (Annex A2.927)."
  @spec deletion_failure_reasons() :: %{String.t() => String.t()}
  def deletion_failure_reasons, do: @deletion_failure_reasons

  @doc "Valid `:79:/CCAY/` CSDR account type codes (Annex A2.360)."
  @spec csdr_account_types() :: %{String.t() => String.t()}
  def csdr_account_types, do: @csdr_account_types

  @doc "Valid `:79:/CDIP/` direct input indicator codes (Annex A2.526)."
  @spec direct_input_indicators() :: %{String.t() => String.t()}
  def direct_input_indicators, do: @direct_input_indicators

  @doc "Valid `:79:/CMVO/` member account voting option statuses (Annex A2.933)."
  @spec voting_option_statuses() :: %{String.t() => String.t()}
  def voting_option_statuses, do: @voting_option_statuses

  @fields %{
    account_id: {{"83C", nil}, {:max_s, 8}},
    member_account_tax_status: {{"79", "CMAX"}, {:enum, {:fixed_a, 1}, @tax_statuses}},
    member_account_description: {{"79", "DMAD"}, {:max_x, 35}},
    member_account_category: {{"79", "CMAC"}, {:enum, {:fixed_a, 1}, @account_categories}},
    member_account_type: {{"79", "CMAT"}, {:enum, {:fixed_a, 1}, @account_types}},
    bank_id: {{"79", "IBNK"}, {:max_an, 5}},
    cap_name: {{"79", "UCAP"}, {:max_Y, 8}},
    next_bank_id: {{"79", "INBK"}, {:max_an, 5}},
    next_cap_name: {{"79", "UNCP"}, {:max_Y, 8}},
    member_account_status: {{"79", "CMAS"}, {:enum, {:fixed_a, 1}, @account_statuses}},
    member_account_deletion_date: {{"79", "EADD"}, :date},
    member_account_deletion_status: {{"79", "CADS"}, {:enum, {:fixed_a, 1}, @deletion_statuses}},
    member_account_deletion_failure_reason:
      {{"79", "CADF"}, {:enum, {:fixed_a, 1}, @deletion_failure_reasons}},
    repo_indicator: {{"79", "FRPI"}, :flag},
    next_repo_indicator: {{"79", "FNRI"}, :flag},
    reporting_firm_identification: {{"79", "IRFI"}, {:max_an, 11}},
    reporting_firm_code_type:
      {{"79", "CRFC"}, {:enum, {:fixed_a, 1}, CT0007.reporting_firm_code_types()}},
    secured_credit_indicator: {{"79", "FSCI"}, :flag},
    next_secured_credit_indicator: {{"79", "FNSC"}, :flag},
    csdr_account_type: {{"79", "CCAY"}, {:enum, {:fixed_a, 2}, @csdr_account_types}},
    participant_id: {{"79", "IPRT"}, {:max_an, 5}},
    central_sponsor_id: {{"79", "ICSI"}, :bic},
    direct_input_indicator: {{"79", "CDIP"}, {:enum, {:fixed_a, 1}, @direct_input_indicators}},
    ois_indicator: {{"79", "FOIS"}, :flag},
    default_nationality_declaration: {{"79", "CDND"}, {:fixed_a, 2}},
    transaction_report_marker:
      {{"79", "CTRM"}, {:enum, {:fixed_a, 1}, CT0020.transaction_report_markers()}},
    settlement_netting_principal_id: {{"79", "ISNP"}, {:max_an, 5}},
    allow_settlement_netting: {{"79", "FASN"}, :flag},
    voting_service_provider_id: {{"79", "IVSP"}, {:max_an, 5}},
    next_voting_service_provider_id: {{"79", "INVS"}, {:max_an, 5}},
    member_account_voting_option_status:
      {{"79", "CMVO"}, {:enum, {:fixed_a, 1}, @voting_option_statuses}},
    auto_split: {{"79", "FAPT"}, :flag},
    minimum_split_value: {{"79", "VMSP"}, :unsigned_amount}
  }

  @doc false
  def field(attr, presence) do
    {key, type_spec} = Map.fetch!(@fields, attr)
    {key, attr, presence, type_spec}
  end

  @doc false
  def build_template(entries) do
    Enum.map(entries, fn {attr, presence} -> field(attr, presence) end)
  end
end
