defmodule FtDexParser.Messages.IMAQ do
  @moduledoc """
  Parser and struct for `IMAQ` (version `005`) — Member Account Details Request
  (Template `CT0010`, Chapter 7.2.4 of FTDex V29.0).

  Initiates `IMAP` responses for member accounts of `data_participant_id`, optionally filtered by `member_account_status`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0010

  @enforce_keys [:header]
  defstruct [:header, :member_account_status]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          member_account_status: String.t() | nil
        }

  @template CT0010.build_template([
              {:member_account_status, :optional}
            ])

  @doc false
  def __template__(5), do: @template

  @doc """
  Parses an `IMAQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "IMAQ",
             versions: [5],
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
          sub_message_type: "IMAQ",
          version: 5,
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
