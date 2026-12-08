defmodule FtDexParser.Messages.CBPP do
  @moduledoc """
  Parser and struct for `CBPP` (version `001`) — Bank Positions Response
  (Template `CT0006`, Chapter 16.2.6 of FTDex V29.0).

  Returned by CREST in response to `CBPQ` with gross `debit_cash_position` (`:79:/VDCP/`) and `credit_cash_position` (`:79:/VCCP/`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.CT0020

  @enforce_keys [:header, :bank_id, :payment_type, :debit_cash_position, :credit_cash_position]
  defstruct [:header, :bank_id, :payment_type, :debit_cash_position, :credit_cash_position]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          bank_id: String.t(),
          payment_type: String.t(),
          debit_cash_position: Money.t(),
          credit_cash_position: Money.t()
        }

  @template [
    {{"79", "IBNK"}, :bank_id, :required, {:max_an, 5}},
    {{"79", "CPYT"}, :payment_type, :required, {:enum, {:fixed_a, 1}, CT0020.payment_types()}},
    {{"79", "VDCP"}, :debit_cash_position, :required, :unsigned_amount},
    {{"79", "VCCP"}, :credit_cash_position, :required, :unsigned_amount}
  ]

  defdelegate payment_types(), to: CT0020

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `CBPP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "CBPP",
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
          sub_message_type: "CBPP",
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
