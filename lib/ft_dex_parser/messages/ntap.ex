defmodule FtDexParser.Messages.NTAP do
  @moduledoc """
  Parser and struct for `NTAP` (versions `001` and `002`) — Term DBV Adjustment Retrieve Response
  (Template `CT0215`, Chapter 11.4.6 of FTDex V29.0).

  Returned by CREST in response to `NTAQ` (`001` or `002`). Version `002` adds mandatory `priority` (`:26E:`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.CT0031

  @enforce_keys [
    :header,
    :origin_transaction_id,
    :origin_transaction_reference,
    :current_market_value,
    :base_value_sought,
    :last_equivalent_value_sought,
    :base_consideration,
    :transaction_id,
    :transaction_reference,
    :intended_settlement_date,
    :dbv_party_status,
    :dbv_status,
    :next_base_value_sought,
    :next_consideration
  ]
  defstruct [
    :header,
    :origin_transaction_id,
    :origin_transaction_reference,
    :current_market_value,
    :base_value_sought,
    :last_equivalent_value_sought,
    :base_consideration,
    :transaction_id,
    :transaction_reference,
    :intended_settlement_date,
    :dbv_party_status,
    :dbv_status,
    :dbv_reason_code,
    :next_base_value_sought,
    :next_consideration,
    :priority
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          origin_transaction_id: String.t(),
          origin_transaction_reference: String.t(),
          current_market_value: Money.t(),
          base_value_sought: Money.t(),
          last_equivalent_value_sought: Money.t(),
          base_consideration: Money.t(),
          transaction_id: String.t(),
          transaction_reference: String.t(),
          intended_settlement_date: Date.t(),
          dbv_party_status: String.t(),
          dbv_status: String.t(),
          dbv_reason_code: String.t() | nil,
          next_base_value_sought: Money.t(),
          next_consideration: Money.t(),
          priority: non_neg_integer() | nil
        }

  @template_v1 CT0031.build_template([
                 {:origin_transaction_id, :required},
                 {:origin_transaction_reference, :required},
                 {:current_market_value, :required},
                 {:base_value_sought, :required},
                 {:last_equivalent_value_sought, :required},
                 {:base_consideration, :required},
                 {:transaction_id, :required},
                 {:transaction_reference, :required},
                 {:intended_settlement_date, :required},
                 {:dbv_party_status, :required},
                 {:dbv_status, :required},
                 {:dbv_reason_code, :optional},
                 {:next_base_value_sought, :required},
                 {:next_consideration, :required}
               ])

  @template_v2 CT0031.build_template([
                 {:origin_transaction_id, :required},
                 {:origin_transaction_reference, :required},
                 {:current_market_value, :required},
                 {:base_value_sought, :required},
                 {:last_equivalent_value_sought, :required},
                 {:base_consideration, :required},
                 {:transaction_id, :required},
                 {:transaction_reference, :required},
                 {:intended_settlement_date, :required},
                 {:dbv_party_status, :required},
                 {:dbv_status, :required},
                 {:dbv_reason_code, :optional},
                 {:next_base_value_sought, :required},
                 {:next_consideration, :required},
                 {:priority, :required}
               ])

  @doc false
  def __template__(1), do: @template_v1
  def __template__(2), do: @template_v2

  @doc """
  Parses an `NTAP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "NTAP",
             versions: [1, 2],
             direction: :response,
             participant_id: :required,
             line: fallback_line
           ),
         template = __template__(header.version),
         {:ok, attrs} <-
           Template.parse(body_fields, template,
             item_number: header.item_number,
             fallback_line: fallback_line
           ) do
      {:ok, struct!(__MODULE__, Map.put(attrs, :header, header))}
    end
  end

  Compiler.defbody(:parse_body_v1, @template_v1)
  Compiler.defbody(:parse_body_v2, @template_v2)

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "NTAP",
          version: 1,
          item_response_number: rsq,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) and not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v1(header, bin, line)
  end

  def parse_bin(
        %CrestHeader{
          sub_message_type: "NTAP",
          version: 2,
          item_response_number: rsq,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) and not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v2(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
