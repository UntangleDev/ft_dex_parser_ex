defmodule FtDexParser.Messages.ECPQ do
  @moduledoc """
  Parser and struct for `ECPQ` (versions `001` and `002`) — Cash Posting Request
  (Template `CT0013`, Chapter 16.3.3 / 16.3.5 of FTDex V29.0).

  Sent by a participant to initiate `ECPP` (`001` or `002`) responses for CMA cash postings on `value_date`. `account_id` (`:83C:`) is marked `O/P`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0020

  @enforce_keys [:header, :value_date]
  defstruct [:header, :value_date, :currency_code, :payment_type, :account_id]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          value_date: Date.t(),
          currency_code: String.t() | nil,
          payment_type: String.t() | nil,
          account_id: String.t() | nil
        }

  @template [
    {{"79", "EVAL"}, :value_date, :required, :date},
    {{"32E", nil}, :currency_code, :optional, {:fixed_a, 3}},
    {{"79", "CPYT"}, :payment_type, :optional, {:enum, {:fixed_a, 1}, CT0020.payment_types()}},
    {{"83C", nil}, :account_id, :optional_nullable, {:max_s, 8}}
  ]

  defdelegate payment_types(), to: CT0020

  @doc false
  def __template__(version) when version in [1, 2], do: @template

  @doc """
  Parses an `ECPQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ECPQ",
             versions: [1, 2],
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
          sub_message_type: "ECPQ",
          version: version,
          item_response_number: nil,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when version in [1, 2] and not is_nil(fpi) and not is_nil(dpi) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
