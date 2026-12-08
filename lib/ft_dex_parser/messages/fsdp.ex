defmodule FtDexParser.Messages.FSDP do
  @moduledoc """
  Parser and struct for `FSDP` (version `002`) — Debt Security Price Response
  (Template `CT0050`, Chapter 5.4.3 of FTDex V29.0).

  Returned by CREST in response to `FSDQ` with current and next clean/dirty prices and signed Type 1 accrued interest.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.CT0001

  @enforce_keys [
    :header,
    :isin,
    :security_category_id,
    :clean_bid_price,
    :clean_bid_price_timestamp,
    :clean_offer_price,
    :clean_offer_price_timestamp,
    :accrued_interest,
    :accrued_interest_timestamp,
    :security_bid_price,
    :security_bid_price_timestamp,
    :security_offer_price,
    :security_offer_price_timestamp
  ]
  defstruct [
    :header,
    :isin,
    :security_category_id,
    :clean_bid_price,
    :clean_bid_price_timestamp,
    :clean_offer_price,
    :clean_offer_price_timestamp,
    :accrued_interest,
    :accrued_interest_timestamp,
    :security_bid_price,
    :security_bid_price_timestamp,
    :security_offer_price,
    :security_offer_price_timestamp,
    :next_clean_bid_price,
    :next_clean_offer_price,
    :next_accrued_interest,
    :next_bid_price,
    :next_offer_price,
    :next_prices_timestamp
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          isin: String.t(),
          security_category_id: String.t(),
          clean_bid_price: Money.t(),
          clean_bid_price_timestamp: NaiveDateTime.t(),
          clean_offer_price: Money.t(),
          clean_offer_price_timestamp: NaiveDateTime.t(),
          accrued_interest: Money.t(),
          accrued_interest_timestamp: NaiveDateTime.t(),
          security_bid_price: Money.t(),
          security_bid_price_timestamp: NaiveDateTime.t(),
          security_offer_price: Money.t(),
          security_offer_price_timestamp: NaiveDateTime.t(),
          next_clean_bid_price: Money.t() | nil,
          next_clean_offer_price: Money.t() | nil,
          next_accrued_interest: Money.t() | nil,
          next_bid_price: Money.t() | nil,
          next_offer_price: Money.t() | nil,
          next_prices_timestamp: NaiveDateTime.t() | nil
        }

  @template CT0001.build_template([
              {:isin, :required},
              {:security_category_id, :required},
              {:clean_bid_price, :required},
              {:clean_bid_price_timestamp, :required},
              {:clean_offer_price, :required},
              {:clean_offer_price_timestamp, :required},
              {:accrued_interest, :required},
              {:accrued_interest_timestamp, :required},
              {:security_bid_price, :required},
              {:security_bid_price_timestamp, :required},
              {:security_offer_price, :required},
              {:security_offer_price_timestamp, :required},
              {:next_clean_bid_price, :optional},
              {:next_clean_offer_price, :optional},
              {:next_accrued_interest, :optional},
              {:next_bid_price, :optional},
              {:next_offer_price, :optional},
              {:next_prices_timestamp, :optional}
            ])

  @doc false
  def __template__(2), do: @template

  @doc """
  Parses an `FSDP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "FSDP",
             versions: [2],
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
          sub_message_type: "FSDP",
          version: 2,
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
