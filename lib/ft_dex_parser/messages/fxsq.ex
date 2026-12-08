defmodule FtDexParser.Messages.FXSQ do
  @moduledoc """
  Parser and struct for `FXSQ` (version `002`) — Security Cross Border Link Request
  (Template `CT0049`, Chapter 5.3.2 of FTDex V29.0).

  Initiates `FXSP` responses for securities eligible under CREST cross-border protocols.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0001

  @enforce_keys [:header]
  defstruct [:header, :issuer_csd, :correspondent_csd, :cross_border_protocol]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          issuer_csd: String.t() | nil,
          correspondent_csd: String.t() | nil,
          cross_border_protocol: String.t() | nil
        }

  @template CT0001.build_template([
              {:issuer_csd, :optional},
              {:correspondent_csd, :optional},
              {:cross_border_protocol, :optional}
            ])

  @doc false
  def __template__(2), do: @template

  @doc """
  Parses an `FXSQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "FXSQ",
             versions: [2],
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
          sub_message_type: "FXSQ",
          version: 2,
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
