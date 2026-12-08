defmodule FtDexParser.Messages.KCAP do
  @moduledoc """
  Parser and struct for `KCAP` (versions `007`, `008`, and `009`) — Corporate
  Action Details Response (Template `CT0002`, Chapter 9.2.3 of FTDex V29.0).

  Returned in response to `KCAQ` (or via `CT0014` static/MMI file changes) with
  full corporate action static data and `0+` `benefit_details` (up to 20).
  Version `008` adds `linked_ca_isin`, `linked_ca_number`, `election`
  (`:79:/CELF/`, incl. 4 spaces), and `fractions_paid_by_issuer` (`Y`).
  Version `009` additionally includes `0+` unwrapped `link_to_web_pages`
  (`:79:/ILWP/`, up to 2 chunks), `start_of_election_period_date`,
  `last_participation_date`, and `srdii_eligible_indicator` (`:79:/FSEL/`,
  `"Y"`, `"N"`, or `" "`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0002
  alias FtDexParser.Messages.CT0002.Benefit

  @enforce_keys [
    :header,
    :isin,
    :corporate_action_type,
    :receiving_agent_id,
    :corporate_action_number,
    :corporate_action_status,
    :generates_claims,
    :corporate_action_description,
    :dbv_exclusion,
    :benefit_details
  ]
  defstruct [
    :header,
    :isin,
    :corporate_action_type,
    :receiving_agent_id,
    :special_ex_date,
    :ex_date,
    :record_date,
    :payment_date,
    :corporate_action_number,
    :corporate_action_status,
    :generates_claims,
    :corporate_action_description,
    :corporate_action_description_2,
    :corporate_action_description_3,
    :corporate_action_description_4,
    :dbv_exclusion,
    :transformation_date,
    :last_acceptance_date,
    :last_acceptance_time,
    :mandatory_or_voluntary_ind,
    :dividend_type,
    :gross_or_net_indicator,
    :corporate_action_reference,
    :corporate_action_tax_exempt,
    :stripped_isin,
    :election_transaction_type,
    :withdrawable_election,
    :ca_distribution_type,
    :foreign_tax_override,
    :allow_tax_exemption,
    :default_option_number,
    :first_close_date,
    :extended_close_date,
    :final_close_date,
    :lapse_date,
    :unconditional_date,
    :wholly_unconditional_date,
    :compulsory_purchase_start_date,
    :compulsory_purchase_end_date,
    :last_ccp_instruction_date,
    :last_ccp_instruction_time,
    :market_deadline_date,
    :market_deadline_time,
    :linked_ca_isin,
    :linked_ca_number,
    :election,
    :fractions_paid_by_issuer,
    :start_of_election_period_date,
    :last_participation_date,
    :srdii_eligible_indicator,
    benefit_details: [],
    link_to_web_pages: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          isin: String.t(),
          corporate_action_type: String.t(),
          receiving_agent_id: String.t(),
          special_ex_date: Date.t() | nil,
          ex_date: Date.t() | nil,
          record_date: Date.t() | nil,
          payment_date: Date.t() | nil,
          corporate_action_number: non_neg_integer(),
          corporate_action_status: String.t(),
          generates_claims: boolean(),
          corporate_action_description: String.t(),
          corporate_action_description_2: String.t() | nil,
          corporate_action_description_3: String.t() | nil,
          corporate_action_description_4: String.t() | nil,
          dbv_exclusion: boolean(),
          benefit_details: [Benefit.t()],
          transformation_date: Date.t() | nil,
          last_acceptance_date: Date.t() | nil,
          last_acceptance_time: Time.t() | nil,
          mandatory_or_voluntary_ind: String.t() | nil,
          dividend_type: String.t() | nil,
          gross_or_net_indicator: String.t() | nil,
          corporate_action_reference: String.t() | nil,
          corporate_action_tax_exempt: boolean() | nil,
          stripped_isin: String.t() | nil,
          election_transaction_type: String.t() | nil,
          withdrawable_election: boolean() | nil,
          ca_distribution_type: String.t() | nil,
          foreign_tax_override: Decimal.t() | nil,
          allow_tax_exemption: boolean() | nil,
          default_option_number: non_neg_integer() | nil,
          first_close_date: Date.t() | nil,
          extended_close_date: Date.t() | nil,
          final_close_date: Date.t() | nil,
          lapse_date: Date.t() | nil,
          unconditional_date: Date.t() | nil,
          wholly_unconditional_date: Date.t() | nil,
          compulsory_purchase_start_date: Date.t() | nil,
          compulsory_purchase_end_date: Date.t() | nil,
          last_ccp_instruction_date: Date.t() | nil,
          last_ccp_instruction_time: Time.t() | nil,
          market_deadline_date: Date.t() | nil,
          market_deadline_time: Time.t() | nil,
          linked_ca_isin: String.t() | nil,
          linked_ca_number: non_neg_integer() | nil,
          election: String.t() | nil,
          fractions_paid_by_issuer: boolean() | nil,
          link_to_web_pages: [String.t()],
          start_of_election_period_date: Date.t() | nil,
          last_participation_date: Date.t() | nil,
          srdii_eligible_indicator: String.t() | nil
        }

  @v7_entries [
    {:isin, :required},
    {:corporate_action_type, :required},
    {:receiving_agent_id, :required},
    {:special_ex_date, :optional},
    {:ex_date, :optional},
    {:record_date, :optional},
    {:payment_date, :optional},
    {:corporate_action_number, :required},
    {:corporate_action_status, :required},
    {:generates_claims, :required},
    {:corporate_action_description, :required},
    {:corporate_action_description_2, :optional},
    {:corporate_action_description_3, :optional},
    {:corporate_action_description_4, :optional},
    {:dbv_exclusion, :required},
    {:block, :benefit_details, 0,
     [
       {:corporate_action_option, :required},
       {:benefit_type, :required},
       {:benefit_security, :optional},
       {:benefit_ratio, :required},
       {:debit_or_credit, :required},
       {:benefit_percentage, :required},
       {:currency_code, :optional},
       {:escrow_account_id, :optional_nullable},
       {:assented_line, :optional},
       {:option_status, :required},
       {:technical_issuer_option_number, :optional}
     ]},
    {:transformation_date, :optional},
    {:last_acceptance_date, :optional},
    {:last_acceptance_time, :optional},
    {:mandatory_or_voluntary_ind, :optional},
    {:dividend_type, :optional},
    {:gross_or_net_indicator, :optional},
    {:corporate_action_reference, :optional},
    {:corporate_action_tax_exempt, :optional},
    {:stripped_isin, :optional},
    {:election_transaction_type, :optional},
    {:withdrawable_election, :optional},
    {:ca_distribution_type, :optional},
    {:foreign_tax_override, :optional},
    {:allow_tax_exemption, :optional},
    {:default_option_number, :optional},
    {:first_close_date, :optional},
    {:extended_close_date, :optional},
    {:final_close_date, :optional},
    {:lapse_date, :optional},
    {:unconditional_date, :optional},
    {:wholly_unconditional_date, :optional},
    {:compulsory_purchase_start_date, :optional},
    {:compulsory_purchase_end_date, :optional},
    {:last_ccp_instruction_date, :optional},
    {:last_ccp_instruction_time, :optional},
    {:market_deadline_date, :optional},
    {:market_deadline_time, :optional}
  ]

  @v8_extra [
    {:linked_ca_isin, :optional},
    {:linked_ca_number, :optional},
    {:election, :optional},
    {:fractions_paid_by_issuer, :required}
  ]

  @v9_extra [
    {:block, :link_to_web_pages, 0,
     [
       {:link_to_web_page, :required}
     ]},
    {:start_of_election_period_date, :optional},
    {:last_participation_date, :optional},
    {:srdii_eligible_indicator, :optional}
  ]

  @template_v7 CT0002.build_template(@v7_entries)
  @template_v8 CT0002.build_template(@v7_entries ++ @v8_extra)
  @template_v9 CT0002.build_template(@v7_entries ++ @v8_extra ++ @v9_extra)

  @doc false
  def __template__(7), do: @template_v7
  def __template__(8), do: @template_v8
  def __template__(9), do: @template_v9

  @doc """
  Parses a `KCAP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "KCAP",
             versions: [7, 8, 9],
             direction: :response,
             participant_id: :forbidden,
             line: fallback_line
           ),
         template = __template__(header.version),
         {:ok, attrs} <-
           Template.parse(body_fields, template,
             item_number: header.item_number,
             fallback_line: fallback_line
           ) do
      blocks =
        if header.version == 9,
          do: [:benefit_details, :link_to_web_pages],
          else: [:benefit_details]

      {:ok,
       struct!(
         __MODULE__,
         attrs
         |> Map.put(:header, header)
         |> CT0002.cast_blocks(blocks)
       )}
    end
  end

  Compiler.defbody(:parse_body_v7, @template_v7, blocks: %{benefit_details: {:struct, Benefit}})
  Compiler.defbody(:parse_body_v8, @template_v8, blocks: %{benefit_details: {:struct, Benefit}})

  Compiler.defbody(:parse_body_v9, @template_v9,
    blocks: %{
      benefit_details: {:struct, Benefit},
      link_to_web_pages: {:unwrap, :link_to_web_page}
    }
  )

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "KCAP",
          version: 7,
          item_response_number: rsq,
          function_participant_id: nil,
          data_participant_id: nil
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) do
    parse_body_v7(header, bin, line)
  end

  def parse_bin(
        %CrestHeader{
          sub_message_type: "KCAP",
          version: 8,
          item_response_number: rsq,
          function_participant_id: nil,
          data_participant_id: nil
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) do
    parse_body_v8(header, bin, line)
  end

  def parse_bin(
        %CrestHeader{
          sub_message_type: "KCAP",
          version: 9,
          item_response_number: rsq,
          function_participant_id: nil,
          data_participant_id: nil
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) do
    parse_body_v9(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
