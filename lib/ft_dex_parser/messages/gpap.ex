defmodule FtDexParser.Messages.GPAP do
  @moduledoc """
  Parser and struct for `GPAP` (version `012`) — User Participant Details Response
  (Template `CT0007`, Chapter 6.2.6 of FTDex V29.0).

  Returned by CREST in response to `GPAQ` or `GPVQ` with full participant static data, including `investor_details` (`0+`) and `regulator_ids` (`0+`) repeating blocks. `default_member_account` (`:79:/IDMA/`) is marked `O/P`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0007
  alias FtDexParser.Messages.CT0007.InvestorName

  @enforce_keys [
    :header,
    :participant_id,
    :participant_type,
    :user_id,
    :stock_holder,
    :cash_holder,
    :participant_name,
    :participant_address_line_1,
    :participant_short_name,
    :participant_status,
    :stamp_override,
    :market_firm,
    :allow_tolerance_match,
    :stripper,
    :receive_cross_border_settlement,
    :payment_currency_override,
    :settlement_netting_principal_indicator,
    :dividend_mandate,
    :country_of_residence,
    :participant_lei_status,
    :csd_custodian_indicator,
    :investor_details,
    :regulator_ids
  ]
  defstruct [
    :header,
    :participant_id,
    :participant_type,
    :user_id,
    :stock_holder,
    :cash_holder,
    :participant_name,
    :participant_address_line_1,
    :participant_address_line_2,
    :participant_address_line_3,
    :participant_address_line_4,
    :participant_address_line_5,
    :participant_post_code,
    :participant_country_of_addressee,
    :participant_short_name,
    :participant_status,
    :liability_limit,
    :liability_position,
    :stamp_override,
    :address_line_1,
    :address_line_2,
    :address_line_3,
    :address_line_4,
    :address_line_5,
    :post_code,
    :country_of_addressee,
    :market_firm,
    :allow_tolerance_match,
    :stripper,
    :receive_cross_border_settlement,
    :default_payment_currency,
    :payment_currency_override,
    :default_member_account,
    :clearing_member_code,
    :settlement_netting_principal_indicator,
    :dividend_mandate,
    :reporting_firm_identification,
    :reporting_firm_code_type,
    :country_of_residence,
    :next_suppress_open_positions,
    :suppress_gross_txn_iso_changes,
    :allow_utf_tolerance_match,
    :participant_lei,
    :participant_lei_status,
    :participant_country_of_incorporation,
    :natural_person_id,
    :natural_person_id_status,
    :csd_custodian_indicator,
    investor_details: [],
    regulator_ids: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          participant_id: String.t(),
          participant_type: String.t(),
          user_id: String.t(),
          stock_holder: boolean(),
          cash_holder: boolean(),
          participant_name: String.t(),
          participant_address_line_1: String.t(),
          participant_address_line_2: String.t() | nil,
          participant_address_line_3: String.t() | nil,
          participant_address_line_4: String.t() | nil,
          participant_address_line_5: String.t() | nil,
          participant_post_code: String.t() | nil,
          participant_country_of_addressee: String.t() | nil,
          participant_short_name: String.t(),
          participant_status: String.t(),
          liability_limit: Decimal.t() | nil,
          liability_position: Decimal.t() | nil,
          stamp_override: String.t(),
          address_line_1: String.t() | nil,
          address_line_2: String.t() | nil,
          address_line_3: String.t() | nil,
          address_line_4: String.t() | nil,
          address_line_5: String.t() | nil,
          post_code: String.t() | nil,
          country_of_addressee: String.t() | nil,
          market_firm: boolean(),
          allow_tolerance_match: boolean(),
          stripper: String.t(),
          receive_cross_border_settlement: boolean(),
          default_payment_currency: String.t() | nil,
          payment_currency_override: boolean(),
          default_member_account: String.t() | nil,
          clearing_member_code: String.t() | nil,
          settlement_netting_principal_indicator: boolean(),
          dividend_mandate: String.t(),
          reporting_firm_identification: String.t() | nil,
          reporting_firm_code_type: String.t() | nil,
          country_of_residence: String.t(),
          next_suppress_open_positions: boolean() | nil,
          suppress_gross_txn_iso_changes: String.t() | nil,
          allow_utf_tolerance_match: boolean() | nil,
          participant_lei: String.t() | nil,
          participant_lei_status: String.t(),
          participant_country_of_incorporation: String.t() | nil,
          natural_person_id: String.t() | nil,
          natural_person_id_status: String.t() | nil,
          csd_custodian_indicator: boolean(),
          investor_details: [InvestorName.t()],
          regulator_ids: [String.t()]
        }

  @template CT0007.build_template([
              {:participant_id, :required},
              {:participant_type, :required},
              {:user_id, :required},
              {:stock_holder, :required},
              {:cash_holder, :required},
              {:participant_name, :required},
              {:participant_address_line_1, :required},
              {:participant_address_line_2, :optional},
              {:participant_address_line_3, :optional},
              {:participant_address_line_4, :optional},
              {:participant_address_line_5, :optional},
              {:participant_post_code, :optional},
              {:participant_country_of_addressee, :optional},
              {:participant_short_name, :required},
              {:participant_status, :required},
              {:liability_limit, :optional},
              {:liability_position, :optional},
              {:stamp_override, :required},
              {:block, :investor_details, 0,
               [
                 {:investor_type, :required},
                 {:name_investor, :required}
               ]},
              {:address_line_1, :optional},
              {:address_line_2, :optional},
              {:address_line_3, :optional},
              {:address_line_4, :optional},
              {:address_line_5, :optional},
              {:post_code, :optional},
              {:country_of_addressee, :optional},
              {:block, :regulator_ids, 0,
               [
                 {:regulator_id, :required}
               ]},
              {:market_firm, :required},
              {:allow_tolerance_match, :required},
              {:stripper, :required},
              {:receive_cross_border_settlement, :required},
              {:default_payment_currency, :optional},
              {:payment_currency_override, :required},
              {:default_member_account, :optional_nullable},
              {:clearing_member_code, :optional},
              {:settlement_netting_principal_indicator, :required},
              {:dividend_mandate, :required},
              {:reporting_firm_identification, :optional},
              {:reporting_firm_code_type, :optional},
              {:country_of_residence, :required},
              {:next_suppress_open_positions, :optional},
              {:suppress_gross_txn_iso_changes, :optional},
              {:allow_utf_tolerance_match, :optional},
              {:participant_lei, :optional},
              {:participant_lei_status, :required},
              {:participant_country_of_incorporation, :optional},
              {:natural_person_id, :optional},
              {:natural_person_id_status, :optional},
              {:csd_custodian_indicator, :required}
            ])

  @doc false
  def __template__(12), do: @template

  @doc """
  Parses a `GPAP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "GPAP",
             versions: [12],
             direction: :response,
             participant_id: :optional,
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
         attrs
         |> Map.put(:header, header)
         |> CT0007.cast_blocks([:investor_details, :regulator_ids])
       )}
    end
  end

  Compiler.defbody(:parse_body, @template,
    blocks: %{investor_details: {:struct, InvestorName}, regulator_ids: {:unwrap, :regulator_id}}
  )

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "GPAP",
          version: 12,
          item_response_number: rsq
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
