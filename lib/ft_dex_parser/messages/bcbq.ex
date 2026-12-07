defmodule FtDexParser.Messages.BCBQ do
  @moduledoc """
  Parser and struct for `BCBQ` (version `001`) — Cap Balance Request (Template
  `CT0003`, Chapter 17.2.11 of FTDex V29.0).

  Sent by a participant or a payment bank to initiate `BCBP` responses for all
  current-date available stock balances linked to a cap administered by the
  bank. Per Section 17.2.11.4, payment banks supply `participant_id`
  (`:79:/IPRT/`) while participants supply `bank_id` (`:79:/IBNK/`); that
  role-dependent rule is enforced server-side by CREST and not by the wire
  parser.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [:header]
  defstruct [
    :header,
    :participant_id,
    :bank_id
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          participant_id: String.t() | nil,
          bank_id: String.t() | nil
        }

  @template [
    {{"79", "IPRT"}, :participant_id, :optional, {:max_an, 5}},
    {{"79", "IBNK"}, :bank_id, :optional, {:max_an, 5}}
  ]

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `BCBQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "BCBQ",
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
          sub_message_type: "BCBQ",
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
