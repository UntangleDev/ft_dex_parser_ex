defmodule FtDexParser.Messages.Ch16Test do
  @moduledoc """
  Parametric and scenario coverage for all 10 Chapter 16 (Cash Positions and
  Cash Postings) message types (12 versioned templates) across `CT0006` and
  `CT0013`.
  """

  use ExUnit.Case, async: true

  alias FtDexParser.{Error, File, Money}

  alias FtDexParser.Messages.{
    ASMP,
    CBPP,
    CBPQ,
    CCPP,
    CCPQ,
    CMPP,
    CMPQ,
    CT0018,
    CT0020,
    EBPP,
    EBPQ,
    ECPP,
    ECPQ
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
      [":79:/UFTQ/0001616", ":79:/IUSE/BARCGB22XXX", ":79:/UOPR/OP01"]
  end

  defp ztlr(n) do
    p = n |> Integer.to_string() |> String.pad_leading(8, "0")
    [":79:/HSMT/ZTLR", ":79:/HVRN/001", ":79:/HMDE/L", ":79:/HSEQ/#{p}", ":79:/NFTC/#{p}"]
  end

  @variants [
    {CCPQ, "CCPQ", 2, :request, :optional, [1, 3]},
    {CCPP, "CCPP", 2, :response, :optional, [1, 3]},
    {CMPQ, "CMPQ", 2, :request, :required, [1, 3]},
    {CMPP, "CMPP", 2, :response, :required, [1, 3]},
    {CBPQ, "CBPQ", 1, :request, :required, [2]},
    {CBPP, "CBPP", 1, :response, :required, [2]},
    {EBPQ, "EBPQ", 2, :request, :required, [1, 3]},
    {EBPP, "EBPP", 2, :response, :required, [1, 3]},
    {ECPQ, "ECPQ", 1, :request, :required, [3]},
    {ECPQ, "ECPQ", 2, :request, :required, [3]},
    {ECPP, "ECPP", 1, :response, :required, [3]},
    {ECPP, "ECPP", 2, :response, :required, [3]}
  ]

  defp prefix({"79", cw}), do: ":79:/#{cw}/"
  defp prefix({tag, nil}), do: ":#{tag}:"

  defp sample(:date), do: {"20250917", ~D[2025-09-17], "20250230"}

  defp sample(:timestamp),
    do: {"20250917143000123456", ~N[2025-09-17 14:30:00.123456], "20250917"}

  defp sample(:signed_amount),
    do: {"GBPN12500,50", %Money{currency: "GBP", amount: Decimal.new("-12500.50")}, "GB12,50"}

  defp sample(:unsigned_amount),
    do: {"GBP50000,00", %Money{currency: "GBP", amount: Decimal.new("50000.00")}, "GBPN50,00"}

  defp sample({:fixed_a, 3}), do: {"GBP", "GBP", "GB"}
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

  test "parametric matrix across all 12 Chapter 16 templates" do
    assert length(@variants) == 12

    for {mod, type, ver, dir, pm, bad_vers} <- @variants do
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

      no_p = crlf(hdr(type, ver, dir, participant: false) ++ ml)

      case pm do
        :optional ->
          assert {:ok, npm} = FtDexParser.parse_sub_message(no_p)
          assert npm.header.data_participant_id == nil
          assert {:ok, ^npm} = FtDexParser.parse_sub_message_fields(no_p)

        :required ->
          assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/HDPI/"}} =
                   FtDexParser.parse_sub_message(no_p)
      end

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

        assert {:error, %Error{reason: :invalid_field_value}} =
                 FtDexParser.parse_sub_message(crlf(h ++ List.replace_at(fl, idx, pfx <> bad)))
      end)

      assert {:error, %Error{reason: :duplicate_field}} =
               FtDexParser.parse_sub_message(crlf(h ++ [hd(fl) | fl]))

      assert {:error, %Error{reason: :unexpected_field}} =
               FtDexParser.parse_sub_message(crlf(h ++ fl ++ [":79:/UZZZ/X"]))
    end
  end

  test "ECPP v1 vs v2 :79:/CTXT/, zero netted consideration, and delegated enum helpers" do
    core = [
      ":79:/IPRT/MEM01",
      ":79:/CPYT/C",
      ":32B:GBP0,00",
      ":79:/CCMT/A",
      ":23:DEBIT",
      ":79:/SVAL/20250917160000000001",
      ":83C:        ",
      ":79:/ITXN/TXN0000000000001"
    ]

    assert {:ok,
            %ECPP{
              consideration: %Money{currency: "GBP", amount: amt},
              account_id: "        ",
              transaction_type: nil
            }} =
             FtDexParser.parse_sub_message(crlf(hdr("ECPP", 1, :response) ++ core))

    assert amt == Decimal.new("0.00")

    assert {:error, %Error{reason: :unexpected_field, field: ":79:/CTXT/"}} =
             FtDexParser.parse_sub_message(
               crlf(hdr("ECPP", 1, :response) ++ core ++ [":79:/CTXT/DEL"])
             )

    assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/CTXT/"}} =
             FtDexParser.parse_sub_message(crlf(hdr("ECPP", 2, :response) ++ core))

    assert {:ok, %ECPP{transaction_type: "DEL"}} =
             FtDexParser.parse_sub_message(
               crlf(hdr("ECPP", 2, :response) ++ core ++ [":79:/CTXT/DEL"])
             )

    assert ECPP.payment_types() == CT0020.payment_types()
    assert ECPP.cash_movement_types() == CT0020.cash_movement_types()
    assert ECPP.debit_or_credit_values() == ASMP.debit_or_credit_values()
    assert ECPP.transaction_types() == CT0018.transaction_types()
  end

  test "1-byte streaming parity across Chapter 16" do
    for {resp?, dir} <- [{false, :request}, {true, :response}] do
      vs = Enum.filter(@variants, fn {_, _, _, d, _, _} -> d == dir end)

      lines =
        vs
        |> Enum.with_index(2)
        |> Enum.flat_map(fn {{mod, type, ver, d, pm, _}, idx} ->
          seq = idx |> Integer.to_string() |> String.pad_leading(8, "0")
          part? = pm == :required or rem(idx, 2) == 0
          {body, _} = full_body(mod.__template__(ver))
          hdr(type, ver, d, seq: seq, rsq: seq, participant: part?) ++ body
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
