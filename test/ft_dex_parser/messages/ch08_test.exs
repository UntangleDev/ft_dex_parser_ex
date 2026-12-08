defmodule FtDexParser.Messages.Ch08Test do
  @moduledoc """
  Parametric and scenario coverage for all 13 Chapter 8 (Caps and Cash
  Memorandum Accounts) message types (17 versioned templates) across `CT0011`
  and `CT0012`.
  """

  use ExUnit.Case, async: true

  alias FtDexParser.{Error, File, Money}

  alias FtDexParser.Messages.{
    CT0011,
    CT0020,
    JCBD,
    JCMA,
    JCMN,
    JCMP,
    JCMQ,
    JCPA,
    JCPD,
    JCPN,
    JCPP,
    JCPQ,
    JCSA,
    JCUP,
    JCUQ
  }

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
      [":79:/UFTQ/0000808", ":79:/IUSE/BARCGB22XXX", ":79:/UOPR/OP01"]
  end

  defp ztlr(n) do
    p = n |> Integer.to_string() |> String.pad_leading(8, "0")
    [":79:/HSMT/ZTLR", ":79:/HVRN/001", ":79:/HMDE/L", ":79:/HSEQ/#{p}", ":79:/NFTC/#{p}"]
  end

  @variants [
    {JCPN, "JCPN", 1, :request, [3]},
    {JCPN, "JCPN", 2, :request, [3]},
    {JCPA, "JCPA", 1, :request, [3]},
    {JCPA, "JCPA", 2, :request, [3]},
    {JCPD, "JCPD", 1, :request, [2]},
    {JCBD, "JCBD", 1, :request, [2]},
    {JCPQ, "JCPQ", 2, :request, [1, 4]},
    {JCPQ, "JCPQ", 3, :request, [1, 4]},
    {JCPP, "JCPP", 2, :response, [1, 4]},
    {JCPP, "JCPP", 3, :response, [1, 4]},
    {JCSA, "JCSA", 2, :request, [1, 3]},
    {JCUQ, "JCUQ", 1, :request, [2]},
    {JCUP, "JCUP", 1, :response, [2]},
    {JCMN, "JCMN", 1, :request, [2]},
    {JCMA, "JCMA", 1, :request, [2]},
    {JCMQ, "JCMQ", 1, :request, [2]},
    {JCMP, "JCMP", 1, :response, [2]}
  ]

  defp prefix({"79", cw}), do: ":79:/#{cw}/"
  defp prefix({tag, nil}), do: ":#{tag}:"

  defp sample(:flag), do: {"Y", true, "X"}
  defp sample(:date), do: {"20250917", ~D[2025-09-17], "20250230"}

  defp sample(:timestamp),
    do: {"20250917120000123456", ~N[2025-09-17 12:00:00.123456], "20250917"}

  defp sample(:unsigned_amount),
    do: {"GBP50000,00", %Money{currency: "GBP", amount: Decimal.new("50000.00")}, "GBPN10,00"}

  defp sample(:signed_quantity), do: {"N2500,50", Decimal.new("-2500.50"), "P2500,50"}
  defp sample({:decimal, _}), do: {"100000,", Decimal.new("100000"), "100000"}
  defp sample({:fixed_a, 3}), do: {"GBP", "GBP", "GB"}
  defp sample({:max_an, m}), do: {"BNK1", "BNK1", String.duplicate("A", m + 1)}
  defp sample({:max_x, m}), do: {"Main GBP CMA", "Main GBP CMA", String.duplicate("X", m + 1)}
  defp sample({:max_Y, _m}), do: {"CAP-01", "CAP-01", "lower"}

  defp sample({:enum, _b, vm}) do
    code = vm |> Map.keys() |> Enum.sort() |> hd()
    {code, code, "ZZZ"}
  end

  defp full_body(tpl) do
    Enum.map_reduce(tpl, %{}, fn {k, a, _p, t}, acc ->
      {w, v, _} = sample(t)
      {prefix(k) <> w, Map.put(acc, a, v)}
    end)
  end

  defp minimal_body(tpl) do
    Enum.flat_map_reduce(tpl, %{}, fn
      {k, a, :required, t}, acc ->
        {w, v, _} = sample(t)
        {[prefix(k) <> w], Map.put(acc, a, v)}

      {_k, a, _opt, _t}, acc ->
        {[], Map.put(acc, a, nil)}
    end)
  end

  test "parametric matrix across all 17 Chapter 8 templates" do
    assert length(@variants) == 17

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
      |> Enum.with_index()
      |> Enum.each(fn {{k, a, pres, ts}, idx} ->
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

        if pres == :optional_nullable do
          assert {:ok, nm} = FtDexParser.parse_sub_message(emp)
          assert Map.fetch!(nm, a) == nil
        else
          assert {:error, %Error{reason: :empty_field_value}} = FtDexParser.parse_sub_message(emp)
        end

        assert {:error, %Error{reason: :invalid_field_value}} =
                 FtDexParser.parse_sub_message(crlf(h ++ List.replace_at(fl, idx, pfx <> bad)))
      end)

      if fl != [] do
        assert {:error, %Error{reason: :duplicate_field}} =
                 FtDexParser.parse_sub_message(crlf(h ++ [hd(fl) | fl]))
      end

      assert {:error, %Error{reason: :unexpected_field}} =
               FtDexParser.parse_sub_message(crlf(h ++ fl ++ [":79:/UZZZ/X"]))
    end
  end

  test "CT0011 repo_limit version deltas (JCPN/JCPA v1 vs v2, JCPP v2 vs v3) and code tables" do
    base_jcpn = [":79:/UCAP/CAP1", ":79:/IBNK/BNK1", ":32E:GBP"]

    assert {:error, %Error{reason: :unexpected_field, field: ":79:/VRPL/"}} =
             FtDexParser.parse_sub_message(
               crlf(hdr("JCPN", 1, :request) ++ base_jcpn ++ [":79:/VRPL/100,"])
             )

    assert {:ok, %JCPN{repo_limit: rl}} =
             FtDexParser.parse_sub_message(
               crlf(hdr("JCPN", 2, :request) ++ base_jcpn ++ [":79:/VRPL/99999999999999,"])
             )

    assert rl == Decimal.new("99999999999999")

    assert {:ok, %JCPA{repo_limit: nil}} =
             FtDexParser.parse_sub_message(
               crlf(
                 hdr("JCPA", 2, :request) ++ [":79:/UCAP/CAP1", ":79:/IBNK/BNK1", ":79:/VRPL/"]
               )
             )

    base_jcpp = [
      ":79:/UCAP/CAP1",
      ":79:/IPRT/MEM1",
      ":79:/IBNK/BNK1",
      ":32E:GBP",
      ":79:/VSCL/100,",
      ":79:/VUSL/200,",
      ":79:/VCUR/N50,",
      ":79:/VRPV/GBP25,00",
      ":79:/CCPS/E",
      ":79:/EEFF/20250917",
      ":79:/VMSV/150,"
    ]

    assert {:ok, %JCPP{repo_limit: nil}} =
             FtDexParser.parse_sub_message(crlf(hdr("JCPP", 2, :response) ++ base_jcpp))

    assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/VRPL/"}} =
             FtDexParser.parse_sub_message(crlf(hdr("JCPP", 3, :response) ++ base_jcpp))

    assert map_size(CT0011.cap_statuses()) == 4
    assert map_size(CT0011.cma_statuses()) == 2
    assert CT0011.payment_types() == CT0020.payment_types()
  end

  test "1-byte streaming parity across all Chapter 8 templates" do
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
