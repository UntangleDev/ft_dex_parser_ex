defmodule FtDexParser.Messages.ABTP do
  @moduledoc """
  Parser and struct for `ABTP` (version `001`) — Registrar Batch Transaction
  Retrieve Response (Template `CT0222`, Chapter 21.6.2 of FTDex V29.0).

  Returned by CREST in response to `ABTQ` with details of a `REG` transaction
  belonging to a registrar control batch.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  # Annex A2.1865 TRANSACTION STATUS (:79:/CTXS/)
  @transaction_statuses %{
    "A" => "Not completed",
    "B" => "Not ready",
    "C" => "Will not be actioned",
    "D" => "Delayed",
    "E" => "Ready to action",
    "F" => "Complete, no issuer registration",
    "G" => "Awaiting registration",
    "H" => "Bad delivered",
    "I" => "Complete, all registered",
    "J" => "Complete, bad delivered",
    "K" => "Substitution required",
    "W" => "Undergone System Controller intervention",
    "X" => "Settled awaiting confirmation",
    "Z" => "Archived"
  }

  @enforce_keys [
    :header,
    :reg_batch_id,
    :isin,
    :intended_settlement_date,
    :transaction_id,
    :quantity,
    :transaction_status
  ]
  defstruct [
    :header,
    :reg_batch_id,
    :isin,
    :intended_settlement_date,
    :transaction_id,
    :transaction_reference,
    :quantity,
    :transaction_status
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          reg_batch_id: String.t(),
          isin: String.t(),
          intended_settlement_date: Date.t(),
          transaction_id: String.t(),
          transaction_reference: String.t() | nil,
          quantity: Decimal.t(),
          transaction_status: String.t()
        }

  @template [
    {{"79", "IRBI"}, :reg_batch_id, :required, {:max_an, 20}},
    {{"35B", nil}, :isin, :required, :isin},
    {{"79", "EISD"}, :intended_settlement_date, :required, :date},
    {{"79", "ITXN"}, :transaction_id, :required, {:max_an, 16}},
    {{"20", nil}, :transaction_reference, :optional, {:max_Q, 16}},
    {{"35A", nil}, :quantity, :required, {:decimal, 15}},
    {{"79", "CTXS"}, :transaction_status, :required,
     {:enum, {:fixed_a, 1}, @transaction_statuses}}
  ]

  @doc "Valid `:79:/CTXS/` transaction status codes (Annex A2.1865)."
  @spec transaction_statuses() :: %{String.t() => String.t()}
  def transaction_statuses, do: @transaction_statuses

  @doc """
  Parses an `ABTP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ABTP",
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
          sub_message_type: "ABTP",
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
