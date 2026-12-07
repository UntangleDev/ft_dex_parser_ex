defmodule FtDexParser.Messages.AUBQ do
  @moduledoc """
  Parser and struct for `AUBQ` (version `001`) — Registrar Control Batch
  Retrieve Request (Template `CT0221`, Chapter 21.5.1 of FTDex V29.0).

  Sent to CREST by a registrar to initiate `AUBP` responses for `REG` control
  batches. Both body fields are optional; omitting `intended_settlement_date`
  defaults to today's date in CREST.

  Note: `reg_batch_status` (`:79:/CRBS/`) validates against the full Annex
  A2.1358 code table (`reg_batch_statuses/0`). Per Section 21.5.1.2(c), CREST
  only permits `"A"` (Reconciled), `"B"` (Failed to Reconcile), and `"C"`
  (Incomplete) as selection criteria on retrieval requests.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0221

  @enforce_keys [:header]
  defstruct [:header, :intended_settlement_date, :reg_batch_status]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          intended_settlement_date: Date.t() | nil,
          reg_batch_status: String.t() | nil
        }

  @template [
    {{"79", "EISD"}, :intended_settlement_date, :optional, :date},
    {{"79", "CRBS"}, :reg_batch_status, :optional,
     {:enum, {:fixed_a, 1}, CT0221.reg_batch_statuses()}}
  ]

  defdelegate reg_batch_statuses(), to: CT0221

  @doc """
  Parses an `AUBQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "AUBQ",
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
          sub_message_type: "AUBQ",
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
