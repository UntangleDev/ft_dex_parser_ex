defmodule FtDexParser.Messages.GTPP do
  @moduledoc """
  Parser and struct for `GTPP` (version `001`) — TSO Participant Response
  (Template `CT0074`, Chapter 6.6.3 of FTDex V29.0).

  Returned by CREST in response to `GTPQ` with TSO Participant to Settlement Firm relationships.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0007

  @enforce_keys [
    :header,
    :tso_participant_id,
    :trade_system_of_origin,
    :settlement_firm_id,
    :tso_participant_status
  ]
  defstruct [
    :header,
    :tso_participant_id,
    :trade_system_of_origin,
    :settlement_firm_id,
    :tso_participant_status
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          tso_participant_id: String.t(),
          trade_system_of_origin: String.t(),
          settlement_firm_id: String.t(),
          tso_participant_status: String.t()
        }

  @template CT0007.build_template([
              {:tso_participant_id, :required},
              {:trade_system_of_origin, :required},
              {:settlement_firm_id, :required},
              {:tso_participant_status, :required}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `GTPP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "GTPP",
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
          sub_message_type: "GTPP",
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
