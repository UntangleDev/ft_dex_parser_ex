defmodule FtDexParser.Messages.NVDQ do
  @moduledoc """
  Parser and struct for `NVDQ` (versions `002` and `003`) — DBV Stock Valuation Detail Request
  (Template `CT0047`, Chapter 11.3.6 / 11.3.8 of FTDex V29.0).

  Initiates `NVDP` (`002` or `003`) per-security valuation responses. Version `003` adds optional `mmi_issuer_id` (`:79:/IMII/`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0031

  @enforce_keys [:header, :account_id, :currency_code]
  defstruct [
    :header,
    :account_id,
    :currency_code,
    :dbv_class,
    :trade_system_of_origin,
    :counterparty_id,
    :mmi_issuer_id
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          account_id: String.t(),
          currency_code: String.t(),
          dbv_class: String.t() | nil,
          trade_system_of_origin: String.t() | nil,
          counterparty_id: String.t() | nil,
          mmi_issuer_id: String.t() | nil
        }

  @template_v2 CT0031.build_template([
                 {:account_id, :required},
                 {:currency_code, :required},
                 {:dbv_class, :optional},
                 {:trade_system_of_origin, :optional},
                 {:counterparty_id, :optional}
               ])

  @template_v3 CT0031.build_template([
                 {:account_id, :required},
                 {:currency_code, :required},
                 {:dbv_class, :optional},
                 {:mmi_issuer_id, :optional},
                 {:trade_system_of_origin, :optional},
                 {:counterparty_id, :optional}
               ])

  @doc false
  def __template__(2), do: @template_v2
  def __template__(3), do: @template_v3

  @doc """
  Parses an `NVDQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "NVDQ",
             versions: [2, 3],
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

  Compiler.defbody(:parse_body_v2, @template_v2)
  Compiler.defbody(:parse_body_v3, @template_v3)

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "NVDQ",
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

  def parse_bin(
        %CrestHeader{
          sub_message_type: "NVDQ",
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

  def parse_bin(_, _, _), do: :error
end
