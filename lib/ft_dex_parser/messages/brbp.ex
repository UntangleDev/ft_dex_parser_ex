defmodule FtDexParser.Messages.BRBP do
  @moduledoc """
  Parser and struct for `BRBP` (version `001`) — Repo Balance Response (Template
  `CT0064`, Chapter 17.4.2 of FTDex V29.0).

  Returned by CREST in response to `BRBQ` with the balance of stock out on
  auto-collateralisation repo to the Bank of England and the corresponding
  `central_repo_value` (`:79:/VCRV/`, Type 2 amount) liquidity conferred.

  The `CT0064` table row labelled `REPO BALANCE` maps to `:79:/VRPB/` (Type 3
  signed quantity), renamed `REPO BALANCE SCR` in Annex A2.1385 (matching
  Sections 17.1.5–17.1.6).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}

  @enforce_keys [
    :header,
    :isin,
    :repo_balance,
    :central_repo_value
  ]
  defstruct [
    :header,
    :member_id,
    :isin,
    :boe_repo_member_id,
    :repo_balance,
    :central_repo_value
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          member_id: String.t() | nil,
          isin: String.t(),
          boe_repo_member_id: String.t() | nil,
          repo_balance: Decimal.t(),
          central_repo_value: Money.t()
        }

  @template [
    {{"79", "IMBI"}, :member_id, :optional, {:max_an, 5}},
    {{"35B", nil}, :isin, :required, :isin},
    {{"79", "IBRM"}, :boe_repo_member_id, :optional, {:max_an, 5}},
    {{"79", "VRPB"}, :repo_balance, :required, :signed_quantity},
    {{"79", "VCRV"}, :central_repo_value, :required, :unsigned_amount}
  ]

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `BRBP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "BRBP",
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
          sub_message_type: "BRBP",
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
