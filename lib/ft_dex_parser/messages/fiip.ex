defmodule FtDexParser.Messages.FIIP do
  @moduledoc """
  Parser and struct for `FIIP` (version `001`) — Issuer Security Details Response
  (Template `CT0088`, Chapter 5.7.3 of FTDex V29.0).

  Returned by CREST in response to `FIIQ` with summary details of MMI securities for the requested issuer.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0001

  @enforce_keys [
    :header,
    :mmi_primary_issuer_id,
    :isin,
    :instrument_type,
    :maturity_call_date,
    :security_status,
    :dividend_rate_type
  ]
  defstruct [
    :header,
    :mmi_primary_issuer_id,
    :isin,
    :instrument_type,
    :maturity_call_date,
    :security_status,
    :dividend_rate_type,
    :dividend_rate
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          mmi_primary_issuer_id: String.t(),
          isin: String.t(),
          instrument_type: String.t(),
          maturity_call_date: Date.t(),
          security_status: String.t(),
          dividend_rate_type: String.t(),
          dividend_rate: Decimal.t() | nil
        }

  @template CT0001.build_template([
              {:mmi_primary_issuer_id, :required},
              {:isin, :required},
              {:instrument_type, :required},
              {:maturity_call_date, :required},
              {:security_status, :required},
              {:dividend_rate_type, :required},
              {:dividend_rate, :optional}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses an `FIIP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "FIIP",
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
          sub_message_type: "FIIP",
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
