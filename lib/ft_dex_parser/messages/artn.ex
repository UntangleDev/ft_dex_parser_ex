defmodule FtDexParser.Messages.ARTN do
  @moduledoc """
  Parser and struct for `ARTN` (version `004`) — Residual Input (Template `CT0020`,
  Chapter 10.2.11 of FTDex V29.0).

  Input message for residual deliveries (typically securities not dematerialised in CREST where cash settles through CREST).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0020
  alias FtDexParser.Messages.CT0020.{CashMovement, Participant, StockMovement}

  @enforce_keys [
    :header,
    :transaction_reference,
    :trade_date,
    :intended_settlement_date,
    :broker_id,
    :transaction_report_marker,
    :place_of_trade_mic,
    :participants,
    :stock_movements,
    :cash_movements,
    :counter_location
  ]
  defstruct [
    :header,
    :transaction_reference,
    :trade_date,
    :intended_settlement_date,
    :broker_id,
    :trade_system_of_origin,
    :nc_condition,
    :bargain_conditions,
    :traditional_options,
    :shared_reference,
    :trade_reference,
    :trade_time,
    :special_price,
    :agent_indicator,
    :participant_note,
    :priority,
    :market_client_ind,
    :client_market_link,
    :dealing_capacity,
    :transaction_report_marker,
    :sundry_transaction_information,
    :place_of_trade_mic,
    :counter_location,
    :designation,
    participants: [],
    stock_movements: [],
    cash_movements: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_reference: String.t(),
          trade_date: Date.t(),
          intended_settlement_date: Date.t(),
          broker_id: String.t(),
          trade_system_of_origin: String.t() | nil,
          nc_condition: boolean() | nil,
          bargain_conditions: String.t() | nil,
          traditional_options: String.t() | nil,
          shared_reference: String.t() | nil,
          trade_reference: String.t() | nil,
          trade_time: Time.t() | nil,
          special_price: boolean() | nil,
          agent_indicator: String.t() | nil,
          participant_note: String.t() | nil,
          priority: non_neg_integer() | nil,
          market_client_ind: String.t() | nil,
          client_market_link: String.t() | nil,
          dealing_capacity: String.t() | nil,
          transaction_report_marker: String.t(),
          sundry_transaction_information: String.t() | nil,
          place_of_trade_mic: String.t(),
          participants: [Participant.t()],
          stock_movements: [StockMovement.t()],
          cash_movements: [CashMovement.t()],
          counter_location: String.t(),
          designation: String.t() | nil
        }

  @template CT0020.build_template([
              {:transaction_reference, :required},
              {:trade_date, :required},
              {:intended_settlement_date, :required},
              {:broker_id, :required},
              {:trade_system_of_origin, :optional},
              {:nc_condition, :optional},
              {:bargain_conditions, :optional},
              {:traditional_options, :optional},
              {:shared_reference, :optional},
              {:trade_reference, :optional},
              {:trade_time, :optional},
              {:special_price, :optional},
              {:agent_indicator, :optional},
              {:participant_note, :optional},
              {:priority, :optional},
              {:market_client_ind, :optional},
              {:client_market_link, :optional},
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
                 {:buying_client_id_shared, :optional},
                 {:buying_client_id_hidden, :optional},
                 {:selling_client_id_shared, :optional},
                 {:selling_client_id_hidden, :optional},
                 {:nationality_declaration, :optional},
                 {:csdr_transaction_type, :optional}
               ]},
              {:block, :stock_movements, 1,
               [
                 {:debit_party_stock_id, :optional_nullable},
                 {:credit_party_stock_id, :optional_nullable},
                 {:isin, :required},
                 {:quantity, :required},
                 {:special_condition, :optional},
                 {:trade_price, :optional},
                 {:country_of_register, :optional}
               ]},
              {:block, :cash_movements, 0,
               [
                 {:debit_party_cash_id, :optional_nullable},
                 {:credit_party_cash_id, :optional_nullable},
                 {:consideration, :required},
                 {:cash_movement_type, :required},
                 {:payment_type, :optional}
               ]},
              {:counter_location, :required},
              {:designation, :optional_nullable}
            ])

  @doc false
  def __template__(4), do: @template

  @doc """
  Parses an `ARTN` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ARTN",
             versions: [4],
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
          sub_message_type: "ARTN",
          version: 4,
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
