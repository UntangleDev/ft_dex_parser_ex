defmodule FtDexParser.Messages.JCBD do
  @moduledoc """
  Parser and struct for `JCBD` (version `001`) — Cap Bank Delete
  (Template `CT0011`, Chapter 8.2.6 of FTDex V29.0).

  Allows a payment bank to delete a forward-dated amendment to a cap identified by `cap_name`, `participant_id`, and `effective_date`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0011

  @enforce_keys [:header, :cap_name, :participant_id, :effective_date]
  defstruct [:header, :cap_name, :participant_id, :effective_date]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          cap_name: String.t(),
          participant_id: String.t(),
          effective_date: Date.t()
        }

  @template CT0011.build_template([
              {:cap_name, :required},
              {:participant_id, :required},
              {:effective_date, :required}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `JCBD` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "JCBD",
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
          sub_message_type: "JCBD",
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
