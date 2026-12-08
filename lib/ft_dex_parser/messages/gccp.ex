defmodule FtDexParser.Messages.GCCP do
  @moduledoc """
  Parser and struct for `GCCP` (versions `001` and `002`) — CCP Clearing Response
  (Template `CT0055`, Chapter 6.4.3 / 6.4.5 of FTDex V29.0).

  Returned by CREST in response to `GCCQ` (`001` or `002`). Version `001` identifies firms by `dealing_firm_id` (`:79:/IDFI/`); version `002` replaces it with `settlement_firm_id` (`:79:/ISFI/`). `house_client_indicator` (`:79:/CHCI/`) is marked `Y/N`.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0007

  @enforce_keys [
    :header,
    :ccp_id,
    :trade_system_of_origin,
    :tso_dealing_capacity,
    :clearing_member_id,
    :ccp_trade_input_allowed,
    :ccp_clearing_status
  ]
  defstruct [
    :header,
    :ccp_id,
    :trade_system_of_origin,
    :dealing_firm_id,
    :tso_dealing_capacity,
    :house_client_indicator,
    :clearing_member_id,
    :next_clearing_member_id,
    :ccp_trade_input_allowed,
    :ccp_clearing_status,
    :settlement_firm_id
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          ccp_id: String.t(),
          trade_system_of_origin: String.t(),
          dealing_firm_id: String.t() | nil,
          tso_dealing_capacity: String.t(),
          house_client_indicator: String.t() | nil,
          clearing_member_id: String.t(),
          next_clearing_member_id: String.t() | nil,
          ccp_trade_input_allowed: boolean(),
          ccp_clearing_status: String.t(),
          settlement_firm_id: String.t() | nil
        }

  @template_v1 CT0007.build_template([
                 {:ccp_id, :required},
                 {:trade_system_of_origin, :required},
                 {:dealing_firm_id, :required},
                 {:tso_dealing_capacity, :required},
                 {:house_client_indicator, :required_nullable},
                 {:clearing_member_id, :required},
                 {:next_clearing_member_id, :optional},
                 {:ccp_trade_input_allowed, :required},
                 {:ccp_clearing_status, :required}
               ])

  @template_v2 CT0007.build_template([
                 {:ccp_id, :required},
                 {:trade_system_of_origin, :required},
                 {:settlement_firm_id, :required},
                 {:tso_dealing_capacity, :required},
                 {:house_client_indicator, :required_nullable},
                 {:clearing_member_id, :required},
                 {:next_clearing_member_id, :optional},
                 {:ccp_trade_input_allowed, :required},
                 {:ccp_clearing_status, :required}
               ])

  @doc false
  def __template__(1), do: @template_v1
  def __template__(2), do: @template_v2

  @doc """
  Parses a `GCCP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "GCCP",
             versions: [1, 2],
             direction: :response,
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
          sub_message_type: "GCCP",
          version: 1,
          item_response_number: rsq,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) and not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v1(header, bin, line)
  end

  def parse_bin(
        %CrestHeader{
          sub_message_type: "GCCP",
          version: 2,
          item_response_number: rsq,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) and not is_nil(fpi) and not is_nil(dpi) do
    parse_body_v2(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
