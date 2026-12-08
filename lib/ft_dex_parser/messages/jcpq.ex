defmodule FtDexParser.Messages.JCPQ do
  @moduledoc """
  Parser and struct for `JCPQ` (versions `002` and `003`) — Cap Details Request
  (Template `CT0011`, Chapter 8.2.7 / 8.2.9 of FTDex V29.0).

  Initiates `JCPP` (`002` or `003`) responses for caps belonging to a participant or payment bank, optionally filtered by `cap_status`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0011

  @enforce_keys [:header]
  defstruct [:header, :cap_status]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          cap_status: String.t() | nil
        }

  @template CT0011.build_template([
              {:cap_status, :optional}
            ])

  @doc false
  def __template__(version) when version in [2, 3], do: @template

  @doc """
  Parses a `JCPQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "JCPQ",
             versions: [2, 3],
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
          sub_message_type: "JCPQ",
          version: version,
          item_response_number: nil,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when version in [2, 3] and not is_nil(fpi) and not is_nil(dpi) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
