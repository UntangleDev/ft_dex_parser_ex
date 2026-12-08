defmodule FtDexParser.Messages.NSDP do
  @moduledoc """
  Parser and struct for `NSDP` (version `001`) — DBV Status Change Response
  (Template `CT0031`, Chapter 11.2.7 of FTDex V29.0).

  Returned by CREST for each DBV status or reason code change, with `participants` (`1+`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0031
  alias FtDexParser.Messages.CT0031.Participant

  @enforce_keys [:header, :dbv_id, :dbv_status, :status_changed_timestamp, :participants]
  defstruct [
    :header,
    :dbv_id,
    :dbv_reference,
    :dbv_status,
    :status_changed_timestamp,
    :dbv_reason_code,
    participants: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          dbv_id: String.t(),
          dbv_reference: String.t() | nil,
          dbv_status: String.t(),
          status_changed_timestamp: NaiveDateTime.t(),
          dbv_reason_code: String.t() | nil,
          participants: [Participant.t()]
        }

  @template CT0031.build_template([
              {:dbv_id, :required},
              {:dbv_reference, :optional},
              {:dbv_status, :required},
              {:status_changed_timestamp, :required},
              {:dbv_reason_code, :optional},
              {:block, :participants, 1,
               [
                 {:participant_id, :required},
                 {:dbv_party_status, :required}
               ]}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses an `NSDP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "NSDP",
             versions: [1],
             direction: :response,
             participant_id: :required,
             line: fallback_line
           ),
         {:ok, attrs} <-
           Template.parse(body_fields, @template,
             item_number: header.item_number,
             fallback_line: fallback_line
           ) do
      {:ok, struct!(__MODULE__, attrs |> Map.put(:header, header) |> CT0031.cast_blocks())}
    end
  end

  Compiler.defbody(:parse_body, @template, blocks: %{participants: {:struct, Participant}})

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "NSDP",
          version: 1,
          item_response_number: rsq,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) and not is_nil(fpi) and not is_nil(dpi) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
