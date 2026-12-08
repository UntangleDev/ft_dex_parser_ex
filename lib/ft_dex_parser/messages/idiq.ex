defmodule FtDexParser.Messages.IDIQ do
  @moduledoc """
  Parser and struct for `IDIQ` (versions `002` and `003`) — Direct Input Option Details Request
  (Template `CT0072`, Chapter 7.4.3 / 7.4.6 of FTDex V29.0).

  Initiates `IDIP` (`002` or `003`) responses for direct input options under `central_sponsor_id`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0010

  @enforce_keys [:header, :central_sponsor_id]
  defstruct [:header, :central_sponsor_id]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          central_sponsor_id: String.t()
        }

  @template CT0010.build_template([
              {:central_sponsor_id, :required}
            ])

  @doc false
  def __template__(version) when version in [2, 3], do: @template

  @doc """
  Parses an `IDIQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "IDIQ",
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
          sub_message_type: "IDIQ",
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
