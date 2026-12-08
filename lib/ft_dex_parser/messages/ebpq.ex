defmodule FtDexParser.Messages.EBPQ do
  @moduledoc """
  Parser and struct for `EBPQ` (version `002`) — Bank Member Postings Request
  (Template `CT0013`, Chapter 16.3.1 of FTDex V29.0).

  Sent by a payment bank (`data_participant_id`) to initiate `EBPP` responses for component CMA cash postings on `value_date`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0020

  @enforce_keys [:header, :value_date]
  defstruct [:header, :value_date, :participant_id, :currency_code, :payment_type]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          value_date: Date.t(),
          participant_id: String.t() | nil,
          currency_code: String.t() | nil,
          payment_type: String.t() | nil
        }

  @template [
    {{"79", "EVAL"}, :value_date, :required, :date},
    {{"79", "IPRT"}, :participant_id, :optional, {:max_an, 5}},
    {{"32E", nil}, :currency_code, :optional, {:fixed_a, 3}},
    {{"79", "CPYT"}, :payment_type, :optional, {:enum, {:fixed_a, 1}, CT0020.payment_types()}}
  ]

  defdelegate payment_types(), to: CT0020

  @doc false
  def __template__(2), do: @template

  @doc """
  Parses an `EBPQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "EBPQ",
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
          sub_message_type: "EBPQ",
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
