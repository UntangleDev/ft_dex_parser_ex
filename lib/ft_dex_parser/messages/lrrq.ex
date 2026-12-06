defmodule FtDexParser.Messages.LRRQ do
  @moduledoc """
  Parser and struct for `LRRQ` (versions `001` and `002`) — RUR Request
  (Template `CT0018`, Chapter 21.2.3 of FTDex V29.0).

  Sent to CREST by a registrar or receiving agent to retrieve RURs. Version
  `002` returns version `002` of `LPPP` and version `001` of all other `CT0018`
  responses.
  """

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0018

  @enforce_keys [:header, :registration_request_status]
  defstruct [:header, :rur_available_date, :registration_request_status]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          rur_available_date: Date.t() | nil,
          registration_request_status: String.t()
        }

  @template [
    {{"79", "ERUR"}, :rur_available_date, :optional, :date},
    {{"79", "CRRS"}, :registration_request_status, :required,
     {:enum, {:fixed_a, 1}, CT0018.registration_request_statuses()}}
  ]

  @doc """
  Parses an `LRRQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "LRRQ",
             versions: [1, 2],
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
end
