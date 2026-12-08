defmodule FtDexParser.Messages.NVDP do
  @moduledoc """
  Parser and struct for `NVDP` (versions `002` and `003`) — DBV Stock Valuation Detail Response
  (Template `CT0047`, Chapter 11.3.7 / 11.3.9 of FTDex V29.0).

  Returned by CREST in response to `NVDQ` (`002` or `003`). Version `003` adds optional `mmi_issuer_id` (`:79:/IMII/`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.CT0031

  @enforce_keys [
    :header,
    :account_id,
    :currency_code,
    :dbv_class,
    :valuation_time,
    :available_stock_value,
    :isin,
    :available_balance,
    :security_bid_price
  ]
  defstruct [
    :header,
    :account_id,
    :currency_code,
    :dbv_class,
    :trade_system_of_origin,
    :counterparty_id,
    :valuation_time,
    :available_stock_value,
    :isin,
    :available_balance,
    :security_bid_price,
    :stock_line,
    :exclusion_reason,
    :mmi_issuer_id
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          account_id: String.t(),
          currency_code: String.t(),
          dbv_class: String.t(),
          trade_system_of_origin: String.t() | nil,
          counterparty_id: String.t() | nil,
          valuation_time: Time.t(),
          available_stock_value: Money.t(),
          isin: String.t(),
          available_balance: Decimal.t(),
          security_bid_price: Money.t(),
          stock_line: non_neg_integer() | nil,
          exclusion_reason: String.t() | nil,
          mmi_issuer_id: String.t() | nil
        }

  @template_v2 CT0031.build_template([
                 {:account_id, :required},
                 {:currency_code, :required},
                 {:dbv_class, :required},
                 {:trade_system_of_origin, :optional},
                 {:counterparty_id, :optional},
                 {:valuation_time, :required},
                 {:available_stock_value, :required},
                 {:isin, :required},
                 {:available_balance, :required},
                 {:security_bid_price, :required},
                 {:stock_line, :optional},
                 {:exclusion_reason, :optional}
               ])

  @template_v3 CT0031.build_template([
                 {:account_id, :required},
                 {:currency_code, :required},
                 {:dbv_class, :required},
                 {:mmi_issuer_id, :optional},
                 {:trade_system_of_origin, :optional},
                 {:counterparty_id, :optional},
                 {:valuation_time, :required},
                 {:available_stock_value, :required},
                 {:isin, :required},
                 {:available_balance, :required},
                 {:security_bid_price, :required},
                 {:stock_line, :optional},
                 {:exclusion_reason, :optional}
               ])

  @doc false
  def __template__(2), do: @template_v2
  def __template__(3), do: @template_v3

  @doc """
  Parses an `NVDP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "NVDP",
             versions: [2, 3],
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

  Compiler.defbody(:parse_body_v2, @template_v2)
  Compiler.defbody(:parse_body_v3, @template_v3)

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "NVDP",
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

  def parse_bin(
        %CrestHeader{
          sub_message_type: "NVDP",
          version: 3,
          item_response_number: rsq,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) and not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v3(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
