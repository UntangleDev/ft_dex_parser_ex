defmodule FtDexParser.Messages.ARCN do
  @moduledoc """
  Parser and struct for `ARCN` (version `002`) — Reconstitution Input (Template `CT0020`,
  Chapter 10.2.13 of FTDex V29.0).

  Requests reconstitution of holdings of stripped coupon and principal securities into the underlying strippable security.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0020
  alias FtDexParser.Messages.CT0020.{Participant, StockMovement}

  @enforce_keys [
    :header,
    :transaction_reference,
    :intended_settlement_date,
    :transaction_report_marker,
    :participants,
    :stock_movements
  ]
  defstruct [
    :header,
    :transaction_reference,
    :intended_settlement_date,
    :participant_note,
    :priority,
    :transaction_report_marker,
    participants: [],
    stock_movements: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_reference: String.t(),
          intended_settlement_date: Date.t(),
          participant_note: String.t() | nil,
          priority: non_neg_integer() | nil,
          transaction_report_marker: String.t(),
          participants: [Participant.t()],
          stock_movements: [StockMovement.t()]
        }

  @template CT0020.build_template([
              {:transaction_reference, :required},
              {:intended_settlement_date, :required},
              {:participant_note, :optional},
              {:priority, :optional},
              {:transaction_report_marker, :required},
              {:block, :participants, 1,
               [
                 {:participant_id, :optional},
                 {:account_id, :required_nullable},
                 {:buying_client_id_shared, :optional},
                 {:buying_client_id_hidden, :optional},
                 {:selling_client_id_shared, :optional},
                 {:selling_client_id_hidden, :optional}
               ]},
              {:block, :stock_movements, 1,
               [
                 {:isin, :required},
                 {:quantity, :required}
               ]}
            ])

  @doc false
  def __template__(2), do: @template

  @doc """
  Parses an `ARCN` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ARCN",
             versions: [2],
             direction: :request,
             participant_id: :required,
             line: fallback_line
           ),
         {:ok, attrs} <-
           Template.parse(body_fields, @template,
             item_number: header.item_number,
             fallback_line: fallback_line
           ) do
      {:ok,
       struct!(
         __MODULE__,
         Map.put(attrs, :header, header) |> CT0020.cast_blocks([:participants, :stock_movements])
       )}
    end
  end

  Compiler.defbody(:parse_body, @template,
    blocks: %{
      participants: {:struct, Participant},
      stock_movements: {:struct, StockMovement}
    }
  )

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "ARCN",
          version: 2,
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
