defmodule FtDexParser.Messages.NTAN do
  @moduledoc """
  Parser and struct for `NTAN` (versions `001` and `002`) — Term DBV Adjustment Input
  (Template `CT0215`, Chapter 11.4.2–11.4.3 of FTDex V29.0).

  Inputs a Term DBV Adjustment (TDA) to amend base value sought and/or consideration. Version `002` adds optional `priority` (`:26E:`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Money, Template}
  alias FtDexParser.Messages.CT0031

  @enforce_keys [:header, :transaction_reference, :next_base_value_sought, :next_consideration]
  defstruct [
    :header,
    :origin_transaction_id,
    :origin_transaction_reference,
    :transaction_reference,
    :next_base_value_sought,
    :next_consideration,
    :priority
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          origin_transaction_id: String.t() | nil,
          origin_transaction_reference: String.t() | nil,
          transaction_reference: String.t(),
          next_base_value_sought: Money.t(),
          next_consideration: Money.t(),
          priority: non_neg_integer() | nil
        }

  @template_v1 CT0031.build_template([
                 {:origin_transaction_id, :optional},
                 {:origin_transaction_reference, :optional},
                 {:transaction_reference, :required},
                 {:next_base_value_sought, :required},
                 {:next_consideration, :required}
               ])

  @template_v2 CT0031.build_template([
                 {:origin_transaction_id, :optional},
                 {:origin_transaction_reference, :optional},
                 {:transaction_reference, :required},
                 {:next_base_value_sought, :required},
                 {:next_consideration, :required},
                 {:priority, :optional}
               ])

  @doc false
  def __template__(1), do: @template_v1
  def __template__(2), do: @template_v2

  @doc """
  Parses an `NTAN` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "NTAN",
             versions: [1, 2],
             direction: :request,
             participant_id: :required,
             line: fallback_line
           ),
         template = __template__(header.version),
         {:ok, attrs} <-
           Template.parse(body_fields, template,
             item_number: header.item_number,
             fallback_line: fallback_line
           ) do
      {:ok, struct!(__MODULE__, Map.put(attrs, :header, header))}
    end
  end

  Compiler.defbody(:parse_body_v1, @template_v1)
  Compiler.defbody(:parse_body_v2, @template_v2)

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "NTAN",
          version: 1,
          item_response_number: nil,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v1(header, bin, line)
  end

  def parse_bin(
        %CrestHeader{
          sub_message_type: "NTAN",
          version: 2,
          item_response_number: nil,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v2(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
