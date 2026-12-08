defmodule FtDexParser.Messages.KMRA do
  @moduledoc """
  Parser and struct for `KMRA` (version `001`) — Meeting Results Amend Request
  (Template `CT0076`, Chapter 9.5.3 of FTDex V29.0).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0075
  alias FtDexParser.Messages.CT0075.ResolutionResult

  @enforce_keys [:header, :announcement_reference_number, :resolution_results]
  defstruct [:header, :announcement_reference_number, resolution_results: []]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          announcement_reference_number: String.t(),
          resolution_results: [ResolutionResult.t()]
        }

  @template CT0075.build_template([
              {:announcement_reference_number, :required},
              {:block, :resolution_results, 1,
               [
                 {:resolution_number, :required},
                 {:resolution_result, :required_nullable},
                 {:total_votes_for, :optional},
                 {:total_votes_against, :optional},
                 {:total_votes_withheld, :optional}
               ]}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `KMRA` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "KMRA",
             versions: [1],
             direction: :request,
             participant_id: :required,
             line: fallback_line
           ),
         {:ok, attrs} <-
           Template.parse(body_fields, @template,
             item_number: header.item_number,
             fallback_line: fallback_line
           ) do
      {:ok,
       struct!(
         __MODULE__,
         attrs
         |> Map.put(:header, header)
         |> CT0075.cast_blocks([:resolution_results])
       )}
    end
  end

  Compiler.defbody(:parse_body, @template,
    blocks: %{resolution_results: {:struct, ResolutionResult}}
  )

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "KMRA",
          version: 1,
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
