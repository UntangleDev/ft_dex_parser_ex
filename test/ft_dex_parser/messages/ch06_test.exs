defmodule FtDexParser.Messages.Ch06Test do
  @moduledoc """
  Parametric and scenario coverage for all 22 Chapter 6 (Participants) message
  types (25 versioned templates) across `CT0007`, `CT0054`, `CT0055`, `CT0071`,
  `CT0074`, and `CT0201`.
  """

  use ExUnit.Case, async: true

  alias FtDexParser.{Error, File}

  alias FtDexParser.Messages.{
    CT0001,
    CT0007,
    CT0018,
    CT0020,
    GCCP,
    GCCQ,
    GIEP,
    GIEQ,
    GIRP,
    GIRQ,
    GPAA,
    GPAD,
    GPAN,
    GPAP,
    GPAQ,
    GPRP,
    GPRQ,
    GPTP,
    GPTQ,
    GPVQ,
    GTPP,
    GTPQ,
    GTSP,
    GTSQ,
    QSPP,
    QSPQ
  }

  alias FtDexParser.Messages.CT0007.InvestorName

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
      split ++ [":79:/UFTQ/0000606", ":79:/IUSE/BARCGB22XXX", ":79:/UOPR/OP01"]
  end

  defp ztlr(count) do
    p = count |> Integer.to_string() |> String.pad_leading(8, "0")
    [":79:/HSMT/ZTLR", ":79:/HVRN/001", ":79:/HMDE/L", ":79:/HSEQ/#{p}", ":79:/NFTC/#{p}"]
  end

  @variants [
    {GPAN, "GPAN", 6, :request, :forbidden, [5, 7]},
    {GPAD, "GPAD", 1, :request, :forbidden, [2]},
    {GPAQ, "GPAQ", 12, :request, :forbidden, [11, 13]},
    {GPAP, "GPAP", 12, :response, :optional, [11, 13]},
    {GPTQ, "GPTQ", 2, :request, :forbidden, [1, 3]},
    {GPTP, "GPTP", 2, :response, :forbidden, [1, 3]},
    {GPVQ, "GPVQ", 12, :request, :required, [11, 13]},
    {GPRQ, "GPRQ", 2, :request, :forbidden, [1, 3]},
    {GPRP, "GPRP", 2, :response, :forbidden, [1, 3]},
    {GPAA, "GPAA", 2, :request, :forbidden, [1, 4]},
    {GPAA, "GPAA", 3, :request, :forbidden, [1, 4]},
    {GTSQ, "GTSQ", 1, :request, :required, [2]},
    {GTSP, "GTSP", 1, :response, :required, [2]},
    {GCCQ, "GCCQ", 1, :request, :required, [3]},
    {GCCQ, "GCCQ", 2, :request, :required, [3]},
    {GCCP, "GCCP", 1, :response, :required, [3]},
    {GCCP, "GCCP", 2, :response, :required, [3]},
    {QSPQ, "QSPQ", 1, :request, :forbidden, [2]},
    {QSPP, "QSPP", 1, :response, :forbidden, [2]},
    {GTPQ, "GTPQ", 1, :request, :required, [2]},
    {GTPP, "GTPP", 1, :response, :required, [2]},
    {GIRQ, "GIRQ", 1, :request, :required, [2]},
    {GIRP, "GIRP", 1, :response, :required, [2]},
    {GIEQ, "GIEQ", 1, :request, :forbidden, [2]},
    {GIEP, "GIEP", 1, :response, :forbidden, [2]}
  ]

  defp prefix({"79", cw}), do: ":79:/#{cw}/"
  defp prefix({tag, nil}), do: ":#{tag}:"

  defp sample_for_type(:flag), do: {"Y", true, "X"}
  defp sample_for_type(:bic), do: {"BARCGB22XXX", "BARCGB22XXX", "BAD"}
  defp sample_for_type(:signed_quantity), do: {"N100,50", Decimal.new("-100.50"), "P100,50"}
  defp sample_for_type({:decimal, _}), do: {"5000,00", Decimal.new("5000.00"), "5000"}

  defp sample_for_type({:fixed_a, len}),
    do: {String.duplicate("G", len), String.duplicate("G", len), String.duplicate("G", len + 1)}

  defp sample_for_type({:fixed_an, len}),
    do: {String.duplicate("A", len), String.duplicate("A", len), "a"}

  defp sample_for_type({:max_an, max}), do: {"A1", "A1", String.duplicate("A", max + 1)}
  defp sample_for_type({:max_s, max}), do: {"ACC1", "ACC1", "A" <> String.duplicate(" ", max)}
  defp sample_for_type({:max_x, max}), do: {"Line 1a", "Line 1a", String.duplicate("X", max + 1)}
  defp sample_for_type({:max_X, _max}), do: {"SHORT1", "SHORT1", "lower"}
  defp sample_for_type({:max_y, max}), do: {"Name 1", "Name 1", String.duplicate("Y", max + 1)}
  defp sample_for_type({:max_Y, _max}), do: {"EC2N 1HQ", "EC2N 1HQ", "lower"}
  defp sample_for_type({:max_w, max}), do: {"ID/a-1", "ID/a-1", String.duplicate("W", max + 1)}
  defp sample_for_type({:max_W, _max}), do: {"ISSUER/1", "ISSUER/1", "lower"}

  defp sample_for_type({:enum, _base, valid_map}) do
    code = valid_map |> Map.keys() |> Enum.sort() |> hd()
    {code, code, "ZZZZZ"}
  end

  defp block_item_sample(attr, item_tpl) do
    {ls, m} =
      Enum.map_reduce(item_tpl, %{}, fn {k, a, _p, t}, acc ->
        {w, v, _} = sample_for_type(t)
        {prefix(k) <> w, Map.put(acc, a, v)}
      end)

    val =
      case Map.fetch!(CT0007.block_configs(), attr) do
        {:struct, smod} -> struct!(smod, m)
        {:unwrap, k} -> Map.fetch!(m, k)
      end

    {ls, val}
  end

  defp full_body(tpl) do
    Enum.flat_map_reduce(tpl, %{}, fn
      {:block, attr, _min, item_tpl}, acc ->
        {ls, val} = block_item_sample(attr, item_tpl)
        {ls ++ [":18A:1"], Map.put(acc, attr, [val])}

      {key, attr, _pres, type}, acc ->
        {w, v, _} = sample_for_type(type)
        {[prefix(key) <> w], Map.put(acc, attr, v)}
    end)
  end

  defp minimal_body(tpl) do
    Enum.flat_map_reduce(tpl, %{}, fn
      {:block, attr, 0, _item_tpl}, acc ->
        {[":18A:0"], Map.put(acc, attr, [])}

      {:block, attr, 1, item_tpl}, acc ->
        {ls, val} = block_item_sample(attr, item_tpl)
        {ls ++ [":18A:1"], Map.put(acc, attr, [val])}

      {key, attr, :required, type}, acc ->
        {w, v, _} = sample_for_type(type)
        {[prefix(key) <> w], Map.put(acc, attr, v)}

      {key, attr, :required_nullable, _type}, acc ->
        {[prefix(key)], Map.put(acc, attr, nil)}

      {_key, attr, _opt, _type}, acc ->
        {[], Map.put(acc, attr, nil)}
    end)
  end

  describe "parametric matrix across all 25 Chapter 6 templates" do
    test "validates full, minimal, header rules, per-field omission/nullability/invalid values, blocks, and unexpected tags" do
      assert length(@variants) == 25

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
          assert Map.fetch!(msg, attr) == expected
        end

        {min_lines, min_exp} = minimal_body(tpl)
        min_bin = crlf(hdr ++ min_lines)
        assert {:ok, min_msg} = FtDexParser.parse_sub_message(min_bin)
        assert {:ok, ^min_msg} = FtDexParser.parse_sub_message_fields(min_bin)

        for {attr, expected} <- min_exp do
          assert Map.fetch!(min_msg, attr) == expected
        end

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

        wrong_dir = if dir == :request, do: :response, else: :request

        assert {:error, %Error{}} =
                 FtDexParser.parse_sub_message(
                   crlf(
                     header_lines(type, ver, wrong_dir, participant: default_part?) ++ min_lines
                   )
                 )

        for bv <- bad_vers do
          assert {:error, %Error{reason: :unsupported_version}} =
                   FtDexParser.parse_sub_message(
                     crlf(header_lines(type, bv, dir, participant: default_part?) ++ min_lines)
                   )
        end

        tpl
        |> Enum.reduce(0, fn
          {:block, _attr, min_c, item_tpl}, offset ->
            bc_idx = offset + length(item_tpl)

            assert {:error, %Error{reason: :missing_mandatory_field}} =
                     FtDexParser.parse_sub_message(
                       crlf(hdr ++ List.delete_at(full_lines, bc_idx))
                     )

            assert {:error, %Error{reason: :block_count_mismatch}} =
                     FtDexParser.parse_sub_message(
                       crlf(hdr ++ List.replace_at(full_lines, bc_idx, ":18A:9"))
                     )

            if min_c == 1 do
              zero_lines =
                Enum.slice(full_lines, 0, offset) ++
                  [":18A:0"] ++ Enum.drop(full_lines, bc_idx + 1)

              assert {:error, %Error{reason: :missing_mandatory_block}} =
                       FtDexParser.parse_sub_message(crlf(hdr ++ zero_lines))
            end

            bc_idx + 1

          {key, attr, pres, type_spec}, idx ->
            pfx = prefix(key)
            {_gw, _gv, bad_w} = sample_for_type(type_spec)

            without = crlf(hdr ++ List.delete_at(full_lines, idx))

            if pres in [:required, :required_nullable] do
              assert {:error, %Error{reason: :missing_mandatory_field}} =
                       FtDexParser.parse_sub_message(without)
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

            bad_bin = crlf(hdr ++ List.replace_at(full_lines, idx, pfx <> bad_w))

            assert {:error, %Error{reason: :invalid_field_value}} =
                     FtDexParser.parse_sub_message(bad_bin)

            idx + 1
        end)

        if full_lines != [] do
          assert {:error, %Error{reason: :duplicate_field}} =
                   FtDexParser.parse_sub_message(crlf(hdr ++ [hd(full_lines) | full_lines]))
        end

        assert {:error, %Error{reason: :unexpected_field}} =
                 FtDexParser.parse_sub_message(crlf(hdr ++ full_lines ++ [":79:/UZZZ/EXTRA"]))
      end
    end
  end

  describe "Chapter 6 version deltas, non-boolean Fxxx codes, space enum, and repeating blocks" do
    test "GPAA v2 rejects :79:/FUTM/, v3 accepts it, and :79:/CSGT/ accepts space ' '" do
      base = [":79:/IPRT/MEM01", ":79:/IRGL/REG01", ":79:/IRGL/REG02", ":18A:2", ":79:/CSGT/ "]
      v2_ok = crlf(header_lines("GPAA", 2, :request) ++ base)

      assert {:ok, %GPAA{regulator_ids: ["REG01", "REG02"], suppress_gross_txn_iso_changes: " "}} =
               FtDexParser.parse_sub_message(v2_ok)

      assert {:error, %Error{reason: :unexpected_field, field: ":79:/FUTM/"}} =
               FtDexParser.parse_sub_message(
                 crlf(header_lines("GPAA", 2, :request) ++ base ++ [":79:/FUTM/Y"])
               )

      assert {:ok, %GPAA{allow_utf_tolerance_match: true}} =
               FtDexParser.parse_sub_message(
                 crlf(header_lines("GPAA", 3, :request) ++ base ++ [":79:/FUTM/Y"])
               )
    end

    test "GCCP v1 requires :79:/IDFI/ and rejects :79:/ISFI/; v2 swaps them" do
      common_pre = [":79:/ICCP/LCH01", ":79:/CTSU/S"]

      common_post = [
        ":79:/CTDC/P",
        ":79:/CHCI/ ",
        ":79:/ICLM/CLM01",
        ":79:/FTIA/Y",
        ":79:/CCCS/E"
      ]

      v1_bin =
        crlf(
          header_lines("GCCP", 1, :response, participant: true) ++
            common_pre ++ [":79:/IDFI/DFIRM1"] ++ common_post
        )

      assert {:ok,
              %GCCP{
                dealing_firm_id: "DFIRM1",
                settlement_firm_id: nil,
                house_client_indicator: " "
              }} =
               FtDexParser.parse_sub_message(v1_bin)

      v2_bin =
        crlf(
          header_lines("GCCP", 2, :response, participant: true) ++
            common_pre ++ [":79:/ISFI/SFIRM1"] ++ common_post
        )

      assert {:ok, %GCCP{dealing_firm_id: nil, settlement_firm_id: "SFIRM1"}} =
               FtDexParser.parse_sub_message(v2_bin)

      v1_bad =
        crlf(
          header_lines("GCCP", 1, :response, participant: true) ++
            common_pre ++ [":79:/ISFI/SFIRM1"] ++ common_post
        )

      assert {:error, %Error{reason: :unexpected_field, field: ":79:/ISFI/"}} =
               FtDexParser.parse_sub_message(v1_bad)
    end

    test "GPRP enforces 1+ InvestorName occurrences and parses multiple joint holders" do
      body = [
        ":79:/IPRT/MEM01",
        ":79:/CIVT/I",
        ":79:/MINV/Jane Smith",
        ":79:/CIVT/I",
        ":79:/MINV/John Smith",
        ":18A:2",
        ":79:/ALN1/10 Downing Street",
        ":79:/FDVM/D"
      ]

      bin = crlf(header_lines("GPRP", 2, :response) ++ body)

      assert {:ok, %GPRP{investor_details: [i1, i2], dividend_mandate: "D"}} =
               FtDexParser.parse_sub_message(bin)

      assert i1 == %InvestorName{investor_type: "I", name_investor: "Jane Smith"}
      assert i2 == %InvestorName{investor_type: "I", name_investor: "John Smith"}
    end

    test "CT0007 code tables and delegations match Annex A" do
      assert map_size(CT0007.participant_types()) == 18
      assert map_size(CT0007.participant_statuses()) == 5
      assert map_size(CT0007.stamp_overrides()) == 4
      assert map_size(CT0007.stripper_codes()) == 4
      assert map_size(CT0007.dividend_mandates()) == 8
      assert map_size(CT0007.reporting_firm_code_types()) == 2
      assert map_size(CT0007.suppress_gross_txn_iso_changes()) == 5
      assert map_size(CT0007.trade_feed_party_statuses()) == 2
      assert map_size(CT0007.tso_participant_statuses()) == 2
      assert map_size(CT0007.ccp_clearing_statuses()) == 4
      assert map_size(CT0007.mmi_issuer_statuses()) == 4
      assert CT0007.investor_types() == CT0018.investor_types()
      assert CT0007.tso_dealing_capacities() == CT0020.tso_dealing_capacities()
      assert CT0007.house_client_indicators() == CT0020.house_client_indicators()
      assert CT0007.lei_statuses() == CT0001.issuer_lei_statuses()
    end
  end

  describe "1-byte streaming parity across Chapter 6" do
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
