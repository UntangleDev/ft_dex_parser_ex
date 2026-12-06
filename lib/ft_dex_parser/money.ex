defmodule FtDexParser.Money do
  @moduledoc """
  Represents a CREST FT DEX monetary amount (ISO 4217 currency + exact decimal string).

  Amounts are kept as dot-normalized decimal strings (for example `"55000.00"` or
  `"26000"`) rather than floats to avoid floating-point precision loss and to keep
  the library dependency-free.
  """

  @enforce_keys [:currency, :amount]
  defstruct [:currency, :amount]

  @type t :: %__MODULE__{
          currency: String.t(),
          amount: String.t()
        }
end
