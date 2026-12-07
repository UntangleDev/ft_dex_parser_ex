defmodule FtDexParser.Messages.DSPQ do
  @moduledoc """
  Parser and struct for `DSPQ` (versions `001` and `002`) — Stock Posting
  Request (Template `CT0005`, Chapter 17.3.1 / 17.3.3 of FTDex V29.0).

  Initiates `DSPP` responses of the matching version (`001` or `002`) for
  settled stock postings across a participant's member accounts. Both versions
  share the same request template; omitting all body fields requests all stock
  postings for the current date up to the time of enquiry.

  `account_id` (`:83C:`) is marked `O/P` with format `8S`: the tag may be
  omitted (`nil`), present without data (`nil`), or contain all spaces (CREST
  undesignated account, Annex A2.4), which is preserved verbatim. Valid
  selection combinations (Section 17.3.1.3 / 17.3.3.3) are enforced server-side
  by CREST.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [:header]
  defstruct [
    :header,
    :value_date,
    :account_id,
    :isin
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          value_date: Date.t() | nil,
          account_id: String.t() | nil,
          isin: String.t() | nil
        }

  @template [
    {{"79", "EVAL"}, :value_date, :optional, :date},
    {{"83C", nil}, :account_id, :optional_nullable, {:max_s, 8}},
    {{"35B", nil}, :isin, :optional, :isin}
  ]

  @doc false
  def __template__(version) when version in [1, 2], do: @template

  @doc """
  Parses a `DSPQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "DSPQ",
             versions: [1, 2],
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
          sub_message_type: "DSPQ",
          version: version,
          item_response_number: nil,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when version in [1, 2] and not is_nil(fpi) and not is_nil(dpi) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
