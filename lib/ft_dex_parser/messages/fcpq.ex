defmodule FtDexParser.Messages.FCPQ do
  @moduledoc """
  Parser and struct for `FCPQ` (version `001`) — CCP Security Prices Request
  (Template `CT0063`, Chapter 5.6.2 of FTDex V29.0).

  Initiates `FCPP` responses for security prices supplied by a Central Counterparty (`ccp_id`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0001

  @enforce_keys [:header, :ccp_id]
  defstruct [:header, :ccp_id, :ccp_security_price_date, :isin]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          ccp_id: String.t(),
          ccp_security_price_date: Date.t() | nil,
          isin: String.t() | nil
        }

  @template CT0001.build_template([
              {:ccp_id, :required},
              {:ccp_security_price_date, :optional},
              {:isin, :optional}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses an `FCPQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "FCPQ",
             versions: [1],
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
          sub_message_type: "FCPQ",
          version: 1,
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
