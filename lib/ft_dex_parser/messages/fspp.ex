defmodule FtDexParser.Messages.FSPP do
  @moduledoc """
  Parser and struct for `FSPP` (version `003`) — Security Price Response
  (Template `CT0001`, Chapter 5.2.5 of FTDex V29.0).

  Returned by CREST in response to `FSPQ` with current and next bid/offer prices.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.CT0001

  @enforce_keys [:header, :isin]
  defstruct [
    :header,
    :isin,
    :security_bid_price,
    :security_offer_price,
    :next_bid_price,
    :next_offer_price,
    :security_bid_price_timestamp,
    :security_offer_price_timestamp,
    :next_prices_timestamp
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          isin: String.t(),
          security_bid_price: Money.t() | nil,
          security_offer_price: Money.t() | nil,
          next_bid_price: Money.t() | nil,
          next_offer_price: Money.t() | nil,
          security_bid_price_timestamp: NaiveDateTime.t() | nil,
          security_offer_price_timestamp: NaiveDateTime.t() | nil,
          next_prices_timestamp: NaiveDateTime.t() | nil
        }

  @template CT0001.build_template([
              {:isin, :required},
              {:security_bid_price, :optional},
              {:security_offer_price, :optional},
              {:next_bid_price, :optional},
              {:next_offer_price, :optional},
              {:security_bid_price_timestamp, :optional},
              {:security_offer_price_timestamp, :optional},
              {:next_prices_timestamp, :optional}
            ])

  @doc false
  def __template__(3), do: @template

  @doc """
  Parses an `FSPP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "FSPP",
             versions: [3],
             direction: :response,
             participant_id: :forbidden,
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
          sub_message_type: "FSPP",
          version: 3,
          item_response_number: rsq,
          function_participant_id: nil,
          data_participant_id: nil
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
