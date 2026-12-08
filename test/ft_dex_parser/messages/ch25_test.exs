defmodule FtDexParser.Messages.Ch25Test do
  @moduledoc """
  Coverage for Chapter 25 (File Changes — Template `CT0014`, `QFCQ` v023–v025).
  """

  use ExUnit.Case, async: true

  alias FtDexParser.{Error, File}
  alias FtDexParser.Messages.QFCQ

  defp crlf(ls), do: Enum.join(ls, "\r\n") <> "\r\n"

  defp hdr(ver, opts \\ []) do
    seq = Keyword.get(opts, :seq, "00000002")
    dir = Keyword.get(opts, :dir, :request)
    part? = Keyword.get(opts, :participant, false)

    [
      ":79:/HSMT/QFCQ",
      ":79:/HVRN/#{String.pad_leading(Integer.to_string(ver), 3, "0")}",
      ":79:/HMDE/L",
      ":79:/HSEQ/#{seq}"
    ] ++
      if(dir == :response, do: [":79:/HRSQ/#{seq}"], else: []) ++
      if(part?, do: [":79:/HFPI/PRT01", ":79:/HDPI/PRT01"], else: [])
  end

  defp zhdr do
    [
      ":79:/HSMT/ZHDR",
      ":79:/HVRN/001",
      ":79:/HMDE/L",
      ":79:/HSEQ/00000001",
      ":79:/UFTQ/0001111",
      ":79:/IUSE/BARCGB22XXX",
      ":79:/UOPR/OP01"
    ]
  end

  defp ztlr(n) do
    p = n |> Integer.to_string() |> String.pad_leading(8, "0")
    [":79:/HSMT/ZTLR", ":79:/HVRN/001", ":79:/HMDE/L", ":79:/HSEQ/#{p}", ":79:/NFTC/#{p}"]
  end

  test "parses QFCQ versions 23, 24, and 25 with all categories and optional time" do
    assert QFCQ.file_change_categories() == %{
             "D" => "Dynamic",
             "M" => "Money Market Instruments",
             "R" => "Registration",
             "S" => "Static"
           }

    for ver <- [23, 24, 25], cat <- ["D", "M", "R", "S"] do
      full = crlf(hdr(ver) ++ [":79:/CFCC/#{cat}", ":79:/TFCT/093015"])
      assert {:ok, %QFCQ{} = msg} = FtDexParser.parse_sub_message(full)
      assert {:ok, ^msg} = FtDexParser.parse_sub_message_fields(full)
      assert msg.header.version == ver
      assert msg.file_change_category == cat
      assert msg.file_change_time == ~T[09:30:15]

      minimal = crlf(hdr(ver) ++ [":79:/CFCC/#{cat}"])
      assert {:ok, %QFCQ{} = m} = FtDexParser.parse_sub_message(minimal)
      assert {:ok, ^m} = FtDexParser.parse_sub_message_fields(minimal)
      assert m.file_change_category == cat
      assert m.file_change_time == nil
    end
  end

  test "rejects invalid versions, direction, participant IDs, and body fields" do
    for bad_ver <- [1, 22, 26] do
      assert {:error, %Error{reason: :unsupported_version}} =
               FtDexParser.parse_sub_message(crlf(hdr(bad_ver) ++ [":79:/CFCC/S"]))
    end

    assert {:error, %Error{reason: :unexpected_item_response_number, field: ":79:/HRSQ/"}} =
             FtDexParser.parse_sub_message(crlf(hdr(25, dir: :response) ++ [":79:/CFCC/S"]))

    assert {:error, %Error{reason: :unexpected_field, field: ":79:/HDPI/"}} =
             FtDexParser.parse_sub_message(crlf(hdr(25, participant: true) ++ [":79:/CFCC/S"]))

    assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/CFCC/"}} =
             FtDexParser.parse_sub_message(crlf(hdr(25)))

    assert {:error, %Error{reason: :empty_field_value, field: ":79:/CFCC/"}} =
             FtDexParser.parse_sub_message(crlf(hdr(25) ++ [":79:/CFCC/"]))

    assert {:error, %Error{reason: :invalid_field_value, field: ":79:/CFCC/"}} =
             FtDexParser.parse_sub_message(crlf(hdr(25) ++ [":79:/CFCC/X"]))

    assert {:error, %Error{reason: :empty_field_value, field: ":79:/TFCT/"}} =
             FtDexParser.parse_sub_message(crlf(hdr(25) ++ [":79:/CFCC/S", ":79:/TFCT/"]))

    assert {:error, %Error{reason: :invalid_field_value, field: ":79:/TFCT/"}} =
             FtDexParser.parse_sub_message(crlf(hdr(25) ++ [":79:/CFCC/S", ":79:/TFCT/259999"]))

    assert {:error, %Error{reason: :duplicate_field, field: ":79:/CFCC/"}} =
             FtDexParser.parse_sub_message(crlf(hdr(25) ++ [":79:/CFCC/S", ":79:/CFCC/D"]))

    assert {:error, %Error{reason: :unexpected_field, field: ":79:/UZZZ/"}} =
             FtDexParser.parse_sub_message(crlf(hdr(25) ++ [":79:/CFCC/S", ":79:/UZZZ/1"]))
  end

  test "1-byte streaming parity across QFCQ v023-v025" do
    lines =
      [23, 24, 25]
      |> Enum.with_index(2)
      |> Enum.flat_map(fn {ver, idx} ->
        seq = idx |> Integer.to_string() |> String.pad_leading(8, "0")
        hdr(ver, seq: seq) ++ [":79:/CFCC/D", ":79:/TFCT/120000"]
      end)

    raw = crlf(zhdr() ++ lines ++ ztlr(5))
    assert {:ok, %File{header: h, messages: ms, trailer: t} = file} = FtDexParser.parse(raw)
    assert {:ok, ^file} = FtDexParser.parse_fields(raw)
    assert length(ms) == 3

    chunks = for <<b::binary-size(1) <- raw>>, do: b

    assert Enum.to_list(FtDexParser.parse_stream(chunks)) ==
             Enum.map([h | ms] ++ [t], &{:ok, &1})
  end
end
