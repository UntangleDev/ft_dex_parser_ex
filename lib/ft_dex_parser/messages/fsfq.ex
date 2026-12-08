defmodule FtDexParser.Messages.FSFQ do
  @moduledoc """
  Parser and struct for `FSFQ` (version `014`) — Security Full Details Request
  (Template `CT0001`, Chapter 5.2.6 of FTDex V29.0).

  Initiates `FSFP` responses for a single security (`isin`), a `security_category_id`, or an MMI (`mmi_issue_reference` and `mmi_primary_issuer_id`). Selection combinations (Section 5.2.6.2) are enforced server-side by CREST.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0001

  @enforce_keys [:header]
  defstruct [:header, :isin, :security_category_id, :mmi_issue_reference, :mmi_primary_issuer_id]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          isin: String.t() | nil,
          security_category_id: String.t() | nil,
          mmi_issue_reference: String.t() | nil,
          mmi_primary_issuer_id: String.t() | nil
        }

  @template CT0001.build_template([
              {:isin, :optional},
              {:security_category_id, :optional},
              {:mmi_issue_reference, :optional},
              {:mmi_primary_issuer_id, :optional}
            ])

  @doc false
  def __template__(14), do: @template

  @doc """
  Parses an `FSFQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "FSFQ",
             versions: [14],
             direction: :request,
             participant_id: :optional,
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
          sub_message_type: "FSFQ",
          version: 14,
          item_response_number: nil
        } = header,
        bin,
        line
      ) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
