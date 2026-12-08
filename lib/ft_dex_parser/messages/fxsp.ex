defmodule FtDexParser.Messages.FXSP do
  @moduledoc """
  Parser and struct for `FXSP` (version `002`) — Security Cross Border Link Response
  (Template `CT0049`, Chapter 5.3.3 of FTDex V29.0).

  Returned by CREST in response to `FXSQ` identifying securities eligible for the requested cross-border protocols.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0001

  @enforce_keys [:header, :isin, :issuer_csd, :correspondent_csd, :cross_border_protocol]
  defstruct [:header, :isin, :issuer_csd, :correspondent_csd, :cross_border_protocol]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          isin: String.t(),
          issuer_csd: String.t(),
          correspondent_csd: String.t(),
          cross_border_protocol: String.t()
        }

  @template CT0001.build_template([
              {:isin, :required},
              {:issuer_csd, :required},
              {:correspondent_csd, :required},
              {:cross_border_protocol, :required}
            ])

  @doc false
  def __template__(2), do: @template

  @doc """
  Parses an `FXSP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "FXSP",
             versions: [2],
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
          sub_message_type: "FXSP",
          version: 2,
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
