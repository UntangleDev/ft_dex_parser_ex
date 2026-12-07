defmodule FtDexParser.Messages.ASCD do
  @moduledoc """
  Parser and struct for `ASCD` (version `001`) — Certificate Delete (Template
  `CT0019`, Chapter 15.2.4 of FTDex V29.0).

  Deletes certificate details entered incorrectly for a stock deposit prior to
  counter acceptance. Per Section 15.2.4, CREST requires either
  `transaction_id` or `transaction_reference`, identifying the certificate via
  the combination of `certificate_number` and `registrars_account_folio_number`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [:header]
  defstruct [
    :header,
    :transaction_id,
    :transaction_reference,
    :certificate_number,
    :registrars_account_folio_number
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_id: String.t() | nil,
          transaction_reference: String.t() | nil,
          certificate_number: String.t() | nil,
          registrars_account_folio_number: String.t() | nil
        }

  @template [
    {{"79", "ITXN"}, :transaction_id, :optional, {:max_an, 16}},
    {{"20", nil}, :transaction_reference, :optional, {:max_Q, 16}},
    {{"35E", nil}, :certificate_number, :optional, {:max_x, 12}},
    {{"35F", nil}, :registrars_account_folio_number, :optional, {:max_x, 25}}
  ]

  @doc """
  Parses an `ASCD` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ASCD",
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
          sub_message_type: "ASCD",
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
