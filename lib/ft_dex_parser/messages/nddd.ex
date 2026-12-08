defmodule FtDexParser.Messages.NDDD do
  @moduledoc """
  Parser and struct for `NDDD` (version `001`) — DBV Delete
  (Template `CT0031`, Chapter 11.2.3 of FTDex V29.0).

  Deletes an unsettled DBV, TDO, or Term DBV Adjustment (TDA) instruction identified by `dbv_id` or `dbv_reference`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0031

  @enforce_keys [:header]
  defstruct [:header, :dbv_id, :dbv_reference]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          dbv_id: String.t() | nil,
          dbv_reference: String.t() | nil
        }

  @template CT0031.build_template([
              {:dbv_id, :optional},
              {:dbv_reference, :optional}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses an `NDDD` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "NDDD",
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
          sub_message_type: "NDDD",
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
