defmodule FtDexParser.Messages.KMHP do
  @moduledoc """
  Parser and struct for `KMHP` (version `001`) — Dividend Election Status
  History Response (Template `CT0204`, Chapter 9.12.8 of FTDex V29.0).

  Returned in response to `KMHQ` and via `CT0014` dynamic file changes whenever
  a dividend election status changes.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0002

  @enforce_keys [
    :header,
    :dividend_election_id,
    :deletion_request_status,
    :dividend_election_status,
    :last_amended_timestamp
  ]
  defstruct [
    :header,
    :dividend_election_id,
    :dividend_election_reference,
    :deletion_request_status,
    :dividend_election_status,
    :dividend_election_rejection_reason,
    :dividend_election_rejection_note,
    :last_amended_timestamp
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          dividend_election_id: String.t(),
          dividend_election_reference: String.t() | nil,
          deletion_request_status: String.t(),
          dividend_election_status: String.t(),
          dividend_election_rejection_reason: String.t() | nil,
          dividend_election_rejection_note: String.t() | nil,
          last_amended_timestamp: NaiveDateTime.t()
        }

  @template CT0002.build_template([
              {:dividend_election_id, :required},
              {:dividend_election_reference, :optional},
              {:deletion_request_status, :required},
              {:dividend_election_status, :required},
              {:dividend_election_rejection_reason, :optional},
              {:dividend_election_rejection_note, :optional},
              {:last_amended_timestamp, :required}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `KMHP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "KMHP",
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
          sub_message_type: "KMHP",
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
