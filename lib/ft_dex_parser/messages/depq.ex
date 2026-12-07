defmodule FtDexParser.Messages.DEPQ do
  @moduledoc """
  Parser and struct for `DEPQ` (version `001`) — Escrow Posting Request
  (Template `CT0005`, Chapter 17.3.5 of FTDex V29.0).

  Sent by an escrow agent (identified by `data_participant_id`) to initiate
  `DEPP` responses for current-date stock postings to escrow accounts under its
  control. Optional `escrow_account_id` (`:79:/UEWA/`, marked `O` in `CT0005`)
  restricts the enquiry to a single escrow account.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [:header]
  defstruct [
    :header,
    :escrow_account_id
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          escrow_account_id: String.t() | nil
        }

  @template [
    {{"79", "UEWA"}, :escrow_account_id, :optional, {:max_s, 8}}
  ]

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `DEPQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "DEPQ",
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
          sub_message_type: "DEPQ",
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
