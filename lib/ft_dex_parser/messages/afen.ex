defmodule FtDexParser.Messages.AFEN do
  @moduledoc """
  Parser and struct for `AFEN` (version `001`) — Transfer From Escrow Input (Template `CT0020`,
  Chapter 10.2.9 of FTDex V29.0).

  Used by escrow agents to transfer stock out of an escrow holding account.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.CT0020
  alias FtDexParser.Messages.CT0020.{Participant, StockMovement}

  @enforce_keys [:header, :transaction_reference, :participants, :stock_movements]
  defstruct [
    :header,
    :transaction_reference,
    :trade_system_of_origin,
    :agent_indicator,
    :participant_note,
    :transaction_stamp_status,
    :stampable_consideration,
    :priority,
    participants: [],
    stock_movements: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_reference: String.t(),
          trade_system_of_origin: String.t() | nil,
          agent_indicator: String.t() | nil,
          participant_note: String.t() | nil,
          transaction_stamp_status: String.t() | nil,
          stampable_consideration: Money.t() | nil,
          priority: non_neg_integer() | nil,
          participants: [Participant.t()],
          stock_movements: [StockMovement.t()]
        }

  @template CT0020.build_template([
              {:transaction_reference, :required},
              {:trade_system_of_origin, :optional},
              {:agent_indicator, :optional},
              {:participant_note, :optional},
              {:transaction_stamp_status, :optional},
              {:stampable_consideration, :optional},
              {:priority, :optional},
              {:block, :participants, 1,
               [
                 {:participant_id, :required},
                 {:shared_note, :optional},
                 {:account_id, :required_nullable},
                 {:nationality_declaration, :optional}
               ]},
              {:block, :stock_movements, 1,
               [
                 {:credit_party_stock_id, :required},
                 {:isin, :required},
                 {:quantity, :optional},
                 {:trade_price, :optional}
               ]}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses an `AFEN` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "AFEN",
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
          sub_message_type: "AFEN",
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
