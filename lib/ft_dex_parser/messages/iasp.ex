defmodule FtDexParser.Messages.IASP do
  @moduledoc """
  Parser and struct for `IASP` (version `001`) — Auto Splitting Options Response
  (Template `CT0208`, Chapter 7.8.3 of FTDex V29.0).

  Returned by CREST in response to `IASQ` with auto splitting option details and optional `minimum_split_value`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.CT0010

  @enforce_keys [:header, :auto_split]
  defstruct [:header, :account_id, :auto_split, :minimum_split_value]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          account_id: String.t() | nil,
          auto_split: boolean(),
          minimum_split_value: Money.t() | nil
        }

  @template CT0010.build_template([
              {:account_id, :required_nullable},
              {:auto_split, :required},
              {:minimum_split_value, :optional}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses an `IASP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "IASP",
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
          sub_message_type: "IASP",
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
