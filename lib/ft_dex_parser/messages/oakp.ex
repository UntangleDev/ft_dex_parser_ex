defmodule FtDexParser.Messages.OAKP do
  @moduledoc """
  Parser and struct for `OAKP` (version `001`) — File Transfer Item Ack Response
  (Template `CT0015`, Chapter 26.2.5 of FTDex V29.0).

  Returned by CREST for each file transfer item processed successfully,
  including enquiry requests where no matching data was found.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [:header, :sequence_number, :item_number, :processed_timestamp]
  defstruct [:header, :sequence_number, :item_number, :processed_timestamp]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          sequence_number: pos_integer(),
          item_number: non_neg_integer(),
          processed_timestamp: NaiveDateTime.t()
        }

  @template [
    {{"79", "UFTQ"}, :sequence_number, :required, :sequence_number},
    {{"79", "HSEQ"}, :item_number, :required, {:fixed_n, 8}},
    {{"79", "SPRC"}, :processed_timestamp, :required, :timestamp}
  ]

  @doc """
  Parses an `OAKP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "OAKP",
             versions: [1],
             direction: :response,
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
          sub_message_type: "OAKP",
          version: 1,
          item_response_number: rsq
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
