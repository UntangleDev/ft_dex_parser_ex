defmodule FtDexParser.Messages.NVTP do
  @moduledoc """
  Parser and struct for `NVTP` (versions `003` and `004`) — DBV Stock Valuation Total Response
  (Template `CT0047`, Chapter 11.3.3 / 11.3.5 of FTDex V29.0).

  Returned by CREST in response to `NVTQ` (`003` or `004`). Version `004` adds mandatory `apply_boe_haircut` (`:79:/FABH/`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.CT0031

  @enforce_keys [
    :header,
    :account_id,
    :currency_code,
    :dbv_class,
    :dbv_margin,
    :valuation_time,
    :return_date,
    :total_stock_value,
    :concentrated_stock_value,
    :unconcentrated_stock_value
  ]
  defstruct [
    :header,
    :account_id,
    :currency_code,
    :dbv_class,
    :mmi_issuer_id,
    :trade_system_of_origin,
    :counterparty_id,
    :dbv_margin,
    :valuation_time,
    :return_date,
    :total_stock_value,
    :concentrated_stock_value,
    :unconcentrated_stock_value,
    :apply_boe_haircut
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          account_id: String.t(),
          currency_code: String.t(),
          dbv_class: String.t(),
          mmi_issuer_id: String.t() | nil,
          trade_system_of_origin: String.t() | nil,
          counterparty_id: String.t() | nil,
          dbv_margin: Decimal.t(),
          valuation_time: Time.t(),
          return_date: Date.t(),
          total_stock_value: Money.t(),
          concentrated_stock_value: Money.t(),
          unconcentrated_stock_value: Money.t(),
          apply_boe_haircut: boolean() | nil
        }

  @template_v3 CT0031.build_template([
                 {:account_id, :required},
                 {:currency_code, :required},
                 {:dbv_class, :required},
                 {:mmi_issuer_id, :optional},
                 {:trade_system_of_origin, :optional},
                 {:counterparty_id, :optional},
                 {:dbv_margin, :required},
                 {:valuation_time, :required},
                 {:return_date, :required},
                 {:total_stock_value, :required},
                 {:concentrated_stock_value, :required},
                 {:unconcentrated_stock_value, :required}
               ])

  @template_v4 CT0031.build_template([
                 {:account_id, :required},
                 {:currency_code, :required},
                 {:dbv_class, :required},
                 {:mmi_issuer_id, :optional},
                 {:trade_system_of_origin, :optional},
                 {:counterparty_id, :optional},
                 {:dbv_margin, :required},
                 {:apply_boe_haircut, :required},
                 {:valuation_time, :required},
                 {:return_date, :required},
                 {:total_stock_value, :required},
                 {:concentrated_stock_value, :required},
                 {:unconcentrated_stock_value, :required}
               ])

  @doc false
  def __template__(3), do: @template_v3
  def __template__(4), do: @template_v4

  @doc """
  Parses an `NVTP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "NVTP",
             versions: [3, 4],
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

  Compiler.defbody(:parse_body_v3, @template_v3)
  Compiler.defbody(:parse_body_v4, @template_v4)

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "NVTP",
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

  def parse_bin(
        %CrestHeader{
          sub_message_type: "NVTP",
          version: 4,
          item_response_number: rsq,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) and not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v4(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
