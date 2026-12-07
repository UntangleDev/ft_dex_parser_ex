defmodule FtDexParser.Messages.LPPP do
  @moduledoc """
  Parser and struct for `LPPP` (versions `001` and `002`) — RUR Participant to
  Participant Response (Template `CT0018`, Chapter 21.2.6 of FTDex V29.0).

  `LPPP` is returned by CREST in response to a Register Update Request (`LRRQ`)
  for intra-CREST participant-to-participant transfers. Version `002` adds five
  optional fields (primarily for fund securities):

    * `transaction_reference` (`:20:`)
    * `group_1_units` (`:79:/VG1U/`)
    * `group_2_units` (`:79:/VG2U/`)
    * `credit_party_transaction_reference` (`:79:/UCPR/`)
    * `debit_party_transaction_reference` (`:79:/UDPR/`)

  Note on account IDs (`credit_account_id` / `debit_account_id`): both are
  marked `Y/N` in `CT0018` with format `8S`. Their tags (`:79:/UCRA/` and
  `:79:/UDRA/`) are mandatory, while an empty tag without data decodes to `nil`
  and an all-spaces value (CREST undesignated account, Annex A2.4) is preserved
  as-is.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.CT0018

  @enforce_keys [
    :header,
    :transaction_id,
    :isin,
    :registration_request_drop_number,
    :rur_available_timestamp,
    :credit_party_stock_id,
    :debit_party_stock_id,
    :quantity,
    :taken_timestamp,
    :registration_request_status,
    :value_timestamp,
    :transaction_type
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
    :debit_party_stock_id,
    :debit_account_id,
    :debit_nationality_declaration,
    :quantity,
    :consideration,
    :broker_id,
    :settled_by_circles_timestamp,
    :transaction_reference,
    :taken_timestamp,
    :registered_date,
    :registered_time,
    :responded_timestamp,
    :registration_request_status,
    :value_timestamp,
    :bad_delivery_reason,
    :transaction_type,
    :bad_delivery_status,
    :group_1_units,
    :group_2_units,
    :credit_party_transaction_reference,
    :debit_party_transaction_reference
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
          debit_party_stock_id: String.t(),
          debit_account_id: String.t() | nil,
          debit_nationality_declaration: String.t() | nil,
          quantity: Decimal.t(),
          consideration: Money.t() | nil,
          broker_id: String.t() | nil,
          settled_by_circles_timestamp: NaiveDateTime.t() | nil,
          transaction_reference: String.t() | nil,
          taken_timestamp: NaiveDateTime.t(),
          registered_date: Date.t() | nil,
          registered_time: Time.t() | nil,
          responded_timestamp: NaiveDateTime.t() | nil,
          registration_request_status: String.t(),
          value_timestamp: NaiveDateTime.t(),
          bad_delivery_reason: String.t() | nil,
          transaction_type: String.t(),
          bad_delivery_status: String.t() | nil,
          group_1_units: Decimal.t() | nil,
          group_2_units: Decimal.t() | nil,
          credit_party_transaction_reference: String.t() | nil,
          debit_party_transaction_reference: String.t() | nil
        }

  @v2_only_fields [
    :transaction_reference,
    :group_1_units,
    :group_2_units,
    :credit_party_transaction_reference,
    :debit_party_transaction_reference
  ]

  @template_v2 [
    {{"79", "ITXN"}, :transaction_id, :required, {:max_an, 16}},
    {{"35B", nil}, :isin, :required, :isin},
    {{"79", "NRRD"}, :registration_request_drop_number, :required, {:max_n, 4}},
    {{"79", "SRUR"}, :rur_available_timestamp, :required, :timestamp},
    {{"79", "ICPS"}, :credit_party_stock_id, :required, {:max_an, 5}},
    {{"79", "UCRA"}, :credit_account_id, :required_nullable, {:max_s, 8}},
    {{"79", "CNDC"}, :credit_nationality_declaration, :optional, {:fixed_a, 2}},
    {{"79", "IDPS"}, :debit_party_stock_id, :required, {:max_an, 5}},
    {{"79", "UDRA"}, :debit_account_id, :required_nullable, {:max_s, 8}},
    {{"79", "CNDD"}, :debit_nationality_declaration, :optional, {:fixed_a, 2}},
    {{"35A", nil}, :quantity, :required, {:decimal, 15}},
    {{"32B", nil}, :consideration, :optional, :unsigned_amount},
    {{"79", "IBRK"}, :broker_id, :optional, {:max_an, 5}},
    {{"79", "SCIR"}, :settled_by_circles_timestamp, :optional, :timestamp},
    {{"20", nil}, :transaction_reference, :optional, {:max_Q, 16}},
    {{"79", "STAK"}, :taken_timestamp, :required, :timestamp},
    {{"79", "EREG"}, :registered_date, :optional, :date},
    {{"79", "TREG"}, :registered_time, :optional, :time},
    {{"79", "SRES"}, :responded_timestamp, :optional, :timestamp},
    {{"79", "CRRS"}, :registration_request_status, :required,
     {:enum, {:fixed_a, 1}, CT0018.registration_request_statuses()}},
    {{"79", "SVAL"}, :value_timestamp, :required, :timestamp},
    {{"79", "CBDR"}, :bad_delivery_reason, :optional,
     {:enum, {:fixed_a, 1}, CT0018.bad_delivery_reasons()}},
    {{"79", "CTXT"}, :transaction_type, :required,
     {:enum, {:fixed_a, 3}, CT0018.transaction_types()}},
    {{"79", "CBDS"}, :bad_delivery_status, :optional,
     {:enum, {:fixed_a, 1}, CT0018.bad_delivery_statuses()}},
    {{"79", "VG1U"}, :group_1_units, :optional, {:decimal, 15}},
    {{"79", "VG2U"}, :group_2_units, :optional, {:decimal, 15}},
    {{"79", "UCPR"}, :credit_party_transaction_reference, :optional, {:max_Q, 16}},
    {{"79", "UDPR"}, :debit_party_transaction_reference, :optional, {:max_Q, 16}}
  ]

  @template_v1 Enum.reject(@template_v2, fn {_key, attr, _presence, _type} ->
                 attr in @v2_only_fields
               end)

  defdelegate registration_request_statuses(), to: CT0018
  defdelegate bad_delivery_reasons(), to: CT0018
  defdelegate bad_delivery_statuses(), to: CT0018
  defdelegate transaction_types(), to: CT0018

  @doc """
  Parses an `LPPP` body given its already-parsed `%FtDexParser.CrestHeader{}` and
  remaining body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "LPPP",
             versions: [1, 2],
             direction: :response,
             participant_id: :required,
             line: fallback_line
           ),
         template = if(header.version == 1, do: @template_v1, else: @template_v2),
         {:ok, attrs} <-
           Template.parse(body_fields, template,
             item_number: header.item_number,
             fallback_line: fallback_line
           ) do
      {:ok, struct!(__MODULE__, Map.put(attrs, :header, header))}
    end
  end

  Compiler.defbody(:parse_body_v1, @template_v1)
  Compiler.defbody(:parse_body_v2, @template_v2)

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "LPPP",
          version: 1,
          item_response_number: rsq,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) and not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v1(header, bin, line)
  end

  def parse_bin(
        %CrestHeader{
          sub_message_type: "LPPP",
          version: 2,
          item_response_number: rsq,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) and not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v2(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
