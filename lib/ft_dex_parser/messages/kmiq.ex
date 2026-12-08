defmodule FtDexParser.Messages.KMIQ do
  @moduledoc """
  Parser and struct for `KMIQ` (version `001`) — Dividend Election Instruction
  Retrieve Request (Template `CT0204`, Chapter 9.12.5 of FTDex V29.0).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0002

  @enforce_keys [:header]
  defstruct [
    :header,
    :dividend_election_id,
    :dividend_election_reference,
    :participant_id,
    :isin,
    :dividend_election_status
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          dividend_election_id: String.t() | nil,
          dividend_election_reference: String.t() | nil,
          participant_id: String.t() | nil,
          isin: String.t() | nil,
          dividend_election_status: String.t() | nil
        }

  @template CT0002.build_template([
              {:dividend_election_id, :optional},
              {:dividend_election_reference, :optional},
              {:participant_id, :optional},
              {:isin, :optional},
              {:dividend_election_status, :optional}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `KMIQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "KMIQ",
             versions: [1],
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
          sub_message_type: "KMIQ",
          version: 1,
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
