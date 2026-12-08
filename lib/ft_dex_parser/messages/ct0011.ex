defmodule FtDexParser.Messages.CT0011 do
  @moduledoc """
  Shared Annex A component definitions and code tables for **Chapter 8 — Caps
  and Cash Memorandum Accounts** (Templates `CT0011` and `CT0012` of FTDex
  V29.0).
  """

  alias FtDexParser.Messages.CT0020

  # Annex A2.145 CAP STATUS (:79:/CCPS/, 1a)
  @cap_statuses %{
    "D" => "Deleted",
    "E" => "Enabled",
    "N" => "New",
    "S" => "Disabled"
  }

  # Annex A2.231 CMA STATUS (:79:/CCMS/, 1a)
  @cma_statuses %{
    "A" => "Active",
    "I" => "Inactive"
  }

  defdelegate payment_types(), to: CT0020

  @doc "Valid `:79:/CCPS/` cap status codes (Annex A2.145)."
  @spec cap_statuses() :: %{String.t() => String.t()}
  def cap_statuses, do: @cap_statuses

  @doc "Valid `:79:/CCMS/` CMA status codes (Annex A2.231)."
  @spec cma_statuses() :: %{String.t() => String.t()}
  def cma_statuses, do: @cma_statuses

  @fields %{
    cap_name: {{"79", "UCAP"}, {:max_Y, 8}},
    participant_id: {{"79", "IPRT"}, {:max_an, 5}},
    bank_id: {{"79", "IBNK"}, {:max_an, 5}},
    currency_code: {{"32E", nil}, {:fixed_a, 3}},
    secured_limit: {{"79", "VSCL"}, {:decimal, 15}},
    unsecured_limit: {{"79", "VUSL"}, {:decimal, 15}},
    current_position: {{"79", "VCUR"}, :signed_quantity},
    repo_value: {{"79", "VRPV"}, :unsigned_amount},
    cap_status: {{"79", "CCPS"}, {:enum, {:fixed_a, 1}, @cap_statuses}},
    effective_date: {{"79", "EEFF"}, :date},
    margined_stock_value: {{"79", "VMSV"}, {:decimal, 15}},
    repo_limit: {{"79", "VRPL"}, {:decimal, 15}},
    selection_date: {{"79", "ESEL"}, :date},
    headroom: {{"79", "VHDR"}, :signed_quantity},
    cap_position_timestamp: {{"79", "SCPP"}, :timestamp},
    payment_type: {{"79", "CPYT"}, {:enum, {:fixed_a, 1}, CT0020.payment_types()}},
    cash_memorandum_account_name: {{"79", "DCMA"}, {:max_x, 35}},
    postings_available: {{"79", "FPTA"}, :flag},
    cma_status: {{"79", "CCMS"}, {:enum, {:fixed_a, 1}, @cma_statuses}}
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
