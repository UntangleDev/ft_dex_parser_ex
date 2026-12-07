defmodule FtDexParser.Messages.LRAP do
  @moduledoc """
  Parser and struct for `LRAP` (version `001`) — RUR Receiving Agent Response
  (Template `CT0018`, Chapter 21.2.10 of FTDex V29.0).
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
    :settled_by_circles_timestamp,
    :transaction_reference,
    :taken_timestamp,
    :responded_timestamp,
    :registration_request_status,
    :value_timestamp,
    :transaction_type
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_id: String.t(),
          isin: String.t(),
          registration_request_drop_number: non_neg_integer(),
          rur_available_timestamp: NaiveDateTime.t(),
          credit_party_stock_id: String.t() | nil,
          credit_account_id: String.t() | nil,
          credit_nationality_declaration: String.t() | nil,
          debit_party_stock_id: String.t() | nil,
          debit_account_id: String.t() | nil,
          debit_nationality_declaration: String.t() | nil,
          quantity: Decimal.t(),
          settled_by_circles_timestamp: NaiveDateTime.t() | nil,
          transaction_reference: String.t() | nil,
          taken_timestamp: NaiveDateTime.t(),
          responded_timestamp: NaiveDateTime.t() | nil,
          registration_request_status: String.t(),
          value_timestamp: NaiveDateTime.t(),
          transaction_type: String.t()
        }

  @template [
    {{"79", "ITXN"}, :transaction_id, :required, {:max_an, 16}},
    {{"35B", nil}, :isin, :required, :isin},
    {{"79", "NRRD"}, :registration_request_drop_number, :required, {:max_n, 4}},
    {{"79", "SRUR"}, :rur_available_timestamp, :required, :timestamp},
    {{"79", "ICPS"}, :credit_party_stock_id, :optional, {:max_an, 5}},
    {{"79", "UCRA"}, :credit_account_id, :optional_nullable, {:max_s, 8}},
    {{"79", "CNDC"}, :credit_nationality_declaration, :optional, {:fixed_a, 2}},
    {{"79", "IDPS"}, :debit_party_stock_id, :optional, {:max_an, 5}},
    {{"79", "UDRA"}, :debit_account_id, :optional_nullable, {:max_s, 8}},
    {{"79", "CNDD"}, :debit_nationality_declaration, :optional, {:fixed_a, 2}},
    {{"35A", nil}, :quantity, :required, {:decimal, 15}},
    {{"79", "SCIR"}, :settled_by_circles_timestamp, :optional, :timestamp},
    {{"20", nil}, :transaction_reference, :optional, {:max_Q, 16}},
    {{"79", "STAK"}, :taken_timestamp, :required, :timestamp},
    {{"79", "SRES"}, :responded_timestamp, :optional, :timestamp},
    {{"79", "CRRS"}, :registration_request_status, :required,
     {:enum, {:fixed_a, 1}, CT0018.registration_request_statuses()}},
    {{"79", "SVAL"}, :value_timestamp, :required, :timestamp},
    {{"79", "CTXT"}, :transaction_type, :required,
     {:enum, {:fixed_a, 3}, CT0018.transaction_types()}}
  ]

  @doc """
  Parses an `LRAP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "LRAP",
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
      {:ok, struct!(__MODULE__, Map.put(attrs, :header, header))}
    end
  end

  Compiler.defbody(:parse_body, @template)

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "LRAP",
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
