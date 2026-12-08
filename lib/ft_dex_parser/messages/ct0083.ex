defmodule FtDexParser.Messages.CT0083 do
  @moduledoc """
  Shared repeating-block structs, Annex A component definitions, and code tables
  for proxy voting instruction and execution confirmation messages in
  **Chapter 9 — Corporate Actions and Proxy Voting** (Templates `CT0083`,
  `CT0084`, `CT0085`, `CT0086`, `CT0230`, and `CT0231` of FTDex V29.0).
  """

  alias FtDexParser.Messages.{CT0018, CT0075}
  alias FtDexParser.Messages.CT0018.Investor

  defmodule VotingInstruction do
    @moduledoc """
    A single resolution voting instruction inside `voting_instructions` of
    `KPIN`, `KPIA`, and `KPIP` (`CT0083`, up to 40 entries).

    Note that all `total_holding_*` fields (`:79:/VTHF/`, `:79:/VTHA/`, etc.)
    are `1a` boolean flags per Annex A despite their `V`-prefixed codewords.
    """

    @enforce_keys [:resolution_number]
    defstruct [
      :resolution_number,
      :quantity_for,
      :total_holding_for,
      :quantity_against,
      :total_holding_against,
      :quantity_withheld,
      :total_holding_withheld,
      :quantity_discretionary,
      :total_holding_discretionary,
      :quantity_abstain,
      :total_holding_abstain,
      :quantity_against_management,
      :total_holding_against_management,
      :quantity_blank,
      :total_holding_blank,
      :quantity_chairman,
      :total_holding_chairman,
      :quantity_no_action,
      :total_holding_no_action,
      :quantity_one_year,
      :total_holding_one_year,
      :quantity_two_years,
      :total_holding_two_years,
      :quantity_three_years,
      :total_holding_three_years,
      :quantity_with_management,
      :total_holding_with_management
    ]

    @type t :: %__MODULE__{
            resolution_number: String.t(),
            quantity_for: Decimal.t() | nil,
            total_holding_for: boolean() | nil,
            quantity_against: Decimal.t() | nil,
            total_holding_against: boolean() | nil,
            quantity_withheld: Decimal.t() | nil,
            total_holding_withheld: boolean() | nil,
            quantity_discretionary: Decimal.t() | nil,
            total_holding_discretionary: boolean() | nil,
            quantity_abstain: Decimal.t() | nil,
            total_holding_abstain: boolean() | nil,
            quantity_against_management: Decimal.t() | nil,
            total_holding_against_management: boolean() | nil,
            quantity_blank: Decimal.t() | nil,
            total_holding_blank: boolean() | nil,
            quantity_chairman: Decimal.t() | nil,
            total_holding_chairman: boolean() | nil,
            quantity_no_action: Decimal.t() | nil,
            total_holding_no_action: boolean() | nil,
            quantity_one_year: Decimal.t() | nil,
            total_holding_one_year: boolean() | nil,
            quantity_two_years: Decimal.t() | nil,
            total_holding_two_years: boolean() | nil,
            quantity_three_years: Decimal.t() | nil,
            total_holding_three_years: boolean() | nil,
            quantity_with_management: Decimal.t() | nil,
            total_holding_with_management: boolean() | nil
          }
  end

  defmodule Selection do
    @moduledoc """
    A single proxy instruction selector inside `selections` of `KPIQ` (`CT0084`)
    and `KVCQ` (`CT0231`). Both `:79:/IPII/` and `:79:/UPIF/` tags are marked
    `M/N` — both tags must appear per occurrence, and either may be empty (`nil`).
    """

    defstruct [:proxy_instruction_id, :proxy_instruction_reference]

    @type t :: %__MODULE__{
            proxy_instruction_id: String.t() | nil,
            proxy_instruction_reference: String.t() | nil
          }
  end

  defmodule ExecutionVote do
    @moduledoc """
    A single resolution execution confirmation entry inside `voting_instructions`
    of `KVCN`, `KVCA`, and `KVCP` (`CT0230`, up to 40 entries).
    """

    @enforce_keys [:resolution_number, :resolution_withdrawn]
    defstruct [
      :resolution_number,
      :quantity_for,
      :quantity_against,
      :quantity_withheld,
      :quantity_discretionary,
      :quantity_abstain,
      :quantity_against_management,
      :quantity_blank,
      :quantity_chairman,
      :quantity_no_action,
      :quantity_one_year,
      :quantity_two_years,
      :quantity_three_years,
      :quantity_with_management,
      :resolution_withdrawn
    ]

    @type t :: %__MODULE__{
            resolution_number: String.t(),
            quantity_for: Decimal.t() | nil,
            quantity_against: Decimal.t() | nil,
            quantity_withheld: Decimal.t() | nil,
            quantity_discretionary: Decimal.t() | nil,
            quantity_abstain: Decimal.t() | nil,
            quantity_against_management: Decimal.t() | nil,
            quantity_blank: Decimal.t() | nil,
            quantity_chairman: Decimal.t() | nil,
            quantity_no_action: Decimal.t() | nil,
            quantity_one_year: Decimal.t() | nil,
            quantity_two_years: Decimal.t() | nil,
            quantity_three_years: Decimal.t() | nil,
            quantity_with_management: Decimal.t() | nil,
            resolution_withdrawn: boolean()
          }
  end

  # Annex A2.1298 PROXY INSTRUCTION STATUS (:79:/CPIS/, 1a)
  @proxy_instruction_statuses %{
    "A" => "New",
    "B" => "Amended",
    "C" => "Deleted",
    "D" => "Disabled - meeting closed",
    "E" => "Disabled - meeting cancelled",
    "F" => "Disabled - member expired",
    "Z" => "Archived"
  }

  # Annex A2.812 ISSUERS AGENT RETRIEVAL STATUS (:79:/CIAS/, 1a)
  @issuers_agent_retrieval_statuses %{
    "U" => "Unseen",
    "T" => "Taken"
  }

  # Annex A2.974 MODALITY OF COUNTING (:79:/CMOC/, 4an)
  @modalities_of_counting %{
    "EVAM" => "Electronic At Meeting",
    "EVBM" => "Electronic Before",
    "PVBM" => "Paper Before",
    "PVAM" => "Physical At Meeting"
  }

  defdelegate participation_methods(), to: CT0075
  defdelegate proxy_appointments(), to: CT0075
  defdelegate investor_types(), to: CT0018

  @doc "Valid `:79:/CPIS/` proxy instruction status codes (Annex A2.1298)."
  @spec proxy_instruction_statuses() :: %{String.t() => String.t()}
  def proxy_instruction_statuses, do: @proxy_instruction_statuses

  @doc "Valid `:79:/CIAS/` issuer's agent retrieval status codes (Annex A2.812)."
  @spec issuers_agent_retrieval_statuses() :: %{String.t() => String.t()}
  def issuers_agent_retrieval_statuses, do: @issuers_agent_retrieval_statuses

  @doc "Valid `:79:/CMOC/` modality of counting codes (Annex A2.974)."
  @spec modalities_of_counting() :: %{String.t() => String.t()}
  def modalities_of_counting, do: @modalities_of_counting

  @fields %{
    proxy_instruction_id: {{"79", "IPII"}, {:max_an, 10}},
    proxy_instruction_reference: {{"79", "UPIF"}, {:max_W, 16}},
    issuer_meeting_reference: {{"79", "DIMR"}, {:max_w, 35}},
    participant_id: {{"79", "IPRT"}, {:max_an, 5}},
    account_id: {{"83C", nil}, {:max_s, 8}},
    isin: {{"35B", nil}, :isin},
    announcement_reference_number: {{"79", "IARN"}, {:max_an, 10}},
    issuers_agent_id: {{"79", "IIAI"}, {:max_an, 5}},
    contact_details: {{"79", "DCTD"}, {:max_w, 80}},
    participation_method:
      {{"79", "CPME"}, {:enum, {:fixed_a, 4}, CT0075.participation_methods()}},
    execution_confirmation_required: {{"79", "FECR"}, :flag},
    shareholder_name: {{"79", "MSNA"}, {:max_w, 140}},
    shareholder_legal_person_id: {{"79", "ISLI"}, {:max_w, 50}},
    shareholder_natural_person_id: {{"79", "ISNI"}, {:max_w, 35}},
    proxy_appointment: {{"79", "CPXA"}, {:enum, {:fixed_a, 3}, CT0075.proxy_appointments()}},
    proxy_appointment_description: {{"79", "DPAD"}, {:max_w, 35}},
    proxy_appointment_description_2: {{"79", "DPA2"}, {:max_w, 35}},
    proxy_appointment_description_3: {{"79", "DPA3"}, {:max_w, 35}},
    proxy_instruction_status:
      {{"79", "CPIS"}, {:enum, {:fixed_a, 1}, @proxy_instruction_statuses}},
    original_input_timestamp: {{"79", "SOIT"}, :timestamp},
    last_amended_timestamp: {{"79", "SLAT"}, :timestamp},
    status_changed_timestamp: {{"79", "SSCH"}, :timestamp},
    issuers_agent_retrieval_status:
      {{"79", "CIAS"}, {:enum, {:fixed_a, 1}, @issuers_agent_retrieval_statuses}},
    issuers_agent_retrieval_timestamp: {{"79", "SART"}, :timestamp},
    vote_execution_message_received_timestamp: {{"79", "SMVR"}, :timestamp},
    vote_execution_timestamp: {{"79", "SVRT"}, :timestamp},
    issuer_name: {{"79", "MINA"}, {:max_w, 140}},
    meeting_date: {{"79", "EMTG"}, :date},
    meeting_time: {{"79", "TTOM"}, :time},
    shareholder_third_party_name: {{"79", "MSTP"}, {:max_w, 140}},
    modality_of_counting: {{"79", "CMOC"}, {:enum, {:fixed_an, 4}, @modalities_of_counting}},
    resolution_number: {{"79", "IRNM"}, {:max_an, 5}},
    quantity_for: {{"79", "VQTF"}, {:decimal, 15}},
    total_holding_for: {{"79", "VTHF"}, :flag},
    quantity_against: {{"79", "VQTA"}, {:decimal, 15}},
    total_holding_against: {{"79", "VTHA"}, :flag},
    quantity_withheld: {{"79", "VQTW"}, {:decimal, 15}},
    total_holding_withheld: {{"79", "VTHW"}, :flag},
    quantity_discretionary: {{"79", "VQTD"}, {:decimal, 15}},
    total_holding_discretionary: {{"79", "VTHD"}, :flag},
    quantity_abstain: {{"79", "VQAB"}, {:decimal, 15}},
    total_holding_abstain: {{"79", "VTAB"}, :flag},
    quantity_against_management: {{"79", "VQAM"}, {:decimal, 15}},
    total_holding_against_management: {{"79", "VTAM"}, :flag},
    quantity_blank: {{"79", "VQTB"}, {:decimal, 15}},
    total_holding_blank: {{"79", "VTHB"}, :flag},
    quantity_chairman: {{"79", "VQTC"}, {:decimal, 15}},
    total_holding_chairman: {{"79", "VTHC"}, :flag},
    quantity_no_action: {{"79", "VQNA"}, {:decimal, 15}},
    total_holding_no_action: {{"79", "VTNA"}, :flag},
    quantity_one_year: {{"79", "VQ1Y"}, {:decimal, 15}},
    total_holding_one_year: {{"79", "VT1Y"}, :flag},
    quantity_two_years: {{"79", "VQ2Y"}, {:decimal, 15}},
    total_holding_two_years: {{"79", "VT2Y"}, :flag},
    quantity_three_years: {{"79", "VQ3Y"}, {:decimal, 15}},
    total_holding_three_years: {{"79", "VT3Y"}, :flag},
    quantity_with_management: {{"79", "VQWM"}, {:decimal, 15}},
    total_holding_with_management: {{"79", "VTWM"}, :flag},
    resolution_withdrawn: {{"79", "FRSW"}, :flag}
  }

  @block_configs %{
    voting_instructions: {:struct, VotingInstruction},
    investor_details: {:struct, Investor},
    selections: {:struct, Selection}
  }

  @execution_block_configs %{
    voting_instructions: {:struct, ExecutionVote}
  }

  @doc false
  def block_configs, do: @block_configs

  @doc false
  def execution_block_configs, do: @execution_block_configs

  @doc false
  def voting_instruction_items(1) do
    Enum.map(
      [
        {:resolution_number, :required},
        {:quantity_for, :optional},
        {:total_holding_for, :optional},
        {:quantity_against, :optional},
        {:total_holding_against, :optional},
        {:quantity_withheld, :optional},
        {:total_holding_withheld, :optional},
        {:quantity_discretionary, :optional},
        {:total_holding_discretionary, :optional}
      ],
      fn {a, p} -> field(a, p) end
    )
  end

  def voting_instruction_items(2) do
    voting_instruction_items(1) ++
      Enum.map(
        [
          {:quantity_abstain, :optional},
          {:total_holding_abstain, :optional},
          {:quantity_against_management, :optional},
          {:total_holding_against_management, :optional},
          {:quantity_blank, :optional},
          {:total_holding_blank, :optional},
          {:quantity_chairman, :optional},
          {:total_holding_chairman, :optional},
          {:quantity_no_action, :optional},
          {:total_holding_no_action, :optional},
          {:quantity_one_year, :optional},
          {:total_holding_one_year, :optional},
          {:quantity_two_years, :optional},
          {:total_holding_two_years, :optional},
          {:quantity_three_years, :optional},
          {:total_holding_three_years, :optional},
          {:quantity_with_management, :optional},
          {:total_holding_with_management, :optional}
        ],
        fn {a, p} -> field(a, p) end
      )
  end

  @doc false
  def execution_vote_items do
    Enum.map(
      [
        {:resolution_number, :required},
        {:quantity_for, :optional},
        {:quantity_against, :optional},
        {:quantity_withheld, :optional},
        {:quantity_discretionary, :optional},
        {:quantity_abstain, :optional},
        {:quantity_against_management, :optional},
        {:quantity_blank, :optional},
        {:quantity_chairman, :optional},
        {:quantity_no_action, :optional},
        {:quantity_one_year, :optional},
        {:quantity_two_years, :optional},
        {:quantity_three_years, :optional},
        {:quantity_with_management, :optional},
        {:resolution_withdrawn, :required}
      ],
      fn {a, p} -> field(a, p) end
    )
  end

  @doc false
  def selection_block do
    {:block, :selections, 1,
     [
       field(:proxy_instruction_id, :required_nullable),
       field(:proxy_instruction_reference, :required_nullable)
     ]}
  end

  @doc false
  def field(attr, presence) do
    {key, type_spec} = Map.fetch!(@fields, attr)
    {key, attr, presence, type_spec}
  end

  @doc false
  def build_template(entries) do
    Enum.map(entries, fn
      {:raw_block, block} ->
        block

      {:block, attr, min_count, item_entries} ->
        {:block, attr, min_count, Enum.map(item_entries, fn {a, p} -> field(a, p) end)}

      {attr, presence} ->
        field(attr, presence)
    end)
  end

  @doc false
  def cast_blocks(attrs, block_names, configs \\ @block_configs) do
    Enum.reduce(block_names, attrs, fn name, acc ->
      {:struct, mod} = Map.fetch!(configs, name)
      Map.update!(acc, name, &Enum.map(&1, fn m -> struct!(mod, m) end))
    end)
  end
end
