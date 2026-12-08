defmodule FtDexParser.Messages.GIEP do
  @moduledoc """
  Parser and struct for `GIEP` (version `001`) — MMI Issuers Response
  (Template `CT0201`, Chapter 6.7.7 of FTDex V29.0).

  Returned by CREST in response to `GIEQ` with MMI Issuer details and status.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0007

  @enforce_keys [:header, :mmi_issuer_id, :mmi_issuer_name, :mmi_issuer_status]
  defstruct [:header, :mmi_issuer_id, :mmi_issuer_name, :mmi_issuer_status]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          mmi_issuer_id: String.t(),
          mmi_issuer_name: String.t(),
          mmi_issuer_status: String.t()
        }

  @template CT0007.build_template([
              {:mmi_issuer_id, :required},
              {:mmi_issuer_name, :required},
              {:mmi_issuer_status, :required}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `GIEP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "GIEP",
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
          sub_message_type: "GIEP",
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
