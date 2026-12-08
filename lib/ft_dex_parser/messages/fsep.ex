defmodule FtDexParser.Messages.FSEP do
  @moduledoc """
  Parser and struct for `FSEP` (versions `004` and `005`) — Security Details Response
  (Template `CT0001`, Chapter 5.2.3 of FTDex V29.0).

  Returned by CREST in response to `FSEQ` (`004` or `005`) with standard security static data. Version `005` allows optional `:79:/HDPI/` (forbidden in `v004`) and adds `other_security_disable_detail` (`:79:/COSD/`).

  `security_description` (`:35B:`, Annex A2.1472 `4*35x`, File Transfer only) is decoded as a single tagged line up to `140` CREST `x` characters per Section 3.4.2.3(f).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.CT0001

  @enforce_keys [
    :header,
    :isin,
    :security_abbreviation,
    :nationality_declaration_reqd,
    :security_start_date,
    :settlement_allowed,
    :dbv_allowed,
    :rur_required,
    :security_category_id,
    :security_status,
    :security_stamp_exempt,
    :balance_decimal_places
  ]
  defstruct [
    :header,
    :isin,
    :security_abbreviation,
    :registrar_id,
    :security_description,
    :nationality_declaration_reqd,
    :security_start_date,
    :security_end_date,
    :settlement_allowed,
    :dbv_allowed,
    :rur_required,
    :security_bid_price,
    :security_offer_price,
    :security_category_id,
    :security_status,
    :security_bid_price_timestamp,
    :security_offer_price_timestamp,
    :security_reconciliation_date,
    :security_stamp_exempt,
    :balance_decimal_places,
    :full_reconciliation_timestamp,
    :balance_reconciliation_timestamp,
    :account_reconciliation_timestamp,
    :stamp_country,
    :security_margin_currency,
    :security_disable_reason,
    :security_holiday_group,
    :electronic_transfer_of_title,
    :security_type,
    :last_date_for_stock_deposits,
    :units_of_transfer,
    :issuer_csd,
    :other_security_disable_detail
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          isin: String.t(),
          security_abbreviation: String.t(),
          registrar_id: String.t() | nil,
          security_description: String.t() | nil,
          nationality_declaration_reqd: boolean(),
          security_start_date: Date.t(),
          security_end_date: Date.t() | nil,
          settlement_allowed: boolean(),
          dbv_allowed: boolean(),
          rur_required: boolean(),
          security_bid_price: Money.t() | nil,
          security_offer_price: Money.t() | nil,
          security_category_id: String.t(),
          security_status: String.t(),
          security_bid_price_timestamp: NaiveDateTime.t() | nil,
          security_offer_price_timestamp: NaiveDateTime.t() | nil,
          security_reconciliation_date: Date.t() | nil,
          security_stamp_exempt: boolean(),
          balance_decimal_places: non_neg_integer(),
          full_reconciliation_timestamp: NaiveDateTime.t() | nil,
          balance_reconciliation_timestamp: NaiveDateTime.t() | nil,
          account_reconciliation_timestamp: NaiveDateTime.t() | nil,
          stamp_country: String.t() | nil,
          security_margin_currency: String.t() | nil,
          security_disable_reason: String.t() | nil,
          security_holiday_group: String.t() | nil,
          electronic_transfer_of_title: boolean() | nil,
          security_type: String.t() | nil,
          last_date_for_stock_deposits: Date.t() | nil,
          units_of_transfer: Decimal.t() | nil,
          issuer_csd: String.t() | nil,
          other_security_disable_detail: String.t() | nil
        }

  @template_v4 CT0001.build_template([
                 {:isin, :required},
                 {:security_abbreviation, :required},
                 {:registrar_id, :optional},
                 {:security_description, :optional},
                 {:nationality_declaration_reqd, :required},
                 {:security_start_date, :required},
                 {:security_end_date, :optional},
                 {:settlement_allowed, :required},
                 {:dbv_allowed, :required},
                 {:rur_required, :required},
                 {:security_bid_price, :optional},
                 {:security_offer_price, :optional},
                 {:security_category_id, :required},
                 {:security_status, :required},
                 {:security_bid_price_timestamp, :optional},
                 {:security_offer_price_timestamp, :optional},
                 {:security_reconciliation_date, :optional},
                 {:security_stamp_exempt, :required},
                 {:balance_decimal_places, :required},
                 {:full_reconciliation_timestamp, :optional},
                 {:balance_reconciliation_timestamp, :optional},
                 {:account_reconciliation_timestamp, :optional},
                 {:stamp_country, :optional},
                 {:security_margin_currency, :optional},
                 {:security_disable_reason, :optional},
                 {:security_holiday_group, :optional},
                 {:electronic_transfer_of_title, :optional},
                 {:security_type, :optional},
                 {:last_date_for_stock_deposits, :optional},
                 {:units_of_transfer, :optional},
                 {:issuer_csd, :optional}
               ])

  @template_v5 CT0001.build_template([
                 {:isin, :required},
                 {:security_abbreviation, :required},
                 {:registrar_id, :optional},
                 {:security_description, :optional},
                 {:nationality_declaration_reqd, :required},
                 {:security_start_date, :required},
                 {:security_end_date, :optional},
                 {:settlement_allowed, :required},
                 {:dbv_allowed, :required},
                 {:rur_required, :required},
                 {:security_bid_price, :optional},
                 {:security_offer_price, :optional},
                 {:security_category_id, :required},
                 {:security_status, :required},
                 {:security_bid_price_timestamp, :optional},
                 {:security_offer_price_timestamp, :optional},
                 {:security_reconciliation_date, :optional},
                 {:security_stamp_exempt, :required},
                 {:balance_decimal_places, :required},
                 {:full_reconciliation_timestamp, :optional},
                 {:balance_reconciliation_timestamp, :optional},
                 {:account_reconciliation_timestamp, :optional},
                 {:stamp_country, :optional},
                 {:security_margin_currency, :optional},
                 {:security_disable_reason, :optional},
                 {:security_holiday_group, :optional},
                 {:electronic_transfer_of_title, :optional},
                 {:security_type, :optional},
                 {:last_date_for_stock_deposits, :optional},
                 {:units_of_transfer, :optional},
                 {:issuer_csd, :optional},
                 {:other_security_disable_detail, :optional}
               ])

  @doc false
  def __template__(4), do: @template_v4
  def __template__(5), do: @template_v5

  @doc """
  Parses an `FSEP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    participant_mode =
      case header.version do
        4 -> :forbidden
        5 -> :optional
        _ -> :optional
      end

    with :ok <-
           CrestHeader.validate(header,
             type: "FSEP",
             versions: [4, 5],
             direction: :response,
             participant_id: participant_mode,
             line: fallback_line
           ),
         template = __template__(header.version),
         {:ok, attrs} <-
           Template.parse(body_fields, template,
             item_number: header.item_number,
             fallback_line: fallback_line
           ) do
      {:ok, struct!(__MODULE__, Map.put(attrs, :header, header))}
    end
  end

  Compiler.defbody(:parse_body_v4, @template_v4)
  Compiler.defbody(:parse_body_v5, @template_v5)

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "FSEP",
          version: 4,
          item_response_number: rsq,
          function_participant_id: nil,
          data_participant_id: nil
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) do
    parse_body_v4(header, bin, line)
  end

  def parse_bin(
        %CrestHeader{
          sub_message_type: "FSEP",
          version: 5,
          item_response_number: rsq
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) do
    parse_body_v5(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
