defmodule FtDexParser.Messages.KPSQ do
  @moduledoc """
  Parser and struct for `KPSQ` (versions `001` and `002`) — Proxy Instruction
  Status Change Request (Template `CT0085`, Chapters 9.8.3 and 9.8.5 of FTDex V29.0).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0083

  @enforce_keys [:header, :proxy_instruction_status]
  defstruct [:header, :proxy_instruction_status]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          proxy_instruction_status: String.t()
        }

  @template CT0083.build_template([
              {:proxy_instruction_status, :required}
            ])

  @doc false
  def __template__(version) when version in [1, 2], do: @template

  @doc """
  Parses a `KPSQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "KPSQ",
             versions: [1, 2],
             direction: :request,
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
          sub_message_type: "KPSQ",
          version: version,
          item_response_number: nil,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when version in [1, 2] and not is_nil(fpi) and not is_nil(dpi) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
