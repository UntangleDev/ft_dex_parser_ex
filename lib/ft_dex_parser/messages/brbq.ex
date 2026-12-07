defmodule FtDexParser.Messages.BRBQ do
  @moduledoc """
  Parser and struct for `BRBQ` (version `001`) — Repo Balance Request (Template
  `CT0064`, Chapter 17.4.1 of FTDex V29.0).

  Sent by a CREST settlement bank to initiate `BRBP` responses for stock out on
  auto-collateralisation repo to the Bank of England on behalf of its members.
  Per Section 17.4.1.2, CREST accepts omitting both optional filters, supplying
  `boe_repo_member_id` (`:79:/IBRM/`), or supplying `member_id` (`:79:/IMBI/`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [:header]
  defstruct [
    :header,
    :member_id,
    :boe_repo_member_id
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          member_id: String.t() | nil,
          boe_repo_member_id: String.t() | nil
        }

  @template [
    {{"79", "IMBI"}, :member_id, :optional, {:max_an, 5}},
    {{"79", "IBRM"}, :boe_repo_member_id, :optional, {:max_an, 5}}
  ]

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `BRBQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "BRBQ",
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
          sub_message_type: "BRBQ",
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
