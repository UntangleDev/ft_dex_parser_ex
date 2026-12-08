defmodule FtDexParser.Messages.CCPQ do
  @moduledoc """
  Parser and struct for `CCPQ` (version `002`) — Cash Position Request
  (Template `CT0006`, Chapter 16.2.1 of FTDex V29.0).

  Initiates `CCPP` responses for current or historic CMA cash positions. `data_participant_id` (`:79:/HDPI/`) is optional in the CREST Header (required for regulators per Section 16.2.1.3).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [:header]
  defstruct [:header, :balance_date, :participant_id]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          balance_date: Date.t() | nil,
          participant_id: String.t() | nil
        }

  @template [
    {{"67A", nil}, :balance_date, :optional, :date},
    {{"79", "IPRT"}, :participant_id, :optional, {:max_an, 5}}
  ]

  @doc false
  def __template__(2), do: @template

  @doc """
  Parses a `CCPQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "CCPQ",
             versions: [2],
             direction: :request,
             participant_id: :optional,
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
          sub_message_type: "CCPQ",
          version: 2,
          item_response_number: nil
        } = header,
        bin,
        line
      ) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
