defmodule FtDexParser.Messages.Ch18Test do
  @moduledoc """
  Parametric and scenario coverage for all 8 Chapter 18 (Open Balances and Open
  Transactions) message types (10 versioned templates) across `CT0037`,
  `CT0038`, and `CT0039`.
  """

  use ExUnit.Case, async: true

  alias FtDexParser.{Error, File, Money}
  alias FtDexParser.Messages.{AOTP, AOTQ, AUTP, AUTQ, BOCP, BOCQ, BOSP, BOSQ}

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
      [":79:/UFTQ/0001818", ":79:/IUSE/BARCGB22XXX", ":79:/UOPR/OP01"]
  end

  defp ztlr(n) do
    p = n |> Integer.to_string() |> String.pad_leading(8, "0")
    [":79:/HSMT/ZTLR", ":79:/HVRN/001", ":79:/HMDE/L", ":79:/HSEQ/#{p}", ":79:/NFTC/#{p}"]
  end

  @variants [
    {BOSQ, "BOSQ", 1, :request, [2]},
    {BOSP, "BOSP", 1, :response, [2]},
    {BOCQ, "BOCQ", 1, :request, [2]},
    {BOCP, "BOCP", 1, :response, [2]},
    {AOTQ, "AOTQ", 1, :request, [2]},
    {AOTP, "AOTP", 1, :response, [2]},
    {AUTQ, "AUTQ", 1, :request, [3]},
    {AUTQ, "AUTQ", 2, :request, [3]},
    {AUTP, "AUTP", 1, :response, [3]},
    {AUTP, "AUTP", 2, :response, [3]}
  ]

  defp prefix({"79", cw}), do: ":79:/#{cw}/"
  defp prefix({tag, nil}), do: ":#{tag}:"

  defp sample(:flag), do: {"Y", true, "X"}
  defp sample(:date), do: {"20250917", ~D[2025-09-17], "20250230"}
  defp sample(:isin), do: {"ISIN GB00B03MLX29", "GB00B03MLX29", "GB00B03MLX29"}

  defp sample(:unsigned_amount),
    do: {"GBP25000,50", %Money{currency: "GBP", amount: Decimal.new("25000.50")}, "GBPN10,00"}

  defp sample({:decimal, _}), do: {"1000,25", Decimal.new("1000.25"), "1000"}
  defp sample({:max_an, m}), do: {"AB12", "AB12", String.duplicate("A", m + 1)}
  defp sample({:max_s, m}), do: {"ACC1", "ACC1", "A" <> String.duplicate(" ", m)}
  defp sample({:max_Q, _m}), do: {"REF/2025:1", "REF/2025:1", "/BADREF"}

  defp sample({:enum, _b, vm}) do
    code = vm |> Map.keys() |> Enum.sort() |> hd()
    {code, code, "INVALID"}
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

      {k, a, :required_nullable, _t}, acc ->
        {[prefix(k)], Map.put(acc, a, nil)}

      {_k, a, _opt, _t}, acc ->
        {[], Map.put(acc, a, nil)}
    end)
  end

  test "parametric matrix across all 10 Chapter 18 templates" do
    assert length(@variants) == 10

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

        if pres in [:required, :required_nullable] do
          assert {:error, %Error{reason: :missing_mandatory_field}} =
                   FtDexParser.parse_sub_message(wo)
        else
          assert {:ok, om} = FtDexParser.parse_sub_message(wo)
          assert Map.fetch!(om, a) == nil
        end

        emp = crlf(h ++ List.replace_at(fl, idx, pfx))

        if pres in [:required_nullable, :optional_nullable] do
          assert {:ok, nm} = FtDexParser.parse_sub_message(emp)
          assert Map.fetch!(nm, a) == nil
        else
          assert {:error, %Error{reason: :empty_field_value}} = FtDexParser.parse_sub_message(emp)
        end

        if ts == {:max_s, 8} do
          sp = "        "

          assert {:ok, sm} =
                   FtDexParser.parse_sub_message(crlf(h ++ List.replace_at(fl, idx, pfx <> sp)))

          assert Map.fetch!(sm, a) == sp
        end

        assert {:error, %Error{reason: :invalid_field_value}} =
                 FtDexParser.parse_sub_message(crlf(h ++ List.replace_at(fl, idx, pfx <> bad)))
      end)

      assert {:error, %Error{reason: :duplicate_field}} =
               FtDexParser.parse_sub_message(crlf(h ++ [hd(fl) | fl]))

      assert {:error, %Error{reason: :unexpected_field}} =
               FtDexParser.parse_sub_message(crlf(h ++ fl ++ [":79:/UZZZ/X"]))
    end
  end

  test "1-byte streaming parity across Chapter 18" do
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
