defmodule FtDexParser.Messages.OFTQ do
  @moduledoc """
  Parser and struct for `OFTQ` (version `001`) — File Transfer Request
  (Template `CT0015`, Chapter 26.2.1 of FTDex V29.0).

  Enquires on summary status of all file transfers sent on the current date.
  Contains no body fields and omits `:79:/HFPI/` and `:79:/HDPI/`.
  """

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [:header]
  defstruct [:header]

  @type t :: %__MODULE__{
          header: CrestHeader.t()
        }

  @doc """
  Parses an `OFTQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "OFTQ",
             versions: [1],
             direction: :request,
             participant_id: :forbidden,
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
end
