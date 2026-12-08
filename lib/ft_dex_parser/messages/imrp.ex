defmodule FtDexParser.Messages.IMRP do
  @moduledoc """
  Parser and struct for `IMRP` (version `001`) — Repo Member Account Response
  (Template `CT0068`, Chapter 7.3.3 of FTDex V29.0).

  Returned by CREST in response to `IMRQ` with repo-enabled member accounts (`account_id` is marked `Y` in `CT0068`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0010

  @enforce_keys [:header, :participant_id, :account_id, :member_account_status]
  defstruct [:header, :participant_id, :account_id, :member_account_status]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          participant_id: String.t(),
          account_id: String.t(),
          member_account_status: String.t()
        }

  @template CT0010.build_template([
              {:participant_id, :required},
              {:account_id, :required},
              {:member_account_status, :required}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses an `IMRP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "IMRP",
             versions: [1],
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
          sub_message_type: "IMRP",
          version: 1,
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
