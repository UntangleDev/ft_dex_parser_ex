defmodule FtDexParser.Messages.RegistrarTest do
  use ExUnit.Case, async: true

  alias FtDexParser.{Error, File}

  alias FtDexParser.Messages.{
    ABTP,
    ABTQ,
    AUBD,
    AUBN,
    AUBP,
    AUBQ,
    CT0221,
    FSRP,
    FSRQ,
    MRAQ,
    MRCQ,
    MRSQ,
    MRXQ
  }

  defp crlf(lines), do: Enum.join(lines, "\r\n") <> "\r\n"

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
        ":79:/UFTQ/0001234",
        ":79:/IUSE/REGIGB2L",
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

  describe "CT0021 — Register Reconciliation (MRSQ, MRAQ, MRCQ, MRXQ)" do
    test "parses MRSQ with positive, negative, and fractional Type 3 balances" do
      for {wire, expected} <- [
            {"1000000,", Decimal.new("1000000")},
            {"N250,50", Decimal.new("-250.50")},
            {"0,0000", Decimal.new("0.0000")}
          ] do
        raw =
          crlf(
            req_header("MRSQ") ++
              [
                ":35B:ISIN GB0010020041",
                ":67A:20250917",
                ":60B:#{wire}"
              ]
          )

        assert {:ok,
                %MRSQ{
                  isin: "GB0010020041",
                  balance_date: ~D[2025-09-17],
                  balance: ^expected
                }} = FtDexParser.parse_sub_message(raw)
      end
    end

    test "parses MRAQ and MRCQ v001/v002 including nil returns, undesignated account, empty :83C:, and UTF group balances" do
      for {type, mod} <- [{"MRAQ", MRAQ}, {"MRCQ", MRCQ}] do
        # Nil return (Sections 21.3.2.2 / 21.3.3.2)
        nil_return =
          crlf(
            req_header(type) ++
              [
                ":35B:ISIN GB0010020041",
                ":67A:20250917",
                ":79:/FLRM/Y"
              ]
          )

        assert {:ok, msg} = FtDexParser.parse_sub_message(nil_return)
        assert msg.__struct__ == mod
        assert msg.balance == nil
        assert msg.participant_id == nil
        assert msg.account_id == nil
        assert msg.last_reconciliation_message == true
        assert msg.group_1_balance == nil
        assert msg.group_2_balance == nil

        # Undesignated account (all spaces preserved verbatim)
        undesignated =
          crlf(
            req_header(type) ++
              [
                ":35B:ISIN GB0010020041",
                ":67A:20250917",
                ":60B:5000,",
                ":79:/IPRT/PRT01",
                ":83C:        ",
                ":79:/FLRM/N"
              ]
          )

        assert {:ok, %{account_id: "        ", last_reconciliation_message: false}} =
                 FtDexParser.parse_sub_message(undesignated)

        # Empty O/P :83C: tag decodes to nil
        empty_acct =
          crlf(
            req_header(type) ++
              [
                ":35B:ISIN GB0010020041",
                ":67A:20250917",
                ":60B:N100,25",
                ":79:/IPRT/PRT01",
                ":83C:"
              ]
          )

        assert {:ok, %{account_id: nil, balance: bal}} = FtDexParser.parse_sub_message(empty_acct)
        assert bal == Decimal.new("-100.25")

        # v002 with Group 1 & Group 2 signed balances
        v2_raw =
          crlf(
            req_header(type, version: "002") ++
              [
                ":35B:ISIN GB00UTF00001",
                ":67A:20250917",
                ":60B:1500,7500",
                ":79:/IPRT/FND01",
                ":83C:FUNDACC1",
                ":79:/FLRM/N",
                ":79:/VG1B/1000,5000",
                ":79:/VG2B/500,2500"
              ]
          )

        assert {:ok, v2_msg} = FtDexParser.parse_sub_message(v2_raw)
        assert v2_msg.header.version == 2
        assert v2_msg.group_1_balance == Decimal.new("1000.5000")
        assert v2_msg.group_2_balance == Decimal.new("500.2500")

        assert Decimal.equal?(
                 Decimal.add(v2_msg.group_1_balance, v2_msg.group_2_balance),
                 v2_msg.balance
               )
      end
    end

    test "parses MRXQ intra-day reconciliation and nil return" do
      raw =
        crlf(
          req_header("MRXQ") ++
            [
              ":35B:ISIN GB0010020041",
              ":67A:20250917",
              ":60B:42000,00",
              ":79:/IPRT/MEM01",
              ":83C:MAIN01",
              ":79:/FLRM/Y"
            ]
        )

      assert {:ok,
              %MRXQ{
                isin: "GB0010020041",
                balance_date: ~D[2025-09-17],
                balance: bal,
                participant_id: "MEM01",
                account_id: "MAIN01",
                last_reconciliation_message: true
              }} = FtDexParser.parse_sub_message(raw)

      assert bal == Decimal.new("42000.00")

      # Rejects v002 group balance fields on MRXQ (v001 only)
      assert {:error, %Error{reason: :unexpected_field, field: ":79:/VG1B/"}} =
               FtDexParser.parse_sub_message(
                 crlf(
                   req_header("MRXQ") ++
                     [":35B:ISIN GB0010020041", ":67A:20250917", ":79:/VG1B/10,"]
                 )
               )
    end
  end

  describe "CT0220 — Registrar Control Total Maintenance (AUBN, AUBD)" do
    test "parses AUBN input and AUBD delete" do
      aubn =
        crlf(
          req_header("AUBN") ++
            [
              ":79:/IRGS/REG01",
              ":79:/IRBI/BATCH202509170000001",
              ":35B:ISIN GB0010020041",
              ":79:/EISD/20250919",
              ":79:/NRCN/125",
              ":79:/VRCQ/987654,321"
            ]
        )

      assert {:ok,
              %AUBN{
                registrar_id: "REG01",
                reg_batch_id: "BATCH202509170000001",
                isin: "GB0010020041",
                intended_settlement_date: ~D[2025-09-19],
                reg_control_number_regs: 125,
                reg_control_quantity: qty
              }} = FtDexParser.parse_sub_message(aubn)

      assert qty == Decimal.new("987654.321")

      aubd =
        crlf(
          req_header("AUBD") ++
            [
              ":79:/IRGS/REG01",
              ":79:/IRBI/BATCH202509170000001",
              ":35B:ISIN GB0010020041",
              ":79:/EISD/20250919"
            ]
        )

      assert {:ok,
              %AUBD{
                registrar_id: "REG01",
                reg_batch_id: "BATCH202509170000001",
                isin: "GB0010020041",
                intended_settlement_date: ~D[2025-09-19]
              }} = FtDexParser.parse_sub_message(aubd)

      # AUBD forbids NRCN and VRCQ
      assert {:error, %Error{reason: :unexpected_field, field: ":79:/NRCN/"}} =
               FtDexParser.parse_sub_message(aubd <> ":79:/NRCN/1\r\n")
    end
  end

  describe "CT0221 — Registrar Control Batch Details (AUBQ, AUBP)" do
    test "parses all four AUBQ selection combinations and AUBP response" do
      assert AUBQ.reg_batch_statuses() == CT0221.reg_batch_statuses()
      assert AUBP.reg_batch_statuses() == CT0221.reg_batch_statuses()

      assert {:ok, %AUBQ{intended_settlement_date: nil, reg_batch_status: nil}} =
               FtDexParser.parse_sub_message(crlf(req_header("AUBQ")))

      assert {:ok, %AUBQ{intended_settlement_date: ~D[2025-09-19], reg_batch_status: nil}} =
               FtDexParser.parse_sub_message(crlf(req_header("AUBQ") ++ [":79:/EISD/20250919"]))

      assert {:ok, %AUBQ{intended_settlement_date: nil, reg_batch_status: "C"}} =
               FtDexParser.parse_sub_message(crlf(req_header("AUBQ") ++ [":79:/CRBS/C"]))

      assert {:ok, %AUBQ{intended_settlement_date: ~D[2025-09-19], reg_batch_status: "A"}} =
               FtDexParser.parse_sub_message(
                 crlf(req_header("AUBQ") ++ [":79:/EISD/20250919", ":79:/CRBS/A"])
               )

      aubp =
        crlf(
          resp_header("AUBP") ++
            [
              ":79:/IRBI/BATCH01",
              ":35B:ISIN GB0010020041",
              ":79:/EISD/20250919",
              ":79:/CRBS/B",
              ":79:/NRCN/10",
              ":79:/VRCQ/50000,",
              ":79:/NRTR/9",
              ":79:/VRQR/45000,"
            ]
        )

      assert {:ok,
              %AUBP{
                reg_batch_id: "BATCH01",
                isin: "GB0010020041",
                intended_settlement_date: ~D[2025-09-19],
                reg_batch_status: "B",
                reg_control_number_regs: 10,
                reg_control_quantity: cqty,
                reg_total_number_received: 9,
                reg_total_quantity_received: rqty
              }} = FtDexParser.parse_sub_message(aubp)

      assert cqty == Decimal.new("50000")
      assert rqty == Decimal.new("45000")
    end
  end

  describe "CT0222 — Registrar Batch Transaction Details (ABTQ, ABTP)" do
    test "parses ABTQ selection options and ABTP with/without optional transaction reference" do
      batch_sel =
        crlf(
          req_header("ABTQ") ++
            [
              ":79:/IRBI/BATCH01",
              ":35B:ISIN GB0010020041",
              ":79:/EISD/20250919"
            ]
        )

      assert {:ok,
              %ABTQ{
                reg_batch_id: "BATCH01",
                isin: "GB0010020041",
                intended_settlement_date: ~D[2025-09-19],
                transaction_id: nil,
                transaction_reference: nil
              }} = FtDexParser.parse_sub_message(batch_sel)

      txn_sel =
        crlf(
          req_header("ABTQ") ++
            [
              ":79:/ITXN/REG0000000000001",
              ":20:REF-2025/01"
            ]
        )

      assert {:ok,
              %ABTQ{
                reg_batch_id: nil,
                transaction_id: "REG0000000000001",
                transaction_reference: "REF-2025/01"
              }} = FtDexParser.parse_sub_message(txn_sel)

      abtp =
        crlf(
          resp_header("ABTP") ++
            [
              ":79:/IRBI/BATCH01",
              ":35B:ISIN GB0010020041",
              ":79:/EISD/20250919",
              ":79:/ITXN/REG0000000000001",
              ":20:REF-2025/01",
              ":35A:2500,50",
              ":79:/CTXS/G"
            ]
        )

      assert {:ok,
              %ABTP{
                reg_batch_id: "BATCH01",
                isin: "GB0010020041",
                intended_settlement_date: ~D[2025-09-19],
                transaction_id: "REG0000000000001",
                transaction_reference: "REF-2025/01",
                quantity: qty,
                transaction_status: "G"
              }} = FtDexParser.parse_sub_message(abtp)

      assert qty == Decimal.new("2500.50")
      assert map_size(ABTP.transaction_statuses()) == 14
    end
  end

  describe "CT0226 & CT0227 — Security Reconciliation (FSRQ, FSRP)" do
    test "parses FSRQ enforcing ESEL before ISIN" do
      raw =
        crlf(
          req_header("FSRQ") ++
            [
              ":79:/ESEL/20250917",
              ":35B:ISIN GB0010020041"
            ]
        )

      assert {:ok, %FSRQ{selection_date: ~D[2025-09-17], isin: "GB0010020041"}} =
               FtDexParser.parse_sub_message(raw)

      reversed =
        crlf(
          req_header("FSRQ") ++
            [
              ":35B:ISIN GB0010020041",
              ":79:/ESEL/20250917"
            ]
        )

      assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/ESEL/"}} =
               FtDexParser.parse_sub_message(reversed)
    end

    test "parses FSRP with all 17 mandatory fields including negative balance" do
      raw =
        crlf(
          resp_header("FSRP") ++
            [
              ":35B:ISIN GB0010020041",
              ":79:/IRGS/REG01",
              ":79:/CSCS/E",
              ":60B:N123456,78",
              ":79:/CSRE/N",
              ":79:/FROV/Y",
              ":79:/CBAS/P",
              ":79:/SBRC/20250917180001000001",
              ":79:/CARS/F",
              ":79:/SARC/20250917180502000002",
              ":79:/CFUS/Q",
              ":79:/SFRC/20250910190003000003",
              ":79:/CIRS/R",
              ":79:/SIDT/20250917153004000004",
              ":79:/ESRD/20250924",
              ":79:/SUPD/20250917180505123456",
              ":79:/NCPU/00420099"
            ]
        )

      assert {:ok,
              %FSRP{
                isin: "GB0010020041",
                registrar_id: "REG01",
                security_status: "E",
                balance: bal,
                reconciliation_status: "N",
                recon_override: true,
                balance_recon_status: "P",
                balance_reconciliation_timestamp: ~N[2025-09-17 18:00:01.000001],
                account_recon_status: "F",
                account_reconciliation_timestamp: ~N[2025-09-17 18:05:02.000002],
                full_recon_status: "Q",
                full_reconciliation_timestamp: ~N[2025-09-10 19:00:03.000003],
                intra_day_recon_status: "R",
                intra_day_recon_timestamp: ~N[2025-09-17 15:30:04.000004],
                security_reconciliation_date: ~D[2025-09-24],
                update_timestamp: ~N[2025-09-17 18:05:05.123456],
                cpu_pin: 420_099
              }} = FtDexParser.parse_sub_message(raw)

      assert bal == Decimal.new("-123456.78")
      assert map_size(FSRP.security_statuses()) == 6
      assert map_size(FSRP.reconciliation_statuses()) == 2
      assert map_size(FSRP.balance_recon_statuses()) == 4
      assert map_size(FSRP.account_recon_statuses()) == 4
      assert map_size(FSRP.full_recon_statuses()) == 5
      assert map_size(FSRP.intra_day_recon_statuses()) == 4
    end
  end

  describe "complete files and streaming parity" do
    test "parses a multi-message registrar request file and response file identically across parse/2, parse_fields/2, and parse_stream/2" do
      req_file =
        crlf(
          zhdr(false) ++
            req_header("MRSQ", seq: "00000002") ++
            [":35B:ISIN GB0010020041", ":67A:20250917", ":60B:1000,"] ++
            req_header("AUBN", seq: "00000003") ++
            [
              ":79:/IRGS/REG01",
              ":79:/IRBI/B1",
              ":35B:ISIN GB0010020041",
              ":79:/EISD/20250919",
              ":79:/NRCN/1",
              ":79:/VRCQ/100,"
            ] ++
            req_header("AUBQ", seq: "00000004") ++
            req_header("ABTQ", seq: "00000005") ++
            [":79:/ITXN/T1"] ++
            req_header("FSRQ", seq: "00000006") ++
            [":79:/ESEL/20250917", ":35B:ISIN GB0010020041"] ++
            ztlr(7)
        )

      assert {:ok, %File{messages: [%MRSQ{}, %AUBN{}, %AUBQ{}, %ABTQ{}, %FSRQ{}]} = parsed_req} =
               FtDexParser.parse(req_file, unknown_messages: :error)

      assert {:ok, ^parsed_req} = FtDexParser.parse_fields(req_file, unknown_messages: :error)

      req_chunks = for <<c::binary-size(1) <- req_file>>, do: c

      assert Enum.to_list(FtDexParser.parse_stream(req_chunks, unknown_messages: :error)) ==
               Enum.map(
                 [parsed_req.header | parsed_req.messages] ++ [parsed_req.trailer],
                 &{:ok, &1}
               )

      resp_file =
        crlf(
          zhdr(true) ++
            resp_header("AUBP", seq: "00000002", rsq: "00000004") ++
            [
              ":79:/IRBI/B1",
              ":35B:ISIN GB0010020041",
              ":79:/EISD/20250919",
              ":79:/CRBS/A",
              ":79:/NRCN/1",
              ":79:/VRCQ/100,",
              ":79:/NRTR/1",
              ":79:/VRQR/100,"
            ] ++
            resp_header("ABTP", seq: "00000003", rsq: "00000005") ++
            [
              ":79:/IRBI/B1",
              ":35B:ISIN GB0010020041",
              ":79:/EISD/20250919",
              ":79:/ITXN/T1",
              ":35A:100,",
              ":79:/CTXS/I"
            ] ++
            resp_header("FSRP", seq: "00000004", rsq: "00000006") ++
            [
              ":35B:ISIN GB0010020041",
              ":79:/IRGS/REG01",
              ":79:/CSCS/E",
              ":60B:1000,",
              ":79:/CSRE/R",
              ":79:/FROV/N",
              ":79:/CBAS/P",
              ":79:/SBRC/20250917180000000000",
              ":79:/CARS/P",
              ":79:/SARC/20250917180000000000",
              ":79:/CFUS/P",
              ":79:/SFRC/20250917180000000000",
              ":79:/CIRS/N",
              ":79:/SIDT/20250917180000000000",
              ":79:/ESRD/20250924",
              ":79:/SUPD/20250917180000000000",
              ":79:/NCPU/1"
            ] ++
            ztlr(5)
        )

      assert {:ok, %File{messages: [%AUBP{}, %ABTP{}, %FSRP{}]} = parsed_resp} =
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
