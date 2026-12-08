defmodule FtDexParser.Messages.JCMA do
  @moduledoc """
  Parser and struct for `JCMA` (version `001`) — CMA Details Amend
  (Template `CT0012`, Chapter 8.3.2 of FTDex V29.0).

  Amends an active CMA's name, bank, cap, or `postings_available` flag.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0011

  @enforce_keys [:header, :currency_code, :payment_type]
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
          cash_memorandum_account_name: String.t() | nil,
          bank_id: String.t() | nil,
          cap_name: String.t() | nil,
          postings_available: boolean() | nil
        }

  @template CT0011.build_template([
              {:currency_code, :required},
              {:payment_type, :required},
              {:cash_memorandum_account_name, :optional},
              {:bank_id, :optional},
              {:cap_name, :optional},
              {:postings_available, :optional}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `JCMA` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "JCMA",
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
          sub_message_type: "JCMA",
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
