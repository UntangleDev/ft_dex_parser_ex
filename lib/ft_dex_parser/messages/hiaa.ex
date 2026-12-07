defmodule FtDexParser.Messages.HIAA do
  @moduledoc """
  Parser and struct for `HIAA` (version `001`) — Investor Accept (Template
  `CT0009`, Chapter 27.2.2 of FTDex V29.0).

  Allows purchasers of unit trusts to input, amend, or delete investor name and
  address sets attached to a residual transaction prior to settlement. The
  `investor_details` repeating block is optional (`0+`
  `%FtDexParser.Messages.CT0018.Investor{}` items, terminated by a mandatory
  `:18A:` block count); sending `:18A:0` deletes all investor details for the
  transaction (Section 27.2.2.4).

  Per Section 27.2.2.2, CREST requires either `transaction_id` or
  `transaction_reference` to identify the associated residual transaction.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0018
  alias FtDexParser.Messages.CT0018.Investor

  @enforce_keys [:header, :investor_details]
  defstruct [
    :header,
    :transaction_id,
    :transaction_reference,
    investor_details: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_id: String.t() | nil,
          transaction_reference: String.t() | nil,
          investor_details: [Investor.t()]
        }

  @template [
    {{"79", "ITXN"}, :transaction_id, :optional, {:max_an, 16}},
    {{"20", nil}, :transaction_reference, :optional, {:max_Q, 16}},
    {:block, :investor_details, 0, CT0018.investor_item_template()}
  ]

  defdelegate investor_types(), to: CT0018

  @doc """
  Parses an `HIAA` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "HIAA",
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
      attrs =
        attrs
        |> Map.put(:header, header)
        |> Map.update!(:investor_details, &Enum.map(&1, fn m -> struct!(Investor, m) end))

      {:ok, struct!(__MODULE__, attrs)}
    end
  end

  Compiler.defbody(:parse_body, @template,
    blocks: %{
      investor_details: {:struct, Investor}
    }
  )

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "HIAA",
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
