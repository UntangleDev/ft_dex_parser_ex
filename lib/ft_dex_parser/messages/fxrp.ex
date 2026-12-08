defmodule FtDexParser.Messages.FXRP do
  @moduledoc """
  Parser and struct for `FXRP` (version `002`) — Strip Cross References Response
  (Template `CT0051`, Chapter 5.5.3 of FTDex V29.0).

  Returned by CREST in response to `FXRQ` with constituent stripped ISINs, benefit ratios, payment dates, and optional quantities/balances. `account_id` (`:83C:`) is marked `O/P`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0001

  @enforce_keys [
    :header,
    :isin,
    :stripped_isin,
    :corporate_action_number,
    :benefit_ratio,
    :payment_date
  ]
  defstruct [
    :header,
    :isin,
    :quantity,
    :account_id,
    :balance,
    :stripped_isin,
    :corporate_action_number,
    :benefit_ratio,
    :payment_date,
    :stripped_quantity,
    :stripped_balance
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          isin: String.t(),
          quantity: Decimal.t() | nil,
          account_id: String.t() | nil,
          balance: Decimal.t() | nil,
          stripped_isin: String.t(),
          corporate_action_number: non_neg_integer(),
          benefit_ratio: Decimal.t(),
          payment_date: Date.t(),
          stripped_quantity: Decimal.t() | nil,
          stripped_balance: Decimal.t() | nil
        }

  @template CT0001.build_template([
              {:isin, :required},
              {:quantity, :optional},
              {:account_id, :optional_nullable},
              {:balance, :optional},
              {:stripped_isin, :required},
              {:corporate_action_number, :required},
              {:benefit_ratio, :required},
              {:payment_date, :required},
              {:stripped_quantity, :optional},
              {:stripped_balance, :optional}
            ])

  @doc false
  def __template__(2), do: @template

  @doc """
  Parses an `FXRP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "FXRP",
             versions: [2],
             direction: :response,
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
          sub_message_type: "FXRP",
          version: 2,
          item_response_number: rsq,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) and not is_nil(fpi) and not is_nil(dpi) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
