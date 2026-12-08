defmodule FtDexParser.Messages.NDDP do
  @moduledoc """
  Parser and struct for `NDDP` (version `007`) — DBV Details Response
  (Template `CT0031`, Chapter 11.2.5 of FTDex V29.0).

  Returned by CREST in response to `NDDQ` with full DBV instruction details and `participants` (`1+`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.CT0031
  alias FtDexParser.Messages.CT0031.Participant

  @enforce_keys [
    :header,
    :dbv_id,
    :intended_settlement_date,
    :dbv_class,
    :dbv_concentration_limit,
    :dbv_margin,
    :dbv_value_sought,
    :consideration,
    :apply_boe_haircut,
    :dbv_status,
    :status_changed_timestamp,
    :priority,
    :participants
  ]
  defstruct [
    :header,
    :dbv_id,
    :dbv_reference,
    :intended_settlement_date,
    :trade_system_of_origin,
    :dbv_class,
    :mmi_issuer_id,
    :dbv_concentration_limit,
    :dbv_margin,
    :dbv_value_sought,
    :dbv_settled_value,
    :payment_type,
    :consideration,
    :dbv_settled_consideration,
    :dbv_interest_rate,
    :interest_credit_party,
    :return_date,
    :mark_to_market,
    :apply_boe_haircut,
    :participant_note,
    :dbv_status,
    :status_changed_timestamp,
    :dbv_reason_code,
    :priority,
    :dealing_capacity,
    :transaction_report_marker,
    :sundry_transaction_information,
    :place_of_trade_mic,
    participants: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          dbv_id: String.t(),
          dbv_reference: String.t() | nil,
          intended_settlement_date: Date.t(),
          trade_system_of_origin: String.t() | nil,
          dbv_class: String.t(),
          mmi_issuer_id: String.t() | nil,
          dbv_concentration_limit: boolean(),
          dbv_margin: Decimal.t(),
          dbv_value_sought: Money.t(),
          dbv_settled_value: Money.t() | nil,
          payment_type: String.t() | nil,
          consideration: Money.t(),
          dbv_settled_consideration: Money.t() | nil,
          dbv_interest_rate: Decimal.t() | nil,
          interest_credit_party: String.t() | nil,
          return_date: Date.t() | nil,
          mark_to_market: boolean() | nil,
          apply_boe_haircut: boolean(),
          participant_note: String.t() | nil,
          dbv_status: String.t(),
          status_changed_timestamp: NaiveDateTime.t(),
          dbv_reason_code: String.t() | nil,
          priority: non_neg_integer(),
          dealing_capacity: String.t() | nil,
          transaction_report_marker: String.t() | nil,
          sundry_transaction_information: String.t() | nil,
          place_of_trade_mic: String.t() | nil,
          participants: [Participant.t()]
        }

  @template CT0031.build_template([
              {:dbv_id, :required},
              {:dbv_reference, :optional},
              {:intended_settlement_date, :required},
              {:trade_system_of_origin, :optional},
              {:dbv_class, :required},
              {:mmi_issuer_id, :optional},
              {:dbv_concentration_limit, :required},
              {:dbv_margin, :required},
              {:dbv_value_sought, :required},
              {:dbv_settled_value, :optional},
              {:payment_type, :optional},
              {:consideration, :required},
              {:dbv_settled_consideration, :optional},
              {:dbv_interest_rate, :optional},
              {:interest_credit_party, :optional},
              {:return_date, :optional},
              {:mark_to_market, :optional},
              {:apply_boe_haircut, :required},
              {:participant_note, :optional},
              {:dbv_status, :required},
              {:status_changed_timestamp, :required},
              {:dbv_reason_code, :optional},
              {:priority, :required},
              {:dealing_capacity, :optional},
              {:transaction_report_marker, :optional},
              {:sundry_transaction_information, :optional},
              {:place_of_trade_mic, :optional},
              {:block, :participants, 1,
               [
                 {:participant_id, :required},
                 {:account_id, :optional_nullable},
                 {:nationality_declaration, :optional},
                 {:shared_note, :optional},
                 {:giver_or_taker, :required},
                 {:dbv_party_status, :required},
                 {:csdr_transaction_type, :optional}
               ]}
            ])

  @doc false
  def __template__(7), do: @template

  @doc """
  Parses an `NDDP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "NDDP",
             versions: [7],
             direction: :response,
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
          sub_message_type: "NDDP",
          version: 7,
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
