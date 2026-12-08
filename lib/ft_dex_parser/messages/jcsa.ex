defmodule FtDexParser.Messages.JCSA do
  @moduledoc """
  Parser and struct for `JCSA` (version `002`) — Cap Sanction Amend
  (Template `CT0011`, Chapter 8.2.11 of FTDex V29.0).

  Used by a payment bank to authorise, amend limits (`O/P`), enable, or disable a participant's cap.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0011

  @enforce_keys [:header, :cap_name, :participant_id]
  defstruct [
    :header,
    :cap_name,
    :participant_id,
    :secured_limit,
    :unsecured_limit,
    :cap_status,
    :effective_date,
    :repo_limit
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          cap_name: String.t(),
          participant_id: String.t(),
          secured_limit: Decimal.t() | nil,
          unsecured_limit: Decimal.t() | nil,
          cap_status: String.t() | nil,
          effective_date: Date.t() | nil,
          repo_limit: Decimal.t() | nil
        }

  @template CT0011.build_template([
              {:cap_name, :required},
              {:participant_id, :required},
              {:secured_limit, :optional_nullable},
              {:unsecured_limit, :optional_nullable},
              {:cap_status, :optional},
              {:effective_date, :optional},
              {:repo_limit, :optional_nullable}
            ])

  @doc false
  def __template__(2), do: @template

  @doc """
  Parses a `JCSA` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "JCSA",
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
          sub_message_type: "JCSA",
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
