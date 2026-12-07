defmodule FtDexParser.Messages.BCBP do
  @moduledoc """
  Parser and struct for `BCBP` (version `001`) — Cap Balance Response (Template
  `CT0003`, Chapter 17.2.12 of FTDex V29.0).

  Returned by CREST in response to `BCBQ` with current-date available stock
  balances linked to a cap administered by the specified payment bank.
  `account_id` (`:83C:`) is marked `Y/N`: the tag is mandatory, an empty value
  decodes to `nil`, and all-space CREST undesignated account IDs are preserved
  verbatim.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [
    :header,
    :participant_id,
    :isin,
    :balance,
    :bank_id,
    :cap_name
  ]
  defstruct [
    :header,
    :participant_id,
    :account_id,
    :isin,
    :balance,
    :bank_id,
    :cap_name
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          participant_id: String.t(),
          account_id: String.t() | nil,
          isin: String.t(),
          balance: Decimal.t(),
          bank_id: String.t(),
          cap_name: String.t()
        }

  @template [
    {{"79", "IPRT"}, :participant_id, :required, {:max_an, 5}},
    {{"83C", nil}, :account_id, :required_nullable, {:max_s, 8}},
    {{"35B", nil}, :isin, :required, :isin},
    {{"60B", nil}, :balance, :required, :signed_quantity},
    {{"79", "IBNK"}, :bank_id, :required, {:max_an, 5}},
    {{"79", "UCAP"}, :cap_name, :required, {:max_Y, 8}}
  ]

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `BCBP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "BCBP",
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
          sub_message_type: "BCBP",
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
