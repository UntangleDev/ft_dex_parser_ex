defmodule FtDexParser.Messages.FSPQ do
  @moduledoc """
  Parser and struct for `FSPQ` (version `003`) — Security Price Request
  (Template `CT0001`, Chapter 5.2.4 of FTDex V29.0).

  Initiates `FSPP` responses for every security in the specified `security_category_id` (`:79:/CSCI/`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0001

  @enforce_keys [:header, :security_category_id]
  defstruct [:header, :security_category_id]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          security_category_id: String.t()
        }

  @template CT0001.build_template([
              {:security_category_id, :required}
            ])

  @doc false
  def __template__(3), do: @template

  @doc """
  Parses an `FSPQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "FSPQ",
             versions: [3],
             direction: :request,
             participant_id: :forbidden,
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
          sub_message_type: "FSPQ",
          version: 3,
          item_response_number: nil,
          function_participant_id: nil,
          data_participant_id: nil
        } = header,
        bin,
        line
      ) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
