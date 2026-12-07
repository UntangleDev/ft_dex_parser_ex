defmodule FtDexParser.Messages.BFGQ do
  @moduledoc """
  Parser and struct for `BFGQ` (version `001`) — Funds Group 1 and 2 Balance
  Request (Template `CT0216`, Chapter 17.6.1 of FTDex V29.0).

  Initiates `BFGP` responses containing current or historic Funds Group 1 and
  Group 2 unit balances across member accounts. `data_participant_id`
  (`:79:/HDPI/`, paired with `:79:/HFPI/`) is optional in the CREST Header.

  `account_id` (`:83C:`), `start_account_id` (`:79:/IBAC/`), and
  `end_account_id` (`:79:/IEAC/`) are marked `O/P` with format `8S`: each tag
  may be omitted (`nil`), present without data (`nil`), or contain all spaces
  (CREST undesignated account, Annex A2.4), which is preserved verbatim.
  Selection-criteria combinations (Section 17.6.1.3) are enforced server-side
  by CREST.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [:header]
  defstruct [
    :header,
    :balance_date,
    :participant_id,
    :account_id,
    :start_account_id,
    :end_account_id
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          balance_date: Date.t() | nil,
          participant_id: String.t() | nil,
          account_id: String.t() | nil,
          start_account_id: String.t() | nil,
          end_account_id: String.t() | nil
        }

  @template [
    {{"67A", nil}, :balance_date, :optional, :date},
    {{"79", "IPRT"}, :participant_id, :optional, {:max_an, 5}},
    {{"83C", nil}, :account_id, :optional_nullable, {:max_s, 8}},
    {{"79", "IBAC"}, :start_account_id, :optional_nullable, {:max_s, 8}},
    {{"79", "IEAC"}, :end_account_id, :optional_nullable, {:max_s, 8}}
  ]

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `BFGQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "BFGQ",
             versions: [1],
             direction: :request,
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
          sub_message_type: "BFGQ",
          version: 1,
          item_response_number: nil
        } = header,
        bin,
        line
      ) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
