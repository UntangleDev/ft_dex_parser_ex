defmodule FtDexParser.Messages.ATXQ do
  @moduledoc """
  Parser and struct for `ATXQ` (version `018`) — Transaction Request (Template
  `CT0023`, Chapter 10.3.2 of FTDex V29.0).

  Initiates Transaction Response (`ATXP` v018) messages for one or more
  transactions identified by `transaction_id` and/or `transaction_reference`.
  Contains a mandatory repeating block (`1+` `%ATXQ.Selection{}` items)
  terminated by `:18A:`. Both `:79:/ITXN/` and `:20:` are marked `M/N` — both
  tags must be included per occurrence, and either may be empty (`nil`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  defmodule Selection do
    @moduledoc """
    Transaction selection occurrence within `ATXQ` (`CT0023`).
    """

    defstruct [:transaction_id, :transaction_reference]

    @type t :: %__MODULE__{
            transaction_id: String.t() | nil,
            transaction_reference: String.t() | nil
          }
  end

  @enforce_keys [:header, :selections]
  defstruct [:header, selections: []]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          selections: [Selection.t()]
        }

  @item_template [
    {{"79", "ITXN"}, :transaction_id, :required_nullable, {:max_an, 16}},
    {{"20", nil}, :transaction_reference, :required_nullable, {:max_Q, 16}}
  ]

  @template [
    {:block, :selections, 1, @item_template}
  ]

  @doc """
  Parses an `ATXQ` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ATXQ",
             versions: [18],
             direction: :request,
             participant_id: :required,
             line: fallback_line
           ),
         {:ok, attrs} <-
           Template.parse(body_fields, @template,
             item_number: header.item_number,
             fallback_line: fallback_line
           ) do
      attrs =
        attrs
        |> Map.put(:header, header)
        |> Map.update!(:selections, &Enum.map(&1, fn m -> struct!(Selection, m) end))

      {:ok, struct!(__MODULE__, attrs)}
    end
  end

  Compiler.defbody(:parse_body, @template,
    blocks: %{
      selections: {:struct, Selection}
    }
  )

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "ATXQ",
          version: 18,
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
