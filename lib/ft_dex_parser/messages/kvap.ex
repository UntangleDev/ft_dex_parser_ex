defmodule FtDexParser.Messages.KVAP do
  @moduledoc """
  Parser and struct for `KVAP` (version `001`) — Voting Service Provider Member Account Response
  (Template `CT0078`, Chapter 7.7.3 of FTDex V29.0).

  Returned by CREST in response to `KVAQ` listing member accounts for which the enquiring voting service provider acts.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0010

  @enforce_keys [:header, :participant_id]
  defstruct [:header, :participant_id, :account_id]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          participant_id: String.t(),
          account_id: String.t() | nil
        }

  @template CT0010.build_template([
              {:participant_id, :required},
              {:account_id, :required_nullable}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `KVAP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "KVAP",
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
          sub_message_type: "KVAP",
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
