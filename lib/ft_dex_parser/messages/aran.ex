defmodule FtDexParser.Messages.ARAN do
  @moduledoc """
  Parser and struct for `ARAN` (versions `001` and `002`) — Registrars Adjustment Input (Template `CT0020`,
  Chapter 10.2.5 of FTDex V29.0).

  Allows a registrar to instruct CREST to adjust the stock balance on a member account. Version `002` adds the optional `reg_batch_id` (`:79:/IRBI/`) field for Registrar Control Total batch processing.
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
    :participant_note,
    :priority,
    :reg_batch_id,
    :corporate_action_number,
    :corporate_action_isin,
    participants: [],
    stock_movements: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_reference: String.t(),
          intended_settlement_date: Date.t(),
          participant_note: String.t() | nil,
          priority: non_neg_integer() | nil,
          reg_batch_id: String.t() | nil,
          participants: [Participant.t()],
          stock_movements: [StockMovement.t()],
          corporate_action_number: non_neg_integer() | nil,
          corporate_action_isin: String.t() | nil
        }

  @template_v2 CT0020.build_template([
                 {:transaction_reference, :required},
                 {:intended_settlement_date, :required},
                 {:participant_note, :optional},
                 {:priority, :optional},
                 {:reg_batch_id, :optional},
                 {:block, :participants, 1,
                  [
                    {:participant_id, :required},
                    {:shared_note, :optional},
                    {:account_id, :required_nullable}
                  ]},
                 {:block, :stock_movements, 1,
                  [
                    {:debit_party_stock_id, :optional_nullable},
                    {:credit_party_stock_id, :optional_nullable},
                    {:isin, :required},
                    {:quantity, :required}
                  ]},
                 {:corporate_action_number, :optional},
                 {:corporate_action_isin, :optional}
               ])

  @template_v1 CT0020.build_template([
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
                    {:debit_party_stock_id, :optional_nullable},
                    {:credit_party_stock_id, :optional_nullable},
                    {:isin, :required},
                    {:quantity, :required}
                  ]},
                 {:corporate_action_number, :optional},
                 {:corporate_action_isin, :optional}
               ])

  @doc false
  def __template__(1), do: @template_v1
  def __template__(2), do: @template_v2

  @doc """
  Parses an `ARAN` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ARAN",
             versions: [1, 2],
             direction: :request,
             participant_id: :required,
             line: fallback_line
           ),
         template = if(header.version == 1, do: @template_v1, else: @template_v2),
         {:ok, attrs} <-
           Template.parse(body_fields, template,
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

  Compiler.defbody(:parse_body_v1, @template_v1,
    blocks: %{
      participants: {:struct, Participant},
      stock_movements: {:struct, StockMovement}
    }
  )

  Compiler.defbody(:parse_body_v2, @template_v2,
    blocks: %{
      participants: {:struct, Participant},
      stock_movements: {:struct, StockMovement}
    }
  )

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "ARAN",
          version: 1,
          item_response_number: nil,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v1(header, bin, line)
  end

  def parse_bin(
        %CrestHeader{
          sub_message_type: "ARAN",
          version: 2,
          item_response_number: nil,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v2(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
