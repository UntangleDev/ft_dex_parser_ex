defmodule FtDexParser.Messages.Ch10Test do
  use ExUnit.Case, async: true

  alias FtDexParser.{CrestHeader, Error, File, Money}

  alias FtDexParser.Messages.{
    AATN,
    ACDN,
    ADVN,
    AESN,
    AFEN,
    AFTP,
    AFTQ,
    ALNN,
    APYN,
    ARAN,
    ARCN,
    ARPN,
    ARTN,
    ASBN,
    ASDN,
    ASMP,
    ASMQ,
    ASTN,
    ASWN,
    ATEN,
    ATHQ,
    ATSP,
    ATSQ,
    ATXA,
    ATXD,
    ATXP,
    ATXQ,
    AUSN,
    AXDN,
    CT0018,
    CT0020
  }

  alias FtDexParser.Messages.ATXQ.Selection
  alias FtDexParser.Messages.CT0018.{Certificate, Investor}
  alias FtDexParser.Messages.CT0020.{CashMovement, CrossBorderParty, Participant, StockMovement}

  defp crlf(lines), do: Enum.join(lines, "\r\n") <> "\r\n"

  defp header_lines(type, version, direction, opts \\ []) do
    seq = Keyword.get(opts, :seq, "00000002")
    rsq = Keyword.get(opts, :rsq, "00000002")
    part? = Keyword.get(opts, :participant, true)

    base = [
      ":79:/HSMT/#{type}",
      ":79:/HVRN/#{String.pad_leading(Integer.to_string(version), 3, "0")}",
      ":79:/HMDE/L",
      ":79:/HSEQ/#{seq}"
    ]

    rsq_lines = if direction == :response, do: [":79:/HRSQ/#{rsq}"], else: []
    part_lines = if part?, do: [":79:/HFPI/PRT01", ":79:/HDPI/PRT01"], else: []
    base ++ rsq_lines ++ part_lines
  end

  defp zhdr(response?) do
    split = if response?, do: [":79:/HRSC/0010"], else: []

    [
      ":79:/HSMT/ZHDR",
      ":79:/HVRN/001",
      ":79:/HMDE/L",
      ":79:/HSEQ/00000001"
    ] ++
      split ++
      [
        ":79:/UFTQ/0009999",
        ":79:/IUSE/BARCGB22XXX",
        ":79:/UOPR/OP01"
      ]
  end

  defp ztlr(count) do
    p = count |> Integer.to_string() |> String.pad_leading(8, "0")

    [
      ":79:/HSMT/ZTLR",
      ":79:/HVRN/001",
      ":79:/HMDE/L",
      ":79:/HSEQ/#{p}",
      ":79:/NFTC/#{p}"
    ]
  end

  @ct0020_variants [
    {ADVN, "ADVN", 8, :request},
    {AATN, "AATN", 7, :request},
    {ACDN, "ACDN", 3, :request},
    {ALNN, "ALNN", 4, :request},
    {ARAN, "ARAN", 1, :request},
    {ARAN, "ARAN", 2, :request},
    {ASDN, "ASDN", 5, :request},
    {ASWN, "ASWN", 5, :request},
    {ATEN, "ATEN", 1, :request},
    {AFEN, "AFEN", 1, :request},
    {AUSN, "AUSN", 1, :request},
    {ARTN, "ARTN", 4, :request},
    {AXDN, "AXDN", 4, :request},
    {ARCN, "ARCN", 2, :request},
    {ASTN, "ASTN", 2, :request},
    {AESN, "AESN", 1, :request},
    {ARPN, "ARPN", 2, :request},
    {ASBN, "ASBN", 1, :request},
    {APYN, "APYN", 1, :request},
    {ATXA, "ATXA", 6, :request},
    {ATXD, "ATXD", 1, :request},
    {ATXP, "ATXP", 18, :response},
    {ATSQ, "ATSQ", 3, :request}
  ]

  defp sample_for_type({:fixed_n, len}),
    do: {String.duplicate("1", len), String.to_integer(String.duplicate("1", len)), "X"}

  defp sample_for_type({:max_n, max}),
    do: {"1", 1, String.duplicate("9", max + 1)}

  defp sample_for_type({:fixed_a, len}),
    do: {String.duplicate("A", len), String.duplicate("A", len), String.duplicate("A", len + 1)}

  defp sample_for_type({:max_a, max}),
    do: {"YN", "YN", String.duplicate("A", max + 1)}

  defp sample_for_type({:fixed_an, len}),
    do: {String.duplicate("A", len), String.duplicate("A", len), "a"}

  defp sample_for_type({:max_an, max}),
    do: {"A1", "A1", String.duplicate("A", max + 1)}

  defp sample_for_type({:max_s, max}),
    do: {"ACC1", "ACC1", "A" <> String.duplicate(" ", max)}

  defp sample_for_type({:max_x, max}),
    do: {"Note-1a", "Note-1a", String.duplicate("X", max + 1)}

  defp sample_for_type({:max_X, max}),
    do: {"NOTE-1", "NOTE-1", String.duplicate("x", min(max, 3))}

  defp sample_for_type({:max_y, max}),
    do: {"Name 1", "Name 1", String.duplicate("Y", max + 1)}

  defp sample_for_type({:max_Y, max}),
    do: {"EC2N 1HQ", "EC2N 1HQ", String.duplicate("Y", max + 1)}

  defp sample_for_type({:max_w, max}),
    do: {"/Ref//a1/", "/Ref//a1/", String.duplicate("W", max + 1)}

  defp sample_for_type({:max_W, _max}),
    do: {"/REF//A1/", "/REF//A1/", "lower"}

  defp sample_for_type({:max_q, max}),
    do: {"Ref/a1:b", "Ref/a1:b", "/" <> String.duplicate("a", min(max - 1, 3))}

  defp sample_for_type({:max_Q, _max}),
    do: {"REF/A1:B", "REF/A1:B", "REF//1"}

  defp sample_for_type({:decimal, _max}),
    do: {"125,50", Decimal.new("125.50"), "125.50"}

  defp sample_for_type({:fixed_decimal, max_int, max_frac}),
    do:
      {"12,50", Decimal.new("12.50"),
       String.duplicate("9", max_int + 1) <> "," <> String.duplicate("0", max_frac)}

  defp sample_for_type(:flag), do: {"Y", true, "X"}
  defp sample_for_type(:date), do: {"20250917", ~D[2025-09-17], "20250230"}
  defp sample_for_type(:time), do: {"143015", ~T[14:30:15], "256000"}

  defp sample_for_type(:timestamp),
    do: {"20250917143015123456", ~N[2025-09-17 14:30:15.123456], "20250917"}

  defp sample_for_type(:isin),
    do: {"ISIN GB0010020041", "GB0010020041", "GB0010020041"}

  defp sample_for_type(:bic),
    do: {"BARCGB22XXX", "BARCGB22XXX", "1234GB22"}

  defp sample_for_type(:unsigned_amount),
    do: {"GBP100,25", %Money{currency: "GBP", amount: Decimal.new("100.25")}, "GBPN100,25"}

  defp sample_for_type(:signed_amount),
    do: {"GBPN100,25", %Money{currency: "GBP", amount: Decimal.new("-100.25")}, "GBP-100,25"}

  defp sample_for_type({:enum, _base, valid_map}) do
    code = valid_map |> Map.keys() |> Enum.sort() |> hd()
    {code, code, "INVALID!"}
  end

  defp fmt_prefix({"79", cw}), do: ":79:/#{cw}/"
  defp fmt_prefix({tag, nil}), do: ":#{tag}:"

  describe "CT0020 — exhaustive parametric verification across all 23 templates" do
    test "every CT0020 message validates full, minimal, header, scalar, and repeating-block fields with fast/slow parity" do
      for {mod, type, version, direction} <- @ct0020_variants do
        template = mod.__template__(version)
        hdr = header_lines(type, version, direction)

        # Build full body (every scalar field + 1 fully populated item per repeating block)
        {full_lines, expected_map} =
          Enum.reduce(template, {[], %{}}, fn
            {:block, attr, _min_count, item_tpl}, {lines_acc, exp_acc} ->
              {item_lines, item_map} =
                Enum.reduce(item_tpl, {[], %{}}, fn {key, iattr, _ipres, itype}, {il, im} ->
                  {wire, val, _bad} = sample_for_type(itype)
                  {[fmt_prefix(key) <> wire | il], Map.put(im, iattr, val)}
                end)

              cast_item =
                case Map.fetch!(CT0020.block_configs(), attr) do
                  {:struct, smod} -> struct!(smod, item_map)
                  {:unwrap, iattr} -> Map.fetch!(item_map, iattr)
                end

              block_lines = Enum.reverse(item_lines) ++ [":18A:1"]
              {lines_acc ++ block_lines, Map.put(exp_acc, attr, [cast_item])}

            {key, attr, _pres, type_spec}, {lines_acc, exp_acc} ->
              {wire, val, _bad} = sample_for_type(type_spec)
              {lines_acc ++ [fmt_prefix(key) <> wire], Map.put(exp_acc, attr, val)}
          end)

        full_raw = crlf(hdr ++ full_lines)
        assert {:ok, msg} = FtDexParser.parse_sub_message(full_raw, unknown_messages: :error)

        assert {:ok, ^msg} =
                 FtDexParser.parse_sub_message_fields(full_raw, unknown_messages: :error)

        assert msg.__struct__ == mod

        for {attr, expected} <- expected_map do
          assert Map.fetch!(msg, attr) == expected,
                 "#{type} v#{version} field #{attr} mismatch"
        end

        # Build minimal body (mandatory scalars only; 0 items for min_count=0, 1 minimal item for min_count=1)
        minimal_lines =
          Enum.flat_map(template, fn
            {:block, _attr, 0, _item_tpl} ->
              [":18A:0"]

            {:block, _attr, 1, item_tpl} ->
              req_lines =
                for {key, _iattr, ipres, itype} <- item_tpl,
                    ipres in [:required, :required_nullable] do
                  {wire, _val, _bad} = sample_for_type(itype)
                  fmt_prefix(key) <> wire
                end

              req_lines ++ [":18A:1"]

            {key, _attr, pres, type_spec} when pres in [:required, :required_nullable] ->
              {wire, _val, _bad} = sample_for_type(type_spec)
              [fmt_prefix(key) <> wire]

            _ ->
              []
          end)

        min_raw = crlf(hdr ++ minimal_lines)
        assert {:ok, min_msg} = FtDexParser.parse_sub_message(min_raw, unknown_messages: :error)

        assert {:ok, ^min_msg} =
                 FtDexParser.parse_sub_message_fields(min_raw, unknown_messages: :error)

        # Header checks: wrong type, wrong version, wrong direction, missing participant
        wrong_type_hdr = %CrestHeader{
          sub_message_type: "XXXX",
          version: version,
          mode: "L",
          item_number: 2,
          item_response_number: if(direction == :response, do: 2, else: nil),
          function_participant_id: "PRT01",
          data_participant_id: "PRT01"
        }

        assert {:error, %Error{reason: :invalid_message_type}} = mod.parse(wrong_type_hdr, [])

        bad_ver = version + 10

        assert {:error, %Error{reason: :unsupported_version}} =
                 FtDexParser.parse_sub_message(
                   crlf(header_lines(type, bad_ver, direction) ++ minimal_lines)
                 )

        wrong_dir = if direction == :response, do: :request, else: :response

        assert {:error, %Error{field: ":79:/HRSQ/"}} =
                 FtDexParser.parse_sub_message(
                   crlf(header_lines(type, version, wrong_dir) ++ minimal_lines)
                 )

        assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/HDPI/"}} =
                 FtDexParser.parse_sub_message(
                   crlf(
                     header_lines(type, version, direction, participant: false) ++ minimal_lines
                   )
                 )

        # Per-field omission, empty/nullable, and invalid value checks for EVERY scalar & block field
        flat_specs =
          Enum.flat_map(template, fn
            {:block, attr, min_count, item_tpl} ->
              Enum.map(item_tpl, fn {k, ia, ip, it} ->
                {:block_field, attr, min_count, k, ia, ip, it}
              end) ++
                [{:block_count, attr, min_count}]

            {k, a, p, t} ->
              [{:scalar, k, a, p, t}]
          end)

        for {entry, idx} <- Enum.with_index(flat_specs) do
          case entry do
            {:scalar, key, _attr, pres, type_spec} ->
              prefix = fmt_prefix(key)
              {_w, _v, bad} = sample_for_type(type_spec)

              omitted = crlf(hdr ++ List.delete_at(full_lines, idx))

              if pres in [:required, :required_nullable] do
                assert {:error, %Error{reason: :missing_mandatory_field, field: ^prefix}} =
                         FtDexParser.parse_sub_message(omitted)
              else
                assert {:ok, _} = FtDexParser.parse_sub_message(omitted)
              end

              empty = crlf(hdr ++ List.replace_at(full_lines, idx, prefix))

              if pres in [:required_nullable, :optional_nullable] do
                assert {:ok, _} = FtDexParser.parse_sub_message(empty)
              else
                assert {:error, %Error{reason: :empty_field_value, field: ^prefix}} =
                         FtDexParser.parse_sub_message(empty)
              end

              invalid = crlf(hdr ++ List.replace_at(full_lines, idx, prefix <> bad))

              assert {:error, %Error{reason: :invalid_field_value, field: ^prefix}} =
                       FtDexParser.parse_sub_message(invalid),
                     "#{type} v#{version} expected invalid for #{prefix}#{bad}"

            {:block_field, _battr, _min_count, key, _iattr, ipres, itype} ->
              prefix = fmt_prefix(key)
              {_w, _v, bad} = sample_for_type(itype)

              empty = crlf(hdr ++ List.replace_at(full_lines, idx, prefix))

              if ipres in [:required_nullable, :optional_nullable] do
                assert {:ok, _} = FtDexParser.parse_sub_message(empty)
              else
                assert {:error, %Error{reason: :empty_field_value, field: ^prefix}} =
                         FtDexParser.parse_sub_message(empty)
              end

              invalid = crlf(hdr ++ List.replace_at(full_lines, idx, prefix <> bad))

              assert {:error, %Error{reason: :invalid_field_value, field: ^prefix}} =
                       FtDexParser.parse_sub_message(invalid),
                     "#{type} v#{version} expected invalid for block field #{prefix}#{bad}"

            {:block_count, _battr, min_count} ->
              # Mismatched count rejected
              wrong_cnt = crlf(hdr ++ List.replace_at(full_lines, idx, ":18A:2"))

              assert {:error, %Error{reason: :block_count_mismatch, field: ":18A:"}} =
                       FtDexParser.parse_sub_message(wrong_cnt)

              # If min_count == 1, dropping the block items and setting :18A:0 fails
              if min_count == 1 do
                # Locate this block in minimal_lines? Tested separately below via direct block check
                :ok
              end
          end
        end
      end
    end

    test "ARAN v001 rejects v002-only :79:/IRBI/ reg_batch_id" do
      raw =
        crlf(
          header_lines("ARAN", 1, :request) ++
            [
              ":20:REF1",
              ":79:/EISD/20250919",
              ":79:/IRBI/BATCH01",
              ":79:/IPRT/PRT01",
              ":83C:ACC1",
              ":18A:1",
              ":35B:ISIN GB0010020041",
              ":35A:100,",
              ":18A:1"
            ]
        )

      assert {:error, %Error{reason: :unexpected_field, field: ":79:/IRBI/"}} =
               FtDexParser.parse_sub_message(raw)
    end
  end

  describe "optional-first and all-optional repeating blocks" do
    test "parses multi-occurrence ADVN stock_movements omitting leading optional DEBIT/CREDIT party IDs" do
      raw =
        crlf(
          header_lines("ADVN", 8, :request) ++
            [
              ":20:DELREF-001",
              ":31P:20250917",
              ":79:/EISD/20250919",
              ":79:/FIND/P",
              ":79:/CTRM/S",
              ":79:/NSTI/01",
              ":79:/IPOT/XLON",
              ":79:/FRSC/ ",
              ":79:/IPRT/PRT01",
              ":83C:ACC01",
              ":79:/CHCI/ ",
              ":79:/CCTT/TRAD",
              ":79:/IPRT/PRT02",
              ":18A:2",
              # Two stock movements with leading optional :79:/IDPS/ and :79:/ICPS/ omitted
              ":35B:ISIN GB0010020041",
              ":35A:1000,",
              ":35B:ISIN GB00B03MLX29",
              ":35A:2500,50",
              ":18A:2",
              # Cash movement omitting leading :79:/IDPC/ and :79:/ICPC/
              ":32B:GBP50000,00",
              ":79:/CCMT/A",
              ":18A:1",
              # Cross-border buyer/seller block (0 occurrences)
              ":18A:0"
            ]
        )

      assert {:ok,
              %ADVN{
                agent_indicator: "P",
                reg_s_certification: " ",
                participants: [
                  %Participant{
                    participant_id: "PRT01",
                    account_id: "ACC01",
                    house_client_indicator: " ",
                    csdr_transaction_type: "TRAD"
                  },
                  %Participant{participant_id: "PRT02", account_id: nil}
                ],
                stock_movements: [
                  %StockMovement{isin: "GB0010020041", quantity: q1},
                  %StockMovement{isin: "GB00B03MLX29", quantity: q2}
                ],
                cash_movements: [
                  %CashMovement{
                    consideration: %Money{currency: "GBP", amount: amt},
                    cash_movement_type: "A"
                  }
                ],
                cross_border_buyer_or_seller_details: []
              } = parsed} = FtDexParser.parse_sub_message(raw)

      assert q1 == Decimal.new("1000")
      assert q2 == Decimal.new("2500.50")
      assert amt == Decimal.new("50000.00")
      assert {:ok, ^parsed} = FtDexParser.parse_sub_message_fields(raw)
    end

    test "parses multi-occurrence all-optional ATXA blocks and never infinite-loops on invalid lines" do
      raw =
        crlf(
          header_lines("ATXA", 6, :request) ++
            [
              ":79:/ITXN/TXN001",
              ":79:/FBII/Y",
              ":79:/FIDH/N",
              # 3 participant occurrences with leading :79:/DSHN/ omitted, including index reset & empty O/P tag
              ":83C:ACC01",
              ":79:/CBLT/A",
              ":83C:ACC02",
              ":83C:",
              ":18A:3",
              # 2 stock_movement occurrences using empty O/P tags to clear group units
              ":79:/VG1U/",
              ":79:/VG1U/500,",
              ":79:/VG2U/250,",
              ":18A:2",
              # Certificate shape cleared with empty O/N tag
              ":79:/VCSQ/",
              ":18A:1",
              # Cross-border buyer/seller 2 occurrences
              ":79:/DUC1/Client One",
              ":79:/DUC1/Client Two",
              ":18A:2"
            ]
        )

      assert {:ok,
              %ATXA{
                participants: [
                  %Participant{account_id: "ACC01", balance_type: "A"},
                  %Participant{account_id: "ACC02"},
                  %Participant{account_id: nil}
                ],
                stock_movements: [
                  %StockMovement{group_1_units: nil, group_2_units: nil},
                  %StockMovement{group_1_units: g1, group_2_units: g2}
                ],
                certificate_shapes: [nil],
                cross_border_buyer_or_seller_details: [
                  %CrossBorderParty{underlying_client_1: "Client One"},
                  %CrossBorderParty{underlying_client_1: "Client Two"}
                ]
              } = parsed} = FtDexParser.parse_sub_message(raw)

      assert g1 == Decimal.new("500")
      assert g2 == Decimal.new("250")
      assert {:ok, ^parsed} = FtDexParser.parse_sub_message_fields(raw)

      # Zero-progress guard: unknown tag or premature EOF inside all-optional ATXA block terminates cleanly
      for bad_body <- [
            [":79:/ITXN/TXN001", ":79:/ZBAD/nope", ":18A:0"],
            [":79:/ITXN/TXN001"],
            [":79:/ITXN/TXN001", ":79:/VG1U/10,", ":18A:1"]
          ] do
        bad_raw = crlf(header_lines("ATXA", 6, :request) ++ bad_body)
        assert {:error, %Error{}} = res = FtDexParser.parse_sub_message(bad_raw)
        assert res == FtDexParser.parse_sub_message_fields(bad_raw)
      end
    end

    test "enforces min_count: 1 (:18A:0 rejected) on mandatory CT0020 and CT0023 repeating blocks" do
      # ARAN requires >= 1 participant
      aran_zero =
        crlf(
          header_lines("ARAN", 1, :request) ++
            [
              ":20:R1",
              ":79:/EISD/20250919",
              ":18A:0",
              ":35B:ISIN GB0010020041",
              ":35A:1,",
              ":18A:1"
            ]
        )

      assert {:error, %Error{reason: :missing_mandatory_block, field: ":18A:"}} =
               FtDexParser.parse_sub_message(aran_zero)

      # ATXP requires >= 1 participant (PARTY TRANSACTION STATUS is Y)
      atxp_zero =
        crlf(
          header_lines("ATXP", 18, :response) ++
            [
              ":79:/ITXN/T1",
              ":79:/CTXT/DEL",
              ":79:/CTXS/E",
              ":18A:0",
              ":18A:0",
              ":18A:0",
              ":18A:0",
              ":18A:0",
              ":18A:0",
              ":18A:0"
            ]
        )

      assert {:error, %Error{reason: :missing_mandatory_block, field: ":18A:"}} =
               FtDexParser.parse_sub_message(atxp_zero)

      # ATXQ requires >= 1 selection
      assert {:error, %Error{reason: :missing_mandatory_block, field: ":18A:"}} =
               FtDexParser.parse_sub_message(
                 crlf(header_lines("ATXQ", 18, :request) ++ [":18A:0"])
               )
    end
  end

  describe "CT0023, CT0026, CT0052, CT0102 — transaction enquiry templates" do
    test "parses ATXQ, ATHQ/ATSP, ASMQ/ASMP, and AFTQ/AFTP end-to-end" do
      atxq_raw =
        crlf(
          header_lines("ATXQ", 18, :request) ++
            [
              ":79:/ITXN/TXN1",
              ":20:",
              ":79:/ITXN/",
              ":20:REF2",
              ":79:/ITXN/TXN3",
              ":20:REF3",
              ":18A:3"
            ]
        )

      assert {:ok,
              %ATXQ{
                selections: [
                  %Selection{transaction_id: "TXN1", transaction_reference: nil},
                  %Selection{transaction_id: nil, transaction_reference: "REF2"},
                  %Selection{transaction_id: "TXN3", transaction_reference: "REF3"}
                ]
              }} = FtDexParser.parse_sub_message(atxq_raw)

      atsp_raw =
        crlf(
          header_lines("ATSP", 3, :response) ++
            [
              ":79:/ITXN/TXN1",
              ":20:REF1",
              ":79:/CTXS/E",
              ":79:/CPTS/I",
              ":79:/CCTS/M",
              ":79:/SSCH/20250917120000123456",
              ":79:/CTXT/DEL",
              ":79:/NSDN/42",
              ":79:/FPTU/N"
            ]
        )

      assert {:ok,
              %ATSP{
                transaction_status: "E",
                party_transaction_status: "I",
                counterparty_transaction_status: "M",
                status_changed_timestamp: ~N[2025-09-17 12:00:00.123456],
                stock_deposit_link_drop_number: 42,
                pending_transaction_update: false
              }} = FtDexParser.parse_sub_message(atsp_raw)

      asmp_raw =
        crlf(
          header_lines("ASMP", 2, :response) ++
            [
              ":79:/ITXN/STR001",
              ":83C:        ",
              ":79:/CTXT/STR",
              ":35B:ISIN GB0010020041",
              ":35A:500000,",
              ":23:DEBIT"
            ]
        )

      assert {:ok, %ASMP{account_id: "        ", debit_or_credit: "DEBIT"}} =
               FtDexParser.parse_sub_message(asmp_raw)

      assert {:ok, %AFTQ{}} =
               FtDexParser.parse_sub_message(crlf(header_lines("AFTQ", 1, :request)))

      aftp_raw =
        crlf(
          header_lines("AFTP", 1, :response) ++
            [
              ":79:/NSPB/90",
              ":79:/NSRP/50",
              ":79:/EISD/20250917",
              ":79:/VSAM/1234567890123456,78",
              ":79:/ITXN/TXN9",
              ":79:/CTXT/RPO",
              ":79:/CSFR/SEC",
              ":79:/FFRX/Y"
            ]
        )

      assert {:ok,
              %AFTP{
                sequence_priority_band: 90,
                sequence_amount: seq_amt,
                sse_failure_reason: "SEC",
                fail_received: true
              }} = FtDexParser.parse_sub_message(aftp_raw)

      assert seq_amt == Decimal.new("1234567890123456.78")
    end

    test "verifies all 18 new CT0020 Annex A enum tables and ASMP debit/credit codes exhaustively" do
      assert map_size(CT0020.traditional_options()) == 12
      assert map_size(CT0020.agent_indicators()) == 4
      assert map_size(CT0020.transaction_stamp_statuses()) == 34
      assert map_size(CT0020.market_client_indicators()) == 2
      assert map_size(CT0020.dealing_capacities()) == 2
      assert map_size(CT0020.transaction_report_markers()) == 8
      assert map_size(CT0020.sse_failure_reasons()) == 17
      assert map_size(CT0020.reg_s_certifications()) == 3
      assert map_size(CT0020.balance_types()) == 4
      assert map_size(CT0020.party_transaction_statuses()) == 24
      assert map_size(CT0020.tso_dealing_capacities()) == 3
      assert map_size(CT0020.house_client_indicators()) == 3
      assert map_size(CT0020.csdr_transaction_types()) == 43
      assert map_size(CT0020.cash_movement_types()) == 3
      assert map_size(CT0020.payment_types()) == 2
      assert map_size(CT0020.dependent_trades()) == 2
      assert map_size(CT0020.settlement_netting_types()) == 3
      assert map_size(CT0020.buyer_or_seller_indicators()) == 2
      assert map_size(ASMP.debit_or_credit_values()) == 2

      # Delegates return matching maps
      assert CT0020.transaction_types() == CT0018.transaction_types()
      assert CT0020.bad_delivery_reasons() == CT0018.bad_delivery_reasons()
      assert CT0020.counter_locations() == CT0018.counter_locations()
      assert CT0020.investor_types() == CT0018.investor_types()
      assert ATSP.party_transaction_statuses() == CT0020.party_transaction_statuses()
      assert AFTP.sse_failure_reasons() == CT0020.sse_failure_reasons()

      # Spot-check every code across every CT0020 enum map via Types.parse through CT0020.field/2
      for attr <- [
            :traditional_options,
            :agent_indicator,
            :transaction_stamp_status,
            :market_client_ind,
            :dealing_capacity,
            :transaction_report_marker,
            :sse_failure_reason,
            :reg_s_certification,
            :balance_type,
            :debit_balance_type,
            :credit_balance_type,
            :party_transaction_status,
            :tso_dealing_capacity,
            :house_client_indicator,
            :csdr_transaction_type,
            :cash_movement_type,
            :payment_type,
            :dependent_trade,
            :settlement_netting_type,
            :buyer_or_seller_ind
          ] do
        {_key, ^attr, :optional, {:enum, _base, valid_map} = spec} = CT0020.field(attr, :optional)

        for code <- Map.keys(valid_map) do
          assert {:ok, ^code} = FtDexParser.Types.parse(code, spec)
        end

        assert {:error, _} = FtDexParser.Types.parse("!", spec)
      end

      for code <- Map.keys(ASMP.debit_or_credit_values()) do
        raw =
          crlf(
            header_lines("ASMP", 2, :response) ++
              [
                ":79:/ITXN/T1",
                ":83C:",
                ":79:/CTXT/DEL",
                ":35B:ISIN GB0010020041",
                ":35A:1,",
                ":23:#{code}"
              ]
          )

        assert {:ok, %ASMP{debit_or_credit: ^code}} = FtDexParser.parse_sub_message(raw)
      end
    end

    test "streams multi-message Chapter 10 request and response files with 1-byte chunks" do
      req_file =
        crlf(
          zhdr(false) ++
            header_lines("ATXD", 1, :request, seq: "00000002") ++
            [":79:/ITXN/DEL1"] ++
            header_lines("ATSQ", 3, :request, seq: "00000003") ++
            [":79:/CTXT/DEL", ":18A:0"] ++
            header_lines("ATXQ", 18, :request, seq: "00000004") ++
            [":79:/ITXN/TXN1", ":20:", ":18A:1"] ++
            header_lines("ATHQ", 3, :request, seq: "00000005") ++
            [":20:REF1"] ++
            header_lines("ASMQ", 2, :request, seq: "00000006") ++
            [":79:/ITXN/STR1"] ++
            header_lines("AFTQ", 1, :request, seq: "00000007") ++
            header_lines("ARPN", 2, :request, seq: "00000008") ++
            [
              ":20:RPO1",
              ":31P:20250917",
              ":79:/EISD/20250918",
              ":79:/VRPM/2,50",
              ":79:/FBSB/Y",
              ":79:/CTRM/S",
              ":79:/IPOT/XLON",
              ":79:/IPRT/PRT01",
              ":18A:1",
              ":35B:ISIN GB0010020041",
              ":35A:1000,",
              ":18A:1",
              ":18A:0"
            ] ++
            ztlr(9)
        )

      assert {:ok,
              %File{
                messages: [
                  %ATXD{},
                  %ATSQ{},
                  %ATXQ{},
                  %ATHQ{},
                  %ASMQ{},
                  %AFTQ{},
                  %ARPN{repo_margin: rm}
                ]
              } = parsed} = FtDexParser.parse(req_file, unknown_messages: :error)

      assert rm == Decimal.new("2.50")
      assert {:ok, ^parsed} = FtDexParser.parse_fields(req_file, unknown_messages: :error)

      chunks = for <<c::binary-size(1) <- req_file>>, do: c

      assert Enum.to_list(FtDexParser.parse_stream(chunks, unknown_messages: :error)) ==
               Enum.map([parsed.header | parsed.messages] ++ [parsed.trailer], &{:ok, &1})

      # Response file featuring ATXP (with certificates + investors), ATSP, ASMP, AFTP
      resp_file =
        crlf(
          zhdr(true) ++
            header_lines("ATXP", 18, :response, seq: "00000002", rsq: "00000004") ++
            [
              ":79:/ITXN/TXN1",
              ":79:/CTXT/STD",
              ":79:/CTXS/G",
              ":79:/IPRT/PRT01",
              ":79:/CPTS/Y",
              ":18A:1",
              ":35B:ISIN GB0010020041",
              ":35A:500,",
              ":18A:1",
              ":18A:0",
              ":79:/VCSQ/500,",
              ":18A:1",
              ":35E:CERT1",
              ":35F:",
              ":18A:1",
              ":79:/CIVT/I",
              ":79:/MINV/Alice Smith",
              ":79:/ALN1/1 High St",
              ":18A:1",
              ":18A:0"
            ] ++
            header_lines("ATSP", 3, :response, seq: "00000003", rsq: "00000005") ++
            [
              ":79:/ITXN/TXN1",
              ":79:/CTXS/G",
              ":79:/CPTS/Y",
              ":79:/CCTS/N",
              ":79:/SSCH/20250917120000000000",
              ":79:/CTXT/STD",
              ":79:/FPTU/N"
            ] ++
            header_lines("ASMP", 2, :response, seq: "00000004", rsq: "00000006") ++
            [
              ":79:/ITXN/STR1",
              ":83C:ACC1",
              ":79:/CTXT/STR",
              ":35B:ISIN GB0010020041",
              ":35A:100,",
              ":23:CREDIT"
            ] ++
            header_lines("AFTP", 1, :response, seq: "00000005", rsq: "00000007") ++
            [
              ":79:/NSPB/50",
              ":79:/NSRP/10",
              ":79:/EISD/20250917",
              ":79:/VSAM/0,00",
              ":79:/ITXN/TXN2",
              ":79:/CTXT/DEL",
              ":79:/CSFR/CRED",
              ":79:/FFRX/N"
            ] ++
            ztlr(6)
        )

      assert {:ok,
              %File{
                messages: [
                  %ATXP{
                    stock_deposit_certificates: [
                      %Certificate{
                        certificate_number: "CERT1",
                        registrars_account_folio_number: nil
                      }
                    ],
                    investor_details: [%Investor{name_investor: "Alice Smith"}]
                  },
                  %ATSP{},
                  %ASMP{},
                  %AFTP{}
                ]
              } = parsed_resp} = FtDexParser.parse(resp_file, unknown_messages: :error)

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
