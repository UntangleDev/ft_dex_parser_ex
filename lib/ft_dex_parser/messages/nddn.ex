defmodule FtDexParser.Messages.NDDN do
  @moduledoc """
  Parser and struct for `NDDN` (version `007`) — DBV Input
  (Template `CT0031`, Chapter 11.2.1 of FTDex V29.0).

  Inputs an overnight, open term, or term DBV instruction with `participants` (`1+` `%FtDexParser.Messages.CT0031.Participant{}`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.CT0031
  alias FtDexParser.Messages.CT0031.Participant

  @enforce_keys [
    :header,
    :dbv_reference,
    :dbv_class,
    :dbv_concentration_limit,
    :dbv_value_sought,
    :transaction_report_marker,
    :place_of_trade_mic,
    :participants
  ]
  defstruct [
    :header,
    :dbv_reference,
    :trade_system_of_origin,
    :dbv_class,
    :mmi_issuer_id,
    :dbv_concentration_limit,
    :dbv_margin,
    :dbv_value_sought,
    :payment_type,
    :consideration,
    :dbv_interest_rate,
    :interest_credit_party,
    :return_date,
    :mark_to_market,
    :apply_boe_haircut,
    :participant_note,
    :priority,
    :dealing_capacity,
    :transaction_report_marker,
    :sundry_transaction_information,
    :place_of_trade_mic,
    participants: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          dbv_reference: String.t(),
          trade_system_of_origin: String.t() | nil,
          dbv_class: String.t(),
          mmi_issuer_id: String.t() | nil,
          dbv_concentration_limit: boolean(),
          dbv_margin: Decimal.t() | nil,
          dbv_value_sought: Money.t(),
          payment_type: String.t() | nil,
          consideration: Money.t() | nil,
          dbv_interest_rate: Decimal.t() | nil,
          interest_credit_party: String.t() | nil,
          return_date: Date.t() | nil,
          mark_to_market: boolean() | nil,
          apply_boe_haircut: boolean() | nil,
          participant_note: String.t() | nil,
          priority: non_neg_integer() | nil,
          dealing_capacity: String.t() | nil,
          transaction_report_marker: String.t(),
          sundry_transaction_information: String.t() | nil,
          place_of_trade_mic: String.t(),
          participants: [Participant.t()]
        }

  @template CT0031.build_template([
              {:dbv_reference, :required},
              {:trade_system_of_origin, :optional},
              {:dbv_class, :required},
              {:mmi_issuer_id, :optional},
              {:dbv_concentration_limit, :required},
              {:dbv_margin, :optional},
              {:dbv_value_sought, :required},
              {:payment_type, :optional},
              {:consideration, :optional},
              {:dbv_interest_rate, :optional},
              {:interest_credit_party, :optional},
              {:return_date, :optional},
              {:mark_to_market, :optional},
              {:apply_boe_haircut, :optional},
              {:participant_note, :optional},
              {:priority, :optional},
              {:dealing_capacity, :optional},
              {:transaction_report_marker, :required},
              {:sundry_transaction_information, :optional},
              {:place_of_trade_mic, :required},
              {:block, :participants, 1,
               [
                 {:participant_id, :required},
                 {:account_id, :optional_nullable},
                 {:nationality_declaration, :optional},
                 {:shared_note, :optional},
                 {:giver_or_taker, :optional},
                 {:csdr_transaction_type, :optional}
               ]}
            ])

  @doc false
  def __template__(7), do: @template

  @doc """
  Parses an `NDDN` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "NDDN",
             versions: [7],
             direction: :request,
             participant_id: :required,
             line: fallback_line
           ),
         {:ok, attrs} <-
           Template.parse(body_fields, @template,
             item_number: header.item_number,
             fallback_line: fallback_line
           ) do
      {:ok, struct!(__MODULE__, attrs |> Map.put(:header, header) |> CT0031.cast_blocks())}
    end
  end

  Compiler.defbody(:parse_body, @template, blocks: %{participants: {:struct, Participant}})

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "NDDN",
          version: 7,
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
