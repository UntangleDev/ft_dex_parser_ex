defmodule FtDexParser.Messages.ACXQ do
  @moduledoc """
  Parser and struct for `ACXQ` (version `002`) — Linking Instruction Request
  (Template `CT0036`, Chapter 15.4.2 of FTDex V29.0).

  Initiates Linking Instruction Response (`ACXP` v002) messages listing each
  transaction included in the specified `link_id` settlement circle.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [:header, :link_id]
  defstruct [:header, :link_id]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          link_id: String.t()
        }

  @template [
    {{"79", "ILTI"}, :link_id, :required, {:max_an, 16}}
  ]

  @doc """
  Parses an `ACXQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ACXQ",
             versions: [2],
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
          sub_message_type: "ACXQ",
          version: 2,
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
