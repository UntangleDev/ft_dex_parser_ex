defmodule FtDexParser.Messages.KPIN do
  @moduledoc """
  Parser and struct for `KPIN` (versions `001` and `002`) — Proxy Instruction
  Input (Template `CT0083`, Chapter 9.6.2 of FTDex V29.0).

  Contains `0+` `voting_instructions` (up to 40) and `0+` `investor_details`
  (`%FtDexParser.Messages.CT0018.Investor{}`, up to 7). Version `002` adds
  SRD II header fields, expands `voting_instructions` from 4 to 13 voting
  options, and relaxes `proxy_appointment` from mandatory (`M`) to optional (`O`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.{CT0018, CT0083}
  alias FtDexParser.Messages.CT0018.Investor
  alias FtDexParser.Messages.CT0083.VotingInstruction

  @enforce_keys [
    :header,
    :proxy_instruction_reference,
    :participant_id,
    :isin,
    :announcement_reference_number,
    :issuers_agent_id,
    :voting_instructions,
    :investor_details
  ]
  defstruct [
    :header,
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
    voting_instructions: [],
    investor_details: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          proxy_instruction_reference: String.t(),
          issuer_meeting_reference: String.t() | nil,
          participant_id: String.t(),
          account_id: String.t() | nil,
          isin: String.t(),
          announcement_reference_number: String.t(),
          issuers_agent_id: String.t(),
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
          voting_instructions: [VotingInstruction.t()],
          investor_details: [Investor.t()]
        }

  @investor_block {:block, :investor_details, 0, CT0018.investor_item_template()}

  @template_v1 CT0083.build_template([
                 {:proxy_instruction_reference, :required},
                 {:participant_id, :required},
                 {:account_id, :required_nullable},
                 {:isin, :required},
                 {:announcement_reference_number, :required},
                 {:issuers_agent_id, :required},
                 {:contact_details, :optional},
                 {:proxy_appointment, :required},
                 {:proxy_appointment_description, :optional},
                 {:proxy_appointment_description_2, :optional},
                 {:proxy_appointment_description_3, :optional},
                 {:raw_block,
                  {:block, :voting_instructions, 0, CT0083.voting_instruction_items(1)}},
                 {:raw_block, @investor_block}
               ])

  @template_v2 CT0083.build_template([
                 {:proxy_instruction_reference, :required},
                 {:issuer_meeting_reference, :optional},
                 {:participant_id, :required},
                 {:account_id, :required_nullable},
                 {:isin, :required},
                 {:announcement_reference_number, :required},
                 {:issuers_agent_id, :required},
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
                 {:raw_block,
                  {:block, :voting_instructions, 0, CT0083.voting_instruction_items(2)}},
                 {:raw_block, @investor_block}
               ])

  @doc false
  def __template__(1), do: @template_v1
  def __template__(2), do: @template_v2

  @doc """
  Parses a `KPIN` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "KPIN",
             versions: [1, 2],
             direction: :request,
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
          sub_message_type: "KPIN",
          version: 1,
          item_response_number: nil,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v1(header, bin, line)
  end

  def parse_bin(
        %CrestHeader{
          sub_message_type: "KPIN",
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

  def parse_bin(_, _, _), do: :error
end
