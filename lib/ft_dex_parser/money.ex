defmodule FtDexParser.Money do
  @moduledoc """
  Represents a CREST FT DEX monetary amount (ISO 4217 currency + exact `Decimal`).
  """

  @enforce_keys [:currency, :amount]
  defstruct [:currency, :amount]

  @type t :: %__MODULE__{
          currency: String.t(),
          amount: Decimal.t()
        }
end
