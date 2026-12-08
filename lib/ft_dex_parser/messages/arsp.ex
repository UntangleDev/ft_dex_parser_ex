defmodule FtDexParser.Messages.ARSP do
  @moduledoc """
  Parser and struct for `ARSP` (version `001`) — Transaction Report Status Change
  Response (Template `CT0210`, Chapter 30.6 of FTDex V29.0).

  Returned by CREST in response to `ARSQ` or via the file changes mechanism
  (`CT0014`) whenever a transaction report status becomes rejected by CREST or
  by the FCA.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0212

  @enforce_keys [
    :header,
    :transaction_reference_number,
    :fca_report_status,
    :transaction_report_status,
    :status_changed_timestamp
  ]
  defstruct [
    :header,
    :transaction_reference_number,
    :fca_report_status,
    :transaction_report_status,
    :status_changed_timestamp
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_reference_number: String.t(),
          fca_report_status: String.t(),
          transaction_report_status: String.t(),
          status_changed_timestamp: NaiveDateTime.t()
        }

  @template CT0212.build_template([
              {:transaction_reference_number, :required},
              {:fca_report_status, :required},
              {:transaction_report_status, :required},
              {:status_changed_timestamp, :required}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses an `ARSP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ARSP",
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
          sub_message_type: "ARSP",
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
