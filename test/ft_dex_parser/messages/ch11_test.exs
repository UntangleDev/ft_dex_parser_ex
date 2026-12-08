defmodule FtDexParser.Messages.Ch11Test do
  @moduledoc """
  Parametric and scenario coverage for all 17 Chapter 11 (Deliveries By Value)
  message types (24 versioned templates) across `CT0031`, `CT0047`, and
  `CT0215`.
  """

  use ExUnit.Case, async: true

  alias FtDexParser.{Error, File, Money}

  alias FtDexParser.Messages.{
    CT0031,
    NDDA,
    NDDD,
    NDDN,
    NDDP,
    NDDQ,
    NSDP,
    NSDQ,
    NTAA,
    NTAN,
    NTAP,
    NTAQ,
    NTTP,
    NTTQ,
    NVDP,
    NVDQ,
    NVTP,
    NVTQ
  }

  alias FtDexParser.Messages.CT0031.Participant

  defp crlf(ls), do: Enum.join(ls, "\r\n") <> "\r\n"

  defp hdr(type, ver, dir, opts \\ []) do
    seq = Keyword.get(opts, :seq, "00000002")
    rsq = Keyword.get(opts, :rsq, "00000002")
    part? = Keyword.get(opts, :participant, true)

    [
      ":79:/HSMT/#{type}",
      ":79:/HVRN/#{String.pad_leading(Integer.to_string(ver), 3, "0")}",
      ":79:/HMDE/L",
      ":79:/HSEQ/#{seq}"
    ] ++
      if(dir == :response, do: [":79:/HRSQ/#{rsq}"], else: []) ++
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

  @variants [
    {NDDN, "NDDN", 7, :request, [6, 8]},
    {NDDA, "NDDA", 3, :request, [2, 4]},
    {NDDD, "NDDD", 1, :request, [2]},
    {NDDQ, "NDDQ", 7, :request, [6, 8]},
    {NDDP, "NDDP", 7, :response, [6, 8]},
    {NSDQ, "NSDQ", 1, :request, [2]},
    {NSDP, "NSDP", 1, :response, [2]},
    {NVTQ, "NVTQ", 3, :request, [2, 5]},
    {NVTQ, "NVTQ", 4, :request, [2, 5]},
    {NVTP, "NVTP", 3, :response, [2, 5]},
    {NVTP, "NVTP", 4, :response, [2, 5]},
    {NVDQ, "NVDQ", 2, :request, [1, 4]},
    {NVDQ, "NVDQ", 3, :request, [1, 4]},
    {NVDP, "NVDP", 2, :response, [1, 4]},
    {NVDP, "NVDP", 3, :response, [1, 4]},
    {NTAN, "NTAN", 1, :request, [3]},
    {NTAN, "NTAN", 2, :request, [3]},
    {NTAA, "NTAA", 1, :request, [2]},
    {NTAQ, "NTAQ", 1, :request, [3]},
    {NTAQ, "NTAQ", 2, :request, [3]},
    {NTAP, "NTAP", 1, :response, [3]},
    {NTAP, "NTAP", 2, :response, [3]},
    {NTTQ, "NTTQ", 1, :request, [2]},
    {NTTP, "NTTP", 1, :response, [2]}
  ]

  defp prefix({"79", cw}), do: ":79:/#{cw}/"
  defp prefix({tag, nil}), do: ":#{tag}:"

  defp sample(:flag), do: {"Y", true, "X"}
  defp sample(:date), do: {"20250917", ~D[2025-09-17], "20250230"}
  defp sample(:time), do: {"143015", ~T[14:30:15], "259999"}

  defp sample(:timestamp),
    do: {"20250917143015123456", ~N[2025-09-17 14:30:15.123456], "20250917"}

  defp sample(:isin), do: {"ISIN GB00B03MLX29", "GB00B03MLX29", "GB00B03MLX29"}

  defp sample(:unsigned_amount),
    do: {"GBP100000,00", %Money{currency: "GBP", amount: Decimal.new("100000.00")}, "GBPN10,00"}

  defp sample(:signed_quantity), do: {"N500,25", Decimal.new("-500.25"), "P500,25"}
  defp sample({:fixed_decimal, 3, 2}), do: {"5,25", Decimal.new("5.25"), "1000,00"}
  defp sample({:fixed_decimal, 4, 10}), do: {"4,1250000000", Decimal.new("4.1250000000"), "4.125"}
  defp sample({:max_n, m}), do: {"50", 50, String.duplicate("9", m + 1)}

  defp sample({:fixed_a, n}),
    do: {String.duplicate("G", n), String.duplicate("G", n), String.duplicate("G", n + 1)}

  defp sample({:fixed_an, n}), do: {String.duplicate("A", n), String.duplicate("A", n), "a"}
  defp sample({:max_an, m}), do: {"AB1", "AB1", String.duplicate("A", m + 1)}
  defp sample({:max_s, m}), do: {"ACC1", "ACC1", "A" <> String.duplicate(" ", m)}
  defp sample({:max_x, m}), do: {"Note 1", "Note 1", String.duplicate("X", m + 1)}
  defp sample({:max_W, _m}), do: {"/ORIG//REF1/", "/ORIG//REF1/", "lower"}
  defp sample({:max_Q, _m}), do: {"REF/2025:1", "REF/2025:1", "/BADREF"}

  defp sample({:enum, _b, vm}) do
    code = vm |> Map.keys() |> Enum.sort() |> hd()
    {code, code, "ZZZZZ"}
  end

  defp block_item(itpl) do
    {ls, m} =
      Enum.map_reduce(itpl, %{}, fn {k, a, _p, t}, acc ->
        {w, v, _} = sample(t)
        {prefix(k) <> w, Map.put(acc, a, v)}
      end)

    {ls, struct!(Participant, m)}
  end

  defp full_body(tpl) do
    Enum.flat_map_reduce(tpl, %{}, fn
      {:block, :participants, _min, itpl}, acc ->
        {ls, s} = block_item(itpl)
        {ls ++ [":18A:1"], Map.put(acc, :participants, [s])}

      {k, a, _p, t}, acc ->
        {w, v, _} = sample(t)
        {[prefix(k) <> w], Map.put(acc, a, v)}
    end)
  end

  defp minimal_body(tpl) do
    Enum.flat_map_reduce(tpl, %{}, fn
      {:block, :participants, 0, _itpl}, acc ->
        {[":18A:0"], Map.put(acc, :participants, [])}

      {:block, :participants, 1, itpl}, acc ->
        {ls, m} =
          Enum.flat_map_reduce(itpl, %{}, fn
            {k, a, :required, t}, ma ->
              {w, v, _} = sample(t)
              {[prefix(k) <> w], Map.put(ma, a, v)}

            {_k, a, _opt, _t}, ma ->
              {[], Map.put(ma, a, nil)}
          end)

        {ls ++ [":18A:1"], Map.put(acc, :participants, [struct!(Participant, m)])}

      {k, a, :required, t}, acc ->
        {w, v, _} = sample(t)
        {[prefix(k) <> w], Map.put(acc, a, v)}

      {_k, a, _opt, _t}, acc ->
        {[], Map.put(acc, a, nil)}
    end)
  end

  test "parametric matrix across all 24 Chapter 11 templates" do
    assert length(@variants) == 24

    for {mod, type, ver, dir, bad_vers} <- @variants do
      tpl = mod.__template__(ver)
      h = hdr(type, ver, dir)
      {fl, fe} = full_body(tpl)
      assert {:ok, msg} = FtDexParser.parse_sub_message(crlf(h ++ fl))
      assert msg.__struct__ == mod
      assert {:ok, ^msg} = FtDexParser.parse_sub_message_fields(crlf(h ++ fl))
      for {a, e} <- fe, do: assert(Map.fetch!(msg, a) == e)

      {ml, me} = minimal_body(tpl)
      assert {:ok, mm} = FtDexParser.parse_sub_message(crlf(h ++ ml))
      assert {:ok, ^mm} = FtDexParser.parse_sub_message_fields(crlf(h ++ ml))
      for {a, e} <- me, do: assert(Map.fetch!(mm, a) == e)

      assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/HDPI/"}} =
               FtDexParser.parse_sub_message(crlf(hdr(type, ver, dir, participant: false) ++ ml))

      wd = if dir == :request, do: :response, else: :request
      assert {:error, %Error{}} = FtDexParser.parse_sub_message(crlf(hdr(type, ver, wd) ++ ml))

      for bv <- bad_vers do
        assert {:error, %Error{reason: :unsupported_version}} =
                 FtDexParser.parse_sub_message(crlf(hdr(type, bv, dir) ++ ml))
      end

      tpl
      |> Enum.reduce(0, fn
        {:block, :participants, min_c, itpl}, offset ->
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

          bc + 1

        {k, a, pres, ts}, idx ->
          pfx = prefix(k)
          {_, _, bad} = sample(ts)

          wo = crlf(h ++ List.delete_at(fl, idx))

          if pres == :required do
            assert {:error, %Error{reason: :missing_mandatory_field}} =
                     FtDexParser.parse_sub_message(wo)
          else
            assert {:ok, om} = FtDexParser.parse_sub_message(wo)
            assert Map.fetch!(om, a) == nil
          end

          emp = crlf(h ++ List.replace_at(fl, idx, pfx))
          assert {:error, %Error{reason: :empty_field_value}} = FtDexParser.parse_sub_message(emp)

          assert {:error, %Error{reason: :invalid_field_value}} =
                   FtDexParser.parse_sub_message(crlf(h ++ List.replace_at(fl, idx, pfx <> bad)))

          idx + 1
      end)

      assert {:error, %Error{reason: :duplicate_field}} =
               FtDexParser.parse_sub_message(crlf(h ++ [hd(fl) | fl]))

      assert {:error, %Error{reason: :unexpected_field}} =
               FtDexParser.parse_sub_message(crlf(h ++ fl ++ [":79:/UZZZ/X"]))
    end
  end

  test "NDDA all-optional participant block, CT0047/CT0215 version deltas, and CT0031 enums" do
    ndda_bin =
      crlf(
        hdr("NDDA", 3, :request) ++
          [
            ":79:/IDBV/DBV0000000000001",
            ":79:/CNAD/GB",
            ":83C:",
            ":79:/DSHN/Updated note",
            ":18A:2"
          ]
      )

    assert {:ok, %NDDA{participants: [p1, p2]} = msg} = FtDexParser.parse_sub_message(ndda_bin)
    assert {:ok, ^msg} = FtDexParser.parse_sub_message_fields(ndda_bin)
    assert p1 == %Participant{nationality_declaration: "GB"}
    assert p2 == %Participant{account_id: nil, shared_note: "Updated note"}

    # NVTQ v3 rejects :79:/FABH/, v4 accepts it
    assert {:error, %Error{reason: :unexpected_field, field: ":79:/FABH/"}} =
             FtDexParser.parse_sub_message(
               crlf(hdr("NVTQ", 3, :request) ++ [":83C:        ", ":79:/FABH/Y"])
             )

    assert {:ok, %NVTQ{account_id: "        ", apply_boe_haircut: true}} =
             FtDexParser.parse_sub_message(
               crlf(hdr("NVTQ", 4, :request) ++ [":83C:        ", ":79:/FABH/Y"])
             )

    # NTAN v1 rejects :26E:, v2 accepts it
    ntan_base = [":20:TDA-REF1", ":79:/VNBV/GBP100,00", ":79:/VNCN/GBP100,00"]

    assert {:error, %Error{reason: :unexpected_field, field: ":26E:"}} =
             FtDexParser.parse_sub_message(
               crlf(hdr("NTAN", 1, :request) ++ ntan_base ++ [":26E:50"])
             )

    assert {:ok, %NTAN{priority: 50}} =
             FtDexParser.parse_sub_message(
               crlf(hdr("NTAN", 2, :request) ++ ntan_base ++ [":26E:50"])
             )

    assert map_size(CT0031.dbv_classes()) == 37
    assert map_size(CT0031.interest_credit_parties()) == 2
    assert map_size(CT0031.giver_or_taker_roles()) == 2
    assert map_size(CT0031.dbv_statuses()) == 6
    assert map_size(CT0031.dbv_reason_codes()) == 22
    assert map_size(CT0031.dbv_party_statuses()) == 9
    assert map_size(CT0031.exclusion_reasons()) == 12
  end

  test "1-byte streaming parity across Chapter 11" do
    for {resp?, dir} <- [{false, :request}, {true, :response}] do
      vs = Enum.filter(@variants, fn {_, _, _, d, _} -> d == dir end)

      lines =
        vs
        |> Enum.with_index(2)
        |> Enum.flat_map(fn {{mod, type, ver, d, _}, idx} ->
          seq = idx |> Integer.to_string() |> String.pad_leading(8, "0")
          {body, _} = full_body(mod.__template__(ver))
          hdr(type, ver, d, seq: seq, rsq: seq) ++ body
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
