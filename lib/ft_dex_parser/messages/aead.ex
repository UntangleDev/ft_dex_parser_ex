defmodule FtDexParser.Messages.AEAD do
  @moduledoc """
  Parser and struct for `AEAD` (version `001`) — Receiving Agent Reject
  (Template `CT0067`, Chapter 15.6.3 of FTDex V29.0).

  Allows a receiving (escrow) agent controlling stock in escrow to reject a
  change of election or withdrawal requested via `AESN`, optionally attaching a
  `shared_note` (`:79:/DSHN/`, up to `200x`) visible to the original inputter.
  Contains a mandatory repeating block (`1+` `%AEAD.Rejection{}` items)
  terminated by `:18A:`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  defmodule Rejection do
    @moduledoc """
    Escrow adjustment rejection occurrence within `AEAD` (`CT0067`).
    """

    @enforce_keys [:transaction_id]
    defstruct [:transaction_id, :shared_note]

    @type t :: %__MODULE__{
            transaction_id: String.t(),
            shared_note: String.t() | nil
          }
  end

  @enforce_keys [:header, :rejections]
  defstruct [:header, rejections: []]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          rejections: [Rejection.t()]
        }

  @item_template [
    {{"79", "ITXN"}, :transaction_id, :required, {:max_an, 16}},
    {{"79", "DSHN"}, :shared_note, :optional, {:max_x, 200}}
  ]

  @template [
    {:block, :rejections, 1, @item_template}
  ]

  @doc """
  Parses an `AEAD` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "AEAD",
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
        |> Map.update!(:rejections, &Enum.map(&1, fn m -> struct!(Rejection, m) end))

      {:ok, struct!(__MODULE__, attrs)}
    end
  end

  Compiler.defbody(:parse_body, @template,
    blocks: %{
      rejections: {:struct, Rejection}
    }
  )

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "AEAD",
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
