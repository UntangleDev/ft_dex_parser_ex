defmodule FtDexParser.Messages.GCCQ do
  @moduledoc """
  Parser and struct for `GCCQ` (versions `001` and `002`) — CCP Clearing Request
  (Template `CT0055`, Chapter 6.4.2 / 6.4.4 of FTDex V29.0).

  Initiates `GCCP` (`001` or `002`) responses listing participants clearing trades through `ccp_id` on `trade_system_of_origin`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0007

  @enforce_keys [:header, :ccp_id, :trade_system_of_origin]
  defstruct [:header, :ccp_id, :trade_system_of_origin]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          ccp_id: String.t(),
          trade_system_of_origin: String.t()
        }

  @template CT0007.build_template([
              {:ccp_id, :required},
              {:trade_system_of_origin, :required}
            ])

  @doc false
  def __template__(version) when version in [1, 2], do: @template

  @doc """
  Parses a `GCCQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "GCCQ",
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
          sub_message_type: "GCCQ",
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
