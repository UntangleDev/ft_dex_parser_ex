defmodule FtDexParser.Messages.GPTQ do
  @moduledoc """
  Parser and struct for `GPTQ` (version `002`) — Participant Type Request
  (Template `CT0007`, Chapter 6.2.7 of FTDex V29.0).

  Initiates `GPTP` responses returning summary details for all participants of the specified `participant_type` (`:79:/CPRT/`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0007

  @enforce_keys [:header, :participant_type]
  defstruct [:header, :participant_type]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          participant_type: String.t()
        }

  @template CT0007.build_template([
              {:participant_type, :required}
            ])

  @doc false
  def __template__(2), do: @template

  @doc """
  Parses a `GPTQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "GPTQ",
             versions: [2],
             direction: :request,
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
          sub_message_type: "GPTQ",
          version: 2,
          item_response_number: nil,
          function_participant_id: nil,
          data_participant_id: nil
        } = header,
        bin,
        line
      ) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
