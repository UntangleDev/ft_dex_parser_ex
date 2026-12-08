defmodule FtDexParser.Messages.IMAN do
  @moduledoc """
  Parser and struct for `IMAN` (version `005`) — Member Account Details Input
  (Template `CT0010`, Chapter 7.2.1 of FTDex V29.0).

  Creates a member account for `data_participant_id`. `account_id` (`:83C:`) is `M/N` (undesignated account uses spaces).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}
  alias FtDexParser.Messages.CT0010

  @enforce_keys [
    :header,
    :member_account_tax_status,
    :member_account_category,
    :member_account_type,
    :csdr_account_type
  ]
  defstruct [
    :header,
    :account_id,
    :member_account_tax_status,
    :member_account_description,
    :member_account_category,
    :member_account_type,
    :bank_id,
    :cap_name,
    :repo_indicator,
    :reporting_firm_identification,
    :reporting_firm_code_type,
    :secured_credit_indicator,
    :csdr_account_type
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          account_id: String.t() | nil,
          member_account_tax_status: String.t(),
          member_account_description: String.t() | nil,
          member_account_category: String.t(),
          member_account_type: String.t(),
          bank_id: String.t() | nil,
          cap_name: String.t() | nil,
          repo_indicator: boolean() | nil,
          reporting_firm_identification: String.t() | nil,
          reporting_firm_code_type: String.t() | nil,
          secured_credit_indicator: boolean() | nil,
          csdr_account_type: String.t()
        }

  @template CT0010.build_template([
              {:account_id, :required_nullable},
              {:member_account_tax_status, :required},
              {:member_account_description, :optional},
              {:member_account_category, :required},
              {:member_account_type, :required},
              {:bank_id, :optional},
              {:cap_name, :optional},
              {:repo_indicator, :optional},
              {:reporting_firm_identification, :optional},
              {:reporting_firm_code_type, :optional},
              {:secured_credit_indicator, :optional},
              {:csdr_account_type, :required}
            ])

  @doc false
  def __template__(5), do: @template

  @doc """
  Parses an `IMAN` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "IMAN",
             versions: [5],
             direction: :request,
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
          sub_message_type: "IMAN",
          version: 5,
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
