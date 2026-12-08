defmodule FtDexParser.Messages.KMAN do
  @moduledoc """
  Parser and struct for `KMAN` (versions `002` and `003`) — Meeting Announcement
  Input (Template `CT0075`, Chapter 9.4.3 of FTDex V29.0).

  Version `002` carries `last_date_to_appoint`, `last_time_to_appoint`, the four
  meeting-level `*_vote_allowed` flags, mandatory `proxy_appointments` (`1+`),
  and mandatory `meeting_resolutions` (`1+`). Version `003` replaces those with
  `issuer_meeting_reference`, `issuer_name`, optional `participation_methods`
  (`0+`), optional `proxy_appointments` (`0+`), per-resolution
  `resolution_voting_options`/`vote_type`/`resolution_url`, and optional
  `deadline_details` (`0+`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0075
  alias FtDexParser.Messages.CT0075.{Deadline, ParticipationMethod, ProxyAppointment, Resolution}

  @enforce_keys [
    :header,
    :meeting_type,
    :meeting_description,
    :issuers_agent_id,
    :isin,
    :ratio_holding,
    :ratio_entitlement,
    :meeting_date,
    :meeting_time,
    :entitlement_date,
    :proxy_appointments,
    :meeting_resolutions
  ]
  defstruct [
    :header,
    :issuer_meeting_reference,
    :meeting_type,
    :meeting_description,
    :meeting_description_2,
    :meeting_description_3,
    :meeting_description_4,
    :location_of_meeting,
    :location_of_meeting_2,
    :location_of_meeting_3,
    :location_of_meeting_4,
    :link_to_web_page,
    :issuer_name,
    :issuers_agent_id,
    :isin,
    :ratio_holding,
    :ratio_entitlement,
    :meeting_date,
    :meeting_time,
    :entitlement_date,
    :entitlement_time,
    :last_date_to_appoint,
    :last_time_to_appoint,
    :for_vote_allowed,
    :against_vote_allowed,
    :discretionary_vote_allowed,
    :vote_withheld_allowed,
    participation_methods: [],
    proxy_appointments: [],
    meeting_resolutions: [],
    deadline_details: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          issuer_meeting_reference: String.t() | nil,
          meeting_type: String.t(),
          meeting_description: String.t(),
          meeting_description_2: String.t() | nil,
          meeting_description_3: String.t() | nil,
          meeting_description_4: String.t() | nil,
          location_of_meeting: String.t() | nil,
          location_of_meeting_2: String.t() | nil,
          location_of_meeting_3: String.t() | nil,
          location_of_meeting_4: String.t() | nil,
          link_to_web_page: String.t() | nil,
          issuer_name: String.t() | nil,
          issuers_agent_id: String.t(),
          isin: String.t(),
          ratio_holding: Decimal.t(),
          ratio_entitlement: Decimal.t(),
          meeting_date: Date.t(),
          meeting_time: Time.t(),
          entitlement_date: Date.t(),
          entitlement_time: Time.t() | nil,
          last_date_to_appoint: Date.t() | nil,
          last_time_to_appoint: Time.t() | nil,
          for_vote_allowed: boolean() | nil,
          against_vote_allowed: boolean() | nil,
          discretionary_vote_allowed: boolean() | nil,
          vote_withheld_allowed: boolean() | nil,
          participation_methods: [ParticipationMethod.t()],
          proxy_appointments: [ProxyAppointment.t()],
          meeting_resolutions: [Resolution.t()],
          deadline_details: [Deadline.t()]
        }

  @common_head [
    {:meeting_type, :required},
    {:meeting_description, :required},
    {:meeting_description_2, :optional},
    {:meeting_description_3, :optional},
    {:meeting_description_4, :optional},
    {:location_of_meeting, :optional},
    {:location_of_meeting_2, :optional},
    {:location_of_meeting_3, :optional},
    {:location_of_meeting_4, :optional},
    {:link_to_web_page, :optional}
  ]

  @common_mid [
    {:issuers_agent_id, :required},
    {:isin, :required},
    {:ratio_holding, :required},
    {:ratio_entitlement, :required},
    {:meeting_date, :required},
    {:meeting_time, :required},
    {:entitlement_date, :required},
    {:entitlement_time, :optional}
  ]

  @proxy_items [
    {:proxy_appointment, :required},
    {:proxy_appointment_description, :optional},
    {:proxy_appointment_description_2, :optional},
    {:proxy_appointment_description_3, :optional}
  ]

  @resolution_v2_items [
    {:resolution_number, :required},
    {:resolution_subject_type, :required},
    {:resolution_type, :required},
    {:resolution_description, :required},
    {:resolution_description_2, :optional},
    {:resolution_description_3, :optional},
    {:resolution_description_4, :optional},
    {:resolution_description_5, :optional},
    {:submitted_by, :optional},
    {:resolution_status, :optional}
  ]

  @template_v2 CT0075.build_template(
                 @common_head ++
                   @common_mid ++
                   [
                     {:last_date_to_appoint, :required},
                     {:last_time_to_appoint, :required},
                     {:for_vote_allowed, :required},
                     {:against_vote_allowed, :required},
                     {:discretionary_vote_allowed, :required},
                     {:vote_withheld_allowed, :required},
                     {:block, :proxy_appointments, 1, @proxy_items},
                     {:block, :meeting_resolutions, 1, @resolution_v2_items}
                   ]
               )

  @template_v3 CT0075.build_template(
                 [{:issuer_meeting_reference, :optional}] ++
                   @common_head ++
                   [{:issuer_name, :optional}] ++
                   @common_mid ++
                   [
                     {:block, :participation_methods, 0,
                      [
                        {:participation_method, :required},
                        {:notification_deadline_date, :optional},
                        {:notification_deadline_time, :optional},
                        {:voting_deadline_date, :optional},
                        {:voting_deadline_time, :optional}
                      ]},
                     {:block, :proxy_appointments, 0, @proxy_items},
                     {:block, :meeting_resolutions, 1,
                      @resolution_v2_items ++
                        [
                          {:resolution_voting_options, :required},
                          {:vote_type, :optional},
                          {:resolution_url, :optional}
                        ]},
                     {:block, :deadline_details, 0,
                      [
                        {:meeting_deadline_description, :required},
                        {:meeting_deadline_date, :required},
                        {:meeting_deadline_time, :optional}
                      ]}
                   ]
               )

  @doc false
  def __template__(2), do: @template_v2
  def __template__(3), do: @template_v3

  @doc """
  Parses a `KMAN` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "KMAN",
             versions: [2, 3],
             direction: :request,
             participant_id: :required,
             line: fallback_line
           ),
         {:ok, attrs} <-
           Template.parse(body_fields, __template__(header.version),
             item_number: header.item_number,
             fallback_line: fallback_line
           ) do
      blocks =
        if header.version == 3,
          do: [
            :participation_methods,
            :proxy_appointments,
            :meeting_resolutions,
            :deadline_details
          ],
          else: [:proxy_appointments, :meeting_resolutions]

      {:ok,
       struct!(
         __MODULE__,
         attrs
         |> Map.put(:header, header)
         |> CT0075.cast_blocks(blocks)
       )}
    end
  end

  Compiler.defbody(:parse_body_v2, @template_v2,
    blocks: %{
      proxy_appointments: {:struct, ProxyAppointment},
      meeting_resolutions: {:struct, Resolution}
    }
  )

  Compiler.defbody(:parse_body_v3, @template_v3,
    blocks: %{
      participation_methods: {:struct, ParticipationMethod},
      proxy_appointments: {:struct, ProxyAppointment},
      meeting_resolutions: {:struct, Resolution},
      deadline_details: {:struct, Deadline}
    }
  )

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "KMAN",
          version: 2,
          item_response_number: nil,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v2(header, bin, line)
  end

  def parse_bin(
        %CrestHeader{
          sub_message_type: "KMAN",
          version: 3,
          item_response_number: nil,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v3(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
