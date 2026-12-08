defmodule FtDexParser.Messages.KMIN do
  @moduledoc """
  Parser and struct for `KMIN` (version `001`) — Dividend Election Instruction
  Input (Template `CT0204`, Chapter 9.12.2 of FTDex V29.0).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0002

  @enforce_keys [
    :header,
    :dividend_election_reference,
    :isin,
    :evergreen,
    :distribution_type
  ]
  defstruct [
    :header,
    :dividend_election_reference,
    :account_id,
    :isin,
    :evergreen,
    :gross_or_net_indicator,
    :corporate_action_number,
    :distribution_type,
    :currency_code,
    :number_of_shares_elected,
    :non_crest_election,
    :deletion_request_status,
    :contact_details
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          dividend_election_reference: String.t(),
          account_id: String.t() | nil,
          isin: String.t(),
          evergreen: boolean(),
          gross_or_net_indicator: String.t() | nil,
          corporate_action_number: non_neg_integer() | nil,
          distribution_type: String.t(),
          currency_code: String.t() | nil,
          number_of_shares_elected: Decimal.t() | nil,
          non_crest_election: boolean() | nil,
          deletion_request_status: String.t() | nil,
          contact_details: String.t() | nil
        }

  @template CT0002.build_template([
              {:dividend_election_reference, :required},
              {:account_id, :required_nullable},
              {:isin, :required},
              {:evergreen, :required},
              {:gross_or_net_indicator, :optional},
              {:corporate_action_number, :optional},
              {:distribution_type, :required},
              {:currency_code, :optional},
              {:number_of_shares_elected, :optional},
              {:non_crest_election, :optional},
              {:deletion_request_status, :optional},
              {:contact_details, :optional}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `KMIN` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "KMIN",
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
          sub_message_type: "KMIN",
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
