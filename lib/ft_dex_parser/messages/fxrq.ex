defmodule FtDexParser.Messages.FXRQ do
  @moduledoc """
  Parser and struct for `FXRQ` (version `002`) — Strip Cross Reference Request
  (Template `CT0051`, Chapter 5.5.2 of FTDex V29.0).

  Initiates `FXRP` responses mapping a strippable debt security to its constituent interest and maturity stripped ISINs. `account_id` (`:83C:`) is marked `O/P`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0001

  @enforce_keys [:header, :isin, :balances_requested]
  defstruct [:header, :isin, :quantity, :account_id, :balances_requested]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          isin: String.t(),
          quantity: Decimal.t() | nil,
          account_id: String.t() | nil,
          balances_requested: boolean()
        }

  @template CT0001.build_template([
              {:isin, :required},
              {:quantity, :optional},
              {:account_id, :optional_nullable},
              {:balances_requested, :required}
            ])

  @doc false
  def __template__(2), do: @template

  @doc """
  Parses an `FXRQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "FXRQ",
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
          sub_message_type: "FXRQ",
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
