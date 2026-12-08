defmodule FtDexParser.Messages.NTTQ do
  @moduledoc """
  Parser and struct for `NTTQ` (version `001`) — Term DBV Transaction Retrieve Request
  (Template `CT0215`, Chapter 11.4.7 of FTDex V29.0).

  Initiates `NTTP` responses listing transactions associated with an original Term DBV (`TDO`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0031

  @enforce_keys [:header]
  defstruct [
    :header,
    :origin_transaction_id,
    :origin_transaction_reference,
    :selection_date_from,
    :selection_date_to,
    :selection_inactive_returns
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          origin_transaction_id: String.t() | nil,
          origin_transaction_reference: String.t() | nil,
          selection_date_from: Date.t() | nil,
          selection_date_to: Date.t() | nil,
          selection_inactive_returns: boolean() | nil
        }

  @template CT0031.build_template([
              {:origin_transaction_id, :optional},
              {:origin_transaction_reference, :optional},
              {:selection_date_from, :optional},
              {:selection_date_to, :optional},
              {:selection_inactive_returns, :optional}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses an `NTTQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "NTTQ",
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
          sub_message_type: "NTTQ",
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
