defmodule FtDexParser.Messages.OFTP do
  @moduledoc """
  Parser and struct for `OFTP` (version `001`) — File Transfer Ack Response
  (Template `CT0015`, Chapter 26.2.2 of FTDex V29.0).

  Returned by CREST automatically for each processed file transfer, or in
  response to `OFTQ` / `OFIQ`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [
    :header,
    :sequence_number,
    :input_timestamp,
    :successful_items,
    :invalid_items,
    :unsuccessful_items
  ]
  defstruct [
    :header,
    :sequence_number,
    :input_timestamp,
    :successful_items,
    :invalid_items,
    :unsuccessful_items
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          sequence_number: pos_integer(),
          input_timestamp: NaiveDateTime.t(),
          successful_items: non_neg_integer(),
          invalid_items: non_neg_integer(),
          unsuccessful_items: non_neg_integer()
        }

  @template [
    {{"79", "UFTQ"}, :sequence_number, :required, :sequence_number},
    {{"79", "SINP"}, :input_timestamp, :required, :timestamp},
    {{"79", "NFTS"}, :successful_items, :required, {:max_n, 8}},
    {{"79", "NFTI"}, :invalid_items, :required, {:max_n, 8}},
    {{"79", "NFTU"}, :unsuccessful_items, :required, {:max_n, 8}}
  ]

  @doc """
  Parses an `OFTP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "OFTP",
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
          sub_message_type: "OFTP",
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
