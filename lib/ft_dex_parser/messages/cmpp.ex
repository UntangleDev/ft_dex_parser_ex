defmodule FtDexParser.Messages.CMPP do
  @moduledoc """
  Parser and struct for `CMPP` (version `002`) — Bank Member Positions Response
  (Template `CT0006`, Chapter 16.2.4 of FTDex V29.0).

  Returned by CREST in response to `CMPQ` with a client's signed Type 1 `cash_position` (`:64:`) by currency and payment type.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.CT0020

  @enforce_keys [:header, :balance_date, :bank_id, :participant_id, :payment_type, :cash_position]
  defstruct [
    :header,
    :balance_date,
    :bank_id,
    :participant_id,
    :payment_type,
    :cash_position_timestamp,
    :cash_position
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          balance_date: Date.t(),
          bank_id: String.t(),
          participant_id: String.t(),
          payment_type: String.t(),
          cash_position_timestamp: NaiveDateTime.t() | nil,
          cash_position: Money.t()
        }

  @template [
    {{"67A", nil}, :balance_date, :required, :date},
    {{"79", "IBNK"}, :bank_id, :required, {:max_an, 5}},
    {{"79", "IPRT"}, :participant_id, :required, {:max_an, 5}},
    {{"79", "CPYT"}, :payment_type, :required, {:enum, {:fixed_a, 1}, CT0020.payment_types()}},
    {{"79", "SCHP"}, :cash_position_timestamp, :optional, :timestamp},
    {{"64", nil}, :cash_position, :required, :signed_amount}
  ]

  defdelegate payment_types(), to: CT0020

  @doc false
  def __template__(2), do: @template

  @doc """
  Parses a `CMPP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "CMPP",
             versions: [2],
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
          sub_message_type: "CMPP",
          version: 2,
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
