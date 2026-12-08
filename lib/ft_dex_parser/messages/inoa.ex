defmodule FtDexParser.Messages.INOA do
  @moduledoc """
  Parser and struct for `INOA` (version `002`) — Settlement Netting Option Amend Request
  (Template `CT0073`, Chapter 7.5.4 of FTDex V29.0).

  Amends whether settlement netting is allowed for a member account with `settlement_netting_principal_id`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0010

  @enforce_keys [:header, :settlement_netting_principal_id, :allow_settlement_netting]
  defstruct [:header, :settlement_netting_principal_id, :account_id, :allow_settlement_netting]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          settlement_netting_principal_id: String.t(),
          account_id: String.t() | nil,
          allow_settlement_netting: boolean()
        }

  @template CT0010.build_template([
              {:settlement_netting_principal_id, :required},
              {:account_id, :required_nullable},
              {:allow_settlement_netting, :required}
            ])

  @doc false
  def __template__(2), do: @template

  @doc """
  Parses an `INOA` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "INOA",
             versions: [2],
             direction: :request,
             participant_id: :required,
             line: fallback_line
           ),
         {:ok, attrs} <-
           Template.parse(body_fields, @template,
             item_number: header.item_number,
             fallback_line: fallback_line
           ) do
      {:ok, struct!(__MODULE__, Map.put(attrs, :header, header))}
    end
  end

  Compiler.defbody(:parse_body, @template)

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "INOA",
          version: 2,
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
