defmodule FtDexParser.Messages.MRAQ do
  @moduledoc """
  Parser and struct for `MRAQ` (versions `001` and `002`) — Register
  Reconciliation Stock Account (Template `CT0021`, Chapter 21.3.3 of FTDex
  V29.0).

  Sent to CREST by a registrar at end of day for occasional full reconciliation
  of all stock accounts in a security. If there are no balances on the register,
  a nil return supplies only `isin`, `balance_date`, and
  `last_reconciliation_message`.

  Version `002` adds two optional signed quantity fields for Settleable
  Investment Fund (`UTF`) securities:

    * `group_1_balance` (`:79:/VG1B/`)
    * `group_2_balance` (`:79:/VG2B/`)

  Per Section 21.3.3.4, for `UTF` securities CREST requires both fields or
  neither to be supplied and for them to sum to `balance`; those fields are
  ignored for other security categories and are therefore decoded without
  cross-field arithmetic enforcement.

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
    :last_reconciliation_message,
    :group_1_balance,
    :group_2_balance
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          isin: String.t(),
          balance_date: Date.t(),
          balance: Decimal.t() | nil,
          participant_id: String.t() | nil,
          account_id: String.t() | nil,
          last_reconciliation_message: boolean() | nil,
          group_1_balance: Decimal.t() | nil,
          group_2_balance: Decimal.t() | nil
        }

  @v2_only_fields [:group_1_balance, :group_2_balance]

  @template_v2 [
    {{"35B", nil}, :isin, :required, :isin},
    {{"67A", nil}, :balance_date, :required, :date},
    {{"60B", nil}, :balance, :optional, :signed_quantity},
    {{"79", "IPRT"}, :participant_id, :optional, {:max_an, 5}},
    {{"83C", nil}, :account_id, :optional_nullable, {:max_s, 8}},
    {{"79", "FLRM"}, :last_reconciliation_message, :optional, :flag},
    {{"79", "VG1B"}, :group_1_balance, :optional, :signed_quantity},
    {{"79", "VG2B"}, :group_2_balance, :optional, :signed_quantity}
  ]

  @template_v1 Enum.reject(@template_v2, fn {_key, attr, _presence, _type} ->
                 attr in @v2_only_fields
               end)

  @doc """
  Parses an `MRAQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "MRAQ",
             versions: [1, 2],
             direction: :request,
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
          sub_message_type: "MRAQ",
          version: 1,
          item_response_number: nil,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v1(header, bin, line)
  end

  def parse_bin(
        %CrestHeader{
          sub_message_type: "MRAQ",
          version: 2,
          item_response_number: nil,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v2(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
