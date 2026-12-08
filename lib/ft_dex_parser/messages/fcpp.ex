defmodule FtDexParser.Messages.FCPP do
  @moduledoc """
  Parser and struct for `FCPP` (version `001`) — CCP Security Prices Response
  (Template `CT0063`, Chapter 5.6.3 of FTDex V29.0).

  Returned by CREST in response to `FCPQ` with CCP security bid, mid, and offer prices.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.CT0001

  @enforce_keys [:header, :ccp_id, :ccp_security_price_date, :isin, :ccp_security_mid_price]
  defstruct [
    :header,
    :ccp_id,
    :ccp_security_price_date,
    :isin,
    :ccp_security_bid_price,
    :ccp_security_mid_price,
    :ccp_security_offer_price
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          ccp_id: String.t(),
          ccp_security_price_date: Date.t(),
          isin: String.t(),
          ccp_security_bid_price: Money.t() | nil,
          ccp_security_mid_price: Money.t(),
          ccp_security_offer_price: Money.t() | nil
        }

  @template CT0001.build_template([
              {:ccp_id, :required},
              {:ccp_security_price_date, :required},
              {:isin, :required},
              {:ccp_security_bid_price, :optional},
              {:ccp_security_mid_price, :required},
              {:ccp_security_offer_price, :optional}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses an `FCPP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "FCPP",
             versions: [1],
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
          sub_message_type: "FCPP",
          version: 1,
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
