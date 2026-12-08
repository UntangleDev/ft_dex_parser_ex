defmodule FtDexParser.Messages.GPAN do
  @moduledoc """
  Parser and struct for `GPAN` (version `006`) — Participant Details Input
  (Template `CT0007`, Chapter 6.2.3 of FTDex V29.0).

  Inputs a new CREST participant, with optional `investor_details` (`0..4` joint holders, `%FtDexParser.Messages.CT0007.InvestorName{}`) and `regulator_ids` (`0..9` participant IDs), each terminated by mandatory `:18A:`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0007
  alias FtDexParser.Messages.CT0007.InvestorName

  @enforce_keys [
    :header,
    :participant_id,
    :participant_type,
    :stock_holder,
    :cash_holder,
    :participant_name,
    :participant_address_line_1,
    :participant_short_name,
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
    :liability_limit,
    :address_line_1,
    :address_line_2,
    :address_line_3,
    :address_line_4,
    :address_line_5,
    :post_code,
    :country_of_addressee,
    :market_firm,
    :clearing_member_code,
    :dividend_mandate,
    :reporting_firm_identification,
    :reporting_firm_code_type,
    :participant_lei,
    :participant_country_of_incorporation,
    :csd_custodian_indicator,
    investor_details: [],
    regulator_ids: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          participant_id: String.t(),
          participant_type: String.t(),
          user_id: String.t() | nil,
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
          liability_limit: Decimal.t() | nil,
          address_line_1: String.t() | nil,
          address_line_2: String.t() | nil,
          address_line_3: String.t() | nil,
          address_line_4: String.t() | nil,
          address_line_5: String.t() | nil,
          post_code: String.t() | nil,
          country_of_addressee: String.t() | nil,
          market_firm: boolean() | nil,
          clearing_member_code: String.t() | nil,
          dividend_mandate: String.t() | nil,
          reporting_firm_identification: String.t() | nil,
          reporting_firm_code_type: String.t() | nil,
          participant_lei: String.t() | nil,
          participant_country_of_incorporation: String.t() | nil,
          csd_custodian_indicator: boolean(),
          investor_details: [InvestorName.t()],
          regulator_ids: [String.t()]
        }

  @template CT0007.build_template([
              {:participant_id, :required},
              {:participant_type, :required},
              {:user_id, :optional},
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
              {:liability_limit, :optional},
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
              {:market_firm, :optional},
              {:clearing_member_code, :optional},
              {:dividend_mandate, :optional},
              {:reporting_firm_identification, :optional},
              {:reporting_firm_code_type, :optional},
              {:participant_lei, :optional},
              {:participant_country_of_incorporation, :optional},
              {:csd_custodian_indicator, :required}
            ])

  @doc false
  def __template__(6), do: @template

  @doc """
  Parses a `GPAN` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "GPAN",
             versions: [6],
             direction: :request,
             participant_id: :forbidden,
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
          sub_message_type: "GPAN",
          version: 6,
          item_response_number: nil,
          function_participant_id: nil,
          data_participant_id: nil
        } = header,
        bin,
        line
      ) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
