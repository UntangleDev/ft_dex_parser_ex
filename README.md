# FtDexParser

[![Hex.pm](https://img.shields.io/hexpm/v/ft_dex_parser.svg)](https://hex.pm/packages/ft_dex_parser)
[![Hex Docs](https://img.shields.io/badge/hex-docs-lightgreen.svg)](https://hexdocs.pm/ft_dex_parser/)
[![Total Downloads](https://img.shields.io/hexpm/dt/ft_dex_parser.svg)](https://hex.pm/packages/ft_dex_parser)
[![License](https://img.shields.io/hexpm/l/ft_dex_parser.svg)](https://github.com/UntangleDev/ft_dex_parser_ex/blob/main/LICENSE)
[![CI](https://github.com/UntangleDev/ft_dex_parser_ex/actions/workflows/ci.yml/badge.svg)](https://github.com/UntangleDev/ft_dex_parser_ex/actions/workflows/ci.yml)

Elixir parser and wire encoder for the Euroclear UK & International (CREST) File Transfer Data Exchange (FT DEX) messaging format (**Version 29.0**).

Currently implements **16 of 28** data-message chapters (**72 of 99** main-body templates, **245 message types / 299 versioned templates**):

- Field tokenizer for `:tag:value` and `:79:/codeword/value` CRLF-delimited wire format (Chapter 3.4), including `ONKP` embedded `:79:/HSMT/` handling
- Repeating-block template engine with `:18A:` block count verification (Chapter 4.3.1)
- File envelope parsing and validation: `ZHDR` (`FtDexParser.Header`) and `ZTLR` (`FtDexParser.Trailer`)
- Common CREST Header (`FtDexParser.CrestHeader`)
- **Chapter 5 — Securities** (complete chapter):
  - **Template `CT0001` — Security Details** (Chapter 5.2, shared code tables in `CT0001`): `FSEQ` (v004, v005), `FSEP` (v004, v005), `FSPQ` (v003), `FSPP` (v003), `FSFQ` (v014), `FSFP` (v014)
  - **Template `CT0049` — Security Cross Border Links** (Chapter 5.3): `FXSQ` (v002), `FXSP` (v002)
  - **Template `CT0050` — Debt Security Price** (Chapter 5.4): `FSDQ` (v002), `FSDP` (v002)
  - **Template `CT0051` — Strip Cross Reference** (Chapter 5.5): `FXRQ` (v002), `FXRP` (v002)
  - **Template `CT0063` — CCP Security Prices** (Chapter 5.6): `FCPQ` (v001), `FCPP` (v001)
  - **Template `CT0088` — Issuer Security Details** (Chapter 5.7): `FIIQ` (v001), `FIIP` (v001)
  - **Template `CT0200` — MMI Issuance** (Chapter 5.8, shared `CT0200.CouponPayment` repeating block): `FMIN` (v003), `FMIA` (v003), `FMID` (v001), `FMIQ` (v003), `FMIP` (v003)
- **Chapter 6 — Participants** (complete chapter):
  - **Template `CT0007` — Participant Details** (Chapter 6.2, shared `CT0007.InvestorName` & code tables): `GPAN` (v006), `GPAD` (v001), `GPAQ` (v012), `GPAP` (v012), `GPTQ` (v002), `GPTP` (v002), `GPVQ` (v012), `GPRQ` (v002), `GPRP` (v002), `GPAA` (v002, v003)
  - **Template `CT0054` — Trade Feed Settlement Participants** (Chapter 6.3): `GTSQ` (v001), `GTSP` (v001)
  - **Template `CT0055` — CCP Clearings** (Chapter 6.4): `GCCQ` (v001, v002), `GCCP` (v001, v002)
  - **Template `CT0071` — Central Sponsor Details** (Chapter 6.5): `QSPQ` (v001), `QSPP` (v001)
  - **Template `CT0074` — TSO Participant Details** (Chapter 6.6): `GTPQ` (v001), `GTPP` (v001)
  - **Template `CT0201` — MMI Issuers** (Chapter 6.7): `GIRQ` (v001), `GIRP` (v001), `GIEQ` (v001), `GIEP` (v001)
- **Chapter 7 — Member Accounts** (complete chapter):
  - **Template `CT0010` — Member Accounts** (Chapter 7.2, shared code tables in `CT0010`): `IMAN` (v005), `IMAA` (v005), `IMAD` (v001), `IMAQ` (v005), `IMAP` (v005)
  - **Template `CT0068` — Repo Member Accounts** (Chapter 7.3): `IMRQ` (v001), `IMRP` (v001)
  - **Template `CT0072` — Direct Input Option Details** (Chapter 7.4): `IDIQ` (v002, v003), `IDIP` (v002, v003), `IDIA` (v002, v003)
  - **Template `CT0073` — Settlement Netting Option Details** (Chapter 7.5): `INOQ` (v002), `INOP` (v002), `INOA` (v002)
  - **Template `CT0077` — Member Account Voting Options** (Chapter 7.6): `IVOA` (v001), `IVOQ` (v001), `IVOP` (v001)
  - **Template `CT0078` — Voting Service Provider Member Accounts** (Chapter 7.7): `KVAQ` (v001), `KVAP` (v001)
  - **Template `CT0208` — Auto Splitting Options** (Chapter 7.8): `IASQ` (v001), `IASP` (v001), `IASA` (v001)
- **Chapter 8 — Caps and Cash Memorandum Accounts** (complete chapter):
  - **Template `CT0011` — Caps** (Chapter 8.2, shared code tables in `CT0011`): `JCPN` (v001, v002), `JCPA` (v001, v002), `JCPD` (v001), `JCBD` (v001), `JCPQ` (v002, v003), `JCPP` (v002, v003), `JCSA` (v002), `JCUQ` (v001), `JCUP` (v001)
  - **Template `CT0012` — Cash Memorandum Account Details** (Chapter 8.3): `JCMN` (v001), `JCMA` (v001), `JCMQ` (v001), `JCMP` (v001)
- **Chapter 9 — Corporate Actions and Proxy Voting** (complete chapter, shared structs & code tables in `CT0002`, `CT0075`, and `CT0083`):
  - **Template `CT0002` — Corporate Actions** (Chapter 9.2): `KCAQ` (v007–v009), `KCAP` (v007–v009, with `CT0002.Benefit` and v009 unwrapped `link_to_web_pages`)
  - **Template `CT0048` — Transaction Corporate Action Options** (Chapter 9.3): `ACON` (v001), `ACOD` (v001), `ACOQ` (v003, v004), `ACOP` (v003, v004)
  - **Template `CT0075` — Meeting Announcements** (Chapter 9.4): `KMAN` (v002, v003), `KMAA` (v002, v003), `KMAD` (v001), `KMAQ` (v002, v003), `KMAP` (v002, v003)
  - **Template `CT0076` — Meeting Results** (Chapter 9.5): `KMRA` (v001), `KMRQ` (v001), `KMRP` (v001)
  - **Template `CT0083` — Proxy Instruction Details** (Chapter 9.6): `KPIN` (v001, v002), `KPIA` (v001, v002), `KPID` (v001), `KPIP` (v001, v002)
  - **Template `CT0084` — Proxy Instruction Request** (Chapter 9.7): `KPIQ` (v001, v002)
  - **Template `CT0085` — Proxy Instruction Status** (Chapter 9.8): `KPHQ` (v001, v002), `KPSQ` (v001, v002), `KPSP` (v001, v002), `KAHQ` (v001), `KAHP` (v001)
  - **Template `CT0086` — Issuer's Agent Proxy Instruction Request** (Chapter 9.9): `KPAQ` (v001, v002)
  - **Template `CT0230` — Execution Confirmation Details** (Chapter 9.10): `KVCN` (v001), `KVCA` (v001), `KVCP` (v001)
  - **Template `CT0231` — Execution Confirmation Request** (Chapter 9.11): `KVCQ` (v001)
  - **Template `CT0204` — Dividend Election Details** (Chapter 9.12): `KMIN` (v001), `KMIA` (v001), `KMID` (v001), `KMIQ` (v001), `KMIP` (v001), `KMHQ` (v001), `KMHP` (v001)
- **Chapter 10 — Core Transactions** (complete chapter):
  - **Template `CT0020` — Transactions** (Chapter 10.2, shared `CT0020.Participant`, `CT0020.StockMovement`, `CT0020.CashMovement`, `CT0020.CrossBorderParty`, plus reused `CT0018.Certificate` and `CT0018.Investor`):
    - `ADVN` (v008), `AATN` (v007), `ACDN` (v003), `ALNN` (v004), `ARAN` (v001, v002), `ASDN` (v005), `ASWN` (v005), `ATEN` (v001), `AFEN` (v001), `AUSN` (v001)
    - `ARTN` (v004), `AXDN` (v004), `ARCN` (v002), `ASTN` (v002), `AESN` (v001), `ARPN` (v002), `ASBN` (v001), `APYN` (v001)
    - `ATXA` (v006), `ATXD` (v001), `ATXP` (v018), `ATSQ` (v003)
  - **Template `CT0023` — Transaction Request** (Chapter 10.3): `ATXQ` (v018, with repeating `ATXQ.Selection` block)
  - **Template `CT0026` — Transaction Status** (Chapter 10.4): `ATHQ` (v003), `ATSP` (v003)
  - **Template `CT0052` — Stock Movements** (Chapter 10.5): `ASMQ` (v002), `ASMP` (v002)
  - **Template `CT0102` — Failed Transactions** (Chapter 10.6): `AFTQ` (v001), `AFTP` (v001)
- **Chapter 11 — Deliveries By Value** (complete chapter):
  - **Template `CT0031` — Delivery by Value** (Chapter 11.2, shared `CT0031.Participant` & code tables): `NDDN` (v007), `NDDA` (v003), `NDDD` (v001), `NDDQ` (v007), `NDDP` (v007), `NSDQ` (v001), `NSDP` (v001)
  - **Template `CT0047` — DBV Stock Valuation** (Chapter 11.3): `NVTQ` (v003, v004), `NVTP` (v003, v004), `NVDQ` (v002, v003), `NVDP` (v002, v003)
  - **Template `CT0215` — Term DBV Adjustments** (Chapter 11.4): `NTAN` (v001, v002), `NTAA` (v001), `NTAQ` (v001, v002), `NTAP` (v001, v002), `NTTQ` (v001), `NTTP` (v001)
- **Chapter 15 — Other Transaction Messages** (complete chapter):
  - **Template `CT0019` — Stock Deposit Certificates** (Chapter 15.2): `ASCN` (v001), `ASCD` (v001)
  - **Template `CT0028` — Buyer Accept** (Chapter 15.3): `ABAN` (v002, with repeating acceptance block)
  - **Template `CT0036` — Linking Instruction** (Chapter 15.4): `ACXQ` (v002), `ACXP` (v002)
  - **Template `CT0040` — Tolerance Match Transactions** (Chapter 15.5): `ATMQ` (v001), `ATMP` (v001)
  - **Template `CT0067` — Receiving Agent Accept/Reject** (Chapter 15.6): `AEAN` (v001), `AEAD` (v001, with repeating transaction/rejection blocks)
  - **Template `CT0205` — Tax Voucher Amend** (Chapter 15.7): `AVCA` (v001)
- **Chapter 16 — Cash Positions and Cash Postings** (complete chapter):
  - **Template `CT0006` — Cash Positions** (Chapter 16.2): `CCPQ` (v002), `CCPP` (v002), `CMPQ` (v002), `CMPP` (v002), `CBPQ` (v001), `CBPP` (v001)
  - **Template `CT0013` — Cash Postings** (Chapter 16.3): `EBPQ` (v002), `EBPP` (v002), `ECPQ` (v001, v002), `ECPP` (v001, v002)
- **Chapter 17 — Stock Balances and Stock Postings** (complete chapter):
  - **Template `CT0003` — Stock Balances** (Chapter 17.2): `BSBQ` (v003, v004, v005), `BSBP` (v003, v004, v005), `BEBQ` (v001), `BEBP` (v001), `BSRQ` (v001), `BSRP` (v001), `BCBQ` (v001), `BCBP` (v001), `BSCQ` (v001), `BSCP` (v001)
  - **Template `CT0005` — Stock Postings** (Chapter 17.3): `DSPQ` (v001, v002), `DSPP` (v001, v002), `DEPQ` (v001), `DEPP` (v001), `AOCQ` (v001), `AOCP` (v001)
  - **Template `CT0064` — Repo Balance** (Chapter 17.4): `BRBQ` (v001), `BRBP` (v001)
  - **Template `CT0079` — Voting Stock Balances** (Chapter 17.5): `KVSQ` (v001), `KVSP` (v001)
  - **Template `CT0216` — Funds Group 1 and 2 Unit Balances** (Chapter 17.6): `BFGQ` (v001), `BFGP` (v001)
- **Chapter 18 — Open Balances and Open Transactions** (complete chapter):
  - **Template `CT0037` — Open Stock Balances** (Chapter 18.2): `BOSQ` (v001), `BOSP` (v001)
  - **Template `CT0038` — Open Cash Balances** (Chapter 18.3): `BOCQ` (v001), `BOCP` (v001)
  - **Template `CT0039` — Open Transactions** (Chapter 18.4): `AOTQ` (v001), `AOTP` (v001), `AUTQ` (v001, v002), `AUTP` (v001, v002)
- **Chapter 21 — Registrar Messages** (complete chapter):
  - **Template `CT0018` — Register Update Requests** (Chapter 21.2):
    - `LRRA` (v001) — RUR Action Response
    - `LRRQ` (v001, v002) — RUR Request
    - `LSDP` (v001) — RUR Stock Deposit Response (with certificate, shape, and investor repeating blocks)
    - `LSWP` (v001) — RUR Stock Withdrawal Response (with shape and investor repeating blocks)
    - `LPPP` (v001, v002) — RUR Participant to Participant Response
    - `LCRP` (v001) — Optimisation Control Record Response
    - `LRAP` (v001) — RUR Receiving Agent Response
    - `LSTP` (v001) — RUR Strip and Reconstitution Response
    - `LSRP` (v001) — Strips Control Record Response
  - **Template `CT0021` — Register Reconciliation** (Chapter 21.3):
    - `MRSQ` (v001) — Register Reconciliation Security
    - `MRAQ` (v001, v002) — Register Reconciliation Stock Account
    - `MRCQ` (v001, v002) — Register Reconciliation Stock Account Changes
    - `MRXQ` (v001) — Register Reconciliation Stock Account Intra Day
  - **Template `CT0220` — Registrar Control Total Maintenance** (Chapter 21.4):
    - `AUBN` (v001) — Registrar Control Total Input
    - `AUBD` (v001) — Registrar Control Total Delete
  - **Template `CT0221` — Registrar Control Batch Details** (Chapter 21.5):
    - `AUBQ` (v001) — Registrar Control Batch Retrieve Request
    - `AUBP` (v001) — Registrar Control Batch Retrieve Response
  - **Template `CT0222` — Registrar Batch Transaction Details** (Chapter 21.6):
    - `ABTQ` (v001) — Registrar Batch Transaction Retrieve Request
    - `ABTP` (v001) — Registrar Batch Transaction Retrieve Response
  - **Template `CT0226` — Security Reconciliation Request** (Chapter 21.7):
    - `FSRQ` (v001) — Security Reconciliation Request
  - **Template `CT0227` — Security Reconciliation Response** (Chapter 21.8):
    - `FSRP` (v001) — Security Reconciliation Response
- **Chapter 25 — File Changes** (complete chapter, **Template `CT0014`**):
  - `QFCQ` (v023, v024, v025) — File Changes Request
- **Template `CT0015` — Status Requests / File-Ack Messages** (Chapter 26.2):
  - `OFTQ` (v001) — File Transfer Request
  - `OFTP` (v001) — File Transfer Ack Response
  - `OFNP` (v001) — File Transfer Nak Response
  - `OFIQ` (v001) — File Transfer Item Request
  - `OAKP` (v001) — File Transfer Item Ack Response
  - `ONKP` (v001) — File Transfer Item Nak Response
- **Chapter 27 — Investor Details** (complete chapter, **Template `CT0009`**):
  - `HIDA` (v001) — Investor Details Amend (0+ repeating investor blocks)
  - `HIAA` (v001) — Investor Accept (0+ repeating investor blocks)
  - `HPIA` (v001) — Proxy Instruction Investor Details Amend Request (0+ repeating investor blocks)
- **Chapter 30 — Transaction Report Messages** (complete chapter, shared `CT0212.Selection` & code tables in `CT0212`):
  - **Template `CT0211` — Transaction Report Request** (Chapter 30.2): `ATRQ` (v001, 1+ repeating selection blocks)
  - **Template `CT0212` — Transaction Report Response** (Chapter 30.3): `ATRP` (v001, 0+ unwrapped report validation error blocks)
  - **Template `CT0213` — Transaction Report Delete** (Chapter 30.4): `ATRD` (v001)
  - **Template `CT0209` — Transaction Report Status Change Request** (Chapter 30.5): `ARSQ` (v001)
  - **Template `CT0210` — Transaction Report Status Change Response** (Chapter 30.6): `ARSP` (v001)
- Exact `Decimal` values for unsigned/signed quantities and prices (`zd`, `n,n`, `[N]n,n`, Type 3 `[N]15d`), unit breakdowns, certificate shapes, and unsigned/signed `%FtDexParser.Money{}` amounts (Type 1 & Type 2, preserving wire scale)
- Validated IOdata & binary wire encoder (`FtDexParser.Encoder`: `encode/2`, `encode_iodata/2`, `encode_file/3`, `encode_sub_message/2`, `encode_stream/2`) with `Types.format/2` round-trip guarantees across all implemented templates and `RawSubMessage`
- Fallback `%FtDexParser.RawSubMessage{}` preservation for other message types

## Installation

Add `ft_dex_parser` to your list of dependencies in `mix.exs` (requires Elixir `~> 1.20`):

```elixir
def deps do
  [
    {:ft_dex_parser, "~> 0.3.0"}
  ]
end
```

## Usage

```elixir
# Parse a complete FT DEX file (ZHDR ... messages ... ZTLR)
{:ok, file} = FtDexParser.parse_file("path/to/response.dat")

# Or from a binary
{:ok, file} = FtDexParser.parse(raw_binary)

# Stream a large FT DEX file lazily in constant memory (default 64 KiB chunks)
"path/to/large_eod.dat"
|> FtDexParser.stream_file()
|> Stream.each(fn
  {:ok, %FtDexParser.Header{} = header} -> IO.inspect(header)
  {:ok, %FtDexParser.Messages.LPPP{} = lppp} -> IO.inspect(lppp)
  {:ok, %FtDexParser.Trailer{} = trailer} -> IO.inspect(trailer)
  {:ok, _other} -> :ok
  {:error, %FtDexParser.Error{} = err} -> raise err
end)
|> Stream.run()

# Or stream from any enumerable of binary chunks (arbitrary chunk boundaries)
stream = FtDexParser.parse_stream(chunks)

# Parse a standalone sub-message (with LF line endings allowed)
{:ok, %FtDexParser.Messages.LPPP{} = lppp} =
  FtDexParser.parse_sub_message(snippet, line_endings: :any)

# Reject unrecognized sub-message types instead of returning RawSubMessage
{:error, %FtDexParser.Error{reason: :unsupported_message_type}} =
  FtDexParser.parse(raw_binary, unknown_messages: :error)

# Encode a validated %FtDexParser.File{} or standalone sub-message back to CRLF wire bytes
{:ok, wire_binary} = FtDexParser.encode(file)
:ok = FtDexParser.encode_file(file, "path/to/outbound.dat")
{:ok, snippet_binary} = FtDexParser.encode_sub_message(lppp)

# Stream-encode large outbound files lazily in constant memory
[file.header | file.messages]
|> Stream.concat([file.trailer])
|> FtDexParser.encode_stream()
|> Stream.map(fn {:ok, iodata} -> iodata end)
|> Stream.into(File.stream!("path/to/outbound.dat"))
|> Stream.run()
```

## Options

- `line_endings` — defaults to `:crlf` (strict `\r\n` per Section 3.4.1.3). Pass `:any` when parsing to accept `\n` line endings and an optional trailing newline, or `:lf` when encoding to emit `\n`.
- `unknown_messages: :raw | :error` — defaults to `:raw`, preserving/encoding `%FtDexParser.RawSubMessage{}` for unimplemented message types.

## Running Tests & Fuzzing

```sh
mix test

# Run deeper property-based / mutation fuzzing
FUZZ_RUNS=5000 mix test --only fuzz

# Run Benchee throughput & memory benchmarks
mix run bench/parse_bench.exs
mix run bench/encode_bench.exs
```

## License

Copyright 2026 Billy Grant. Licensed under the [Apache License, Version 2.0](LICENSE).
