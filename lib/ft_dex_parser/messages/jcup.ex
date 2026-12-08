defmodule FtDexParser.Messages.JCUP do
  @moduledoc """
  Parser and struct for `JCUP` (version `001`) — Cap Usage Retrieve Response
  (Template `CT0011`, Chapter 8.2.13 of FTDex V29.0).

  Returned by CREST in response to `JCUQ` with cap position, repo value, margined stock value, signed headroom, and timestamp.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.CT0011

  @enforce_keys [
    :header,
    :cap_name,
    :participant_id,
    :bank_id,
    :currency_code,
    :current_position,
    :repo_value,
    :margined_stock_value,
    :headroom,
    :cap_position_timestamp
  ]
  defstruct [
    :header,
    :cap_name,
    :participant_id,
    :bank_id,
    :currency_code,
    :current_position,
    :repo_value,
    :margined_stock_value,
    :headroom,
    :cap_position_timestamp
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          cap_name: String.t(),
          participant_id: String.t(),
          bank_id: String.t(),
          currency_code: String.t(),
          current_position: Decimal.t(),
          repo_value: Money.t(),
          margined_stock_value: Decimal.t(),
          headroom: Decimal.t(),
          cap_position_timestamp: NaiveDateTime.t()
        }

  @template CT0011.build_template([
              {:cap_name, :required},
              {:participant_id, :required},
              {:bank_id, :required},
              {:currency_code, :required},
              {:current_position, :required},
              {:repo_value, :required},
              {:margined_stock_value, :required},
              {:headroom, :required},
              {:cap_position_timestamp, :required}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `JCUP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "JCUP",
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
          sub_message_type: "JCUP",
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
