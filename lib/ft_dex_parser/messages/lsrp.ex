defmodule FtDexParser.Messages.LSRP do
  @moduledoc """
  Parser and struct for `LSRP` (version `001`) — Strips Control Record Response
  (Template `CT0018`, Chapter 21.2.9 of FTDex V29.0).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [:header, :transaction_id, :number_of_rurs]
  defstruct [:header, :transaction_id, :settled_by_circles_timestamp, :number_of_rurs]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_id: String.t(),
          settled_by_circles_timestamp: NaiveDateTime.t() | nil,
          number_of_rurs: non_neg_integer()
        }

  @template [
    {{"79", "ITXN"}, :transaction_id, :required, {:max_an, 16}},
    {{"79", "SCIR"}, :settled_by_circles_timestamp, :optional, :timestamp},
    {{"79", "NRUR"}, :number_of_rurs, :required, {:max_n, 8}}
  ]

  @doc """
  Parses an `LSRP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "LSRP",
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

  Compiler.defbody(:parse_body, @template)

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "LSRP",
          version: 1,
          item_response_number: rsq,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) and not is_nil(fpi) and not is_nil(dpi) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
