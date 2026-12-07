defmodule FtDexParser.Messages.LSDP do
  @moduledoc """
  Parser and struct for `LSDP` (version `001`) — RUR Stock Deposit Response
  (Template `CT0018`, Chapter 21.2.4 of FTDex V29.0).

  Returned by CREST in response to `LRRQ` for stock deposits from certificated
  accounts into CREST participant accounts. Includes three repeating blocks
  terminated by `:18A:` block counts:

    * `stock_deposit_certificates` (0+ `%CT0018.Certificate{}`)
    * `certificate_shapes` (0+ `Decimal.t()` values)
    * `investor_details` (1+ `%CT0018.Investor{}`)
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0018
  alias FtDexParser.Messages.CT0018.{Certificate, Investor}

  @enforce_keys [
    :header,
    :transaction_id,
    :isin,
    :registration_request_drop_number,
    :rur_available_timestamp,
    :credit_party_stock_id,
    :quantity,
    :designation,
    :transaction_reference,
    :taken_timestamp,
    :registration_request_status,
    :counter_location,
    :dematerialisation_only,
    :stock_deposit_certificates,
    :certificate_shapes,
    :investor_details
  ]
  defstruct [
    :header,
    :transaction_id,
    :isin,
    :registration_request_drop_number,
    :rur_available_timestamp,
    :credit_party_stock_id,
    :credit_account_id,
    :credit_nationality_declaration,
    :debit_nationality_declaration,
    :quantity,
    :broker_id,
    :designation,
    :transaction_reference,
    :taken_timestamp,
    :registered_date,
    :registered_time,
    :responded_timestamp,
    :registration_request_status,
    :value_timestamp,
    :bad_delivery_reason,
    :certification_date,
    :certification_reference,
    :bad_delivery_status,
    :counter_location,
    :dematerialisation_only,
    stock_deposit_certificates: [],
    certificate_shapes: [],
    investor_details: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_id: String.t(),
          isin: String.t(),
          registration_request_drop_number: non_neg_integer(),
          rur_available_timestamp: NaiveDateTime.t(),
          credit_party_stock_id: String.t(),
          credit_account_id: String.t() | nil,
          credit_nationality_declaration: String.t() | nil,
          debit_nationality_declaration: String.t() | nil,
          quantity: Decimal.t(),
          broker_id: String.t() | nil,
          designation: String.t(),
          transaction_reference: String.t(),
          taken_timestamp: NaiveDateTime.t(),
          registered_date: Date.t() | nil,
          registered_time: Time.t() | nil,
          responded_timestamp: NaiveDateTime.t() | nil,
          registration_request_status: String.t(),
          value_timestamp: NaiveDateTime.t() | nil,
          bad_delivery_reason: String.t() | nil,
          certification_date: Date.t() | nil,
          certification_reference: String.t() | nil,
          bad_delivery_status: String.t() | nil,
          counter_location: String.t(),
          dematerialisation_only: boolean(),
          stock_deposit_certificates: [Certificate.t()],
          certificate_shapes: [Decimal.t()],
          investor_details: [Investor.t()]
        }

  @template [
    {{"79", "ITXN"}, :transaction_id, :required, {:max_an, 16}},
    {{"35B", nil}, :isin, :required, :isin},
    {{"79", "NRRD"}, :registration_request_drop_number, :required, {:max_n, 4}},
    {{"79", "SRUR"}, :rur_available_timestamp, :required, :timestamp},
    {{"79", "ICPS"}, :credit_party_stock_id, :required, {:max_an, 5}},
    {{"79", "UCRA"}, :credit_account_id, :required_nullable, {:max_s, 8}},
    {{"79", "CNDC"}, :credit_nationality_declaration, :optional, {:fixed_a, 2}},
    {{"79", "CNDD"}, :debit_nationality_declaration, :optional, {:fixed_a, 2}},
    {{"35A", nil}, :quantity, :required, {:decimal, 15}},
    {{"79", "IBRK"}, :broker_id, :optional, {:max_an, 5}},
    {{"79", "UDES"}, :designation, :required, {:max_s, 8}},
    {{"20", nil}, :transaction_reference, :required, {:max_Q, 16}},
    {{"79", "STAK"}, :taken_timestamp, :required, :timestamp},
    {{"79", "EREG"}, :registered_date, :optional, :date},
    {{"79", "TREG"}, :registered_time, :optional, :time},
    {{"79", "SRES"}, :responded_timestamp, :optional, :timestamp},
    {{"79", "CRRS"}, :registration_request_status, :required,
     {:enum, {:fixed_a, 1}, CT0018.registration_request_statuses()}},
    {{"79", "SVAL"}, :value_timestamp, :optional, :timestamp},
    {{"79", "CBDR"}, :bad_delivery_reason, :optional,
     {:enum, {:fixed_a, 1}, CT0018.bad_delivery_reasons()}},
    {{"79", "ECET"}, :certification_date, :optional, :date},
    {{"79", "UCTR"}, :certification_reference, :optional, {:max_x, 20}},
    {{"79", "CBDS"}, :bad_delivery_status, :optional,
     {:enum, {:fixed_a, 1}, CT0018.bad_delivery_statuses()}},
    {{"79", "CCLN"}, :counter_location, :required,
     {:enum, {:fixed_a, 1}, CT0018.counter_locations()}},
    {{"79", "FDMT"}, :dematerialisation_only, :required, :flag},
    {:block, :stock_deposit_certificates, 0, CT0018.certificate_item_template()},
    {:block, :certificate_shapes, 0, CT0018.certificate_shape_item_template()},
    {:block, :investor_details, 1, CT0018.investor_item_template()}
  ]

  @doc """
  Parses an `LSDP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "LSDP",
             versions: [1],
             direction: :response,
             participant_id: :required,
             line: fallback_line
           ),
         {:ok, attrs} <-
           Template.parse(body_fields, @template,
             item_number: header.item_number,
             fallback_line: fallback_line
           ) do
      attrs =
        attrs
        |> Map.put(:header, header)
        |> Map.update!(
          :stock_deposit_certificates,
          &Enum.map(&1, fn m -> struct!(Certificate, m) end)
        )
        |> Map.update!(:certificate_shapes, &Enum.map(&1, fn %{shape: s} -> s end))
        |> Map.update!(:investor_details, &Enum.map(&1, fn m -> struct!(Investor, m) end))

      {:ok, struct!(__MODULE__, attrs)}
    end
  end

  Compiler.defbody(:parse_body, @template,
    blocks: %{
      stock_deposit_certificates: {:struct, Certificate},
      certificate_shapes: {:unwrap, :shape},
      investor_details: {:struct, Investor}
    }
  )

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "LSDP",
          version: 1,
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
