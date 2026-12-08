defmodule FtDexParser.Messages.KPIA do
  @moduledoc """
  Parser and struct for `KPIA` (versions `001` and `002`) — Proxy Instruction
  Amend (Template `CT0083`, Chapter 9.6.3 of FTDex V29.0).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0083
  alias FtDexParser.Messages.CT0083.VotingInstruction

  @enforce_keys [:header, :voting_instructions]
  defstruct [
    :header,
    :proxy_instruction_id,
    :proxy_instruction_reference,
    :issuer_meeting_reference,
    :contact_details,
    :execution_confirmation_required,
    :shareholder_name,
    :shareholder_legal_person_id,
    :shareholder_natural_person_id,
    voting_instructions: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          proxy_instruction_id: String.t() | nil,
          proxy_instruction_reference: String.t() | nil,
          issuer_meeting_reference: String.t() | nil,
          contact_details: String.t() | nil,
          execution_confirmation_required: boolean() | nil,
          shareholder_name: String.t() | nil,
          shareholder_legal_person_id: String.t() | nil,
          shareholder_natural_person_id: String.t() | nil,
          voting_instructions: [VotingInstruction.t()]
        }

  @template_v1 CT0083.build_template([
                 {:proxy_instruction_id, :optional},
                 {:proxy_instruction_reference, :optional},
                 {:contact_details, :optional_nullable},
                 {:raw_block,
                  {:block, :voting_instructions, 0, CT0083.voting_instruction_items(1)}}
               ])

  @template_v2 CT0083.build_template([
                 {:proxy_instruction_id, :optional},
                 {:proxy_instruction_reference, :optional},
                 {:issuer_meeting_reference, :optional_nullable},
                 {:contact_details, :optional_nullable},
                 {:execution_confirmation_required, :optional},
                 {:shareholder_name, :optional_nullable},
                 {:shareholder_legal_person_id, :optional_nullable},
                 {:shareholder_natural_person_id, :optional_nullable},
                 {:raw_block,
                  {:block, :voting_instructions, 0, CT0083.voting_instruction_items(2)}}
               ])

  @doc false
  def __template__(1), do: @template_v1
  def __template__(2), do: @template_v2

  @doc """
  Parses a `KPIA` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "KPIA",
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
         |> CT0083.cast_blocks([:voting_instructions])
       )}
    end
  end

  Compiler.defbody(:parse_body_v1, @template_v1,
    blocks: %{voting_instructions: {:struct, VotingInstruction}}
  )

  Compiler.defbody(:parse_body_v2, @template_v2,
    blocks: %{voting_instructions: {:struct, VotingInstruction}}
  )

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "KPIA",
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
          sub_message_type: "KPIA",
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
