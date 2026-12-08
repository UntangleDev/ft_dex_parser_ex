alias FtDexParser.{CrestHeader, Field, RawSubMessage}
alias FtDexParser.Messages.CT0031.Participant, as: DbvParticipant
alias FtDexParser.Messages.NDDA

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

single_lppp_v1_bin = crlf.(lppp_v1_lines.(2))
single_lppp_v2_bin = crlf.(lppp_v2_lines.(2))
single_lsdp_bin = crlf.(lsdp_lines.(2))
single_onkp_bin = crlf.(onkp_lines.(2))

mixed_small_bin =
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

batch_1k_bin = wrap_file.(Enum.map(2..1001, lppp_v2_lines))
batch_5k_bin = wrap_file.(Enum.map(2..5001, lppp_v2_lines))

{:ok, single_lppp_v1} = FtDexParser.parse_sub_message(single_lppp_v1_bin)
{:ok, single_lppp_v2} = FtDexParser.parse_sub_message(single_lppp_v2_bin)
{:ok, single_lsdp} = FtDexParser.parse_sub_message(single_lsdp_bin)
{:ok, single_onkp} = FtDexParser.parse_sub_message(single_onkp_bin)

single_ndda = %NDDA{
  header: %CrestHeader{
    sub_message_type: "NDDA",
    version: 3,
    mode: "L",
    item_number: 2,
    function_participant_id: "PRT01",
    data_participant_id: "PRT01"
  },
  dbv_id: "DBV1",
  participants: [
    %DbvParticipant{nationality_declaration: "GB"},
    %DbvParticipant{shared_note: "Second note"},
    %DbvParticipant{}
  ]
}

single_raw = %RawSubMessage{
  header: %CrestHeader{
    sub_message_type: "ZZZZ",
    version: 1,
    mode: "L",
    item_number: 2
  },
  fields:
    for i <- 1..15 do
      %Field{tag: "79", codeword: "UTST", value: "PAYLOAD-VALUE-#{pad.(i, 4)}", line: i + 4}
    end
}

{:ok, mixed_small} = FtDexParser.parse(mixed_small_bin)
{:ok, batch_1k} = FtDexParser.parse(batch_1k_bin)
{:ok, batch_5k} = FtDexParser.parse(batch_5k_bin)

batch_1k_items = [batch_1k.header | batch_1k.messages] ++ [batch_1k.trailer]
batch_5k_items = [batch_5k.header | batch_5k.messages] ++ [batch_5k.trailer]

# Sanity check encoded output sizes and round-trip parity before timing
{:ok, enc_lppp_v1} = FtDexParser.encode_sub_message(single_lppp_v1)
{:ok, enc_lppp_v2} = FtDexParser.encode_sub_message(single_lppp_v2)
{:ok, enc_lsdp} = FtDexParser.encode_sub_message(single_lsdp)
{:ok, enc_onkp} = FtDexParser.encode_sub_message(single_onkp)
{:ok, enc_ndda} = FtDexParser.encode_sub_message(single_ndda)
{:ok, enc_raw} = FtDexParser.encode_sub_message(single_raw)
{:ok, enc_mixed} = FtDexParser.encode(mixed_small)
{:ok, enc_1k} = FtDexParser.encode(batch_1k)
{:ok, enc_5k} = FtDexParser.encode(batch_5k)

{:ok, ^single_lppp_v2} = FtDexParser.parse_sub_message(enc_lppp_v2)
{:ok, ^single_ndda} = FtDexParser.parse_sub_message(enc_ndda)
{:ok, ^mixed_small} = FtDexParser.parse(enc_mixed)

IO.puts("""
Encoded payload sizes:
  single LPPP v1 : #{byte_size(enc_lppp_v1)} B
  single LPPP v2 : #{byte_size(enc_lppp_v2)} B
  single LSDP    : #{byte_size(enc_lsdp)} B
  single ONKP    : #{byte_size(enc_onkp)} B
  single NDDA    : #{byte_size(enc_ndda)} B (3 anchored all-optional blocks)
  single Raw(15) : #{byte_size(enc_raw)} B
  mixed (15 msg) : #{Float.round(byte_size(enc_mixed) / 1024, 1)} KiB
  batch 1k LPPP2 : #{Float.round(byte_size(enc_1k) / 1024, 1)} KiB
  batch 5k LPPP2 : #{Float.round(byte_size(enc_5k) / 1024 / 1024, 2)} MiB
""")

parse_seconds = fn var, default ->
  case System.get_env(var) do
    nil ->
      default

    raw ->
      case Float.parse(raw) do
        {val, ""} when val >= 0 -> val
        _ -> raise ArgumentError, "invalid #{var}=#{inspect(raw)}"
      end
  end
end

warmup = parse_seconds.("BENCH_WARMUP", 1.0)
time = parse_seconds.("BENCH_TIME", 3.0)
memory_time = parse_seconds.("BENCH_MEMORY_TIME", 1.0)

IO.puts("=== Single sub-message encoding ===")

single_suite =
  Benchee.run(
    %{
      "LPPP v1 (minimal): binary" => fn ->
        {:ok, _} = FtDexParser.encode_sub_message(single_lppp_v1)
      end,
      "LPPP v1 (minimal): iodata" => fn ->
        {:ok, _} = FtDexParser.encode_sub_message_iodata(single_lppp_v1)
      end,
      "LPPP v2 (full): binary" => fn ->
        {:ok, _} = FtDexParser.encode_sub_message(single_lppp_v2)
      end,
      "LPPP v2 (full): iodata" => fn ->
        {:ok, _} = FtDexParser.encode_sub_message_iodata(single_lppp_v2)
      end,
      "LSDP (3 blocks): binary" => fn ->
        {:ok, _} = FtDexParser.encode_sub_message(single_lsdp)
      end,
      "LSDP (3 blocks): iodata" => fn ->
        {:ok, _} = FtDexParser.encode_sub_message_iodata(single_lsdp)
      end,
      "ONKP (full): binary" => fn ->
        {:ok, _} = FtDexParser.encode_sub_message(single_onkp)
      end,
      "NDDA v3 (3 anchored): binary" => fn ->
        {:ok, _} = FtDexParser.encode_sub_message(single_ndda)
      end,
      "RawSubMessage (15 fields): binary" => fn ->
        {:ok, _} = FtDexParser.encode_sub_message(single_raw)
      end,
      "LPPP v2 (full): parse ref" => fn ->
        {:ok, _} = FtDexParser.parse_sub_message(single_lppp_v2_bin)
      end
    },
    warmup: warmup,
    time: time,
    memory_time: memory_time,
    print: [fast_warning: false]
  )

IO.puts("\n=== File encoding, streaming & parse reference ===")

file_suite =
  Benchee.run(
    %{
      "mixed (15 msgs): encode" => fn -> {:ok, _} = FtDexParser.encode(mixed_small) end,
      "mixed (15 msgs): encode_iodata" => fn ->
        {:ok, _} = FtDexParser.encode_iodata(mixed_small)
      end,
      "1k LPPP v2: encode (binary)" => fn -> {:ok, _} = FtDexParser.encode(batch_1k) end,
      "1k LPPP v2: encode_iodata" => fn -> {:ok, _} = FtDexParser.encode_iodata(batch_1k) end,
      "1k LPPP v2: encode_stream (discard)" => fn ->
        batch_1k_items
        |> FtDexParser.encode_stream()
        |> Enum.each(fn {:ok, _} -> :ok end)
      end,
      "1k LPPP v2: encode_stream (to binary)" => fn ->
        batch_1k_items
        |> FtDexParser.encode_stream()
        |> Enum.map(fn {:ok, io} -> io end)
        |> IO.iodata_to_binary()
      end,
      "1k LPPP v2: parse (ref)" => fn -> {:ok, _} = FtDexParser.parse(batch_1k_bin) end,
      "5k LPPP v2: encode (binary)" => fn -> {:ok, _} = FtDexParser.encode(batch_5k) end,
      "5k LPPP v2: encode_iodata" => fn -> {:ok, _} = FtDexParser.encode_iodata(batch_5k) end,
      "5k LPPP v2: encode_stream (discard)" => fn ->
        batch_5k_items
        |> FtDexParser.encode_stream()
        |> Enum.each(fn {:ok, _} -> :ok end)
      end,
      "5k LPPP v2: parse (ref)" => fn -> {:ok, _} = FtDexParser.parse(batch_5k_bin) end
    },
    warmup: warmup,
    time: time,
    memory_time: memory_time,
    print: [fast_warning: false]
  )

print_throughput = fn title, suite, meta ->
  IO.puts("\n=== #{title} (throughput summary) ===")

  for s <- suite.scenarios do
    case Map.get(meta, s.name) do
      {bytes, msgs} ->
        avg_s = s.run_time_data.statistics.average / 1_000_000_000
        mib_s = bytes / (1024 * 1024) / avg_s
        msgs_s = msgs / avg_s
        mem_kib = (s.memory_usage_data.statistics.average || 0) / 1024

        IO.puts(
          :io_lib.format(
            "  ~-38s ~8.2f MiB/s | ~10B msg/s | ~9.1f KiB mem",
            [s.name, mib_s, round(msgs_s), mem_kib]
          )
        )

      nil ->
        :ok
    end
  end
end

print_throughput.(
  "Single sub-message",
  single_suite,
  %{
    "LPPP v1 (minimal): binary" => {byte_size(enc_lppp_v1), 1},
    "LPPP v1 (minimal): iodata" => {byte_size(enc_lppp_v1), 1},
    "LPPP v2 (full): binary" => {byte_size(enc_lppp_v2), 1},
    "LPPP v2 (full): iodata" => {byte_size(enc_lppp_v2), 1},
    "LSDP (3 blocks): binary" => {byte_size(enc_lsdp), 1},
    "LSDP (3 blocks): iodata" => {byte_size(enc_lsdp), 1},
    "ONKP (full): binary" => {byte_size(enc_onkp), 1},
    "NDDA v3 (3 anchored): binary" => {byte_size(enc_ndda), 1},
    "RawSubMessage (15 fields): binary" => {byte_size(enc_raw), 1},
    "LPPP v2 (full): parse ref" => {byte_size(single_lppp_v2_bin), 1}
  }
)

print_throughput.(
  "File & streaming",
  file_suite,
  %{
    "mixed (15 msgs): encode" => {byte_size(enc_mixed), 15},
    "mixed (15 msgs): encode_iodata" => {byte_size(enc_mixed), 15},
    "1k LPPP v2: encode (binary)" => {byte_size(enc_1k), 1_000},
    "1k LPPP v2: encode_iodata" => {byte_size(enc_1k), 1_000},
    "1k LPPP v2: encode_stream (discard)" => {byte_size(enc_1k), 1_000},
    "1k LPPP v2: encode_stream (to binary)" => {byte_size(enc_1k), 1_000},
    "1k LPPP v2: parse (ref)" => {byte_size(batch_1k_bin), 1_000},
    "5k LPPP v2: encode (binary)" => {byte_size(enc_5k), 5_000},
    "5k LPPP v2: encode_iodata" => {byte_size(enc_5k), 5_000},
    "5k LPPP v2: encode_stream (discard)" => {byte_size(enc_5k), 5_000},
    "5k LPPP v2: parse (ref)" => {byte_size(batch_5k_bin), 5_000}
  }
)
