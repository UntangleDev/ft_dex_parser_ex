defmodule FtDexParser.Messages.GPAA do
  @moduledoc """
  Parser and struct for `GPAA` (versions `002` and `003`) — Participant Amend
  (Template `CT0007`, Chapter 6.2.12–6.2.13 of FTDex V29.0).

  Amends basic participant attributes and optional `regulator_ids` (`0+`, terminated by mandatory `:18A:`). Version `003` adds optional `allow_utf_tolerance_match` (`:79:/FUTM/`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0007

  @enforce_keys [:header, :participant_id, :regulator_ids]
  defstruct [
    :header,
    :participant_id,
    :allow_tolerance_match,
    :receive_cross_border_settlement,
    :default_payment_currency,
    :payment_currency_override,
    :default_member_account,
    :reporting_firm_identification,
    :reporting_firm_code_type,
    :next_suppress_open_positions,
    :suppress_gross_txn_iso_changes,
    :allow_utf_tolerance_match,
    regulator_ids: []
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          participant_id: String.t(),
          allow_tolerance_match: boolean() | nil,
          receive_cross_border_settlement: boolean() | nil,
          default_payment_currency: String.t() | nil,
          payment_currency_override: boolean() | nil,
          default_member_account: String.t() | nil,
          reporting_firm_identification: String.t() | nil,
          reporting_firm_code_type: String.t() | nil,
          next_suppress_open_positions: boolean() | nil,
          suppress_gross_txn_iso_changes: String.t() | nil,
          allow_utf_tolerance_match: boolean() | nil,
          regulator_ids: [String.t()]
        }

  @template_v2 CT0007.build_template([
                 {:participant_id, :required},
                 {:block, :regulator_ids, 0,
                  [
                    {:regulator_id, :required}
                  ]},
                 {:allow_tolerance_match, :optional},
                 {:receive_cross_border_settlement, :optional},
                 {:default_payment_currency, :optional},
                 {:payment_currency_override, :optional},
                 {:default_member_account, :optional},
                 {:reporting_firm_identification, :optional},
                 {:reporting_firm_code_type, :optional},
                 {:next_suppress_open_positions, :optional},
                 {:suppress_gross_txn_iso_changes, :optional}
               ])

  @template_v3 CT0007.build_template([
                 {:participant_id, :required},
                 {:block, :regulator_ids, 0,
                  [
                    {:regulator_id, :required}
                  ]},
                 {:allow_tolerance_match, :optional},
                 {:receive_cross_border_settlement, :optional},
                 {:default_payment_currency, :optional},
                 {:payment_currency_override, :optional},
                 {:default_member_account, :optional},
                 {:reporting_firm_identification, :optional},
                 {:reporting_firm_code_type, :optional},
                 {:next_suppress_open_positions, :optional},
                 {:suppress_gross_txn_iso_changes, :optional},
                 {:allow_utf_tolerance_match, :optional}
               ])

  @doc false
  def __template__(2), do: @template_v2
  def __template__(3), do: @template_v3

  @doc """
  Parses a `GPAA` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "GPAA",
             versions: [2, 3],
             direction: :request,
             participant_id: :forbidden,
             line: fallback_line
           ),
         template = __template__(header.version),
         {:ok, attrs} <-
           Template.parse(body_fields, template,
             item_number: header.item_number,
             fallback_line: fallback_line
           ) do
      {:ok,
       struct!(
         __MODULE__,
         attrs |> Map.put(:header, header) |> CT0007.cast_blocks([:regulator_ids])
       )}
    end
  end

  Compiler.defbody(:parse_body_v2, @template_v2,
    blocks: %{regulator_ids: {:unwrap, :regulator_id}}
  )

  Compiler.defbody(:parse_body_v3, @template_v3,
    blocks: %{regulator_ids: {:unwrap, :regulator_id}}
  )

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "GPAA",
          version: 2,
          item_response_number: nil,
          function_participant_id: nil,
          data_participant_id: nil
        } = header,
        bin,
        line
      ) do
    parse_body_v2(header, bin, line)
  end

  def parse_bin(
        %CrestHeader{
          sub_message_type: "GPAA",
          version: 3,
          item_response_number: nil,
          function_participant_id: nil,
          data_participant_id: nil
        } = header,
        bin,
        line
      ) do
    parse_body_v3(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
