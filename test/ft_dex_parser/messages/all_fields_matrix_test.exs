defmodule FtDexParser.Messages.AllFieldsMatrixTest do
  @moduledoc """
  Parametric field-by-field coverage across 47 message types (51 versioned
  templates across `CT0023`–`CT0102`, Ch. 15, Ch. 21, Ch. 26, and Ch. 27) plus
  every Annex A enum code. All 22 `CT0020` message types (23 versioned
  templates) are covered parametrically in `FtDexParser.Messages.Ch10Test`, and
  all 22 Chapter 17 message types (28 versioned templates) are covered
  parametrically in `FtDexParser.Messages.Ch17Test`, and additional chapters
  have dedicated parametric `chNN_test.exs` suites.
  """

  use ExUnit.Case, async: true

  alias FtDexParser.{CrestHeader, Error, Money, Types}

  alias FtDexParser.Messages.{
    ABAN,
    ABTP,
    ABTQ,
    ACXP,
    ACXQ,
    AEAD,
    AEAN,
    AFTP,
    AFTQ,
    ASCD,
    ASCN,
    ASMP,
    ASMQ,
    ATHQ,
    ATMP,
    ATMQ,
    ATSP,
    ATXQ,
    AUBD,
    AUBN,
    AUBP,
    AUBQ,
    AVCA,
    CT0018,
    CT0221,
    FSRP,
    FSRQ,
    HIAA,
    HIDA,
    HPIA,
    LCRP,
    LPPP,
    LRAP,
    LRRA,
    LRRQ,
    LSDP,
    LSRP,
    LSTP,
    LSWP,
    MRAQ,
    MRCQ,
    MRSQ,
    MRXQ,
    OAKP,
    OFIQ,
    OFNP,
    OFTP,
    OFTQ,
    ONKP
  }

  alias FtDexParser.Messages.CT0018.{Certificate, Investor}

  defp crlf(lines), do: Enum.join(lines, "\r\n") <> "\r\n"

  defp header_lines(type, version, direction, participant_id) do
    base = [
      ":79:/HSMT/#{type}",
      ":79:/HVRN/#{String.pad_leading(Integer.to_string(version), 3, "0")}",
      ":79:/HMDE/L",
      ":79:/HSEQ/00000002"
    ]

    rsq = if direction == :response, do: [":79:/HRSQ/00000002"], else: []

    part =
      if participant_id == :forbidden do
        []
      else
        [":79:/HFPI/REG01", ":79:/HDPI/REG01"]
      end

    base ++ rsq ++ part
  end

  # Each field entry is {tag_prefix, attr, presence, valid_wire, expected_decoded, invalid_wire}.
  defp message_specs do
    ts = "20250917090000123456"
    ts_val = ~N[2025-09-17 09:00:00.123456]
    date = "20250917"
    date_val = ~D[2025-09-17]
    time = "101530"
    time_val = ~T[10:15:30]

    lppp_v2_fields = [
      {":79:/ITXN/", :transaction_id, :required, "TXN0123456789ABC", "TXN0123456789ABC",
       "too-long-12345678"},
      {":35B:", :isin, :required, "ISIN GB00B03MLX29", "GB00B03MLX29", "GB00B03MLX29"},
      {":79:/NRRD/", :registration_request_drop_number, :required, "9999", 9999, "10000"},
      {":79:/SRUR/", :rur_available_timestamp, :required, ts, ts_val, "20250917"},
      {":79:/ICPS/", :credit_party_stock_id, :required, "PRT02", "PRT02", "PRT021"},
      {":79:/UCRA/", :credit_account_id, :required_nullable, "CRACC001", "CRACC001", "BAD ACCT"},
      {":79:/CNDC/", :credit_nationality_declaration, :optional, "GB", "GB", "GBR"},
      {":79:/IDPS/", :debit_party_stock_id, :required, "PRT01", "PRT01", "prt01"},
      {":79:/UDRA/", :debit_account_id, :required_nullable, "DBACC001", "DBACC001", "123456789"},
      {":79:/CNDD/", :debit_nationality_declaration, :optional, "IE", "IE", "12"},
      {":35A:", :quantity, :required, "12345,6789", Decimal.new("12345.6789"), "12345"},
      {":32B:", :consideration, :optional, "EUR99999,50",
       %Money{currency: "EUR", amount: Decimal.new("99999.50")}, "EU99,50"},
      {":79:/IBRK/", :broker_id, :optional, "BRK01", "BRK01", "BRK-1"},
      {":79:/SCIR/", :settled_by_circles_timestamp, :optional, ts, ts_val,
       "20259917090000000000"},
      {":20:", :transaction_reference, :optional, "REF-2025/A:1", "REF-2025/A:1", "/BADREF"},
      {":79:/STAK/", :taken_timestamp, :required, ts, ts_val, "bad"},
      {":79:/EREG/", :registered_date, :optional, date, date_val, "20250230"},
      {":79:/TREG/", :registered_time, :optional, time, time_val, "256000"},
      {":79:/SRES/", :responded_timestamp, :optional, ts, ts_val, "2025091709000012345"},
      {":79:/CRRS/", :registration_request_status, :required, "W", "W", "Z"},
      {":79:/SVAL/", :value_timestamp, :required, ts, ts_val, "20250917250000000000"},
      {":79:/CBDR/", :bad_delivery_reason, :optional, "O", "O", "Z"},
      {":79:/CTXT/", :transaction_type, :required, "DEL", "DEL", "ZZZ"},
      {":79:/CBDS/", :bad_delivery_status, :optional, "W", "W", "Z"},
      {":79:/VG1U/", :group_1_units, :optional, "10000,0000", Decimal.new("10000.0000"), ",5"},
      {":79:/VG2U/", :group_2_units, :optional, "2345,6789", Decimal.new("2345.6789"), "10.5"},
      {":79:/UCPR/", :credit_party_transaction_reference, :optional, "CRED+REF(01)",
       "CRED+REF(01)", "CRED//REF"},
      {":79:/UDPR/", :debit_party_transaction_reference, :optional, "DEBT'REF.01?",
       "DEBT'REF.01?", "DEBT_REF"}
    ]

    v2_only = [
      :transaction_reference,
      :group_1_units,
      :group_2_units,
      :credit_party_transaction_reference,
      :debit_party_transaction_reference
    ]

    [
      %{
        mod: LRRA,
        type: "LRRA",
        version: 1,
        bad_version: 2,
        direction: :request,
        participant_id: :required,
        fields: [
          {":79:/ITXN/", :transaction_id, :required, "TXN1", "TXN1", "bad"},
          {":35B:", :isin, :required, "ISIN GB0010020041", "GB0010020041", "ISIN SHORT"},
          {":79:/NRRD/", :registration_request_drop_number, :required, "0001", 1, "ABCD"},
          {":79:/EREG/", :registered_date, :optional, date, date_val, "20251301"},
          {":79:/TREG/", :registered_time, :optional, time, time_val, "990000"},
          {":79:/CBDR/", :bad_delivery_reason, :optional, "A", "A", "Q"}
        ],
        tail: []
      },
      %{
        mod: LRRQ,
        type: "LRRQ",
        version: 1,
        bad_version: 3,
        direction: :request,
        participant_id: :required,
        fields: [
          {":79:/ERUR/", :rur_available_date, :optional, date, date_val, "20250001"},
          {":79:/CRRS/", :registration_request_status, :required, "A", "A", "X"}
        ],
        tail: []
      },
      %{
        mod: LRRQ,
        type: "LRRQ",
        version: 2,
        bad_version: 0,
        direction: :request,
        participant_id: :required,
        fields: [
          {":79:/ERUR/", :rur_available_date, :optional, date, date_val, "20250229"},
          {":79:/CRRS/", :registration_request_status, :required, "R", "R", "X"}
        ],
        tail: []
      },
      %{
        mod: LSDP,
        type: "LSDP",
        version: 1,
        bad_version: 2,
        direction: :response,
        participant_id: :required,
        fields: [
          {":79:/ITXN/", :transaction_id, :required, "DEP001", "DEP001", "DEP-001"},
          {":35B:", :isin, :required, "ISIN GB0010020041", "GB0010020041", "NOISIN"},
          {":79:/NRRD/", :registration_request_drop_number, :required, "4", 4, "12345"},
          {":79:/SRUR/", :rur_available_timestamp, :required, ts, ts_val, "1234"},
          {":79:/ICPS/", :credit_party_stock_id, :required, "PRT02", "PRT02", "123456"},
          {":79:/UCRA/", :credit_account_id, :required_nullable, "ACCT01", "ACCT01", "A B"},
          {":79:/CNDC/", :credit_nationality_declaration, :optional, "GB", "GB", "G"},
          {":79:/CNDD/", :debit_nationality_declaration, :optional, "US", "US", "us"},
          {":35A:", :quantity, :required, "500,", Decimal.new("500"), "500"},
          {":79:/IBRK/", :broker_id, :optional, "BRK01", "BRK01", "brk"},
          {":79:/UDES/", :designation, :required, "DESIG1", "DESIG1", "DES IG"},
          {":20:", :transaction_reference, :required, "DEPREF-01", "DEPREF-01", "DEPREF/"},
          {":79:/STAK/", :taken_timestamp, :required, ts, ts_val, "short"},
          {":79:/EREG/", :registered_date, :optional, date, date_val, "bad"},
          {":79:/TREG/", :registered_time, :optional, time, time_val, "bad"},
          {":79:/SRES/", :responded_timestamp, :optional, ts, ts_val, "bad"},
          {":79:/CRRS/", :registration_request_status, :required, "R", "R", "Z"},
          {":79:/SVAL/", :value_timestamp, :optional, ts, ts_val, "bad"},
          {":79:/CBDR/", :bad_delivery_reason, :optional, "V", "V", "Z"},
          {":79:/ECET/", :certification_date, :optional, date, date_val, "bad"},
          {":79:/UCTR/", :certification_reference, :optional, "CertRef-01/a", "CertRef-01/a",
           "   "},
          {":79:/CBDS/", :bad_delivery_status, :optional, "C", "C", "Z"},
          {":79:/CCLN/", :counter_location, :required, "L", "L", "Z"},
          {":79:/FDMT/", :dematerialisation_only, :required, "Y", true, "X"}
        ],
        tail: [":18A:0", ":18A:0", ":79:/CIVT/I", ":79:/MINV/Jane", ":79:/ALN1/1 St", ":18A:1"]
      },
      %{
        mod: LSWP,
        type: "LSWP",
        version: 1,
        bad_version: 2,
        direction: :response,
        participant_id: :required,
        fields: [
          {":79:/ITXN/", :transaction_id, :required, "WDL001", "WDL001", "wdl"},
          {":35B:", :isin, :required, "ISIN GB0010020041", "GB0010020041", "ISIN bad"},
          {":79:/NRRD/", :registration_request_drop_number, :required, "2", 2, "99999"},
          {":79:/SRUR/", :rur_available_timestamp, :required, ts, ts_val, "bad"},
          {":79:/CNDC/", :credit_nationality_declaration, :optional, "FR", "FR", "1A"},
          {":79:/IDPS/", :debit_party_stock_id, :required, "PRT01", "PRT01", "123456"},
          {":79:/UDRA/", :debit_account_id, :required_nullable, "ACCT02", "ACCT02", "BAD 1"},
          {":79:/CNDD/", :debit_nationality_declaration, :optional, "DE", "DE", "DEU"},
          {":35A:", :quantity, :required, "750,25", Decimal.new("750.25"), "N750,25"},
          {":79:/IBRK/", :broker_id, :optional, "BRK02", "BRK02", "BRK_2"},
          {":79:/SCIR/", :settled_by_circles_timestamp, :optional, ts, ts_val, "bad"},
          {":79:/UDES/", :designation, :required, "WDLDES1", "WDLDES1", "123456789"},
          {":79:/STAK/", :taken_timestamp, :required, ts, ts_val, "bad"},
          {":79:/EREG/", :registered_date, :optional, date, date_val, "bad"},
          {":79:/TREG/", :registered_time, :optional, time, time_val, "bad"},
          {":79:/SRES/", :responded_timestamp, :optional, ts, ts_val, "bad"},
          {":79:/CRRS/", :registration_request_status, :required, "T", "T", "Z"},
          {":79:/SVAL/", :value_timestamp, :required, ts, ts_val, "bad"},
          {":79:/CBDR/", :bad_delivery_reason, :optional, "T", "T", "Z"},
          {":79:/CBDS/", :bad_delivery_status, :optional, "S", "S", "Z"},
          {":79:/CCLN/", :counter_location, :required, "D", "D", "X"}
        ],
        tail: [":18A:0", ":79:/CIVT/C", ":79:/MINV/Acme", ":79:/ALN1/2 Rd", ":18A:1"]
      },
      %{
        mod: LPPP,
        type: "LPPP",
        version: 1,
        bad_version: 3,
        direction: :response,
        participant_id: :required,
        fields: Enum.reject(lppp_v2_fields, fn {_, attr, _, _, _, _} -> attr in v2_only end),
        tail: []
      },
      %{
        mod: LPPP,
        type: "LPPP",
        version: 2,
        bad_version: 0,
        direction: :response,
        participant_id: :required,
        fields: lppp_v2_fields,
        tail: []
      },
      %{
        mod: LCRP,
        type: "LCRP",
        version: 1,
        bad_version: 2,
        direction: :response,
        participant_id: :required,
        fields: [
          {":35B:", :isin, :required, "ISIN GB0010020041", "GB0010020041", "bad"},
          {":79:/SCIR/", :settled_by_circles_timestamp, :required, ts, ts_val, "bad"},
          {":79:/NRUR/", :number_of_rurs, :required, "12345678", 12_345_678, "123456789"}
        ],
        tail: []
      },
      %{
        mod: LRAP,
        type: "LRAP",
        version: 1,
        bad_version: 2,
        direction: :response,
        participant_id: :required,
        fields: [
          {":79:/ITXN/", :transaction_id, :required, "RAP001", "RAP001", "bad"},
          {":35B:", :isin, :required, "ISIN GB0010020041", "GB0010020041", "bad"},
          {":79:/NRRD/", :registration_request_drop_number, :required, "1", 1, "12345"},
          {":79:/SRUR/", :rur_available_timestamp, :required, ts, ts_val, "bad"},
          {":79:/ICPS/", :credit_party_stock_id, :optional, "PRT02", "PRT02", "123456"},
          {":79:/UCRA/", :credit_account_id, :optional_nullable, "CR01", "CR01", "CR 01"},
          {":79:/CNDC/", :credit_nationality_declaration, :optional, "GB", "GB", "1"},
          {":79:/IDPS/", :debit_party_stock_id, :optional, "PRT01", "PRT01", "123456"},
          {":79:/UDRA/", :debit_account_id, :optional_nullable, "DR01", "DR01", "DR 01"},
          {":79:/CNDD/", :debit_nationality_declaration, :optional, "IE", "IE", "1"},
          {":35A:", :quantity, :required, "100,00", Decimal.new("100.00"), "100"},
          {":79:/SCIR/", :settled_by_circles_timestamp, :optional, ts, ts_val, "bad"},
          {":20:", :transaction_reference, :optional, "RAP-REF-1", "RAP-REF-1", "A//B"},
          {":79:/STAK/", :taken_timestamp, :required, ts, ts_val, "bad"},
          {":79:/SRES/", :responded_timestamp, :optional, ts, ts_val, "bad"},
          {":79:/CRRS/", :registration_request_status, :required, "G", "G", "Z"},
          {":79:/SVAL/", :value_timestamp, :required, ts, ts_val, "bad"},
          {":79:/CTXT/", :transaction_type, :required, "REG", "REG", "BAD"}
        ],
        tail: []
      },
      %{
        mod: LSTP,
        type: "LSTP",
        version: 1,
        bad_version: 2,
        direction: :response,
        participant_id: :required,
        # Credit-side full instance (debit side tested separately due to §21.2.7.4 mutual exclusion)
        fields: [
          {":79:/ITXN/", :transaction_id, :required, "STR001", "STR001", "bad"},
          {":35B:", :isin, :required, "ISIN GB0010020041", "GB0010020041", "bad"},
          {":79:/NRRD/", :registration_request_drop_number, :required, "1", 1, "bad"},
          {":79:/SRUR/", :rur_available_timestamp, :required, ts, ts_val, "bad"},
          {":79:/ICPS/", :credit_party_stock_id, :optional, "PRT02", "PRT02", "123456"},
          {":79:/UCRA/", :credit_account_id, :optional_nullable, "CR01", "CR01", "CR 01"},
          {":35A:", :quantity, :required, "5000,", Decimal.new("5000"), "5000"},
          {":79:/SCIR/", :settled_by_circles_timestamp, :optional, ts, ts_val, "bad"},
          {":79:/STAK/", :taken_timestamp, :required, ts, ts_val, "bad"},
          {":79:/EREG/", :registered_date, :optional, date, date_val, "bad"},
          {":79:/TREG/", :registered_time, :optional, time, time_val, "bad"},
          {":79:/SRES/", :responded_timestamp, :optional, ts, ts_val, "bad"},
          {":79:/CRRS/", :registration_request_status, :required, "R", "R", "Z"},
          {":79:/SVAL/", :value_timestamp, :optional, ts, ts_val, "bad"},
          {":79:/CBDR/", :bad_delivery_reason, :optional, "R", "R", "Z"},
          {":79:/CTXT/", :transaction_type, :required, "RCN", "RCN", "BAD"},
          {":79:/CBDS/", :bad_delivery_status, :optional, "T", "T", "Z"}
        ],
        tail: []
      },
      %{
        mod: LSRP,
        type: "LSRP",
        version: 1,
        bad_version: 2,
        direction: :response,
        participant_id: :required,
        fields: [
          {":79:/ITXN/", :transaction_id, :required, "STR002", "STR002", "bad"},
          {":79:/SCIR/", :settled_by_circles_timestamp, :optional, ts, ts_val, "bad"},
          {":79:/NRUR/", :number_of_rurs, :required, "0", 0, "bad"}
        ],
        tail: []
      },
      %{
        mod: OFTQ,
        type: "OFTQ",
        version: 1,
        bad_version: 2,
        direction: :request,
        participant_id: :forbidden,
        fields: [],
        tail: []
      },
      %{
        mod: OFTP,
        type: "OFTP",
        version: 1,
        bad_version: 2,
        direction: :response,
        participant_id: :optional,
        fields: [
          {":79:/UFTQ/", :sequence_number, :required, "0003457", 3457, "0000000"},
          {":79:/SINP/", :input_timestamp, :required, ts, ts_val, "bad"},
          {":79:/NFTS/", :successful_items, :required, "12", 12, "123456789"},
          {":79:/NFTI/", :invalid_items, :required, "3", 3, "bad"},
          {":79:/NFTU/", :unsuccessful_items, :required, "4", 4, "bad"}
        ],
        tail: []
      },
      %{
        mod: OFNP,
        type: "OFNP",
        version: 1,
        bad_version: 2,
        direction: :response,
        participant_id: :optional,
        fields: [
          {":79:/UFTQ/", :sequence_number, :required, "0003457", 3457, "123"},
          {":79:/SPRC/", :processed_timestamp, :required, ts, ts_val, "bad"},
          {":79:/NEVT/", :event_number, :required, "9999", 9999, "10000"},
          {":79:/UPAR/", :user_parameter, :optional, "Param text 123", "Param text 123", "   "}
        ],
        tail: []
      },
      %{
        mod: OFIQ,
        type: "OFIQ",
        version: 1,
        bad_version: 2,
        direction: :request,
        participant_id: :forbidden,
        fields: [
          {":79:/UFTQ/", :sequence_number, :required, "9999999", 9_999_999, "0000000"}
        ],
        tail: []
      },
      %{
        mod: OAKP,
        type: "OAKP",
        version: 1,
        bad_version: 2,
        direction: :response,
        participant_id: :optional,
        fields: [
          {":79:/UFTQ/", :sequence_number, :required, "0000001", 1, "0000000"},
          {":79:/HSEQ/", :item_number, :required, "00000009", 9, "9"},
          {":79:/SPRC/", :processed_timestamp, :required, ts, ts_val, "bad"}
        ],
        tail: []
      },
      %{
        mod: ONKP,
        type: "ONKP",
        version: 1,
        bad_version: 2,
        direction: :response,
        participant_id: :optional,
        fields: [
          {":79:/UFTQ/", :sequence_number, :required, "0003457", 3457, "0000000"},
          {":79:/HSEQ/", :item_number, :required, "00000002", 2, "2"},
          {":79:/SPRC/", :processed_timestamp, :required, ts, ts_val, "bad"},
          {":79:/NEVT/", :event_number, :required, "0123", 123, "12345"},
          {":79:/UPAR/", :user_parameter, :optional, "Bad value", "Bad value", "bad|pipe"},
          {":79:/HSMT/", :sub_message_type, :required, "ADVN", "ADVN", "advn"},
          {":79:/HVRN/", :version, :required, "008", 8, "8"},
          {":79:/ITAG/", :field_tag, :optional, ":79:/ITXN/", ":79:/ITXN/", "lowercase"},
          {":18A:", :block_count, :optional, "99", 99, "100"}
        ],
        tail: []
      },
      %{
        mod: MRSQ,
        type: "MRSQ",
        version: 1,
        bad_version: 2,
        direction: :request,
        participant_id: :required,
        fields: [
          {":35B:", :isin, :required, "ISIN GB0010020041", "GB0010020041", "GB0010020041"},
          {":67A:", :balance_date, :required, date, date_val, "20250230"},
          {":60B:", :balance, :required, "N123456789012,34", Decimal.new("-123456789012.34"),
           "-100,"}
        ],
        tail: []
      },
      %{
        mod: MRAQ,
        type: "MRAQ",
        version: 1,
        bad_version: 3,
        direction: :request,
        participant_id: :required,
        fields: [
          {":35B:", :isin, :required, "ISIN GB0010020041", "GB0010020041", "ISIN BAD"},
          {":67A:", :balance_date, :required, date, date_val, "20251301"},
          {":60B:", :balance, :optional, "5000,25", Decimal.new("5000.25"), "5000"},
          {":79:/IPRT/", :participant_id, :optional, "PRT01", "PRT01", "PRT012"},
          {":83C:", :account_id, :optional_nullable, "ACCT0001", "ACCT0001", "BAD ACCT"},
          {":79:/FLRM/", :last_reconciliation_message, :optional, "Y", true, "X"}
        ],
        tail: []
      },
      %{
        mod: MRAQ,
        type: "MRAQ",
        version: 2,
        bad_version: 3,
        direction: :request,
        participant_id: :required,
        fields: [
          {":35B:", :isin, :required, "ISIN GB0010020041", "GB0010020041", "ISIN BAD"},
          {":67A:", :balance_date, :required, date, date_val, "20251301"},
          {":60B:", :balance, :optional, "5000,25", Decimal.new("5000.25"), "N"},
          {":79:/IPRT/", :participant_id, :optional, "PRT01", "PRT01", "prt01"},
          {":83C:", :account_id, :optional_nullable, "        ", "        ", "123456789"},
          {":79:/FLRM/", :last_reconciliation_message, :optional, "N", false, "1"},
          {":79:/VG1B/", :group_1_balance, :optional, "3000,00", Decimal.new("3000.00"), "N,5"},
          {":79:/VG2B/", :group_2_balance, :optional, "N2000,25", Decimal.new("-2000.25"),
           "N123456789012345,"}
        ],
        tail: []
      },
      %{
        mod: MRCQ,
        type: "MRCQ",
        version: 1,
        bad_version: 3,
        direction: :request,
        participant_id: :required,
        fields: [
          {":35B:", :isin, :required, "ISIN GB0010020041", "GB0010020041", "ISIN BAD"},
          {":67A:", :balance_date, :required, date, date_val, "2025091"},
          {":60B:", :balance, :optional, "N500,", Decimal.new("-500"), "NN500,"},
          {":79:/IPRT/", :participant_id, :optional, "MEM01", "MEM01", "MEM-1"},
          {":83C:", :account_id, :optional_nullable, "ACC1", "ACC1", "acc1"},
          {":79:/FLRM/", :last_reconciliation_message, :optional, "Y", true, "y"}
        ],
        tail: []
      },
      %{
        mod: MRCQ,
        type: "MRCQ",
        version: 2,
        bad_version: 3,
        direction: :request,
        participant_id: :required,
        fields: [
          {":35B:", :isin, :required, "ISIN GB0010020041", "GB0010020041", "ISIN BAD"},
          {":67A:", :balance_date, :required, date, date_val, "2025091"},
          {":60B:", :balance, :optional, "1000,50", Decimal.new("1000.50"), "1000.50"},
          {":79:/IPRT/", :participant_id, :optional, "MEM01", "MEM01", "123456"},
          {":83C:", :account_id, :optional_nullable, "ACC1", "ACC1", "A B"},
          {":79:/FLRM/", :last_reconciliation_message, :optional, "N", false, "Z"},
          {":79:/VG1B/", :group_1_balance, :optional, "600,25", Decimal.new("600.25"), "-600,25"},
          {":79:/VG2B/", :group_2_balance, :optional, "400,25", Decimal.new("400.25"), "400"}
        ],
        tail: []
      },
      %{
        mod: MRXQ,
        type: "MRXQ",
        version: 1,
        bad_version: 2,
        direction: :request,
        participant_id: :required,
        fields: [
          {":35B:", :isin, :required, "ISIN GB0010020041", "GB0010020041", "ISIN BAD"},
          {":67A:", :balance_date, :required, date, date_val, "20250931"},
          {":60B:", :balance, :optional, "0,", Decimal.new("0"), ","},
          {":79:/IPRT/", :participant_id, :optional, "PRT99", "PRT99", "PRT999"},
          {":83C:", :account_id, :optional_nullable, "INTRA01", "INTRA01", "INTRA 01"},
          {":79:/FLRM/", :last_reconciliation_message, :optional, "Y", true, "YES"}
        ],
        tail: []
      },
      %{
        mod: AUBN,
        type: "AUBN",
        version: 1,
        bad_version: 2,
        direction: :request,
        participant_id: :required,
        fields: [
          {":79:/IRGS/", :registrar_id, :required, "REG01", "REG01", "REG012"},
          {":79:/IRBI/", :reg_batch_id, :required, "BATCH123456789012345", "BATCH123456789012345",
           "BATCH1234567890123456"},
          {":35B:", :isin, :required, "ISIN GB0010020041", "GB0010020041", "GB0010020041"},
          {":79:/EISD/", :intended_settlement_date, :required, date, date_val, "20250229"},
          {":79:/NRCN/", :reg_control_number_regs, :required, "99999999", 99_999_999,
           "100000000"},
          {":79:/VRCQ/", :reg_control_quantity, :required, "123456789012,34",
           Decimal.new("123456789012.34"), "N100,"}
        ],
        tail: []
      },
      %{
        mod: AUBD,
        type: "AUBD",
        version: 1,
        bad_version: 2,
        direction: :request,
        participant_id: :required,
        fields: [
          {":79:/IRGS/", :registrar_id, :required, "REG01", "REG01", "reg01"},
          {":79:/IRBI/", :reg_batch_id, :required, "BATCH01", "BATCH01", "BATCH-01"},
          {":35B:", :isin, :required, "ISIN GB0010020041", "GB0010020041", "ISIN bad000000001"},
          {":79:/EISD/", :intended_settlement_date, :required, date, date_val, "20259901"}
        ],
        tail: []
      },
      %{
        mod: AUBQ,
        type: "AUBQ",
        version: 1,
        bad_version: 2,
        direction: :request,
        participant_id: :required,
        fields: [
          {":79:/EISD/", :intended_settlement_date, :optional, date, date_val, "bad"},
          {":79:/CRBS/", :reg_batch_status, :optional, "A", "A", "E"}
        ],
        tail: []
      },
      %{
        mod: AUBP,
        type: "AUBP",
        version: 1,
        bad_version: 2,
        direction: :response,
        participant_id: :required,
        fields: [
          {":79:/IRBI/", :reg_batch_id, :required, "BATCH123456789012345", "BATCH123456789012345",
           "BATCH-1"},
          {":35B:", :isin, :required, "ISIN GB0010020041", "GB0010020041", "ISIN SHORT"},
          {":79:/EISD/", :intended_settlement_date, :required, date, date_val, "2025091"},
          {":79:/CRBS/", :reg_batch_status, :required, "Z", "Z", "X"},
          {":79:/NRCN/", :reg_control_number_regs, :required, "50", 50, "123456789"},
          {":79:/VRCQ/", :reg_control_quantity, :required, "10000,00", Decimal.new("10000.00"),
           "10000"},
          {":79:/NRTR/", :reg_total_number_received, :required, "0", 0, "123456789"},
          {":79:/VRQR/", :reg_total_quantity_received, :required, "0,00", Decimal.new("0.00"),
           "N1,"}
        ],
        tail: []
      },
      %{
        mod: ABTQ,
        type: "ABTQ",
        version: 1,
        bad_version: 2,
        direction: :request,
        participant_id: :required,
        fields: [
          {":79:/IRBI/", :reg_batch_id, :optional, "BATCH01", "BATCH01", "batch01"},
          {":35B:", :isin, :optional, "ISIN GB0010020041", "GB0010020041", "ISIN 123"},
          {":79:/EISD/", :intended_settlement_date, :optional, date, date_val, "20250230"},
          {":79:/ITXN/", :transaction_id, :optional, "TXN0123456789ABC", "TXN0123456789ABC",
           "TXN0123456789ABCD"},
          {":20:", :transaction_reference, :optional, "REF-2025/01", "REF-2025/01", "REF//01"}
        ],
        tail: []
      },
      %{
        mod: ABTP,
        type: "ABTP",
        version: 1,
        bad_version: 2,
        direction: :response,
        participant_id: :required,
        fields: [
          {":79:/IRBI/", :reg_batch_id, :required, "BATCH01", "BATCH01", "123456789012345678901"},
          {":35B:", :isin, :required, "ISIN GB0010020041", "GB0010020041", "GB0010020041"},
          {":79:/EISD/", :intended_settlement_date, :required, date, date_val, "20251301"},
          {":79:/ITXN/", :transaction_id, :required, "TXN0123456789ABC", "TXN0123456789ABC",
           "TXN-1"},
          {":20:", :transaction_reference, :optional, "REF+01(A)", "REF+01(A)", "/BAD"},
          {":35A:", :quantity, :required, "750,5", Decimal.new("750.5"), "N750,5"},
          {":79:/CTXS/", :transaction_status, :required, "I", "I", "L"}
        ],
        tail: []
      },
      %{
        mod: FSRQ,
        type: "FSRQ",
        version: 1,
        bad_version: 2,
        direction: :request,
        participant_id: :required,
        fields: [
          {":79:/ESEL/", :selection_date, :required, date, date_val, "20250931"},
          {":35B:", :isin, :required, "ISIN GB0010020041", "GB0010020041", "ISIN bad"}
        ],
        tail: []
      },
      %{
        mod: FSRP,
        type: "FSRP",
        version: 1,
        bad_version: 2,
        direction: :response,
        participant_id: :required,
        fields: [
          {":35B:", :isin, :required, "ISIN GB0010020041", "GB0010020041", "ISIN BAD"},
          {":79:/IRGS/", :registrar_id, :required, "REG01", "REG01", "REG012"},
          {":79:/CSCS/", :security_status, :required, "E", "E", "A"},
          {":60B:", :balance, :required, "N999999,99", Decimal.new("-999999.99"), "-999,"},
          {":79:/CSRE/", :reconciliation_status, :required, "R", "R", "P"},
          {":79:/FROV/", :recon_override, :required, "N", false, "X"},
          {":79:/CBAS/", :balance_recon_status, :required, "P", "P", "Q"},
          {":79:/SBRC/", :balance_reconciliation_timestamp, :required, ts, ts_val, "20250917"},
          {":79:/CARS/", :account_recon_status, :required, "R", "R", "Q"},
          {":79:/SARC/", :account_reconciliation_timestamp, :required, ts, ts_val, "bad"},
          {":79:/CFUS/", :full_recon_status, :required, "Q", "Q", "Z"},
          {":79:/SFRC/", :full_reconciliation_timestamp, :required, ts, ts_val,
           "2025091709000012345"},
          {":79:/CIRS/", :intra_day_recon_status, :required, "F", "F", "Q"},
          {":79:/SIDT/", :intra_day_recon_timestamp, :required, ts, ts_val,
           "20251317090000123456"},
          {":79:/ESRD/", :security_reconciliation_date, :required, date, date_val, "20250230"},
          {":79:/SUPD/", :update_timestamp, :required, ts, ts_val, "20250917250000000000"},
          {":79:/NCPU/", :cpu_pin, :required, "12345678", 12_345_678, "123456789"}
        ],
        tail: []
      },
      %{
        mod: HIDA,
        type: "HIDA",
        version: 1,
        bad_version: 2,
        direction: :request,
        participant_id: :required,
        fields: [
          {":79:/ITXN/", :transaction_id, :optional, "TXN0123456789ABC", "TXN0123456789ABC",
           "TXN-1"},
          {":20:", :transaction_reference, :optional, "REF-2025/01", "REF-2025/01", "/BAD"}
        ],
        tail: [":18A:0"]
      },
      %{
        mod: HIAA,
        type: "HIAA",
        version: 1,
        bad_version: 2,
        direction: :request,
        participant_id: :required,
        fields: [
          {":79:/ITXN/", :transaction_id, :optional, "TXN0123456789ABC", "TXN0123456789ABC",
           "12345678901234567"},
          {":20:", :transaction_reference, :optional, "UT-REF:01", "UT-REF:01", "REF//01"}
        ],
        tail: [":18A:0"]
      },
      %{
        mod: HPIA,
        type: "HPIA",
        version: 1,
        bad_version: 2,
        direction: :request,
        participant_id: :required,
        fields: [
          {":79:/IPII/", :proxy_instruction_id, :optional, "PROXY12345", "PROXY12345",
           "PROXY123456"},
          {":79:/UPIF/", :proxy_instruction_reference, :optional, "/PROXY//REF/01/",
           "/PROXY//REF/01/", "proxy_ref"}
        ],
        tail: [":18A:0"]
      },
      %{
        mod: ASCN,
        type: "ASCN",
        version: 1,
        bad_version: 2,
        direction: :request,
        participant_id: :required,
        fields: [
          {":79:/ITXN/", :transaction_id, :optional, "DEP0123456789ABC", "DEP0123456789ABC",
           "dep1"},
          {":20:", :transaction_reference, :optional, "DEPREF-01", "DEPREF-01", "DEPREF/"},
          {":35E:", :certificate_number, :optional, "CERT12345678", "CERT12345678",
           "CERT123456789"},
          {":35F:", :registrars_account_folio_number, :optional, "FOLIO-12345", "FOLIO-12345",
           "   "}
        ],
        tail: []
      },
      %{
        mod: ASCD,
        type: "ASCD",
        version: 1,
        bad_version: 2,
        direction: :request,
        participant_id: :required,
        fields: [
          {":79:/ITXN/", :transaction_id, :optional, "DEP0123456789ABC", "DEP0123456789ABC",
           "DEP-1"},
          {":20:", :transaction_reference, :optional, "DEPREF-02", "DEPREF-02", "/DEPREF"},
          {":35E:", :certificate_number, :optional, "CERT-99", "CERT-99", "bad|pipe"},
          {":35F:", :registrars_account_folio_number, :optional, "FOLIO-99", "FOLIO-99",
           String.duplicate("F", 26)}
        ],
        tail: []
      },
      %{
        mod: ABAN,
        type: "ABAN",
        version: 2,
        bad_version: 1,
        direction: :request,
        participant_id: :required,
        fields: [],
        tail: [":79:/ITXN/RES001", ":79:/NSRN/PRT01REF001", ":18A:1"]
      },
      %{
        mod: ACXQ,
        type: "ACXQ",
        version: 2,
        bad_version: 1,
        direction: :request,
        participant_id: :required,
        fields: [
          {":79:/ILTI/", :link_id, :required, "LINK0123456789AB", "LINK0123456789AB",
           "LINK0123456789ABC"}
        ],
        tail: []
      },
      %{
        mod: ACXP,
        type: "ACXP",
        version: 2,
        bad_version: 1,
        direction: :response,
        participant_id: :required,
        fields: [
          {":79:/ITXN/", :transaction_id, :required, "TXN0123456789ABC", "TXN0123456789ABC",
           "bad"},
          {":20:", :transaction_reference, :optional, "LINKREF-1", "LINKREF-1", "LINK//1"},
          {":79:/CTXT/", :transaction_type, :required, "DEL", "DEL", "ZZZ"},
          {":79:/ILTI/", :link_id, :required, "LINK0123456789AB", "LINK0123456789AB", "LINK-1"}
        ],
        tail: []
      },
      %{
        mod: ATMQ,
        type: "ATMQ",
        version: 1,
        bad_version: 2,
        direction: :request,
        participant_id: :required,
        fields: [
          {":79:/EISD/", :intended_settlement_date, :optional, date, date_val, "20250230"},
          {":79:/ICOP/", :counterparty_id, :optional, "CPTY1", "CPTY1", "CPTY12"}
        ],
        tail: []
      },
      %{
        mod: ATMP,
        type: "ATMP",
        version: 1,
        bad_version: 2,
        direction: :response,
        participant_id: :required,
        fields: [
          {":79:/ITXN/", :transaction_id, :required, "TXN0123456789ABC", "TXN0123456789ABC",
           "TXN-1"},
          {":20:", :transaction_reference, :required, "TOLREF-1", "TOLREF-1", "/TOL"},
          {":79:/CTXT/", :transaction_type, :required, "DEL", "DEL", "XXX"},
          {":79:/EISD/", :intended_settlement_date, :required, date, date_val, "20251301"},
          {":79:/ICOP/", :counterparty_id, :optional, "CPTY1", "CPTY1", "cpty1"},
          {":32B:", :consideration, :required, "GBP1000,00",
           %Money{currency: "GBP", amount: Decimal.new("1000.00")}, "GBPN1000,00"},
          {":79:/VOGC/", :original_consideration, :required, "GBP1000,50",
           %Money{currency: "GBP", amount: Decimal.new("1000.50")}, "GB1000,50"}
        ],
        tail: []
      },
      %{
        mod: AEAN,
        type: "AEAN",
        version: 1,
        bad_version: 2,
        direction: :request,
        participant_id: :required,
        fields: [],
        tail: [":79:/ITXN/AESN001", ":18A:1"]
      },
      %{
        mod: AEAD,
        type: "AEAD",
        version: 1,
        bad_version: 2,
        direction: :request,
        participant_id: :required,
        fields: [],
        tail: [":79:/ITXN/AESN001", ":79:/DSHN/Rejected", ":18A:1"]
      },
      %{
        mod: AVCA,
        type: "AVCA",
        version: 1,
        bad_version: 2,
        direction: :request,
        participant_id: :required,
        fields: [
          {":79:/ITXN/", :transaction_id, :optional, "PAY0123456789ABC", "PAY0123456789ABC",
           "PAY-1"},
          {":20:", :transaction_reference, :optional, "DIVREF-01", "DIVREF-01", "DIV//01"},
          {":31C:", :payment_date, :optional, date, date_val, "20250931"},
          {":79:/CTVB/", :tax_voucher_base_currency, :optional_nullable, "GBP", "GBP", "GB"},
          {":36:", :exchange_rate, :optional_nullable, "1,1525", Decimal.new("1.1525"), "1.1525"},
          {":79:/VHDG/", :holding_on_record_date, :optional, "25000,", Decimal.new("25000"),
           "N100,"},
          {":79:/VSIR/", :dividend_rate, :optional, "0,0525", Decimal.new("0.0525"), ",05"},
          {":79:/VGDP/", :gross_dividend_payable, :optional_nullable, "GBP1312,50",
           %Money{currency: "GBP", amount: Decimal.new("1312.50")}, "GBPN10,00"},
          {":79:/VTCD/", :tax_credit_or_deducted, :optional_nullable, "GBP131,25",
           %Money{currency: "GBP", amount: Decimal.new("131.25")}, "GBP131"},
          {":79:/VWHT/", :withholding_tax, :optional_nullable, "GBP196,88",
           %Money{currency: "GBP", amount: Decimal.new("196.88")}, "gbp1,00"},
          {":79:/VWTR/", :withholding_tax_rate, :optional_nullable, "15,00", Decimal.new("15.00"),
           "1000,00"},
          {":79:/VTXR/", :tax_rate, :optional_nullable, "20,00", Decimal.new("20.00"), "20.00"},
          {":79:/VNTT/", :notional_tax, :optional_nullable, "GBP50,00",
           %Money{currency: "GBP", amount: Decimal.new("50.00")}, "GB50,00"},
          {":79:/VSDP/", :scrip_drip_price, :optional_nullable, "GBP4,25",
           %Money{currency: "GBP", amount: Decimal.new("4.25")}, "GBP4.25"},
          {":79:/VCBF/", :cash_brought_forward, :optional_nullable, "GBP0,50",
           %Money{currency: "GBP", amount: Decimal.new("0.50")}, "GBP,50"},
          {":79:/VNDP/", :notional_dividend_payable, :optional_nullable, "GBP1312,50",
           %Money{currency: "GBP", amount: Decimal.new("1312.50")}, "GBPN1,00"},
          {":79:/VCSA/", :cost_of_shares_allotted, :optional_nullable, "GBP1309,00",
           %Money{currency: "GBP", amount: Decimal.new("1309.00")}, "1309,00"},
          {":79:/VCCF/", :cash_carried_forward, :optional_nullable, "GBP4,00",
           %Money{currency: "GBP", amount: Decimal.new("4.00")}, "GBP"},
          {":79:/EBGD/", :bargain_date, :optional_nullable, date, date_val, "20250230"},
          {":79:/EBSD/", :bargain_settlement_date, :optional_nullable, date, date_val,
           "20251301"},
          {":79:/VSTP/", :stamp_amount, :optional_nullable, "GBP6,55",
           %Money{currency: "GBP", amount: Decimal.new("6.55")}, "GBPN6,55"},
          {":79:/VCGA/", :charge_amount, :optional_nullable, "GBPN12,50",
           %Money{currency: "GBP", amount: Decimal.new("-12.50")}, "GBP-12,50"}
        ],
        tail: []
      },
      %{
        mod: ATXQ,
        type: "ATXQ",
        version: 18,
        bad_version: 17,
        direction: :request,
        participant_id: :required,
        fields: [],
        tail: [":79:/ITXN/TXN1", ":20:REF1", ":18A:1"]
      },
      %{
        mod: ATHQ,
        type: "ATHQ",
        version: 3,
        bad_version: 2,
        direction: :request,
        participant_id: :required,
        fields: [
          {":79:/ITXN/", :transaction_id, :optional, "TXN0123456789ABC", "TXN0123456789ABC",
           "bad"},
          {":20:", :transaction_reference, :optional, "HISTREF-1", "HISTREF-1", "/BAD"}
        ],
        tail: []
      },
      %{
        mod: ATSP,
        type: "ATSP",
        version: 3,
        bad_version: 2,
        direction: :response,
        participant_id: :required,
        fields: [
          {":79:/ITXN/", :transaction_id, :required, "TXN0123456789ABC", "TXN0123456789ABC",
           "TXN-1"},
          {":20:", :transaction_reference, :optional, "STATREF-1", "STATREF-1", "REF//1"},
          {":79:/CTXS/", :transaction_status, :required, "E", "E", "L"},
          {":79:/CPTS/", :party_transaction_status, :required, "I", "I", "O"},
          {":79:/CCTS/", :counterparty_transaction_status, :required, "M", "M", "W"},
          {":79:/SSCH/", :status_changed_timestamp, :required, ts, ts_val, "20250917"},
          {":79:/CTXT/", :transaction_type, :required, "DEL", "DEL", "ZZZ"},
          {":79:/NSDN/", :stock_deposit_link_drop_number, :optional, "9999", 9999, "10000"},
          {":79:/FPTU/", :pending_transaction_update, :required, "Y", true, "X"}
        ],
        tail: []
      },
      %{
        mod: ASMQ,
        type: "ASMQ",
        version: 2,
        bad_version: 1,
        direction: :request,
        participant_id: :required,
        fields: [
          {":79:/ITXN/", :transaction_id, :optional, "STR0123456789ABC", "STR0123456789ABC",
           "STR-1"},
          {":20:", :transaction_reference, :optional, "MOVREF-1", "MOVREF-1", "REF/"}
        ],
        tail: []
      },
      %{
        mod: ASMP,
        type: "ASMP",
        version: 2,
        bad_version: 1,
        direction: :response,
        participant_id: :required,
        fields: [
          {":79:/ITXN/", :transaction_id, :required, "STR0123456789ABC", "STR0123456789ABC",
           "str1"},
          {":20:", :transaction_reference, :optional, "MOVREF-1", "MOVREF-1", "/BAD"},
          {":83C:", :account_id, :required_nullable, "ACC01", "ACC01", "BAD 1"},
          {":79:/CTXT/", :transaction_type, :required, "STR", "STR", "BAD"},
          {":35B:", :isin, :required, "ISIN GB0010020041", "GB0010020041", "GB0010020041"},
          {":35A:", :quantity, :required, "1000,50", Decimal.new("1000.50"), "1000"},
          {":23:", :debit_or_credit, :required, "CREDIT", "CREDIT", "BOTH"}
        ],
        tail: []
      },
      %{
        mod: AFTQ,
        type: "AFTQ",
        version: 1,
        bad_version: 2,
        direction: :request,
        participant_id: :required,
        fields: [],
        tail: []
      },
      %{
        mod: AFTP,
        type: "AFTP",
        version: 1,
        bad_version: 2,
        direction: :response,
        participant_id: :required,
        fields: [
          {":79:/NSPB/", :sequence_priority_band, :required, "90", 90, "100"},
          {":79:/NSRP/", :sequence_resource_priority, :required, "50", 50, "100"},
          {":79:/EISD/", :intended_settlement_date, :required, date, date_val, "20250230"},
          {":79:/VSAM/", :sequence_amount, :required, "1234567890123456,78",
           Decimal.new("1234567890123456.78"), "12345678901234567,00"},
          {":79:/ITXN/", :transaction_id, :required, "TXN0123456789ABC", "TXN0123456789ABC",
           "TXN-1"},
          {":20:", :transaction_reference, :optional, "FAILREF-1", "FAILREF-1", "FAIL//1"},
          {":79:/CTXT/", :transaction_type, :required, "DEL", "DEL", "ZZZ"},
          {":79:/ICOP/", :counterparty_id, :optional, "CPTY1", "CPTY1", "CPTY12"},
          {":79:/CSFR/", :sse_failure_reason, :required, "SEC", "SEC", "NONE"},
          {":79:/FFRX/", :fail_received, :required, "N", false, "1"}
        ],
        tail: []
      }
    ]
  end

  test "every supported message template verifies full, minimal, missing, empty, nullable, invalid, duplicate, and swapped fields" do
    for spec <- message_specs() do
      hdr = header_lines(spec.type, spec.version, spec.direction, spec.participant_id)
      body = Enum.map(spec.fields, fn {prefix, _, _, wire, _, _} -> prefix <> wire end)
      full_raw = crlf(hdr ++ body ++ spec.tail)

      # 1. Full message decodes every field accurately
      assert {:ok, msg} = FtDexParser.parse_sub_message(full_raw)
      assert msg.__struct__ == spec.mod

      for {_, attr, _, _, expected, _} <- spec.fields do
        assert Map.fetch!(msg, attr) == expected,
               "#{spec.type} v#{spec.version} field #{attr}: expected #{inspect(expected)}, got #{inspect(Map.fetch!(msg, attr))}"
      end

      # 2. Minimal message (mandatory fields only) sets every optional field to nil
      minimal_body =
        for {prefix, _, presence, wire, _, _} <- spec.fields,
            presence in [:required, :required_nullable] do
          prefix <> wire
        end

      assert {:ok, min_msg} =
               FtDexParser.parse_sub_message(crlf(hdr ++ minimal_body ++ spec.tail))

      for {_, attr, presence, _, _, _} <- spec.fields,
          presence in [:optional, :optional_nullable] do
        assert Map.fetch!(min_msg, attr) == nil,
               "#{spec.type} v#{spec.version} optional field #{attr} should default to nil"
      end

      # 3. Direct Mod.parse/3 rejects wrong sub_message_type
      wrong_header = %CrestHeader{
        sub_message_type: "XXXX",
        version: spec.version,
        mode: "L",
        item_number: 2,
        item_response_number: if(spec.direction == :response, do: 2, else: nil),
        function_participant_id: if(spec.participant_id == :forbidden, do: nil, else: "REG01"),
        data_participant_id: if(spec.participant_id == :forbidden, do: nil, else: "REG01")
      }

      assert {:error, %Error{reason: :invalid_message_type, field: ":79:/HSMT/"}} =
               spec.mod.parse(wrong_header, [])

      # 4. Header version, direction, and participant ID rules
      bad_ver_hdr = header_lines(spec.type, spec.bad_version, spec.direction, spec.participant_id)

      assert {:error, %Error{reason: :unsupported_version, field: ":79:/HVRN/"}} =
               FtDexParser.parse_sub_message(crlf(bad_ver_hdr ++ body ++ spec.tail))

      wrong_dir = if spec.direction == :response, do: :request, else: :response

      wrong_dir_reason =
        if spec.direction == :response,
          do: :missing_item_response_number,
          else: :unexpected_item_response_number

      wrong_dir_hdr = header_lines(spec.type, spec.version, wrong_dir, spec.participant_id)

      assert {:error, %Error{reason: ^wrong_dir_reason, field: ":79:/HRSQ/"}} =
               FtDexParser.parse_sub_message(crlf(wrong_dir_hdr ++ body ++ spec.tail))

      case spec.participant_id do
        :required ->
          no_part_hdr = header_lines(spec.type, spec.version, spec.direction, :forbidden)

          assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/HDPI/"}} =
                   FtDexParser.parse_sub_message(crlf(no_part_hdr ++ body ++ spec.tail))

        :forbidden ->
          with_part_hdr = header_lines(spec.type, spec.version, spec.direction, :required)

          assert {:error, %Error{reason: :unexpected_field, field: ":79:/HDPI/"}} =
                   FtDexParser.parse_sub_message(crlf(with_part_hdr ++ body ++ spec.tail))

        :optional ->
          no_part_hdr = header_lines(spec.type, spec.version, spec.direction, :forbidden)

          assert {:ok, _} =
                   FtDexParser.parse_sub_message(crlf(no_part_hdr ++ body ++ spec.tail))
      end

      # 5. Per-field omission, empty/nullable, invalid value, and duplicate checks
      for {{prefix, attr, presence, wire, _, bad_wire}, idx} <- Enum.with_index(spec.fields) do
        omitted = List.delete_at(body, idx)

        if presence in [:required, :required_nullable] do
          assert {:error, %Error{reason: :missing_mandatory_field, field: ^prefix}} =
                   FtDexParser.parse_sub_message(crlf(hdr ++ omitted ++ spec.tail)),
                 "#{spec.type} v#{spec.version} omitting mandatory #{prefix}"
        else
          assert {:ok, omitted_msg} =
                   FtDexParser.parse_sub_message(crlf(hdr ++ omitted ++ spec.tail))

          assert Map.fetch!(omitted_msg, attr) == nil
        end

        empty = List.replace_at(body, idx, prefix)

        if presence in [:required_nullable, :optional_nullable] do
          assert {:ok, null_msg} =
                   FtDexParser.parse_sub_message(crlf(hdr ++ empty ++ spec.tail))

          assert Map.fetch!(null_msg, attr) == nil
        else
          assert {:error, %Error{reason: :empty_field_value, field: ^prefix}} =
                   FtDexParser.parse_sub_message(crlf(hdr ++ empty ++ spec.tail)),
                 "#{spec.type} v#{spec.version} empty non-nullable #{prefix}"
        end

        invalid = List.replace_at(body, idx, prefix <> bad_wire)

        assert {:error, %Error{reason: :invalid_field_value, field: ^prefix}} =
                 FtDexParser.parse_sub_message(crlf(hdr ++ invalid ++ spec.tail)),
               "#{spec.type} v#{spec.version} invalid #{prefix}#{bad_wire}"

        dup = List.insert_at(body, idx + 1, prefix <> wire)

        assert {:error, %Error{reason: :duplicate_field, field: ^prefix}} =
                 FtDexParser.parse_sub_message(crlf(hdr ++ dup ++ spec.tail)),
               "#{spec.type} v#{spec.version} duplicate #{prefix}"
      end

      # 6. Swapping any two adjacent fields is rejected
      if length(body) >= 2 do
        for idx <- 0..(length(body) - 2) do
          swapped =
            body
            |> List.replace_at(idx, Enum.at(body, idx + 1))
            |> List.replace_at(idx + 1, Enum.at(body, idx))

          assert {:error, %Error{reason: reason}} =
                   FtDexParser.parse_sub_message(crlf(hdr ++ swapped ++ spec.tail)),
                 "#{spec.type} v#{spec.version} swap at index #{idx} should fail"

          assert reason in [:missing_mandatory_field, :out_of_order_field]
        end
      end
    end
  end

  test "LPPP v001 rejects every v002-only field individually" do
    hdr = header_lines("LPPP", 1, :response, :required)

    base = [
      ":79:/ITXN/TXN1",
      ":35B:ISIN GB0010020041",
      ":79:/NRRD/1",
      ":79:/SRUR/20250917090000000000",
      ":79:/ICPS/PRT02",
      ":79:/UCRA/ACC2",
      ":79:/IDPS/PRT01",
      ":79:/UDRA/ACC1",
      ":35A:100,",
      ":79:/STAK/20250917090100000000",
      ":79:/CRRS/T",
      ":79:/SVAL/20250917090000000000",
      ":79:/CTXT/DEL"
    ]

    v2_insertions = [
      {9, ":20:TXREF1", ":20:"},
      {13, ":79:/VG1U/50,", ":79:/VG1U/"},
      {13, ":79:/VG2U/50,", ":79:/VG2U/"},
      {13, ":79:/UCPR/CREF1", ":79:/UCPR/"},
      {13, ":79:/UDPR/DREF1", ":79:/UDPR/"}
    ]

    for {pos, line, label} <- v2_insertions do
      raw = crlf(hdr ++ List.insert_at(base, pos, line))

      assert {:error, %Error{reason: :unexpected_field, field: ^label}} =
               FtDexParser.parse_sub_message(raw)
    end
  end

  test "MRAQ and MRCQ v001 reject v002-only group balance fields individually" do
    for type <- ["MRAQ", "MRCQ"],
        {line, label} <- [{":79:/VG1B/50,", ":79:/VG1B/"}, {":79:/VG2B/50,", ":79:/VG2B/"}] do
      raw =
        crlf(
          header_lines(type, 1, :request, :required) ++
            [":35B:ISIN GB0010020041", ":67A:20250917", line]
        )

      assert {:error, %Error{reason: :unexpected_field, field: ^label}} =
               FtDexParser.parse_sub_message(raw)
    end
  end

  test "LSTP debit-side fields (IDPS, UDRA) and all credit/debit conflict combinations" do
    hdr = header_lines("LSTP", 1, :response, :required)

    head = [
      ":79:/ITXN/STR001",
      ":35B:ISIN GB0010020041",
      ":79:/NRRD/1",
      ":79:/SRUR/20250917090000000000"
    ]

    tail = [
      ":35A:5000,",
      ":79:/STAK/20250917090100000000",
      ":79:/CRRS/T",
      ":79:/CTXT/STR"
    ]

    assert {:ok, %LSTP{debit_party_stock_id: "PRT01", debit_account_id: "        "}} =
             FtDexParser.parse_sub_message(
               crlf(hdr ++ head ++ [":79:/IDPS/PRT01", ":79:/UDRA/        "] ++ tail)
             )

    assert {:error, %Error{reason: :invalid_field_value, field: ":79:/IDPS/"}} =
             FtDexParser.parse_sub_message(crlf(hdr ++ head ++ [":79:/IDPS/123456"] ++ tail))

    assert {:error, %Error{reason: :invalid_field_value, field: ":79:/UDRA/"}} =
             FtDexParser.parse_sub_message(crlf(hdr ++ head ++ [":79:/UDRA/BAD 1"] ++ tail))

    for credit <- [[":79:/ICPS/PRT02"], [":79:/UCRA/"], [":79:/ICPS/PRT02", ":79:/UCRA/ACC2"]],
        debit <- [[":79:/IDPS/PRT01"], [":79:/UDRA/"], [":79:/IDPS/PRT01", ":79:/UDRA/ACC1"]] do
      assert {:error, %Error{reason: :conflicting_fields}} =
               FtDexParser.parse_sub_message(crlf(hdr ++ head ++ credit ++ debit ++ tail))
    end
  end

  test "LSDP repeating-block per-field boundaries, missing/empty/invalid/duplicate, and 2-digit :18A:" do
    prefix =
      header_lines("LSDP", 1, :response, :required) ++
        [
          ":79:/ITXN/DEP001",
          ":35B:ISIN GB0010020041",
          ":79:/NRRD/1",
          ":79:/SRUR/20250917090000000000",
          ":79:/ICPS/PRT02",
          ":79:/UCRA/ACC2",
          ":35A:100,",
          ":79:/UDES/DES1",
          ":20:REF1",
          ":79:/STAK/20250917090100000000",
          ":79:/CRRS/T",
          ":79:/CCLN/L",
          ":79:/FDMT/N"
        ]

    # Exact max lengths on Certificate (12x, 25x) and Investor (150y, 5x 35y, 8Y, 2a)
    cert_max = String.duplicate("A", 12)
    folio_max = String.duplicate("B", 25)
    name_max = String.duplicate("N", 150)
    addr_max = String.duplicate("X", 35)
    pc_max = "EC2N 1HQ"

    full_blocks = [
      ":35E:#{cert_max}",
      ":35F:#{folio_max}",
      ":18A:1",
      ":79:/VCSQ/123456789012,45",
      ":18A:1",
      ":79:/CIVT/T",
      ":79:/MINV/#{name_max}",
      ":79:/ALN1/#{addr_max}",
      ":79:/ALN2/#{addr_max}",
      ":79:/ALN3/#{addr_max}",
      ":79:/ALN4/#{addr_max}",
      ":79:/ALN5/#{addr_max}",
      ":79:/APCD/#{pc_max}",
      ":79:/ACTY/GB",
      ":18A:1"
    ]

    assert {:ok,
            %LSDP{
              stock_deposit_certificates: [
                %Certificate{
                  certificate_number: ^cert_max,
                  registrars_account_folio_number: ^folio_max
                }
              ],
              certificate_shapes: [shape],
              investor_details: [
                %Investor{
                  investor_type: "T",
                  name_investor: ^name_max,
                  address_line_1: ^addr_max,
                  address_line_2: ^addr_max,
                  address_line_3: ^addr_max,
                  address_line_4: ^addr_max,
                  address_line_5: ^addr_max,
                  post_code: ^pc_max,
                  country_of_addressee: "GB"
                }
              ]
            }} = FtDexParser.parse_sub_message(crlf(prefix ++ full_blocks))

    assert shape == Decimal.new("123456789012.45")

    # 2-digit block count (10 certificates)
    ten_certs = Enum.flat_map(1..10, fn i -> [":35E:CERT#{i}", ":35F:FOL#{i}"] end) ++ [":18A:10"]
    min_rest = [":18A:0", ":79:/CIVT/I", ":79:/MINV/A", ":79:/ALN1/B", ":18A:1"]

    assert {:ok, %LSDP{stock_deposit_certificates: certs}} =
             FtDexParser.parse_sub_message(crlf(prefix ++ ten_certs ++ min_rest))

    assert length(certs) == 10

    # Length +1 rejected on every repeating-block field
    overlength_cases = [
      {0, ":35E:" <> String.duplicate("A", 13), ":35E:"},
      {1, ":35F:" <> String.duplicate("B", 26), ":35F:"},
      {3, ":79:/VCSQ/1234567890123,45", ":79:/VCSQ/"},
      {5, ":79:/CIVT/Z", ":79:/CIVT/"},
      {6, ":79:/MINV/" <> String.duplicate("N", 151), ":79:/MINV/"},
      {7, ":79:/ALN1/" <> String.duplicate("X", 36), ":79:/ALN1/"},
      {8, ":79:/ALN2/" <> String.duplicate("X", 36), ":79:/ALN2/"},
      {9, ":79:/ALN3/" <> String.duplicate("X", 36), ":79:/ALN3/"},
      {10, ":79:/ALN4/" <> String.duplicate("X", 36), ":79:/ALN4/"},
      {11, ":79:/ALN5/" <> String.duplicate("X", 36), ":79:/ALN5/"},
      {12, ":79:/APCD/123456789", ":79:/APCD/"},
      {13, ":79:/ACTY/GBR", ":79:/ACTY/"}
    ]

    for {idx, bad_line, label} <- overlength_cases do
      blocks = List.replace_at(full_blocks, idx, bad_line)

      assert {:error, %Error{reason: :invalid_field_value, field: ^label}} =
               FtDexParser.parse_sub_message(crlf(prefix ++ blocks))
    end

    # Missing :18A: at EOF, invalid :18A: (3 digits), and extra trailing :18A:
    assert {:error, %Error{reason: :missing_mandatory_field, field: ":18A:"}} =
             FtDexParser.parse_sub_message(crlf(prefix))

    assert {:error, %Error{reason: :missing_mandatory_field, field: ":18A:"}} =
             FtDexParser.parse_sub_message(crlf(prefix ++ Enum.drop(full_blocks, -1)))

    assert {:error, %Error{reason: :invalid_field_value, field: ":18A:"}} =
             FtDexParser.parse_sub_message(
               crlf(prefix ++ List.replace_at(full_blocks, 2, ":18A:100"))
             )

    assert {:error, %Error{reason: :unexpected_field, field: ":18A:"}} =
             FtDexParser.parse_sub_message(crlf(prefix ++ full_blocks ++ [":18A:0"]))

    # Empty non-nullable :79:/VCSQ/ rejected
    assert {:error, %Error{reason: :empty_field_value, field: ":79:/VCSQ/"}} =
             FtDexParser.parse_sub_message(
               crlf(prefix ++ List.replace_at(full_blocks, 3, ":79:/VCSQ/"))
             )
  end

  test "every Annex A enum code is accepted across all supported enum tables" do
    for mode <- Map.keys(Types.modes()) do
      assert {:ok, ^mode} = Types.parse(mode, {:enum, {:fixed_a, 1}, Types.modes()})
    end

    for status <- Map.keys(CT0018.registration_request_statuses()) do
      raw = crlf(header_lines("LRRQ", 1, :request, :required) ++ [":79:/CRRS/#{status}"])

      assert {:ok, %LRRQ{registration_request_status: ^status}} =
               FtDexParser.parse_sub_message(raw)
    end

    for reason <- Map.keys(CT0018.bad_delivery_reasons()) do
      raw =
        crlf(
          header_lines("LRRA", 1, :request, :required) ++
            [":79:/ITXN/T1", ":35B:ISIN GB0010020041", ":79:/NRRD/1", ":79:/CBDR/#{reason}"]
        )

      assert {:ok, %LRRA{bad_delivery_reason: ^reason}} = FtDexParser.parse_sub_message(raw)
    end

    for tx_type <- Map.keys(CT0018.transaction_types()) do
      raw =
        crlf(
          header_lines("LPPP", 1, :response, :required) ++
            [
              ":79:/ITXN/T1",
              ":35B:ISIN GB0010020041",
              ":79:/NRRD/1",
              ":79:/SRUR/20250917090000000000",
              ":79:/ICPS/PRT02",
              ":79:/UCRA/",
              ":79:/IDPS/PRT01",
              ":79:/UDRA/",
              ":35A:1,",
              ":79:/STAK/20250917090100000000",
              ":79:/CRRS/T",
              ":79:/SVAL/20250917090000000000",
              ":79:/CTXT/#{tx_type}"
            ]
        )

      assert {:ok, %LPPP{transaction_type: ^tx_type}} = FtDexParser.parse_sub_message(raw)
    end

    for bds <- Map.keys(CT0018.bad_delivery_statuses()) do
      raw =
        crlf(
          header_lines("LPPP", 1, :response, :required) ++
            [
              ":79:/ITXN/T1",
              ":35B:ISIN GB0010020041",
              ":79:/NRRD/1",
              ":79:/SRUR/20250917090000000000",
              ":79:/ICPS/PRT02",
              ":79:/UCRA/",
              ":79:/IDPS/PRT01",
              ":79:/UDRA/",
              ":35A:1,",
              ":79:/STAK/20250917090100000000",
              ":79:/CRRS/B",
              ":79:/SVAL/20250917090000000000",
              ":79:/CTXT/DEL",
              ":79:/CBDS/#{bds}"
            ]
        )

      assert {:ok, %LPPP{bad_delivery_status: ^bds}} = FtDexParser.parse_sub_message(raw)
    end

    for loc <- Map.keys(CT0018.counter_locations()),
        inv_type <- Map.keys(CT0018.investor_types()) do
      raw =
        crlf(
          header_lines("LSWP", 1, :response, :required) ++
            [
              ":79:/ITXN/W1",
              ":35B:ISIN GB0010020041",
              ":79:/NRRD/1",
              ":79:/SRUR/20250917090000000000",
              ":79:/IDPS/PRT01",
              ":79:/UDRA/",
              ":35A:1,",
              ":79:/UDES/DES1",
              ":79:/STAK/20250917090100000000",
              ":79:/CRRS/T",
              ":79:/SVAL/20250917090000000000",
              ":79:/CCLN/#{loc}",
              ":18A:0",
              ":79:/CIVT/#{inv_type}",
              ":79:/MINV/Holder",
              ":79:/ALN1/1 St",
              ":18A:1"
            ]
        )

      assert {:ok,
              %LSWP{
                counter_location: ^loc,
                investor_details: [%Investor{investor_type: ^inv_type}]
              }} =
               FtDexParser.parse_sub_message(raw)
    end

    for status <- Map.keys(CT0221.reg_batch_statuses()) do
      raw = crlf(header_lines("AUBQ", 1, :request, :required) ++ [":79:/CRBS/#{status}"])
      assert {:ok, %AUBQ{reg_batch_status: ^status}} = FtDexParser.parse_sub_message(raw)
    end

    for status <- Map.keys(ABTP.transaction_statuses()) do
      raw =
        crlf(
          header_lines("ABTP", 1, :response, :required) ++
            [
              ":79:/IRBI/B1",
              ":35B:ISIN GB0010020041",
              ":79:/EISD/20250917",
              ":79:/ITXN/T1",
              ":35A:1,",
              ":79:/CTXS/#{status}"
            ]
        )

      assert {:ok, %ABTP{transaction_status: ^status}} = FtDexParser.parse_sub_message(raw)
    end

    fsrp_base =
      header_lines("FSRP", 1, :response, :required) ++
        [
          ":35B:ISIN GB0010020041",
          ":79:/IRGS/REG01",
          ":79:/CSCS/E",
          ":60B:1,",
          ":79:/CSRE/R",
          ":79:/FROV/N",
          ":79:/CBAS/P",
          ":79:/SBRC/20250917090000000000",
          ":79:/CARS/P",
          ":79:/SARC/20250917090000000000",
          ":79:/CFUS/P",
          ":79:/SFRC/20250917090000000000",
          ":79:/CIRS/P",
          ":79:/SIDT/20250917090000000000",
          ":79:/ESRD/20250924",
          ":79:/SUPD/20250917090000000000",
          ":79:/NCPU/1"
        ]

    for {prefix, attr, codes} <- [
          {":79:/CSCS/", :security_status, Map.keys(FSRP.security_statuses())},
          {":79:/CSRE/", :reconciliation_status, Map.keys(FSRP.reconciliation_statuses())},
          {":79:/CBAS/", :balance_recon_status, Map.keys(FSRP.balance_recon_statuses())},
          {":79:/CARS/", :account_recon_status, Map.keys(FSRP.account_recon_statuses())},
          {":79:/CFUS/", :full_recon_status, Map.keys(FSRP.full_recon_statuses())},
          {":79:/CIRS/", :intra_day_recon_status, Map.keys(FSRP.intra_day_recon_statuses())}
        ],
        code <- codes do
      lines =
        Enum.map(fsrp_base, fn line ->
          if String.starts_with?(line, prefix), do: prefix <> code, else: line
        end)

      assert {:ok, %FSRP{} = msg} = FtDexParser.parse_sub_message(crlf(lines))
      assert Map.fetch!(msg, attr) == code
    end
  end
end
