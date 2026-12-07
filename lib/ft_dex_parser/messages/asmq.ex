defmodule FtDexParser.Messages.ASMQ do
  @moduledoc """
  Parser and struct for `ASMQ` (version `002`) — Stock Movement Request
  (Template `CT0052`, Chapter 10.5.2 of FTDex V29.0).

  Initiates Stock Movement Response (`ASMP` v002) messages to retrieve all
  stock movements for transactions that exceed what `ATXP` can carry inline
  (such as large strips or reconstitutions). Per Section 10.5.2.2, either or
  both of `transaction_id` and `transaction_reference` may be specified.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [:header]
  defstruct [:header, :transaction_id, :transaction_reference]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_id: String.t() | nil,
          transaction_reference: String.t() | nil
        }

  @template [
    {{"79", "ITXN"}, :transaction_id, :optional, {:max_an, 16}},
    {{"20", nil}, :transaction_reference, :optional, {:max_Q, 16}}
  ]

  @doc """
  Parses an `ASMQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ASMQ",
             versions: [2],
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
          sub_message_type: "ASMQ",
          version: 2,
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
