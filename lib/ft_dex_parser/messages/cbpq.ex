defmodule FtDexParser.Messages.CBPQ do
  @moduledoc """
  Parser and struct for `CBPQ` (version `001`) — Inter Bank Positions Request
  (Template `CT0006`, Chapter 16.2.5 of FTDex V29.0).

  Sent by a payment bank to initiate `CBPP` responses showing gross bilateral debit and credit positions against other banks.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0020

  @enforce_keys [:header]
  defstruct [:header, :bank_id, :currency_code, :payment_type]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          bank_id: String.t() | nil,
          currency_code: String.t() | nil,
          payment_type: String.t() | nil
        }

  @template [
    {{"79", "IBNK"}, :bank_id, :optional, {:max_an, 5}},
    {{"32E", nil}, :currency_code, :optional, {:fixed_a, 3}},
    {{"79", "CPYT"}, :payment_type, :optional, {:enum, {:fixed_a, 1}, CT0020.payment_types()}}
  ]

  defdelegate payment_types(), to: CT0020

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `CBPQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "CBPQ",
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
          sub_message_type: "CBPQ",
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
