defmodule FtDexParser.Messages.FMIQ do
  @moduledoc """
  Parser and struct for `FMIQ` (version `003`) — MMI Issuance Details Request
  (Template `CT0200`, Chapter 5.8.6 of FTDex V29.0).

  Sent by an issuing or paying agent `IPA` to initiate `FMIP` responses containing original MMI issuance details.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0001

  @enforce_keys [:header]
  defstruct [:header, :isin, :mmi_issue_reference, :mmi_primary_issuer_id]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          isin: String.t() | nil,
          mmi_issue_reference: String.t() | nil,
          mmi_primary_issuer_id: String.t() | nil
        }

  @template CT0001.build_template([
              {:isin, :optional},
              {:mmi_issue_reference, :optional},
              {:mmi_primary_issuer_id, :optional}
            ])

  @doc false
  def __template__(3), do: @template

  @doc """
  Parses an `FMIQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "FMIQ",
             versions: [3],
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
          sub_message_type: "FMIQ",
          version: 3,
          item_response_number: nil,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(fpi) and not is_nil(dpi) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
