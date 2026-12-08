defmodule FtDexParser.Messages.BOCQ do
  @moduledoc """
  Parser and struct for `BOCQ` (version `001`) — Open Transaction Cash Balance Request
  (Template `CT0038`, Chapter 18.3.2 of FTDex V29.0).

  Initiates `BOCP` responses summarising matched and unmatched open cash balances (including unattributable cash). `account_id` (`:83C:`) is marked `O/P`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0001

  @enforce_keys [:header]
  defstruct [:header, :security_category_id, :account_id, :isin, :unattributable_cash]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          security_category_id: String.t() | nil,
          account_id: String.t() | nil,
          isin: String.t() | nil,
          unattributable_cash: boolean() | nil
        }

  @template [
    {{"79", "CSCI"}, :security_category_id, :optional,
     {:enum, {:max_an, 3}, CT0001.security_categories()}},
    {{"83C", nil}, :account_id, :optional_nullable, {:max_s, 8}},
    {{"35B", nil}, :isin, :optional, :isin},
    {{"79", "FUAC"}, :unattributable_cash, :optional, :flag}
  ]

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `BOCQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "BOCQ",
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
          sub_message_type: "BOCQ",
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
