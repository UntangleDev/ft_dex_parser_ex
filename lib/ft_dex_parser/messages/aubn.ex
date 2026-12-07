defmodule FtDexParser.Messages.AUBN do
  @moduledoc """
  Parser and struct for `AUBN` (version `001`) — Registrar Control Total Input
  (Template `CT0220`, Chapter 21.4.1 of FTDex V29.0).

  Allows a registrar to enter control total details (expected count and total
  quantity) for a batch of `REG` transactions prior to release for settlement.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [
    :header,
    :registrar_id,
    :reg_batch_id,
    :isin,
    :intended_settlement_date,
    :reg_control_number_regs,
    :reg_control_quantity
  ]
  defstruct [
    :header,
    :registrar_id,
    :reg_batch_id,
    :isin,
    :intended_settlement_date,
    :reg_control_number_regs,
    :reg_control_quantity
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          registrar_id: String.t(),
          reg_batch_id: String.t(),
          isin: String.t(),
          intended_settlement_date: Date.t(),
          reg_control_number_regs: non_neg_integer(),
          reg_control_quantity: Decimal.t()
        }

  @template [
    {{"79", "IRGS"}, :registrar_id, :required, {:max_an, 5}},
    {{"79", "IRBI"}, :reg_batch_id, :required, {:max_an, 20}},
    {{"35B", nil}, :isin, :required, :isin},
    {{"79", "EISD"}, :intended_settlement_date, :required, :date},
    {{"79", "NRCN"}, :reg_control_number_regs, :required, {:max_n, 8}},
    {{"79", "VRCQ"}, :reg_control_quantity, :required, {:decimal, 15}}
  ]

  @doc """
  Parses an `AUBN` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "AUBN",
             versions: [1],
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
          sub_message_type: "AUBN",
          version: 1,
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
