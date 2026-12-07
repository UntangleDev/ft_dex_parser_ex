defmodule FtDexParser.Messages.ARPN do
  @moduledoc """
  Parser and struct for `ARPN` (version `002`) — Repo Input Request (Template `CT0020`,
  Chapter 10.2.16 of FTDex V29.0).

  Input message for collateralising borrowings via a repo package (1 to 10 stock movements and up to one standard cash movement).

  Note: `repo_margin` (`:79:/VRPM/`) maps to Annex A2.233 (`COLLATERAL MARGIN`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.CT0020
  alias FtDexParser.Messages.CT0020.{CashMovement, Participant, StockMovement}

  @enforce_keys [
    :header,
    :transaction_reference,
    :trade_date,
    :intended_settlement_date,
    :transaction_report_marker,
    :place_of_trade_mic,
    :participants,
    :stock_movements,
    :cash_movements
  ]
  defstruct [
    :header,
    :transaction_reference,
    :trade_date,
    :intended_settlement_date,
    :trade_system_of_origin,
    :nc_condition,
    :bargain_conditions,
    :shared_reference,
    :repo_return_date,
    :interest_rate,
    :repo_margin,
    :buy_sell_back,
    :trade_reference,
    :trade_time,
    :agent_indicator,
    :participant_note,
    :transaction_stamp_status,
    :stampable_consideration,
    :priority,
    :dealing_capacity,
    :transaction_report_marker,
    :sundry_transaction_information,
    :place_of_trade_mic,
    participants: [],
    stock_movements: [],
    cash_movements: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_reference: String.t(),
          trade_date: Date.t(),
          intended_settlement_date: Date.t(),
          trade_system_of_origin: String.t() | nil,
          nc_condition: boolean() | nil,
          bargain_conditions: String.t() | nil,
          shared_reference: String.t() | nil,
          repo_return_date: Date.t() | nil,
          interest_rate: Decimal.t() | nil,
          repo_margin: Decimal.t() | nil,
          buy_sell_back: boolean() | nil,
          trade_reference: String.t() | nil,
          trade_time: Time.t() | nil,
          agent_indicator: String.t() | nil,
          participant_note: String.t() | nil,
          transaction_stamp_status: String.t() | nil,
          stampable_consideration: Money.t() | nil,
          priority: non_neg_integer() | nil,
          dealing_capacity: String.t() | nil,
          transaction_report_marker: String.t(),
          sundry_transaction_information: String.t() | nil,
          place_of_trade_mic: String.t(),
          participants: [Participant.t()],
          stock_movements: [StockMovement.t()],
          cash_movements: [CashMovement.t()]
        }

  @template CT0020.build_template([
              {:transaction_reference, :required},
              {:trade_date, :required},
              {:intended_settlement_date, :required},
              {:trade_system_of_origin, :optional},
              {:nc_condition, :optional},
              {:bargain_conditions, :optional},
              {:shared_reference, :optional},
              {:repo_return_date, :optional},
              {:interest_rate, :optional},
              {:repo_margin, :optional},
              {:buy_sell_back, :optional},
              {:trade_reference, :optional},
              {:trade_time, :optional},
              {:agent_indicator, :optional},
              {:participant_note, :optional},
              {:transaction_stamp_status, :optional},
              {:stampable_consideration, :optional},
              {:priority, :optional},
              {:dealing_capacity, :optional},
              {:transaction_report_marker, :required},
              {:sundry_transaction_information, :optional},
              {:place_of_trade_mic, :required},
              {:block, :participants, 1,
               [
                 {:participant_id, :required},
                 {:shared_note, :optional},
                 {:account_id, :optional_nullable},
                 {:charity_id, :optional},
                 {:nationality_declaration, :optional},
                 {:csdr_transaction_type, :optional}
               ]},
              {:block, :stock_movements, 1,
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
               ]}
            ])

  @doc false
  def __template__(2), do: @template

  @doc """
  Parses an `ARPN` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ARPN",
             versions: [2],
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
          sub_message_type: "ARPN",
          version: 2,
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
