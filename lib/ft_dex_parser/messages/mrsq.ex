defmodule FtDexParser.Messages.MRSQ do
  @moduledoc """
  Parser and struct for `MRSQ` (version `001`) — Register Reconciliation
  Security (Template `CT0021`, Chapter 21.3.1 of FTDex V29.0).

  Sent to CREST by a registrar for daily reconciliation of the total register
  balance of a security as at `balance_date`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [:header, :isin, :balance_date, :balance]
  defstruct [:header, :isin, :balance_date, :balance]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          isin: String.t(),
          balance_date: Date.t(),
          balance: Decimal.t()
        }

  @template [
    {{"35B", nil}, :isin, :required, :isin},
    {{"67A", nil}, :balance_date, :required, :date},
    {{"60B", nil}, :balance, :required, :signed_quantity}
  ]

  @doc """
  Parses an `MRSQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "MRSQ",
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
          sub_message_type: "MRSQ",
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
