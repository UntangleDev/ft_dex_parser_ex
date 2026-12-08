defmodule FtDexParser.Messages.CCPP do
  @moduledoc """
  Parser and struct for `CCPP` (version `002`) — Cash Position Response
  (Template `CT0006`, Chapter 16.2.2 of FTDex V29.0).

  Returned by CREST in response to `CCPQ` with the signed Type 1 `cash_position` (`:64:`) per participant, currency, and payment type. `data_participant_id` is optional in the CREST Header.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.CT0020

  @enforce_keys [:header, :balance_date, :participant_id, :payment_type, :cash_position]
  defstruct [
    :header,
    :balance_date,
    :participant_id,
    :payment_type,
    :cash_position_timestamp,
    :cash_position
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          balance_date: Date.t(),
          participant_id: String.t(),
          payment_type: String.t(),
          cash_position_timestamp: NaiveDateTime.t() | nil,
          cash_position: Money.t()
        }

  @template [
    {{"67A", nil}, :balance_date, :required, :date},
    {{"79", "IPRT"}, :participant_id, :required, {:max_an, 5}},
    {{"79", "CPYT"}, :payment_type, :required, {:enum, {:fixed_a, 1}, CT0020.payment_types()}},
    {{"79", "SCHP"}, :cash_position_timestamp, :optional, :timestamp},
    {{"64", nil}, :cash_position, :required, :signed_amount}
  ]

  defdelegate payment_types(), to: CT0020

  @doc false
  def __template__(2), do: @template

  @doc """
  Parses a `CCPP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "CCPP",
             versions: [2],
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
          sub_message_type: "CCPP",
          version: 2,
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
