defmodule FtDexParser.Messages.CT0020 do
  @moduledoc """
  Shared Annex A code tables and repeating-block structs for Template `CT0020`
  — Transactions (Chapter 10.2 of FTDex V29.0) and companion Chapter 10
  templates (`CT0026`, `CT0102`).

  Stock deposit certificates (`%CT0018.Certificate{}`) and investor details
  (`%CT0018.Investor{}`) are reused from `FtDexParser.Messages.CT0018`.
  """

  alias FtDexParser.Money
  alias FtDexParser.Messages.{ABTP, CT0018}

  defmodule Participant do
    @moduledoc """
    Participant occurrence within a `CT0020` `participants` repeating block.

    Fields vary by `CT0020` sub-message type; fields not permitted or omitted in
    a given message remain `nil`.
    """

    defstruct [
      :participant_id,
      :shared_note,
      :account_id,
      :balance_type,
      :charity_id,
      :buying_client_id_shared,
      :buying_client_id_hidden,
      :selling_client_id_shared,
      :selling_client_id_hidden,
      :nationality_declaration,
      :party_transaction_status,
      :party_delayed,
      :party_frozen,
      :input_timestamp,
      :tso_participant_id,
      :settlement_firm_id,
      :tso_dealing_capacity,
      :house_client_indicator,
      :clearing_member_id,
      :csdr_transaction_type
    ]

    @type t :: %__MODULE__{
            participant_id: String.t() | nil,
            shared_note: String.t() | nil,
            account_id: String.t() | nil,
            balance_type: String.t() | nil,
            charity_id: String.t() | nil,
            buying_client_id_shared: String.t() | nil,
            buying_client_id_hidden: String.t() | nil,
            selling_client_id_shared: String.t() | nil,
            selling_client_id_hidden: String.t() | nil,
            nationality_declaration: String.t() | nil,
            party_transaction_status: String.t() | nil,
            party_delayed: boolean() | nil,
            party_frozen: boolean() | nil,
            input_timestamp: NaiveDateTime.t() | nil,
            tso_participant_id: String.t() | nil,
            settlement_firm_id: String.t() | nil,
            tso_dealing_capacity: String.t() | nil,
            house_client_indicator: String.t() | nil,
            clearing_member_id: String.t() | nil,
            csdr_transaction_type: String.t() | nil
          }
  end

  defmodule StockMovement do
    @moduledoc """
    Stock movement occurrence within a `CT0020` `stock_movements` repeating
    block.
    """

    defstruct [
      :debit_party_stock_id,
      :debit_account_id,
      :debit_balance_type,
      :other_debit_party_id,
      :other_debit_account_id,
      :credit_party_stock_id,
      :credit_account_id,
      :credit_balance_type,
      :other_credit_party_id,
      :other_credit_account_id,
      :isin,
      :quantity,
      :special_condition,
      :bad_delivery_reason,
      :trade_price,
      :country_of_register,
      :group_1_units,
      :group_2_units
    ]

    @type t :: %__MODULE__{
            debit_party_stock_id: String.t() | nil,
            debit_account_id: String.t() | nil,
            debit_balance_type: String.t() | nil,
            other_debit_party_id: String.t() | nil,
            other_debit_account_id: String.t() | nil,
            credit_party_stock_id: String.t() | nil,
            credit_account_id: String.t() | nil,
            credit_balance_type: String.t() | nil,
            other_credit_party_id: String.t() | nil,
            other_credit_account_id: String.t() | nil,
            isin: String.t() | nil,
            quantity: Decimal.t() | nil,
            special_condition: boolean() | nil,
            bad_delivery_reason: String.t() | nil,
            trade_price: Money.t() | nil,
            country_of_register: String.t() | nil,
            group_1_units: Decimal.t() | nil,
            group_2_units: Decimal.t() | nil
          }
  end

  defmodule CashMovement do
    @moduledoc """
    Cash movement occurrence within a `CT0020` `cash_movements` repeating block.
    """

    defstruct [
      :debit_party_cash_id,
      :credit_party_cash_id,
      :consideration,
      :cash_movement_type,
      :payment_type
    ]

    @type t :: %__MODULE__{
            debit_party_cash_id: String.t() | nil,
            credit_party_cash_id: String.t() | nil,
            consideration: Money.t() | nil,
            cash_movement_type: String.t() | nil,
            payment_type: String.t() | nil
          }
  end

  defmodule CrossBorderParty do
    @moduledoc """
    Underlying buyer/seller occurrence within a `CT0020`
    `cross_border_buyer_or_seller_details` repeating block.
    """

    defstruct [
      :buyer_or_seller_ind,
      :underlying_client_1,
      :underlying_client_2,
      :underlying_client_3,
      :underlying_client_4,
      :underlying_client_bic,
      :underlying_client_party,
      :underlying_international_party,
      :underlying_client_account_id
    ]

    @type t :: %__MODULE__{
            buyer_or_seller_ind: String.t() | nil,
            underlying_client_1: String.t() | nil,
            underlying_client_2: String.t() | nil,
            underlying_client_3: String.t() | nil,
            underlying_client_4: String.t() | nil,
            underlying_client_bic: String.t() | nil,
            underlying_client_party: String.t() | nil,
            underlying_international_party: String.t() | nil,
            underlying_client_account_id: String.t() | nil
          }
  end

  # Annex A2.1851 TRADITIONAL OPTIONS (:79:/CTRO/, 2a fixed)
  @traditional_options %{
    "CC" => "Cash Payment / Traditional Option Call",
    "CD" => "Cash Payment / Traditional Option Double",
    "CP" => "Cash Payment / Traditional Option Put",
    "EC" => "Exercise of Option / Traditional Option Call",
    "ED" => "Exercise of Option / Traditional Option Double",
    "EP" => "Exercise of Option / Traditional Option Put",
    "IC" => "Initial Transaction / Traditional Option Call",
    "ID" => "Initial Transaction / Traditional Option Double",
    "IP" => "Initial Transaction / Traditional Option Put",
    "PC" => "Payment of Option Money / Traditional Option Call",
    "PD" => "Payment of Option Money / Traditional Option Double",
    "PP" => "Payment of Option Money / Traditional Option Put"
  }

  # Annex A2.26 AGENT INDICATOR (:79:/FIND/, 1a — not a Y/N flag)
  @agent_indicators %{
    "A" => "Agent",
    "N" => "Not applicable",
    "P" => "Principal purchase",
    "S" => "Principal sale"
  }

  # Annex A2.1862 TRANSACTION STAMP STATUS (:79:/CTSS/, 1an — 34 codes)
  @transaction_stamp_statuses %{
    "A" => "No SDRT liability, change of trustee",
    "B" => "No SDRT liability, transfer to beneficiary of will or settlement",
    "C" => "No SDRT liability, transfer in intestacy",
    "D" => "No SDRT liability, appropriation on death",
    "E" => "No SDRT liability, confirmation of traditional option",
    "F" => "No SDRT liability, hedge against traditional option",
    "G" => "No SDRT liability, transfer on marriage",
    "H" => "No SDRT liability, transfer on divorce",
    "I" => "No SDRT liability, transfer on liquidation",
    "J" => "Irish exempt, CCP clearing related relief",
    "K" => "No SDRT liability & Irish exempt, net/aggregate or assessed elsewhere",
    "L" => "No SDRT liability, gift inter vivos",
    "M" => "No SDRT liability, death (varying disposition)",
    "N" => "No SDRT liability, centrally generated transaction",
    "O" => "No SDRT liability, transfer to/from nominee with no change of beneficial owner",
    "P" => "0.5% ad valorem SDRT",
    "Q" => "Irish exempt, for any other reason",
    "R" => "1.5% ad valorem SDRT",
    "S" => "No SDRT liability, transfer to exempt charity",
    "T" => "No SDRT liability, SDRT paid inside CREST on another CREST transaction",
    "U" => "No SDRT liability, stamp duty/SDRT paid outside CREST",
    "V" => "No SDRT liability, NCBO-NCLO",
    "W" => "No SDRT liability, issuing house exemption on new issue",
    "X" => "No SDRT liability, contra trade linked to a settled transaction",
    "Y" => "Irish exempt, no change in beneficial ownership (NCBO)",
    "1" => "Irish 1% ad valorem (exact percentage)",
    "2" => "No SDRT liability, transfer result of corporate action",
    "3" => "No SDRT liability, intra-group transfer, letter of direction executed",
    "4" => "No SDRT liability, stock loan return or DBV collateral transfer",
    "5" => "No SDRT liability, letter of direction executed",
    "6" => "No SDRT liability, AUT merger or AUT/OEIC conversion/amalgamation",
    "7" => "No SDRT liability, security on an overseas branch register",
    "8" => "Irish exempt, new issue",
    "9" => "No SDRT liability, PISCES trade"
  }

  # Annex A2.887 MARKET CLIENT IND (:79:/CMCI/)
  @market_client_indicators %{
    "C" => "Client side",
    "M" => "Market side"
  }

  # Annex A2.446 DEALING CAPACITY (:79:/CDCP/)
  @dealing_capacities %{
    "A" => "Agent",
    "P" => "Principal"
  }

  # Annex A2.1860 TRANSACTION REPORT MARKER (:79:/CTRM/)
  @transaction_report_markers %{
    "D" => "No report (D)",
    "I" => "Report to Irish regulator",
    "R" => "No report (R)",
    "S" => "Report to FCA",
    "T" => "No report (T)",
    "X" => "No report (X)",
    "Y" => "No report (Y)",
    "Z" => "No report"
  }

  # Annex A2.1623 SSE FAILURE REASON (:79:/CSFR/, 4an — includes 3-char "SEC")
  @sse_failure_reasons %{
    "SEC" => "Insufficient securities",
    "CRED" => "Insufficient credit",
    "LIQU" => "Insufficient liquidity",
    "LIAB" => "Insufficient liability",
    "CPAR" => "Counterparty",
    "BCSD" => "Blocked CSD",
    "BSEC" => "Blocked security",
    "BPAR" => "Blocked participant account",
    "BCMA" => "Blocked CMA",
    "BMMA" => "Blocked member account",
    "BCUR" => "Blocked currency",
    "BCAP" => "Blocked cap",
    "BBNK" => "Blocked bank clearing",
    "BPAB" => "Blocked payment bank",
    "BNCB" => "Blocked central bank",
    "XSSE" => "Other",
    "RPLT" => "Repo limit exceeded"
  }

  # Annex A2.1363 REG S CERTIFICATION (:79:/FRSC/ — permits 'Y', 'N', or space)
  @reg_s_certifications %{
    "Y" => "Participant certifies compliance with Reg S requirements",
    "N" => "Participant does not certify compliance with Reg S requirements",
    " " => "Reg S requirements do not apply to this trade"
  }

  # Annex A2.83 (:79:/CBLT/), A2.453 (:79:/CDBT/), A2.308 (:79:/CCBT/)
  @balance_types %{
    "A" => "Available",
    "D" => "Deposit link",
    "E" => "Escrow",
    "R" => "Repo"
  }

  # Annex A2.1210 (:79:/CPTS/) & A2.295 (:79:/CCTS/) — 24 codes
  @party_transaction_statuses %{
    "A" => "Alleged to you",
    "B" => "Alleged to counterparty",
    "C" => "Netted",
    "D" => "Deleted by you (unmatched)",
    "E" => "Deleted by counterparty (unmatched)",
    "F" => "Fully deleted",
    "G" => "Recipient",
    "H" => "Election instruction alleged by you",
    "I" => "Fully input (matched)",
    "J" => "Substitution settled",
    "K" => "Collateral instruction amended by you",
    "L" => "Collateral instruction amended by counterparty",
    "M" => "Fully input (matched on tolerance)",
    "N" => "Not applicable",
    "P" => "Partialled",
    "Q" => "Collateral instruction amendment deleted by you",
    "R" => "Collateral instruction amendment deleted by counterparty",
    "S" => "Split",
    "T" => "Transformed",
    "U" => "Election instruction deleted by you",
    "V" => "Viewer",
    "X" => "Can never settle",
    "Y" => "Settled",
    "Z" => "Archived"
  }

  # Annex A2.1878 TSO DEALING CAPACITY (:79:/CTDC/)
  @tso_dealing_capacities %{
    "A" => "Agent",
    "P" => "Proprietary Principal",
    "S" => "Riskless Principal"
  }

  # Annex A2.729 HOUSE CLIENT INDICATOR (:79:/CHCI/, 1S)
  @house_client_indicators %{
    "C" => "Client",
    "H" => "House",
    " " => "Account not specified"
  }

  # Annex A2.368 CSDR TRANSACTION TYPE (:79:/CCTT/, 4a fixed — 43 codes)
  @csdr_transaction_types %{
    "BSBK" => "Buy Sell Back",
    "CERT" => "Stock Deposit/Withdrawal",
    "CGEN" => "Centrally Generated Transaction",
    "CLAI" => "Market Claim",
    "CNCB" => "Central Bank Collateral Operation",
    "COLI" => "Collateral In",
    "COLO" => "Collateral Out",
    "CORP" => "Corporate Action Activity",
    "CONV" => "DR Conversion",
    "ETFT" => "Exchange Traded Funds",
    "FCTA" => "Factor Update",
    "INSP" => "Move of Stock",
    "ISSU" => "Issuance",
    "MKDW" => "Mark-Down",
    "MKUP" => "Mark-Up",
    "NETT" => "Netting",
    "NSYN" => "Non Syndicated",
    "NVAL" => "Value Not Available",
    "OTHR" => "Others (Code from CSDR)",
    "OWNE" => "External Account Transfer",
    "OWNI" => "Internal Account Transfer",
    "PAIR" => "Pair-Off",
    "PLAC" => "Placement",
    "PORT" => "Portfolio Move",
    "REAL" => "Realignment",
    "REDI" => "Withdrawal",
    "REDM" => "Redemption (Funds)",
    "RELE" => "DR Release/Cancellation",
    "REPU" => "Repo",
    "RODE" => "Return of Delivery Without Matching",
    "RVPO" => "Reverse Repo",
    "SBBK" => "Sell Buy Back",
    "SBRE" => "Borrowing reallocation",
    "SECB" => "Securities Borrowing",
    "SECL" => "Securities Lending",
    "SLRE" => "Lending Reallocation",
    "SUBS" => "Subscription (Funds)",
    "SYND" => "Syndicate of Underwriters",
    "TBAC" => "TBA Closing",
    "TRAD" => "Trade",
    "TRPO" => "Triparty Repo",
    "TRVO" => "Triparty Reverse Repo",
    "TURN" => "Turnaround"
  }

  # Annex A2.156 CASH MOVEMENT TYPE (:79:/CCMT/)
  @cash_movement_types %{
    "A" => "Standard payment between principals",
    "C" => "Commission payment",
    "O" => "Other payment to third party"
  }

  # Annex A2.1221 PAYMENT TYPE (:79:/CPYT/)
  @payment_types %{
    "B" => "Bilateral",
    "C" => "Central"
  }

  # Annex A2.504 DEPENDENT TRADE (:79:/CDPT/)
  @dependent_trades %{
    "N" => "No",
    "P" => "Positioned together"
  }

  # Annex A2.1599 SETTLEMENT NETTING TYPE (:79:/CSNT/)
  @settlement_netting_types %{
    "G" => "Gross (eligible for settlement netting)",
    "N" => "Net",
    "O" => "Other (gross, ineligible for settlement netting)"
  }

  # Annex A2.133 BUYER OR SELLER IND (:79:/CBSI/)
  @buyer_or_seller_indicators %{
    "B" => "Buyer",
    "S" => "Seller"
  }

  defdelegate transaction_types(), to: CT0018
  defdelegate transaction_statuses(), to: ABTP
  defdelegate bad_delivery_reasons(), to: CT0018
  defdelegate counter_locations(), to: CT0018
  defdelegate investor_types(), to: CT0018

  @doc "Valid `:79:/CTRO/` traditional options codes (Annex A2.1851)."
  @spec traditional_options() :: %{String.t() => String.t()}
  def traditional_options, do: @traditional_options

  @doc "Valid `:79:/FIND/` agent indicator codes (Annex A2.26)."
  @spec agent_indicators() :: %{String.t() => String.t()}
  def agent_indicators, do: @agent_indicators

  @doc "Valid `:79:/CTSS/` transaction stamp status codes (Annex A2.1862)."
  @spec transaction_stamp_statuses() :: %{String.t() => String.t()}
  def transaction_stamp_statuses, do: @transaction_stamp_statuses

  @doc "Valid `:79:/CMCI/` market/client indicator codes (Annex A2.887)."
  @spec market_client_indicators() :: %{String.t() => String.t()}
  def market_client_indicators, do: @market_client_indicators

  @doc "Valid `:79:/CDCP/` dealing capacity codes (Annex A2.446)."
  @spec dealing_capacities() :: %{String.t() => String.t()}
  def dealing_capacities, do: @dealing_capacities

  @doc "Valid `:79:/CTRM/` transaction report marker codes (Annex A2.1860)."
  @spec transaction_report_markers() :: %{String.t() => String.t()}
  def transaction_report_markers, do: @transaction_report_markers

  @doc "Valid `:79:/CSFR/` SSE failure reason codes (Annex A2.1623)."
  @spec sse_failure_reasons() :: %{String.t() => String.t()}
  def sse_failure_reasons, do: @sse_failure_reasons

  @doc "Valid `:79:/FRSC/` Reg S certification codes (Annex A2.1363)."
  @spec reg_s_certifications() :: %{String.t() => String.t()}
  def reg_s_certifications, do: @reg_s_certifications

  @doc "Valid `:79:/CBLT/`, `:79:/CDBT/`, and `:79:/CCBT/` balance type codes (Annex A2.83/A2.453/A2.308)."
  @spec balance_types() :: %{String.t() => String.t()}
  def balance_types, do: @balance_types

  @doc "Valid `:79:/CPTS/` and `:79:/CCTS/` party transaction status codes (Annex A2.1210/A2.295)."
  @spec party_transaction_statuses() :: %{String.t() => String.t()}
  def party_transaction_statuses, do: @party_transaction_statuses

  @doc "Valid `:79:/CTDC/` TSO dealing capacity codes (Annex A2.1878)."
  @spec tso_dealing_capacities() :: %{String.t() => String.t()}
  def tso_dealing_capacities, do: @tso_dealing_capacities

  @doc "Valid `:79:/CHCI/` house/client indicator codes (Annex A2.729)."
  @spec house_client_indicators() :: %{String.t() => String.t()}
  def house_client_indicators, do: @house_client_indicators

  @doc "Valid `:79:/CCTT/` CSDR transaction type codes (Annex A2.368)."
  @spec csdr_transaction_types() :: %{String.t() => String.t()}
  def csdr_transaction_types, do: @csdr_transaction_types

  @doc "Valid `:79:/CCMT/` cash movement type codes (Annex A2.156)."
  @spec cash_movement_types() :: %{String.t() => String.t()}
  def cash_movement_types, do: @cash_movement_types

  @doc "Valid `:79:/CPYT/` payment type codes (Annex A2.1221)."
  @spec payment_types() :: %{String.t() => String.t()}
  def payment_types, do: @payment_types

  @doc "Valid `:79:/CDPT/` dependent trade codes (Annex A2.504)."
  @spec dependent_trades() :: %{String.t() => String.t()}
  def dependent_trades, do: @dependent_trades

  @doc "Valid `:79:/CSNT/` settlement netting type codes (Annex A2.1599)."
  @spec settlement_netting_types() :: %{String.t() => String.t()}
  def settlement_netting_types, do: @settlement_netting_types

  @doc "Valid `:79:/CBSI/` buyer or seller indicator codes (Annex A2.133)."
  @spec buyer_or_seller_indicators() :: %{String.t() => String.t()}
  def buyer_or_seller_indicators, do: @buyer_or_seller_indicators

  # Canonical field descriptors for building CT0020 message templates without duplicating specs.
  @field_specs %{
    # Transaction details
    transaction_id: {{"79", "ITXN"}, {:max_an, 16}},
    transaction_reference: {{"20", nil}, {:max_Q, 16}},
    trade_date: {{"31P", nil}, :date},
    transaction_type: {{"79", "CTXT"}, {:enum, {:fixed_a, 3}, CT0018.transaction_types()}},
    intended_settlement_date: {{"79", "EISD"}, :date},
    transaction_status: {{"79", "CTXS"}, {:enum, {:fixed_a, 1}, ABTP.transaction_statuses()}},
    earliest_settlement_date: {{"79", "EESD"}, :date},
    broker_id: {{"79", "IBRK"}, {:max_an, 5}},
    trade_system_of_origin: {{"79", "CTSU"}, {:fixed_an, 1}},
    stock_loan_return_date: {{"31F", nil}, :date},
    broker_reference: {{"79", "DBRF"}, {:max_W, 20}},
    stock_loan_margin: {{"37J", nil}, {:fixed_decimal, 3, 2}},
    negative_margin: {{"79", "FNGM"}, :flag},
    nc_condition: {{"79", "FNCC"}, :flag},
    bargain_conditions: {{"79", "CBGC"}, {:max_X, 10}},
    traditional_options: {{"79", "CTRO"}, {:enum, {:fixed_a, 2}, @traditional_options}},
    suppress_revaluation: {{"79", "FSRV"}, :flag},
    shared_reference: {{"79", "USHR"}, {:max_q, 16}},
    repo_return_date: {{"79", "ERRD"}, :date},
    interest_rate: {{"79", "VIRT"}, {:decimal, 15}},
    repo_margin: {{"79", "VRPM"}, {:fixed_decimal, 3, 2}},
    buy_sell_back: {{"79", "FBSB"}, :flag},
    buy_in_initiated: {{"79", "FBII"}, :flag},
    indefinite_hold: {{"79", "FIDH"}, :flag},
    trade_reference: {{"79", "UTRF"}, {:max_Q, 16}},
    trade_time: {{"79", "TTRD"}, :time},
    special_price: {{"79", "FSPP"}, :flag},
    agent_indicator: {{"79", "FIND"}, {:enum, {:fixed_a, 1}, @agent_indicators}},
    participant_note: {{"79", "DPRT"}, {:max_x, 35}},
    transaction_stamp_status:
      {{"79", "CTSS"}, {:enum, {:fixed_an, 1}, @transaction_stamp_statuses}},
    stampable_consideration: {{"79", "VSTC"}, :unsigned_amount},
    priority: {{"26E", nil}, {:max_n, 2}},
    new_deposit_link: {{"79", "FNDL"}, :flag},
    delay_reasons_new: {{"79", "RDRE"}, {:max_a, 10}},
    stock_deposit_link_drop_number: {{"79", "NSDN"}, {:max_n, 4}},
    origin_transaction_id: {{"79", "IOTX"}, {:max_an, 16}},
    parent_transaction_id: {{"79", "IPTX"}, {:max_an, 16}},
    origin_transaction_reference: {{"79", "UOTR"}, {:max_W, 16}},
    parent_transaction_reference: {{"79", "UPTR"}, {:max_W, 16}},
    market_client_ind: {{"79", "CMCI"}, {:enum, {:fixed_a, 1}, @market_client_indicators}},
    client_market_link: {{"79", "DCML"}, {:max_x, 16}},
    dealing_capacity: {{"79", "CDCP"}, {:enum, {:fixed_a, 1}, @dealing_capacities}},
    transaction_report_marker:
      {{"79", "CTRM"}, {:enum, {:fixed_a, 1}, @transaction_report_markers}},
    sundry_transaction_information: {{"79", "NSTI"}, {:fixed_an, 2}},
    pending_transaction_update: {{"79", "FPTU"}, :flag},
    sse_failure_reason: {{"79", "CSFR"}, {:enum, {:max_an, 4}, @sse_failure_reasons}},
    place_of_trade_mic: {{"79", "IPOT"}, {:max_an, 4}},
    reg_s_certification: {{"79", "FRSC"}, {:enum, {:max_s, 1}, @reg_s_certifications}},
    reg_batch_id: {{"79", "IRBI"}, {:max_an, 20}},
    # Participants repeating block
    participant_id: {{"79", "IPRT"}, {:max_an, 5}},
    shared_note: {{"79", "DSHN"}, {:max_x, 200}},
    account_id: {{"83C", nil}, {:max_s, 8}},
    balance_type: {{"79", "CBLT"}, {:enum, {:fixed_a, 1}, @balance_types}},
    charity_id: {{"79", "DCLR"}, {:max_q, 100}},
    buying_client_id_shared: {{"79", "DBCS"}, {:max_x, 30}},
    buying_client_id_hidden: {{"79", "DBCH"}, {:max_x, 30}},
    selling_client_id_shared: {{"79", "DSCS"}, {:max_x, 30}},
    selling_client_id_hidden: {{"79", "DSCH"}, {:max_x, 30}},
    nationality_declaration: {{"79", "CNAD"}, {:fixed_a, 2}},
    party_transaction_status:
      {{"79", "CPTS"}, {:enum, {:fixed_a, 1}, @party_transaction_statuses}},
    party_delayed: {{"79", "FPRD"}, :flag},
    party_frozen: {{"79", "FPRF"}, :flag},
    input_timestamp: {{"79", "SINP"}, :timestamp},
    tso_participant_id: {{"79", "ITPI"}, {:max_an, 11}},
    settlement_firm_id: {{"79", "ISFI"}, {:max_an, 11}},
    tso_dealing_capacity: {{"79", "CTDC"}, {:enum, {:fixed_a, 1}, @tso_dealing_capacities}},
    house_client_indicator: {{"79", "CHCI"}, {:enum, {:max_s, 1}, @house_client_indicators}},
    clearing_member_id: {{"79", "ICLM"}, {:max_an, 5}},
    csdr_transaction_type: {{"79", "CCTT"}, {:enum, {:fixed_a, 4}, @csdr_transaction_types}},
    # Stock movements repeating block
    debit_party_stock_id: {{"79", "IDPS"}, {:max_an, 5}},
    debit_account_id: {{"79", "UDRA"}, {:max_s, 8}},
    debit_balance_type: {{"79", "CDBT"}, {:enum, {:fixed_a, 1}, @balance_types}},
    other_debit_party_id: {{"79", "IODP"}, {:max_an, 5}},
    other_debit_account_id: {{"79", "UODA"}, {:max_s, 8}},
    credit_party_stock_id: {{"79", "ICPS"}, {:max_an, 5}},
    credit_account_id: {{"79", "UCRA"}, {:max_s, 8}},
    credit_balance_type: {{"79", "CCBT"}, {:enum, {:fixed_a, 1}, @balance_types}},
    other_credit_party_id: {{"79", "IOCP"}, {:max_an, 5}},
    other_credit_account_id: {{"79", "UOCA"}, {:max_s, 8}},
    isin: {{"35B", nil}, :isin},
    quantity: {{"35A", nil}, {:decimal, 15}},
    special_condition: {{"79", "FCON"}, :flag},
    bad_delivery_reason: {{"79", "CBDR"}, {:enum, {:fixed_a, 1}, CT0018.bad_delivery_reasons()}},
    trade_price: {{"79", "VTRP"}, :unsigned_amount},
    country_of_register: {{"79", "CCTR"}, {:fixed_a, 2}},
    group_1_units: {{"79", "VG1U"}, {:decimal, 15}},
    group_2_units: {{"79", "VG2U"}, {:decimal, 15}},
    # Cash movements repeating block
    debit_party_cash_id: {{"79", "IDPC"}, {:max_an, 5}},
    credit_party_cash_id: {{"79", "ICPC"}, {:max_an, 5}},
    consideration: {{"32B", nil}, :unsigned_amount},
    cash_movement_type: {{"79", "CCMT"}, {:enum, {:fixed_a, 1}, @cash_movement_types}},
    payment_type: {{"79", "CPYT"}, {:enum, {:fixed_a, 1}, @payment_types}},
    # Certificate shapes repeating block
    shape: {{"79", "VCSQ"}, {:decimal, 15}},
    # Miscellaneous data
    corporate_action_number: {{"79", "UCAN"}, {:max_n, 4}},
    corporate_action_isin: {{"79", "ICAI"}, :isin},
    investor_nationality_declaration: {{"79", "CNDI"}, {:fixed_a, 2}},
    counter_location: {{"79", "CCLN"}, {:enum, {:fixed_a, 1}, CT0018.counter_locations()}},
    certification_reference: {{"79", "UCTR"}, {:max_x, 20}},
    certification_date: {{"79", "ECET"}, :date},
    designation: {{"79", "UDES"}, {:max_s, 8}},
    dematerialisation_only: {{"79", "FDMT"}, :flag},
    status_changed_timestamp: {{"79", "SSCH"}, :timestamp},
    link_id: {{"79", "ILTI"}, {:max_an, 16}},
    dependent_trade: {{"79", "CDPT"}, {:enum, {:fixed_a, 1}, @dependent_trades}},
    contra_reference: {{"79", "UCOR"}, {:max_X, 10}},
    net_transaction_id: {{"79", "INTX"}, {:max_an, 16}},
    settlement_netting_type: {{"79", "CSNT"}, {:enum, {:fixed_a, 1}, @settlement_netting_types}},
    claims_generated: {{"79", "FCGT"}, :flag},
    # Stock deposit certificates repeating block
    certificate_number: {{"35E", nil}, {:max_x, 12}},
    registrars_account_folio_number: {{"35F", nil}, {:max_x, 25}},
    # Transformation details
    transform_transaction_id: {{"79", "IXTI"}, {:max_an, 16}},
    transform_transaction_reference: {{"79", "UXTR"}, {:max_Q, 16}},
    transform_ca_isin: {{"79", "IXCI"}, :isin},
    transform_ca_number: {{"79", "UXCN"}, {:max_n, 4}},
    transform_ca_option: {{"79", "NXCN"}, {:max_n, 2}},
    # Cross border details
    international_csd_id: {{"79", "IICD"}, {:fixed_a, 4}},
    international_party_reference: {{"79", "UIPR"}, {:max_q, 16}},
    international_participant_id: {{"79", "IIPI"}, {:max_q, 34}},
    international_participant_bic: {{"79", "IIPB"}, :bic},
    international_account_id: {{"79", "UIAC"}, {:max_w, 35}},
    # Cross border buyer/seller repeating block
    buyer_or_seller_ind: {{"79", "CBSI"}, {:enum, {:fixed_a, 1}, @buyer_or_seller_indicators}},
    underlying_client_1: {{"79", "DUC1"}, {:max_q, 35}},
    underlying_client_2: {{"79", "DUC2"}, {:max_q, 35}},
    underlying_client_3: {{"79", "DUC3"}, {:max_q, 35}},
    underlying_client_4: {{"79", "DUC4"}, {:max_q, 35}},
    underlying_client_bic: {{"79", "IUCB"}, :bic},
    underlying_client_party: {{"79", "IUCP"}, {:max_an, 5}},
    underlying_international_party: {{"79", "IUIP"}, {:max_q, 34}},
    underlying_client_account_id: {{"79", "UUCA"}, {:max_w, 35}},
    # Tax voucher details
    payment_date: {{"31C", nil}, :date},
    tax_voucher_base_currency: {{"79", "CTVB"}, {:fixed_a, 3}},
    exchange_rate: {{"36", nil}, {:decimal, 15}},
    holding_on_record_date: {{"79", "VHDG"}, {:decimal, 15}},
    dividend_rate: {{"79", "VSIR"}, {:decimal, 15}},
    gross_dividend_payable: {{"79", "VGDP"}, :unsigned_amount},
    tax_credit_or_deducted: {{"79", "VTCD"}, :unsigned_amount},
    withholding_tax: {{"79", "VWHT"}, :unsigned_amount},
    withholding_tax_rate: {{"79", "VWTR"}, {:fixed_decimal, 3, 2}},
    tax_rate: {{"79", "VTXR"}, {:fixed_decimal, 3, 2}},
    notional_tax: {{"79", "VNTT"}, :unsigned_amount},
    scrip_drip_price: {{"79", "VSDP"}, :unsigned_amount},
    cash_brought_forward: {{"79", "VCBF"}, :unsigned_amount},
    notional_dividend_payable: {{"79", "VNDP"}, :unsigned_amount},
    cost_of_shares_allotted: {{"79", "VCSA"}, :unsigned_amount},
    cash_carried_forward: {{"79", "VCCF"}, :unsigned_amount},
    bargain_date: {{"79", "EBGD"}, :date},
    bargain_settlement_date: {{"79", "EBSD"}, :date},
    stamp_amount: {{"79", "VSTP"}, :unsigned_amount},
    charge_amount: {{"79", "VCGA"}, :signed_amount}
  }

  @block_configs %{
    participants: {:struct, Participant},
    stock_movements: {:struct, StockMovement},
    cash_movements: {:struct, CashMovement},
    certificate_shapes: {:unwrap, :shape},
    stock_deposit_certificates: {:struct, CT0018.Certificate},
    investor_details: {:struct, CT0018.Investor},
    cross_border_buyer_or_seller_details: {:struct, CrossBorderParty}
  }

  @doc false
  def field(attr, presence) do
    {key, type_spec} = Map.fetch!(@field_specs, attr)
    {key, attr, presence, type_spec}
  end

  @doc false
  def build_template(entries) do
    Enum.map(entries, fn
      {:block, :investor_details, min_count} ->
        {:block, :investor_details, min_count, CT0018.investor_item_template()}

      {:block, :stock_deposit_certificates, min_count} ->
        {:block, :stock_deposit_certificates, min_count, CT0018.certificate_item_template()}

      {:block, attr, min_count, item_entries} ->
        {:block, attr, min_count, Enum.map(item_entries, fn {a, p} -> field(a, p) end)}

      {attr, presence} ->
        field(attr, presence)
    end)
  end

  @doc false
  def block_configs, do: @block_configs

  @doc false
  def cast_blocks(attrs, block_attrs) do
    Enum.reduce(block_attrs, attrs, fn attr, acc ->
      case Map.fetch!(@block_configs, attr) do
        {:struct, mod} ->
          Map.update!(acc, attr, &Enum.map(&1, fn m -> struct!(mod, m) end))

        {:unwrap, item_attr} ->
          Map.update!(acc, attr, &Enum.map(&1, fn m -> Map.fetch!(m, item_attr) end))
      end
    end)
  end
end
