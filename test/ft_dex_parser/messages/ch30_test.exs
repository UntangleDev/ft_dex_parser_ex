defmodule FtDexParser.Messages.Ch30Test do
  @moduledoc """
  Parametric and scenario coverage for all 5 Chapter 30 (Transaction Report
  Messages) types across `CT0209`, `CT0210`, `CT0211`, `CT0212`, and `CT0213`.
  """

  use ExUnit.Case, async: true

  alias FtDexParser.{Error, File, Money}
  alias FtDexParser.Messages.{ARSP, ARSQ, ATRD, ATRP, ATRQ, CT0007, CT0020, CT0212}
  alias FtDexParser.Messages.CT0212.Selection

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
    {ATRQ, "ATRQ", 1, :request, [2]},
    {ATRP, "ATRP", 1, :response, [2]},
    {ATRD, "ATRD", 1, :request, [2]},
    {ARSQ, "ARSQ", 1, :request, [2]},
    {ARSP, "ARSP", 1, :response, [2]}
  ]

  defp prefix({"79", cw}), do: ":79:/#{cw}/"
  defp prefix({tag, nil}), do: ":#{tag}:"

  defp sample(:date), do: {"20250917", ~D[2025-09-17], "20250230"}
  defp sample(:time), do: {"143015", ~T[14:30:15], "259999"}

  defp sample(:timestamp),
    do: {"20250917143015123456", ~N[2025-09-17 14:30:15.123456], "20250917"}

  defp sample(:isin), do: {"ISIN GB00B03MLX29", "GB00B03MLX29", "GB00B03MLX29"}

  defp sample(:unsigned_amount),
    do: {"GBP125,50", %Money{currency: "GBP", amount: Decimal.new("125.50")}, "GBPN10,00"}

  defp sample({:decimal, 15}), do: {"5000,25", Decimal.new("5000.25"), "5000.25"}

  defp sample({:fixed_decimal, 13, 5}),
    do: {"100,12500", Decimal.new("100.12500"), "12345678901234,0"}

  defp sample({:signed_fixed_decimal, 13, 5}),
    do: {"N42,50000", Decimal.new("-42.50000"), "-42,5"}

  defp sample({:fixed_a, n}),
    do: {String.duplicate("G", n), String.duplicate("G", n), String.duplicate("G", n + 1)}

  defp sample({:fixed_an, n}), do: {String.duplicate("A", n), String.duplicate("A", n), "a"}
  defp sample({:max_an, m}), do: {"AB1", "AB1", String.duplicate("A", m + 1)}
  defp sample({:max_s, m}), do: {"ACC1", "ACC1", "A" <> String.duplicate(" ", m)}
  defp sample({:max_x, m}), do: {"Client 1", "Client 1", String.duplicate("X", m + 1)}
  defp sample({:max_y, m}), do: {"2025-09", "2025-09", String.duplicate("Y", m + 1)}
  defp sample({:max_Y, m}), do: {"XLON", "XLON", String.duplicate("Y", m + 1)}
  defp sample({:max_Q, _m}), do: {"REF/2025:1", "REF/2025:1", "/BADREF"}

  defp sample({:enum, _b, vm}) do
    code = vm |> Map.keys() |> Enum.sort() |> hd()
    {code, code, "ZZZZZ"}
  end

  defp cast_item(attr, m) do
    case Map.fetch!(CT0212.block_configs(), attr) do
      {:struct, mod} -> struct!(mod, m)
      {:unwrap, key} -> Map.fetch!(m, key)
    end
  end

  defp full_body(tpl) do
    Enum.flat_map_reduce(tpl, %{}, fn
      {:block, battr, _min, itpl}, acc ->
        {ls, m} =
          Enum.map_reduce(itpl, %{}, fn {k, a, _p, t}, ma ->
            {w, v, _} = sample(t)
            {prefix(k) <> w, Map.put(ma, a, v)}
          end)

        {ls ++ [":18A:1"], Map.put(acc, battr, [cast_item(battr, m)])}

      {k, a, _p, t}, acc ->
        {w, v, _} = sample(t)
        {[prefix(k) <> w], Map.put(acc, a, v)}
    end)
  end

  defp minimal_body(tpl) do
    Enum.flat_map_reduce(tpl, %{}, fn
      {:block, battr, 0, _itpl}, acc ->
        {[":18A:0"], Map.put(acc, battr, [])}

      {:block, battr, 1, itpl}, acc ->
        {ls, m} =
          Enum.map_reduce(itpl, %{}, fn {k, a, :required, t}, ma ->
            {w, v, _} = sample(t)
            {prefix(k) <> w, Map.put(ma, a, v)}
          end)

        {ls ++ [":18A:1"], Map.put(acc, battr, [cast_item(battr, m)])}

      {k, a, :required, t}, acc ->
        {w, v, _} = sample(t)
        {[prefix(k) <> w], Map.put(acc, a, v)}

      {_k, a, _opt, _t}, acc ->
        {[], Map.put(acc, a, nil)}
    end)
  end

  test "parametric matrix across all 5 Chapter 30 templates" do
    assert length(@variants) == 5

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
          |> Enum.each(fn {{k, _a, _p, ts}, idx} ->
            pfx = prefix(k)
            {_, _, bad} = sample(ts)

            assert {:error, %Error{reason: :empty_field_value}} =
                     FtDexParser.parse_sub_message(crlf(h ++ List.replace_at(fl, idx, pfx)))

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

          if pres == :required do
            assert {:error, %Error{reason: :missing_mandatory_field}} =
                     FtDexParser.parse_sub_message(wo)
          else
            assert {:ok, om} = FtDexParser.parse_sub_message(wo)
            assert Map.fetch!(om, a) == nil
          end

          assert {:error, %Error{reason: :empty_field_value}} =
                   FtDexParser.parse_sub_message(crlf(h ++ List.replace_at(fl, idx, pfx)))

          assert {:error, %Error{reason: :invalid_field_value}} =
                   FtDexParser.parse_sub_message(crlf(h ++ List.replace_at(fl, idx, pfx <> bad)))

          idx + 1
      end)

      if match?({:block, _, _, _}, hd(tpl)) do
        # First line starts a new block occurrence; duplicate the second field instead.
        assert {:error, %Error{reason: :missing_mandatory_field}} =
                 FtDexParser.parse_sub_message(crlf(h ++ [hd(fl) | fl]))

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

  test "ATRP signed unit_price, FCA y-set date/time strings, non-nullable :83C:, and unwrapped errors" do
    base =
      hdr("ATRP", 1, :response) ++
        [
          ":79:/ITRN/TRN-2025-0001",
          ":79:/CFRT/N",
          ":79:/CTRP/Y",
          ":79:/ECDT/20250917",
          ":79:/SSCH/20250917143015123456"
        ]

    raw =
      crlf(
        base ++
          [
            ":79:/EFTD/2025-09-17",
            ":79:/TFTT/14:30:00",
            ":79:/EMED/2030-12-31",
            ":79:/VUTP/N1234567890123,12345",
            ":83C:        ",
            ":79:/DRVE/Missing counterparty BIC",
            ":79:/DRVE/Invalid venue MIC",
            ":79:/DRVE/Unit price out of range",
            ":18A:3"
          ]
      )

    assert {:ok, %ATRP{} = msg} = FtDexParser.parse_sub_message(raw)
    assert {:ok, ^msg} = FtDexParser.parse_sub_message_fields(raw)
    assert msg.fca_trading_date == "2025-09-17"
    assert msg.fca_trading_time == "14:30:00"
    assert msg.maturity_exercise_delivery_date == "2030-12-31"
    assert msg.unit_price == Decimal.new("-1234567890123.12345")
    assert msg.unit_price.sign == -1
    assert msg.account_id == "        "

    assert msg.report_validation_errors == [
             "Missing counterparty BIC",
             "Invalid venue MIC",
             "Unit price out of range"
           ]

    # Positive unit_price and zero validation errors
    pos_raw = crlf(base ++ [":79:/VUTP/42,5", ":18A:0"])
    assert {:ok, %ATRP{} = pos} = FtDexParser.parse_sub_message(pos_raw)
    assert {:ok, ^pos} = FtDexParser.parse_sub_message_fields(pos_raw)
    assert pos.unit_price == Decimal.new("42.5")
    assert pos.unit_price.sign == 1
    assert pos.report_validation_errors == []

    # Negative zero preserves wire sign and scale
    neg_zero_raw = crlf(base ++ [":79:/VUTP/N0,00", ":18A:0"])
    assert {:ok, %ATRP{unit_price: nz} = nzm} = FtDexParser.parse_sub_message(neg_zero_raw)
    assert {:ok, ^nzm} = FtDexParser.parse_sub_message_fields(neg_zero_raw)
    assert nz == Decimal.new(-1, 0, -2)

    # Rejects IA-style minus sign and integer overflow on :79:/VUTP/
    for bad <- ["-42,5", "P42,5", "12345678901234,0", "42,123456", "N"] do
      assert {:error, %Error{reason: :invalid_field_value, field: ":79:/VUTP/"}} =
               FtDexParser.parse_sub_message(crlf(base ++ [":79:/VUTP/#{bad}", ":18A:0"]))
    end

    # :83C: is O (non-nullable) on ATRP
    assert {:error, %Error{reason: :empty_field_value, field: ":83C:"}} =
             FtDexParser.parse_sub_message(crlf(base ++ [":83C:", ":18A:0"]))
  end

  test "ATRQ multiple selections and CT0212 code tables" do
    atrq_raw =
      crlf(
        hdr("ATRQ", 1, :request) ++
          [
            ":79:/ITRN/TRN-001",
            ":79:/CFRT/N",
            ":79:/ITRN/TRN-002",
            ":79:/CFRT/C",
            ":18A:2"
          ]
      )

    assert {:ok, %ATRQ{selections: [s1, s2]} = msg} = FtDexParser.parse_sub_message(atrq_raw)
    assert {:ok, ^msg} = FtDexParser.parse_sub_message_fields(atrq_raw)
    assert s1 == %Selection{transaction_reference_number: "TRN-001", fca_report_status: "N"}
    assert s2 == %Selection{transaction_reference_number: "TRN-002", fca_report_status: "C"}

    assert map_size(CT0212.fca_report_statuses()) == 2
    assert map_size(CT0212.transaction_report_statuses()) == 9
    assert map_size(CT0212.fca_buy_sell_indicators()) == 2
    assert map_size(CT0212.trading_capacities()) == 4
    assert map_size(CT0212.instrument_identifier_types()) == 2
    assert map_size(CT0212.fca_instrument_types()) == 5
    assert map_size(CT0212.derivative_types()) == 7
    assert map_size(CT0212.put_call_identifiers()) == 2
    assert map_size(CT0212.counterparty_code_types()) == 3
    assert map_size(CT0212.client_code_types()) == 3
    assert CT0212.reporting_firm_code_types() == CT0007.reporting_firm_code_types()
    assert CT0212.dealing_capacities() == CT0020.dealing_capacities()
  end

  test "1-byte streaming parity across Chapter 30" do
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
