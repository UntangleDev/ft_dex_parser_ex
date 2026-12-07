defmodule FtDexParser.Messages.LSTP do
  @moduledoc """
  Parser and struct for `LSTP` (version `001`) — RUR Strip and Reconstitution
  Response (Template `CT0018`, Chapter 21.2.7 of FTDex V29.0).

  Per Section 21.2.7.4, a single `LSTP` sub-message may contain either credit
  party details (`:79:/ICPS/`, `:79:/UCRA/`) or debit party details
  (`:79:/IDPS/`, `:79:/UDRA/`), never both.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0018

  @enforce_keys [
    :header,
    :transaction_id,
    :isin,
    :registration_request_drop_number,
    :rur_available_timestamp,
    :quantity,
    :taken_timestamp,
    :registration_request_status,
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
    :debit_party_stock_id,
    :debit_account_id,
    :quantity,
    :settled_by_circles_timestamp,
    :taken_timestamp,
    :registered_date,
    :registered_time,
    :responded_timestamp,
    :registration_request_status,
    :value_timestamp,
    :bad_delivery_reason,
    :transaction_type,
    :bad_delivery_status
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_id: String.t(),
          isin: String.t(),
          registration_request_drop_number: non_neg_integer(),
          rur_available_timestamp: NaiveDateTime.t(),
          credit_party_stock_id: String.t() | nil,
          credit_account_id: String.t() | nil,
          debit_party_stock_id: String.t() | nil,
          debit_account_id: String.t() | nil,
          quantity: Decimal.t(),
          settled_by_circles_timestamp: NaiveDateTime.t() | nil,
          taken_timestamp: NaiveDateTime.t(),
          registered_date: Date.t() | nil,
          registered_time: Time.t() | nil,
          responded_timestamp: NaiveDateTime.t() | nil,
          registration_request_status: String.t(),
          value_timestamp: NaiveDateTime.t() | nil,
          bad_delivery_reason: String.t() | nil,
          transaction_type: String.t(),
          bad_delivery_status: String.t() | nil
        }

  @template [
    {{"79", "ITXN"}, :transaction_id, :required, {:max_an, 16}},
    {{"35B", nil}, :isin, :required, :isin},
    {{"79", "NRRD"}, :registration_request_drop_number, :required, {:max_n, 4}},
    {{"79", "SRUR"}, :rur_available_timestamp, :required, :timestamp},
    {{"79", "ICPS"}, :credit_party_stock_id, :optional, {:max_an, 5}},
    {{"79", "UCRA"}, :credit_account_id, :optional_nullable, {:max_s, 8}},
    {{"79", "IDPS"}, :debit_party_stock_id, :optional, {:max_an, 5}},
    {{"79", "UDRA"}, :debit_account_id, :optional_nullable, {:max_s, 8}},
    {{"35A", nil}, :quantity, :required, {:decimal, 15}},
    {{"79", "SCIR"}, :settled_by_circles_timestamp, :optional, :timestamp},
    {{"79", "STAK"}, :taken_timestamp, :required, :timestamp},
    {{"79", "EREG"}, :registered_date, :optional, :date},
    {{"79", "TREG"}, :registered_time, :optional, :time},
    {{"79", "SRES"}, :responded_timestamp, :optional, :timestamp},
    {{"79", "CRRS"}, :registration_request_status, :required,
     {:enum, {:fixed_a, 1}, CT0018.registration_request_statuses()}},
    {{"79", "SVAL"}, :value_timestamp, :optional, :timestamp},
    {{"79", "CBDR"}, :bad_delivery_reason, :optional,
     {:enum, {:fixed_a, 1}, CT0018.bad_delivery_reasons()}},
    {{"79", "CTXT"}, :transaction_type, :required,
     {:enum, {:fixed_a, 3}, CT0018.transaction_types()}},
    {{"79", "CBDS"}, :bad_delivery_status, :optional,
     {:enum, {:fixed_a, 1}, CT0018.bad_delivery_statuses()}}
  ]

  @doc """
  Parses an `LSTP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "LSTP",
             versions: [1],
             direction: :response,
             participant_id: :required,
             line: fallback_line
           ),
         {:ok, attrs} <-
           Template.parse(body_fields, @template,
             item_number: header.item_number,
             fallback_line: fallback_line
           ),
         :ok <- validate_single_side(attrs, body_fields, header.item_number, fallback_line) do
      {:ok, struct!(__MODULE__, Map.put(attrs, :header, header))}
    end
  end

  Compiler.defbody(:parse_body, @template,
    exclusive: {
      [:credit_party_stock_id, :credit_account_id],
      [:debit_party_stock_id, :debit_account_id]
    }
  )

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "LSTP",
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

  defp validate_single_side(attrs, body_fields, item_number, fallback_line) do
    has_credit? =
      Map.has_key?(attrs, :credit_party_stock_id) or Map.has_key?(attrs, :credit_account_id)

    has_debit? =
      Map.has_key?(attrs, :debit_party_stock_id) or Map.has_key?(attrs, :debit_account_id)

    if has_credit? and has_debit? do
      debit_field = Enum.find(body_fields, &(&1.codeword in ["IDPS", "UDRA"]))

      {:error,
       Error.new(
         :conflicting_fields,
         "LSTP cannot contain both credit and debit party details (Section 21.2.7.4)",
         line: if(debit_field, do: debit_field.line, else: fallback_line),
         field: if(debit_field, do: Field.format_key(debit_field), else: ":79:/IDPS/"),
         item_number: item_number
       )}
    else
      :ok
    end
  end
end
