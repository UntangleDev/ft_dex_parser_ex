defmodule FtDexParser.Messages.Ch15Ch27Test do
  use ExUnit.Case, async: true

  alias FtDexParser.{Error, File, Money}

  alias FtDexParser.Messages.{
    ABAN,
    ACXP,
    ACXQ,
    AEAD,
    AEAN,
    ASCD,
    ASCN,
    ATMP,
    ATMQ,
    AVCA,
    CT0018,
    HIAA,
    HIDA,
    HPIA
  }

  alias FtDexParser.Messages.ABAN.Acceptance
  alias FtDexParser.Messages.AEAD.Rejection
  alias FtDexParser.Messages.CT0018.Investor

  defp crlf(lines), do: Enum.join(lines, "\r\n") <> "\r\n"

  defp req_header(type, opts \\ []) do
    [
      ":79:/HSMT/#{type}",
      ":79:/HVRN/#{Keyword.get(opts, :version, "001")}",
      ":79:/HMDE/L",
      ":79:/HSEQ/#{Keyword.get(opts, :seq, "00000002")}",
      ":79:/HFPI/PRT01",
      ":79:/HDPI/PRT01"
    ]
  end

  defp resp_header(type, opts \\ []) do
    [
      ":79:/HSMT/#{type}",
      ":79:/HVRN/#{Keyword.get(opts, :version, "001")}",
      ":79:/HMDE/L",
      ":79:/HSEQ/#{Keyword.get(opts, :seq, "00000002")}",
      ":79:/HRSQ/#{Keyword.get(opts, :rsq, "00000002")}",
      ":79:/HFPI/PRT01",
      ":79:/HDPI/PRT01"
    ]
  end

  defp zhdr(response?) do
    base = [
      ":79:/HSMT/ZHDR",
      ":79:/HVRN/001",
      ":79:/HMDE/L",
      ":79:/HSEQ/00000001"
    ]

    split = if response?, do: [":79:/HRSC/0010"], else: []

    base ++
      split ++
      [
        ":79:/UFTQ/0004321",
        ":79:/IUSE/BARCGB22",
        ":79:/UOPR/OP01"
      ]
  end

  defp ztlr(count) do
    padded = count |> Integer.to_string() |> String.pad_leading(8, "0")

    [
      ":79:/HSMT/ZTLR",
      ":79:/HVRN/001",
      ":79:/HMDE/L",
      ":79:/HSEQ/#{padded}",
      ":79:/NFTC/#{padded}"
    ]
  end

  describe "CT0009 — Investor Details (HIDA, HIAA, HPIA)" do
    test "parses HIDA and HIAA with multiple investors and with :18A:0 deletion" do
      assert HIDA.investor_types() == CT0018.investor_types()
      assert HIAA.investor_types() == CT0018.investor_types()

      for {type, mod} <- [{"HIDA", HIDA}, {"HIAA", HIAA}] do
        full =
          crlf(
            req_header(type) ++
              [
                ":79:/ITXN/TXN0000000000001",
                ":20:REF-2025/01",
                ":79:/CIVT/I",
                ":79:/MINV/Jane Doe",
                ":79:/ALN1/1 King Street",
                ":79:/ALN2/London",
                ":79:/APCD/EC2N 1HQ",
                ":79:/ACTY/GB",
                ":79:/CIVT/C",
                ":79:/MINV/Acme Nominees Ltd",
                ":79:/ALN1/99 Bishopsgate",
                ":18A:2"
              ]
          )

        assert {:ok, msg} = FtDexParser.parse_sub_message(full)
        assert msg.__struct__ == mod
        assert msg.transaction_id == "TXN0000000000001"
        assert msg.transaction_reference == "REF-2025/01"

        assert msg.investor_details == [
                 %Investor{
                   investor_type: "I",
                   name_investor: "Jane Doe",
                   address_line_1: "1 King Street",
                   address_line_2: "London",
                   post_code: "EC2N 1HQ",
                   country_of_addressee: "GB"
                 },
                 %Investor{
                   investor_type: "C",
                   name_investor: "Acme Nominees Ltd",
                   address_line_1: "99 Bishopsgate"
                 }
               ]

        # Delete all investor details (:18A:0)
        delete_raw = crlf(req_header(type) ++ [":79:/ITXN/TXN0000000000001", ":18A:0"])
        assert {:ok, %{investor_details: []}} = FtDexParser.parse_sub_message(delete_raw)

        # Missing :18A: rejected
        assert {:error, %Error{reason: :missing_mandatory_field, field: ":18A:"}} =
                 FtDexParser.parse_sub_message(
                   crlf(req_header(type) ++ [":79:/ITXN/TXN0000000000001"])
                 )

        # Wrong :18A: count rejected
        assert {:error, %Error{reason: :block_count_mismatch, field: ":18A:"}} =
                 FtDexParser.parse_sub_message(
                   crlf(
                     req_header(type) ++
                       [":79:/CIVT/T", ":79:/MINV/Trust", ":79:/ALN1/Addr", ":18A:2"]
                   )
                 )

        # Incomplete investor occurrence (missing mandatory ALN1 inside block) rejected
        assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/ALN1/"}} =
                 FtDexParser.parse_sub_message(
                   crlf(req_header(type) ++ [":79:/CIVT/I", ":79:/MINV/Jane", ":18A:1"])
                 )
      end
    end

    test "parses HPIA including CREST 16W slashes in proxy_instruction_reference" do
      assert HPIA.investor_types() == CT0018.investor_types()

      raw =
        crlf(
          req_header("HPIA") ++
            [
              ":79:/IPII/PROXY00001",
              ":79:/UPIF//REF//PROXY/01/",
              ":79:/CIVT/T",
              ":79:/MINV/Pension Trust",
              ":79:/ALN1/5 Threadneedle St",
              ":18A:1"
            ]
        )

      assert {:ok,
              %HPIA{
                proxy_instruction_id: "PROXY00001",
                proxy_instruction_reference: "/REF//PROXY/01/",
                investor_details: [
                  %Investor{
                    investor_type: "T",
                    name_investor: "Pension Trust",
                    address_line_1: "5 Threadneedle St"
                  }
                ]
              }} = FtDexParser.parse_sub_message(raw)

      assert {:ok, %HPIA{proxy_instruction_id: "PROXY00001", investor_details: []}} =
               FtDexParser.parse_sub_message(
                 crlf(req_header("HPIA") ++ [":79:/IPII/PROXY00001", ":18A:0"])
               )
    end
  end

  describe "CT0019 — Stock Deposit Certificates (ASCN, ASCD)" do
    test "parses ASCN and ASCD" do
      for {type, mod} <- [{"ASCN", ASCN}, {"ASCD", ASCD}] do
        raw =
          crlf(
            req_header(type) ++
              [
                ":79:/ITXN/DEP0000000000001",
                ":20:DEPREF-01",
                ":35E:CERT-000123",
                ":35F:FOLIO/000000012345"
              ]
          )

        assert {:ok, msg} = FtDexParser.parse_sub_message(raw)
        assert msg.__struct__ == mod
        assert msg.transaction_id == "DEP0000000000001"
        assert msg.transaction_reference == "DEPREF-01"
        assert msg.certificate_number == "CERT-000123"
        assert msg.registrars_account_folio_number == "FOLIO/000000012345"
      end
    end
  end

  describe "CT0028 — Buyer Accept (ABAN v002)" do
    test "parses ABAN v002 repeating M/N acceptance pairs and enforces min_count 1 and version 2" do
      raw =
        crlf(
          req_header("ABAN", version: "002") ++
            [
              ":79:/ITXN/RES0000000000001",
              ":79:/NSRN/PRT01DEPREF-000000001",
              ":79:/ITXN/RES0000000000002",
              ":79:/NSRN/",
              ":79:/ITXN/",
              ":79:/NSRN/PRT02REF99",
              ":18A:3"
            ]
        )

      assert {:ok,
              %ABAN{
                acceptances: [
                  %Acceptance{
                    transaction_id: "RES0000000000001",
                    stock_deposit_reference: "PRT01DEPREF-000000001"
                  },
                  %Acceptance{transaction_id: "RES0000000000002", stock_deposit_reference: nil},
                  %Acceptance{transaction_id: nil, stock_deposit_reference: "PRT02REF99"}
                ]
              }} = FtDexParser.parse_sub_message(raw)

      assert {:error, %Error{reason: :missing_mandatory_block, field: ":18A:"}} =
               FtDexParser.parse_sub_message(
                 crlf(req_header("ABAN", version: "002") ++ [":18A:0"])
               )

      assert {:error, %Error{reason: :unsupported_version, field: ":79:/HVRN/"}} =
               FtDexParser.parse_sub_message(
                 crlf(
                   req_header("ABAN", version: "001") ++
                     [":79:/ITXN/T1", ":79:/NSRN/", ":18A:1"]
                 )
               )

      assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/NSRN/"}} =
               FtDexParser.parse_sub_message(
                 crlf(req_header("ABAN", version: "002") ++ [":79:/ITXN/T1", ":18A:1"])
               )

      assert {:error, %Error{reason: :invalid_field_value, field: ":79:/NSRN/"}} =
               FtDexParser.parse_sub_message(
                 crlf(
                   req_header("ABAN", version: "002") ++
                     [":79:/ITXN/", ":79:/NSRN/lowercase", ":18A:1"]
                 )
               )
    end
  end

  describe "CT0036 — Linking Instruction (ACXQ/ACXP v002)" do
    test "parses ACXQ and ACXP v002 and rejects v001" do
      assert ACXP.transaction_types() == CT0018.transaction_types()

      assert {:ok, %ACXQ{link_id: "LINK000000000001"}} =
               FtDexParser.parse_sub_message(
                 crlf(req_header("ACXQ", version: "002") ++ [":79:/ILTI/LINK000000000001"])
               )

      assert {:ok,
              %ACXP{
                transaction_id: "TXN1",
                transaction_reference: "REF1",
                transaction_type: "DEL",
                link_id: "LINK000000000001"
              }} =
               FtDexParser.parse_sub_message(
                 crlf(
                   resp_header("ACXP", version: "002") ++
                     [
                       ":79:/ITXN/TXN1",
                       ":20:REF1",
                       ":79:/CTXT/DEL",
                       ":79:/ILTI/LINK000000000001"
                     ]
                 )
               )

      assert {:error, %Error{reason: :unsupported_version}} =
               FtDexParser.parse_sub_message(
                 crlf(req_header("ACXQ", version: "001") ++ [":79:/ILTI/LINK1"])
               )
    end
  end

  describe "CT0040 — Tolerance Match Transactions (ATMQ, ATMP)" do
    test "parses ATMQ and ATMP with matched and original consideration" do
      assert ATMP.transaction_types() == CT0018.transaction_types()

      assert {:ok, %ATMQ{intended_settlement_date: ~D[2025-09-19], counterparty_id: "CPTY1"}} =
               FtDexParser.parse_sub_message(
                 crlf(req_header("ATMQ") ++ [":79:/EISD/20250919", ":79:/ICOP/CPTY1"])
               )

      assert {:ok,
              %ATMP{
                transaction_id: "TXN9",
                transaction_reference: "TOL-REF/1",
                transaction_type: "DEL",
                intended_settlement_date: ~D[2025-09-19],
                counterparty_id: "CPTY1",
                consideration: %Money{currency: "GBP", amount: cons},
                original_consideration: %Money{currency: "GBP", amount: orig}
              }} =
               FtDexParser.parse_sub_message(
                 crlf(
                   resp_header("ATMP") ++
                     [
                       ":79:/ITXN/TXN9",
                       ":20:TOL-REF/1",
                       ":79:/CTXT/DEL",
                       ":79:/EISD/20250919",
                       ":79:/ICOP/CPTY1",
                       ":32B:GBP10000,00",
                       ":79:/VOGC/GBP10000,50"
                     ]
                 )
               )

      assert cons == Decimal.new("10000.00")
      assert orig == Decimal.new("10000.50")
    end
  end

  describe "CT0067 — Receiving Agent Accept/Reject (AEAN, AEAD)" do
    test "parses AEAN unwrapped transaction IDs and AEAD rejections with optional 200x shared notes" do
      assert {:ok, %AEAN{transaction_ids: ["AESN001", "AESN002"]}} =
               FtDexParser.parse_sub_message(
                 crlf(req_header("AEAN") ++ [":79:/ITXN/AESN001", ":79:/ITXN/AESN002", ":18A:2"])
               )

      assert {:error, %Error{reason: :missing_mandatory_block, field: ":18A:"}} =
               FtDexParser.parse_sub_message(crlf(req_header("AEAN") ++ [":18A:0"]))

      assert {:error, %Error{reason: :unexpected_field, field: ":79:/DSHN/"}} =
               FtDexParser.parse_sub_message(
                 crlf(req_header("AEAN") ++ [":79:/ITXN/AESN001", ":79:/DSHN/Note", ":18A:1"])
               )

      max_note = String.duplicate("N", 200)

      assert {:ok,
              %AEAD{
                rejections: [
                  %Rejection{transaction_id: "AESN001", shared_note: ^max_note},
                  %Rejection{transaction_id: "AESN002", shared_note: nil}
                ]
              }} =
               FtDexParser.parse_sub_message(
                 crlf(
                   req_header("AEAD") ++
                     [
                       ":79:/ITXN/AESN001",
                       ":79:/DSHN/#{max_note}",
                       ":79:/ITXN/AESN002",
                       ":18A:2"
                     ]
                 )
               )

      assert {:error, %Error{reason: :invalid_field_value, field: ":79:/DSHN/"}} =
               FtDexParser.parse_sub_message(
                 crlf(
                   req_header("AEAD") ++
                     [":79:/ITXN/AESN001", ":79:/DSHN/" <> String.duplicate("N", 201), ":18A:1"]
                 )
               )

      assert {:error, %Error{reason: :invalid_field_value, field: ":79:/DSHN/"}} =
               FtDexParser.parse_sub_message(
                 crlf(req_header("AEAD") ++ [":79:/ITXN/AESN001", ":79:/DSHN/   ", ":18A:1"])
               )

      assert {:error, %Error{reason: :missing_mandatory_block, field: ":18A:"}} =
               FtDexParser.parse_sub_message(crlf(req_header("AEAD") ++ [":18A:0"]))
    end
  end

  describe "CT0205 — Tax Voucher Amend (AVCA)" do
    test "parses AVCA with all 22 fields, blanking all 17 O/P fields, and enforces FT comma on VTXR" do
      raw =
        crlf(
          req_header("AVCA") ++
            [
              ":79:/ITXN/PAY0000000000001",
              ":20:DIV-2025/09",
              ":31C:20250930",
              ":79:/CTVB/GBP",
              ":36:1,175000",
              ":79:/VHDG/50000,",
              ":79:/VSIR/0,1250",
              ":79:/VGDP/GBP6250,00",
              ":79:/VTCD/GBP625,00",
              ":79:/VWHT/GBP937,50",
              ":79:/VWTR/15,00",
              ":79:/VTXR/20,00",
              ":79:/VNTT/GBP125,00",
              ":79:/VSDP/GBP4,50",
              ":79:/VCBF/GBP1,23",
              ":79:/VNDP/GBP6250,00",
              ":79:/VCSA/GBP6246,00",
              ":79:/VCCF/GBP5,23",
              ":79:/EBGD/20250925",
              ":79:/EBSD/20250929",
              ":79:/VSTP/GBP31,23",
              ":79:/VCGA/GBPN12,50"
            ]
        )

      assert {:ok,
              %AVCA{
                transaction_id: "PAY0000000000001",
                transaction_reference: "DIV-2025/09",
                payment_date: ~D[2025-09-30],
                tax_voucher_base_currency: "GBP",
                exchange_rate: fx,
                holding_on_record_date: hdg,
                dividend_rate: div_rate,
                withholding_tax_rate: wtr,
                tax_rate: txr,
                bargain_date: ~D[2025-09-25],
                bargain_settlement_date: ~D[2025-09-29],
                charge_amount: %Money{currency: "GBP", amount: chg}
              }} = FtDexParser.parse_sub_message(raw)

      assert fx == Decimal.new("1.175000")
      assert hdg == Decimal.new("50000")
      assert div_rate == Decimal.new("0.1250")
      assert wtr == Decimal.new("15.00")
      assert txr == Decimal.new("20.00")
      assert chg == Decimal.new("-12.50")

      # Blanking all 17 O/P fields via empty tags
      blanked =
        crlf(
          req_header("AVCA") ++
            [
              ":79:/ITXN/PAY0000000000001",
              ":79:/CTVB/",
              ":36:",
              ":79:/VGDP/",
              ":79:/VTCD/",
              ":79:/VWHT/",
              ":79:/VWTR/",
              ":79:/VTXR/",
              ":79:/VNTT/",
              ":79:/VSDP/",
              ":79:/VCBF/",
              ":79:/VNDP/",
              ":79:/VCSA/",
              ":79:/VCCF/",
              ":79:/EBGD/",
              ":79:/EBSD/",
              ":79:/VSTP/",
              ":79:/VCGA/"
            ]
        )

      assert {:ok, %AVCA{transaction_id: "PAY0000000000001", charge_amount: nil, tax_rate: nil}} =
               FtDexParser.parse_sub_message(blanked)

      # Interactive dot notation rejected in FT DEX for :79:/VTXR/
      assert {:error, %Error{reason: :invalid_field_value, field: ":79:/VTXR/"}} =
               FtDexParser.parse_sub_message(crlf(req_header("AVCA") ++ [":79:/VTXR/20.00"]))
    end
  end

  describe "complete files and single-byte streaming parity" do
    test "parses mixed Ch. 15 and Ch. 27 request and response files identically across parse/2, parse_fields/2, and parse_stream/2" do
      req_file =
        crlf(
          zhdr(false) ++
            req_header("HIDA", seq: "00000002") ++
            [":79:/ITXN/T1", ":18A:0"] ++
            req_header("HPIA", seq: "00000003") ++
            [
              ":79:/IPII/P1",
              ":79:/UPIF//REF/",
              ":79:/CIVT/I",
              ":79:/MINV/A",
              ":79:/ALN1/B",
              ":18A:1"
            ] ++
            req_header("ASCN", seq: "00000004") ++
            [":79:/ITXN/T1", ":35E:C1"] ++
            req_header("ABAN", version: "002", seq: "00000005") ++
            [":79:/ITXN/", ":79:/NSRN/PRT01REF1", ":18A:1"] ++
            req_header("ACXQ", version: "002", seq: "00000006") ++
            [":79:/ILTI/L1"] ++
            req_header("AEAD", seq: "00000007") ++
            [":79:/ITXN/E1", ":79:/DSHN/Rejected", ":18A:1"] ++
            req_header("AVCA", seq: "00000008") ++
            [":79:/ITXN/P1", ":79:/VWTR/15,5", ":79:/VCGA/GBPN5,00"] ++
            ztlr(9)
        )

      assert {:ok,
              %File{messages: [%HIDA{}, %HPIA{}, %ASCN{}, %ABAN{}, %ACXQ{}, %AEAD{}, %AVCA{}]} =
                parsed_req} = FtDexParser.parse(req_file, unknown_messages: :error)

      assert {:ok, ^parsed_req} = FtDexParser.parse_fields(req_file, unknown_messages: :error)

      chunks = for <<c::binary-size(1) <- req_file>>, do: c

      assert Enum.to_list(FtDexParser.parse_stream(chunks, unknown_messages: :error)) ==
               Enum.map(
                 [parsed_req.header | parsed_req.messages] ++ [parsed_req.trailer],
                 &{:ok, &1}
               )

      resp_file =
        crlf(
          zhdr(true) ++
            resp_header("ACXP", version: "002", seq: "00000002", rsq: "00000006") ++
            [":79:/ITXN/T1", ":79:/CTXT/DEL", ":79:/ILTI/L1"] ++
            resp_header("ATMP", seq: "00000003", rsq: "00000007") ++
            [
              ":79:/ITXN/T2",
              ":20:R2",
              ":79:/CTXT/DEL",
              ":79:/EISD/20250919",
              ":32B:GBP100,00",
              ":79:/VOGC/GBP100,10"
            ] ++
            ztlr(4)
        )

      assert {:ok, %File{messages: [%ACXP{}, %ATMP{}]} = parsed_resp} =
               FtDexParser.parse(resp_file, unknown_messages: :error)

      assert {:ok, ^parsed_resp} = FtDexParser.parse_fields(resp_file, unknown_messages: :error)

      resp_chunks = for <<c::binary-size(1) <- resp_file>>, do: c

      assert Enum.to_list(FtDexParser.parse_stream(resp_chunks, unknown_messages: :error)) ==
               Enum.map(
                 [parsed_resp.header | parsed_resp.messages] ++ [parsed_resp.trailer],
                 &{:ok, &1}
               )
    end
  end
end
