defmodule FtDexParser.Messages.AUSN do
  @moduledoc """
  Parser and struct for `AUSN` (version `001`) — Unmatched Stock Event Input (Template `CT0020`,
  Chapter 10.2.10 of FTDex V29.0).

  Allows receiving agents or delivering participants to input unmatched corporate-event transactions.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0020
  alias FtDexParser.Messages.CT0020.{CashMovement, Participant, StockMovement}

  @enforce_keys [
    :header,
    :transaction_reference,
    :intended_settlement_date,
    :participants,
    :stock_movements,
    :cash_movements,
    :corporate_action_number,
    :corporate_action_isin
  ]
  defstruct [
    :header,
    :transaction_reference,
    :intended_settlement_date,
    :nc_condition,
    :participant_note,
    :priority,
    :corporate_action_number,
    :corporate_action_isin,
    participants: [],
    stock_movements: [],
    cash_movements: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_reference: String.t(),
          intended_settlement_date: Date.t(),
          nc_condition: boolean() | nil,
          participant_note: String.t() | nil,
          priority: non_neg_integer() | nil,
          participants: [Participant.t()],
          stock_movements: [StockMovement.t()],
          cash_movements: [CashMovement.t()],
          corporate_action_number: non_neg_integer(),
          corporate_action_isin: String.t()
        }

  @template CT0020.build_template([
              {:transaction_reference, :required},
              {:intended_settlement_date, :required},
              {:nc_condition, :optional},
              {:participant_note, :optional},
              {:priority, :optional},
              {:block, :participants, 1,
               [
                 {:participant_id, :required},
                 {:shared_note, :optional},
                 {:account_id, :required_nullable},
                 {:nationality_declaration, :optional}
               ]},
              {:block, :stock_movements, 0,
               [
                 {:debit_party_stock_id, :optional_nullable},
                 {:credit_party_stock_id, :optional_nullable},
                 {:isin, :required},
                 {:quantity, :required}
               ]},
              {:block, :cash_movements, 0,
               [
                 {:debit_party_cash_id, :optional_nullable},
                 {:credit_party_cash_id, :optional_nullable},
                 {:consideration, :required},
                 {:cash_movement_type, :required},
                 {:payment_type, :optional}
               ]},
              {:corporate_action_number, :required},
              {:corporate_action_isin, :required}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses an `AUSN` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "AUSN",
             versions: [1],
             direction: :request,
             participant_id: :required,
             line: fallback_line
           ),
         {:ok, attrs} <-
           Template.parse(body_fields, @template,
             item_number: header.item_number,
             fallback_line: fallback_line
           ) do
      {:ok,
       struct!(
         __MODULE__,
         Map.put(attrs, :header, header)
         |> CT0020.cast_blocks([:participants, :stock_movements, :cash_movements])
       )}
    end
  end

  Compiler.defbody(:parse_body, @template,
    blocks: %{
      participants: {:struct, Participant},
      stock_movements: {:struct, StockMovement},
      cash_movements: {:struct, CashMovement}
    }
  )

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "AUSN",
          version: 1,
          item_response_number: nil,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(fpi) and not is_nil(dpi) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
