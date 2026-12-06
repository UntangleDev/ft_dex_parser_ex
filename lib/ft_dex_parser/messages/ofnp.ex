defmodule FtDexParser.Messages.OFNP do
  @moduledoc """
  Parser and struct for `OFNP` (version `001`) — File Transfer Nak Response
  (Template `CT0015`, Chapter 26.2.3 of FTDex V29.0).

  Returned by CREST when an entire file transfer could not be processed (for
  example an unrecognised operator reference or header discrepancy), or in
  response to `OFTQ` / `OFIQ`.
  """

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [:header, :sequence_number, :processed_timestamp, :event_number]
  defstruct [:header, :sequence_number, :processed_timestamp, :event_number, :user_parameter]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          sequence_number: pos_integer(),
          processed_timestamp: NaiveDateTime.t(),
          event_number: non_neg_integer(),
          user_parameter: String.t() | nil
        }

  @template [
    {{"79", "UFTQ"}, :sequence_number, :required, :sequence_number},
    {{"79", "SPRC"}, :processed_timestamp, :required, :timestamp},
    {{"79", "NEVT"}, :event_number, :required, {:max_n, 4}},
    {{"79", "UPAR"}, :user_parameter, :optional, {:max_x, 20}}
  ]

  @doc """
  Parses an `OFNP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "OFNP",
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
end
