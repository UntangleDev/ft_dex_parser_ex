defmodule FtDexParser.Messages.ACOP do
  @moduledoc """
  Parser and struct for `ACOP` (versions `003` and `004`) — Transaction CA
  Option Response (Template `CT0048`, Chapters 9.3.5 and 9.3.7 of FTDex V29.0).

  Version `004` adds `counterparty_id` (`O`), `transaction_type` (`Y`), and
  `transaction_ca_option_status` (`Y`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0002

  @enforce_keys [
    :header,
    :transaction_id,
    :dependent_trade,
    :corporate_action_number,
    :skip_transformation,
    :isin
  ]
  defstruct [
    :header,
    :transaction_id,
    :transaction_reference,
    :dependent_trade,
    :corporate_action_number,
    :corporate_action_option,
    :skip_transformation,
    :isin,
    :counterparty_option,
    :counterparty_skip_transform,
    :counterparty_id,
    :transaction_type,
    :transaction_ca_option_status
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          transaction_id: String.t(),
          transaction_reference: String.t() | nil,
          dependent_trade: String.t(),
          corporate_action_number: non_neg_integer(),
          corporate_action_option: non_neg_integer() | nil,
          skip_transformation: boolean(),
          isin: String.t(),
          counterparty_option: non_neg_integer() | nil,
          counterparty_skip_transform: boolean() | nil,
          counterparty_id: String.t() | nil,
          transaction_type: String.t() | nil,
          transaction_ca_option_status: String.t() | nil
        }

  @v3_entries [
    {:transaction_id, :required},
    {:transaction_reference, :optional},
    {:dependent_trade, :required},
    {:corporate_action_number, :required},
    {:corporate_action_option, :optional},
    {:skip_transformation, :required},
    {:isin, :required},
    {:counterparty_option, :optional},
    {:counterparty_skip_transform, :optional}
  ]

  @template_v3 CT0002.build_template(@v3_entries)

  @template_v4 CT0002.build_template(
                 @v3_entries ++
                   [
                     {:counterparty_id, :optional},
                     {:transaction_type, :required},
                     {:transaction_ca_option_status, :required}
                   ]
               )

  @doc false
  def __template__(3), do: @template_v3
  def __template__(4), do: @template_v4

  @doc """
  Parses an `ACOP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "ACOP",
             versions: [3, 4],
             direction: :response,
             participant_id: :required,
             line: fallback_line
           ),
         {:ok, attrs} <-
           Template.parse(body_fields, __template__(header.version),
             item_number: header.item_number,
             fallback_line: fallback_line
           ) do
      {:ok, struct!(__MODULE__, Map.put(attrs, :header, header))}
    end
  end

  Compiler.defbody(:parse_body_v3, @template_v3)
  Compiler.defbody(:parse_body_v4, @template_v4)

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "ACOP",
          version: 3,
          item_response_number: rsq,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) and not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v3(header, bin, line)
  end

  def parse_bin(
        %CrestHeader{
          sub_message_type: "ACOP",
          version: 4,
          item_response_number: rsq,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) and not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v4(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
