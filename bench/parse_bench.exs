alias FtDexParser.Field

pad = fn n, width -> n |> Integer.to_string() |> String.pad_leading(width, "0") end
crlf = fn lines -> Enum.join(lines, "\r\n") <> "\r\n" end

lppp_v1_lines = fn seq ->
  [
    ":79:/HSMT/LPPP",
    ":79:/HVRN/001",
    ":79:/HMDE/L",
    ":79:/HSEQ/#{pad.(seq, 8)}",
    ":79:/HRSQ/00000002",
    ":79:/HFPI/REG01",
    ":79:/HDPI/REG01",
    ":79:/ITXN/TXN#{pad.(seq, 13)}",
    ":35B:ISIN GB0010020041",
    ":79:/NRRD/1",
    ":79:/SRUR/20250917090000123456",
    ":79:/ICPS/PRT02",
    ":79:/UCRA/CRACCT01",
    ":79:/IDPS/PRT01",
    ":79:/UDRA/DBACCT01",
    ":35A:26000,",
    ":79:/STAK/20250917090100000000",
    ":79:/CRRS/T",
    ":79:/SVAL/20250917085959500000",
    ":79:/CTXT/DEL"
  ]
end

lppp_v2_lines = fn seq ->
  [
    ":79:/HSMT/LPPP",
    ":79:/HVRN/002",
    ":79:/HMDE/L",
    ":79:/HSEQ/#{pad.(seq, 8)}",
    ":79:/HRSQ/00000002",
    ":79:/HFPI/REG01",
    ":79:/HDPI/REG01",
    ":79:/ITXN/TXN#{pad.(seq, 13)}",
    ":35B:ISIN GB00B03MLX29",
    ":79:/NRRD/0002",
    ":79:/SRUR/20250917090000123456",
    ":79:/ICPS/PRT02",
    ":79:/UCRA/MEM00002",
    ":79:/CNDC/GB",
    ":79:/IDPS/PRT01",
    ":79:/UDRA/MEM00001",
    ":79:/CNDD/IE",
    ":35A:1500,7500",
    ":32B:GBP55000,00",
    ":79:/IBRK/BRK01",
    ":79:/SCIR/20250917085958000001",
    ":20:TRANSREF-01/A",
    ":79:/STAK/20250917090100000000",
    ":79:/EREG/20250917",
    ":79:/TREG/091530",
    ":79:/SRES/20250917091531654321",
    ":79:/CRRS/R",
    ":79:/SVAL/20250917085959500000",
    ":79:/CTXT/DEL",
    ":79:/VG1U/1000,2500",
    ":79:/VG2U/500,5000",
    ":79:/UCPR/CREDIT-REF-01",
    ":79:/UDPR/DEBIT-REF-01"
  ]
end

lsdp_lines = fn seq ->
  [
    ":79:/HSMT/LSDP",
    ":79:/HVRN/001",
    ":79:/HMDE/L",
    ":79:/HSEQ/#{pad.(seq, 8)}",
    ":79:/HRSQ/00000002",
    ":79:/HFPI/REG01",
    ":79:/HDPI/REG01",
    ":79:/ITXN/DEP#{pad.(seq, 13)}",
    ":35B:ISIN GB00B03MLX29",
    ":79:/NRRD/1",
    ":79:/SRUR/20250917090000123456",
    ":79:/ICPS/PRT02",
    ":79:/UCRA/MEM00002",
    ":35A:5000,50",
    ":79:/UDES/CERTDES1",
    ":20:DEPREF-001",
    ":79:/STAK/20250917090100000000",
    ":79:/CRRS/R",
    ":79:/CCLN/L",
    ":79:/FDMT/N",
    ":35E:CERT0001",
    ":35F:FOLIO-001",
    ":35E:CERT0002",
    ":35F:FOLIO-002",
    ":18A:2",
    ":79:/VCSQ/3000,",
    ":79:/VCSQ/2000,50",
    ":18A:2",
    ":79:/CIVT/C",
    ":79:/MINV/Acme Nominees Ltd",
    ":79:/ALN1/1 Bishopsgate",
    ":79:/ALN2/Floor 12",
    ":79:/APCD/EC2N 3AQ",
    ":79:/ACTY/GB",
    ":18A:1"
  ]
end

onkp_lines = fn seq ->
  [
    ":79:/HSMT/ONKP",
    ":79:/HVRN/001",
    ":79:/HMDE/L",
    ":79:/HSEQ/#{pad.(seq, 8)}",
    ":79:/HRSQ/00000002",
    ":79:/HFPI/REG01",
    ":79:/HDPI/REG01",
    ":79:/UFTQ/0003457",
    ":79:/HSEQ/00000002",
    ":79:/SPRC/20250917090100000000",
    ":79:/NEVT/902",
    ":79:/UPAR/Invalid ISIN",
    ":79:/HSMT/LRRA",
    ":79:/HVRN/001",
    ":79:/ITAG/:35B:",
    ":18A:1"
  ]
end

wrap_file = fn msg_lists ->
  total = length(msg_lists) + 2

  header = [
    ":79:/HSMT/ZHDR",
    ":79:/HVRN/001",
    ":79:/HMDE/L",
    ":79:/HSEQ/00000001",
    ":79:/HRSC/0010",
    ":79:/UFTQ/0003457",
    ":79:/IUSE/BARCGB22XXX",
    ":79:/UOPR/OP001"
  ]

  trailer = [
    ":79:/HSMT/ZTLR",
    ":79:/HVRN/001",
    ":79:/HMDE/L",
    ":79:/HSEQ/#{pad.(total, 8)}",
    ":79:/NFTC/#{pad.(total, 8)}"
  ]

  crlf.(header ++ List.flatten(msg_lists) ++ trailer)
end

single_lppp_v1 = crlf.(lppp_v1_lines.(2))
single_lppp_v2 = crlf.(lppp_v2_lines.(2))
single_lsdp = crlf.(lsdp_lines.(2))
single_onkp = crlf.(onkp_lines.(2))

mixed_small =
  wrap_file.(
    [
      [
        ":79:/HSMT/OFTP",
        ":79:/HVRN/001",
        ":79:/HMDE/L",
        ":79:/HSEQ/00000002",
        ":79:/HRSQ/00000000",
        ":79:/UFTQ/0003457",
        ":79:/SINP/20250917090000000000",
        ":79:/NFTS/13",
        ":79:/NFTI/0",
        ":79:/NFTU/1"
      ],
      [
        ":79:/HSMT/LCRP",
        ":79:/HVRN/001",
        ":79:/HMDE/L",
        ":79:/HSEQ/00000003",
        ":79:/HRSQ/00000002",
        ":79:/HFPI/REG01",
        ":79:/HDPI/REG01",
        ":35B:ISIN GB00B03MLX29",
        ":79:/SCIR/20250917085958000001",
        ":79:/NRUR/10"
      ]
    ] ++
      Enum.map(4..13, lppp_v2_lines) ++
      Enum.map(14..15, lsdp_lines) ++
      [onkp_lines.(16)]
  )

batch_1k = wrap_file.(Enum.map(2..1001, lppp_v2_lines))
{:ok, batch_1k_fields} = Field.tokenize(batch_1k)
batch_5k = wrap_file.(Enum.map(2..5001, lppp_v2_lines))

chunk_64k = fn bin ->
  Stream.unfold(bin, fn
    <<>> -> nil
    <<part::binary-size(65_536), rest::binary>> -> {part, rest}
    tail -> {tail, <<>>}
  end)
  |> Enum.to_list()
end

batch_1k_chunks = chunk_64k.(batch_1k)
batch_5k_chunks = chunk_64k.(batch_5k)

IO.puts("""
Payload sizes:
  single LPPP v1 : #{byte_size(single_lppp_v1)} B
  single LPPP v2 : #{byte_size(single_lppp_v2)} B
  single LSDP    : #{byte_size(single_lsdp)} B
  single ONKP    : #{byte_size(single_onkp)} B
  mixed (15 msg) : #{Float.round(byte_size(mixed_small) / 1024, 1)} KiB
  batch 1k LPPP2 : #{Float.round(byte_size(batch_1k) / 1024, 1)} KiB
  batch 5k LPPP2 : #{Float.round(byte_size(batch_5k) / 1024 / 1024, 2)} MiB
""")

IO.puts("=== Single sub-message parsing ===")

Benchee.run(
  %{
    "LPPP v1 (minimal)" => fn -> {:ok, _} = FtDexParser.parse_sub_message(single_lppp_v1) end,
    "LPPP v2 (full)" => fn -> {:ok, _} = FtDexParser.parse_sub_message(single_lppp_v2) end,
    "LSDP (3 blocks)" => fn -> {:ok, _} = FtDexParser.parse_sub_message(single_lsdp) end,
    "ONKP (full)" => fn -> {:ok, _} = FtDexParser.parse_sub_message(single_onkp) end
  },
  warmup: 1,
  time: 3,
  memory_time: 1,
  print: [fast_warning: false]
)

IO.puts("\n=== File parsing & 1k stage breakdown ===")

Benchee.run(
  %{
    "mixed file (15 msgs)" => fn -> {:ok, _} = FtDexParser.parse(mixed_small) end,
    "1k LPPP v2: tokenize only" => fn -> {:ok, _} = Field.tokenize(batch_1k) end,
    "1k LPPP v2: split only" => fn -> {:ok, _} = Field.split_sub_messages(batch_1k_fields) end,
    "1k LPPP v2: full parse" => fn -> {:ok, _} = FtDexParser.parse(batch_1k) end,
    "1k LPPP v2: stream (discard)" => fn ->
      batch_1k_chunks
      |> FtDexParser.parse_stream()
      |> Enum.each(fn {:ok, _} -> :ok end)
    end,
    "5k LPPP v2: full parse" => fn -> {:ok, _} = FtDexParser.parse(batch_5k) end,
    "5k LPPP v2: stream (discard)" => fn ->
      batch_5k_chunks
      |> FtDexParser.parse_stream()
      |> Enum.each(fn {:ok, _} -> :ok end)
    end
  },
  warmup: 1,
  time: 3,
  memory_time: 1,
  print: [fast_warning: false]
)
