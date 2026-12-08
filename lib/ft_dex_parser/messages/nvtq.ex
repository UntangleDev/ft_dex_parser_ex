defmodule FtDexParser.Messages.NVTQ do
  @moduledoc """
  Parser and struct for `NVTQ` (versions `003` and `004`) — DBV Stock Valuation Total Request
  (Template `CT0047`, Chapter 11.3.2 / 11.3.4 of FTDex V29.0).

  Initiates `NVTP` (`003` or `004`) valuation total responses. Version `004` adds optional `apply_boe_haircut` (`:79:/FABH/`). `account_id` is marked `M` (non-nullable `8S`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0031

  @enforce_keys [:header, :account_id]
  defstruct [
    :header,
    :account_id,
    :currency_code,
    :dbv_class,
    :mmi_issuer_id,
    :trade_system_of_origin,
    :counterparty_id,
    :dbv_margin,
    :apply_boe_haircut
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          account_id: String.t(),
          currency_code: String.t() | nil,
          dbv_class: String.t() | nil,
          mmi_issuer_id: String.t() | nil,
          trade_system_of_origin: String.t() | nil,
          counterparty_id: String.t() | nil,
          dbv_margin: Decimal.t() | nil,
          apply_boe_haircut: boolean() | nil
        }

  @template_v3 CT0031.build_template([
                 {:account_id, :required},
                 {:currency_code, :optional},
                 {:dbv_class, :optional},
                 {:mmi_issuer_id, :optional},
                 {:trade_system_of_origin, :optional},
                 {:counterparty_id, :optional},
                 {:dbv_margin, :optional}
               ])

  @template_v4 CT0031.build_template([
                 {:account_id, :required},
                 {:currency_code, :optional},
                 {:dbv_class, :optional},
                 {:mmi_issuer_id, :optional},
                 {:trade_system_of_origin, :optional},
                 {:counterparty_id, :optional},
                 {:dbv_margin, :optional},
                 {:apply_boe_haircut, :optional}
               ])

  @doc false
  def __template__(3), do: @template_v3
  def __template__(4), do: @template_v4

  @doc """
  Parses an `NVTQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "NVTQ",
             versions: [3, 4],
             direction: :request,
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
          sub_message_type: "NVTQ",
          version: 3,
          item_response_number: nil,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v3(header, bin, line)
  end

  def parse_bin(
        %CrestHeader{
          sub_message_type: "NVTQ",
          version: 4,
          item_response_number: nil,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v4(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
