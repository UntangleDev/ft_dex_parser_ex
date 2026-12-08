defmodule FtDexParser.Messages.NTAA do
  @moduledoc """
  Parser and struct for `NTAA` (version `001`) — Term DBV Adjustment Amend
  (Template `CT0215`, Chapter 11.4.4 of FTDex V29.0).

  Amends the `transaction_reference` or `priority` of an unsettled Term DBV Adjustment (TDA).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0031

  @enforce_keys [:header, :priority]
  defstruct [:header, :transaction_id, :transaction_reference, :priority]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_id: String.t() | nil,
          transaction_reference: String.t() | nil,
          priority: non_neg_integer()
        }

  @template CT0031.build_template([
              {:transaction_id, :optional},
              {:transaction_reference, :optional},
              {:priority, :required}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses an `NTAA` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "NTAA",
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
          sub_message_type: "NTAA",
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
