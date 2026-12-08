defmodule FtDexParser.Messages.KMAQ do
  @moduledoc """
  Parser and struct for `KMAQ` (versions `002` and `003`) — Meeting Announcement
  Details Request (Template `CT0075`, Chapters 9.4.6 and 9.4.8 of FTDex V29.0).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0075

  @enforce_keys [:header]
  defstruct [:header, :isin]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          isin: String.t() | nil
        }

  @template CT0075.build_template([
              {:isin, :optional}
            ])

  @doc false
  def __template__(version) when version in [2, 3], do: @template

  @doc """
  Parses a `KMAQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "KMAQ",
             versions: [2, 3],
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
          sub_message_type: "KMAQ",
          version: version,
          item_response_number: nil,
          function_participant_id: nil,
          data_participant_id: nil
        } = header,
        bin,
        line
      )
      when version in [2, 3] do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
