defmodule FtDexParser.Messages.GIRP do
  @moduledoc """
  Parser and struct for `GIRP` (version `001`) — IPA Relationship Response
  (Template `CT0201`, Chapter 6.7.5 of FTDex V29.0).

  Returned by CREST in response to `GIRQ` with an MMI Issuer relationship for the requesting IPA.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0007

  @enforce_keys [:header, :mmi_issuer_id, :mmi_issuer_name]
  defstruct [:header, :mmi_issuer_id, :mmi_issuer_name]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          mmi_issuer_id: String.t(),
          mmi_issuer_name: String.t()
        }

  @template CT0007.build_template([
              {:mmi_issuer_id, :required},
              {:mmi_issuer_name, :required}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `GIRP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "GIRP",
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
          sub_message_type: "GIRP",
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
