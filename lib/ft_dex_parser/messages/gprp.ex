defmodule FtDexParser.Messages.GPRP do
  @moduledoc """
  Parser and struct for `GPRP` (version `002`) — Registrars Participant Response
  (Template `CT0007`, Chapter 6.2.11 of FTDex V29.0).

  Returned by CREST in response to `GPRQ` with registered name(s) (`investor_details`, `1+` `%FtDexParser.Messages.CT0007.InvestorName{}`) and address of a stock-holding participant.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0007
  alias FtDexParser.Messages.CT0007.InvestorName

  @enforce_keys [:header, :participant_id, :address_line_1, :dividend_mandate, :investor_details]
  defstruct [
    :header,
    :participant_id,
    :address_line_1,
    :address_line_2,
    :address_line_3,
    :address_line_4,
    :address_line_5,
    :post_code,
    :country_of_addressee,
    :dividend_mandate,
    investor_details: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          participant_id: String.t(),
          address_line_1: String.t(),
          address_line_2: String.t() | nil,
          address_line_3: String.t() | nil,
          address_line_4: String.t() | nil,
          address_line_5: String.t() | nil,
          post_code: String.t() | nil,
          country_of_addressee: String.t() | nil,
          dividend_mandate: String.t(),
          investor_details: [InvestorName.t()]
        }

  @template CT0007.build_template([
              {:participant_id, :required},
              {:block, :investor_details, 1,
               [
                 {:investor_type, :required},
                 {:name_investor, :required}
               ]},
              {:address_line_1, :required},
              {:address_line_2, :optional},
              {:address_line_3, :optional},
              {:address_line_4, :optional},
              {:address_line_5, :optional},
              {:post_code, :optional},
              {:country_of_addressee, :optional},
              {:dividend_mandate, :required}
            ])

  @doc false
  def __template__(2), do: @template

  @doc """
  Parses a `GPRP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "GPRP",
             versions: [2],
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
         attrs |> Map.put(:header, header) |> CT0007.cast_blocks([:investor_details])
       )}
    end
  end

  Compiler.defbody(:parse_body, @template, blocks: %{investor_details: {:struct, InvestorName}})

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "GPRP",
          version: 2,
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
