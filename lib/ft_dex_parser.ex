defmodule FtDexParser do
  @moduledoc """
  Parser and wire encoder for the Euroclear UK & International (CREST) File
  Transfer Data Exchange (FT DEX) messaging format (Manual Version 29.0).

  Currently provides typed parsing for:

    * File envelope: `ZHDR` (`FtDexParser.Header`) and `ZTLR` (`FtDexParser.Trailer`)
    * Common CREST Header (`FtDexParser.CrestHeader`)
    * Chapter 5 — Securities:
      - `CT0001` Security Details (Ch. 5.2): `FSEQ` (v004/v005),
        `FSEP` (v004/v005), `FSPQ` (v003), `FSPP` (v003), `FSFQ` (v014),
        `FSFP` (v014)
      - `CT0049` Security Cross Border Links (Ch. 5.3): `FXSQ` (v002), `FXSP` (v002)
      - `CT0050` Debt Security Price (Ch. 5.4): `FSDQ` (v002), `FSDP` (v002)
      - `CT0051` Strip Cross Reference (Ch. 5.5): `FXRQ` (v002), `FXRP` (v002)
      - `CT0063` CCP Security Prices (Ch. 5.6): `FCPQ` (v001), `FCPP` (v001)
      - `CT0088` Issuer Security Details (Ch. 5.7): `FIIQ` (v001), `FIIP` (v001)
      - `CT0200` MMI Issuance (Ch. 5.8): `FMIN` (v003), `FMIA` (v003),
        `FMID` (v001), `FMIQ` (v003), `FMIP` (v003)
    * Chapter 6 — Participants:
      - `CT0007` Participant Details (Ch. 6.2): `GPAN` (v006), `GPAD` (v001),
        `GPAQ` (v012), `GPAP` (v012), `GPTQ` (v002), `GPTP` (v002),
        `GPVQ` (v012), `GPRQ` (v002), `GPRP` (v002), `GPAA` (v002/v003)
      - `CT0054` Trade Feed Settlement Participants (Ch. 6.3): `GTSQ` (v001), `GTSP` (v001)
      - `CT0055` CCP Clearings (Ch. 6.4): `GCCQ` (v001/v002), `GCCP` (v001/v002)
      - `CT0071` Central Sponsor Details (Ch. 6.5): `QSPQ` (v001), `QSPP` (v001)
      - `CT0074` TSO Participant Details (Ch. 6.6): `GTPQ` (v001), `GTPP` (v001)
      - `CT0201` MMI Issuers (Ch. 6.7): `GIRQ` (v001), `GIRP` (v001),
        `GIEQ` (v001), `GIEP` (v001)
    * Chapter 7 — Member Accounts:
      - `CT0010` Member Accounts (Ch. 7.2): `IMAN` (v005), `IMAA` (v005),
        `IMAD` (v001), `IMAQ` (v005), `IMAP` (v005)
      - `CT0068` Repo Member Accounts (Ch. 7.3): `IMRQ` (v001), `IMRP` (v001)
      - `CT0072` Direct Input Option Details (Ch. 7.4): `IDIQ` (v002/v003),
        `IDIP` (v002/v003), `IDIA` (v002/v003)
      - `CT0073` Settlement Netting Option Details (Ch. 7.5): `INOQ` (v002),
        `INOP` (v002), `INOA` (v002)
      - `CT0077` Member Account Voting Options (Ch. 7.6): `IVOA` (v001),
        `IVOQ` (v001), `IVOP` (v001)
      - `CT0078` Voting Service Provider Member Accounts (Ch. 7.7):
        `KVAQ` (v001), `KVAP` (v001)
      - `CT0208` Auto Splitting Options (Ch. 7.8): `IASQ` (v001), `IASP` (v001),
        `IASA` (v001)
    * Chapter 8 — Caps and Cash Memorandum Accounts:
      - `CT0011` Caps (Ch. 8.2): `JCPN` (v001/v002), `JCPA` (v001/v002),
        `JCPD` (v001), `JCBD` (v001), `JCPQ` (v002/v003), `JCPP` (v002/v003),
        `JCSA` (v002), `JCUQ` (v001), `JCUP` (v001)
      - `CT0012` Cash Memorandum Account Details (Ch. 8.3): `JCMN` (v001),
        `JCMA` (v001), `JCMQ` (v001), `JCMP` (v001)
    * Chapter 9 — Corporate Actions and Proxy Voting:
      - `CT0002` Corporate Actions (Ch. 9.2): `KCAQ` (v007/v008/v009),
        `KCAP` (v007/v008/v009)
      - `CT0048` Transaction Corporate Action Options (Ch. 9.3): `ACON` (v001),
        `ACOD` (v001), `ACOQ` (v003/v004), `ACOP` (v003/v004)
      - `CT0075` Meeting Announcements (Ch. 9.4): `KMAN` (v002/v003),
        `KMAA` (v002/v003), `KMAD` (v001), `KMAQ` (v002/v003), `KMAP` (v002/v003)
      - `CT0076` Meeting Results (Ch. 9.5): `KMRA` (v001), `KMRQ` (v001),
        `KMRP` (v001)
      - `CT0083` Proxy Instruction Details (Ch. 9.6): `KPIN` (v001/v002),
        `KPIA` (v001/v002), `KPID` (v001), `KPIP` (v001/v002)
      - `CT0084` Proxy Instruction Request (Ch. 9.7): `KPIQ` (v001/v002)
      - `CT0085` Proxy Instruction Status (Ch. 9.8): `KPHQ` (v001/v002),
        `KPSQ` (v001/v002), `KPSP` (v001/v002), `KAHQ` (v001), `KAHP` (v001)
      - `CT0086` Issuer's Agent Proxy Instruction Request (Ch. 9.9):
        `KPAQ` (v001/v002)
      - `CT0230` Execution Confirmation Details (Ch. 9.10): `KVCN` (v001),
        `KVCA` (v001), `KVCP` (v001)
      - `CT0231` Execution Confirmation Request (Ch. 9.11): `KVCQ` (v001)
      - `CT0204` Dividend Election Details (Ch. 9.12): `KMIN` (v001),
        `KMIA` (v001), `KMID` (v001), `KMIQ` (v001), `KMIP` (v001), `KMHQ` (v001),
        `KMHP` (v001)
    * Chapter 10 — Core Transactions:
      - `CT0020` Transactions (Ch. 10.2): `ADVN` (v008), `AATN` (v007),
        `ACDN` (v003), `ALNN` (v004), `ARAN` (v001/v002), `ASDN` (v005),
        `ASWN` (v005), `ATEN` (v001), `AFEN` (v001), `AUSN` (v001),
        `ARTN` (v004), `AXDN` (v004), `ARCN` (v002), `ASTN` (v002),
        `AESN` (v001), `ARPN` (v002), `ASBN` (v001), `APYN` (v001),
        `ATXA` (v006), `ATXD` (v001), `ATXP` (v018), `ATSQ` (v003)
      - `CT0023` Transaction Request (Ch. 10.3): `ATXQ` (v018)
      - `CT0026` Transaction Status (Ch. 10.4): `ATHQ` (v003), `ATSP` (v003)
      - `CT0052` Stock Movements (Ch. 10.5): `ASMQ` (v002), `ASMP` (v002)
      - `CT0102` Failed Transactions (Ch. 10.6): `AFTQ` (v001), `AFTP` (v001)
    * Chapter 11 — Deliveries By Value:
      - `CT0031` Delivery by Value (Ch. 11.2): `NDDN` (v007), `NDDA` (v003),
        `NDDD` (v001), `NDDQ` (v007), `NDDP` (v007), `NSDQ` (v001), `NSDP` (v001)
      - `CT0047` DBV Stock Valuation (Ch. 11.3): `NVTQ` (v003/v004),
        `NVTP` (v003/v004), `NVDQ` (v002/v003), `NVDP` (v002/v003)
      - `CT0215` Term DBV Adjustments (Ch. 11.4): `NTAN` (v001/v002),
        `NTAA` (v001), `NTAQ` (v001/v002), `NTAP` (v001/v002), `NTTQ` (v001),
        `NTTP` (v001)
    * Chapter 15 — Other Transaction Messages:
      - `CT0019` Stock Deposit Certificates (Ch. 15.2): `ASCN` (v001), `ASCD` (v001)
      - `CT0028` Buyer Accept (Ch. 15.3): `ABAN` (v002)
      - `CT0036` Linking Instruction (Ch. 15.4): `ACXQ` (v002), `ACXP` (v002)
      - `CT0040` Tolerance Match Transactions (Ch. 15.5): `ATMQ` (v001), `ATMP` (v001)
      - `CT0067` Receiving Agent Accept/Reject (Ch. 15.6): `AEAN` (v001), `AEAD` (v001)
      - `CT0205` Tax Voucher Amend (Ch. 15.7): `AVCA` (v001)
    * Chapter 16 — Cash Positions and Cash Postings:
      - `CT0006` Cash Positions (Ch. 16.2): `CCPQ` (v002), `CCPP` (v002),
        `CMPQ` (v002), `CMPP` (v002), `CBPQ` (v001), `CBPP` (v001)
      - `CT0013` Cash Postings (Ch. 16.3): `EBPQ` (v002), `EBPP` (v002),
        `ECPQ` (v001/v002), `ECPP` (v001/v002)
    * Chapter 17 — Stock Balances and Stock Postings:
      - `CT0003` Stock Balances (Ch. 17.2): `BSBQ` (v003/v004/v005),
        `BSBP` (v003/v004/v005), `BEBQ` (v001), `BEBP` (v001), `BSRQ` (v001),
        `BSRP` (v001), `BCBQ` (v001), `BCBP` (v001), `BSCQ` (v001), `BSCP` (v001)
      - `CT0005` Stock Postings (Ch. 17.3): `DSPQ` (v001/v002),
        `DSPP` (v001/v002), `DEPQ` (v001), `DEPP` (v001), `AOCQ` (v001),
        `AOCP` (v001)
      - `CT0064` Repo Balance (Ch. 17.4): `BRBQ` (v001), `BRBP` (v001)
      - `CT0079` Voting Stock Balances (Ch. 17.5): `KVSQ` (v001), `KVSP` (v001)
      - `CT0216` Funds Group 1 & 2 Unit Balances (Ch. 17.6): `BFGQ` (v001),
        `BFGP` (v001)
    * Chapter 18 — Open Balances and Open Transactions:
      - `CT0037` Open Stock Balances (Ch. 18.2): `BOSQ` (v001), `BOSP` (v001)
      - `CT0038` Open Cash Balances (Ch. 18.3): `BOCQ` (v001), `BOCP` (v001)
      - `CT0039` Open Transactions (Ch. 18.4): `AOTQ` (v001), `AOTP` (v001),
        `AUTQ` (v001/v002), `AUTP` (v001/v002)
    * Template `CT0018` — Register Update Requests (Chapter 21.2):
      `LRRA` (v001), `LRRQ` (v001/v002), `LSDP` (v001), `LSWP` (v001),
      `LPPP` (v001/v002), `LCRP` (v001), `LRAP` (v001), `LSTP` (v001), `LSRP` (v001)
    * Template `CT0021` — Register Reconciliation (Chapter 21.3):
      `MRSQ` (v001), `MRAQ` (v001/v002), `MRCQ` (v001/v002), `MRXQ` (v001)
    * Template `CT0220` — Registrar Control Total Maintenance (Chapter 21.4):
      `AUBN` (v001), `AUBD` (v001)
    * Template `CT0221` — Registrar Control Batch Details (Chapter 21.5):
      `AUBQ` (v001), `AUBP` (v001)
    * Template `CT0222` — Registrar Batch Transaction Details (Chapter 21.6):
      `ABTQ` (v001), `ABTP` (v001)
    * Template `CT0226` — Security Reconciliation Request (Chapter 21.7):
      `FSRQ` (v001)
    * Template `CT0227` — Security Reconciliation Response (Chapter 21.8):
      `FSRP` (v001)
    * Template `CT0014` — File Changes (Chapter 25.2):
      `QFCQ` (v023/v024/v025)
    * Template `CT0015` — Status Requests / File-Ack Messages (Chapter 26.2):
      `OFTQ` (v001), `OFTP` (v001), `OFNP` (v001), `OFIQ` (v001),
      `OAKP` (v001), `ONKP` (v001)
    * Template `CT0009` — Investor Details (Chapter 27.2):
      `HIDA` (v001), `HIAA` (v001), `HPIA` (v001)
    * Chapter 30 — Transaction Reports:
      - `CT0211` Transaction Report Request (Ch. 30.2): `ATRQ` (v001)
      - `CT0212` Transaction Report Response (Ch. 30.3): `ATRP` (v001)
      - `CT0213` Transaction Report Delete (Ch. 30.4): `ATRD` (v001)
      - `CT0209` Transaction Report Status Change Request (Ch. 30.5): `ARSQ` (v001)
      - `CT0210` Transaction Report Status Change Response (Ch. 30.6): `ARSP` (v001)

  Unrecognized data sub-messages are preserved as `%FtDexParser.RawSubMessage{}`
  by default, or rejected when `unknown_messages: :error` is passed.

  In default `:crlf` mode, valid input is decoded by a single-pass compiled
  binary cursor with zero intermediate `%FtDexParser.Field{}` structs; any
  malformed input falls back to the field-based parser for full contextual
  diagnostics. For large files, `stream_file/2` and `parse_stream/2` yield
  `%Header{}`, message structs, and `%Trailer{}` lazily in constant memory.

  ## Options

    * `:line_endings` - `:crlf` (default, strict per Section 3.4.1.3) or `:any`
      (accepts `\\r\\n` or `\\n`, with an optional final terminator).
    * `:unknown_messages` - `:raw` (default) or `:error`.
  """

  alias FtDexParser.{
    CrestHeader,
    Cursor,
    Encoder,
    Error,
    Field,
    File,
    Header,
    RawSubMessage,
    Trailer
  }

  alias FtDexParser.Messages.{
    AATN,
    ABAN,
    ABTP,
    ABTQ,
    ACDN,
    ACOD,
    ACON,
    ACOP,
    ACOQ,
    ACXP,
    ACXQ,
    ADVN,
    AEAD,
    AEAN,
    AESN,
    AFEN,
    AFTP,
    AFTQ,
    ALNN,
    AOCP,
    AOCQ,
    AOTP,
    AOTQ,
    APYN,
    ARAN,
    ARCN,
    ARPN,
    ARSP,
    ARSQ,
    ARTN,
    ASBN,
    ASCD,
    ASCN,
    ASDN,
    ASMP,
    ASMQ,
    ASTN,
    ASWN,
    ATEN,
    ATHQ,
    ATMP,
    ATMQ,
    ATRD,
    ATRP,
    ATRQ,
    ATSP,
    ATSQ,
    ATXA,
    ATXD,
    ATXP,
    ATXQ,
    AUBD,
    AUBN,
    AUBP,
    AUBQ,
    AUSN,
    AUTP,
    AUTQ,
    AVCA,
    AXDN,
    BCBP,
    BCBQ,
    BEBP,
    BEBQ,
    BFGP,
    BFGQ,
    BOCP,
    BOCQ,
    BOSP,
    BOSQ,
    BRBP,
    BRBQ,
    BSBP,
    BSBQ,
    BSCP,
    BSCQ,
    BSRP,
    BSRQ,
    CBPP,
    CBPQ,
    CCPP,
    CCPQ,
    CMPP,
    CMPQ,
    DEPP,
    DEPQ,
    DSPP,
    DSPQ,
    EBPP,
    EBPQ,
    ECPP,
    ECPQ,
    FCPP,
    FCPQ,
    FIIP,
    FIIQ,
    FMIA,
    FMID,
    FMIN,
    FMIP,
    FMIQ,
    FSDP,
    FSDQ,
    FSEP,
    FSEQ,
    FSFP,
    FSFQ,
    FSPP,
    FSPQ,
    FSRP,
    FSRQ,
    FXRP,
    FXRQ,
    FXSP,
    FXSQ,
    GCCP,
    GCCQ,
    GIEP,
    GIEQ,
    GIRP,
    GIRQ,
    GPAA,
    GPAD,
    GPAN,
    GPAP,
    GPAQ,
    GPRP,
    GPRQ,
    GPTP,
    GPTQ,
    GPVQ,
    GTPP,
    GTPQ,
    GTSP,
    GTSQ,
    HIAA,
    HIDA,
    HPIA,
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
    JCBD,
    JCMA,
    JCMN,
    JCMP,
    JCMQ,
    JCPA,
    JCPD,
    JCPN,
    JCPP,
    JCPQ,
    JCSA,
    JCUP,
    JCUQ,
    KAHP,
    KAHQ,
    KCAP,
    KCAQ,
    KMAA,
    KMAD,
    KMAN,
    KMAP,
    KMAQ,
    KMHP,
    KMHQ,
    KMIA,
    KMID,
    KMIN,
    KMIP,
    KMIQ,
    KMRA,
    KMRP,
    KMRQ,
    KPAQ,
    KPHQ,
    KPIA,
    KPID,
    KPIN,
    KPIP,
    KPIQ,
    KPSP,
    KPSQ,
    KVAP,
    KVAQ,
    KVCA,
    KVCN,
    KVCP,
    KVCQ,
    KVSP,
    KVSQ,
    LCRP,
    LPPP,
    LRAP,
    LRRA,
    LRRQ,
    LSDP,
    LSRP,
    LSTP,
    LSWP,
    MRAQ,
    MRCQ,
    MRSQ,
    MRXQ,
    NDDA,
    NDDD,
    NDDN,
    NDDP,
    NDDQ,
    NSDP,
    NSDQ,
    NTAA,
    NTAN,
    NTAP,
    NTAQ,
    NTTP,
    NTTQ,
    NVDP,
    NVDQ,
    NVTP,
    NVTQ,
    OAKP,
    OFIQ,
    OFNP,
    OFTP,
    OFTQ,
    ONKP,
    QFCQ,
    QSPP,
    QSPQ
  }

  @control_types ["ZHDR", "ZTLR"]

  @message_parsers %{
    # CT0001 – Security Details (Chapter 5.2)
    "FSEQ" => FSEQ,
    "FSEP" => FSEP,
    "FSPQ" => FSPQ,
    "FSPP" => FSPP,
    "FSFQ" => FSFQ,
    "FSFP" => FSFP,
    # CT0049 – Security Cross Border Links (Chapter 5.3)
    "FXSQ" => FXSQ,
    "FXSP" => FXSP,
    # CT0050 – Debt Security Price (Chapter 5.4)
    "FSDQ" => FSDQ,
    "FSDP" => FSDP,
    # CT0051 – Strip Cross Reference (Chapter 5.5)
    "FXRQ" => FXRQ,
    "FXRP" => FXRP,
    # CT0063 – CCP Security Prices (Chapter 5.6)
    "FCPQ" => FCPQ,
    "FCPP" => FCPP,
    # CT0088 – Issuer Security Details (Chapter 5.7)
    "FIIQ" => FIIQ,
    "FIIP" => FIIP,
    # CT0200 – MMI Issuance (Chapter 5.8)
    "FMIN" => FMIN,
    "FMIA" => FMIA,
    "FMID" => FMID,
    "FMIQ" => FMIQ,
    "FMIP" => FMIP,
    # CT0007 – Participant Details (Chapter 6.2)
    "GPAN" => GPAN,
    "GPAD" => GPAD,
    "GPAQ" => GPAQ,
    "GPAP" => GPAP,
    "GPTQ" => GPTQ,
    "GPTP" => GPTP,
    "GPVQ" => GPVQ,
    "GPRQ" => GPRQ,
    "GPRP" => GPRP,
    "GPAA" => GPAA,
    # CT0054 – Trade Feed Settlement Participants (Chapter 6.3)
    "GTSQ" => GTSQ,
    "GTSP" => GTSP,
    # CT0055 – CCP Clearings (Chapter 6.4)
    "GCCQ" => GCCQ,
    "GCCP" => GCCP,
    # CT0071 – Central Sponsor Details (Chapter 6.5)
    "QSPQ" => QSPQ,
    "QSPP" => QSPP,
    # CT0074 – TSO Participant Details (Chapter 6.6)
    "GTPQ" => GTPQ,
    "GTPP" => GTPP,
    # CT0201 – MMI Issuers (Chapter 6.7)
    "GIRQ" => GIRQ,
    "GIRP" => GIRP,
    "GIEQ" => GIEQ,
    "GIEP" => GIEP,
    # CT0010 – Member Accounts (Chapter 7.2)
    "IMAN" => IMAN,
    "IMAA" => IMAA,
    "IMAD" => IMAD,
    "IMAQ" => IMAQ,
    "IMAP" => IMAP,
    # CT0068 – Repo Member Accounts (Chapter 7.3)
    "IMRQ" => IMRQ,
    "IMRP" => IMRP,
    # CT0072 – Direct Input Option Details (Chapter 7.4)
    "IDIQ" => IDIQ,
    "IDIP" => IDIP,
    "IDIA" => IDIA,
    # CT0073 – Settlement Netting Option Details (Chapter 7.5)
    "INOQ" => INOQ,
    "INOP" => INOP,
    "INOA" => INOA,
    # CT0077 – Member Account Voting Options (Chapter 7.6)
    "IVOA" => IVOA,
    "IVOQ" => IVOQ,
    "IVOP" => IVOP,
    # CT0078 – Voting Service Provider Member Accounts (Chapter 7.7)
    "KVAQ" => KVAQ,
    "KVAP" => KVAP,
    # CT0208 – Auto Splitting Options (Chapter 7.8)
    "IASQ" => IASQ,
    "IASP" => IASP,
    "IASA" => IASA,
    # CT0011 – Caps (Chapter 8.2)
    "JCPN" => JCPN,
    "JCPA" => JCPA,
    "JCPD" => JCPD,
    "JCBD" => JCBD,
    "JCPQ" => JCPQ,
    "JCPP" => JCPP,
    "JCSA" => JCSA,
    "JCUQ" => JCUQ,
    "JCUP" => JCUP,
    # CT0012 – Cash Memorandum Account Details (Chapter 8.3)
    "JCMN" => JCMN,
    "JCMA" => JCMA,
    "JCMQ" => JCMQ,
    "JCMP" => JCMP,
    # CT0002 – Corporate Actions (Chapter 9.2)
    "KCAQ" => KCAQ,
    "KCAP" => KCAP,
    # CT0048 – Transaction Corporate Action Options (Chapter 9.3)
    "ACON" => ACON,
    "ACOD" => ACOD,
    "ACOQ" => ACOQ,
    "ACOP" => ACOP,
    # CT0075 – Meeting Announcements (Chapter 9.4)
    "KMAN" => KMAN,
    "KMAA" => KMAA,
    "KMAD" => KMAD,
    "KMAQ" => KMAQ,
    "KMAP" => KMAP,
    # CT0076 – Meeting Results (Chapter 9.5)
    "KMRA" => KMRA,
    "KMRQ" => KMRQ,
    "KMRP" => KMRP,
    # CT0083 – Proxy Instruction Details (Chapter 9.6)
    "KPIN" => KPIN,
    "KPIA" => KPIA,
    "KPID" => KPID,
    "KPIP" => KPIP,
    # CT0084 – Proxy Instruction Request (Chapter 9.7)
    "KPIQ" => KPIQ,
    # CT0085 – Proxy Instruction Status (Chapter 9.8)
    "KPHQ" => KPHQ,
    "KPSQ" => KPSQ,
    "KPSP" => KPSP,
    "KAHQ" => KAHQ,
    "KAHP" => KAHP,
    # CT0086 – Issuer's Agent Proxy Instruction Request (Chapter 9.9)
    "KPAQ" => KPAQ,
    # CT0230 – Execution Confirmation Details (Chapter 9.10)
    "KVCN" => KVCN,
    "KVCA" => KVCA,
    "KVCP" => KVCP,
    # CT0231 – Execution Confirmation Request (Chapter 9.11)
    "KVCQ" => KVCQ,
    # CT0204 – Dividend Election Details (Chapter 9.12)
    "KMIN" => KMIN,
    "KMIA" => KMIA,
    "KMID" => KMID,
    "KMIQ" => KMIQ,
    "KMIP" => KMIP,
    "KMHQ" => KMHQ,
    "KMHP" => KMHP,
    # CT0020 – Transactions (Chapter 10.2)
    "ADVN" => ADVN,
    "AATN" => AATN,
    "ACDN" => ACDN,
    "ALNN" => ALNN,
    "ARAN" => ARAN,
    "ASDN" => ASDN,
    "ASWN" => ASWN,
    "ATEN" => ATEN,
    "AFEN" => AFEN,
    "AUSN" => AUSN,
    "ARTN" => ARTN,
    "AXDN" => AXDN,
    "ARCN" => ARCN,
    "ASTN" => ASTN,
    "AESN" => AESN,
    "ARPN" => ARPN,
    "ASBN" => ASBN,
    "APYN" => APYN,
    "ATXA" => ATXA,
    "ATXD" => ATXD,
    "ATXP" => ATXP,
    "ATSQ" => ATSQ,
    # CT0023 – Transaction Request (Chapter 10.3)
    "ATXQ" => ATXQ,
    # CT0026 – Transaction Status (Chapter 10.4)
    "ATHQ" => ATHQ,
    "ATSP" => ATSP,
    # CT0052 – Stock Movements (Chapter 10.5)
    "ASMQ" => ASMQ,
    "ASMP" => ASMP,
    # CT0102 – Failed Transactions (Chapter 10.6)
    "AFTQ" => AFTQ,
    "AFTP" => AFTP,
    # CT0031 – Delivery by Value (Chapter 11.2)
    "NDDN" => NDDN,
    "NDDA" => NDDA,
    "NDDD" => NDDD,
    "NDDQ" => NDDQ,
    "NDDP" => NDDP,
    "NSDQ" => NSDQ,
    "NSDP" => NSDP,
    # CT0047 – DBV Stock Valuation (Chapter 11.3)
    "NVTQ" => NVTQ,
    "NVTP" => NVTP,
    "NVDQ" => NVDQ,
    "NVDP" => NVDP,
    # CT0215 – Term DBV Adjustments (Chapter 11.4)
    "NTAN" => NTAN,
    "NTAA" => NTAA,
    "NTAQ" => NTAQ,
    "NTAP" => NTAP,
    "NTTQ" => NTTQ,
    "NTTP" => NTTP,
    # CT0019 – Stock Deposit Certificates (Chapter 15.2)
    "ASCN" => ASCN,
    "ASCD" => ASCD,
    # CT0028 – Buyer Accept (Chapter 15.3)
    "ABAN" => ABAN,
    # CT0036 – Linking Instruction (Chapter 15.4)
    "ACXQ" => ACXQ,
    "ACXP" => ACXP,
    # CT0040 – Tolerance Match Transactions (Chapter 15.5)
    "ATMQ" => ATMQ,
    "ATMP" => ATMP,
    # CT0067 – Receiving Agent Accept/Reject (Chapter 15.6)
    "AEAN" => AEAN,
    "AEAD" => AEAD,
    # CT0205 – Tax Voucher Amend (Chapter 15.7)
    "AVCA" => AVCA,
    # CT0006 – Cash Positions (Chapter 16.2)
    "CCPQ" => CCPQ,
    "CCPP" => CCPP,
    "CMPQ" => CMPQ,
    "CMPP" => CMPP,
    "CBPQ" => CBPQ,
    "CBPP" => CBPP,
    # CT0013 – Cash Postings (Chapter 16.3)
    "EBPQ" => EBPQ,
    "EBPP" => EBPP,
    "ECPQ" => ECPQ,
    "ECPP" => ECPP,
    # CT0003 – Stock Balances (Chapter 17.2)
    "BSBQ" => BSBQ,
    "BSBP" => BSBP,
    "BEBQ" => BEBQ,
    "BEBP" => BEBP,
    "BSRQ" => BSRQ,
    "BSRP" => BSRP,
    "BCBQ" => BCBQ,
    "BCBP" => BCBP,
    "BSCQ" => BSCQ,
    "BSCP" => BSCP,
    # CT0005 – Stock Postings (Chapter 17.3)
    "DSPQ" => DSPQ,
    "DSPP" => DSPP,
    "DEPQ" => DEPQ,
    "DEPP" => DEPP,
    "AOCQ" => AOCQ,
    "AOCP" => AOCP,
    # CT0064 – Repo Balance (Chapter 17.4)
    "BRBQ" => BRBQ,
    "BRBP" => BRBP,
    # CT0079 – Voting Stock Balances (Chapter 17.5)
    "KVSQ" => KVSQ,
    "KVSP" => KVSP,
    # CT0216 – Funds Group 1 and 2 Unit Balances (Chapter 17.6)
    "BFGQ" => BFGQ,
    "BFGP" => BFGP,
    # CT0037 – Open Stock Balances (Chapter 18.2)
    "BOSQ" => BOSQ,
    "BOSP" => BOSP,
    # CT0038 – Open Cash Balances (Chapter 18.3)
    "BOCQ" => BOCQ,
    "BOCP" => BOCP,
    # CT0039 – Open Transactions (Chapter 18.4)
    "AOTQ" => AOTQ,
    "AOTP" => AOTP,
    "AUTQ" => AUTQ,
    "AUTP" => AUTP,
    # CT0018 – Register Update Requests (Chapter 21.2)
    "LRRA" => LRRA,
    "LRRQ" => LRRQ,
    "LSDP" => LSDP,
    "LSWP" => LSWP,
    "LPPP" => LPPP,
    "LCRP" => LCRP,
    "LRAP" => LRAP,
    "LSTP" => LSTP,
    "LSRP" => LSRP,
    # CT0021 – Register Reconciliation (Chapter 21.3)
    "MRSQ" => MRSQ,
    "MRAQ" => MRAQ,
    "MRCQ" => MRCQ,
    "MRXQ" => MRXQ,
    # CT0220 – Registrar Control Total Maintenance (Chapter 21.4)
    "AUBN" => AUBN,
    "AUBD" => AUBD,
    # CT0221 – Registrar Control Batch Details (Chapter 21.5)
    "AUBQ" => AUBQ,
    "AUBP" => AUBP,
    # CT0222 – Registrar Batch Transaction Details (Chapter 21.6)
    "ABTQ" => ABTQ,
    "ABTP" => ABTP,
    # CT0226 / CT0227 – Security Reconciliation (Chapters 21.7–21.8)
    "FSRQ" => FSRQ,
    "FSRP" => FSRP,
    # CT0014 – File Changes (Chapter 25.2)
    "QFCQ" => QFCQ,
    # CT0015 – Status Requests / File-Ack Messages (Chapter 26.2)
    "OFTQ" => OFTQ,
    "OFTP" => OFTP,
    "OFNP" => OFNP,
    "OFIQ" => OFIQ,
    "OAKP" => OAKP,
    "ONKP" => ONKP,
    # CT0009 – Investor Details (Chapter 27.2)
    "HIDA" => HIDA,
    "HIAA" => HIAA,
    "HPIA" => HPIA,
    # CT0209–CT0213 – Transaction Report Messages (Chapter 30)
    "ATRQ" => ATRQ,
    "ATRP" => ATRP,
    "ATRD" => ATRD,
    "ARSQ" => ARSQ,
    "ARSP" => ARSP
  }

  @type stream_item :: Header.t() | File.sub_message() | Trailer.t()

  @doc """
  Parses a complete FT DEX file transfer message (`ZHDR`, one or more data
  sub-messages, and `ZTLR`).
  """
  @spec parse(binary(), keyword()) :: {:ok, File.t()} | {:error, Error.t()}
  def parse(binary, opts \\ []) when is_binary(binary) do
    line_endings = validate_line_endings!(opts)
    unknown_mode = validate_unknown_mode!(opts)

    if line_endings == :crlf do
      case parse_fast(binary, unknown_mode) do
        {:ok, _} = ok -> ok
        :error -> parse_fields(binary, opts, unknown_mode)
      end
    else
      parse_fields(binary, opts, unknown_mode)
    end
  end

  @doc """
  Same as `parse/2`, raising `FtDexParser.Error` on failure.
  """
  @spec parse!(binary(), keyword()) :: File.t()
  def parse!(binary, opts \\ []) when is_binary(binary) do
    case parse(binary, opts) do
      {:ok, file} -> file
      {:error, error} -> raise error
    end
  end

  @doc """
  Reads a file from disk and parses it with `parse/2`.
  """
  @spec parse_file(Path.t(), keyword()) ::
          {:ok, File.t()} | {:error, Error.t() | Elixir.File.posix()}
  def parse_file(path, opts \\ []) do
    case Elixir.File.read(path) do
      {:ok, binary} -> parse(binary, opts)
      {:error, _} = err -> err
    end
  end

  @doc """
  Lazily streams an FT DEX file from disk in constant memory, yielding
  `{:ok, %Header{} | sub_message() | %Trailer{}}` tuples and halting on the
  first `{:error, %FtDexParser.Error{}}`.

  Accepts all `parse/2` options plus `:chunk_size` (default `65_536` bytes).
  """
  @spec stream_file(Path.t(), keyword()) ::
          Enumerable.t({:ok, stream_item()} | {:error, Error.t()})
  def stream_file(path, opts \\ []) do
    FtDexParser.Stream.stream_file(path, opts)
  end

  @doc """
  Lazily parses any enumerable of binary chunks (arbitrary chunk boundaries,
  including single-byte chunks), yielding `{:ok, %Header{} | sub_message() | %Trailer{}}`
  tuples and halting on the first `{:error, %FtDexParser.Error{}}`.
  """
  @spec parse_stream(Enumerable.t(binary()), keyword()) ::
          Enumerable.t({:ok, stream_item()} | {:error, Error.t()})
  def parse_stream(chunks, opts \\ []) do
    FtDexParser.Stream.parse_stream(chunks, opts)
  end

  @doc """
  Parses a single standalone data sub-message (without `ZHDR`/`ZTLR` envelope).
  """
  @spec parse_sub_message(binary(), keyword()) :: {:ok, File.sub_message()} | {:error, Error.t()}
  def parse_sub_message(binary, opts \\ []) when is_binary(binary) do
    line_endings = validate_line_endings!(opts)
    unknown_mode = validate_unknown_mode!(opts)

    if line_endings == :crlf do
      case parse_sub_message_fast(binary, unknown_mode) do
        {:ok, _} = ok -> ok
        :error -> parse_sub_message_fields(binary, opts, unknown_mode)
      end
    else
      parse_sub_message_fields(binary, opts, unknown_mode)
    end
  end

  @doc """
  Encodes a complete `%FtDexParser.File{}` (`ZHDR`, one or more data
  sub-messages, and `ZTLR`) into a validated FT DEX wire binary.

  ## Options

    * `:line_endings` - `:crlf` (default, `\\r\\n` per Section 3.4.1.3) or `:lf`
      (`\\n`).
    * `:unknown_messages` - `:raw` (default) or `:error`.
  """
  @spec encode(File.t(), keyword()) :: {:ok, binary()} | {:error, Error.t()}
  defdelegate encode(file, opts \\ []), to: Encoder

  @doc """
  Same as `encode/2`, raising `FtDexParser.Error` on failure.
  """
  @spec encode!(File.t(), keyword()) :: binary()
  defdelegate encode!(file, opts \\ []), to: Encoder

  @doc """
  Encodes a complete `%FtDexParser.File{}` into validated IOdata.
  """
  @spec encode_iodata(File.t(), keyword()) :: {:ok, iodata()} | {:error, Error.t()}
  defdelegate encode_iodata(file, opts \\ []), to: Encoder

  @doc """
  Encodes a complete `%FtDexParser.File{}` and writes it to `path`.
  """
  @spec encode_file(File.t(), Path.t(), keyword()) ::
          :ok | {:error, Error.t() | Elixir.File.posix()}
  defdelegate encode_file(file, path, opts \\ []), to: Encoder

  @doc """
  Encodes a single standalone data sub-message struct (without `ZHDR`/`ZTLR`)
  into a validated FT DEX wire binary.
  """
  @spec encode_sub_message(File.sub_message(), keyword()) :: {:ok, binary()} | {:error, Error.t()}
  defdelegate encode_sub_message(message, opts \\ []), to: Encoder

  @doc """
  Same as `encode_sub_message/2`, raising `FtDexParser.Error` on failure.
  """
  @spec encode_sub_message!(File.sub_message(), keyword()) :: binary()
  defdelegate encode_sub_message!(message, opts \\ []), to: Encoder

  @doc """
  Encodes a single standalone data sub-message struct (without `ZHDR`/`ZTLR`)
  into validated IOdata.
  """
  @spec encode_sub_message_iodata(File.sub_message(), keyword()) ::
          {:ok, iodata()} | {:error, Error.t()}
  defdelegate encode_sub_message_iodata(message, opts \\ []), to: Encoder

  @doc """
  Lazily encodes an enumerable of `%Header{}`, data sub-messages, and
  `%Trailer{}` in constant memory, yielding `{:ok, iodata()}` per item and
  halting immediately after the first `{:error, %FtDexParser.Error{}}`.
  """
  @spec encode_stream(Enumerable.t(stream_item()), keyword()) ::
          Enumerable.t({:ok, iodata()} | {:error, Error.t()})
  defdelegate encode_stream(items, opts \\ []), to: Encoder

  # --- Internal helpers shared with FtDexParser.Stream & differential tests ---

  @doc false
  def __message_parsers__, do: @message_parsers

  @doc false
  def parser_for(type), do: Map.fetch(@message_parsers, type)

  @doc false
  def validate_line_endings!(opts) do
    case Keyword.get(opts, :line_endings, :crlf) do
      mode when mode in [:crlf, :any] ->
        mode

      other ->
        raise ArgumentError,
              "invalid :line_endings option #{inspect(other)}, expected :crlf or :any"
    end
  end

  @doc false
  def validate_unknown_mode!(opts) do
    case Keyword.get(opts, :unknown_messages, :raw) do
      mode when mode in [:raw, :error] ->
        mode

      other ->
        raise ArgumentError,
              "invalid :unknown_messages option #{inspect(other)}, expected :raw or :error"
    end
  end

  @doc false
  def parse_fields(binary, opts \\ []) when is_binary(binary) do
    _ = validate_line_endings!(opts)
    unknown_mode = validate_unknown_mode!(opts)
    parse_fields(binary, opts, unknown_mode)
  end

  @doc false
  def parse_sub_message_fields(binary, opts \\ []) when is_binary(binary) do
    _ = validate_line_endings!(opts)
    unknown_mode = validate_unknown_mode!(opts)
    parse_sub_message_fields(binary, opts, unknown_mode)
  end

  @doc false
  def decode_data_sub_message_fields(fields, response?, unknown_mode) do
    decode_data_sub_message(fields, response?, unknown_mode)
  end

  # --- Single-pass CRLF binary cursor fast path ---

  defp parse_fast(binary, unknown_mode) do
    case Header.parse_bin(binary, 1) do
      {:ok, %Header{item_number: 1} = header, rest, line} ->
        parse_fast_body(rest, line, 2, Header.response?(header), unknown_mode, header, [])

      _ ->
        :error
    end
  end

  defp parse_fast_body(
         <<":79:/HSMT/ZTLR\r\n", _::binary>> = rest,
         line,
         expected_item,
         _response?,
         _unknown_mode,
         header,
         acc
       )
       when expected_item > 2 do
    case Trailer.parse_bin(rest, line) do
      {:ok, %Trailer{item_number: ^expected_item, item_count: ^expected_item} = trailer, <<>>,
       _end_line} ->
        {:ok, %File{header: header, messages: :lists.reverse(acc), trailer: trailer}}

      _ ->
        :error
    end
  end

  defp parse_fast_body(
         <<":79:/HSMT/ZTLR\r\n", _::binary>>,
         _line,
         _expected_item,
         _response?,
         _unknown_mode,
         _header,
         _acc
       ) do
    :error
  end

  defp parse_fast_body(rest, line, expected_item, response?, unknown_mode, header, acc) do
    case CrestHeader.parse_bin(rest, line) do
      {:ok, %CrestHeader{sub_message_type: type}, _body_rest, _body_line}
      when type in @control_types ->
        :error

      {:ok, %CrestHeader{item_number: ^expected_item, item_response_number: rsq} = crest_header,
       body_rest, body_line}
      when (response? and not is_nil(rsq)) or (not response? and is_nil(rsq)) ->
        case dispatch_fast(crest_header, body_rest, body_line, unknown_mode) do
          {:ok, msg, <<":79:/HSMT/", _::binary>> = next_rest, next_line} ->
            parse_fast_body(
              next_rest,
              next_line,
              expected_item + 1,
              response?,
              unknown_mode,
              header,
              [msg | acc]
            )

          _ ->
            :error
        end

      _ ->
        :error
    end
  end

  defp parse_sub_message_fast(binary, unknown_mode) do
    case CrestHeader.parse_bin(binary, 1) do
      {:ok, %CrestHeader{sub_message_type: type}, _body_rest, _body_line}
      when type in @control_types ->
        :error

      {:ok, crest_header, body_rest, body_line} ->
        case dispatch_fast(crest_header, body_rest, body_line, unknown_mode) do
          {:ok, msg, <<>>, _end_line} -> {:ok, msg}
          _ -> :error
        end

      :error ->
        :error
    end
  end

  defp dispatch_fast(%CrestHeader{sub_message_type: type} = header, body_rest, body_line, mode) do
    case Map.fetch(@message_parsers, type) do
      {:ok, parser} ->
        parser.parse_bin(header, body_rest, body_line)

      :error when mode == :raw ->
        case Cursor.read_raw_fields(body_rest, body_line, []) do
          {:ok, fields, rest, next_line} ->
            {:ok, %RawSubMessage{header: header, fields: fields}, rest, next_line}

          :error ->
            :error
        end

      :error ->
        :error
    end
  end

  # --- Field-based parser (handles `:any` line endings and cold error diagnostics) ---

  defp parse_fields(binary, opts, unknown_mode) do
    with {:ok, fields} <- Field.tokenize(binary, opts),
         {:ok, groups} <- Field.split_sub_messages(fields),
         {:ok, header_fields, body_groups, trailer_fields} <- split_envelope(groups),
         {:ok, header} <- Header.parse(header_fields),
         :ok <- check_item_number(header.item_number, 1, first_line(header_fields)),
         {:ok, messages, next_item} <-
           parse_body_groups(body_groups, 2, Header.response?(header), unknown_mode, []),
         {:ok, trailer} <- Trailer.parse(trailer_fields),
         :ok <- check_item_number(trailer.item_number, next_item, first_line(trailer_fields)),
         :ok <- check_item_count(trailer.item_count, next_item, first_line(trailer_fields)) do
      {:ok, %File{header: header, messages: messages, trailer: trailer}}
    end
  end

  defp parse_sub_message_fields(binary, opts, unknown_mode) do
    with {:ok, fields} <- Field.tokenize(binary, opts),
         {:ok, groups} <- Field.split_sub_messages(fields) do
      case groups do
        [single] ->
          decode_data_sub_message(single, nil, unknown_mode)

        [_first, second | _] ->
          {:error,
           Error.new(
             :multiple_sub_messages,
             "expected a single sub-message, found another starting at line #{first_line(second)}",
             line: first_line(second),
             field: ":79:/HSMT/"
           )}
      end
    end
  end

  defp split_envelope([only]) do
    case only do
      [%Field{tag: "79", codeword: "HSMT", value: "ZHDR"} | _] ->
        {:error,
         Error.new(
           :missing_trailer,
           "file transfer message is missing data sub-messages and ZTLR trailer",
           line: last_line(only)
         )}

      [%Field{} = first | _] ->
        {:error,
         Error.new(
           :invalid_header,
           "expected file transfer header ZHDR, got #{inspect(first.value)}",
           line: first.line,
           field: Field.format_key(first)
         )}
    end
  end

  defp split_envelope([header_fields, trailer_fields]) do
    with {:ok, _header} <- Header.parse(header_fields),
         {:ok, _trailer} <- Trailer.parse(trailer_fields) do
      {:error,
       Error.new(
         :missing_data_messages,
         "file transfer message must contain at least one data sub-message (Section 2.4.1)",
         line: first_line(trailer_fields)
       )}
    end
  end

  defp split_envelope([header_fields | rest]) do
    {body_groups, [trailer_fields]} = Enum.split(rest, -1)
    {:ok, header_fields, body_groups, trailer_fields}
  end

  defp parse_body_groups([], expected_item, _response?, _unknown_mode, acc) do
    {:ok, Enum.reverse(acc), expected_item}
  end

  defp parse_body_groups([group | rest], expected_item, response?, unknown_mode, acc) do
    with {:ok, msg} <- decode_data_sub_message(group, response?, unknown_mode),
         :ok <- check_item_number(msg.header.item_number, expected_item, first_line(group)) do
      parse_body_groups(rest, expected_item + 1, response?, unknown_mode, [msg | acc])
    end
  end

  defp decode_data_sub_message(
         [%Field{tag: "79", codeword: "HSMT", value: type, line: line} | _],
         _response?,
         _unknown_mode
       )
       when type in @control_types do
    {:error,
     Error.new(
       :unexpected_control_message,
       "unexpected control sub-message #{type} where a data sub-message was expected",
       line: line,
       field: ":79:/HSMT/"
     )}
  end

  defp decode_data_sub_message(fields, response?, unknown_mode) do
    line = first_line(fields)

    with {:ok, header, body_fields} <- CrestHeader.parse(fields),
         :ok <- check_response_consistency(header, response?, line) do
      dispatch_message(header, body_fields, line, unknown_mode)
    end
  end

  defp dispatch_message(%CrestHeader{sub_message_type: type} = header, body_fields, line, mode) do
    case Map.fetch(@message_parsers, type) do
      {:ok, parser} ->
        parser.parse(header, body_fields, fallback_line: line)

      :error when mode == :raw ->
        {:ok, %RawSubMessage{header: header, fields: body_fields}}

      :error when mode == :error ->
        {:error,
         Error.new(
           :unsupported_message_type,
           "unsupported sub-message type #{header.sub_message_type} (version #{header.version})",
           line: line,
           field: ":79:/HSMT/",
           item_number: header.item_number
         )}
    end
  end

  defp check_item_number(actual, expected, _line) when actual == expected, do: :ok

  defp check_item_number(actual, expected, line) do
    {:error,
     Error.new(
       :invalid_item_sequence,
       "expected sequential item number #{expected}, got #{actual} (Annex A2.635)",
       line: line,
       field: ":79:/HSEQ/",
       item_number: actual
     )}
  end

  defp check_item_count(actual, expected, _line) when actual == expected, do: :ok

  defp check_item_count(actual, expected, line) do
    {:error,
     Error.new(
       :item_count_mismatch,
       "ZTLR item count :79:/NFTC/ is #{actual}, but file contains #{expected} items",
       line: line,
       field: ":79:/NFTC/",
       item_number: expected
     )}
  end

  defp check_response_consistency(_header, nil, _line), do: :ok

  defp check_response_consistency(%CrestHeader{item_response_number: nil} = header, true, line) do
    {:error,
     Error.new(
       :missing_item_response_number,
       "response file sub-message requires :79:/HRSQ/ (Section 3.3.2)",
       line: line,
       field: ":79:/HRSQ/",
       item_number: header.item_number
     )}
  end

  defp check_response_consistency(%CrestHeader{item_response_number: n} = header, false, line)
       when not is_nil(n) do
    {:error,
     Error.new(
       :unexpected_item_response_number,
       "request file sub-message must omit :79:/HRSQ/ (Section 3.3.2)",
       line: line,
       field: ":79:/HRSQ/",
       item_number: header.item_number
     )}
  end

  defp check_response_consistency(_header, _response?, _line), do: :ok

  defp first_line([%Field{line: line} | _]), do: line
  defp last_line(fields), do: List.last(fields).line
end
