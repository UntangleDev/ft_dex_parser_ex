defmodule FtDexParser.Messages.NDDA do
  @moduledoc """
  Parser and struct for `NDDA` (version `003`) — DBV Amend
  (Template `CT0031`, Chapter 11.2.2 of FTDex V29.0).

  Amends non-matching fields of an unsettled DBV instruction, with an all-optional `participants` repeating block (`0+`, terminated by `:18A:`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0031
  alias FtDexParser.Messages.CT0031.Participant

  @enforce_keys [:header, :participants]
  defstruct [
    :header,
    :dbv_id,
    :dbv_reference,
    :participant_note,
    :priority,
    :dealing_capacity,
    :sundry_transaction_information,
    participants: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          dbv_id: String.t() | nil,
          dbv_reference: String.t() | nil,
          participant_note: String.t() | nil,
          priority: non_neg_integer() | nil,
          dealing_capacity: String.t() | nil,
          sundry_transaction_information: String.t() | nil,
          participants: [Participant.t()]
        }

  @template CT0031.build_template([
              {:dbv_id, :optional},
              {:dbv_reference, :optional},
              {:participant_note, :optional},
              {:priority, :optional},
              {:dealing_capacity, :optional},
              {:sundry_transaction_information, :optional},
              {:block, :participants, 0,
               [
                 {:account_id, :optional_nullable},
                 {:nationality_declaration, :optional},
                 {:shared_note, :optional},
                 {:csdr_transaction_type, :optional}
               ]}
            ])

  @doc false
  def __template__(3), do: @template

  @doc """
  Parses an `NDDA` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "NDDA",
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
      {:ok, struct!(__MODULE__, attrs |> Map.put(:header, header) |> CT0031.cast_blocks())}
    end
  end

  Compiler.defbody(:parse_body, @template, blocks: %{participants: {:struct, Participant}})

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "NDDA",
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
