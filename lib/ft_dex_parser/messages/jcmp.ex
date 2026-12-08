defmodule FtDexParser.Messages.JCMP do
  @moduledoc """
  Parser and struct for `JCMP` (version `001`) — CMA Details Response
  (Template `CT0012`, Chapter 8.3.4 of FTDex V29.0).

  Returned by CREST in response to `JCMQ` with static data for an active CMA.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0011

  @enforce_keys [
    :header,
    :participant_id,
    :currency_code,
    :payment_type,
    :cash_memorandum_account_name,
    :bank_id,
    :cap_name,
    :postings_available,
    :cma_status
  ]
  defstruct [
    :header,
    :participant_id,
    :currency_code,
    :payment_type,
    :cash_memorandum_account_name,
    :bank_id,
    :cap_name,
    :postings_available,
    :cma_status
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          participant_id: String.t(),
          currency_code: String.t(),
          payment_type: String.t(),
          cash_memorandum_account_name: String.t(),
          bank_id: String.t(),
          cap_name: String.t(),
          postings_available: boolean(),
          cma_status: String.t()
        }

  @template CT0011.build_template([
              {:participant_id, :required},
              {:currency_code, :required},
              {:payment_type, :required},
              {:cash_memorandum_account_name, :required},
              {:bank_id, :required},
              {:cap_name, :required},
              {:postings_available, :required},
              {:cma_status, :required}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `JCMP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "JCMP",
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
          sub_message_type: "JCMP",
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
