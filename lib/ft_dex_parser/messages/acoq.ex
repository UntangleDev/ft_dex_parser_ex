defmodule FtDexParser.Messages.ACOQ do
  @moduledoc """
  Parser and struct for `ACOQ` (versions `003` and `004`) — Transaction CA
  Option Request (Template `CT0048`, Chapters 9.3.4 and 9.3.6 of FTDex V29.0).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0002

  @enforce_keys [:header]
  defstruct [:header, :transaction_id, :isin]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_id: String.t() | nil,
          isin: String.t() | nil
        }

  @template CT0002.build_template([
              {:transaction_id, :optional},
              {:isin, :optional}
            ])

  @doc false
  def __template__(version) when version in [3, 4], do: @template

  @doc """
  Parses an `ACOQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ACOQ",
             versions: [3, 4],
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
          sub_message_type: "ACOQ",
          version: version,
          item_response_number: nil,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when version in [3, 4] and not is_nil(fpi) and not is_nil(dpi) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
