defmodule FtDexParser.Messages.CT0018 do
  @moduledoc """
  Shared Annex A code tables, repeating-block templates, and nested structs for
  Template `CT0018` — Register Update Requests (Chapter 21.2 of FTDex V29.0).
  """

  defmodule Certificate do
    @moduledoc """
    Stock deposit certificate occurrence within `LSDP` (`CT0018`) and `ASDN` /
    `ATXP` (`CT0020`).

    Per Section 21.2.4.2, both `:35E:` and `:35F:` tags are sent for each
    certificate, and either may be omitted of data (`nil`).
    """

    defstruct [:certificate_number, :registrars_account_folio_number]

    @type t :: %__MODULE__{
            certificate_number: String.t() | nil,
            registrars_account_folio_number: String.t() | nil
          }
  end

  defmodule Investor do
    @moduledoc """
    Investor name and address occurrence within `LSDP` and `LSWP` (`CT0018`),
    `ASDN`, `ASWN`, and `ATXP` (`CT0020`), and `HIDA`, `HIAA`, and `HPIA`
    (`CT0009`).
    """

    @enforce_keys [:investor_type, :name_investor, :address_line_1]
    defstruct [
      :investor_type,
      :name_investor,
      :address_line_1,
      :address_line_2,
      :address_line_3,
      :address_line_4,
      :address_line_5,
      :post_code,
      :country_of_addressee
    ]

    @type t :: %__MODULE__{
            investor_type: String.t(),
            name_investor: String.t(),
            address_line_1: String.t(),
            address_line_2: String.t() | nil,
            address_line_3: String.t() | nil,
            address_line_4: String.t() | nil,
            address_line_5: String.t() | nil,
            post_code: String.t() | nil,
            country_of_addressee: String.t() | nil
          }
  end

  # Annex A2.1373 REGISTRATION REQUEST STATUS (:79:/CRRS/)
  @registration_request_statuses %{
    "A" => "Available",
    "B" => "Bad delivered",
    "C" => "Available to receiving agent",
    "G" => "Taken by receiving agent",
    "R" => "Registered",
    "T" => "Taken",
    "W" => "Registered, was previously bad delivered"
  }

  # Annex A2.69 BAD DELIVERY REASON (:79:/CBDR/)
  @bad_delivery_reasons %{
    "A" => "Invalid data",
    "C" => "Credit stop",
    "D" => "Debit stop",
    "I" => "Insufficient stock",
    "L" => "Cannot locate transferor",
    "N" => "Security not available",
    "O" => "Other",
    "R" => "Rejected in a circle",
    "S" => "Invalid security",
    "T" => "Transferee cannot be registered",
    "U" => "Invalid units of transfer",
    "V" => "Invalid stock deposit"
  }

  # Annex A2.70 BAD DELIVERY STATUS (:79:/CBDS/)
  @bad_delivery_statuses %{
    "A" => "Awaiting System Manager action",
    "C" => "Confirmed",
    "I" => "Reversal input",
    "N" => "Not applicable",
    "S" => "Resubmit successful",
    "T" => "Reversal actioned",
    "U" => "Resubmit unsuccessful",
    "W" => "Resubmit awaiting"
  }

  # Annex A2.282 COUNTER LOCATION (:79:/CCLN/)
  @counter_locations %{
    "C" => "City",
    "D" => "Dublin",
    "G" => "Glasgow",
    "L" => "London",
    "Y" => "Leeds"
  }

  # Annex A2.779 INVESTOR TYPE (:79:/CIVT/)
  @investor_types %{
    "C" => "Corporate body",
    "I" => "Private individual",
    "T" => "Trust"
  }

  # Annex A2.1866 TRANSACTION TYPE (:79:/CTXT/)
  @transaction_types %{
    # Input codes
    "DEL" => "Standard delivery",
    "ESA" => "Escrow account adjustment",
    "MTM" => "Complex delivery (many to many)",
    "OAT" => "Own account transfer",
    "PAY" => "Payment transaction",
    "RCN" => "Reconstitution",
    "REG" => "Registrar adjustment",
    "RES" => "Residual",
    "RPO" => "Repo",
    "RPS" => "Repo substitution",
    "SLO" => "Stock loan",
    "STD" => "Stock deposit",
    "STR" => "Strip",
    "STW" => "Stock withdrawal",
    "TDS" => "Term DBV substitution",
    "TFE" => "Transfer from escrow",
    "TTE" => "Transfer to escrow",
    "USE" => "Unmatched stock event",
    "XDL" => "Cross border unmatched delivery",
    # Amend codes
    "BDR" => "Bad delivered reversal",
    "CLA" => "Claim transaction",
    "DBI" => "DBV interest payment",
    "DBR" => "DBV return",
    "INT" => "Interest claim / CSDR penalty",
    "RPR" => "Repo return",
    "SLD" => "Stock loan revaluation",
    "SLR" => "Stock loan return",
    "STP" => "Stamp transaction",
    "TDE" => "Term DBV eligibility substitution",
    "TDG" => "Term DBV giver recall",
    "TDI" => "Term DBV interest payment",
    "TDM" => "Term DBV mark-to-market",
    "TDR" => "Term DBV return",
    "XDR" => "Cross border reversal",
    # Other system-generated codes
    "ADJ" => "System Manager adjustment",
    "BWR" => "Bad withdrawal reversal",
    "DBV" => "Delivery by value",
    "PFP" => "Liquidity funding transaction",
    "SCR" => "Auto collateralising repo",
    "TDA" => "Term DBV adjustment",
    "TDO" => "Term DBV transaction",
    "XDC" => "Cross border settlement confirm"
  }

  @doc "Valid `:79:/CRRS/` registration request status codes (Annex A2.1373)."
  @spec registration_request_statuses() :: %{String.t() => String.t()}
  def registration_request_statuses, do: @registration_request_statuses

  @doc "Valid `:79:/CBDR/` bad delivery reason codes (Annex A2.69)."
  @spec bad_delivery_reasons() :: %{String.t() => String.t()}
  def bad_delivery_reasons, do: @bad_delivery_reasons

  @doc "Valid `:79:/CBDS/` bad delivery status codes (Annex A2.70)."
  @spec bad_delivery_statuses() :: %{String.t() => String.t()}
  def bad_delivery_statuses, do: @bad_delivery_statuses

  @doc "Valid `:79:/CCLN/` counter location codes (Annex A2.282)."
  @spec counter_locations() :: %{String.t() => String.t()}
  def counter_locations, do: @counter_locations

  @doc "Valid `:79:/CIVT/` investor type codes (Annex A2.779)."
  @spec investor_types() :: %{String.t() => String.t()}
  def investor_types, do: @investor_types

  @doc "Valid `:79:/CTXT/` transaction type codes (Annex A2.1866)."
  @spec transaction_types() :: %{String.t() => String.t()}
  def transaction_types, do: @transaction_types

  @doc false
  def certificate_item_template do
    [
      {{"35E", nil}, :certificate_number, :required_nullable, {:max_x, 12}},
      {{"35F", nil}, :registrars_account_folio_number, :required_nullable, {:max_x, 25}}
    ]
  end

  @doc false
  def certificate_shape_item_template do
    [
      {{"79", "VCSQ"}, :shape, :required, {:decimal, 15}}
    ]
  end

  @doc false
  def investor_item_template do
    [
      {{"79", "CIVT"}, :investor_type, :required, {:enum, {:fixed_a, 1}, @investor_types}},
      {{"79", "MINV"}, :name_investor, :required, {:max_y, 150}},
      {{"79", "ALN1"}, :address_line_1, :required, {:max_y, 35}},
      {{"79", "ALN2"}, :address_line_2, :optional, {:max_y, 35}},
      {{"79", "ALN3"}, :address_line_3, :optional, {:max_y, 35}},
      {{"79", "ALN4"}, :address_line_4, :optional, {:max_y, 35}},
      {{"79", "ALN5"}, :address_line_5, :optional, {:max_y, 35}},
      {{"79", "APCD"}, :post_code, :optional, {:max_Y, 8}},
      {{"79", "ACTY"}, :country_of_addressee, :optional, {:fixed_a, 2}}
    ]
  end
end
