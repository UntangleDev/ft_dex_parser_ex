defmodule FtDexParser.Messages.GPTP do
  @moduledoc """
  Parser and struct for `GPTP` (version `002`) — Participant Type Response
  (Template `CT0007`, Chapter 6.2.8 of FTDex V29.0).

  Returned by CREST in response to `GPTQ` with summary details of participants of the requested type.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0007

  @enforce_keys [
    :header,
    :participant_id,
    :participant_type,
    :user_id,
    :participant_short_name,
    :participant_status,
    :market_firm
  ]
  defstruct [
    :header,
    :participant_id,
    :participant_type,
    :user_id,
    :participant_short_name,
    :participant_status,
    :market_firm
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          participant_id: String.t(),
          participant_type: String.t(),
          user_id: String.t(),
          participant_short_name: String.t(),
          participant_status: String.t(),
          market_firm: boolean()
        }

  @template CT0007.build_template([
              {:participant_id, :required},
              {:participant_type, :required},
              {:user_id, :required},
              {:participant_short_name, :required},
              {:participant_status, :required},
              {:market_firm, :required}
            ])

  @doc false
  def __template__(2), do: @template

  @doc """
  Parses a `GPTP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "GPTP",
             versions: [2],
             direction: :response,
             participant_id: :forbidden,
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
          sub_message_type: "GPTP",
          version: 2,
          item_response_number: rsq,
          function_participant_id: nil,
          data_participant_id: nil
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
