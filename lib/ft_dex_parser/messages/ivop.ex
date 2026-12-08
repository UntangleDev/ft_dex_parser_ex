defmodule FtDexParser.Messages.IVOP do
  @moduledoc """
  Parser and struct for `IVOP` (version `001`) — Member Account Voting Options Details Response
  (Template `CT0077`, Chapter 7.6.4 of FTDex V29.0).

  Returned by CREST in response to `IVOQ` with member account voting options.
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0010

  @enforce_keys [
    :header,
    :voting_service_provider_id,
    :next_voting_service_provider_id,
    :member_account_voting_option_status
  ]
  defstruct [
    :header,
    :account_id,
    :voting_service_provider_id,
    :next_voting_service_provider_id,
    :member_account_voting_option_status
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          account_id: String.t() | nil,
          voting_service_provider_id: String.t(),
          next_voting_service_provider_id: String.t(),
          member_account_voting_option_status: String.t()
        }

  @template CT0010.build_template([
              {:account_id, :required_nullable},
              {:voting_service_provider_id, :required},
              {:next_voting_service_provider_id, :required},
              {:member_account_voting_option_status, :required}
            ])

  @doc false
  def __template__(1), do: @template

  @doc """
  Parses an `IVOP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "IVOP",
             versions: [1],
             direction: :response,
             participant_id: :required,
             line: fallback_line
           ),
         {:ok, attrs} <-
           Template.parse(body_fields, @template,
             item_number: header.item_number,
             fallback_line: fallback_line
           ) do
      {:ok, struct!(__MODULE__, Map.put(attrs, :header, header))}
    end
  end

  Compiler.defbody(:parse_body, @template)

  @doc false
  def parse_bin(
        %CrestHeader{
          sub_message_type: "IVOP",
          version: 1,
          item_response_number: rsq,
          function_participant_id: fpi,
          data_participant_id: dpi
        } = header,
        bin,
        line
      )
      when not is_nil(rsq) and not is_nil(fpi) and not is_nil(dpi) do
    parse_body(header, bin, line)
  end

  def parse_bin(_, _, _), do: :error
end
