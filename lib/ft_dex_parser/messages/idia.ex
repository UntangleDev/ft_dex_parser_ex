defmodule FtDexParser.Messages.IDIA do
  @moduledoc """
  Parser and struct for `IDIA` (versions `002` and `003`) — Direct Input Option Amend Request
  (Template `CT0072`, Chapter 7.4.5 / 7.4.8 of FTDex V29.0).

  Amends direct input options for a member account. Version `003` adds mandatory `ois_indicator` (`:79:/FOIS/`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0010

  @enforce_keys [:header, :central_sponsor_id, :direct_input_indicator]
  defstruct [
    :header,
    :central_sponsor_id,
    :account_id,
    :direct_input_indicator,
    :default_nationality_declaration,
    :transaction_report_marker,
    :ois_indicator
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          central_sponsor_id: String.t(),
          account_id: String.t() | nil,
          direct_input_indicator: String.t(),
          default_nationality_declaration: String.t() | nil,
          transaction_report_marker: String.t() | nil,
          ois_indicator: boolean() | nil
        }

  @template_v2 CT0010.build_template([
                 {:central_sponsor_id, :required},
                 {:account_id, :required_nullable},
                 {:direct_input_indicator, :required},
                 {:default_nationality_declaration, :optional},
                 {:transaction_report_marker, :optional}
               ])

  @template_v3 CT0010.build_template([
                 {:central_sponsor_id, :required},
                 {:account_id, :required_nullable},
                 {:direct_input_indicator, :required},
                 {:ois_indicator, :required},
                 {:default_nationality_declaration, :optional},
                 {:transaction_report_marker, :optional}
               ])

  @doc false
  def __template__(2), do: @template_v2
  def __template__(3), do: @template_v3

  @doc """
  Parses an `IDIA` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "IDIA",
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
          sub_message_type: "IDIA",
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
          sub_message_type: "IDIA",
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
