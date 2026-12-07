defmodule FtDexParser.Messages.AFTP do
  @moduledoc """
  Parser and struct for `AFTP` (version `001`) — Failed Transaction Response
  (Template `CT0102`, Chapter 10.6.2 of FTDex V29.0).

  Returned by CREST in response to `AFTQ`, providing summary details, SSE
  prioritisation (`sequence_priority_band` is typically `90` for SCR-eligible
  securities or `50` otherwise per Annex A2.1583; `sequence_amount` is in GBP
  with format `16n,2n`), and the failure reason (`sse_failure_reason`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.{CT0018, CT0020}

  @enforce_keys [
    :header,
    :sequence_priority_band,
    :sequence_resource_priority,
    :intended_settlement_date,
    :sequence_amount,
    :transaction_id,
    :transaction_type,
    :sse_failure_reason,
    :fail_received
  ]
  defstruct [
    :header,
    :sequence_priority_band,
    :sequence_resource_priority,
    :intended_settlement_date,
    :sequence_amount,
    :transaction_id,
    :transaction_reference,
    :transaction_type,
    :counterparty_id,
    :sse_failure_reason,
    :fail_received
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          sequence_priority_band: non_neg_integer(),
          sequence_resource_priority: non_neg_integer(),
          intended_settlement_date: Date.t(),
          sequence_amount: Decimal.t(),
          transaction_id: String.t(),
          transaction_reference: String.t() | nil,
          transaction_type: String.t(),
          counterparty_id: String.t() | nil,
          sse_failure_reason: String.t(),
          fail_received: boolean()
        }

  @template [
    {{"79", "NSPB"}, :sequence_priority_band, :required, {:max_n, 2}},
    {{"79", "NSRP"}, :sequence_resource_priority, :required, {:max_n, 2}},
    {{"79", "EISD"}, :intended_settlement_date, :required, :date},
    {{"79", "VSAM"}, :sequence_amount, :required, {:fixed_decimal, 16, 2}},
    {{"79", "ITXN"}, :transaction_id, :required, {:max_an, 16}},
    {{"20", nil}, :transaction_reference, :optional, {:max_Q, 16}},
    {{"79", "CTXT"}, :transaction_type, :required,
     {:enum, {:fixed_a, 3}, CT0018.transaction_types()}},
    {{"79", "ICOP"}, :counterparty_id, :optional, {:max_an, 5}},
    {{"79", "CSFR"}, :sse_failure_reason, :required,
     {:enum, {:max_an, 4}, CT0020.sse_failure_reasons()}},
    {{"79", "FFRX"}, :fail_received, :required, :flag}
  ]

  defdelegate transaction_types(), to: CT0018
  defdelegate sse_failure_reasons(), to: CT0020

  @doc """
  Parses an `AFTP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "AFTP",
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
          sub_message_type: "AFTP",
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
