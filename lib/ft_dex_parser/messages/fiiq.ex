defmodule FtDexParser.Messages.FIIQ do
  @moduledoc """
  Parser and struct for `FIIQ` (version `001`) — Issuer Security Details Request
  (Template `CT0088`, Chapter 5.7.2 of FTDex V29.0).

  Sent by an `IPA` participant to initiate `FIIP` responses listing MMI securities for `mmi_primary_issuer_id`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0001

  @enforce_keys [:header, :mmi_primary_issuer_id]
  defstruct [:header, :mmi_primary_issuer_id]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          mmi_primary_issuer_id: String.t()
        }

  @template CT0001.build_template([
              {:mmi_primary_issuer_id, :required}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses an `FIIQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "FIIQ",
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
          sub_message_type: "FIIQ",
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
