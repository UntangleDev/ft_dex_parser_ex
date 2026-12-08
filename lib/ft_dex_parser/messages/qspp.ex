defmodule FtDexParser.Messages.QSPP do
  @moduledoc """
  Parser and struct for `QSPP` (version `001`) — Central Sponsor Details Response
  (Template `CT0071`, Chapter 6.5.3 of FTDex V29.0).

  Returned by CREST in response to `QSPQ` with Central Sponsor details.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0007

  @enforce_keys [:header, :central_sponsor_id, :trade_system_of_origin]
  defstruct [:header, :central_sponsor_id, :trade_system_of_origin, :ccp_id]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          central_sponsor_id: String.t(),
          trade_system_of_origin: String.t(),
          ccp_id: String.t() | nil
        }

  @template CT0007.build_template([
              {:central_sponsor_id, :required},
              {:trade_system_of_origin, :required},
              {:ccp_id, :optional}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `QSPP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "QSPP",
             versions: [1],
             direction: :response,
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
          sub_message_type: "QSPP",
          version: 1,
          item_response_number: rsq,
          function_participant_id: nil,
          data_participant_id: nil
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
