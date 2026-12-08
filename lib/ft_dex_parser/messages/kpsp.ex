defmodule FtDexParser.Messages.KPSP do
  @moduledoc """
  Parser and struct for `KPSP` (versions `001` and `002`) — Proxy Instruction
  Status Change Response (Template `CT0085`, Chapters 9.8.6 and 9.8.7 of FTDex V29.0).

  Version `002` adds mandatory `issuers_agent_retrieval_status` (`:79:/CIAS/`)
  and optional `issuers_agent_retrieval_timestamp`,
  `vote_execution_message_received_timestamp`, and `vote_execution_timestamp`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0083

  @enforce_keys [
    :header,
    :proxy_instruction_id,
    :proxy_instruction_status,
    :original_input_timestamp,
    :status_changed_timestamp
  ]
  defstruct [
    :header,
    :proxy_instruction_id,
    :proxy_instruction_reference,
    :proxy_instruction_status,
    :original_input_timestamp,
    :last_amended_timestamp,
    :status_changed_timestamp,
    :issuers_agent_retrieval_status,
    :issuers_agent_retrieval_timestamp,
    :vote_execution_message_received_timestamp,
    :vote_execution_timestamp
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          proxy_instruction_id: String.t(),
          proxy_instruction_reference: String.t() | nil,
          proxy_instruction_status: String.t(),
          original_input_timestamp: NaiveDateTime.t(),
          last_amended_timestamp: NaiveDateTime.t() | nil,
          status_changed_timestamp: NaiveDateTime.t(),
          issuers_agent_retrieval_status: String.t() | nil,
          issuers_agent_retrieval_timestamp: NaiveDateTime.t() | nil,
          vote_execution_message_received_timestamp: NaiveDateTime.t() | nil,
          vote_execution_timestamp: NaiveDateTime.t() | nil
        }

  @v1_entries [
    {:proxy_instruction_id, :required},
    {:proxy_instruction_reference, :optional},
    {:proxy_instruction_status, :required},
    {:original_input_timestamp, :required},
    {:last_amended_timestamp, :optional},
    {:status_changed_timestamp, :required}
  ]

  @template_v1 CT0083.build_template(@v1_entries)

  @template_v2 CT0083.build_template(
                 @v1_entries ++
                   [
                     {:issuers_agent_retrieval_status, :required},
                     {:issuers_agent_retrieval_timestamp, :optional},
                     {:vote_execution_message_received_timestamp, :optional},
                     {:vote_execution_timestamp, :optional}
                   ]
               )

  @doc false
  def __template__(1), do: @template_v1
  def __template__(2), do: @template_v2

  @doc """
  Parses a `KPSP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "KPSP",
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
      {:ok, struct!(__MODULE__, Map.put(attrs, :header, header))}
    end
  end

  Compiler.defbody(:parse_body_v1, @template_v1)
  Compiler.defbody(:parse_body_v2, @template_v2)

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "KPSP",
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
          sub_message_type: "KPSP",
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
