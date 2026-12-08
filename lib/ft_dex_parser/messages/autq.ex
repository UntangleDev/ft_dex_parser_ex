defmodule FtDexParser.Messages.AUTQ do
  @moduledoc """
  Parser and struct for `AUTQ` (versions `001` and `002`) — Unmatched Transaction Request
  (Template `CT0039`, Chapter 18.4.6 / 18.4.8 of FTDex V29.0).

  Initiates `AUTP` (`001` or `002`) responses listing unmatched open transactions. Both versions share the same wire template; version `002` includes complex deliveries.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [:header]
  defstruct [:header, :unattributable_cash, :counterparty_id, :intended_settlement_date, :isin]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          unattributable_cash: boolean() | nil,
          counterparty_id: String.t() | nil,
          intended_settlement_date: Date.t() | nil,
          isin: String.t() | nil
        }

  @template [
    {{"79", "FUAC"}, :unattributable_cash, :optional, :flag},
    {{"79", "ICOP"}, :counterparty_id, :optional, {:max_an, 5}},
    {{"79", "EISD"}, :intended_settlement_date, :optional, :date},
    {{"35B", nil}, :isin, :optional, :isin}
  ]

  @doc false
  def __template__(version) when version in [1, 2], do: @template

  @doc """
  Parses an `AUTQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "AUTQ",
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
          sub_message_type: "AUTQ",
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
