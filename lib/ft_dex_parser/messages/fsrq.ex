defmodule FtDexParser.Messages.FSRQ do
  @moduledoc """
  Parser and struct for `FSRQ` (version `001`) — Security Reconciliation Request
  (Template `CT0226`, Chapter 21.7.1 of FTDex V29.0).

  Sent to CREST by a security's registrar to initiate a Security Reconciliation
  Response (`FSRP`) for a specific security and date. Note that
  `selection_date` (`:79:/ESEL/`) precedes `isin` (`:35B:`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [:header, :selection_date, :isin]
  defstruct [:header, :selection_date, :isin]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          selection_date: Date.t(),
          isin: String.t()
        }

  @template [
    {{"79", "ESEL"}, :selection_date, :required, :date},
    {{"35B", nil}, :isin, :required, :isin}
  ]

  @doc """
  Parses an `FSRQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "FSRQ",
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
          sub_message_type: "FSRQ",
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
