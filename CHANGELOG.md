# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.3.0] - 2026-12-08

Adds a strict, validated IOdata/binary wire encoder and `Types.format/2` across
all **245 implemented data message types (299 versioned templates)**,
`ZHDR`/`ZTLR` envelopes, `CrestHeader`, and `RawSubMessage`, with round-trip
guarantees against `FtDexParser.parse/2`.

### Added

- **Wire encoder / serialiser** (`FtDexParser.Encoder` and `FtDexParser.Types.format/2`):
  - Full `encode/2`, `encode!/2`, `encode_iodata/2`, `encode_file/3`, `encode_sub_message/2`, `encode_sub_message!/2`, `encode_sub_message_iodata/2`, and zero-overpull constant-memory `encode_stream/2` APIs exposed directly on `FtDexParser`
  - Strict validation of headers, sequential item numbers, request/response `:79:/HRSQ/` consistency, `:18A:` block counts (`0..99`), `LSTP` mutual exclusion, populated out-of-template struct fields (`:unexpected_field`), and all 27 Annex A component specs (preserving exact `Decimal` sign, scale, and negative zero)
  - Automatic `:optional_nullable` boundary anchoring for all-optional repeating blocks (`NDDA`, `ATXA`, `AXDN`), rejecting unrepresentable boundaries with `:empty_block_occurrence` / `:ambiguous_block_boundary`
  - Validated `RawSubMessage` encoding with `unknown_messages: :raw | :error` and `:crlf` / `:lf` line endings

## [0.2.0] - 2026-12-08

Expands typed coverage from 2 templates (15 data message types / 17 versioned
templates) to **16 of 28 data-message chapters** (**72 of 99 main-body
templates**, **245 data message types / 299 versioned templates**), all decoded
by the compiled single-pass binary cursor with fallback field-parser parity.

### Added

- **Core component types and character sets** (`FtDexParser.Types` and compiled binary cursor):
  - `:signed_quantity` — Type 3 signed quantities (`[N]15d`) preserving exact wire sign (including `N0,00`) and scale
  - `:signed_amount` — Type 1 signed monetary amounts (`3a[N]15d`) returned as `%FtDexParser.Money{}`
  - `{:fixed_decimal, max_int, max_frac}` — fixed-width comma decimals (`n,n`, per Section 3.5.7.1(b))
  - `{:signed_fixed_decimal, max_int, max_frac}` — signed fixed-width comma decimals (`[N]n,n`, per Sections 3.5.7.1(b) and 3.5.8)
  - SWIFT character-set specs: `{:max_w, max}`, `{:max_W, max}`, and `{:max_q, max}`
- **Chapter 5 — Securities** (7 templates, 21 types / 23 variants): `CT0001` (`FSEQ`, `FSEP`, `FSPQ`, `FSPP`, `FSFQ`, `FSFP`), `CT0049` (`FXSQ`, `FXSP`), `CT0050` (`FSDQ`, `FSDP`), `CT0051` (`FXRQ`, `FXRP`), `CT0063` (`FCPQ`, `FCPP`), `CT0088` (`FIIQ`, `FIIP`), and `CT0200` (`FMIN`, `FMIA`, `FMID`, `FMIQ`, `FMIP`, with `CT0200.CouponPayment`)
- **Chapter 6 — Participants** (6 templates, 22 types / 25 variants): `CT0007` (`GPAN`, `GPAD`, `GPAQ`, `GPAP`, `GPTQ`, `GPTP`, `GPVQ`, `GPRQ`, `GPRP`, `GPAA`, with `CT0007.InvestorName`), `CT0054` (`GTSQ`, `GTSP`), `CT0055` (`GCCQ`, `GCCP`), `CT0071` (`QSPQ`, `QSPP`), `CT0074` (`GTPQ`, `GTPP`), and `CT0201` (`GIRQ`, `GIRP`, `GIEQ`, `GIEP`)
- **Chapter 7 — Member Accounts** (7 templates, 21 types / 24 variants): `CT0010` (`IMAN`, `IMAA`, `IMAD`, `IMAQ`, `IMAP`), `CT0068` (`IMRQ`, `IMRP`), `CT0072` (`IDIQ`, `IDIP`, `IDIA`), `CT0073` (`INOQ`, `INOP`, `INOA`), `CT0077` (`IVOA`, `IVOQ`, `IVOP`), `CT0078` (`KVAQ`, `KVAP`), and `CT0208` (`IASQ`, `IASP`, `IASA`)
- **Chapter 8 — Caps and Cash Memorandum Accounts** (2 templates, 13 types / 17 variants): `CT0011` (`JCPN`, `JCPA`, `JCPD`, `JCBD`, `JCPQ`, `JCPP`, `JCSA`, `JCUQ`, `JCUP`) and `CT0012` (`JCMN`, `JCMA`, `JCMQ`, `JCMP`)
- **Chapter 9 — Corporate Actions and Proxy Voting** (11 templates, 36 types / 54 variants): shared `CT0002`, `CT0075`, and `CT0083` modules covering `CT0002` (`KCAQ`, `KCAP`), `CT0048` (`ACON`, `ACOD`, `ACOQ`, `ACOP`), `CT0075` (`KMAN`, `KMAA`, `KMAD`, `KMAQ`, `KMAP`), `CT0076` (`KMRA`, `KMRQ`, `KMRP`), `CT0083` (`KPIN`, `KPIA`, `KPID`, `KPIP`), `CT0084` (`KPIQ`), `CT0085` (`KPHQ`, `KPSQ`, `KPSP`, `KAHQ`, `KAHP`), `CT0086` (`KPAQ`), `CT0230` (`KVCN`, `KVCA`, `KVCP`), `CT0231` (`KVCQ`), and `CT0204` (`KMIN`, `KMIA`, `KMID`, `KMIQ`, `KMIP`, `KMHQ`, `KMHP`)
- **Chapter 10 — Core Transactions** (5 templates, 29 types / 30 variants): `CT0020` (`ADVN`, `AATN`, `ACDN`, `ALNN`, `ARAN`, `ASDN`, `ASWN`, `ATEN`, `AFEN`, `AUSN`, `ARTN`, `AXDN`, `ARCN`, `ASTN`, `AESN`, `ARPN`, `ASBN`, `APYN`, `ATXA`, `ATXD`, `ATXP`, `ATSQ`), `CT0023` (`ATXQ`), `CT0026` (`ATHQ`, `ATSP`), `CT0052` (`ASMQ`, `ASMP`), and `CT0102` (`AFTQ`, `AFTP`)
- **Chapter 11 — Deliveries By Value** (3 templates, 17 types / 24 variants): `CT0031` (`NDDN`, `NDDA`, `NDDD`, `NDDQ`, `NDDP`, `NSDQ`, `NSDP`, with `CT0031.Participant`), `CT0047` (`NVTQ`, `NVTP`, `NVDQ`, `NVDP`), and `CT0215` (`NTAN`, `NTAA`, `NTAQ`, `NTAP`, `NTTQ`, `NTTP`)
- **Chapter 15 — Other Transaction Messages** (6 templates, 10 types / 10 variants): `CT0019` (`ASCN`, `ASCD`), `CT0028` (`ABAN`), `CT0036` (`ACXQ`, `ACXP`), `CT0040` (`ATMQ`, `ATMP`), `CT0067` (`AEAN`, `AEAD`), and `CT0205` (`AVCA`)
- **Chapter 16 — Cash Positions and Cash Postings** (2 templates, 10 types / 12 variants): `CT0006` (`CCPQ`, `CCPP`, `CMPQ`, `CMPP`, `CBPQ`, `CBPP`) and `CT0013` (`EBPQ`, `EBPP`, `ECPQ`, `ECPP`)
- **Chapter 17 — Stock Balances and Stock Postings** (5 templates, 22 types / 28 variants): `CT0003` (`BSBQ`, `BSBP`, `BEBQ`, `BEBP`, `BSRQ`, `BSRP`, `BCBQ`, `BCBP`, `BSCQ`, `BSCP`), `CT0005` (`DSPQ`, `DSPP`, `DEPQ`, `DEPP`, `AOCQ`, `AOCP`), `CT0064` (`BRBQ`, `BRBP`), `CT0079` (`KVSQ`, `KVSP`), and `CT0216` (`BFGQ`, `BFGP`)
- **Chapter 18 — Open Balances and Open Transactions** (3 templates, 8 types / 10 variants): `CT0037` (`BOSQ`, `BOSP`), `CT0038` (`BOCQ`, `BOCP`), and `CT0039` (`AOTQ`, `AOTP`, `AUTQ`, `AUTP`)
- **Chapter 21 — Remaining Registrar Messages** (6 templates, 12 types / 14 variants): `CT0021` (`MRSQ`, `MRAQ`, `MRCQ`, `MRXQ`), `CT0220` (`AUBN`, `AUBD`), `CT0221` (`AUBQ`, `AUBP`), `CT0222` (`ABTQ`, `ABTP`), `CT0226` (`FSRQ`), and `CT0227` (`FSRP`)
- **Chapter 25 — File Changes** (1 template, 1 type / 3 variants): `CT0014` (`QFCQ` v023–v025)
- **Chapter 27 — Investor Details** (1 template, 3 types / 3 variants): `CT0009` (`HIDA`, `HIAA`, `HPIA`)
- **Chapter 30 — Transaction Report Messages** (5 templates, 5 types / 5 variants): `CT0211` (`ATRQ`), `CT0212` (`ATRP`), `CT0213` (`ATRD`), `CT0209` (`ARSQ`), and `CT0210` (`ARSP`)
- **Documentation & packaging**: Hex.pm badges, GitHub Actions CI badge, `## Installation` guide in `README.md`, `CHANGELOG.md` bundled in Hex package and ExDoc extras, and per-chapter ExDoc module groups

## [0.1.0] - 2026-12-07

### Added

- Initial FT DEX v29.0 parser with CRLF/LF field tokenizer (`FtDexParser.Field`), repeating-block template matcher (`FtDexParser.Template`), compiled single-pass binary cursor, and constant-memory file/chunk streaming (`FtDexParser.stream_file/2`, `FtDexParser.parse_stream/2`)
- File envelope (`ZHDR` / `ZTLR`), Common CREST Header (`FtDexParser.CrestHeader`), fallback `FtDexParser.RawSubMessage`, and structured `FtDexParser.Error` diagnostics
- Exact `Decimal` quantities and `%FtDexParser.Money{}` values preserving wire scale
- Template `CT0018` — Register Update Requests (Ch. 21.2): `LRRA`, `LRRQ` (v001/v002), `LSDP`, `LSWP`, `LPPP` (v001/v002), `LCRP`, `LRAP`, `LSTP`, `LSRP`
- Template `CT0015` — Status Requests / File-Ack Messages (Ch. 26.2): `OFTQ`, `OFTP`, `OFNP`, `OFIQ`, `OAKP`, `ONKP` (including embedded `:79:/HSMT/` handling)
- `StreamData` property-based / mutation fuzzing suite, `Benchee` benchmark script, GitHub Actions CI workflow, and ExDoc / HexDocs configuration

[0.3.0]: https://github.com/UntangleDev/ft_dex_parser_ex/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/UntangleDev/ft_dex_parser_ex/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/UntangleDev/ft_dex_parser_ex/releases/tag/v0.1.0
