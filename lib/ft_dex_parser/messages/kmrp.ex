defmodule FtDexParser.Messages.KMRP do
  @moduledoc """
  Parser and struct for `KMRP` (version `001`) — Meeting Results Details
  Response (Template `CT0076`, Chapter 9.5.6 of FTDex V29.0).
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
                 {:resolution_result, :optional},
                 {:total_votes_for, :optional},
                 {:total_votes_against, :optional},
                 {:total_votes_withheld, :optional}
               ]}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses a `KMRP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "KMRP",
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
          sub_message_type: "KMRP",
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
