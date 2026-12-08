defmodule FtDexParser.Messages.KPIP do
  @moduledoc """
  Parser and struct for `KPIP` (versions `001` and `002`) — Proxy Instruction
  Details Response (Template `CT0083`, Chapters 9.6.5 and 9.6.6 of FTDex V29.0).

  Returned in response to `KPIQ` or `KPAQ` with `0+` `voting_instructions` (up
  to 40) and `0+` `investor_details` (`%FtDexParser.Messages.CT0018.Investor{}`,
  up to 7). Version `002` adds SRD II fields, issuer's agent retrieval tracking,
  expands `voting_instructions` to 13 options, and relaxes `proxy_appointment`
  from `Y` to `O`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.{CT0018, CT0083}
  alias FtDexParser.Messages.CT0018.Investor
  alias FtDexParser.Messages.CT0083.VotingInstruction

  @enforce_keys [
    :header,
    :proxy_instruction_id,
    :participant_id,
    :isin,
    :announcement_reference_number,
    :proxy_instruction_status,
    :original_input_timestamp,
    :voting_instructions,
    :investor_details
  ]
  defstruct [
    :header,
    :proxy_instruction_id,
    :proxy_instruction_reference,
    :issuer_meeting_reference,
    :participant_id,
    :account_id,
    :isin,
    :announcement_reference_number,
    :issuers_agent_id,
    :contact_details,
    :participation_method,
    :execution_confirmation_required,
    :shareholder_name,
    :shareholder_legal_person_id,
    :shareholder_natural_person_id,
    :proxy_appointment,
    :proxy_appointment_description,
    :proxy_appointment_description_2,
    :proxy_appointment_description_3,
    :proxy_instruction_status,
    :original_input_timestamp,
    :last_amended_timestamp,
    :issuers_agent_retrieval_status,
    :issuers_agent_retrieval_timestamp,
    voting_instructions: [],
    investor_details: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          proxy_instruction_id: String.t(),
          proxy_instruction_reference: String.t() | nil,
          issuer_meeting_reference: String.t() | nil,
          participant_id: String.t(),
          account_id: String.t() | nil,
          isin: String.t(),
          announcement_reference_number: String.t(),
          issuers_agent_id: String.t() | nil,
          contact_details: String.t() | nil,
          participation_method: String.t() | nil,
          execution_confirmation_required: boolean() | nil,
          shareholder_name: String.t() | nil,
          shareholder_legal_person_id: String.t() | nil,
          shareholder_natural_person_id: String.t() | nil,
          proxy_appointment: String.t() | nil,
          proxy_appointment_description: String.t() | nil,
          proxy_appointment_description_2: String.t() | nil,
          proxy_appointment_description_3: String.t() | nil,
          proxy_instruction_status: String.t(),
          original_input_timestamp: NaiveDateTime.t(),
          last_amended_timestamp: NaiveDateTime.t() | nil,
          issuers_agent_retrieval_status: String.t() | nil,
          issuers_agent_retrieval_timestamp: NaiveDateTime.t() | nil,
          voting_instructions: [VotingInstruction.t()],
          investor_details: [Investor.t()]
        }

  @investor_block {:block, :investor_details, 0, CT0018.investor_item_template()}

  @template_v1 CT0083.build_template([
                 {:proxy_instruction_id, :required},
                 {:proxy_instruction_reference, :optional},
                 {:participant_id, :required},
                 {:account_id, :required_nullable},
                 {:isin, :required},
                 {:announcement_reference_number, :required},
                 {:issuers_agent_id, :optional},
                 {:contact_details, :optional},
                 {:proxy_appointment, :required},
                 {:proxy_appointment_description, :optional},
                 {:proxy_appointment_description_2, :optional},
                 {:proxy_appointment_description_3, :optional},
                 {:proxy_instruction_status, :required},
                 {:original_input_timestamp, :required},
                 {:last_amended_timestamp, :optional},
                 {:raw_block,
                  {:block, :voting_instructions, 0, CT0083.voting_instruction_items(1)}},
                 {:raw_block, @investor_block}
               ])

  @template_v2 CT0083.build_template([
                 {:proxy_instruction_id, :required},
                 {:proxy_instruction_reference, :optional},
                 {:issuer_meeting_reference, :optional},
                 {:participant_id, :required},
                 {:account_id, :required_nullable},
                 {:isin, :required},
                 {:announcement_reference_number, :required},
                 {:issuers_agent_id, :optional},
                 {:contact_details, :optional},
                 {:participation_method, :optional},
                 {:execution_confirmation_required, :optional},
                 {:shareholder_name, :optional},
                 {:shareholder_legal_person_id, :optional},
                 {:shareholder_natural_person_id, :optional},
                 {:proxy_appointment, :optional},
                 {:proxy_appointment_description, :optional},
                 {:proxy_appointment_description_2, :optional},
                 {:proxy_appointment_description_3, :optional},
                 {:proxy_instruction_status, :required},
                 {:original_input_timestamp, :required},
                 {:last_amended_timestamp, :optional},
                 {:issuers_agent_retrieval_status, :optional},
                 {:issuers_agent_retrieval_timestamp, :optional},
                 {:raw_block,
                  {:block, :voting_instructions, 0, CT0083.voting_instruction_items(2)}},
                 {:raw_block, @investor_block}
               ])

  @doc false
  def __template__(1), do: @template_v1
  def __template__(2), do: @template_v2

  @doc """
  Parses a `KPIP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "KPIP",
             versions: [1, 2],
             direction: :response,
             participant_id: :required,
             line: fallback_line
           ),
         {:ok, attrs} <-
           Template.parse(body_fields, __template__(header.version),
             item_number: header.item_number,
             fallback_line: fallback_line
           ) do
      {:ok,
       struct!(
         __MODULE__,
         attrs
         |> Map.put(:header, header)
         |> CT0083.cast_blocks([:voting_instructions, :investor_details])
       )}
    end
  end

  Compiler.defbody(:parse_body_v1, @template_v1,
    blocks: %{
      voting_instructions: {:struct, VotingInstruction},
      investor_details: {:struct, Investor}
    }
  )

  Compiler.defbody(:parse_body_v2, @template_v2,
    blocks: %{
      voting_instructions: {:struct, VotingInstruction},
      investor_details: {:struct, Investor}
    }
  )

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "KPIP",
          version: 1,
          item_response_number: rsq,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) and not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v1(header, bin, line)
  end

  def parse_bin(
        %CrestHeader{
          sub_message_type: "KPIP",
          version: 2,
          item_response_number: rsq,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) and not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v2(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
