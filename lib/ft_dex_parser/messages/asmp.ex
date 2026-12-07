defmodule FtDexParser.Messages.ASMP do
  @moduledoc """
  Parser and struct for `ASMP` (version `002`) — Stock Movement Response
  (Template `CT0052`, Chapter 10.5.3 of FTDex V29.0).

  Returned by CREST in response to `ASMQ` (v002) with an individual stock
  movement line for the requested transaction. `account_id` (`:83C:`) is marked
  `Y/N`: the tag is mandatory, an empty value decodes to `nil`, and all-spaces
  (CREST undesignated account) is preserved verbatim.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0018

  # Annex A2.467 DEBIT OR CREDIT (:23:, 6a)
  @debit_or_credit_values %{
    "CREDIT" => "Credit posting",
    "DEBIT" => "Debit posting"
  }

  @enforce_keys [
    :header,
    :transaction_id,
    :transaction_type,
    :isin,
    :quantity,
    :debit_or_credit
  ]
  defstruct [
    :header,
    :transaction_id,
    :transaction_reference,
    :account_id,
    :transaction_type,
    :isin,
    :quantity,
    :debit_or_credit
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_id: String.t(),
          transaction_reference: String.t() | nil,
          account_id: String.t() | nil,
          transaction_type: String.t(),
          isin: String.t(),
          quantity: Decimal.t(),
          debit_or_credit: String.t()
        }

  @template [
    {{"79", "ITXN"}, :transaction_id, :required, {:max_an, 16}},
    {{"20", nil}, :transaction_reference, :optional, {:max_Q, 16}},
    {{"83C", nil}, :account_id, :required_nullable, {:max_s, 8}},
    {{"79", "CTXT"}, :transaction_type, :required,
     {:enum, {:fixed_a, 3}, CT0018.transaction_types()}},
    {{"35B", nil}, :isin, :required, :isin},
    {{"35A", nil}, :quantity, :required, {:decimal, 15}},
    {{"23", nil}, :debit_or_credit, :required, {:enum, {:max_a, 6}, @debit_or_credit_values}}
  ]

  defdelegate transaction_types(), to: CT0018

  @doc "Valid `:23:` debit or credit posting values (Annex A2.467)."
  @spec debit_or_credit_values() :: %{String.t() => String.t()}
  def debit_or_credit_values, do: @debit_or_credit_values

  @doc """
  Parses an `ASMP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ASMP",
             versions: [2],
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
          sub_message_type: "ASMP",
          version: 2,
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
