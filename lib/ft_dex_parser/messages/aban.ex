defmodule FtDexParser.Messages.ABAN do
  @moduledoc """
  Parser and struct for `ABAN` (version `002`) — Buyer Accept Input (Template
  `CT0028`, Chapter 15.3.4 of FTDex V29.0).

  Allows the participant receiving stock in a Residual (`ARTN`) transaction to
  accept transfer forms and certificates forwarded directly without first
  passing through a CREST CCSS counter.

  Contains a mandatory repeating block (`1+` `%ABAN.Acceptance{}` items)
  terminated by `:18A:`. Both `:79:/ITXN/` and `:79:/NSRN/` are marked `M/N` —
  both tags must be sent for each occurrence, and either may be empty (`nil`).
  Per Section 15.3.4.3, CREST expects at least one of `transaction_id` or
  `stock_deposit_reference` to carry data in each occurrence.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  defmodule Acceptance do
    @moduledoc """
    Residual transaction acceptance occurrence within `ABAN` (`CT0028`).
    """

    defstruct [:transaction_id, :stock_deposit_reference]

    @type t :: %__MODULE__{
            transaction_id: String.t() | nil,
            stock_deposit_reference: String.t() | nil
          }
  end

  @enforce_keys [:header, :acceptances]
  defstruct [:header, acceptances: []]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          acceptances: [Acceptance.t()]
        }

  @item_template [
    {{"79", "ITXN"}, :transaction_id, :required_nullable, {:max_an, 16}},
    {{"79", "NSRN"}, :stock_deposit_reference, :required_nullable, {:max_X, 21}}
  ]

  @template [
    {:block, :acceptances, 1, @item_template}
  ]

  @doc """
  Parses an `ABAN` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ABAN",
             versions: [2],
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
        |> Map.update!(:acceptances, &Enum.map(&1, fn m -> struct!(Acceptance, m) end))

      {:ok, struct!(__MODULE__, attrs)}
    end
  end

  Compiler.defbody(:parse_body, @template,
    blocks: %{
      acceptances: {:struct, Acceptance}
    }
  )

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "ABAN",
          version: 2,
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
