defmodule FtDexParser.Messages.ABTQ do
  @moduledoc """
  Parser and struct for `ABTQ` (version `001`) — Registrar Batch Transaction
  Retrieve Request (Template `CT0222`, Chapter 21.6.1 of FTDex V29.0).

  Sent to CREST by a registrar to initiate `ABTP` responses for `REG`
  transactions in a control batch. Per Section 21.6.1.2, CREST accepts one of
  four selection combinations (not enforced by the wire parser):

    * `reg_batch_id`, `isin`, and `intended_settlement_date`
    * `transaction_id`
    * `transaction_reference`
    * `transaction_id` and `transaction_reference`
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [:header]
  defstruct [
    :header,
    :reg_batch_id,
    :isin,
    :intended_settlement_date,
    :transaction_id,
    :transaction_reference
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          reg_batch_id: String.t() | nil,
          isin: String.t() | nil,
          intended_settlement_date: Date.t() | nil,
          transaction_id: String.t() | nil,
          transaction_reference: String.t() | nil
        }

  @template [
    {{"79", "IRBI"}, :reg_batch_id, :optional, {:max_an, 20}},
    {{"35B", nil}, :isin, :optional, :isin},
    {{"79", "EISD"}, :intended_settlement_date, :optional, :date},
    {{"79", "ITXN"}, :transaction_id, :optional, {:max_an, 16}},
    {{"20", nil}, :transaction_reference, :optional, {:max_Q, 16}}
  ]

  @doc """
  Parses an `ABTQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ABTQ",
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
          sub_message_type: "ABTQ",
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
