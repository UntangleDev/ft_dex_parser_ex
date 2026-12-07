defmodule FtDexParser.Messages.ACXP do
  @moduledoc """
  Parser and struct for `ACXP` (version `002`) — Linking Instruction Response
  (Template `CT0036`, Chapter 15.4.3 of FTDex V29.0).

  Returned by CREST in response to `ACXQ` (v002) with the `transaction_id`,
  optional `transaction_reference`, `transaction_type`, and `link_id` of a
  transaction belonging to the requested linking circle.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0018

  @enforce_keys [:header, :transaction_id, :transaction_type, :link_id]
  defstruct [
    :header,
    :transaction_id,
    :transaction_reference,
    :transaction_type,
    :link_id
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_id: String.t(),
          transaction_reference: String.t() | nil,
          transaction_type: String.t(),
          link_id: String.t()
        }

  @template [
    {{"79", "ITXN"}, :transaction_id, :required, {:max_an, 16}},
    {{"20", nil}, :transaction_reference, :optional, {:max_Q, 16}},
    {{"79", "CTXT"}, :transaction_type, :required,
     {:enum, {:fixed_a, 3}, CT0018.transaction_types()}},
    {{"79", "ILTI"}, :link_id, :required, {:max_an, 16}}
  ]

  defdelegate transaction_types(), to: CT0018

  @doc """
  Parses an `ACXP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ACXP",
             versions: [2],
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
          sub_message_type: "ACXP",
          version: 2,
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
