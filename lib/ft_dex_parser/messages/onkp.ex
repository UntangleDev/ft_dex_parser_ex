defmodule FtDexParser.Messages.ONKP do
  @moduledoc """
  Parser and struct for `ONKP` (version `001`) — File Transfer Item Nak Response
  (Template `CT0015`, Chapter 26.2.6 of FTDex V29.0).

  Returned by CREST for a file transfer item that could not be processed.
  `sub_message_type` (`:79:/HSMT/`) and `version` (`:79:/HVRN/`) identify the
  rejected incoming sub-message, and optional `field_tag` (`:79:/ITAG/`) and
  `block_count` (`:18A:`) pinpoint the erroneous field/occurrence.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [
    :header,
    :sequence_number,
    :item_number,
    :processed_timestamp,
    :event_number,
    :sub_message_type,
    :version
  ]
  defstruct [
    :header,
    :sequence_number,
    :item_number,
    :processed_timestamp,
    :event_number,
    :user_parameter,
    :sub_message_type,
    :version,
    :field_tag,
    :block_count
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          sequence_number: pos_integer(),
          item_number: non_neg_integer(),
          processed_timestamp: NaiveDateTime.t(),
          event_number: non_neg_integer(),
          user_parameter: String.t() | nil,
          sub_message_type: String.t(),
          version: non_neg_integer(),
          field_tag: String.t() | nil,
          block_count: non_neg_integer() | nil
        }

  @template [
    {{"79", "UFTQ"}, :sequence_number, :required, :sequence_number},
    {{"79", "HSEQ"}, :item_number, :required, {:fixed_n, 8}},
    {{"79", "SPRC"}, :processed_timestamp, :required, :timestamp},
    {{"79", "NEVT"}, :event_number, :required, {:max_n, 4}},
    {{"79", "UPAR"}, :user_parameter, :optional, {:max_x, 20}},
    {{"79", "HSMT"}, :sub_message_type, :required, {:fixed_a, 4}},
    {{"79", "HVRN"}, :version, :required, {:fixed_n, 3}},
    {{"79", "ITAG"}, :field_tag, :optional, {:max_X, 10}},
    {{"18A", nil}, :block_count, :optional, {:max_n, 2}}
  ]

  @doc """
  Parses an `ONKP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ONKP",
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
          sub_message_type: "ONKP",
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
