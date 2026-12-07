defmodule FtDexParser.Messages.OFIQ do
  @moduledoc """
  Parser and struct for `OFIQ` (version `001`) — File Transfer Item Request
  (Template `CT0015`, Chapter 26.2.4 of FTDex V29.0).

  Enquires on the processing details for a specific file transfer identified by
  its `:79:/UFTQ/` sequence number. Omits `:79:/HFPI/` and `:79:/HDPI/`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [:header, :sequence_number]
  defstruct [:header, :sequence_number]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          sequence_number: pos_integer()
        }

  @template [
    {{"79", "UFTQ"}, :sequence_number, :required, :sequence_number}
  ]

  @doc """
  Parses an `OFIQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "OFIQ",
             versions: [1],
             direction: :request,
             participant_id: :forbidden,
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
          sub_message_type: "OFIQ",
          version: 1,
          item_response_number: nil,
          function_participant_id: nil,
          data_participant_id: nil
        } = header,
        bin,
        line
      ) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
