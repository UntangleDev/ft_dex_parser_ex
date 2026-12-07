defmodule FtDexParser.Messages.ADVN do
  @moduledoc """
  Parser and struct for `ADVN` (version `008`) — Delivery Input (Template `CT0020`,
  Chapter 10.2.1 of FTDex V29.0).

  Input message for standard participant-to-participant deliveries within CREST.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.CT0020
  alias FtDexParser.Messages.CT0020.{CashMovement, CrossBorderParty, Participant, StockMovement}

  @enforce_keys [
    :header,
    :transaction_reference,
    :trade_date,
    :intended_settlement_date,
    :transaction_report_marker,
    :place_of_trade_mic,
    :participants,
    :stock_movements,
    :cash_movements,
    :cross_border_buyer_or_seller_details
  ]
  defstruct [
    :header,
    :transaction_reference,
    :trade_date,
    :intended_settlement_date,
    :broker_id,
    :trade_system_of_origin,
    :broker_reference,
    :nc_condition,
    :bargain_conditions,
    :traditional_options,
    :shared_reference,
    :trade_reference,
    :trade_time,
    :special_price,
    :agent_indicator,
    :participant_note,
    :transaction_stamp_status,
    :stampable_consideration,
    :priority,
    :new_deposit_link,
    :stock_deposit_link_drop_number,
    :origin_transaction_id,
    :origin_transaction_reference,
    :market_client_ind,
    :client_market_link,
    :dealing_capacity,
    :transaction_report_marker,
    :sundry_transaction_information,
    :place_of_trade_mic,
    :reg_s_certification,
    :dependent_trade,
    :international_csd_id,
    :international_party_reference,
    :international_participant_id,
    :international_participant_bic,
    :international_account_id,
    participants: [],
    stock_movements: [],
    cash_movements: [],
    cross_border_buyer_or_seller_details: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_reference: String.t(),
          trade_date: Date.t(),
          intended_settlement_date: Date.t(),
          broker_id: String.t() | nil,
          trade_system_of_origin: String.t() | nil,
          broker_reference: String.t() | nil,
          nc_condition: boolean() | nil,
          bargain_conditions: String.t() | nil,
          traditional_options: String.t() | nil,
          shared_reference: String.t() | nil,
          trade_reference: String.t() | nil,
          trade_time: Time.t() | nil,
          special_price: boolean() | nil,
          agent_indicator: String.t() | nil,
          participant_note: String.t() | nil,
          transaction_stamp_status: String.t() | nil,
          stampable_consideration: Money.t() | nil,
          priority: non_neg_integer() | nil,
          new_deposit_link: boolean() | nil,
          stock_deposit_link_drop_number: non_neg_integer() | nil,
          origin_transaction_id: String.t() | nil,
          origin_transaction_reference: String.t() | nil,
          market_client_ind: String.t() | nil,
          client_market_link: String.t() | nil,
          dealing_capacity: String.t() | nil,
          transaction_report_marker: String.t(),
          sundry_transaction_information: String.t() | nil,
          place_of_trade_mic: String.t(),
          reg_s_certification: String.t() | nil,
          participants: [Participant.t()],
          stock_movements: [StockMovement.t()],
          cash_movements: [CashMovement.t()],
          dependent_trade: String.t() | nil,
          international_csd_id: String.t() | nil,
          international_party_reference: String.t() | nil,
          international_participant_id: String.t() | nil,
          international_participant_bic: String.t() | nil,
          international_account_id: String.t() | nil,
          cross_border_buyer_or_seller_details: [CrossBorderParty.t()]
        }

  @template CT0020.build_template([
              {:transaction_reference, :required},
              {:trade_date, :required},
              {:intended_settlement_date, :required},
              {:broker_id, :optional},
              {:trade_system_of_origin, :optional},
              {:broker_reference, :optional},
              {:nc_condition, :optional},
              {:bargain_conditions, :optional},
              {:traditional_options, :optional},
              {:shared_reference, :optional},
              {:trade_reference, :optional},
              {:trade_time, :optional},
              {:special_price, :optional},
              {:agent_indicator, :optional},
              {:participant_note, :optional},
              {:transaction_stamp_status, :optional},
              {:stampable_consideration, :optional},
              {:priority, :optional},
              {:new_deposit_link, :optional},
              {:stock_deposit_link_drop_number, :optional},
              {:origin_transaction_id, :optional},
              {:origin_transaction_reference, :optional},
              {:market_client_ind, :optional},
              {:client_market_link, :optional},
              {:dealing_capacity, :optional},
              {:transaction_report_marker, :required},
              {:sundry_transaction_information, :optional},
              {:place_of_trade_mic, :required},
              {:reg_s_certification, :optional},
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
                 {:tso_participant_id, :optional},
                 {:tso_dealing_capacity, :optional},
                 {:house_client_indicator, :optional},
                 {:csdr_transaction_type, :optional}
               ]},
              {:block, :stock_movements, 0,
               [
                 {:debit_party_stock_id, :optional_nullable},
                 {:credit_party_stock_id, :optional_nullable},
                 {:isin, :required},
                 {:quantity, :required},
                 {:special_condition, :optional},
                 {:trade_price, :optional},
                 {:country_of_register, :optional},
                 {:group_1_units, :optional},
                 {:group_2_units, :optional}
               ]},
              {:block, :cash_movements, 0,
               [
                 {:debit_party_cash_id, :optional_nullable},
                 {:credit_party_cash_id, :optional_nullable},
                 {:consideration, :required},
                 {:cash_movement_type, :required},
                 {:payment_type, :optional}
               ]},
              {:dependent_trade, :optional},
              {:international_csd_id, :optional},
              {:international_party_reference, :optional},
              {:international_participant_id, :optional},
              {:international_participant_bic, :optional},
              {:international_account_id, :optional},
              {:block, :cross_border_buyer_or_seller_details, 0,
               [
                 {:buyer_or_seller_ind, :optional},
                 {:underlying_client_1, :optional},
                 {:underlying_client_2, :optional},
                 {:underlying_client_3, :optional},
                 {:underlying_client_4, :optional},
                 {:underlying_client_bic, :optional},
                 {:underlying_client_party, :optional}
               ]}
            ])

  @doc false
  def __template__(8), do: @template

  @doc """
  Parses an `ADVN` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ADVN",
             versions: [8],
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
         |> CT0020.cast_blocks([
           :participants,
           :stock_movements,
           :cash_movements,
           :cross_border_buyer_or_seller_details
         ])
       )}
    end
  end

  Compiler.defbody(:parse_body, @template,
    blocks: %{
      participants: {:struct, Participant},
      stock_movements: {:struct, StockMovement},
      cash_movements: {:struct, CashMovement},
      cross_border_buyer_or_seller_details: {:struct, CrossBorderParty}
    }
  )

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "ADVN",
          version: 8,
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
