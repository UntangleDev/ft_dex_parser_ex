defmodule FtDexParser.Messages.KAHP do
  @moduledoc """
  Parser and struct for `KAHP` (version `001`) — Issuer's Agent Proxy
  Instruction Status Change Response (Template `CT0085`, Chapter 9.8.9 of FTDex V29.0).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0083

  @enforce_keys [
    :header,
    :proxy_instruction_id,
    :proxy_instruction_status,
    :original_input_timestamp,
    :status_changed_timestamp,
    :announcement_reference_number
  ]
  defstruct [
    :header,
    :proxy_instruction_id,
    :proxy_instruction_status,
    :original_input_timestamp,
    :last_amended_timestamp,
    :status_changed_timestamp,
    :announcement_reference_number
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          proxy_instruction_id: String.t(),
          proxy_instruction_status: String.t(),
          original_input_timestamp: NaiveDateTime.t(),
          last_amended_timestamp: NaiveDateTime.t() | nil,
          status_changed_timestamp: NaiveDateTime.t(),
          announcement_reference_number: String.t()
        }

  @template CT0083.build_template([
              {:proxy_instruction_id, :required},
              {:proxy_instruction_status, :required},
              {:original_input_timestamp, :required},
              {:last_amended_timestamp, :optional},
              {:status_changed_timestamp, :required},
              {:announcement_reference_number, :required}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `KAHP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "KAHP",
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
      {:ok, struct!(__MODULE__, Map.put(attrs, :header, header))}
    end
  end

  Compiler.defbody(:parse_body, @template)

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "KAHP",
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
