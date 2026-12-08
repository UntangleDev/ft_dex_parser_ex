defmodule FtDexParser.Messages.JCUQ do
  @moduledoc """
  Parser and struct for `JCUQ` (version `001`) — Cap Usage Retrieve Request
  (Template `CT0011`, Chapter 8.2.12 of FTDex V29.0).

  Initiates `JCUP` responses showing cap usage across liquidity earmark cycles for `selection_date` (`:79:/ESEL/`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0011

  @enforce_keys [:header, :selection_date]
  defstruct [:header, :cap_name, :participant_id, :bank_id, :selection_date]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          cap_name: String.t() | nil,
          participant_id: String.t() | nil,
          bank_id: String.t() | nil,
          selection_date: Date.t()
        }

  @template CT0011.build_template([
              {:cap_name, :optional},
              {:participant_id, :optional},
              {:bank_id, :optional},
              {:selection_date, :required}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `JCUQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "JCUQ",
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
      {:ok, struct!(__MODULE__, Map.put(attrs, :header, header))}
    end
  end

  Compiler.defbody(:parse_body, @template)

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "JCUQ",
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
