defmodule FtDexParser.Messages.LRRA do
  @moduledoc """
  Parser and struct for `LRRA` (version `001`) — RUR Action Response
  (Template `CT0018`, Chapter 21.2.2 of FTDex V29.0).

  Sent to CREST by a registrar to confirm registration or report bad delivery
  of a transfer for which an RUR has been taken.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0018

  @enforce_keys [:header, :transaction_id, :isin, :registration_request_drop_number]
  defstruct [
    :header,
    :transaction_id,
    :isin,
    :registration_request_drop_number,
    :registered_date,
    :registered_time,
    :bad_delivery_reason
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_id: String.t(),
          isin: String.t(),
          registration_request_drop_number: non_neg_integer(),
          registered_date: Date.t() | nil,
          registered_time: Time.t() | nil,
          bad_delivery_reason: String.t() | nil
        }

  @template [
    {{"79", "ITXN"}, :transaction_id, :required, {:max_an, 16}},
    {{"35B", nil}, :isin, :required, :isin},
    {{"79", "NRRD"}, :registration_request_drop_number, :required, {:max_n, 4}},
    {{"79", "EREG"}, :registered_date, :optional, :date},
    {{"79", "TREG"}, :registered_time, :optional, :time},
    {{"79", "CBDR"}, :bad_delivery_reason, :optional,
     {:enum, {:fixed_a, 1}, CT0018.bad_delivery_reasons()}}
  ]

  @doc """
  Parses an `LRRA` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "LRRA",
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
          sub_message_type: "LRRA",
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
