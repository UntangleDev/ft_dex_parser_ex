defmodule FtDexParser.Messages.MRXQ do
  @moduledoc """
  Parser and struct for `MRXQ` (version `001`) — Register Reconciliation Stock
  Account Intra Day (Template `CT0021`, Chapter 21.3.4 of FTDex V29.0).

  Sent to CREST by a registrar intra day (after close of standard settlement and
  before system closure) for reconciliation of all stock accounts in a security.
  If there are no balances on the register, a nil return supplies only `isin`,
  `balance_date`, and `last_reconciliation_message`.

  `account_id` (`:83C:`) is marked `O/P` in `CT0021` with format `8S`: the tag
  may be omitted (`nil`), present without data (`nil`), or contain all spaces
  (CREST undesignated account, Annex A2.4), which is preserved as-is.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [:header, :isin, :balance_date]
  defstruct [
    :header,
    :isin,
    :balance_date,
    :balance,
    :participant_id,
    :account_id,
    :last_reconciliation_message
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          isin: String.t(),
          balance_date: Date.t(),
          balance: Decimal.t() | nil,
          participant_id: String.t() | nil,
          account_id: String.t() | nil,
          last_reconciliation_message: boolean() | nil
        }

  @template [
    {{"35B", nil}, :isin, :required, :isin},
    {{"67A", nil}, :balance_date, :required, :date},
    {{"60B", nil}, :balance, :optional, :signed_quantity},
    {{"79", "IPRT"}, :participant_id, :optional, {:max_an, 5}},
    {{"83C", nil}, :account_id, :optional_nullable, {:max_s, 8}},
    {{"79", "FLRM"}, :last_reconciliation_message, :optional, :flag}
  ]

  @doc """
  Parses an `MRXQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "MRXQ",
             versions: [1],
             direction: :request,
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
          sub_message_type: "MRXQ",
          version: 1,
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
