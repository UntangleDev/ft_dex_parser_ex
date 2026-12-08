defmodule FtDexParser.Messages.AOTQ do
  @moduledoc """
  Parser and struct for `AOTQ` (version `001`) — Open Transaction Request
  (Template `CT0039`, Chapter 18.4.4 of FTDex V29.0).

  Initiates `AOTP` responses listing unsettled matched and unmatched transactions constituting open stock and cash positions. `account_id` (`:83C:`) is marked `O/P`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [:header]
  defstruct [:header, :account_id, :unattributable_cash, :isin]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          account_id: String.t() | nil,
          unattributable_cash: boolean() | nil,
          isin: String.t() | nil
        }

  @template [
    {{"83C", nil}, :account_id, :optional_nullable, {:max_s, 8}},
    {{"79", "FUAC"}, :unattributable_cash, :optional, :flag},
    {{"35B", nil}, :isin, :optional, :isin}
  ]

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses an `AOTQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "AOTQ",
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
          sub_message_type: "AOTQ",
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
