defmodule FtDexParser.Messages.AESN do
  @moduledoc """
  Parser and struct for `AESN` (version `001`) — Escrow Account Adjustment Input Request (Template `CT0020`,
  Chapter 10.2.15 of FTDex V29.0).

  Requests moving stock between escrow accounts or changing an election; requires receiving agent `AEAN`/`AEAD` response.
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
    :stock_movements,
    :corporate_action_number
  ]
  defstruct [
    :header,
    :transaction_reference,
    :intended_settlement_date,
    :participant_note,
    :priority,
    :corporate_action_number,
    participants: [],
    stock_movements: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_reference: String.t(),
          intended_settlement_date: Date.t(),
          participant_note: String.t() | nil,
          priority: non_neg_integer() | nil,
          participants: [Participant.t()],
          stock_movements: [StockMovement.t()],
          corporate_action_number: non_neg_integer()
        }

  @template CT0020.build_template([
              {:transaction_reference, :required},
              {:intended_settlement_date, :required},
              {:participant_note, :optional},
              {:priority, :optional},
              {:block, :participants, 1,
               [
                 {:participant_id, :required},
                 {:shared_note, :optional},
                 {:account_id, :required_nullable}
               ]},
              {:block, :stock_movements, 1,
               [
                 {:other_debit_party_id, :required},
                 {:other_debit_account_id, :required},
                 {:other_credit_party_id, :optional},
                 {:other_credit_account_id, :optional_nullable},
                 {:isin, :required},
                 {:quantity, :required}
               ]},
              {:corporate_action_number, :required}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses an `AESN` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "AESN",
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
          sub_message_type: "AESN",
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
