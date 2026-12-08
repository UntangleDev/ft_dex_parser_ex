defmodule FtDexParser.Messages.GPRQ do
  @moduledoc """
  Parser and struct for `GPRQ` (version `002`) — Registrars Participant Request
  (Template `CT0007`, Chapter 6.2.10 of FTDex V29.0).

  Initiates `GPRP` responses with registered names and addresses of one (`participant_id`) or all stock-holding participants.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0007

  @enforce_keys [:header]
  defstruct [:header, :participant_id]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          participant_id: String.t() | nil
        }

  @template CT0007.build_template([
              {:participant_id, :optional}
            ])

  @doc false
  def __template__(2), do: @template

  @doc """
  Parses a `GPRQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "GPRQ",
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
          sub_message_type: "GPRQ",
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
