defmodule FtDexParser.Messages.BSBQ do
  @moduledoc """
  Parser and struct for `BSBQ` (versions `003`, `004`, and `005`) — Stock
  Account Balance Request (Template `CT0003`, Chapter 17.2.1 / 17.2.3 / 17.2.5
  of FTDex V29.0).

  Initiates `BSBP` responses of the matching version (`003`, `004`, or `005`)
  containing current or historic stock account balances. All three versions
  share the same request template; omitting all body fields retrieves all
  current-date balances across all participants of the user.

  `data_participant_id` (`:79:/HDPI/`, paired with `:79:/HFPI/`) is optional in
  the CREST Header (regulators must supply both, per Sections 17.2.1.3 /
  17.2.3.3 / 17.2.5.3). Selection-criteria combinations are enforced server-side
  by CREST and documented without rejecting wire decoding.

  `account_id` (`:83C:`), `start_account_id` (`:79:/IBAC/`), and
  `end_account_id` (`:79:/IEAC/`) are marked `O/P` with format `8S`: each tag
  may be omitted (`nil`), present without data (`nil`), or contain all spaces
  (CREST undesignated account, Annex A2.4), which is preserved verbatim.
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
  def __template__(version) when version in [3, 4, 5], do: @template

  @doc """
  Parses a `BSBQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "BSBQ",
             versions: [3, 4, 5],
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
          sub_message_type: "BSBQ",
          version: version,
          item_response_number: nil
        } = header,
        bin,
        line
      )
      when version in [3, 4, 5] do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
