defmodule FtDexParser.Messages.ATSP do
  @moduledoc """
  Parser and struct for `ATSP` (version `003`) — Transaction Status Change
  Response (Template `CT0026`, Chapter 10.4.2 of FTDex V29.0).

  Returned by CREST in response to `ATSQ` (v003), `ATHQ` (v003), or via file
  changes (`CT0014`) whenever a transaction's status changes.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.{ABTP, CT0018, CT0020}

  @enforce_keys [
    :header,
    :transaction_id,
    :transaction_status,
    :party_transaction_status,
    :counterparty_transaction_status,
    :status_changed_timestamp,
    :transaction_type,
    :pending_transaction_update
  ]
  defstruct [
    :header,
    :transaction_id,
    :transaction_reference,
    :transaction_status,
    :party_transaction_status,
    :counterparty_transaction_status,
    :status_changed_timestamp,
    :transaction_type,
    :stock_deposit_link_drop_number,
    :pending_transaction_update
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_id: String.t(),
          transaction_reference: String.t() | nil,
          transaction_status: String.t(),
          party_transaction_status: String.t(),
          counterparty_transaction_status: String.t(),
          status_changed_timestamp: NaiveDateTime.t(),
          transaction_type: String.t(),
          stock_deposit_link_drop_number: non_neg_integer() | nil,
          pending_transaction_update: boolean()
        }

  @template [
    {{"79", "ITXN"}, :transaction_id, :required, {:max_an, 16}},
    {{"20", nil}, :transaction_reference, :optional, {:max_Q, 16}},
    {{"79", "CTXS"}, :transaction_status, :required,
     {:enum, {:fixed_a, 1}, ABTP.transaction_statuses()}},
    {{"79", "CPTS"}, :party_transaction_status, :required,
     {:enum, {:fixed_a, 1}, CT0020.party_transaction_statuses()}},
    {{"79", "CCTS"}, :counterparty_transaction_status, :required,
     {:enum, {:fixed_a, 1}, CT0020.party_transaction_statuses()}},
    {{"79", "SSCH"}, :status_changed_timestamp, :required, :timestamp},
    {{"79", "CTXT"}, :transaction_type, :required,
     {:enum, {:fixed_a, 3}, CT0018.transaction_types()}},
    {{"79", "NSDN"}, :stock_deposit_link_drop_number, :optional, {:max_n, 4}},
    {{"79", "FPTU"}, :pending_transaction_update, :required, :flag}
  ]

  defdelegate transaction_statuses(), to: ABTP
  defdelegate party_transaction_statuses(), to: CT0020
  defdelegate transaction_types(), to: CT0018

  @doc """
  Parses an `ATSP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ATSP",
             versions: [3],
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
          sub_message_type: "ATSP",
          version: 3,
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
