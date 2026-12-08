defmodule FtDexParser.Messages.Ch09Test do
  @moduledoc """
  Parametric and scenario coverage for all 36 Chapter 9 (Corporate Actions and
  Proxy Voting) message types (54 versioned templates) across `CT0002`,
  `CT0048`, `CT0075`, `CT0076`, `CT0083`–`CT0086`, `CT0204`, `CT0230`, and
  `CT0231`.
  """

  use ExUnit.Case, async: true

  alias FtDexParser.{Error, File}

  alias FtDexParser.Messages.{
    ACOD,
    ACON,
    ACOP,
    ACOQ,
    ASMP,
    CT0002,
    CT0018,
    CT0020,
    CT0075,
    CT0083,
    KAHP,
    KAHQ,
    KCAP,
    KCAQ,
    KMAA,
    KMAD,
    KMAN,
    KMAP,
    KMAQ,
    KMHP,
    KMHQ,
    KMIA,
    KMID,
    KMIN,
    KMIP,
    KMIQ,
    KMRA,
    KMRP,
    KMRQ,
    KPAQ,
    KPHQ,
    KPIA,
    KPID,
    KPIN,
    KPIP,
    KPIQ,
    KPSP,
    KPSQ,
    KVCA,
    KVCN,
    KVCP,
    KVCQ
  }

  alias FtDexParser.Messages.CT0002.Benefit
  alias FtDexParser.Messages.CT0018.Investor
  alias FtDexParser.Messages.CT0075.{Deadline, ParticipationMethod, ProxyAppointment, Resolution}
  alias FtDexParser.Messages.CT0083.{ExecutionVote, Selection, VotingInstruction}

  defp crlf(ls), do: Enum.join(ls, "\r\n") <> "\r\n"

  defp hdr(type, ver, dir, part?) do
    hdr(type, ver, dir, part?, "00000002")
  end

  defp hdr(type, ver, dir, part?, seq) do
    [
      ":79:/HSMT/#{type}",
      ":79:/HVRN/#{String.pad_leading(Integer.to_string(ver), 3, "0")}",
      ":79:/HMDE/L",
      ":79:/HSEQ/#{seq}"
    ] ++
      if(dir == :response, do: [":79:/HRSQ/#{seq}"], else: []) ++
      if(part?, do: [":79:/HFPI/PRT01", ":79:/HDPI/PRT01"], else: [])
  end

  defp zhdr(resp?) do
    [":79:/HSMT/ZHDR", ":79:/HVRN/001", ":79:/HMDE/L", ":79:/HSEQ/00000001"] ++
      if(resp?, do: [":79:/HRSC/0010"], else: []) ++
      [":79:/UFTQ/0001111", ":79:/IUSE/BARCGB22XXX", ":79:/UOPR/OP01"]
  end

  defp ztlr(n) do
    p = n |> Integer.to_string() |> String.pad_leading(8, "0")
    [":79:/HSMT/ZTLR", ":79:/HVRN/001", ":79:/HMDE/L", ":79:/HSEQ/#{p}", ":79:/NFTC/#{p}"]
  end

  # {mod, type, ver, dir, part_mode, bad_vers, block_configs}
  @variants [
    # CT0002
    {KCAQ, "KCAQ", 7, :request, :forbidden, [6, 10], %{}},
    {KCAQ, "KCAQ", 8, :request, :forbidden, [6, 10], %{}},
    {KCAQ, "KCAQ", 9, :request, :forbidden, [6, 10], %{}},
    {KCAP, "KCAP", 7, :response, :forbidden, [6, 10], CT0002.block_configs()},
    {KCAP, "KCAP", 8, :response, :forbidden, [6, 10], CT0002.block_configs()},
    {KCAP, "KCAP", 9, :response, :forbidden, [6, 10], CT0002.block_configs()},
    # CT0048
    {ACON, "ACON", 1, :request, :required, [2], %{}},
    {ACOD, "ACOD", 1, :request, :required, [2], %{}},
    {ACOQ, "ACOQ", 3, :request, :required, [2, 5], %{}},
    {ACOQ, "ACOQ", 4, :request, :required, [2, 5], %{}},
    {ACOP, "ACOP", 3, :response, :required, [2, 5], %{}},
    {ACOP, "ACOP", 4, :response, :required, [2, 5], %{}},
    # CT0075
    {KMAN, "KMAN", 2, :request, :required, [1, 4], CT0075.block_configs()},
    {KMAN, "KMAN", 3, :request, :required, [1, 4], CT0075.block_configs()},
    {KMAA, "KMAA", 2, :request, :required, [1, 4], CT0075.block_configs()},
    {KMAA, "KMAA", 3, :request, :required, [1, 4], CT0075.block_configs()},
    {KMAD, "KMAD", 1, :request, :required, [2], %{}},
    {KMAQ, "KMAQ", 2, :request, :forbidden, [1, 4], %{}},
    {KMAQ, "KMAQ", 3, :request, :forbidden, [1, 4], %{}},
    {KMAP, "KMAP", 2, :response, :forbidden, [1, 4], CT0075.block_configs()},
    {KMAP, "KMAP", 3, :response, :forbidden, [1, 4], CT0075.block_configs()},
    # CT0076
    {KMRA, "KMRA", 1, :request, :required, [2], CT0075.block_configs()},
    {KMRQ, "KMRQ", 1, :request, :forbidden, [2], %{}},
    {KMRP, "KMRP", 1, :response, :forbidden, [2], CT0075.block_configs()},
    # CT0083
    {KPIN, "KPIN", 1, :request, :required, [3], CT0083.block_configs()},
    {KPIN, "KPIN", 2, :request, :required, [3], CT0083.block_configs()},
    {KPIA, "KPIA", 1, :request, :required, [3], CT0083.block_configs()},
    {KPIA, "KPIA", 2, :request, :required, [3], CT0083.block_configs()},
    {KPID, "KPID", 1, :request, :required, [2], %{}},
    {KPIP, "KPIP", 1, :response, :required, [3], CT0083.block_configs()},
    {KPIP, "KPIP", 2, :response, :required, [3], CT0083.block_configs()},
    # CT0084
    {KPIQ, "KPIQ", 1, :request, :required, [3], CT0083.block_configs()},
    {KPIQ, "KPIQ", 2, :request, :required, [3], CT0083.block_configs()},
    # CT0085
    {KPHQ, "KPHQ", 1, :request, :required, [3], %{}},
    {KPHQ, "KPHQ", 2, :request, :required, [3], %{}},
    {KPSQ, "KPSQ", 1, :request, :required, [3], %{}},
    {KPSQ, "KPSQ", 2, :request, :required, [3], %{}},
    {KPSP, "KPSP", 1, :response, :required, [3], %{}},
    {KPSP, "KPSP", 2, :response, :required, [3], %{}},
    {KAHQ, "KAHQ", 1, :request, :required, [2], %{}},
    {KAHP, "KAHP", 1, :response, :required, [2], %{}},
    # CT0086
    {KPAQ, "KPAQ", 1, :request, :required, [3], %{}},
    {KPAQ, "KPAQ", 2, :request, :required, [3], %{}},
    # CT0230
    {KVCN, "KVCN", 1, :request, :required, [2], CT0083.execution_block_configs()},
    {KVCA, "KVCA", 1, :request, :required, [2], CT0083.execution_block_configs()},
    {KVCP, "KVCP", 1, :response, :required, [2], CT0083.execution_block_configs()},
    # CT0231
    {KVCQ, "KVCQ", 1, :request, :required, [2], CT0083.block_configs()},
    # CT0204
    {KMIN, "KMIN", 1, :request, :required, [2], %{}},
    {KMIA, "KMIA", 1, :request, :required, [2], %{}},
    {KMID, "KMID", 1, :request, :required, [2], %{}},
    {KMIQ, "KMIQ", 1, :request, :required, [2], %{}},
    {KMIP, "KMIP", 1, :response, :required, [2], %{}},
    {KMHQ, "KMHQ", 1, :request, :required, [2], %{}},
    {KMHP, "KMHP", 1, :response, :required, [2], %{}}
  ]

  defp prefix({"79", cw}), do: ":79:/#{cw}/"
  defp prefix({tag, nil}), do: ":#{tag}:"

  defp sample(:flag), do: {"Y", true, "X"}
  defp sample(:date), do: {"20250917", ~D[2025-09-17], "20250230"}
  defp sample(:time), do: {"143015", ~T[14:30:15], "259999"}

  defp sample(:timestamp),
    do: {"20250917143015123456", ~N[2025-09-17 14:30:15.123456], "20250917"}

  defp sample(:isin), do: {"ISIN GB00B03MLX29", "GB00B03MLX29", "GB00B03MLX29"}
  defp sample({:decimal, 15}), do: {"100,25", Decimal.new("100.25"), "100.25"}
  defp sample({:fixed_decimal, 3, 6}), do: {"15,250000", Decimal.new("15.250000"), "1000,0"}
  defp sample({:max_n, m}), do: {"12", 12, String.duplicate("9", m + 1)}

  defp sample({:fixed_a, 13}), do: {"YYYYNNNNNNNNN", "YYYYNNNNNNNNN", "YYYY"}

  defp sample({:fixed_a, n}),
    do: {String.duplicate("G", n), String.duplicate("G", n), String.duplicate("G", n + 1)}

  defp sample({:fixed_an, n}), do: {String.duplicate("A", n), String.duplicate("A", n), "a"}
  defp sample({:max_an, m}), do: {"AB1", "AB1", String.duplicate("A", m + 1)}
  defp sample({:max_s, m}), do: {"ACC1", "ACC1", "A" <> String.duplicate(" ", m)}

  defp sample({:max_x, m}),
    do: {"https://example.com", "https://example.com", String.duplicate("X", m + 1)}

  defp sample({:max_y, m}), do: {"Investor Name", "Investor Name", String.duplicate("Y", m + 1)}
  defp sample({:max_Y, m}), do: {"EC2N 1HQ", "EC2N 1HQ", String.duplicate("Y", m + 1)}
  defp sample({:max_w, m}), do: {"Meeting text", "Meeting text", String.duplicate("W", m + 1)}
  defp sample({:max_W, m}), do: {"UPPER TEXT", "UPPER TEXT", "lower" <> String.duplicate("W", m)}
  defp sample({:max_Q, _m}), do: {"REF/2025:1", "REF/2025:1", "/BADREF"}

  defp sample({:enum, _b, vm}) do
    code = vm |> Map.keys() |> Enum.sort() |> hd()
    {code, code, "ZZZZZZZ"}
  end

  defp cast_item(cfgs, attr, m) do
    case Map.fetch!(cfgs, attr) do
      {:struct, mod} -> struct!(mod, m)
      {:unwrap, key} -> Map.fetch!(m, key)
    end
  end

  defp full_body(tpl, cfgs) do
    Enum.flat_map_reduce(tpl, %{}, fn
      {:block, battr, _min, itpl}, acc ->
        {ls, m} =
          Enum.map_reduce(itpl, %{}, fn {k, a, _p, t}, ma ->
            {w, v, _} = sample(t)
            {prefix(k) <> w, Map.put(ma, a, v)}
          end)

        {ls ++ [":18A:1"], Map.put(acc, battr, [cast_item(cfgs, battr, m)])}

      {k, a, _p, t}, acc ->
        {w, v, _} = sample(t)
        {[prefix(k) <> w], Map.put(acc, a, v)}
    end)
  end

  defp minimal_body(tpl, cfgs) do
    Enum.flat_map_reduce(tpl, %{}, fn
      {:block, battr, 0, _itpl}, acc ->
        {[":18A:0"], Map.put(acc, battr, [])}

      {:block, battr, 1, itpl}, acc ->
        {ls, m} =
          Enum.flat_map_reduce(itpl, %{}, fn
            {k, a, :required, t}, ma ->
              {w, v, _} = sample(t)
              {[prefix(k) <> w], Map.put(ma, a, v)}

            {k, a, :required_nullable, _t}, ma ->
              {[prefix(k)], Map.put(ma, a, nil)}

            {_k, a, _opt, _t}, ma ->
              {[], Map.put(ma, a, nil)}
          end)

        {ls ++ [":18A:1"], Map.put(acc, battr, [cast_item(cfgs, battr, m)])}

      {k, a, :required, t}, acc ->
        {w, v, _} = sample(t)
        {[prefix(k) <> w], Map.put(acc, a, v)}

      {k, a, :required_nullable, _t}, acc ->
        {[prefix(k)], Map.put(acc, a, nil)}

      {_k, a, _opt, _t}, acc ->
        {[], Map.put(acc, a, nil)}
    end)
  end

  test "parametric matrix across all 54 Chapter 9 versioned templates (36 message types)" do
    assert length(@variants) == 54
    assert @variants |> Enum.map(&elem(&1, 0)) |> Enum.uniq() |> length() == 36

    for {mod, type, ver, dir, part_mode, bad_vers, cfgs} <- @variants do
      tpl = mod.__template__(ver)
      part? = part_mode == :required
      h = hdr(type, ver, dir, part?)

      {fl, fe} = full_body(tpl, cfgs)
      assert {:ok, msg} = FtDexParser.parse_sub_message(crlf(h ++ fl))
      assert msg.__struct__ == mod
      assert {:ok, ^msg} = FtDexParser.parse_sub_message_fields(crlf(h ++ fl))
      for {a, e} <- fe, do: assert(Map.fetch!(msg, a) == e)

      {ml, me} = minimal_body(tpl, cfgs)
      assert {:ok, mm} = FtDexParser.parse_sub_message(crlf(h ++ ml))
      assert {:ok, ^mm} = FtDexParser.parse_sub_message_fields(crlf(h ++ ml))
      for {a, e} <- me, do: assert(Map.fetch!(mm, a) == e)

      expected_part_err =
        if part_mode == :required, do: :missing_mandatory_field, else: :unexpected_field

      assert {:error, %Error{reason: ^expected_part_err, field: ":79:/HDPI/"}} =
               FtDexParser.parse_sub_message(crlf(hdr(type, ver, dir, not part?) ++ ml))

      wd = if dir == :request, do: :response, else: :request

      assert {:error, %Error{}} =
               FtDexParser.parse_sub_message(crlf(hdr(type, ver, wd, part?) ++ ml))

      for bv <- bad_vers do
        assert {:error, %Error{reason: :unsupported_version}} =
                 FtDexParser.parse_sub_message(crlf(hdr(type, bv, dir, part?) ++ ml))
      end

      tpl
      |> Enum.reduce(0, fn
        {:block, _battr, min_c, itpl}, offset ->
          bc = offset + length(itpl)

          assert {:error, %Error{reason: :missing_mandatory_field}} =
                   FtDexParser.parse_sub_message(crlf(h ++ List.delete_at(fl, bc)))

          assert {:error, %Error{reason: :block_count_mismatch}} =
                   FtDexParser.parse_sub_message(crlf(h ++ List.replace_at(fl, bc, ":18A:5")))

          if min_c == 1 do
            z = Enum.slice(fl, 0, offset) ++ [":18A:0"] ++ Enum.drop(fl, bc + 1)

            assert {:error, %Error{reason: :missing_mandatory_block}} =
                     FtDexParser.parse_sub_message(crlf(h ++ z))
          end

          itpl
          |> Enum.with_index(offset)
          |> Enum.each(fn {{k, _a, p, ts}, idx} ->
            pfx = prefix(k)
            {_, _, bad} = sample(ts)

            emp = crlf(h ++ List.replace_at(fl, idx, pfx))

            if p in [:required_nullable, :optional_nullable] do
              assert {:ok, em} = FtDexParser.parse_sub_message(emp)
              assert {:ok, ^em} = FtDexParser.parse_sub_message_fields(emp)
            else
              assert {:error, %Error{reason: :empty_field_value}} =
                       FtDexParser.parse_sub_message(emp)
            end

            assert {:error, %Error{reason: :invalid_field_value}} =
                     FtDexParser.parse_sub_message(
                       crlf(h ++ List.replace_at(fl, idx, pfx <> bad))
                     )
          end)

          bc + 1

        {k, a, pres, ts}, idx ->
          pfx = prefix(k)
          {_, _, bad} = sample(ts)

          wo = crlf(h ++ List.delete_at(fl, idx))

          if pres in [:required, :required_nullable] do
            assert {:error, %Error{reason: :missing_mandatory_field}} =
                     FtDexParser.parse_sub_message(wo)
          else
            assert {:ok, om} = FtDexParser.parse_sub_message(wo)
            assert Map.fetch!(om, a) == nil
          end

          emp = crlf(h ++ List.replace_at(fl, idx, pfx))

          if pres in [:required_nullable, :optional_nullable] do
            assert {:ok, em} = FtDexParser.parse_sub_message(emp)
            assert {:ok, ^em} = FtDexParser.parse_sub_message_fields(emp)
            assert Map.fetch!(em, a) == nil
          else
            assert {:error, %Error{reason: :empty_field_value}} =
                     FtDexParser.parse_sub_message(emp)
          end

          assert {:error, %Error{reason: :invalid_field_value}} =
                   FtDexParser.parse_sub_message(crlf(h ++ List.replace_at(fl, idx, pfx <> bad)))

          idx + 1
      end)

      if match?({:block, _, _, _}, hd(tpl)) do
        assert {:error, %Error{reason: :duplicate_field}} =
                 FtDexParser.parse_sub_message(crlf(h ++ List.insert_at(fl, 1, Enum.at(fl, 1))))
      else
        assert {:error, %Error{reason: :duplicate_field}} =
                 FtDexParser.parse_sub_message(crlf(h ++ [hd(fl) | fl]))
      end

      assert {:error, %Error{reason: :unexpected_field}} =
               FtDexParser.parse_sub_message(crlf(h ++ fl ++ [":79:/UZZZ/X"]))
    end
  end

  test "KCAP v7/v8/v9 deltas, space-valued CELF/FSEL enums, and unwrapped web links" do
    base = [
      ":35B:ISIN GB00B03MLX29",
      ":79:/CCAT/CHD",
      ":79:/IRCA/RA001",
      ":31X:20250910",
      ":79:/UCAN/1042",
      ":79:/CCAS/E",
      ":79:/FGNC/Y",
      ":79:/DCAC/FINAL DIVIDEND",
      ":79:/FSTF/N",
      ":79:/NCAO/1",
      ":79:/CBNT/C",
      ":79:/VBNR/1,0",
      ":23:CREDIT",
      ":79:/VBPC/100,",
      ":32E:GBP",
      ":79:/UEWA/",
      ":79:/COST/E",
      ":18A:1",
      ":79:/VFTO/15,123456"
    ]

    v9_raw =
      crlf(
        hdr("KCAP", 9, :response, false) ++
          base ++
          [
            ":79:/CELF/    ",
            ":79:/FFPI/N",
            ":79:/ILWP/https://issuer.example/ca/part1",
            ":79:/ILWP/part2",
            ":18A:2",
            ":79:/ESEP/20250901",
            ":79:/ELPD/20250915",
            ":79:/FSEL/ "
          ]
      )

    assert {:ok, %KCAP{} = k9} = FtDexParser.parse_sub_message(v9_raw)
    assert {:ok, ^k9} = FtDexParser.parse_sub_message_fields(v9_raw)
    assert k9.ex_date == ~D[2025-09-10]
    assert [%Benefit{escrow_account_id: nil, debit_or_credit: "CREDIT"}] = k9.benefit_details
    assert k9.foreign_tax_override == Decimal.new("15.123456")
    assert k9.election == "    "
    assert k9.fractions_paid_by_issuer == false
    assert k9.link_to_web_pages == ["https://issuer.example/ca/part1", "part2"]
    assert k9.srdii_eligible_indicator == " "

    # v7 rejects v8 field :79:/FFPI/
    assert {:error, %Error{reason: :unexpected_field, field: ":79:/FFPI/"}} =
             FtDexParser.parse_sub_message(
               crlf(hdr("KCAP", 7, :response, false) ++ base ++ [":79:/FFPI/Y"])
             )

    # v8 defaults link_to_web_pages to [] and rejects :79:/FSEL/
    assert {:ok, %KCAP{link_to_web_pages: [], fractions_paid_by_issuer: true}} =
             FtDexParser.parse_sub_message(
               crlf(hdr("KCAP", 8, :response, false) ++ base ++ [":79:/FFPI/Y"])
             )

    assert {:error, %Error{reason: :unexpected_field, field: ":79:/FSEL/"}} =
             FtDexParser.parse_sub_message(
               crlf(hdr("KCAP", 8, :response, false) ++ base ++ [":79:/FFPI/Y", ":79:/FSEL/Y"])
             )
  end

  test "KMAA v3 O/N nullable block fields, KMAP v3 zero optional blocks, KPIN v2 flags, and KMHP" do
    # KMAA v3 with empty O/N tags inside participation_methods, proxy_appointments, and deadline_details
    kmaa_raw =
      crlf(
        hdr("KMAA", 3, :request, true) ++
          [
            ":79:/IARN/MTG0000001",
            ":79:/DIMR/",
            ":79:/CPME/PRXY",
            ":79:/ENOD/",
            ":79:/TNOT/",
            ":79:/EVOD/20250915",
            ":79:/TVOT/",
            ":18A:1",
            ":79:/CPXA/CHR",
            ":79:/DPAD/",
            ":79:/DPA2/",
            ":79:/DPA3/",
            ":18A:1",
            ":79:/IRNM/1",
            ":79:/DRS2/",
            ":79:/CRVO/YYYYNNNNNNNNN",
            ":79:/CVTT/",
            ":18A:1",
            ":79:/DMDD/Cut-off",
            ":79:/EMFD/20250914",
            ":79:/TMFT/",
            ":18A:1"
          ]
      )

    assert {:ok, %KMAA{} = kmaa} = FtDexParser.parse_sub_message(kmaa_raw)
    assert {:ok, ^kmaa} = FtDexParser.parse_sub_message_fields(kmaa_raw)
    assert kmaa.issuer_meeting_reference == nil

    assert [
             %ParticipationMethod{
               participation_method: "PRXY",
               notification_deadline_date: nil,
               voting_deadline_date: ~D[2025-09-15]
             }
           ] = kmaa.participation_methods

    assert [%ProxyAppointment{proxy_appointment: "CHR", proxy_appointment_description: nil}] =
             kmaa.proxy_appointments

    assert [
             %Resolution{
               resolution_number: "1",
               resolution_voting_options: "YYYYNNNNNNNNN",
               vote_type: nil
             }
           ] = kmaa.meeting_resolutions

    assert [%Deadline{meeting_deadline_time: nil}] = kmaa.deadline_details

    # KMAP v3 allows 0 participation_methods, 0 proxy_appointments, and 0 deadline_details
    kmap_raw =
      crlf(
        hdr("KMAP", 3, :response, false) ++
          [
            ":79:/IARN/MTG0000001",
            ":79:/CMGT/AGM",
            ":79:/DMT1/Annual General Meeting",
            ":79:/IIAI/AGT01",
            ":35B:ISIN GB00B03MLX29",
            ":79:/VRHD/1,",
            ":79:/VRET/1,",
            ":79:/EMTG/20250920",
            ":79:/TTOM/100000",
            ":79:/EETT/20250918",
            ":79:/CMTG/ACT",
            ":18A:0",
            ":18A:0",
            ":79:/IRNM/1",
            ":79:/CRSJ/ACC",
            ":79:/CRMT/ORD",
            ":79:/DRS1/Approve accounts",
            ":79:/CRLS/E",
            ":79:/CRVO/YYYYYYYYYYYYY",
            ":18A:1",
            ":18A:0"
          ]
      )

    assert {:ok,
            %KMAP{participation_methods: [], proxy_appointments: [], deadline_details: []} = kmap} =
             FtDexParser.parse_sub_message(kmap_raw)

    assert {:ok, ^kmap} = FtDexParser.parse_sub_message_fields(kmap_raw)

    # KPIN v2 omits optional proxy_appointment, uses total_holding_* flags, and reuses CT0018.Investor
    kpin_raw =
      crlf(
        hdr("KPIN", 2, :request, true) ++
          [
            ":79:/UPIF/PRXREF01",
            ":79:/IPRT/PRT01",
            ":83C:",
            ":35B:ISIN GB00B03MLX29",
            ":79:/IARN/MTG0000001",
            ":79:/IIAI/AGT01",
            ":79:/CPME/EVOT",
            ":79:/IRNM/1",
            ":79:/VQTF/500,",
            ":79:/VTWM/Y",
            ":18A:1",
            ":79:/CIVT/I",
            ":79:/MINV/Jane Doe",
            ":79:/ALN1/1 High Street",
            ":18A:1"
          ]
      )

    assert {:ok, %KPIN{} = kpin} = FtDexParser.parse_sub_message(kpin_raw)
    assert {:ok, ^kpin} = FtDexParser.parse_sub_message_fields(kpin_raw)
    assert kpin.account_id == nil
    assert kpin.proxy_appointment == nil

    assert [
             %VotingInstruction{
               resolution_number: "1",
               quantity_for: qty,
               total_holding_with_management: true
             }
           ] = kpin.voting_instructions

    assert qty == Decimal.new("500")

    assert [
             %Investor{
               investor_type: "I",
               name_investor: "Jane Doe",
               address_line_1: "1 High Street"
             }
           ] = kpin.investor_details

    # KPIQ & KVCQ allow one tag empty and the other populated per Selection
    for {mod, code} <- [{KPIQ, "KPIQ"}, {KVCQ, "KVCQ"}] do
      sel_raw =
        crlf(
          hdr(code, 1, :request, true) ++
            [":79:/IPII/PI00000001", ":79:/UPIF/", ":79:/IPII/", ":79:/UPIF/REF002", ":18A:2"]
        )

      assert {:ok, %{__struct__: ^mod, selections: [s1, s2]} = sm} =
               FtDexParser.parse_sub_message(sel_raw)

      assert {:ok, ^sm} = FtDexParser.parse_sub_message_fields(sel_raw)

      assert s1 == %Selection{
               proxy_instruction_id: "PI00000001",
               proxy_instruction_reference: nil
             }

      assert s2 == %Selection{proxy_instruction_id: nil, proxy_instruction_reference: "REF002"}
    end

    # KVCP execution vote struct
    kvcp_raw =
      crlf(
        hdr("KVCP", 1, :response, true) ++
          [
            ":79:/IPII/PI00000001",
            ":79:/IPRT/PRT01",
            ":83C:MEM01",
            ":35B:ISIN GB00B03MLX29",
            ":79:/IARN/MTG0000001",
            ":79:/CMOC/EVAM",
            ":79:/IRNM/1",
            ":79:/VQWM/250,",
            ":79:/FRSW/N",
            ":18A:1"
          ]
      )

    assert {:ok,
            %KVCP{
              modality_of_counting: "EVAM",
              voting_instructions: [%ExecutionVote{resolution_withdrawn: false}]
            }} =
             FtDexParser.parse_sub_message(kvcp_raw)

    # KMHP (rightmost CT0204 column from PDF p. 100)
    kmhp_raw =
      crlf(
        hdr("KMHP", 1, :response, true) ++
          [
            ":79:/IDVE/DE00000000000001",
            ":79:/UDER/MYREF1",
            ":79:/CDRS/N",
            ":79:/CDVE/H",
            ":79:/CERR/L",
            ":79:/DERN/Received after deadline",
            ":79:/SLAT/20250917160000000001"
          ]
      )

    assert {:ok,
            %KMHP{dividend_election_status: "H", dividend_election_rejection_reason: "L"} = kmhp} =
             FtDexParser.parse_sub_message(kmhp_raw)

    assert {:ok, ^kmhp} = FtDexParser.parse_sub_message_fields(kmhp_raw)
  end

  test "CT0002, CT0075, and CT0083 code table sizes and delegates" do
    assert map_size(CT0002.corporate_action_types()) == 22
    assert map_size(CT0002.corporate_action_statuses()) == 5
    assert map_size(CT0002.benefit_types()) == 2
    assert map_size(CT0002.option_statuses()) == 3
    assert map_size(CT0002.mandatory_or_voluntary_indicators()) == 3
    assert map_size(CT0002.dividend_types()) == 4
    assert map_size(CT0002.gross_or_net_indicators()) == 2
    assert map_size(CT0002.election_transaction_types()) == 4
    assert map_size(CT0002.ca_distribution_types()) == 2
    assert map_size(CT0002.election_forms()) == 4
    assert map_size(CT0002.srdii_eligible_indicators()) == 3
    assert map_size(CT0002.transaction_ca_option_statuses()) == 5
    assert map_size(CT0002.distribution_types()) == 3
    assert map_size(CT0002.deletion_request_statuses()) == 4
    assert map_size(CT0002.dividend_election_statuses()) == 6
    assert map_size(CT0002.dividend_election_rejection_reasons()) == 13
    assert CT0002.debit_or_credit_values() == ASMP.debit_or_credit_values()
    assert CT0002.dependent_trades() == CT0020.dependent_trades()
    assert CT0002.transaction_types() == CT0018.transaction_types()

    assert map_size(CT0075.meeting_types()) == 6
    assert map_size(CT0075.meeting_statuses()) == 3
    assert map_size(CT0075.participation_methods()) == 6
    assert map_size(CT0075.proxy_appointments()) == 3
    assert map_size(CT0075.resolution_subject_types()) == 5
    assert map_size(CT0075.resolution_types()) == 4
    assert map_size(CT0075.submitted_by_codes()) == 3
    assert map_size(CT0075.resolution_statuses()) == 2
    assert map_size(CT0075.vote_types()) == 2
    assert map_size(CT0075.resolution_results()) == 4

    assert map_size(CT0083.proxy_instruction_statuses()) == 7
    assert map_size(CT0083.issuers_agent_retrieval_statuses()) == 2
    assert map_size(CT0083.modalities_of_counting()) == 4
    assert CT0083.participation_methods() == CT0075.participation_methods()
    assert CT0083.proxy_appointments() == CT0075.proxy_appointments()
    assert CT0083.investor_types() == CT0018.investor_types()
  end

  test "1-byte streaming parity across all 54 Chapter 9 templates" do
    for {resp?, dir} <- [{false, :request}, {true, :response}] do
      vs = Enum.filter(@variants, fn {_, _, _, d, _, _, _} -> d == dir end)

      lines =
        vs
        |> Enum.with_index(2)
        |> Enum.flat_map(fn {{mod, type, ver, d, pm, _, cfgs}, idx} ->
          seq = idx |> Integer.to_string() |> String.pad_leading(8, "0")
          {body, _} = full_body(mod.__template__(ver), cfgs)
          hdr(type, ver, d, pm == :required, seq) ++ body
        end)

      raw = crlf(zhdr(resp?) ++ lines ++ ztlr(length(vs) + 2))
      assert {:ok, %File{header: h, messages: ms, trailer: t} = file} = FtDexParser.parse(raw)
      assert {:ok, ^file} = FtDexParser.parse_fields(raw)
      chunks = for <<b::binary-size(1) <- raw>>, do: b

      assert Enum.to_list(FtDexParser.parse_stream(chunks)) ==
               Enum.map([h | ms] ++ [t], &{:ok, &1})
    end
  end
end
