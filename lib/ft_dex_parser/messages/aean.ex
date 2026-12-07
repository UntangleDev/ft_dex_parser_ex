defmodule FtDexParser.Messages.AEAN do
  @moduledoc """
  Parser and struct for `AEAN` (version `001`) — Receiving Agent Accept
  (Template `CT0067`, Chapter 15.6.2 of FTDex V29.0).

  Allows a receiving (escrow) agent controlling stock in escrow to permit a
  change of election or withdrawal requested via `AESN`. Contains a mandatory
  repeating block (`1+` `:79:/ITXN/` transaction IDs) terminated by `:18A:`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  @enforce_keys [:header, :transaction_ids]
  defstruct [:header, transaction_ids: []]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_ids: [String.t()]
        }

  @item_template [
    {{"79", "ITXN"}, :transaction_id, :required, {:max_an, 16}}
  ]

  @template [
    {:block, :transaction_ids, 1, @item_template}
  ]

  @doc """
  Parses an `AEAN` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "AEAN",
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
        |> Map.update!(:transaction_ids, &Enum.map(&1, fn %{transaction_id: id} -> id end))

      {:ok, struct!(__MODULE__, attrs)}
    end
  end

  Compiler.defbody(:parse_body, @template,
    blocks: %{
      transaction_ids: {:unwrap, :transaction_id}
    }
  )

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "AEAN",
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
