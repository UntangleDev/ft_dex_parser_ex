defmodule FtDexParser.Messages.ATXA do
  @moduledoc """
  Parser and struct for `ATXA` (version `006`) — Transaction Amend (Template `CT0020`,
  Chapter 10.2.19 of FTDex V29.0).

  Amends non-matching fields of an unsettled transaction. Many fields are marked `O/P` so empty tags (`nil`) blank previously entered values.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.CT0020
  alias FtDexParser.Messages.CT0020.{CrossBorderParty, Participant, StockMovement}

  @enforce_keys [
    :header,
    :participants,
    :stock_movements,
    :certificate_shapes,
    :cross_border_buyer_or_seller_details
  ]
  defstruct [
    :header,
    :transaction_id,
    :transaction_reference,
    :buy_in_initiated,
    :indefinite_hold,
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
    :sundry_transaction_information,
    :investor_nationality_declaration,
    :counter_location,
    :certification_reference,
    :certification_date,
    :designation,
    :dematerialisation_only,
    :dependent_trade,
    :international_party_reference,
    :international_participant_id,
    :international_participant_bic,
    :international_account_id,
    participants: [],
    stock_movements: [],
    certificate_shapes: [],
    cross_border_buyer_or_seller_details: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_id: String.t() | nil,
          transaction_reference: String.t() | nil,
          buy_in_initiated: boolean() | nil,
          indefinite_hold: boolean() | nil,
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
          sundry_transaction_information: String.t() | nil,
          participants: [Participant.t()],
          stock_movements: [StockMovement.t()],
          certificate_shapes: [Decimal.t() | nil],
          investor_nationality_declaration: String.t() | nil,
          counter_location: String.t() | nil,
          certification_reference: String.t() | nil,
          certification_date: Date.t() | nil,
          designation: String.t() | nil,
          dematerialisation_only: boolean() | nil,
          dependent_trade: String.t() | nil,
          international_party_reference: String.t() | nil,
          international_participant_id: String.t() | nil,
          international_participant_bic: String.t() | nil,
          international_account_id: String.t() | nil,
          cross_border_buyer_or_seller_details: [CrossBorderParty.t()]
        }

  @template CT0020.build_template([
              {:transaction_id, :optional},
              {:transaction_reference, :optional},
              {:buy_in_initiated, :optional},
              {:indefinite_hold, :optional},
              {:special_price, :optional_nullable},
              {:agent_indicator, :optional_nullable},
              {:participant_note, :optional_nullable},
              {:transaction_stamp_status, :optional_nullable},
              {:stampable_consideration, :optional_nullable},
              {:priority, :optional},
              {:new_deposit_link, :optional},
              {:stock_deposit_link_drop_number, :optional_nullable},
              {:origin_transaction_id, :optional_nullable},
              {:origin_transaction_reference, :optional_nullable},
              {:market_client_ind, :optional_nullable},
              {:client_market_link, :optional_nullable},
              {:dealing_capacity, :optional},
              {:sundry_transaction_information, :optional_nullable},
              {:block, :participants, 0,
               [
                 {:shared_note, :optional},
                 {:account_id, :optional_nullable},
                 {:balance_type, :optional},
                 {:charity_id, :optional_nullable},
                 {:buying_client_id_shared, :optional_nullable},
                 {:buying_client_id_hidden, :optional_nullable},
                 {:selling_client_id_shared, :optional_nullable},
                 {:selling_client_id_hidden, :optional_nullable},
                 {:nationality_declaration, :optional_nullable},
                 {:csdr_transaction_type, :optional}
               ]},
              {:block, :stock_movements, 0,
               [
                 {:group_1_units, :optional_nullable},
                 {:group_2_units, :optional_nullable}
               ]},
              {:block, :certificate_shapes, 0,
               [
                 {:shape, :required_nullable}
               ]},
              {:investor_nationality_declaration, :optional},
              {:counter_location, :optional},
              {:certification_reference, :optional},
              {:certification_date, :optional},
              {:designation, :optional_nullable},
              {:dematerialisation_only, :optional},
              {:dependent_trade, :optional},
              {:international_party_reference, :optional_nullable},
              {:international_participant_id, :optional_nullable},
              {:international_participant_bic, :optional_nullable},
              {:international_account_id, :optional_nullable},
              {:block, :cross_border_buyer_or_seller_details, 0,
               [
                 {:buyer_or_seller_ind, :optional_nullable},
                 {:underlying_client_1, :optional_nullable},
                 {:underlying_client_2, :optional_nullable},
                 {:underlying_client_3, :optional_nullable},
                 {:underlying_client_4, :optional_nullable},
                 {:underlying_client_bic, :optional_nullable},
                 {:underlying_client_party, :optional_nullable}
               ]}
            ])

  @doc false
  def __template__(6), do: @template

  @doc """
  Parses an `ATXA` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ATXA",
             versions: [6],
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
           :certificate_shapes,
           :cross_border_buyer_or_seller_details
         ])
       )}
    end
  end

  Compiler.defbody(:parse_body, @template,
    blocks: %{
      participants: {:struct, Participant},
      stock_movements: {:struct, StockMovement},
      certificate_shapes: {:unwrap, :shape},
      cross_border_buyer_or_seller_details: {:struct, CrossBorderParty}
    }
  )

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "ATXA",
          version: 6,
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
