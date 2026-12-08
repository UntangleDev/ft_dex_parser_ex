defmodule FtDexParser.Messages.KVCA do
  @moduledoc """
  Parser and struct for `KVCA` (version `001`) — Execution Confirmation Amend
  (Template `CT0230`, Chapter 9.10.3 of FTDex V29.0).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0083
  alias FtDexParser.Messages.CT0083.ExecutionVote

  @enforce_keys [:header, :proxy_instruction_id, :voting_instructions]
  defstruct [
    :header,
    :proxy_instruction_id,
    :issuer_meeting_reference,
    :issuer_name,
    :meeting_date,
    :meeting_time,
    :shareholder_name,
    :shareholder_third_party_name,
    :modality_of_counting,
    :vote_execution_timestamp,
    voting_instructions: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          proxy_instruction_id: String.t(),
          issuer_meeting_reference: String.t() | nil,
          issuer_name: String.t() | nil,
          meeting_date: Date.t() | nil,
          meeting_time: Time.t() | nil,
          shareholder_name: String.t() | nil,
          shareholder_third_party_name: String.t() | nil,
          modality_of_counting: String.t() | nil,
          vote_execution_timestamp: NaiveDateTime.t() | nil,
          voting_instructions: [ExecutionVote.t()]
        }

  @template CT0083.build_template([
              {:proxy_instruction_id, :required},
              {:issuer_meeting_reference, :optional_nullable},
              {:issuer_name, :optional_nullable},
              {:meeting_date, :optional_nullable},
              {:meeting_time, :optional_nullable},
              {:shareholder_name, :optional_nullable},
              {:shareholder_third_party_name, :optional_nullable},
              {:modality_of_counting, :optional_nullable},
              {:vote_execution_timestamp, :optional_nullable},
              {:raw_block, {:block, :voting_instructions, 0, CT0083.execution_vote_items()}}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `KVCA` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "KVCA",
             versions: [1],
             direction: :request,
             participant_id: :required,
             line: fallback_line
           ),
         {:ok, attrs} <-
           Template.parse(body_fields, @template,
             item_number: header.item_number,
             fallback_line: fallback_line
           ) do
      {:ok,
       struct!(
         __MODULE__,
         attrs
         |> Map.put(:header, header)
         |> CT0083.cast_blocks([:voting_instructions], CT0083.execution_block_configs())
       )}
    end
  end

  Compiler.defbody(:parse_body, @template,
    blocks: %{voting_instructions: {:struct, ExecutionVote}}
  )

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "KVCA",
          version: 1,
          item_response_number: nil,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(fpi) and not is_nil(dpi) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
