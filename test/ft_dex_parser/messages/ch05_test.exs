defmodule FtDexParser.Messages.Ch05Test do
  @moduledoc """
  Parametric and scenario coverage for all 21 Chapter 5 (Securities) message
  types (23 versioned templates) across `CT0001`, `CT0049`, `CT0050`, `CT0051`,
  `CT0063`, `CT0088`, and `CT0200`.
  """

  use ExUnit.Case, async: true

  alias FtDexParser.{Error, File, Money}

  alias FtDexParser.Messages.{
    CT0001,
    CT0200,
    FCPP,
    FCPQ,
    FIIP,
    FIIQ,
    FMIA,
    FMID,
    FMIN,
    FMIP,
    FMIQ,
    FSDP,
    FSDQ,
    FSEP,
    FSEQ,
    FSFP,
    FSFQ,
    FSPP,
    FSPQ,
    FSRP,
    FXRP,
    FXRQ,
    FXSP,
    FXSQ
  }

  alias FtDexParser.Messages.CT0200.CouponPayment

  defp crlf(lines), do: Enum.join(lines, "\r\n") <> "\r\n"

  defp header_lines(type, version, direction, opts \\ []) do
    seq = Keyword.get(opts, :seq, "00000002")
    rsq = Keyword.get(opts, :rsq, "00000002")
    part? = Keyword.get(opts, :participant, false)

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

    [":79:/HSMT/ZHDR", ":79:/HVRN/001", ":79:/HMDE/L", ":79:/HSEQ/00000001"] ++
      split ++ [":79:/UFTQ/0000505", ":79:/IUSE/BARCGB22XXX", ":79:/UOPR/OP01"]
  end

  defp ztlr(count) do
    p = count |> Integer.to_string() |> String.pad_leading(8, "0")
    [":79:/HSMT/ZTLR", ":79:/HVRN/001", ":79:/HMDE/L", ":79:/HSEQ/#{p}", ":79:/NFTC/#{p}"]
  end

  @variants [
    {FSEQ, "FSEQ", 4, :request, :forbidden, [3, 6]},
    {FSEQ, "FSEQ", 5, :request, :forbidden, [3, 6]},
    {FSEP, "FSEP", 4, :response, :forbidden, [3, 6]},
    {FSEP, "FSEP", 5, :response, :optional, [3, 6]},
    {FSPQ, "FSPQ", 3, :request, :forbidden, [2, 4]},
    {FSPP, "FSPP", 3, :response, :forbidden, [2, 4]},
    {FSFQ, "FSFQ", 14, :request, :optional, [13, 15]},
    {FSFP, "FSFP", 14, :response, :optional, [13, 15]},
    {FXSQ, "FXSQ", 2, :request, :forbidden, [1, 3]},
    {FXSP, "FXSP", 2, :response, :forbidden, [1, 3]},
    {FSDQ, "FSDQ", 2, :request, :forbidden, [1, 3]},
    {FSDP, "FSDP", 2, :response, :forbidden, [1, 3]},
    {FXRQ, "FXRQ", 2, :request, :required, [1, 3]},
    {FXRP, "FXRP", 2, :response, :required, [1, 3]},
    {FCPQ, "FCPQ", 1, :request, :forbidden, [2]},
    {FCPP, "FCPP", 1, :response, :forbidden, [2]},
    {FIIQ, "FIIQ", 1, :request, :forbidden, [2]},
    {FIIP, "FIIP", 1, :response, :forbidden, [2]},
    {FMIN, "FMIN", 3, :request, :required, [2, 4]},
    {FMIA, "FMIA", 3, :request, :required, [2, 4]},
    {FMID, "FMID", 1, :request, :required, [2]},
    {FMIQ, "FMIQ", 3, :request, :required, [2, 4]},
    {FMIP, "FMIP", 3, :response, :required, [2, 4]}
  ]

  defp prefix({"79", cw}), do: ":79:/#{cw}/"
  defp prefix({tag, nil}), do: ":#{tag}:"

  defp sample_for_type(:flag), do: {"Y", true, "X"}
  defp sample_for_type(:date), do: {"20250917", ~D[2025-09-17], "20250230"}

  defp sample_for_type(:timestamp),
    do: {"20250917093015123456", ~N[2025-09-17 09:30:15.123456], "20250917"}

  defp sample_for_type(:isin), do: {"ISIN GB00B03MLX29", "GB00B03MLX29", "GB00B03MLX29"}

  defp sample_for_type(:unsigned_amount),
    do: {"GBP125,50", %Money{currency: "GBP", amount: Decimal.new("125.50")}, "GBPN10,00"}

  defp sample_for_type(:signed_amount),
    do: {"GBPN12,345", %Money{currency: "GBP", amount: Decimal.new("-12.345")}, "GB12,34"}

  defp sample_for_type(:signed_quantity),
    do: {"N500,25", Decimal.new("-500.25"), "P500,25"}

  defp sample_for_type({:decimal, _}), do: {"100,50", Decimal.new("100.50"), "100"}
  defp sample_for_type({:max_n, max}), do: {"4", 4, String.duplicate("9", max + 1)}

  defp sample_for_type({:fixed_a, len}),
    do: {String.duplicate("G", len), String.duplicate("G", len), String.duplicate("G", len + 1)}

  defp sample_for_type({:max_a, max}), do: {"AB", "AB", String.duplicate("A", max + 1)}

  defp sample_for_type({:fixed_an, len}),
    do: {String.duplicate("A", len), String.duplicate("A", len), "a"}

  defp sample_for_type({:max_an, max}), do: {"AB1", "AB1", String.duplicate("A", max + 1)}
  defp sample_for_type({:max_s, max}), do: {"ACC1", "ACC1", "A" <> String.duplicate(" ", max)}
  defp sample_for_type({:max_x, max}), do: {"Desc 1a", "Desc 1a", String.duplicate("X", max + 1)}
  defp sample_for_type({:max_X, _max}), do: {"ORD 25P", "ORD 25P", "lower"}

  defp sample_for_type({:max_w, max}),
    do: {"Issuer/Name 1", "Issuer/Name 1", String.duplicate("W", max + 1)}

  defp sample_for_type({:enum, _base, valid_map}) do
    code = valid_map |> Map.keys() |> Enum.sort() |> hd()
    {code, code, "ZZZZZ"}
  end

  defp full_body(template) do
    Enum.flat_map_reduce(template, %{}, fn
      {:block, attr, _min, item_tpl}, acc ->
        {item_lines, item_map} =
          Enum.map_reduce(item_tpl, %{}, fn {k, a, _p, t}, m ->
            {w, v, _} = sample_for_type(t)
            {prefix(k) <> w, Map.put(m, a, v)}
          end)

        {:struct, smod} = Map.fetch!(CT0200.block_configs(), attr)
        {item_lines ++ [":18A:1"], Map.put(acc, attr, [struct!(smod, item_map)])}

      {key, attr, _pres, type}, acc ->
        {w, v, _} = sample_for_type(type)
        {[prefix(key) <> w], Map.put(acc, attr, v)}
    end)
  end

  defp minimal_body(template) do
    Enum.flat_map_reduce(template, %{}, fn
      {:block, attr, 0, _item_tpl}, acc ->
        {[":18A:0"], Map.put(acc, attr, [])}

      {key, attr, :required, type}, acc ->
        {w, v, _} = sample_for_type(type)
        {[prefix(key) <> w], Map.put(acc, attr, v)}

      {key, attr, :required_nullable, _type}, acc ->
        {[prefix(key)], Map.put(acc, attr, nil)}

      {_key, attr, _opt, _type}, acc ->
        {[], Map.put(acc, attr, nil)}
    end)
  end

  describe "parametric matrix across all 23 Chapter 5 templates" do
    test "validates full, minimal, header rules, per-field omission/nullability/invalid values, duplicates, and unexpected tags" do
      assert length(@variants) == 23

      for {mod, type, ver, dir, part_mode, bad_vers} <- @variants do
        tpl = mod.__template__(ver)
        default_part? = part_mode == :required
        hdr = header_lines(type, ver, dir, participant: default_part?)
        {full_lines, full_exp} = full_body(tpl)
        full_bin = crlf(hdr ++ full_lines)

        assert {:ok, msg} = FtDexParser.parse_sub_message(full_bin)
        assert msg.__struct__ == mod
        assert {:ok, ^msg} = FtDexParser.parse_sub_message_fields(full_bin)

        lf_bin = String.replace(full_bin, "\r\n", "\n") |> String.trim_trailing("\n")
        assert {:ok, ^msg} = FtDexParser.parse_sub_message(lf_bin, line_endings: :any)

        for {attr, expected} <- full_exp do
          assert Map.fetch!(msg, attr) == expected,
                 "#{type} v#{ver} #{attr}: expected #{inspect(expected)}, got #{inspect(Map.fetch!(msg, attr))}"
        end

        {min_lines, min_exp} = minimal_body(tpl)
        min_bin = crlf(hdr ++ min_lines)
        assert {:ok, min_msg} = FtDexParser.parse_sub_message(min_bin)
        assert {:ok, ^min_msg} = FtDexParser.parse_sub_message_fields(min_bin)

        for {attr, expected} <- min_exp do
          assert Map.fetch!(min_msg, attr) == expected
        end

        # Participant ID header rule (:required / :optional / :forbidden)
        with_part = crlf(header_lines(type, ver, dir, participant: true) ++ min_lines)
        without_part = crlf(header_lines(type, ver, dir, participant: false) ++ min_lines)

        case part_mode do
          :required ->
            assert {:ok, _} = FtDexParser.parse_sub_message(with_part)

            assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/HDPI/"}} =
                     FtDexParser.parse_sub_message(without_part)

          :forbidden ->
            assert {:ok, _} = FtDexParser.parse_sub_message(without_part)

            assert {:error, %Error{reason: :unexpected_field, field: ":79:/HDPI/"}} =
                     FtDexParser.parse_sub_message(with_part)

          :optional ->
            assert {:ok, m1} = FtDexParser.parse_sub_message(with_part)
            assert {:ok, ^m1} = FtDexParser.parse_sub_message_fields(with_part)
            assert {:ok, m2} = FtDexParser.parse_sub_message(without_part)
            assert {:ok, ^m2} = FtDexParser.parse_sub_message_fields(without_part)
        end

        # Wrong direction
        wrong_dir = if dir == :request, do: :response, else: :request

        assert {:error, %Error{}} =
                 FtDexParser.parse_sub_message(
                   crlf(
                     header_lines(type, ver, wrong_dir, participant: default_part?) ++ min_lines
                   )
                 )

        # Unsupported versions
        for bv <- bad_vers do
          assert {:error, %Error{reason: :unsupported_version}} =
                   FtDexParser.parse_sub_message(
                     crlf(header_lines(type, bv, dir, participant: default_part?) ++ min_lines)
                   )
        end

        # Top-level scalar field checks
        tpl
        |> Enum.reduce(0, fn
          {:block, _attr, _min, item_tpl}, offset ->
            # Omitting :18A: fails
            bc_idx = offset + length(item_tpl)
            no_bc = crlf(hdr ++ List.delete_at(full_lines, bc_idx))

            assert {:error, %Error{reason: :missing_mandatory_field}} =
                     FtDexParser.parse_sub_message(no_bc)

            # Wrong :18A: fails
            bad_bc = crlf(hdr ++ List.replace_at(full_lines, bc_idx, ":18A:2"))

            assert {:error, %Error{reason: :block_count_mismatch}} =
                     FtDexParser.parse_sub_message(bad_bc)

            bc_idx + 1

          {key, attr, pres, type_spec}, idx ->
            pfx = prefix(key)
            {_gw, _gv, bad_w} = sample_for_type(type_spec)

            without = crlf(hdr ++ List.delete_at(full_lines, idx))

            if pres in [:required, :required_nullable] do
              assert {:error, %Error{}} = FtDexParser.parse_sub_message(without),
                     "#{type} v#{ver} should reject omitting #{pfx}"
            else
              assert {:ok, om} = FtDexParser.parse_sub_message(without)
              assert Map.fetch!(om, attr) == nil
              assert {:ok, ^om} = FtDexParser.parse_sub_message_fields(without)
            end

            empty = crlf(hdr ++ List.replace_at(full_lines, idx, pfx))

            if pres in [:required_nullable, :optional_nullable] do
              assert {:ok, nm} = FtDexParser.parse_sub_message(empty)
              assert Map.fetch!(nm, attr) == nil
              assert {:ok, ^nm} = FtDexParser.parse_sub_message_fields(empty)
            else
              assert {:error, %Error{reason: :empty_field_value}} =
                       FtDexParser.parse_sub_message(empty)
            end

            if type_spec == {:max_s, 8} do
              sp = "        "
              sp_bin = crlf(hdr ++ List.replace_at(full_lines, idx, pfx <> sp))
              assert {:ok, sm} = FtDexParser.parse_sub_message(sp_bin)
              assert Map.fetch!(sm, attr) == sp
            end

            bad_bin = crlf(hdr ++ List.replace_at(full_lines, idx, pfx <> bad_w))

            assert {:error, %Error{reason: :invalid_field_value}} =
                     FtDexParser.parse_sub_message(bad_bin),
                   "#{type} v#{ver} should reject invalid #{pfx}#{bad_w}"

            idx + 1
        end)

        # Duplicate first line & unexpected trailing field
        assert {:error, %Error{reason: :duplicate_field}} =
                 FtDexParser.parse_sub_message(crlf(hdr ++ [hd(full_lines) | full_lines]))

        assert {:error, %Error{reason: :unexpected_field}} =
                 FtDexParser.parse_sub_message(crlf(hdr ++ full_lines ++ [":79:/UZZZ/EXTRA"]))
      end
    end
  end

  describe "CT0001 version deltas, :35B: security description, and code tables" do
    test "FSEP v4 forbids :79:/COSD/ and :79:/HDPI/, while v5 accepts both and 140-char :35B: security_description" do
      desc_140 = String.duplicate("BARCLAYS ORD 25P -- ", 7)
      assert byte_size(desc_140) == 140

      body = [
        ":35B:ISIN GB0031348658",
        ":79:/DSEA/BARCLAYS ORD 25P",
        ":35B:#{desc_140}",
        ":79:/FNDR/N",
        ":79:/ESSD/19960715",
        ":79:/FSTA/Y",
        ":79:/FDVA/Y",
        ":79:/FRUR/Y",
        ":79:/CSCI/F10",
        ":79:/CSCS/E",
        ":79:/FSSE/N",
        ":79:/NBDP/0"
      ]

      v4_ok = crlf(header_lines("FSEP", 4, :response, participant: false) ++ body)

      assert {:ok, %FSEP{isin: "GB0031348658", security_description: ^desc_140}} =
               FtDexParser.parse_sub_message(v4_ok)

      v4_cosd =
        crlf(header_lines("FSEP", 4, :response, participant: false) ++ body ++ [":79:/COSD/C"])

      assert {:error, %Error{reason: :unexpected_field, field: ":79:/COSD/"}} =
               FtDexParser.parse_sub_message(v4_cosd)

      v5_ok =
        crlf(header_lines("FSEP", 5, :response, participant: true) ++ body ++ [":79:/COSD/R"])

      assert {:ok,
              %FSEP{other_security_disable_detail: "R", header: %{data_participant_id: "PRT01"}}} =
               FtDexParser.parse_sub_message(v5_ok)

      too_long = List.replace_at(body, 2, ":35B:#{desc_140}X")

      assert {:error, %Error{reason: :invalid_field_value, field: ":35B:"}} =
               FtDexParser.parse_sub_message(crlf(header_lines("FSEP", 5, :response) ++ too_long))
    end

    test "all 15 Chapter 5 closed enum tables have expected sizes and delegate security_statuses" do
      assert CT0001.security_statuses() == FSRP.security_statuses()
      assert map_size(CT0001.security_categories()) == 32
      assert map_size(CT0001.strip_indicators()) == 3
      assert map_size(CT0001.dividend_rate_types()) == 5
      assert map_size(CT0001.principal_interest_indicators()) == 2
      assert map_size(CT0001.security_types()) == 4
      assert map_size(CT0001.units_or_nominal_values()) == 2
      assert map_size(CT0001.payment_frequencies()) == 6
      assert map_size(CT0001.instrument_types()) == 6
      assert map_size(CT0001.day_count_bases()) == 3
      assert map_size(CT0001.other_security_disable_details()) == 4
      assert map_size(CT0001.restriction_types()) == 2
      assert map_size(CT0001.issuer_lei_statuses()) == 4
      assert map_size(CT0001.csdr_security_types()) == 9
      assert map_size(CT0001.cross_border_protocols()) == 5

      for code <- Map.keys(CT0001.security_categories()) do
        bin = crlf(header_lines("FSEQ", 5, :request) ++ [":79:/CSCI/#{code}"])
        assert {:ok, %FSEQ{security_category_id: ^code}} = FtDexParser.parse_sub_message(bin)
      end
    end
  end

  describe "CT0200 all-optional coupon_payments repeating block" do
    test "parses zero and multiple coupon occurrences with omitted leading optional fields" do
      base = [
        ":79:/UMMR/MMI2025001",
        ":79:/IPIS/ISSUER01",
        ":79:/IISA/IPA01",
        ":79:/IPAI/IPA02",
        ":79:/CINT/CD",
        ":79:/VNAI/GBP1000000,00",
        ":79:/VMTA/100000,",
        ":79:/VUOT/1000,",
        ":79:/ECLD/20260317",
        ":79:/FEAR/N",
        ":79:/CDCC/A005",
        ":79:/CDRT/A",
        ":79:/CPFQ/Q",
        ":79:/CCOL/GB"
      ]

      coupons = [
        ":31C:20251217",
        ":79:/VSIR/4,50",
        ":79:/EAPD/20260318",
        ":79:/VSIR/4,50",
        ":18A:2"
      ]

      bin = crlf(header_lines("FMIN", 3, :request, participant: true) ++ base ++ coupons)
      assert {:ok, %FMIN{coupon_payments: [c1, c2]} = msg} = FtDexParser.parse_sub_message(bin)
      assert {:ok, ^msg} = FtDexParser.parse_sub_message_fields(bin)

      assert c1 == %CouponPayment{
               payment_date: ~D[2025-12-17],
               dividend_rate: Decimal.new("4.50")
             }

      assert c2 == %CouponPayment{
               actual_payment_date: ~D[2026-03-18],
               dividend_rate: Decimal.new("4.50")
             }

      # Zero-progress termination on unexpected tag inside all-optional block
      bad_bin =
        crlf(header_lines("FMIN", 3, :request, participant: true) ++ base ++ [":79:/UZZZ/X"])

      assert {:error, %Error{reason: :unexpected_field}} = FtDexParser.parse_sub_message(bad_bin)
    end
  end

  describe "1-byte streaming parity across Chapter 5" do
    test "streams multi-message request and response files identically to parse/1" do
      reqs = Enum.filter(@variants, fn {_, _, _, d, _, _} -> d == :request end)
      resps = Enum.filter(@variants, fn {_, _, _, d, _, _} -> d == :response end)

      for {response?, variants} <- [{false, reqs}, {true, resps}] do
        lines =
          variants
          |> Enum.with_index(2)
          |> Enum.flat_map(fn {{mod, type, ver, dir, pm, _}, idx} ->
            seq = idx |> Integer.to_string() |> String.pad_leading(8, "0")
            part? = pm == :required or (pm == :optional and rem(idx, 2) == 0)
            {body, _} = full_body(mod.__template__(ver))
            header_lines(type, ver, dir, seq: seq, rsq: seq, participant: part?) ++ body
          end)

        raw = crlf(zhdr(response?) ++ lines ++ ztlr(length(variants) + 2))
        assert {:ok, %File{header: h, messages: msgs, trailer: t} = file} = FtDexParser.parse(raw)
        assert {:ok, ^file} = FtDexParser.parse_fields(raw)
        chunks = for <<b::binary-size(1) <- raw>>, do: b

        assert Enum.to_list(FtDexParser.parse_stream(chunks)) ==
                 Enum.map([h | msgs] ++ [t], &{:ok, &1})
      end
    end
  end
end
