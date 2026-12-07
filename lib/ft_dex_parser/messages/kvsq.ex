defmodule FtDexParser.Messages.KVSQ do
  @moduledoc """
  Parser and struct for `KVSQ` (version `001`) — Voting Stock Balance Details
  Request (Template `CT0079`, Chapter 17.5.1 of FTDex V29.0).

  Sent by a voting service provider to initiate `KVSP` responses for securities
  with an active meeting announcement. Valid selection combinations (Section
  17.5.1.3) are enforced server-side by CREST; `account_id` (`:83C:`) is marked
  `O/P` (omitted or empty decodes to `nil`, all spaces preserved verbatim).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [:header]
  defstruct [
    :header,
    :participant_id,
    :account_id,
    :isin
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          participant_id: String.t() | nil,
          account_id: String.t() | nil,
          isin: String.t() | nil
        }

  @template [
    {{"79", "IPRT"}, :participant_id, :optional, {:max_an, 5}},
    {{"83C", nil}, :account_id, :optional_nullable, {:max_s, 8}},
    {{"35B", nil}, :isin, :optional, :isin}
  ]

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `KVSQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "KVSQ",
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
          sub_message_type: "KVSQ",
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
