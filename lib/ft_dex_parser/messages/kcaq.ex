defmodule FtDexParser.Messages.KCAQ do
  @moduledoc """
  Parser and struct for `KCAQ` (versions `007`, `008`, and `009`) — Corporate
  Action Details Request (Template `CT0002`, Chapter 9.2.2 of FTDex V29.0).

  Retrieves all corporate actions across all securities (empty body) or for a
  single `isin` (`:35B:`), initiating `KCAP` responses of the matching version.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0002

  @enforce_keys [:header]
  defstruct [:header, :isin]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          isin: String.t() | nil
        }

  @template CT0002.build_template([
              {:isin, :optional}
            ])

  @doc false
  def __template__(version) when version in [7, 8, 9], do: @template

  @doc """
  Parses a `KCAQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "KCAQ",
             versions: [7, 8, 9],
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
          sub_message_type: "KCAQ",
          version: version,
          item_response_number: nil,
          function_participant_id: nil,
          data_participant_id: nil
        } = header,
        bin,
        line
      )
      when version in [7, 8, 9] do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
