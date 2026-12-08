defmodule FtDexParser.Messages.NSDQ do
  @moduledoc """
  Parser and struct for `NSDQ` (version `001`) — DBV Status Change Request
  (Template `CT0031`, Chapter 11.2.6 of FTDex V29.0).

  Initiates `NSDP` responses filtered by `intended_settlement_date`, `dbv_status`, and/or `participants` (`dbv_party_status`, `0+`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0031
  alias FtDexParser.Messages.CT0031.Participant

  @enforce_keys [:header, :participants]
  defstruct [:header, :intended_settlement_date, :dbv_status, participants: []]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          intended_settlement_date: Date.t() | nil,
          dbv_status: String.t() | nil,
          participants: [Participant.t()]
        }

  @template CT0031.build_template([
              {:intended_settlement_date, :optional},
              {:dbv_status, :optional},
              {:block, :participants, 0,
               [
                 {:dbv_party_status, :required}
               ]}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses an `NSDQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "NSDQ",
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
      {:ok, struct!(__MODULE__, attrs |> Map.put(:header, header) |> CT0031.cast_blocks())}
    end
  end

  Compiler.defbody(:parse_body, @template, blocks: %{participants: {:struct, Participant}})

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "NSDQ",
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
