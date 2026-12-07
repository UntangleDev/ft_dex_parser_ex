defmodule FtDexParser.Messages.Ch17Test do
  @moduledoc """
  Parametric and scenario coverage for all 22 Chapter 17 message types (28
  versioned templates) across `CT0003`, `CT0005`, `CT0064`, `CT0079`, and
  `CT0216`.
  """

  use ExUnit.Case, async: true

  alias FtDexParser.{Error, File, Money}

  alias FtDexParser.Messages.{
    AOCP,
    AOCQ,
    ASMP,
    BCBP,
    BCBQ,
    BEBP,
    BEBQ,
    BFGP,
    BFGQ,
    BRBP,
    BRBQ,
    BSBP,
    BSBQ,
    BSCP,
    BSCQ,
    BSRP,
    BSRQ,
    CT0018,
    CT0020,
    DEPP,
    DEPQ,
    DSPP,
    DSPQ,
    KVSP,
    KVSQ
  }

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
        ":79:/UFTQ/0001717",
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

  @ch17_variants [
    # CT0003 – Stock Balances (Ch. 17.2)
    {BSBQ, "BSBQ", 3, :request, :optional, [2, 6]},
    {BSBQ, "BSBQ", 4, :request, :optional, [2, 6]},
    {BSBQ, "BSBQ", 5, :request, :optional, [2, 6]},
    {BSBP, "BSBP", 3, :response, :optional, [2, 6]},
    {BSBP, "BSBP", 4, :response, :optional, [2, 6]},
    {BSBP, "BSBP", 5, :response, :optional, [2, 6]},
    {BEBQ, "BEBQ", 1, :request, :optional, [2]},
    {BEBP, "BEBP", 1, :response, :optional, [2]},
    {BSRQ, "BSRQ", 1, :request, :required, [2]},
    {BSRP, "BSRP", 1, :response, :required, [2]},
    {BCBQ, "BCBQ", 1, :request, :required, [2]},
    {BCBP, "BCBP", 1, :response, :required, [2]},
    {BSCQ, "BSCQ", 1, :request, :required, [2]},
    {BSCP, "BSCP", 1, :response, :required, [2]},
    # CT0005 – Stock Postings (Ch. 17.3)
    {DSPQ, "DSPQ", 1, :request, :required, [3]},
    {DSPQ, "DSPQ", 2, :request, :required, [3]},
    {DSPP, "DSPP", 1, :response, :required, [3]},
    {DSPP, "DSPP", 2, :response, :required, [3]},
    {DEPQ, "DEPQ", 1, :request, :required, [2]},
    {DEPP, "DEPP", 1, :response, :required, [2]},
    {AOCQ, "AOCQ", 1, :request, :required, [2]},
    {AOCP, "AOCP", 1, :response, :required, [2]},
    # CT0064 – Repo Balance (Ch. 17.4)
    {BRBQ, "BRBQ", 1, :request, :required, [2]},
    {BRBP, "BRBP", 1, :response, :required, [2]},
    # CT0079 – Voting Stock Balances (Ch. 17.5)
    {KVSQ, "KVSQ", 1, :request, :required, [2]},
    {KVSP, "KVSP", 1, :response, :required, [2]},
    # CT0216 – Funds Group 1 and 2 Unit Balances (Ch. 17.6)
    {BFGQ, "BFGQ", 1, :request, :optional, [2]},
    {BFGP, "BFGP", 1, :response, :optional, [2]}
  ]

  defp prefix({"79", cw}), do: ":79:/#{cw}/"
  defp prefix({tag, nil}), do: ":#{tag}:"

  defp sample_for_type(:date), do: {"20250917", ~D[2025-09-17], "20250230"}

  defp sample_for_type(:timestamp),
    do: {"20250917093015123456", ~N[2025-09-17 09:30:15.123456], "20250917"}

  defp sample_for_type(:isin), do: {"ISIN GB00B03MLX29", "GB00B03MLX29", "GB00B03MLX29"}

  defp sample_for_type(:signed_quantity),
    do: {"N12345,67", Decimal.new("-12345.67"), "P12345,67"}

  defp sample_for_type(:unsigned_amount),
    do: {"GBP50000,25", %Money{currency: "GBP", amount: Decimal.new("50000.25")}, "GBPN50,00"}

  defp sample_for_type({:decimal, 15}),
    do: {"25000,50", Decimal.new("25000.50"), "25000"}

  defp sample_for_type({:max_an, max}), do: {"AB12", "AB12", String.duplicate("A", max + 1)}
  defp sample_for_type({:max_s, max}), do: {"ACC01", "ACC01", "A" <> String.duplicate(" ", max)}
  defp sample_for_type({:max_n, max}), do: {"42", 42, String.duplicate("9", max + 1)}
  defp sample_for_type({:max_Y, _max}), do: {"CAP-01", "CAP-01", "cap-01"}
  defp sample_for_type({:max_Q, _max}), do: {"REF/2025:1", "REF/2025:1", "/BADREF"}

  defp sample_for_type({:enum, _base, valid_map}) do
    code = valid_map |> Map.keys() |> Enum.sort() |> hd()
    {code, code, "INVALID"}
  end

  defp full_body(template) do
    Enum.map_reduce(template, %{}, fn {key, attr, _pres, type}, acc ->
      {wire, val, _bad} = sample_for_type(type)
      {prefix(key) <> wire, Map.put(acc, attr, val)}
    end)
  end

  defp minimal_body(template) do
    Enum.flat_map_reduce(template, %{}, fn {key, attr, pres, type}, acc ->
      case pres do
        :required ->
          {wire, val, _bad} = sample_for_type(type)
          {[prefix(key) <> wire], Map.put(acc, attr, val)}

        :required_nullable ->
          {[prefix(key)], Map.put(acc, attr, nil)}

        _optional ->
          {[], Map.put(acc, attr, nil)}
      end
    end)
  end

  describe "parametric matrix across all 28 Chapter 17 templates" do
    test "covers every variant with full, minimal, header, presence, nullability, 8S spaces, invalid value, and order checks" do
      assert length(@ch17_variants) == 28

      for {mod, type, ver, dir, part_mode, bad_versions} <- @ch17_variants do
        template = mod.__template__(ver)
        hdr = header_lines(type, ver, dir)
        {full_lines, full_expected} = full_body(template)
        full_bin = crlf(hdr ++ full_lines)

        # 1. Full decode parity: fast path == field path == LF :any mode
        assert {:ok, msg} = FtDexParser.parse_sub_message(full_bin)
        assert msg.__struct__ == mod
        assert {:ok, ^msg} = FtDexParser.parse_sub_message_fields(full_bin)

        lf_bin = String.replace(full_bin, "\r\n", "\n") |> String.trim_trailing("\n")
        assert {:ok, ^msg} = FtDexParser.parse_sub_message(lf_bin, line_endings: :any)

        for {attr, expected_val} <- full_expected do
          assert Map.fetch!(msg, attr) == expected_val,
                 "#{type} v#{ver} attr #{attr} mismatch: got #{inspect(Map.fetch!(msg, attr))}"
        end

        # Full envelope parse parity
        env_bin = crlf(zhdr(dir == :response) ++ hdr ++ full_lines ++ ztlr(3))
        assert {:ok, %File{messages: [^msg]} = file} = FtDexParser.parse(env_bin)
        assert {:ok, ^file} = FtDexParser.parse_fields(env_bin)

        # 2. Minimal decode (required + empty required_nullable; empty body for requests)
        {min_lines, min_expected} = minimal_body(template)
        min_bin = crlf(hdr ++ min_lines)
        assert {:ok, min_msg} = FtDexParser.parse_sub_message(min_bin)
        assert {:ok, ^min_msg} = FtDexParser.parse_sub_message_fields(min_bin)

        for {attr, expected_val} <- min_expected do
          assert Map.fetch!(min_msg, attr) == expected_val
        end

        # 3. Participant ID header rule (:optional vs :required)
        no_part_bin = crlf(header_lines(type, ver, dir, participant: false) ++ min_lines)

        case part_mode do
          :optional ->
            assert {:ok, no_part_msg} = FtDexParser.parse_sub_message(no_part_bin)
            assert no_part_msg.header.function_participant_id == nil
            assert no_part_msg.header.data_participant_id == nil
            assert {:ok, ^no_part_msg} = FtDexParser.parse_sub_message_fields(no_part_bin)

          :required ->
            assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/HDPI/"}} =
                     FtDexParser.parse_sub_message(no_part_bin)
        end

        # Unpaired HFPI without HDPI is always rejected
        unpaired_bin =
          crlf(
            header_lines(type, ver, dir, participant: false) ++ [":79:/HFPI/PRT01"] ++ min_lines
          )

        assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/HDPI/"}} =
                 FtDexParser.parse_sub_message(unpaired_bin)

        # 4. Wrong direction (:79:/HRSQ/) rejected
        wrong_dir = if dir == :request, do: :response, else: :request
        wrong_dir_bin = crlf(header_lines(type, ver, wrong_dir) ++ min_lines)

        expected_dir_err =
          if dir == :request,
            do: :unexpected_item_response_number,
            else: :missing_item_response_number

        assert {:error, %Error{reason: ^expected_dir_err}} =
                 FtDexParser.parse_sub_message(wrong_dir_bin)

        # 5. Unsupported version rejected
        for bad_ver <- bad_versions do
          bad_ver_bin = crlf(header_lines(type, bad_ver, dir) ++ min_lines)

          assert {:error, %Error{reason: :unsupported_version}} =
                   FtDexParser.parse_sub_message(bad_ver_bin)
        end

        # 6. Per-field omission, nullability, 8S all-spaces preservation, and invalid wire value
        template
        |> Enum.with_index()
        |> Enum.each(fn {{key, attr, pres, type_spec}, idx} ->
          pfx = prefix(key)
          {_good_w, _good_v, bad_w} = sample_for_type(type_spec)

          # Omitting field
          without_field = List.delete_at(full_lines, idx)
          without_bin = crlf(hdr ++ without_field)

          if pres in [:required, :required_nullable] do
            assert {:error, %Error{reason: :missing_mandatory_field}} =
                     FtDexParser.parse_sub_message(without_bin),
                   "#{type} v#{ver} should reject omitting #{pfx}"
          else
            assert {:ok, omitted_msg} = FtDexParser.parse_sub_message(without_bin)
            assert Map.fetch!(omitted_msg, attr) == nil
            assert {:ok, ^omitted_msg} = FtDexParser.parse_sub_message_fields(without_bin)
          end

          # Empty tag value
          empty_field = List.replace_at(full_lines, idx, pfx)
          empty_bin = crlf(hdr ++ empty_field)

          if pres in [:required_nullable, :optional_nullable] do
            assert {:ok, null_msg} = FtDexParser.parse_sub_message(empty_bin)
            assert Map.fetch!(null_msg, attr) == nil
            assert {:ok, ^null_msg} = FtDexParser.parse_sub_message_fields(empty_bin)
          else
            assert {:error, %Error{reason: :empty_field_value}} =
                     FtDexParser.parse_sub_message(empty_bin),
                   "#{type} v#{ver} should reject empty #{pfx}"
          end

          # All-space 8S preservation (undesignated account)
          if type_spec == {:max_s, 8} do
            spaces = "        "
            sp_bin = crlf(hdr ++ List.replace_at(full_lines, idx, pfx <> spaces))
            assert {:ok, sp_msg} = FtDexParser.parse_sub_message(sp_bin)
            assert Map.fetch!(sp_msg, attr) == spaces
            assert {:ok, ^sp_msg} = FtDexParser.parse_sub_message_fields(sp_bin)
          end

          # Invalid field value
          bad_bin = crlf(hdr ++ List.replace_at(full_lines, idx, pfx <> bad_w))

          assert {:error, %Error{reason: :invalid_field_value}} =
                   FtDexParser.parse_sub_message(bad_bin),
                 "#{type} v#{ver} should reject invalid #{pfx}#{bad_w}"
        end)

        # 7. Duplicate field rejected
        dup_bin = crlf(hdr ++ [hd(full_lines) | full_lines])
        assert {:error, %Error{reason: :duplicate_field}} = FtDexParser.parse_sub_message(dup_bin)

        # 8. Out-of-order fields rejected (when at least 2 fields)
        if length(full_lines) >= 2 do
          [{_, _, first_pres, _} | _] = template
          [first, second | rest] = full_lines
          swapped_bin = crlf(hdr ++ [second, first | rest])

          expected_swap_reason =
            if first_pres in [:required, :required_nullable],
              do: :missing_mandatory_field,
              else: :out_of_order_field

          assert {:error, %Error{reason: ^expected_swap_reason}} =
                   FtDexParser.parse_sub_message(swapped_bin)
        end

        # 9. Unexpected trailing field rejected
        extra_bin = crlf(hdr ++ full_lines ++ [":79:/UZZZ/EXTRA"])

        assert {:error, %Error{reason: :unexpected_field}} =
                 FtDexParser.parse_sub_message(extra_bin)
      end
    end
  end

  describe "CT0003 version deltas and rules" do
    test "BSBP v3 rejects v4/v5 repo fields, v4 accepts VRTO/VRTI and rejects VUCB, v5 accepts all" do
      base_before = [
        ":67A:20250917",
        ":79:/IPRT/MEM01",
        ":83C:        ",
        ":35B:ISIN GB00B03MLX29",
        ":79:/CBLT/A",
        ":60B:100000,",
        ":79:/VRPB/5000,"
      ]

      # v3 rejects VRTO, VRTI, VUCB
      for line <- [":79:/VRTO/1000,", ":79:/VRTI/2000,", ":79:/VUCB/98000,"] do
        bin = crlf(header_lines("BSBP", 3, :response) ++ base_before ++ [line])
        assert {:error, %Error{reason: :unexpected_field}} = FtDexParser.parse_sub_message(bin)
      end

      # v4 accepts VRTO and VRTI (including negative Type 3) and rejects VUCB
      v4_bin =
        crlf(
          header_lines("BSBP", 4, :response, participant: false) ++
            base_before ++ [":79:/VRTO/1250,5", ":79:/VRTI/N250,25"]
        )

      assert {:ok, %BSBP{} = v4} = FtDexParser.parse_sub_message(v4_bin)
      assert v4.account_id == "        "
      assert v4.repo_balance_scr == Decimal.new("5000")
      assert v4.repo_balance_collateral_out == Decimal.new("1250.5")
      assert v4.repo_balance_collateral_in == Decimal.new("-250.25")
      assert v4.unencumbered_balance == nil

      v4_bad = crlf(header_lines("BSBP", 4, :response) ++ base_before ++ [":79:/VUCB/98000,"])
      assert {:error, %Error{reason: :unexpected_field}} = FtDexParser.parse_sub_message(v4_bad)

      # v5 accepts all three
      v5_bin =
        crlf(
          header_lines("BSBP", 5, :response) ++
            base_before ++
            [":79:/VRTO/1250,5", ":79:/VRTI/250,25", ":79:/VUCB/106000,25"]
        )

      assert {:ok, %BSBP{unencumbered_balance: ucb}} = FtDexParser.parse_sub_message(v5_bin)
      assert ucb == Decimal.new("106000.25")
    end

    test "BSCP rejects :79:/IPRT/ (not permitted in CT0003 BSCP column)" do
      bin =
        crlf(
          header_lines("BSCP", 1, :response) ++
            [
              ":67A:20250917",
              ":79:/IPRT/MEM01",
              ":83C:ACC01",
              ":35B:ISIN GB00B03MLX29",
              ":79:/CBLT/A",
              ":60B:100,"
            ]
        )

      assert {:error, %Error{reason: :unexpected_field, field: ":79:/IPRT/"}} =
               FtDexParser.parse_sub_message(bin)
    end

    test "BCBP cap_name enforces CREST 8Y uppercase charset" do
      mk = fn cap ->
        crlf(
          header_lines("BCBP", 1, :response) ++
            [
              ":79:/IPRT/MEM01",
              ":83C:",
              ":35B:ISIN GB00B03MLX29",
              ":60B:7500,",
              ":79:/IBNK/BNK01",
              ":79:/UCAP/#{cap}"
            ]
        )
      end

      assert {:ok, %BCBP{cap_name: "GBP/CAP1", account_id: nil}} =
               FtDexParser.parse_sub_message(mk.("GBP/CAP1"))

      for bad <- ["lower", "CAP[1]", "CAP\"1", "CAP~1", "TOO_LONG9"] do
        assert {:error, %Error{reason: :invalid_field_value, field: ":79:/UCAP/"}} =
                 FtDexParser.parse_sub_message(mk.(bad))
      end
    end
  end

  describe "CT0005 stock postings rules and version deltas" do
    test "DSPP v1 rejects :79:/CTXT/, v2 requires it, and both allow zero netted quantity" do
      core = [
        ":79:/SVAL/20250917160000000001",
        ":79:/IPRT/MEM01",
        ":83C:ACC01",
        ":35B:ISIN GB00B03MLX29",
        ":79:/ITXN/TXN0000000000001",
        ":23:CREDIT",
        ":35A:0,",
        ":79:/CBLT/E",
        ":79:/IEWG/",
        ":79:/UEWA/ESCROW01"
      ]

      v1_bin = crlf(header_lines("DSPP", 1, :response) ++ core)
      assert {:ok, %DSPP{} = v1} = FtDexParser.parse_sub_message(v1_bin)
      assert v1.quantity == Decimal.new("0")
      assert v1.escrow_agent_id == nil
      assert v1.escrow_account_id == "ESCROW01"
      assert v1.transaction_type == nil

      # v1 rejects :79:/CTXT/
      v1_bad = crlf(header_lines("DSPP", 1, :response) ++ core ++ [":79:/CTXT/DEL"])

      assert {:error, %Error{reason: :unexpected_field, field: ":79:/CTXT/"}} =
               FtDexParser.parse_sub_message(v1_bad)

      # v2 requires :79:/CTXT/
      v2_missing = crlf(header_lines("DSPP", 2, :response) ++ core)

      assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/CTXT/"}} =
               FtDexParser.parse_sub_message(v2_missing)

      # v2 accepts zero quantity with fractional scale ("0,00") and :79:/CTXT/
      v2_core = List.replace_at(core, 6, ":35A:0,00")
      v2_bin = crlf(header_lines("DSPP", 2, :response) ++ v2_core ++ [":79:/CTXT/DEL"])
      assert {:ok, %DSPP{} = v2} = FtDexParser.parse_sub_message(v2_bin)
      assert v2.quantity == Decimal.new("0.00")
      assert v2.transaction_type == "DEL"

      # Reversing :79:/UEWA/ before :79:/IEWG/ fails out-of-order in CT0005
      reversed =
        core
        |> List.replace_at(8, ":79:/UEWA/ESCROW01")
        |> List.replace_at(9, ":79:/IEWG/AGNT1")

      assert {:error, %Error{reason: :out_of_order_field}} =
               FtDexParser.parse_sub_message(crlf(header_lines("DSPP", 1, :response) ++ reversed))

      # Empty :79:/UEWA/ is rejected on DSPP (marked O, unlike O/P on CT0003)
      empty_uewa = List.replace_at(core, 9, ":79:/UEWA/")

      assert {:error, %Error{reason: :empty_field_value, field: ":79:/UEWA/"}} =
               FtDexParser.parse_sub_message(
                 crlf(header_lines("DSPP", 1, :response) ++ empty_uewa)
               )
    end
  end

  describe "CT0064 and CT0216 domain specifics" do
    test "BRBP decodes :79:/VRPB/ signed quantity and :79:/VCRV/ Type 2 Money" do
      bin =
        crlf(
          header_lines("BRBP", 1, :response) ++
            [
              ":79:/IMBI/MEM01",
              ":35B:ISIN GB00B03MLX29",
              ":79:/IBRM/BOE01",
              ":79:/VRPB/N500,25",
              ":79:/VCRV/GBP1250000,00"
            ]
        )

      assert {:ok, %BRBP{} = msg} = FtDexParser.parse_sub_message(bin)
      assert msg.member_id == "MEM01"
      assert msg.boe_repo_member_id == "BOE01"
      assert msg.repo_balance == Decimal.new("-500.25")
      assert msg.central_repo_value == %Money{currency: "GBP", amount: Decimal.new("1250000.00")}
      assert {:ok, ^msg} = FtDexParser.parse_sub_message_fields(bin)
    end

    test "BFGP allows omitting unknown G1/G2 breakdown while keeping total and breakdown date" do
      bin =
        crlf(
          header_lines("BFGP", 1, :response, participant: false) ++
            [
              ":67A:20250917",
              ":79:/IPRT/MEM01",
              ":83C:FUND1",
              ":35B:ISIN GB00B03MLX29",
              ":79:/V12T/15000,1234",
              ":79:/EGBD/20250916"
            ]
        )

      assert {:ok, %BFGP{} = msg} = FtDexParser.parse_sub_message(bin)
      assert msg.header.data_participant_id == nil
      assert msg.group_1_group_2_balance_total == Decimal.new("15000.1234")
      assert msg.group_1_balance == nil
      assert msg.group_2_balance == nil
      assert msg.group_balances_date == ~D[2025-09-16]
    end
  end

  describe "delegated enum helpers" do
    test "expose shared balance_types, debit_or_credit_values, and transaction_types" do
      for mod <- [BSBP, BSCQ, BSCP, DSPP] do
        assert mod.balance_types() == CT0020.balance_types()
      end

      for mod <- [DSPP, DEPP, AOCP] do
        assert mod.debit_or_credit_values() == ASMP.debit_or_credit_values()
      end

      for mod <- [DSPP, AOCP] do
        assert mod.transaction_types() == CT0018.transaction_types()
      end
    end
  end

  describe "1-byte streaming parity across all Chapter 17 templates" do
    test "streams multi-message request and response files identically to parse/1" do
      req_variants = Enum.filter(@ch17_variants, fn {_, _, _, dir, _, _} -> dir == :request end)
      resp_variants = Enum.filter(@ch17_variants, fn {_, _, _, dir, _, _} -> dir == :response end)

      for {response?, variants} <- [{false, req_variants}, {true, resp_variants}] do
        msg_lines =
          variants
          |> Enum.with_index(2)
          |> Enum.flat_map(fn {{mod, type, ver, dir, part_mode, _}, idx} ->
            seq = idx |> Integer.to_string() |> String.pad_leading(8, "0")
            part? = part_mode == :required or rem(idx, 2) == 0
            {body, _} = full_body(mod.__template__(ver))
            header_lines(type, ver, dir, seq: seq, rsq: seq, participant: part?) ++ body
          end)

        total = length(variants) + 2
        raw = crlf(zhdr(response?) ++ msg_lines ++ ztlr(total))

        assert {:ok, %File{header: h, messages: msgs, trailer: t} = file} =
                 FtDexParser.parse(raw)

        assert {:ok, ^file} = FtDexParser.parse_fields(raw)
        assert length(msgs) == length(variants)

        byte_chunks = for <<b::binary-size(1) <- raw>>, do: b
        streamed = byte_chunks |> FtDexParser.parse_stream() |> Enum.to_list()
        expected = Enum.map([h | msgs] ++ [t], &{:ok, &1})
        assert streamed == expected
      end
    end
  end
end
