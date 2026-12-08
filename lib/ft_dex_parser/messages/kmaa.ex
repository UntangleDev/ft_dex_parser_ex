defmodule FtDexParser.Messages.KMAA do
  @moduledoc """
  Parser and struct for `KMAA` (versions `002` and `003`) — Meeting Announcement
  Amend (Template `CT0075`, Chapter 9.4.4 of FTDex V29.0).

  Fields marked `N` (v002 `proxy_appointments` descriptions) or `O/N` (v003
  optional repeating-group deadline/description fields) map to
  `:required_nullable` inside each block occurrence per Section 4.3.1(e).
  Fields marked `O/P` map to `:optional_nullable`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0075
  alias FtDexParser.Messages.CT0075.{Deadline, ParticipationMethod, ProxyAppointment, Resolution}

  @enforce_keys [
    :header,
    :announcement_reference_number,
    :proxy_appointments,
    :meeting_resolutions
  ]
  defstruct [
    :header,
    :announcement_reference_number,
    :issuer_meeting_reference,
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
          announcement_reference_number: String.t(),
          issuer_meeting_reference: String.t() | nil,
          meeting_description: String.t() | nil,
          meeting_description_2: String.t() | nil,
          meeting_description_3: String.t() | nil,
          meeting_description_4: String.t() | nil,
          location_of_meeting: String.t() | nil,
          location_of_meeting_2: String.t() | nil,
          location_of_meeting_3: String.t() | nil,
          location_of_meeting_4: String.t() | nil,
          link_to_web_page: String.t() | nil,
          issuer_name: String.t() | nil,
          ratio_holding: Decimal.t() | nil,
          ratio_entitlement: Decimal.t() | nil,
          meeting_date: Date.t() | nil,
          meeting_time: Time.t() | nil,
          entitlement_date: Date.t() | nil,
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

  @common_desc [
    {:meeting_description, :optional},
    {:meeting_description_2, :optional_nullable},
    {:meeting_description_3, :optional_nullable},
    {:meeting_description_4, :optional_nullable},
    {:location_of_meeting, :optional_nullable},
    {:location_of_meeting_2, :optional_nullable},
    {:location_of_meeting_3, :optional_nullable},
    {:location_of_meeting_4, :optional_nullable},
    {:link_to_web_page, :optional_nullable}
  ]

  @common_dates [
    {:ratio_holding, :optional},
    {:ratio_entitlement, :optional},
    {:meeting_date, :optional},
    {:meeting_time, :optional},
    {:entitlement_date, :optional},
    {:entitlement_time, :optional}
  ]

  @proxy_items [
    {:proxy_appointment, :required},
    {:proxy_appointment_description, :required_nullable},
    {:proxy_appointment_description_2, :required_nullable},
    {:proxy_appointment_description_3, :required_nullable}
  ]

  @resolution_v2_items [
    {:resolution_number, :required},
    {:resolution_subject_type, :optional},
    {:resolution_type, :optional},
    {:resolution_description, :optional},
    {:resolution_description_2, :optional_nullable},
    {:resolution_description_3, :optional_nullable},
    {:resolution_description_4, :optional_nullable},
    {:resolution_description_5, :optional_nullable},
    {:submitted_by, :optional},
    {:resolution_status, :optional}
  ]

  @template_v2 CT0075.build_template(
                 [{:announcement_reference_number, :required}] ++
                   @common_desc ++
                   @common_dates ++
                   [
                     {:last_date_to_appoint, :optional},
                     {:last_time_to_appoint, :optional},
                     {:for_vote_allowed, :optional},
                     {:against_vote_allowed, :optional},
                     {:discretionary_vote_allowed, :optional},
                     {:vote_withheld_allowed, :optional},
                     {:block, :proxy_appointments, 1, @proxy_items},
                     {:block, :meeting_resolutions, 0, @resolution_v2_items}
                   ]
               )

  @template_v3 CT0075.build_template(
                 [
                   {:announcement_reference_number, :required},
                   {:issuer_meeting_reference, :optional_nullable}
                 ] ++
                   @common_desc ++
                   [{:issuer_name, :optional_nullable}] ++
                   @common_dates ++
                   [
                     {:block, :participation_methods, 0,
                      [
                        {:participation_method, :required},
                        {:notification_deadline_date, :required_nullable},
                        {:notification_deadline_time, :required_nullable},
                        {:voting_deadline_date, :required_nullable},
                        {:voting_deadline_time, :required_nullable}
                      ]},
                     {:block, :proxy_appointments, 0, @proxy_items},
                     {:block, :meeting_resolutions, 0,
                      @resolution_v2_items ++
                        [
                          {:resolution_voting_options, :optional},
                          {:vote_type, :optional_nullable},
                          {:resolution_url, :optional_nullable}
                        ]},
                     {:block, :deadline_details, 0,
                      [
                        {:meeting_deadline_description, :required},
                        {:meeting_deadline_date, :required},
                        {:meeting_deadline_time, :required_nullable}
                      ]}
                   ]
               )

  @doc false
  def __template__(2), do: @template_v2
  def __template__(3), do: @template_v3

  @doc """
  Parses a `KMAA` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "KMAA",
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
          sub_message_type: "KMAA",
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
          sub_message_type: "KMAA",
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
