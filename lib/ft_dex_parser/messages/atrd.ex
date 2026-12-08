defmodule FtDexParser.Messages.ATRD do
  @moduledoc """
  Parser and struct for `ATRD` (version `001`) — Transaction Report Delete
  (Template `CT0213`, Chapter 30.4 of FTDex V29.0).

  Deletes (or cancels) a transaction report identified by
  `transaction_reference_number`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0212

  @enforce_keys [:header, :transaction_reference_number]
  defstruct [:header, :transaction_reference_number]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_reference_number: String.t()
        }

  @template CT0212.build_template([
              {:transaction_reference_number, :required}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses an `ATRD` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ATRD",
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
          sub_message_type: "ATRD",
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
