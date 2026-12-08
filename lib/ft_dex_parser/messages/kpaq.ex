defmodule FtDexParser.Messages.KPAQ do
  @moduledoc """
  Parser and struct for `KPAQ` (versions `001` and `002`) — Issuer's Agent Proxy
  Instruction Request (Template `CT0086`, Chapter 9.9 of FTDex V29.0).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0083

  @enforce_keys [:header, :issuers_agent_retrieval_status]
  defstruct [:header, :issuers_agent_retrieval_status]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          issuers_agent_retrieval_status: String.t()
        }

  @template CT0083.build_template([
              {:issuers_agent_retrieval_status, :required}
            ])

  @doc false
  def __template__(version) when version in [1, 2], do: @template

  @doc """
  Parses a `KPAQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "KPAQ",
             versions: [1, 2],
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
          sub_message_type: "KPAQ",
          version: version,
          item_response_number: nil,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when version in [1, 2] and not is_nil(fpi) and not is_nil(dpi) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
