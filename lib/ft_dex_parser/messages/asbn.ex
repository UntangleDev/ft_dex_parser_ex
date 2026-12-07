defmodule FtDexParser.Messages.ASBN do
  @moduledoc """
  Parser and struct for `ASBN` (version `001`) — Collateral Management Manual Substitution Input Request (Template `CT0020`,
  Chapter 10.2.17 of FTDex V29.0).

  Allows members to amend securities within an existing repo transaction after settlement.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0020
  alias FtDexParser.Messages.CT0020.{Participant, StockMovement}

  @enforce_keys [
    :header,
    :transaction_reference,
    :intended_settlement_date,
    :participants,
    :stock_movements
  ]
  defstruct [
    :header,
    :transaction_reference,
    :intended_settlement_date,
    :shared_reference,
    :participant_note,
    :priority,
    :origin_transaction_id,
    :origin_transaction_reference,
    participants: [],
    stock_movements: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_reference: String.t(),
          intended_settlement_date: Date.t(),
          shared_reference: String.t() | nil,
          participant_note: String.t() | nil,
          priority: non_neg_integer() | nil,
          origin_transaction_id: String.t() | nil,
          origin_transaction_reference: String.t() | nil,
          participants: [Participant.t()],
          stock_movements: [StockMovement.t()]
        }

  @template CT0020.build_template([
              {:transaction_reference, :required},
              {:intended_settlement_date, :required},
              {:shared_reference, :optional},
              {:participant_note, :optional},
              {:priority, :optional},
              {:origin_transaction_id, :optional},
              {:origin_transaction_reference, :optional},
              {:block, :participants, 1,
               [
                 {:participant_id, :required},
                 {:shared_note, :optional},
                 {:account_id, :optional_nullable},
                 {:nationality_declaration, :optional}
               ]},
              {:block, :stock_movements, 1,
               [
                 {:debit_party_stock_id, :optional_nullable},
                 {:credit_party_stock_id, :optional_nullable},
                 {:isin, :required},
                 {:quantity, :optional}
               ]}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses an `ASBN` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ASBN",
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
          sub_message_type: "ASBN",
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
