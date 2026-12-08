defmodule FtDexParser.Messages.KVCQ do
  @moduledoc """
  Parser and struct for `KVCQ` (version `001`) — Execution Confirmation Request
  (Template `CT0231`, Chapter 9.11 of FTDex V29.0).

  Selects one or more execution confirmations (`1+`
  `%FtDexParser.Messages.CT0083.Selection{}`); both `:79:/IPII/` and
  `:79:/UPIF/` tags are `M/N` per occurrence.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0083
  alias FtDexParser.Messages.CT0083.Selection

  @enforce_keys [:header, :selections]
  defstruct [:header, selections: []]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          selections: [Selection.t()]
        }

  @template [CT0083.selection_block()]

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `KVCQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "KVCQ",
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
      {:ok,
       struct!(
         __MODULE__,
         attrs
         |> Map.put(:header, header)
         |> CT0083.cast_blocks([:selections])
       )}
    end
  end

  Compiler.defbody(:parse_body, @template, blocks: %{selections: {:struct, Selection}})

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "KVCQ",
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
