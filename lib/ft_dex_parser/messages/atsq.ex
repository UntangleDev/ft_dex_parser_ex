defmodule FtDexParser.Messages.ATSQ do
  @moduledoc """
  Parser and struct for `ATSQ` (version `003`) — Transaction Status Change Request (Template `CT0020`,
  Chapter 10.2.22 of FTDex V29.0).

  Initiates `ATSP` (v003) status change responses matching optional selection criteria.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0020
  alias FtDexParser.Messages.CT0020.Participant

  @enforce_keys [:header, :participants]
  defstruct [
    :header,
    :transaction_type,
    :intended_settlement_date,
    :transaction_status,
    participants: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_type: String.t() | nil,
          intended_settlement_date: Date.t() | nil,
          transaction_status: String.t() | nil,
          participants: [Participant.t()]
        }

  @template CT0020.build_template([
              {:transaction_type, :optional},
              {:intended_settlement_date, :optional},
              {:transaction_status, :optional},
              {:block, :participants, 0,
               [
                 {:participant_id, :required},
                 {:party_transaction_status, :optional}
               ]}
            ])

  @doc false
  def __template__(3), do: @template

  @doc """
  Parses an `ATSQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ATSQ",
             versions: [3],
             direction: :request,
             participant_id: :required,
             line: fallback_line
           ),
         {:ok, attrs} <-
           Template.parse(body_fields, @template,
             item_number: header.item_number,
             fallback_line: fallback_line
           ) do
      {:ok,
       struct!(__MODULE__, Map.put(attrs, :header, header) |> CT0020.cast_blocks([:participants]))}
    end
  end

  Compiler.defbody(:parse_body, @template,
    blocks: %{
      participants: {:struct, Participant}
    }
  )

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "ATSQ",
          version: 3,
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
