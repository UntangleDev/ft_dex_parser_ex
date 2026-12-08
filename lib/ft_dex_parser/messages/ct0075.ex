defmodule FtDexParser.Messages.CT0075 do
  @moduledoc """
  Shared repeating-block structs, Annex A component definitions, and code tables
  for meeting announcement and results messages in **Chapter 9 — Corporate
  Actions and Proxy Voting** (Templates `CT0075` and `CT0076` of FTDex V29.0).
  """

  defmodule ParticipationMethod do
    @moduledoc """
    A participation method occurrence inside `participation_methods` of
    `KMAN`, `KMAA`, and `KMAP` v003 (`CT0075`, up to 6 entries).
    """

    @enforce_keys [:participation_method]
    defstruct [
      :participation_method,
      :notification_deadline_date,
      :notification_deadline_time,
      :voting_deadline_date,
      :voting_deadline_time
    ]

    @type t :: %__MODULE__{
            participation_method: String.t(),
            notification_deadline_date: Date.t() | nil,
            notification_deadline_time: Time.t() | nil,
            voting_deadline_date: Date.t() | nil,
            voting_deadline_time: Time.t() | nil
          }
  end

  defmodule ProxyAppointment do
    @moduledoc """
    A proxy appointment occurrence inside `proxy_appointments` of `KMAN`,
    `KMAA`, and `KMAP` (`CT0075`, up to 4 entries).
    """

    @enforce_keys [:proxy_appointment]
    defstruct [
      :proxy_appointment,
      :proxy_appointment_description,
      :proxy_appointment_description_2,
      :proxy_appointment_description_3
    ]

    @type t :: %__MODULE__{
            proxy_appointment: String.t(),
            proxy_appointment_description: String.t() | nil,
            proxy_appointment_description_2: String.t() | nil,
            proxy_appointment_description_3: String.t() | nil
          }
  end

  defmodule Resolution do
    @moduledoc """
    A meeting resolution occurrence inside `meeting_resolutions` of `KMAN`,
    `KMAA`, and `KMAP` (`CT0075`, up to 40 entries).
    """

    @enforce_keys [:resolution_number]
    defstruct [
      :resolution_number,
      :resolution_subject_type,
      :resolution_type,
      :resolution_description,
      :resolution_description_2,
      :resolution_description_3,
      :resolution_description_4,
      :resolution_description_5,
      :submitted_by,
      :resolution_status,
      :resolution_voting_options,
      :vote_type,
      :resolution_url
    ]

    @type t :: %__MODULE__{
            resolution_number: String.t(),
            resolution_subject_type: String.t() | nil,
            resolution_type: String.t() | nil,
            resolution_description: String.t() | nil,
            resolution_description_2: String.t() | nil,
            resolution_description_3: String.t() | nil,
            resolution_description_4: String.t() | nil,
            resolution_description_5: String.t() | nil,
            submitted_by: String.t() | nil,
            resolution_status: String.t() | nil,
            resolution_voting_options: String.t() | nil,
            vote_type: String.t() | nil,
            resolution_url: String.t() | nil
          }
  end

  defmodule Deadline do
    @moduledoc """
    A meeting deadline occurrence inside `deadline_details` of `KMAN`, `KMAA`,
    and `KMAP` v003 (`CT0075`, up to 6 entries).
    """

    @enforce_keys [:meeting_deadline_description, :meeting_deadline_date]
    defstruct [
      :meeting_deadline_description,
      :meeting_deadline_date,
      :meeting_deadline_time
    ]

    @type t :: %__MODULE__{
            meeting_deadline_description: String.t(),
            meeting_deadline_date: Date.t(),
            meeting_deadline_time: Time.t() | nil
          }
  end

  defmodule ResolutionResult do
    @moduledoc """
    A resolution result occurrence inside `resolution_results` of `KMRA` and
    `KMRP` (`CT0076`, up to 40 entries).
    """

    @enforce_keys [:resolution_number]
    defstruct [
      :resolution_number,
      :resolution_result,
      :total_votes_for,
      :total_votes_against,
      :total_votes_withheld
    ]

    @type t :: %__MODULE__{
            resolution_number: String.t(),
            resolution_result: String.t() | nil,
            total_votes_for: non_neg_integer() | nil,
            total_votes_against: non_neg_integer() | nil,
            total_votes_withheld: non_neg_integer() | nil
          }
  end

  # Annex A2.924 MEETING TYPE (:79:/CMGT/, 3a)
  @meeting_types %{
    "AGM" => "Annual General Meeting",
    "EGM" => "Extraordinary General Meeting",
    "OGM" => "Ordinary General Meeting",
    "CRT" => "Court",
    "CLS" => "Class",
    "OTH" => "Other"
  }

  # Annex A2.922 MEETING STATUS (:79:/CMTG/, 3a)
  @meeting_statuses %{
    "ACT" => "Active",
    "DIS" => "Disabled, Meeting Closed",
    "CAN" => "Disabled, Meeting Cancelled"
  }

  # Annex A2.1204 PARTICIPATION METHOD (:79:/CPME/, 4a)
  @participation_methods %{
    "MAIL" => "Correspondence",
    "PHYS" => "In Person",
    "PHNV" => "Present But Not Voting",
    "PRXY" => "Proxy Voting",
    "VIRT" => "Virtual",
    "EVOT" => "Electronic Voting"
  }

  # Annex A2.1292 PROXY APPOINTMENT (:79:/CPXA/, 3a)
  @proxy_appointments %{
    "CHR" => "Chairman",
    "IND" => "Independent",
    "OTH" => "Other"
  }

  # Annex A2.1415 RESOLUTION SUBJECT TYPE (:79:/CRSJ/, 3a)
  @resolution_subject_types %{
    "ACC" => "Accounts",
    "DIR" => "Directors",
    "LIQ" => "Liquidation",
    "REM" => "Remuneration",
    "OTH" => "Other"
  }

  # Annex A2.1416 RESOLUTION TYPE (:79:/CRMT/, 3a)
  @resolution_types %{
    "ORD" => "Ordinary",
    "SPC" => "Special",
    "XTR" => "Extraordinary",
    "OTH" => "Other"
  }

  # Annex A2.1691 SUBMITTED BY (:79:/CSBB/, 3a)
  @submitted_by_codes %{
    "BRD" => "Board",
    "SHD" => "Shareholder",
    "MGM" => "Management"
  }

  # Annex A2.1414 RESOLUTION STATUS (:79:/CRLS/, 1a)
  @resolution_statuses %{
    "E" => "Enabled",
    "D" => "Disabled"
  }

  # Annex A2.1966 VOTE TYPE (:79:/CVTT/, 1a)
  @vote_types %{
    "A" => "Advisory",
    "B" => "Binding"
  }

  # Annex A2.1413 RESOLUTION RESULT (:79:/CRSR/, 1a)
  @resolution_results %{
    "P" => "Passed",
    "Q" => "Passed (poll result)",
    "F" => "Failed",
    "G" => "Failed (poll result)"
  }

  @doc "Valid `:79:/CMGT/` meeting type codes (Annex A2.924)."
  @spec meeting_types() :: %{String.t() => String.t()}
  def meeting_types, do: @meeting_types

  @doc "Valid `:79:/CMTG/` meeting status codes (Annex A2.922)."
  @spec meeting_statuses() :: %{String.t() => String.t()}
  def meeting_statuses, do: @meeting_statuses

  @doc "Valid `:79:/CPME/` participation method codes (Annex A2.1204)."
  @spec participation_methods() :: %{String.t() => String.t()}
  def participation_methods, do: @participation_methods

  @doc "Valid `:79:/CPXA/` proxy appointment codes (Annex A2.1292)."
  @spec proxy_appointments() :: %{String.t() => String.t()}
  def proxy_appointments, do: @proxy_appointments

  @doc "Valid `:79:/CRSJ/` resolution subject type codes (Annex A2.1415)."
  @spec resolution_subject_types() :: %{String.t() => String.t()}
  def resolution_subject_types, do: @resolution_subject_types

  @doc "Valid `:79:/CRMT/` resolution type codes (Annex A2.1416)."
  @spec resolution_types() :: %{String.t() => String.t()}
  def resolution_types, do: @resolution_types

  @doc "Valid `:79:/CSBB/` resolution submitted-by codes (Annex A2.1691)."
  @spec submitted_by_codes() :: %{String.t() => String.t()}
  def submitted_by_codes, do: @submitted_by_codes

  @doc "Valid `:79:/CRLS/` resolution status codes (Annex A2.1414)."
  @spec resolution_statuses() :: %{String.t() => String.t()}
  def resolution_statuses, do: @resolution_statuses

  @doc "Valid `:79:/CVTT/` vote type codes (Annex A2.1966)."
  @spec vote_types() :: %{String.t() => String.t()}
  def vote_types, do: @vote_types

  @doc "Valid `:79:/CRSR/` resolution result codes (Annex A2.1413)."
  @spec resolution_results() :: %{String.t() => String.t()}
  def resolution_results, do: @resolution_results

  @fields %{
    announcement_reference_number: {{"79", "IARN"}, {:max_an, 10}},
    issuer_meeting_reference: {{"79", "DIMR"}, {:max_w, 35}},
    meeting_type: {{"79", "CMGT"}, {:enum, {:fixed_a, 3}, @meeting_types}},
    meeting_description: {{"79", "DMT1"}, {:max_w, 35}},
    meeting_description_2: {{"79", "DMT2"}, {:max_w, 35}},
    meeting_description_3: {{"79", "DMT3"}, {:max_w, 35}},
    meeting_description_4: {{"79", "DMT4"}, {:max_w, 35}},
    location_of_meeting: {{"79", "ALOM"}, {:max_w, 35}},
    location_of_meeting_2: {{"79", "ALO2"}, {:max_w, 35}},
    location_of_meeting_3: {{"79", "ALO3"}, {:max_w, 35}},
    location_of_meeting_4: {{"79", "ALO4"}, {:max_w, 35}},
    link_to_web_page: {{"79", "ILWP"}, {:max_x, 200}},
    issuer_name: {{"79", "MINA"}, {:max_w, 140}},
    issuers_agent_id: {{"79", "IIAI"}, {:max_an, 5}},
    isin: {{"35B", nil}, :isin},
    ratio_holding: {{"79", "VRHD"}, {:decimal, 15}},
    ratio_entitlement: {{"79", "VRET"}, {:decimal, 15}},
    meeting_date: {{"79", "EMTG"}, :date},
    meeting_time: {{"79", "TTOM"}, :time},
    entitlement_date: {{"79", "EETT"}, :date},
    entitlement_time: {{"79", "TETT"}, :time},
    last_date_to_appoint: {{"79", "ELTA"}, :date},
    last_time_to_appoint: {{"79", "TLTA"}, :time},
    meeting_status: {{"79", "CMTG"}, {:enum, {:fixed_a, 3}, @meeting_statuses}},
    for_vote_allowed: {{"79", "FFVA"}, :flag},
    against_vote_allowed: {{"79", "FAVA"}, :flag},
    discretionary_vote_allowed: {{"79", "FDVT"}, :flag},
    vote_withheld_allowed: {{"79", "FVWA"}, :flag},
    participation_method: {{"79", "CPME"}, {:enum, {:fixed_a, 4}, @participation_methods}},
    notification_deadline_date: {{"79", "ENOD"}, :date},
    notification_deadline_time: {{"79", "TNOT"}, :time},
    voting_deadline_date: {{"79", "EVOD"}, :date},
    voting_deadline_time: {{"79", "TVOT"}, :time},
    proxy_appointment: {{"79", "CPXA"}, {:enum, {:fixed_a, 3}, @proxy_appointments}},
    proxy_appointment_description: {{"79", "DPAD"}, {:max_w, 35}},
    proxy_appointment_description_2: {{"79", "DPA2"}, {:max_w, 35}},
    proxy_appointment_description_3: {{"79", "DPA3"}, {:max_w, 35}},
    resolution_number: {{"79", "IRNM"}, {:max_an, 5}},
    resolution_subject_type: {{"79", "CRSJ"}, {:enum, {:fixed_a, 3}, @resolution_subject_types}},
    resolution_type: {{"79", "CRMT"}, {:enum, {:fixed_a, 3}, @resolution_types}},
    resolution_description: {{"79", "DRS1"}, {:max_w, 35}},
    resolution_description_2: {{"79", "DRS2"}, {:max_w, 35}},
    resolution_description_3: {{"79", "DRS3"}, {:max_w, 35}},
    resolution_description_4: {{"79", "DRS4"}, {:max_w, 35}},
    resolution_description_5: {{"79", "DRS5"}, {:max_w, 35}},
    submitted_by: {{"79", "CSBB"}, {:enum, {:fixed_a, 3}, @submitted_by_codes}},
    resolution_status: {{"79", "CRLS"}, {:enum, {:fixed_a, 1}, @resolution_statuses}},
    resolution_voting_options: {{"79", "CRVO"}, {:fixed_a, 13}},
    vote_type: {{"79", "CVTT"}, {:enum, {:fixed_a, 1}, @vote_types}},
    resolution_url: {{"79", "DREU"}, {:max_w, 200}},
    meeting_deadline_description: {{"79", "DMDD"}, {:max_w, 100}},
    meeting_deadline_date: {{"79", "EMFD"}, :date},
    meeting_deadline_time: {{"79", "TMFT"}, :time},
    # CT0076
    resolution_result: {{"79", "CRSR"}, {:enum, {:fixed_a, 1}, @resolution_results}},
    total_votes_for: {{"79", "NTVF"}, {:max_n, 15}},
    total_votes_against: {{"79", "NTVA"}, {:max_n, 15}},
    total_votes_withheld: {{"79", "NTVW"}, {:max_n, 15}}
  }

  @block_configs %{
    participation_methods: {:struct, ParticipationMethod},
    proxy_appointments: {:struct, ProxyAppointment},
    meeting_resolutions: {:struct, Resolution},
    deadline_details: {:struct, Deadline},
    resolution_results: {:struct, ResolutionResult}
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
      {:struct, mod} = Map.fetch!(@block_configs, name)
      Map.update!(acc, name, &Enum.map(&1, fn m -> struct!(mod, m) end))
    end)
  end
end
