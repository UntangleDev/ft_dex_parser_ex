defmodule FtDexParser.Messages.JCPN do
  @moduledoc """
  Parser and struct for `JCPN` (versions `001` and `002`) — Cap Details Input
  (Template `CT0011`, Chapter 8.2.1–8.2.2 of FTDex V29.0).

  Inputs a new cap for bank sanction. Version `002` adds optional `repo_limit` (`:79:/VRPL/`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0011

  @enforce_keys [:header, :cap_name, :bank_id, :currency_code]
  defstruct [
    :header,
    :cap_name,
    :bank_id,
    :currency_code,
    :secured_limit,
    :unsecured_limit,
    :repo_limit
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          cap_name: String.t(),
          bank_id: String.t(),
          currency_code: String.t(),
          secured_limit: Decimal.t() | nil,
          unsecured_limit: Decimal.t() | nil,
          repo_limit: Decimal.t() | nil
        }

  @template_v1 CT0011.build_template([
                 {:cap_name, :required},
                 {:bank_id, :required},
                 {:currency_code, :required},
                 {:secured_limit, :optional},
                 {:unsecured_limit, :optional}
               ])

  @template_v2 CT0011.build_template([
                 {:cap_name, :required},
                 {:bank_id, :required},
                 {:currency_code, :required},
                 {:secured_limit, :optional},
                 {:unsecured_limit, :optional},
                 {:repo_limit, :optional}
               ])

  @doc false
  def __template__(1), do: @template_v1
  def __template__(2), do: @template_v2

  @doc """
  Parses a `JCPN` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "JCPN",
             versions: [1, 2],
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

  Compiler.defbody(:parse_body_v1, @template_v1)
  Compiler.defbody(:parse_body_v2, @template_v2)

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "JCPN",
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
          sub_message_type: "JCPN",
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
