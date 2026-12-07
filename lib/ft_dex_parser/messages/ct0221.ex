defmodule FtDexParser.Messages.CT0221 do
  @moduledoc """
  Shared Annex A code tables for Template `CT0221` — Registrar Control Batch
  Details (Chapter 21.5 of FTDex V29.0).
  """

  # Annex A2.1358 REG BATCH STATUS (:79:/CRBS/)
  @reg_batch_statuses %{
    "A" => "Reconciled",
    "B" => "Failed to Reconcile",
    "C" => "Incomplete",
    "D" => "Deleted",
    "Z" => "Archived"
  }

  @doc "Valid `:79:/CRBS/` registrar control batch status codes (Annex A2.1358)."
  @spec reg_batch_statuses() :: %{String.t() => String.t()}
  def reg_batch_statuses, do: @reg_batch_statuses
end
