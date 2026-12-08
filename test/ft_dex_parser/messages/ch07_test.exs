defmodule FtDexParser.Messages.Ch07Test do
  @moduledoc """
  Parametric and scenario coverage for all 21 Chapter 7 (Member Accounts)
  message types (24 versioned templates) across `CT0010`, `CT0068`, `CT0072`,
  `CT0073`, `CT0077`, `CT0078`, and `CT0208`.
  """

  use ExUnit.Case, async: true

  alias FtDexParser.{Error, File, Money}

  alias FtDexParser.Messages.{
    CT0007,
    CT0010,
    CT0020,
    IASA,
    IASP,
    IASQ,
    IDIA,
    IDIP,
    IDIQ,
    IMAA,
    IMAD,
    IMAN,
    IMAP,
    IMAQ,
    IMRP,
    IMRQ,
    INOA,
    INOP,
    INOQ,
    IVOA,
    IVOP,
    IVOQ,
    KVAP,
    KVAQ
  }

  defp crlf(lines), do: Enum.join(lines, "\r\n") <> "\r\n"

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
      [":79:/UFTQ/0000707", ":79:/IUSE/BARCGB22XXX", ":79:/UOPR/OP01"]
  end

  defp ztlr(n) do
    p = n |> Integer.to_string() |> String.pad_leading(8, "0")
    [":79:/HSMT/ZTLR", ":79:/HVRN/001", ":79:/HMDE/L", ":79:/HSEQ/#{p}", ":79:/NFTC/#{p}"]
  end

  @variants [
    {IMAN, "IMAN", 5, :request, [4, 6]},
    {IMAA, "IMAA", 5, :request, [4, 6]},
    {IMAD, "IMAD", 1, :request, [2]},
    {IMAQ, "IMAQ", 5, :request, [4, 6]},
    {IMAP, "IMAP", 5, :response, [4, 6]},
    {IMRQ, "IMRQ", 1, :request, [2]},
    {IMRP, "IMRP", 1, :response, [2]},
    {IDIQ, "IDIQ", 2, :request, [1, 4]},
    {IDIQ, "IDIQ", 3, :request, [1, 4]},
    {IDIP, "IDIP", 2, :response, [1, 4]},
    {IDIP, "IDIP", 3, :response, [1, 4]},
    {IDIA, "IDIA", 2, :request, [1, 4]},
    {IDIA, "IDIA", 3, :request, [1, 4]},
    {INOQ, "INOQ", 2, :request, [1, 3]},
    {INOP, "INOP", 2, :response, [1, 3]},
    {INOA, "INOA", 2, :request, [1, 3]},
    {IVOA, "IVOA", 1, :request, [2]},
    {IVOQ, "IVOQ", 1, :request, [2]},
    {IVOP, "IVOP", 1, :response, [2]},
    {KVAQ, "KVAQ", 1, :request, [2]},
    {KVAP, "KVAP", 1, :response, [2]},
    {IASQ, "IASQ", 1, :request, [2]},
    {IASP, "IASP", 1, :response, [2]},
    {IASA, "IASA", 1, :request, [2]}
  ]

  defp prefix({"79", cw}), do: ":79:/#{cw}/"
  defp prefix({tag, nil}), do: ":#{tag}:"

  defp sample(:flag), do: {"Y", true, "X"}
  defp sample(:date), do: {"20250917", ~D[2025-09-17], "20250230"}
  defp sample(:bic), do: {"BARCGB22XXX", "BARCGB22XXX", "BAD"}

  defp sample(:unsigned_amount),
    do: {"GBP1000,00", %Money{currency: "GBP", amount: Decimal.new("1000.00")}, "GBPN10,00"}

  defp sample({:fixed_a, n}),
    do: {String.duplicate("G", n), String.duplicate("G", n), String.duplicate("G", n + 1)}

  defp sample({:max_an, m}), do: {"A1", "A1", String.duplicate("A", m + 1)}
  defp sample({:max_s, m}), do: {"ACC1", "ACC1", "A" <> String.duplicate(" ", m)}
  defp sample({:max_x, m}), do: {"Desc 1", "Desc 1", String.duplicate("X", m + 1)}
  defp sample({:max_Y, _m}), do: {"CAP-01", "CAP-01", "lower"}

  defp sample({:enum, _b, vm}) do
    code = vm |> Map.keys() |> Enum.sort() |> hd()
    {code, code, "ZZZZZ"}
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

  test "parametric matrix across all 24 Chapter 7 templates" do
    assert length(@variants) == 24

    for {mod, type, ver, dir, bad_vers} <- @variants do
      tpl = mod.__template__(ver)
      h = hdr(type, ver, dir)
      {fl, fe} = full_body(tpl)
      bin = crlf(h ++ fl)

      assert {:ok, msg} = FtDexParser.parse_sub_message(bin)
      assert msg.__struct__ == mod
      assert {:ok, ^msg} = FtDexParser.parse_sub_message_fields(bin)

      for {a, e} <- fe, do: assert(Map.fetch!(msg, a) == e)

      {ml, me} = minimal_body(tpl)
      assert {:ok, mm} = FtDexParser.parse_sub_message(crlf(h ++ ml))
      assert {:ok, ^mm} = FtDexParser.parse_sub_message_fields(crlf(h ++ ml))
      for {a, e} <- me, do: assert(Map.fetch!(mm, a) == e)

      # All Ch. 7 messages require :79:/HDPI/
      assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/HDPI/"}} =
               FtDexParser.parse_sub_message(crlf(hdr(type, ver, dir, participant: false) ++ ml))

      wrong_dir = if dir == :request, do: :response, else: :request

      assert {:error, %Error{}} =
               FtDexParser.parse_sub_message(crlf(hdr(type, ver, wrong_dir) ++ ml))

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

      if fl != [] do
        assert {:error, %Error{reason: :duplicate_field}} =
                 FtDexParser.parse_sub_message(crlf(h ++ [hd(fl) | fl]))
      end

      assert {:error, %Error{reason: :unexpected_field}} =
               FtDexParser.parse_sub_message(crlf(h ++ fl ++ [":79:/UZZZ/X"]))
    end
  end

  test "IDIP/IDIA v2 vs v3 :79:/FOIS/ delta, IMRP non-nullable :83C:, and CT0010 code tables" do
    base = [":79:/ICSI/BARCGB22XXX", ":83C:        ", ":79:/CDIP/B"]

    assert {:ok, %IDIP{ois_indicator: nil, account_id: "        "}} =
             FtDexParser.parse_sub_message(crlf(hdr("IDIP", 2, :response) ++ base))

    assert {:error, %Error{reason: :unexpected_field, field: ":79:/FOIS/"}} =
             FtDexParser.parse_sub_message(
               crlf(hdr("IDIP", 2, :response) ++ base ++ [":79:/FOIS/Y"])
             )

    assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/FOIS/"}} =
             FtDexParser.parse_sub_message(crlf(hdr("IDIP", 3, :response) ++ base))

    assert {:ok, %IDIP{ois_indicator: false}} =
             FtDexParser.parse_sub_message(
               crlf(hdr("IDIP", 3, :response) ++ base ++ [":79:/FOIS/N"])
             )

    # IMRP marks ACCOUNT ID as Y (non-nullable)
    assert {:error, %Error{reason: :empty_field_value, field: ":83C:"}} =
             FtDexParser.parse_sub_message(
               crlf(hdr("IMRP", 1, :response) ++ [":79:/IPRT/MEM01", ":83C:", ":79:/CMAS/E"])
             )

    assert map_size(CT0010.tax_statuses()) == 3
    assert map_size(CT0010.account_categories()) == 16
    assert map_size(CT0010.account_types()) == 1
    assert map_size(CT0010.account_statuses()) == 4
    assert map_size(CT0010.deletion_statuses()) == 4
    assert map_size(CT0010.deletion_failure_reasons()) == 9
    assert map_size(CT0010.csdr_account_types()) == 3
    assert map_size(CT0010.direct_input_indicators()) == 4
    assert map_size(CT0010.voting_option_statuses()) == 3
    assert CT0010.reporting_firm_code_types() == CT0007.reporting_firm_code_types()
    assert CT0010.transaction_report_markers() == CT0020.transaction_report_markers()
  end

  test "1-byte streaming parity across all Chapter 7 request and response variants" do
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
