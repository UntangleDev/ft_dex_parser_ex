defmodule FtDexParser.Messages.QSPQ do
  @moduledoc """
  Parser and struct for `QSPQ` (version `001`) — Central Sponsor Details Request
  (Template `CT0071`, Chapter 6.5.2 of FTDex V29.0).

  Initiates `QSPP` responses listing all Central Sponsors in CREST. Contains no body fields.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [:header]
  defstruct [:header]

  @type t :: %__MODULE__{
          header: CrestHeader.t()
        }

  @template []

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `QSPQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "QSPQ",
             versions: [1],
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
          sub_message_type: "QSPQ",
          version: 1,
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
