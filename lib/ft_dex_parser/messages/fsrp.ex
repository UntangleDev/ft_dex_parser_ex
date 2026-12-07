defmodule FtDexParser.Messages.FSRP do
  @moduledoc """
  Parser and struct for `FSRP` (version `001`) — Security Reconciliation
  Response (Template `CT0227`, Chapter 21.8.1 of FTDex V29.0).

  Returned by CREST to a security's registrar in response to `FSRQ` with the
  reconciliation statuses and timestamps for the specified security and date.
  Implements the online `CT0227` template (not the offline Annex G archiving
  template `CT0095`).
  """

  require FtDexParser.Template.Compiler, as: Compiler

  alias FtDexParser.{CrestHeader, Error, Field, Template}

  # Annex A2.1490 SECURITY STATUS (:79:/CSCS/)
  @security_statuses %{
    "D" => "Deleted",
    "E" => "Enabled",
    "H" => "Holiday",
    "N" => "New",
    "S" => "Disabled",
    "X" => "Expired"
  }

  # Annex A2.1345 RECONCILIATION STATUS (:79:/CSRE/)
  @reconciliation_statuses %{
    "N" => "Not reconciled",
    "R" => "Reconciled"
  }

  # Annex A2.79 (:79:/CBAS/), A2.8 (:79:/CARS/), A2.776 (:79:/CIRS/)
  @recon_step_statuses %{
    "N" => "Not received",
    "R" => "Received",
    "P" => "Passed",
    "F" => "Failed"
  }

  # Annex A2.683 FULL RECON STATUS (:79:/CFUS/)
  @full_recon_statuses %{
    "N" => "Not received",
    "R" => "Received",
    "P" => "Passed",
    "F" => "Failed",
    "Q" => "Required"
  }

  @enforce_keys [
    :header,
    :isin,
    :registrar_id,
    :security_status,
    :balance,
    :reconciliation_status,
    :recon_override,
    :balance_recon_status,
    :balance_reconciliation_timestamp,
    :account_recon_status,
    :account_reconciliation_timestamp,
    :full_recon_status,
    :full_reconciliation_timestamp,
    :intra_day_recon_status,
    :intra_day_recon_timestamp,
    :security_reconciliation_date,
    :update_timestamp,
    :cpu_pin
  ]
  defstruct [
    :header,
    :isin,
    :registrar_id,
    :security_status,
    :balance,
    :reconciliation_status,
    :recon_override,
    :balance_recon_status,
    :balance_reconciliation_timestamp,
    :account_recon_status,
    :account_reconciliation_timestamp,
    :full_recon_status,
    :full_reconciliation_timestamp,
    :intra_day_recon_status,
    :intra_day_recon_timestamp,
    :security_reconciliation_date,
    :update_timestamp,
    :cpu_pin
  ]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          isin: String.t(),
          registrar_id: String.t(),
          security_status: String.t(),
          balance: Decimal.t(),
          reconciliation_status: String.t(),
          recon_override: boolean(),
          balance_recon_status: String.t(),
          balance_reconciliation_timestamp: NaiveDateTime.t(),
          account_recon_status: String.t(),
          account_reconciliation_timestamp: NaiveDateTime.t(),
          full_recon_status: String.t(),
          full_reconciliation_timestamp: NaiveDateTime.t(),
          intra_day_recon_status: String.t(),
          intra_day_recon_timestamp: NaiveDateTime.t(),
          security_reconciliation_date: Date.t(),
          update_timestamp: NaiveDateTime.t(),
          cpu_pin: non_neg_integer()
        }

  @template [
    {{"35B", nil}, :isin, :required, :isin},
    {{"79", "IRGS"}, :registrar_id, :required, {:max_an, 5}},
    {{"79", "CSCS"}, :security_status, :required, {:enum, {:fixed_a, 1}, @security_statuses}},
    {{"60B", nil}, :balance, :required, :signed_quantity},
    {{"79", "CSRE"}, :reconciliation_status, :required,
     {:enum, {:fixed_a, 1}, @reconciliation_statuses}},
    {{"79", "FROV"}, :recon_override, :required, :flag},
    {{"79", "CBAS"}, :balance_recon_status, :required,
     {:enum, {:fixed_a, 1}, @recon_step_statuses}},
    {{"79", "SBRC"}, :balance_reconciliation_timestamp, :required, :timestamp},
    {{"79", "CARS"}, :account_recon_status, :required,
     {:enum, {:fixed_a, 1}, @recon_step_statuses}},
    {{"79", "SARC"}, :account_reconciliation_timestamp, :required, :timestamp},
    {{"79", "CFUS"}, :full_recon_status, :required, {:enum, {:fixed_a, 1}, @full_recon_statuses}},
    {{"79", "SFRC"}, :full_reconciliation_timestamp, :required, :timestamp},
    {{"79", "CIRS"}, :intra_day_recon_status, :required,
     {:enum, {:fixed_a, 1}, @recon_step_statuses}},
    {{"79", "SIDT"}, :intra_day_recon_timestamp, :required, :timestamp},
    {{"79", "ESRD"}, :security_reconciliation_date, :required, :date},
    {{"79", "SUPD"}, :update_timestamp, :required, :timestamp},
    {{"79", "NCPU"}, :cpu_pin, :required, {:max_n, 8}}
  ]

  @doc "Valid `:79:/CSCS/` security status codes (Annex A2.1490)."
  @spec security_statuses() :: %{String.t() => String.t()}
  def security_statuses, do: @security_statuses

  @doc "Valid `:79:/CSRE/` reconciliation status codes (Annex A2.1345)."
  @spec reconciliation_statuses() :: %{String.t() => String.t()}
  def reconciliation_statuses, do: @reconciliation_statuses

  @doc "Valid `:79:/CBAS/` balance reconciliation status codes (Annex A2.79)."
  @spec balance_recon_statuses() :: %{String.t() => String.t()}
  def balance_recon_statuses, do: @recon_step_statuses

  @doc "Valid `:79:/CARS/` account reconciliation status codes (Annex A2.8)."
  @spec account_recon_statuses() :: %{String.t() => String.t()}
  def account_recon_statuses, do: @recon_step_statuses

  @doc "Valid `:79:/CFUS/` full reconciliation status codes (Annex A2.683)."
  @spec full_recon_statuses() :: %{String.t() => String.t()}
  def full_recon_statuses, do: @full_recon_statuses

  @doc "Valid `:79:/CIRS/` intra-day reconciliation status codes (Annex A2.776)."
  @spec intra_day_recon_statuses() :: %{String.t() => String.t()}
  def intra_day_recon_statuses, do: @recon_step_statuses

  @doc """
  Parses an `FSRP` body given its `%FtDexParser.CrestHeader{}` and body fields.
  """
  @spec parse(CrestHeader.t(), [Field.t()], keyword()) :: {:ok, t()} | {:error, Error.t()}
  def parse(%CrestHeader{} = header, body_fields, opts \\ []) when is_list(body_fields) do
    fallback_line = Keyword.get(opts, :fallback_line)

    with :ok <-
           CrestHeader.validate(header,
             type: "FSRP",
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
          sub_message_type: "FSRP",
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
