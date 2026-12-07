defmodule FtDexParser.StreamTest do
  use ExUnit.Case, async: true

  alias FtDexParser.{Error, File, Header, RawSubMessage, Trailer}
  alias FtDexParser.Messages.{LPPP, LSDP, OAKP, OFTP, ONKP}

  defp crlf(lines), do: Enum.join(lines, "\r\n") <> "\r\n"

  defp chunk_every_bytes(bin, size) do
    for <<part::binary-size(^size) <- bin>>, into: [] do
      part
    end ++
      case rem(byte_size(bin), size) do
        0 -> []
        r -> [binary_part(bin, byte_size(bin) - r, r)]
      end
  end

  defp sample_response_file do
    crlf([
      ":79:/HSMT/ZHDR",
      ":79:/HVRN/001",
      ":79:/HMDE/L",
      ":79:/HSEQ/00000001",
      ":79:/HRSC/0010",
      ":79:/UFTQ/0003457",
      ":79:/IUSE/BARCGB22XXX",
      ":79:/UOPR/OP001",
      # 2: OFTP
      ":79:/HSMT/OFTP",
      ":79:/HVRN/001",
      ":79:/HMDE/L",
      ":79:/HSEQ/00000002",
      ":79:/HRSQ/00000000",
      ":79:/UFTQ/0003457",
      ":79:/SINP/20250917090000000000",
      ":79:/NFTS/3",
      ":79:/NFTI/0",
      ":79:/NFTU/1",
      # 3: ONKP (minimal, followed immediately by another message!)
      ":79:/HSMT/ONKP",
      ":79:/HVRN/001",
      ":79:/HMDE/L",
      ":79:/HSEQ/00000003",
      ":79:/HRSQ/00000002",
      ":79:/UFTQ/0003457",
      ":79:/HSEQ/00000002",
      ":79:/SPRC/20250917090001000000",
      ":79:/NEVT/501",
      ":79:/HSMT/ONKP",
      ":79:/HVRN/001",
      # 4: LPPP v2
      ":79:/HSMT/LPPP",
      ":79:/HVRN/002",
      ":79:/HMDE/L",
      ":79:/HSEQ/00000004",
      ":79:/HRSQ/00000003",
      ":79:/HFPI/REG01",
      ":79:/HDPI/REG01",
      ":79:/ITXN/PPP0001",
      ":35B:ISIN GB00B03MLX29",
      ":79:/NRRD/1",
      ":79:/SRUR/20250917090000123456",
      ":79:/ICPS/PRT02",
      ":79:/UCRA/",
      ":79:/IDPS/PRT01",
      ":79:/UDRA/        ",
      ":35A:150,25",
      ":20:TXREF-1",
      ":79:/STAK/20250917090100000000",
      ":79:/CRRS/R",
      ":79:/SVAL/20250917090000000000",
      ":79:/CTXT/DEL",
      ":79:/VG1U/100,25",
      ":79:/VG2U/50,",
      # 5: LSDP
      ":79:/HSMT/LSDP",
      ":79:/HVRN/001",
      ":79:/HMDE/L",
      ":79:/HSEQ/00000005",
      ":79:/HRSQ/00000004",
      ":79:/HFPI/REG01",
      ":79:/HDPI/REG01",
      ":79:/ITXN/DEP0001",
      ":35B:ISIN GB0010020041",
      ":79:/NRRD/1",
      ":79:/SRUR/20250917090000000000",
      ":79:/ICPS/PRT02",
      ":79:/UCRA/ACC2",
      ":35A:50,",
      ":79:/UDES/DES1",
      ":20:DEPREF1",
      ":79:/STAK/20250917090100000000",
      ":79:/CRRS/T",
      ":79:/CCLN/L",
      ":79:/FDMT/N",
      ":35E:CERT1",
      ":35F:",
      ":18A:1",
      ":18A:0",
      ":79:/CIVT/I",
      ":79:/MINV/Jane Doe",
      ":79:/ALN1/1 Main St",
      ":18A:1",
      # 6: Unknown message (ZZZZ)
      ":79:/HSMT/ZZZZ",
      ":79:/HVRN/001",
      ":79:/HMDE/L",
      ":79:/HSEQ/00000006",
      ":79:/HRSQ/00000005",
      ":79:/ITXN/TXN99",
      # 7: OAKP
      ":79:/HSMT/OAKP",
      ":79:/HVRN/001",
      ":79:/HMDE/L",
      ":79:/HSEQ/00000007",
      ":79:/HRSQ/00000006",
      ":79:/UFTQ/0003457",
      ":79:/HSEQ/00000006",
      ":79:/SPRC/20250917090005000000",
      # 8: ZTLR
      ":79:/HSMT/ZTLR",
      ":79:/HVRN/001",
      ":79:/HMDE/L",
      ":79:/HSEQ/00000008",
      ":79:/NFTC/00000008"
    ])
  end

  test "parse_stream/2 matches parse/2 across chunk sizes including 1-byte chunks" do
    raw = sample_response_file()
    {:ok, %File{header: h, messages: msgs, trailer: t}} = FtDexParser.parse(raw)
    expected = Enum.map([h | msgs] ++ [t], &{:ok, &1})

    for chunk_size <- [1, 2, 3, 7, 13, 64, 512, byte_size(raw) + 10] do
      chunks = ["" | chunk_every_bytes(raw, chunk_size)] ++ [""]
      assert Enum.to_list(FtDexParser.parse_stream(chunks)) == expected
    end

    assert [
             {:ok, %Header{}},
             {:ok, %OFTP{}},
             {:ok, %ONKP{sub_message_type: "ONKP"}},
             {:ok, %LPPP{}},
             {:ok, %LSDP{}},
             {:ok, %RawSubMessage{}},
             {:ok, %OAKP{}},
             {:ok, %Trailer{}}
           ] = expected
  end

  test "parse_stream/2 supports line_endings: :any across tiny chunk boundaries" do
    raw_lf =
      sample_response_file()
      |> String.replace("\r\n", "\n")
      |> String.trim_trailing("\n")

    {:ok, %File{header: h, messages: msgs, trailer: t}} =
      FtDexParser.parse(raw_lf, line_endings: :any)

    expected = Enum.map([h | msgs] ++ [t], &{:ok, &1})

    for chunk_size <- [1, 5, 17, 128] do
      chunks = chunk_every_bytes(raw_lf, chunk_size)
      assert Enum.to_list(FtDexParser.parse_stream(chunks, line_endings: :any)) == expected
    end
  end

  test "parse_stream/2 halts lazily on Stream.take and supports unknown_messages: :error" do
    raw = sample_response_file()
    taken = raw |> chunk_every_bytes(32) |> FtDexParser.parse_stream() |> Enum.take(3)
    assert [{:ok, %Header{}}, {:ok, %OFTP{}}, {:ok, %ONKP{}}] = taken

    events =
      raw
      |> chunk_every_bytes(37)
      |> FtDexParser.parse_stream(unknown_messages: :error)
      |> Enum.to_list()

    assert {:error, %Error{reason: :unsupported_message_type, item_number: 6, line: 81}} =
             List.last(events)

    assert length(events) == 6
  end

  test "parse_stream/2 reports accurate line numbers and halts on envelope/data errors" do
    # Empty stream
    assert [{:error, %Error{reason: :empty_input}}] = Enum.to_list(FtDexParser.parse_stream([]))
    assert [{:error, %Error{reason: :empty_input}}] = Enum.to_list(FtDexParser.parse_stream([""]))

    # Header only (missing trailer)
    hdr_only =
      crlf([
        ":79:/HSMT/ZHDR",
        ":79:/HVRN/001",
        ":79:/HMDE/L",
        ":79:/HSEQ/00000001",
        ":79:/UFTQ/0000001",
        ":79:/IUSE/UKUSER01",
        ":79:/UOPR/OP001"
      ])

    assert [{:error, %Error{reason: :missing_trailer, line: 7}}] =
             Enum.to_list(FtDexParser.parse_stream([hdr_only]))

    # Header + trailer only (missing data sub-messages)
    empty_env =
      hdr_only <>
        crlf([
          ":79:/HSMT/ZTLR",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000002",
          ":79:/NFTC/00000002"
        ])

    assert [{:ok, %Header{}}, {:error, %Error{reason: :missing_data_messages, line: 8}}] =
             Enum.to_list(FtDexParser.parse_stream(chunk_every_bytes(empty_env, 11)))

    # Mid-file ZTLR followed by another message
    mid_ztlr =
      hdr_only <>
        crlf([
          ":79:/HSMT/OFTQ",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000002",
          ":79:/HSMT/ZTLR",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000003",
          ":79:/NFTC/00000003",
          ":79:/HSMT/ZTLR",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000004",
          ":79:/NFTC/00000004"
        ])

    events = Enum.to_list(FtDexParser.parse_stream(chunk_every_bytes(mid_ztlr, 19)))
    assert {:error, %Error{reason: :unexpected_control_message, line: 12}} = List.last(events)

    # Error inside message #4 shifts line number to global file line
    bad_raw = String.replace(sample_response_file(), ":35A:150,25", ":35A:BADQTY")
    {:error, expected_err} = FtDexParser.parse(bad_raw)

    stream_events =
      bad_raw
      |> chunk_every_bytes(23)
      |> FtDexParser.parse_stream()
      |> Enum.to_list()

    assert {:error, %Error{reason: :invalid_field_value, field: ":35A:", line: line}} =
             List.last(stream_events)

    assert line == expected_err.line
  end

  test "stream_file/2 streams from disk and validates options eagerly" do
    assert_raise ArgumentError, fn -> FtDexParser.stream_file("x", chunk_size: 0) end
    assert_raise ArgumentError, fn -> FtDexParser.stream_file("x", line_endings: :bad) end
    assert_raise ArgumentError, fn -> FtDexParser.parse_stream([], unknown_messages: :bad) end

    raw = sample_response_file()
    tmp = Path.join(System.tmp_dir!(), "ft_dex_stream_#{System.unique_integer([:positive])}.dat")

    try do
      Elixir.File.write!(tmp, raw)
      items = tmp |> FtDexParser.stream_file(chunk_size: 64) |> Enum.to_list()
      assert length(items) == 8
      assert {:ok, %Header{}} = hd(items)
      assert {:ok, %Trailer{item_count: 8}} = List.last(items)
    after
      Elixir.File.rm(tmp)
    end
  end
end
