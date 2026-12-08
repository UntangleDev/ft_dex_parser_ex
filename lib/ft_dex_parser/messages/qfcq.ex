defmodule FtDexParser.Messages.QFCQ do
  @moduledoc """
  Parser and struct for `QFCQ` (versions `023`, `024`, and `025`) — File Changes
  Request (Template `CT0014`, Chapter 25.2 of FTDex V29.0).

  Retrieves static (`S`), dynamic (`D`), registration (`R`), or Money Market
  Instrument (`M`) changes from CREST, optionally since `file_change_time`
  (`:79:/TFCT/`). Versions `023`–`025` share the same request wire layout and
  differ only in the response sub-message versions returned by CREST.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  # Annex A2.629 FILE CHANGE CATEGORY (:79:/CFCC/, 1a)
  @file_change_categories %{
    "D" => "Dynamic",
    "M" => "Money Market Instruments",
    "R" => "Registration",
    "S" => "Static"
  }

  @doc "Valid `:79:/CFCC/` file change category codes (Annex A2.629)."
  @spec file_change_categories() :: %{String.t() => String.t()}
  def file_change_categories, do: @file_change_categories

  @enforce_keys [:header, :file_change_category]
  defstruct [:header, :file_change_category, :file_change_time]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          file_change_category: String.t(),
          file_change_time: Time.t() | nil
        }

  @template [
    {{"79", "CFCC"}, :file_change_category, :required,
     {:enum, {:fixed_a, 1}, @file_change_categories}},
    {{"79", "TFCT"}, :file_change_time, :optional, :time}
  ]

  @doc false
  def __template__(version) when version in [23, 24, 25], do: @template

  @doc """
  Parses a `QFCQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "QFCQ",
             versions: [23, 24, 25],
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
          sub_message_type: "QFCQ",
          version: version,
          item_response_number: nil,
          function_participant_id: nil,
          data_participant_id: nil
        } = header,
        bin,
        line
      )
      when version in [23, 24, 25] do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
