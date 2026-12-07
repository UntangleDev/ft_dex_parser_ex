defmodule FtDexParser.Messages.ATMQ do
  @moduledoc """
  Parser and struct for `ATMQ` (version `001`) — Tolerance Match Transaction
  Request (Template `CT0040`, Chapter 15.5.2 of FTDex V29.0).

  Enquires upon transactions matched within the central tolerance limit,
  initiating `ATMP` response messages. Per Section 15.5.2.3, optional selection
  criteria are `intended_settlement_date`, `counterparty_id`, or both.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [:header]
  defstruct [:header, :intended_settlement_date, :counterparty_id]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          intended_settlement_date: Date.t() | nil,
          counterparty_id: String.t() | nil
        }

  @template [
    {{"79", "EISD"}, :intended_settlement_date, :optional, :date},
    {{"79", "ICOP"}, :counterparty_id, :optional, {:max_an, 5}}
  ]

  @doc """
  Parses an `ATMQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ATMQ",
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
          sub_message_type: "ATMQ",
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
