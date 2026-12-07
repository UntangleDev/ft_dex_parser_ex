defmodule FtDexParser.Messages.BEBP do
  @moduledoc """
  Parser and struct for `BEBP` (version `001`) — Escrow Account Balance Response
  (Template `CT0003`, Chapter 17.2.8 of FTDex V29.0).

  Returned by CREST in response to `BEBQ` with the amounts placed in escrow
  under the escrow agent's control by each participant.

  `data_participant_id` (`:79:/HDPI/`, paired with `:79:/HFPI/`) is optional in
  the CREST Header. Both `escrow_account_id` (`:79:/UEWA/`) and `account_id`
  (`:83C:`) are marked `Y/N`: the tag is mandatory, an empty value decodes to
  `nil`, and all-space CREST account IDs are preserved verbatim.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [
    :header,
    :balance_date,
    :escrow_agent_id,
    :participant_id,
    :isin,
    :balance
  ]
  defstruct [
    :header,
    :balance_date,
    :escrow_account_id,
    :escrow_agent_id,
    :participant_id,
    :account_id,
    :isin,
    :balance
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          balance_date: Date.t(),
          escrow_account_id: String.t() | nil,
          escrow_agent_id: String.t(),
          participant_id: String.t(),
          account_id: String.t() | nil,
          isin: String.t(),
          balance: Decimal.t()
        }

  @template [
    {{"67A", nil}, :balance_date, :required, :date},
    {{"79", "UEWA"}, :escrow_account_id, :required_nullable, {:max_s, 8}},
    {{"79", "IEWG"}, :escrow_agent_id, :required, {:max_an, 5}},
    {{"79", "IPRT"}, :participant_id, :required, {:max_an, 5}},
    {{"83C", nil}, :account_id, :required_nullable, {:max_s, 8}},
    {{"35B", nil}, :isin, :required, :isin},
    {{"60B", nil}, :balance, :required, :signed_quantity}
  ]

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `BEBP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "BEBP",
             versions: [1],
             direction: :response,
             participant_id: :optional,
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
          sub_message_type: "BEBP",
          version: 1,
          item_response_number: rsq
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
