defmodule FtDexParser.Messages.AFTQ do
  @moduledoc """
  Parser and struct for `AFTQ` (version `001`) — Failed Transaction Request
  (Template `CT0102`, Chapter 10.6.1 of FTDex V29.0).

  Initiates Failed Transaction Response (`AFTP`) messages for every failed
  transaction of the requesting `data_participant_id`. Contains no body fields.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [:header]
  defstruct [:header]

  @type t :: %__MODULE__{
          header: CrestHeader.t()
        }

  @doc """
  Parses an `AFTQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "AFTQ",
             versions: [1],
             direction: :request,
             participant_id: :required,
             line: fallback_line
           ),
         {:ok, _} <-
           Template.parse(body_fields, [],
             item_number: header.item_number,
             fallback_line: fallback_line
           ) do
      {:ok, %__MODULE__{header: header}}
    end
  end

  Compiler.defbody(:parse_body, [])

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "AFTQ",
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
