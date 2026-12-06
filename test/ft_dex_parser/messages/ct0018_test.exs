defmodule FtDexParser.Messages.CT0018Test do
  use ExUnit.Case, async: true

  alias FtDexParser.{Error, File}

  alias FtDexParser.Messages.{
    CT0018,
    LCRP,
    LRAP,
    LRRA,
    LRRQ,
    LSDP,
    LSRP,
    LSTP,
    LSWP
  }

  alias FtDexParser.Messages.CT0018.{Certificate, Investor}

  defp crlf(lines), do: Enum.join(lines, "\r\n") <> "\r\n"

  defp resp_header(type, opts \\ []) do
    [
      ":79:/HSMT/#{type}",
      ":79:/HVRN/#{Keyword.get(opts, :version, "001")}",
      ":79:/HMDE/L",
      ":79:/HSEQ/#{Keyword.get(opts, :seq, "00000002")}",
      ":79:/HRSQ/#{Keyword.get(opts, :rsq, "00000002")}",
      ":79:/HFPI/REG01",
      ":79:/HDPI/REG01"
    ]
  end

  defp req_header(type, opts \\ []) do
    [
      ":79:/HSMT/#{type}",
      ":79:/HVRN/#{Keyword.get(opts, :version, "001")}",
      ":79:/HMDE/L",
      ":79:/HSEQ/#{Keyword.get(opts, :seq, "00000002")}",
      ":79:/HFPI/REG01",
      ":79:/HDPI/REG01"
    ]
  end

  defp minimal_lsdp_prefix do
    resp_header("LSDP") ++
      [
        ":79:/ITXN/DEP0000000000001",
        ":35B:ISIN GB0010020041",
        ":79:/NRRD/1",
        ":79:/SRUR/20250917090000123456",
        ":79:/ICPS/PRT02",
        ":79:/UCRA/CRACCT01",
        ":35A:5000,",
        ":79:/UDES/CERTDES1",
        ":20:DEPREF-001",
        ":79:/STAK/20250917090100000000",
        ":79:/CRRS/T",
        ":79:/CCLN/L",
        ":79:/FDMT/N"
      ]
  end

  defp minimal_investor do
    [
      ":79:/CIVT/I",
      ":79:/MINV/Mr John Smith",
      ":79:/ALN1/10 High Street"
    ]
  end

  describe "LRRA and LRRQ (request/action messages)" do
    test "parses LRRA with registration confirmation and with bad delivery reason" do
      confirm =
        req_header("LRRA") ++
          [
            ":79:/ITXN/TXN0000000000001",
            ":35B:ISIN GB0010020041",
            ":79:/NRRD/1",
            ":79:/EREG/20250917",
            ":79:/TREG/101500"
          ]

      assert {:ok,
              %LRRA{
                transaction_id: "TXN0000000000001",
                isin: "GB0010020041",
                registration_request_drop_number: 1,
                registered_date: ~D[2025-09-17],
                registered_time: ~T[10:15:00],
                bad_delivery_reason: nil
              }} = FtDexParser.parse_sub_message(crlf(confirm))

      bad_del =
        req_header("LRRA") ++
          [
            ":79:/ITXN/TXN0000000000002",
            ":35B:ISIN GB0010020041",
            ":79:/NRRD/2",
            ":79:/CBDR/I"
          ]

      assert {:ok, %LRRA{bad_delivery_reason: "I", registered_date: nil}} =
               FtDexParser.parse_sub_message(crlf(bad_del))

      # Rejects :79:/HRSQ/ on request message and unsupported version
      assert {:error, %Error{reason: :unexpected_item_response_number}} =
               FtDexParser.parse_sub_message(
                 crlf(
                   resp_header("LRRA") ++
                     [":79:/ITXN/T1", ":35B:ISIN GB0010020041", ":79:/NRRD/1"]
                 )
               )

      assert {:error, %Error{reason: :unsupported_version}} =
               FtDexParser.parse_sub_message(
                 crlf(
                   req_header("LRRA", version: "002") ++
                     [":79:/ITXN/T1", ":35B:ISIN GB0010020041", ":79:/NRRD/1"]
                 )
               )
    end

    test "parses LRRQ v001 and v002 with and without rur_available_date" do
      v1 = req_header("LRRQ", version: "001") ++ [":79:/CRRS/A"]

      assert {:ok, %LRRQ{rur_available_date: nil, registration_request_status: "A"} = msg} =
               FtDexParser.parse_sub_message(crlf(v1))

      assert msg.header.version == 1

      v2 =
        req_header("LRRQ", version: "002") ++
          [
            ":79:/ERUR/20250916",
            ":79:/CRRS/R"
          ]

      assert {:ok,
              %LRRQ{rur_available_date: ~D[2025-09-16], registration_request_status: "R"} = msg2} =
               FtDexParser.parse_sub_message(crlf(v2))

      assert msg2.header.version == 2

      assert {:error, %Error{reason: :unsupported_version}} =
               FtDexParser.parse_sub_message(
                 crlf(req_header("LRRQ", version: "003") ++ [":79:/CRRS/A"])
               )
    end
  end

  describe "LSDP (stock deposit response with repeating blocks)" do
    test "parses minimal LSDP with zero certificates, zero shapes, and one investor" do
      raw =
        crlf(
          minimal_lsdp_prefix() ++
            [":18A:0", ":18A:0"] ++
            minimal_investor() ++
            [":18A:1"]
        )

      assert {:ok, %LSDP{} = msg} = FtDexParser.parse_sub_message(raw)
      assert msg.transaction_id == "DEP0000000000001"
      assert msg.designation == "CERTDES1"
      assert msg.transaction_reference == "DEPREF-001"
      assert msg.counter_location == "L"
      assert msg.dematerialisation_only == false
      assert msg.value_timestamp == nil
      assert msg.stock_deposit_certificates == []
      assert msg.certificate_shapes == []

      assert msg.investor_details == [
               %Investor{
                 investor_type: "I",
                 name_investor: "Mr John Smith",
                 address_line_1: "10 High Street"
               }
             ]
    end

    test "parses full LSDP with all optional fields and multiple repeating-block occurrences" do
      lines =
        resp_header("LSDP") ++
          [
            ":79:/ITXN/DEP0000000000002",
            ":35B:ISIN GB00B03MLX29",
            ":79:/NRRD/0003",
            ":79:/SRUR/20250917090000123456",
            ":79:/ICPS/PRT02",
            ":79:/UCRA/",
            ":79:/CNDC/GB",
            ":79:/CNDD/FR",
            ":35A:5000,50",
            ":79:/IBRK/BRK01",
            ":79:/UDES/        ",
            ":20:DEPREF-002",
            ":79:/STAK/20250917090100000000",
            ":79:/EREG/20250917",
            ":79:/TREG/113045",
            ":79:/SRES/20250917113046000000",
            ":79:/CRRS/R",
            ":79:/SVAL/20250917090001000000",
            ":79:/CBDR/V",
            ":79:/ECET/20250915",
            ":79:/UCTR/CertRef-2025-a",
            ":79:/CBDS/N",
            ":79:/CCLN/D",
            ":79:/FDMT/Y",
            # stock deposit certificates (3 entries: cert only, folio only, both)
            ":35E:CERT0001",
            ":35F:",
            ":35E:",
            ":35F:FOLIO-98765/a",
            ":35E:CERT0002",
            ":35F:FOLIO-98765/b",
            ":18A:3",
            # certificate shapes (2 entries)
            ":79:/VCSQ/3000,",
            ":79:/VCSQ/2000,50",
            ":18A:2",
            # investor details (2 entries)
            ":79:/CIVT/C",
            ":79:/MINV/Acme Nominees Ltd",
            ":79:/ALN1/1 Bishopsgate",
            ":79:/ALN2/Floor 12",
            ":79:/ALN3/City of London",
            ":79:/ALN4/Greater London",
            ":79:/ALN5/UK",
            ":79:/APCD/EC2N 3AQ",
            ":79:/ACTY/GB",
            ":79:/CIVT/T",
            ":79:/MINV/Smith Family Trust",
            ":79:/ALN1/Rue de la Paix 5",
            ":79:/ACTY/FR",
            ":18A:2"
          ]

      assert {:ok, %LSDP{} = msg} = FtDexParser.parse_sub_message(crlf(lines))
      assert msg.credit_account_id == nil
      assert msg.credit_nationality_declaration == "GB"
      assert msg.debit_nationality_declaration == "FR"
      assert msg.designation == "        "
      assert msg.certification_date == ~D[2025-09-15]
      assert msg.certification_reference == "CertRef-2025-a"
      assert msg.counter_location == "D"
      assert msg.dematerialisation_only == true

      assert msg.stock_deposit_certificates == [
               %Certificate{certificate_number: "CERT0001", registrars_account_folio_number: nil},
               %Certificate{
                 certificate_number: nil,
                 registrars_account_folio_number: "FOLIO-98765/a"
               },
               %Certificate{
                 certificate_number: "CERT0002",
                 registrars_account_folio_number: "FOLIO-98765/b"
               }
             ]

      assert msg.certificate_shapes == [Decimal.new("3000"), Decimal.new("2000.50")]

      assert [
               %Investor{
                 investor_type: "C",
                 name_investor: "Acme Nominees Ltd",
                 address_line_5: "UK",
                 post_code: "EC2N 3AQ",
                 country_of_addressee: "GB"
               },
               %Investor{
                 investor_type: "T",
                 name_investor: "Smith Family Trust",
                 address_line_1: "Rue de la Paix 5",
                 address_line_2: nil,
                 post_code: nil,
                 country_of_addressee: "FR"
               }
             ] = msg.investor_details
    end

    test "validates repeating block counts, minimum occurrences, ordering, duplicates, and missing :18A:" do
      # Block count mismatch
      bad_count =
        minimal_lsdp_prefix() ++
          [":18A:0", ":79:/VCSQ/100,", ":18A:2"] ++
          minimal_investor() ++
          [":18A:1"]

      assert {:error, %Error{reason: :block_count_mismatch, field: ":18A:"}} =
               FtDexParser.parse_sub_message(crlf(bad_count))

      # Zero investors violates mandatory investor_details block (Y)
      zero_investors = minimal_lsdp_prefix() ++ [":18A:0", ":18A:0", ":18A:0"]

      assert {:error, %Error{reason: :missing_mandatory_block, field: ":18A:"}} =
               FtDexParser.parse_sub_message(crlf(zero_investors))

      # Missing :18A: for certificates block before shapes block
      missing_18a =
        minimal_lsdp_prefix() ++
          [":79:/VCSQ/100,", ":18A:1"] ++
          minimal_investor() ++
          [":18A:1"]

      assert {:error, %Error{reason: :missing_mandatory_field, field: ":18A:"}} =
               FtDexParser.parse_sub_message(crlf(missing_18a))

      # Missing mandatory :79:/ALN1/ before :18A:
      incomplete_investor =
        minimal_lsdp_prefix() ++
          [":18A:0", ":18A:0", ":79:/CIVT/I", ":79:/MINV/Jane Doe", ":18A:1"]

      assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/ALN1/"}} =
               FtDexParser.parse_sub_message(crlf(incomplete_investor))

      # Missing mandatory :35F: when second :35E: starts prematurely
      incomplete_cert =
        minimal_lsdp_prefix() ++
          [":35E:CERT1", ":35E:CERT2", ":35F:FOL2", ":18A:2", ":18A:0"] ++
          minimal_investor() ++
          [":18A:1"]

      assert {:error, %Error{reason: :missing_mandatory_field, field: ":35F:"}} =
               FtDexParser.parse_sub_message(crlf(incomplete_cert))

      # Out-of-order optional field inside investor block (ALN2 after ALN3)
      ooo_investor =
        minimal_lsdp_prefix() ++
          [":18A:0", ":18A:0"] ++
          minimal_investor() ++
          [":79:/ALN3/Line 3", ":79:/ALN2/Line 2", ":18A:1"]

      assert {:error, %Error{reason: :out_of_order_field, field: ":79:/ALN2/"}} =
               FtDexParser.parse_sub_message(crlf(ooo_investor))

      # Duplicate optional field inside investor block
      dup_investor =
        minimal_lsdp_prefix() ++
          [":18A:0", ":18A:0"] ++
          minimal_investor() ++
          [":79:/ALN2/First", ":79:/ALN2/Second", ":18A:1"]

      assert {:error, %Error{reason: :duplicate_field, field: ":79:/ALN2/"}} =
               FtDexParser.parse_sub_message(crlf(dup_investor))
    end
  end

  describe "LSWP (stock withdrawal response)" do
    test "parses LSWP with shapes and investor details, rejecting deposit certificate tags" do
      lines =
        resp_header("LSWP") ++
          [
            ":79:/ITXN/WDL0000000000001",
            ":35B:ISIN GB0010020041",
            ":79:/NRRD/1",
            ":79:/SRUR/20250917090000123456",
            ":79:/CNDC/GB",
            ":79:/IDPS/PRT01",
            ":79:/UDRA/",
            ":79:/CNDD/GB",
            ":35A:2500,",
            ":79:/IBRK/BRK02",
            ":79:/SCIR/20250917085959000000",
            ":79:/UDES/WITHDES1",
            ":79:/STAK/20250917090200000000",
            ":79:/CRRS/T",
            ":79:/SVAL/20250917090000000000",
            ":79:/CCLN/G",
            ":79:/VCSQ/2500,",
            ":18A:1"
          ] ++
          minimal_investor() ++
          [":18A:1"]

      assert {:ok, %LSWP{} = msg} = FtDexParser.parse_sub_message(crlf(lines))
      assert msg.debit_party_stock_id == "PRT01"
      assert msg.debit_account_id == nil
      assert msg.counter_location == "G"
      assert msg.certificate_shapes == [Decimal.new("2500")]
      assert length(msg.investor_details) == 1

      # LSWP does not allow stock deposit certificates (:35E:)
      with_cert =
        List.insert_at(lines, length(lines) - 6, ":35E:CERT1")

      assert {:error, %Error{reason: :unexpected_field, field: ":35E:"}} =
               FtDexParser.parse_sub_message(crlf(with_cert))
    end
  end

  describe "LCRP, LRAP, LSTP, and LSRP" do
    test "parses LCRP and LSRP control records" do
      lcrp =
        resp_header("LCRP") ++
          [
            ":35B:ISIN GB0010020041",
            ":79:/SCIR/20250917100000000000",
            ":79:/NRUR/42"
          ]

      assert {:ok,
              %LCRP{
                isin: "GB0010020041",
                settled_by_circles_timestamp: ~N[2025-09-17 10:00:00.000000],
                number_of_rurs: 42
              }} = FtDexParser.parse_sub_message(crlf(lcrp))

      lsrp_no_circles =
        resp_header("LSRP") ++
          [
            ":79:/ITXN/STR0000000000001",
            ":79:/NRUR/7"
          ]

      assert {:ok,
              %LSRP{
                transaction_id: "STR0000000000001",
                settled_by_circles_timestamp: nil,
                number_of_rurs: 7
              }} = FtDexParser.parse_sub_message(crlf(lsrp_no_circles))

      lsrp_with_circles =
        resp_header("LSRP") ++
          [
            ":79:/ITXN/STR0000000000002",
            ":79:/SCIR/20250917100000000000",
            ":79:/NRUR/12"
          ]

      assert {:ok,
              %LSRP{
                settled_by_circles_timestamp: ~N[2025-09-17 10:00:00.000000],
                number_of_rurs: 12
              }} = FtDexParser.parse_sub_message(crlf(lsrp_with_circles))
    end

    test "parses LRAP with O/P optional nullable account IDs" do
      credit_side =
        resp_header("LRAP") ++
          [
            ":79:/ITXN/REG0000000000001",
            ":35B:ISIN GB0010020041",
            ":79:/NRRD/1",
            ":79:/SRUR/20250917090000000000",
            ":79:/ICPS/PRT02",
            ":79:/UCRA/",
            ":79:/CNDC/GB",
            ":35A:1000,",
            ":20:RECV-REF-01",
            ":79:/STAK/20250917090100000000",
            ":79:/SRES/20250917090500000000",
            ":79:/CRRS/G",
            ":79:/SVAL/20250917090000000000",
            ":79:/CTXT/REG"
          ]

      assert {:ok,
              %LRAP{
                credit_party_stock_id: "PRT02",
                credit_account_id: nil,
                debit_party_stock_id: nil,
                debit_account_id: nil,
                transaction_reference: "RECV-REF-01",
                registration_request_status: "G",
                transaction_type: "REG"
              }} = FtDexParser.parse_sub_message(crlf(credit_side))
    end

    test "parses LSTP credit-only and debit-only, rejecting both sides together" do
      base_head =
        resp_header("LSTP") ++
          [
            ":79:/ITXN/STR0000000000001",
            ":35B:ISIN GB0010020041",
            ":79:/NRRD/1",
            ":79:/SRUR/20250917090000000000"
          ]

      base_tail = [
        ":35A:10000,",
        ":79:/STAK/20250917090100000000",
        ":79:/CRRS/T",
        ":79:/CTXT/STR"
      ]

      assert {:ok,
              %LSTP{
                credit_party_stock_id: "PRT02",
                credit_account_id: "ACCT02",
                debit_party_stock_id: nil,
                value_timestamp: nil
              }} =
               FtDexParser.parse_sub_message(
                 crlf(base_head ++ [":79:/ICPS/PRT02", ":79:/UCRA/ACCT02"] ++ base_tail)
               )

      assert {:ok,
              %LSTP{
                credit_party_stock_id: nil,
                debit_party_stock_id: "PRT01",
                debit_account_id: nil
              }} =
               FtDexParser.parse_sub_message(
                 crlf(base_head ++ [":79:/IDPS/PRT01", ":79:/UDRA/"] ++ base_tail)
               )

      assert {:error, %Error{reason: :conflicting_fields, field: ":79:/IDPS/"}} =
               FtDexParser.parse_sub_message(
                 crlf(
                   base_head ++
                     [":79:/ICPS/PRT02", ":79:/UCRA/ACCT02", ":79:/IDPS/PRT01"] ++ base_tail
                 )
               )

      # Even an empty :79:/UCRA/ tag combined with :79:/UDRA/ is rejected as both sides present
      assert {:error, %Error{reason: :conflicting_fields, field: ":79:/UDRA/"}} =
               FtDexParser.parse_sub_message(
                 crlf(base_head ++ [":79:/UCRA/", ":79:/UDRA/"] ++ base_tail)
               )
    end

    test "parses a full CT0018 request file containing LRRQ and LRRA" do
      raw =
        crlf([
          ":79:/HSMT/ZHDR",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000001",
          ":79:/UFTQ/0000010",
          ":79:/IUSE/UKUSER01",
          ":79:/UOPR/OP001",
          ":79:/HSMT/LRRQ",
          ":79:/HVRN/002",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000002",
          ":79:/HFPI/REG01",
          ":79:/HDPI/REG01",
          ":79:/CRRS/A",
          ":79:/HSMT/LRRA",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000003",
          ":79:/HFPI/REG01",
          ":79:/HDPI/REG01",
          ":79:/ITXN/TXN0000000000001",
          ":35B:ISIN GB0010020041",
          ":79:/NRRD/1",
          ":79:/EREG/20250917",
          ":79:/TREG/101500",
          ":79:/HSMT/ZTLR",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000004",
          ":79:/NFTC/00000004"
        ])

      assert {:ok, %File{messages: [%LRRQ{}, %LRRA{}]}} = FtDexParser.parse(raw)
    end

    test "exposes CT0018 counter location and investor type code tables" do
      assert CT0018.counter_locations()["L"] == "London"
      assert map_size(CT0018.counter_locations()) == 5
      assert CT0018.investor_types()["I"] == "Private individual"
      assert map_size(CT0018.investor_types()) == 3
    end
  end
end
