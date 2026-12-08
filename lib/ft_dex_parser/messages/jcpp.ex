defmodule FtDexParser.Messages.JCPP do
  @moduledoc """
  Parser and struct for `JCPP` (versions `002` and `003`) — Cap Details Response
  (Template `CT0011`, Chapter 8.2.8 / 8.2.10 of FTDex V29.0).

  Returned by CREST in response to `JCPQ` (`002` or `003`). Version `003` adds mandatory `repo_limit` (`:79:/VRPL/`).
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
    :secured_limit,
    :unsecured_limit,
    :current_position,
    :repo_value,
    :cap_status,
    :effective_date,
    :margined_stock_value
  ]
  defstruct [
    :header,
    :cap_name,
    :participant_id,
    :bank_id,
    :currency_code,
    :secured_limit,
    :unsecured_limit,
    :current_position,
    :repo_value,
    :cap_status,
    :effective_date,
    :margined_stock_value,
    :repo_limit
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          cap_name: String.t(),
          participant_id: String.t(),
          bank_id: String.t(),
          currency_code: String.t(),
          secured_limit: Decimal.t(),
          unsecured_limit: Decimal.t(),
          current_position: Decimal.t(),
          repo_value: Money.t(),
          cap_status: String.t(),
          effective_date: Date.t(),
          margined_stock_value: Decimal.t(),
          repo_limit: Decimal.t() | nil
        }

  @template_v2 CT0011.build_template([
                 {:cap_name, :required},
                 {:participant_id, :required},
                 {:bank_id, :required},
                 {:currency_code, :required},
                 {:secured_limit, :required},
                 {:unsecured_limit, :required},
                 {:current_position, :required},
                 {:repo_value, :required},
                 {:cap_status, :required},
                 {:effective_date, :required},
                 {:margined_stock_value, :required}
               ])

  @template_v3 CT0011.build_template([
                 {:cap_name, :required},
                 {:participant_id, :required},
                 {:bank_id, :required},
                 {:currency_code, :required},
                 {:secured_limit, :required},
                 {:unsecured_limit, :required},
                 {:current_position, :required},
                 {:repo_value, :required},
                 {:cap_status, :required},
                 {:effective_date, :required},
                 {:margined_stock_value, :required},
                 {:repo_limit, :required}
               ])

  @doc false
  def __template__(2), do: @template_v2
  def __template__(3), do: @template_v3

  @doc """
  Parses a `JCPP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "JCPP",
             versions: [2, 3],
             direction: :response,
             participant_id: :required,
             line: fallback_line
           ),
         template = __template__(header.version),
         {:ok, attrs} <-
           Template.parse(body_fields, template,
             item_number: header.item_number,
             fallback_line: fallback_line
           ) do
      {:ok, struct!(__MODULE__, Map.put(attrs, :header, header))}
    end
  end

  Compiler.defbody(:parse_body_v2, @template_v2)
  Compiler.defbody(:parse_body_v3, @template_v3)

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "JCPP",
          version: 2,
          item_response_number: rsq,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) and not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v2(header, bin, line)
  end

  def parse_bin(
        %CrestHeader{
          sub_message_type: "JCPP",
          version: 3,
          item_response_number: rsq,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) and not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v3(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
