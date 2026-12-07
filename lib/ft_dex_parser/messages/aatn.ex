defmodule FtDexParser.Messages.AATN do
  @moduledoc """
  Parser and struct for `AATN` (version `007`) — Own Account Transfer Input (Template `CT0020`,
  Chapter 10.2.2 of FTDex V29.0).

  Transfers stock between member accounts owned by the same participant.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.CT0020
  alias FtDexParser.Messages.CT0020.{Participant, StockMovement}

  @enforce_keys [
    :header,
    :transaction_reference,
    :trade_date,
    :intended_settlement_date,
    :transaction_report_marker,
    :place_of_trade_mic,
    :participants,
    :stock_movements
  ]
  defstruct [
    :header,
    :transaction_reference,
    :trade_date,
    :intended_settlement_date,
    :trade_system_of_origin,
    :nc_condition,
    :traditional_options,
    :trade_reference,
    :trade_time,
    :special_price,
    :agent_indicator,
    :participant_note,
    :transaction_stamp_status,
    :stampable_consideration,
    :priority,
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
    participants: [],
    stock_movements: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_reference: String.t(),
          trade_date: Date.t(),
          intended_settlement_date: Date.t(),
          trade_system_of_origin: String.t() | nil,
          nc_condition: boolean() | nil,
          traditional_options: String.t() | nil,
          trade_reference: String.t() | nil,
          trade_time: Time.t() | nil,
          special_price: boolean() | nil,
          agent_indicator: String.t() | nil,
          participant_note: String.t() | nil,
          transaction_stamp_status: String.t() | nil,
          stampable_consideration: Money.t() | nil,
          priority: non_neg_integer() | nil,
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
          stock_movements: [StockMovement.t()]
        }

  @template CT0020.build_template([
              {:transaction_reference, :required},
              {:trade_date, :required},
              {:intended_settlement_date, :required},
              {:trade_system_of_origin, :optional},
              {:nc_condition, :optional},
              {:traditional_options, :optional},
              {:trade_reference, :optional},
              {:trade_time, :optional},
              {:special_price, :optional},
              {:agent_indicator, :optional},
              {:participant_note, :optional},
              {:transaction_stamp_status, :optional},
              {:stampable_consideration, :optional},
              {:priority, :optional},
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
                 {:participant_id, :optional},
                 {:account_id, :required_nullable},
                 {:balance_type, :optional},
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
                 {:isin, :required},
                 {:quantity, :required},
                 {:special_condition, :optional},
                 {:trade_price, :optional},
                 {:country_of_register, :optional},
                 {:group_1_units, :optional},
                 {:group_2_units, :optional}
               ]}
            ])

  @doc false
  def __template__(7), do: @template

  @doc """
  Parses an `AATN` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "AATN",
             versions: [7],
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
         Map.put(attrs, :header, header) |> CT0020.cast_blocks([:participants, :stock_movements])
       )}
    end
  end

  Compiler.defbody(:parse_body, @template,
    blocks: %{
      participants: {:struct, Participant},
      stock_movements: {:struct, StockMovement}
    }
  )

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "AATN",
          version: 7,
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
