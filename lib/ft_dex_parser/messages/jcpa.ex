defmodule FtDexParser.Messages.JCPA do
  @moduledoc """
  Parser and struct for `JCPA` (versions `001` and `002`) — Cap Details Amend
  (Template `CT0011`, Chapter 8.2.3–8.2.4 of FTDex V29.0).

  Amends cap limits (optionally forward-dated via `effective_date`). Version `002` adds nullable `repo_limit` (`:79:/VRPL/`, `O/P`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0011

  @enforce_keys [:header, :cap_name, :bank_id]
  defstruct [
    :header,
    :cap_name,
    :bank_id,
    :secured_limit,
    :unsecured_limit,
    :effective_date,
    :repo_limit
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          cap_name: String.t(),
          bank_id: String.t(),
          secured_limit: Decimal.t() | nil,
          unsecured_limit: Decimal.t() | nil,
          effective_date: Date.t() | nil,
          repo_limit: Decimal.t() | nil
        }

  @template_v1 CT0011.build_template([
                 {:cap_name, :required},
                 {:bank_id, :required},
                 {:secured_limit, :optional_nullable},
                 {:unsecured_limit, :optional_nullable},
                 {:effective_date, :optional}
               ])

  @template_v2 CT0011.build_template([
                 {:cap_name, :required},
                 {:bank_id, :required},
                 {:secured_limit, :optional_nullable},
                 {:unsecured_limit, :optional_nullable},
                 {:effective_date, :optional},
                 {:repo_limit, :optional_nullable}
               ])

  @doc false
  def __template__(1), do: @template_v1
  def __template__(2), do: @template_v2

  @doc """
  Parses a `JCPA` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "JCPA",
             versions: [1, 2],
             direction: :request,
             participant_id: :required,
             line: fallback_line
           ),
         template = __template__(header.version),
         {:ok, attrs} <-
           Template.parse(body_fields, template,
             item_number: header.item_number,
             fallback_line: fallback_line
           ) do
      {:ok, struct!(__MODULE__, Map.put(attrs, :header, header))}
    end
  end

  Compiler.defbody(:parse_body_v1, @template_v1)
  Compiler.defbody(:parse_body_v2, @template_v2)

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "JCPA",
          version: 1,
          item_response_number: nil,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v1(header, bin, line)
  end

  def parse_bin(
        %CrestHeader{
          sub_message_type: "JCPA",
          version: 2,
          item_response_number: nil,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v2(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
