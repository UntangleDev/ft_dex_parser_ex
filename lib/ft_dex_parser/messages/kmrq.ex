defmodule FtDexParser.Messages.KMRQ do
  @moduledoc """
  Parser and struct for `KMRQ` (version `001`) — Meeting Results Details Request
  (Template `CT0076`, Chapter 9.5.4 of FTDex V29.0).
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
  def __template__(1), do: @template

  @doc """
  Parses a `KMRQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "KMRQ",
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
          sub_message_type: "KMRQ",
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
