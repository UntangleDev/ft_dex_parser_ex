defmodule FtDexParser.Messages.AUBP do
  @moduledoc """
  Parser and struct for `AUBP` (version `001`) — Registrar Control Batch
  Retrieve Response (Template `CT0221`, Chapter 21.5.2 of FTDex V29.0).

  Returned by CREST in response to `AUBQ` (and via `QFCQ` file changes) with
  control totals and received totals for a `REG` control batch.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0221

  @enforce_keys [
    :header,
    :reg_batch_id,
    :isin,
    :intended_settlement_date,
    :reg_batch_status,
    :reg_control_number_regs,
    :reg_control_quantity,
    :reg_total_number_received,
    :reg_total_quantity_received
  ]
  defstruct [
    :header,
    :reg_batch_id,
    :isin,
    :intended_settlement_date,
    :reg_batch_status,
    :reg_control_number_regs,
    :reg_control_quantity,
    :reg_total_number_received,
    :reg_total_quantity_received
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          reg_batch_id: String.t(),
          isin: String.t(),
          intended_settlement_date: Date.t(),
          reg_batch_status: String.t(),
          reg_control_number_regs: non_neg_integer(),
          reg_control_quantity: Decimal.t(),
          reg_total_number_received: non_neg_integer(),
          reg_total_quantity_received: Decimal.t()
        }

  @template [
    {{"79", "IRBI"}, :reg_batch_id, :required, {:max_an, 20}},
    {{"35B", nil}, :isin, :required, :isin},
    {{"79", "EISD"}, :intended_settlement_date, :required, :date},
    {{"79", "CRBS"}, :reg_batch_status, :required,
     {:enum, {:fixed_a, 1}, CT0221.reg_batch_statuses()}},
    {{"79", "NRCN"}, :reg_control_number_regs, :required, {:max_n, 8}},
    {{"79", "VRCQ"}, :reg_control_quantity, :required, {:decimal, 15}},
    {{"79", "NRTR"}, :reg_total_number_received, :required, {:max_n, 8}},
    {{"79", "VRQR"}, :reg_total_quantity_received, :required, {:decimal, 15}}
  ]

  defdelegate reg_batch_statuses(), to: CT0221

  @doc """
  Parses an `AUBP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "AUBP",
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
          sub_message_type: "AUBP",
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
