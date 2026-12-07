defmodule FtDexParser.Messages.BEBQ do
  @moduledoc """
  Parser and struct for `BEBQ` (version `001`) — Escrow Account Balance Request
  (Template `CT0003`, Chapter 17.2.7 of FTDex V29.0).

  Allows an escrow agent to enquire on balances pledged in escrow, initiating
  `BEBP` responses. `data_participant_id` (`:79:/HDPI/`, paired with
  `:79:/HFPI/`) is optional in the CREST Header (regulators must supply both,
  per Section 17.2.7.3). Omitting all body fields requests all current-date
  escrow balances under the user's escrow agents.

  `escrow_account_id` (`:79:/UEWA/`) is marked `O/P` with format `8S`: the tag
  may be omitted (`nil`), present empty (`nil`), or contain all spaces, which
  is preserved verbatim.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [:header]
  defstruct [
    :header,
    :balance_date,
    :escrow_account_id,
    :escrow_agent_id
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          balance_date: Date.t() | nil,
          escrow_account_id: String.t() | nil,
          escrow_agent_id: String.t() | nil
        }

  @template [
    {{"67A", nil}, :balance_date, :optional, :date},
    {{"79", "UEWA"}, :escrow_account_id, :optional_nullable, {:max_s, 8}},
    {{"79", "IEWG"}, :escrow_agent_id, :optional, {:max_an, 5}}
  ]

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `BEBQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "BEBQ",
             versions: [1],
             direction: :request,
             participant_id: :optional,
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
          sub_message_type: "BEBQ",
          version: 1,
          item_response_number: nil
        } = header,
        bin,
        line
      ) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
