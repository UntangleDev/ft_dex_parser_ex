defmodule FtDexParser.Messages.GTSP do
  @moduledoc """
  Parser and struct for `GTSP` (version `001`) — Trade Feed Settlement Participant Response
  (Template `CT0054`, Chapter 6.3.3 of FTDex V29.0).

  Returned by CREST in response to `GTSQ` with trade-feed settlement firm arrangements. `account_id` (`:83C:`) is marked `Y/N`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0007

  @enforce_keys [
    :header,
    :central_sponsor_id,
    :settlement_firm_id,
    :tso_dealing_capacity,
    :settlement_party_id,
    :trade_feed_party_status
  ]
  defstruct [
    :header,
    :central_sponsor_id,
    :settlement_firm_id,
    :tso_dealing_capacity,
    :settlement_party_id,
    :account_id,
    :trade_feed_party_status
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          central_sponsor_id: String.t(),
          settlement_firm_id: String.t(),
          tso_dealing_capacity: String.t(),
          settlement_party_id: String.t(),
          account_id: String.t() | nil,
          trade_feed_party_status: String.t()
        }

  @template CT0007.build_template([
              {:central_sponsor_id, :required},
              {:settlement_firm_id, :required},
              {:tso_dealing_capacity, :required},
              {:settlement_party_id, :required},
              {:account_id, :required_nullable},
              {:trade_feed_party_status, :required}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `GTSP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "GTSP",
             versions: [1],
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
          sub_message_type: "GTSP",
          version: 1,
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
