defmodule FtDexParser.Messages.HPIA do
  @moduledoc """
  Parser and struct for `HPIA` (version `001`) — Proxy Instruction Investor
  Details Amend Request (Template `CT0009`, Chapter 27.2.3 of FTDex V29.0).

  Allows a Member or Voting Service Provider to amend or delete investor name
  and address sets associated with a Proxy Instruction. The `investor_details`
  repeating block is optional (`0+` `%FtDexParser.Messages.CT0018.Investor{}`
  items, terminated by a mandatory `:18A:` block count); sending `:18A:0`
  deletes all investor details for the proxy instruction (Section 27.2.3.5).

  Per Section 27.2.3.3, CREST requires either `proxy_instruction_id` or
  `proxy_instruction_reference` to identify the associated proxy instruction.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0018
  alias FtDexParser.Messages.CT0018.Investor

  @enforce_keys [:header, :investor_details]
  defstruct [
    :header,
    :proxy_instruction_id,
    :proxy_instruction_reference,
    investor_details: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          proxy_instruction_id: String.t() | nil,
          proxy_instruction_reference: String.t() | nil,
          investor_details: [Investor.t()]
        }

  @template [
    {{"79", "IPII"}, :proxy_instruction_id, :optional, {:max_an, 10}},
    {{"79", "UPIF"}, :proxy_instruction_reference, :optional, {:max_W, 16}},
    {:block, :investor_details, 0, CT0018.investor_item_template()}
  ]

  defdelegate investor_types(), to: CT0018

  @doc """
  Parses an `HPIA` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "HPIA",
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
          sub_message_type: "HPIA",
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
