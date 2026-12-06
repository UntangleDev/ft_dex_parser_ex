defmodule FtDexParser.Messages.LCRP do
  @moduledoc """
  Parser and struct for `LCRP` (version `001`) — Optimisation Control Record
  Response (Template `CT0018`, Chapter 21.2.8 of FTDex V29.0).
  """

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [:header, :isin, :settled_by_circles_timestamp, :number_of_rurs]
  defstruct [:header, :isin, :settled_by_circles_timestamp, :number_of_rurs]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          isin: String.t(),
          settled_by_circles_timestamp: NaiveDateTime.t(),
          number_of_rurs: non_neg_integer()
        }

  @template [
    {{"35B", nil}, :isin, :required, :isin},
    {{"79", "SCIR"}, :settled_by_circles_timestamp, :required, :timestamp},
    {{"79", "NRUR"}, :number_of_rurs, :required, {:max_n, 8}}
  ]

  @doc """
  Parses an `LCRP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "LCRP",
             versions: [1],
             direction: :response,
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
end
