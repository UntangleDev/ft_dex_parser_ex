defmodule FtDexParser.Messages.CT0200 do
  @moduledoc """
  Shared repeating-block struct for Template `CT0200` — MMI Issuance
  (Chapter 5.8 of FTDex V29.0: `FMIN`, `FMIA`, `FMID`, `FMIQ`, `FMIP`).
  """

  defmodule CouponPayment do
    @moduledoc """
    A single Coupon Payment entry inside the `coupon_payments` repeating block
    of `CT0200` (`FMIN`, `FMIA`, and `FMIP`; up to 10 occurrences, terminated by
    mandatory `:18A:` block count).

    All fields inside this block are optional (`O`), so empty occurrences carry
    `:18A:0` and non-empty occurrences are grouped greedily in template order.
    `corporate_action_number` (`:79:/UCAN/`) is present only in `FMIP`.
    """

    defstruct [
      :corporate_action_number,
      :payment_date,
      :actual_payment_date,
      :dividend_rate
    ]

    @type t :: %__MODULE__{
            corporate_action_number: non_neg_integer() | nil,
            payment_date: Date.t() | nil,
            actual_payment_date: Date.t() | nil,
            dividend_rate: Decimal.t() | nil
          }
  end

  @doc false
  def block_configs, do: %{coupon_payments: {:struct, CouponPayment}}

  @doc false
  def cast_blocks(attrs) do
    Map.update!(attrs, :coupon_payments, &Enum.map(&1, fn m -> struct!(CouponPayment, m) end))
  end
end
