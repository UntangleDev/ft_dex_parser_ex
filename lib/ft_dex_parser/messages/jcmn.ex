defmodule FtDexParser.Messages.JCMN do
  @moduledoc """
  Parser and struct for `JCMN` (version `001`) — CMA Details Input
  (Template `CT0012`, Chapter 8.3.1 of FTDex V29.0).

  Creates and activates a Cash Memorandum Account (CMA) for a unique currency and payment type combination.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0011

  @enforce_keys [
    :header,
    :currency_code,
    :payment_type,
    :cash_memorandum_account_name,
    :bank_id,
    :cap_name,
    :postings_available
  ]
  defstruct [
    :header,
    :currency_code,
    :payment_type,
    :cash_memorandum_account_name,
    :bank_id,
    :cap_name,
    :postings_available
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          currency_code: String.t(),
          payment_type: String.t(),
          cash_memorandum_account_name: String.t(),
          bank_id: String.t(),
          cap_name: String.t(),
          postings_available: boolean()
        }

  @template CT0011.build_template([
              {:currency_code, :required},
              {:payment_type, :required},
              {:cash_memorandum_account_name, :required},
              {:bank_id, :required},
              {:cap_name, :required},
              {:postings_available, :required}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `JCMN` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "JCMN",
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
          sub_message_type: "JCMN",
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
