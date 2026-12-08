defmodule FtDexParser.Messages.NTTP do
  @moduledoc """
  Parser and struct for `NTTP` (version `001`) — Term DBV Transaction Retrieve Response
  (Template `CT0215`, Chapter 11.4.8 of FTDex V29.0).

  Returned by CREST in response to `NTTQ` with details of a Term DBV component/return transaction.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0031

  @enforce_keys [
    :header,
    :origin_transaction_id,
    :origin_transaction_reference,
    :transaction_id,
    :intended_settlement_date,
    :transaction_status,
    :transaction_type
  ]
  defstruct [
    :header,
    :origin_transaction_id,
    :origin_transaction_reference,
    :transaction_id,
    :transaction_reference,
    :intended_settlement_date,
    :transaction_status,
    :transaction_type
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          origin_transaction_id: String.t(),
          origin_transaction_reference: String.t(),
          transaction_id: String.t(),
          transaction_reference: String.t() | nil,
          intended_settlement_date: Date.t(),
          transaction_status: String.t(),
          transaction_type: String.t()
        }

  @template CT0031.build_template([
              {:origin_transaction_id, :required},
              {:origin_transaction_reference, :required},
              {:transaction_id, :required},
              {:transaction_reference, :optional},
              {:intended_settlement_date, :required},
              {:transaction_status, :required},
              {:transaction_type, :required}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses an `NTTP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "NTTP",
             versions: [1],
             direction: :response,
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
          sub_message_type: "NTTP",
          version: 1,
          item_response_number: rsq,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) and not is_nil(fpi) and not is_nil(dpi) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
