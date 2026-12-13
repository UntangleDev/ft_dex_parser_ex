defmodule FtDexParser.Encoder do
  @moduledoc """
  Wire encoder / serialiser for Euroclear UK & International (CREST) FT DEX
  v29.0 files, streams, and standalone sub-messages.

  Produces strict CRLF-delimited (`\\r\\n`, Section 3.4.1.3) or optional
  LF-delimited (`\\n`) IOdata and binaries covering all 245 typed data
  sub-message modules (299 versioned templates), `ZHDR` (`FtDexParser.Header`),
  `ZTLR` (`FtDexParser.Trailer`), and fallback `FtDexParser.RawSubMessage`
  records.

  Every value, header constraint, item sequence number, request/response flag,
  repeating-block `:18A:` count, and mutual-exclusion rule (`LSTP`) is strictly
  validated prior to emission so that any `{:ok, wire}` output is guaranteed to
  round-trip cleanly through `FtDexParser.parse/2`.

  For all-optional repeating blocks (`NDDA`, `ATXA`, `AXDN`, `ADVN`, `ATXP`,
  `FMIN`, `FMIA`, `FMIP`), the encoder preserves occurrence boundaries under
  CREST's greedy sequential grouping by inserting an empty `:optional_nullable`
  anchor tag when needed and returning `:empty_block_occurrence` or
  `:ambiguous_block_boundary` when no unambiguous wire encoding exists.

  ## Options

    * `:line_endings` - `:crlf` (default, `\\r\\n` per Section 3.4.1.3) or `:lf`
      (`\\n`).
    * `:unknown_messages` - `:raw` (default, encodes `%FtDexParser.RawSubMessage{}`
      after validating tags/codewords) or `:error` (rejects raw sub-messages with
      `:unsupported_message_type`).
  """

  import FtDexParser.Chars

  alias FtDexParser.{CrestHeader, Error, Field, File, Header, RawSubMessage, Trailer, Types}

  @control_types ["ZHDR", "ZTLR"]
  @max_block_count 99
  @crlf "\r\n"
  @lf "\n"
  @mode_spec {:enum, {:fixed_a, 1}, Types.modes()}

  @header_rules %{
    FtDexParser.Messages.AATN => {"AATN", [7], :request, :required},
    FtDexParser.Messages.ABAN => {"ABAN", [2], :request, :required},
    FtDexParser.Messages.ABTP => {"ABTP", [1], :response, :required},
    FtDexParser.Messages.ABTQ => {"ABTQ", [1], :request, :required},
    FtDexParser.Messages.ACDN => {"ACDN", [3], :request, :required},
    FtDexParser.Messages.ACOD => {"ACOD", [1], :request, :required},
    FtDexParser.Messages.ACON => {"ACON", [1], :request, :required},
    FtDexParser.Messages.ACOP => {"ACOP", [3, 4], :response, :required},
    FtDexParser.Messages.ACOQ => {"ACOQ", [3, 4], :request, :required},
    FtDexParser.Messages.ACXP => {"ACXP", [2], :response, :required},
    FtDexParser.Messages.ACXQ => {"ACXQ", [2], :request, :required},
    FtDexParser.Messages.ADVN => {"ADVN", [8], :request, :required},
    FtDexParser.Messages.AEAD => {"AEAD", [1], :request, :required},
    FtDexParser.Messages.AEAN => {"AEAN", [1], :request, :required},
    FtDexParser.Messages.AESN => {"AESN", [1], :request, :required},
    FtDexParser.Messages.AFEN => {"AFEN", [1], :request, :required},
    FtDexParser.Messages.AFTP => {"AFTP", [1], :response, :required},
    FtDexParser.Messages.AFTQ => {"AFTQ", [1], :request, :required},
    FtDexParser.Messages.ALNN => {"ALNN", [4], :request, :required},
    FtDexParser.Messages.AOCP => {"AOCP", [1], :response, :required},
    FtDexParser.Messages.AOCQ => {"AOCQ", [1], :request, :required},
    FtDexParser.Messages.AOTP => {"AOTP", [1], :response, :required},
    FtDexParser.Messages.AOTQ => {"AOTQ", [1], :request, :required},
    FtDexParser.Messages.APYN => {"APYN", [1], :request, :required},
    FtDexParser.Messages.ARAN => {"ARAN", [1, 2], :request, :required},
    FtDexParser.Messages.ARCN => {"ARCN", [2], :request, :required},
    FtDexParser.Messages.ARPN => {"ARPN", [2], :request, :required},
    FtDexParser.Messages.ARSP => {"ARSP", [1], :response, :required},
    FtDexParser.Messages.ARSQ => {"ARSQ", [1], :request, :required},
    FtDexParser.Messages.ARTN => {"ARTN", [4], :request, :required},
    FtDexParser.Messages.ASBN => {"ASBN", [1], :request, :required},
    FtDexParser.Messages.ASCD => {"ASCD", [1], :request, :required},
    FtDexParser.Messages.ASCN => {"ASCN", [1], :request, :required},
    FtDexParser.Messages.ASDN => {"ASDN", [5], :request, :required},
    FtDexParser.Messages.ASMP => {"ASMP", [2], :response, :required},
    FtDexParser.Messages.ASMQ => {"ASMQ", [2], :request, :required},
    FtDexParser.Messages.ASTN => {"ASTN", [2], :request, :required},
    FtDexParser.Messages.ASWN => {"ASWN", [5], :request, :required},
    FtDexParser.Messages.ATEN => {"ATEN", [1], :request, :required},
    FtDexParser.Messages.ATHQ => {"ATHQ", [3], :request, :required},
    FtDexParser.Messages.ATMP => {"ATMP", [1], :response, :required},
    FtDexParser.Messages.ATMQ => {"ATMQ", [1], :request, :required},
    FtDexParser.Messages.ATRD => {"ATRD", [1], :request, :required},
    FtDexParser.Messages.ATRP => {"ATRP", [1], :response, :required},
    FtDexParser.Messages.ATRQ => {"ATRQ", [1], :request, :required},
    FtDexParser.Messages.ATSP => {"ATSP", [3], :response, :required},
    FtDexParser.Messages.ATSQ => {"ATSQ", [3], :request, :required},
    FtDexParser.Messages.ATXA => {"ATXA", [6], :request, :required},
    FtDexParser.Messages.ATXD => {"ATXD", [1], :request, :required},
    FtDexParser.Messages.ATXP => {"ATXP", [18], :response, :required},
    FtDexParser.Messages.ATXQ => {"ATXQ", [18], :request, :required},
    FtDexParser.Messages.AUBD => {"AUBD", [1], :request, :required},
    FtDexParser.Messages.AUBN => {"AUBN", [1], :request, :required},
    FtDexParser.Messages.AUBP => {"AUBP", [1], :response, :required},
    FtDexParser.Messages.AUBQ => {"AUBQ", [1], :request, :required},
    FtDexParser.Messages.AUSN => {"AUSN", [1], :request, :required},
    FtDexParser.Messages.AUTP => {"AUTP", [1, 2], :response, :required},
    FtDexParser.Messages.AUTQ => {"AUTQ", [1, 2], :request, :required},
    FtDexParser.Messages.AVCA => {"AVCA", [1], :request, :required},
    FtDexParser.Messages.AXDN => {"AXDN", [4], :request, :required},
    FtDexParser.Messages.BCBP => {"BCBP", [1], :response, :required},
    FtDexParser.Messages.BCBQ => {"BCBQ", [1], :request, :required},
    FtDexParser.Messages.BEBP => {"BEBP", [1], :response, :optional},
    FtDexParser.Messages.BEBQ => {"BEBQ", [1], :request, :optional},
    FtDexParser.Messages.BFGP => {"BFGP", [1], :response, :optional},
    FtDexParser.Messages.BFGQ => {"BFGQ", [1], :request, :optional},
    FtDexParser.Messages.BOCP => {"BOCP", [1], :response, :required},
    FtDexParser.Messages.BOCQ => {"BOCQ", [1], :request, :required},
    FtDexParser.Messages.BOSP => {"BOSP", [1], :response, :required},
    FtDexParser.Messages.BOSQ => {"BOSQ", [1], :request, :required},
    FtDexParser.Messages.BRBP => {"BRBP", [1], :response, :required},
    FtDexParser.Messages.BRBQ => {"BRBQ", [1], :request, :required},
    FtDexParser.Messages.BSBP => {"BSBP", [3, 4, 5], :response, :optional},
    FtDexParser.Messages.BSBQ => {"BSBQ", [3, 4, 5], :request, :optional},
    FtDexParser.Messages.BSCP => {"BSCP", [1], :response, :required},
    FtDexParser.Messages.BSCQ => {"BSCQ", [1], :request, :required},
    FtDexParser.Messages.BSRP => {"BSRP", [1], :response, :required},
    FtDexParser.Messages.BSRQ => {"BSRQ", [1], :request, :required},
    FtDexParser.Messages.CBPP => {"CBPP", [1], :response, :required},
    FtDexParser.Messages.CBPQ => {"CBPQ", [1], :request, :required},
    FtDexParser.Messages.CCPP => {"CCPP", [2], :response, :optional},
    FtDexParser.Messages.CCPQ => {"CCPQ", [2], :request, :optional},
    FtDexParser.Messages.CMPP => {"CMPP", [2], :response, :required},
    FtDexParser.Messages.CMPQ => {"CMPQ", [2], :request, :required},
    FtDexParser.Messages.DEPP => {"DEPP", [1], :response, :required},
    FtDexParser.Messages.DEPQ => {"DEPQ", [1], :request, :required},
    FtDexParser.Messages.DSPP => {"DSPP", [1, 2], :response, :required},
    FtDexParser.Messages.DSPQ => {"DSPQ", [1, 2], :request, :required},
    FtDexParser.Messages.EBPP => {"EBPP", [2], :response, :required},
    FtDexParser.Messages.EBPQ => {"EBPQ", [2], :request, :required},
    FtDexParser.Messages.ECPP => {"ECPP", [1, 2], :response, :required},
    FtDexParser.Messages.ECPQ => {"ECPQ", [1, 2], :request, :required},
    FtDexParser.Messages.FCPP => {"FCPP", [1], :response, :forbidden},
    FtDexParser.Messages.FCPQ => {"FCPQ", [1], :request, :forbidden},
    FtDexParser.Messages.FIIP => {"FIIP", [1], :response, :forbidden},
    FtDexParser.Messages.FIIQ => {"FIIQ", [1], :request, :forbidden},
    FtDexParser.Messages.FMIA => {"FMIA", [3], :request, :required},
    FtDexParser.Messages.FMID => {"FMID", [1], :request, :required},
    FtDexParser.Messages.FMIN => {"FMIN", [3], :request, :required},
    FtDexParser.Messages.FMIP => {"FMIP", [3], :response, :required},
    FtDexParser.Messages.FMIQ => {"FMIQ", [3], :request, :required},
    FtDexParser.Messages.FSDP => {"FSDP", [2], :response, :forbidden},
    FtDexParser.Messages.FSDQ => {"FSDQ", [2], :request, :forbidden},
    FtDexParser.Messages.FSEP => {"FSEP", [4, 5], :response, %{4 => :forbidden, 5 => :optional}},
    FtDexParser.Messages.FSEQ => {"FSEQ", [4, 5], :request, :forbidden},
    FtDexParser.Messages.FSFP => {"FSFP", [14], :response, :optional},
    FtDexParser.Messages.FSFQ => {"FSFQ", [14], :request, :optional},
    FtDexParser.Messages.FSPP => {"FSPP", [3], :response, :forbidden},
    FtDexParser.Messages.FSPQ => {"FSPQ", [3], :request, :forbidden},
    FtDexParser.Messages.FSRP => {"FSRP", [1], :response, :required},
    FtDexParser.Messages.FSRQ => {"FSRQ", [1], :request, :required},
    FtDexParser.Messages.FXRP => {"FXRP", [2], :response, :required},
    FtDexParser.Messages.FXRQ => {"FXRQ", [2], :request, :required},
    FtDexParser.Messages.FXSP => {"FXSP", [2], :response, :forbidden},
    FtDexParser.Messages.FXSQ => {"FXSQ", [2], :request, :forbidden},
    FtDexParser.Messages.GCCP => {"GCCP", [1, 2], :response, :required},
    FtDexParser.Messages.GCCQ => {"GCCQ", [1, 2], :request, :required},
    FtDexParser.Messages.GIEP => {"GIEP", [1], :response, :forbidden},
    FtDexParser.Messages.GIEQ => {"GIEQ", [1], :request, :forbidden},
    FtDexParser.Messages.GIRP => {"GIRP", [1], :response, :required},
    FtDexParser.Messages.GIRQ => {"GIRQ", [1], :request, :required},
    FtDexParser.Messages.GPAA => {"GPAA", [2, 3], :request, :forbidden},
    FtDexParser.Messages.GPAD => {"GPAD", [1], :request, :forbidden},
    FtDexParser.Messages.GPAN => {"GPAN", [6], :request, :forbidden},
    FtDexParser.Messages.GPAP => {"GPAP", [12], :response, :optional},
    FtDexParser.Messages.GPAQ => {"GPAQ", [12], :request, :forbidden},
    FtDexParser.Messages.GPRP => {"GPRP", [2], :response, :forbidden},
    FtDexParser.Messages.GPRQ => {"GPRQ", [2], :request, :forbidden},
    FtDexParser.Messages.GPTP => {"GPTP", [2], :response, :forbidden},
    FtDexParser.Messages.GPTQ => {"GPTQ", [2], :request, :forbidden},
    FtDexParser.Messages.GPVQ => {"GPVQ", [12], :request, :required},
    FtDexParser.Messages.GTPP => {"GTPP", [1], :response, :required},
    FtDexParser.Messages.GTPQ => {"GTPQ", [1], :request, :required},
    FtDexParser.Messages.GTSP => {"GTSP", [1], :response, :required},
    FtDexParser.Messages.GTSQ => {"GTSQ", [1], :request, :required},
    FtDexParser.Messages.HIAA => {"HIAA", [1], :request, :required},
    FtDexParser.Messages.HIDA => {"HIDA", [1], :request, :required},
    FtDexParser.Messages.HPIA => {"HPIA", [1], :request, :required},
    FtDexParser.Messages.IASA => {"IASA", [1], :request, :required},
    FtDexParser.Messages.IASP => {"IASP", [1], :response, :required},
    FtDexParser.Messages.IASQ => {"IASQ", [1], :request, :required},
    FtDexParser.Messages.IDIA => {"IDIA", [2, 3], :request, :required},
    FtDexParser.Messages.IDIP => {"IDIP", [2, 3], :response, :required},
    FtDexParser.Messages.IDIQ => {"IDIQ", [2, 3], :request, :required},
    FtDexParser.Messages.IMAA => {"IMAA", [5], :request, :required},
    FtDexParser.Messages.IMAD => {"IMAD", [1], :request, :required},
    FtDexParser.Messages.IMAN => {"IMAN", [5], :request, :required},
    FtDexParser.Messages.IMAP => {"IMAP", [5], :response, :required},
    FtDexParser.Messages.IMAQ => {"IMAQ", [5], :request, :required},
    FtDexParser.Messages.IMRP => {"IMRP", [1], :response, :required},
    FtDexParser.Messages.IMRQ => {"IMRQ", [1], :request, :required},
    FtDexParser.Messages.INOA => {"INOA", [2], :request, :required},
    FtDexParser.Messages.INOP => {"INOP", [2], :response, :required},
    FtDexParser.Messages.INOQ => {"INOQ", [2], :request, :required},
    FtDexParser.Messages.IVOA => {"IVOA", [1], :request, :required},
    FtDexParser.Messages.IVOP => {"IVOP", [1], :response, :required},
    FtDexParser.Messages.IVOQ => {"IVOQ", [1], :request, :required},
    FtDexParser.Messages.JCBD => {"JCBD", [1], :request, :required},
    FtDexParser.Messages.JCMA => {"JCMA", [1], :request, :required},
    FtDexParser.Messages.JCMN => {"JCMN", [1], :request, :required},
    FtDexParser.Messages.JCMP => {"JCMP", [1], :response, :required},
    FtDexParser.Messages.JCMQ => {"JCMQ", [1], :request, :required},
    FtDexParser.Messages.JCPA => {"JCPA", [1, 2], :request, :required},
    FtDexParser.Messages.JCPD => {"JCPD", [1], :request, :required},
    FtDexParser.Messages.JCPN => {"JCPN", [1, 2], :request, :required},
    FtDexParser.Messages.JCPP => {"JCPP", [2, 3], :response, :required},
    FtDexParser.Messages.JCPQ => {"JCPQ", [2, 3], :request, :required},
    FtDexParser.Messages.JCSA => {"JCSA", [2], :request, :required},
    FtDexParser.Messages.JCUP => {"JCUP", [1], :response, :required},
    FtDexParser.Messages.JCUQ => {"JCUQ", [1], :request, :required},
    FtDexParser.Messages.KAHP => {"KAHP", [1], :response, :required},
    FtDexParser.Messages.KAHQ => {"KAHQ", [1], :request, :required},
    FtDexParser.Messages.KCAP => {"KCAP", [7, 8, 9], :response, :forbidden},
    FtDexParser.Messages.KCAQ => {"KCAQ", [7, 8, 9], :request, :forbidden},
    FtDexParser.Messages.KMAA => {"KMAA", [2, 3], :request, :required},
    FtDexParser.Messages.KMAD => {"KMAD", [1], :request, :required},
    FtDexParser.Messages.KMAN => {"KMAN", [2, 3], :request, :required},
    FtDexParser.Messages.KMAP => {"KMAP", [2, 3], :response, :forbidden},
    FtDexParser.Messages.KMAQ => {"KMAQ", [2, 3], :request, :forbidden},
    FtDexParser.Messages.KMHP => {"KMHP", [1], :response, :required},
    FtDexParser.Messages.KMHQ => {"KMHQ", [1], :request, :required},
    FtDexParser.Messages.KMIA => {"KMIA", [1], :request, :required},
    FtDexParser.Messages.KMID => {"KMID", [1], :request, :required},
    FtDexParser.Messages.KMIN => {"KMIN", [1], :request, :required},
    FtDexParser.Messages.KMIP => {"KMIP", [1], :response, :required},
    FtDexParser.Messages.KMIQ => {"KMIQ", [1], :request, :required},
    FtDexParser.Messages.KMRA => {"KMRA", [1], :request, :required},
    FtDexParser.Messages.KMRP => {"KMRP", [1], :response, :forbidden},
    FtDexParser.Messages.KMRQ => {"KMRQ", [1], :request, :forbidden},
    FtDexParser.Messages.KPAQ => {"KPAQ", [1, 2], :request, :required},
    FtDexParser.Messages.KPHQ => {"KPHQ", [1, 2], :request, :required},
    FtDexParser.Messages.KPIA => {"KPIA", [1, 2], :request, :required},
    FtDexParser.Messages.KPID => {"KPID", [1], :request, :required},
    FtDexParser.Messages.KPIN => {"KPIN", [1, 2], :request, :required},
    FtDexParser.Messages.KPIP => {"KPIP", [1, 2], :response, :required},
    FtDexParser.Messages.KPIQ => {"KPIQ", [1, 2], :request, :required},
    FtDexParser.Messages.KPSP => {"KPSP", [1, 2], :response, :required},
    FtDexParser.Messages.KPSQ => {"KPSQ", [1, 2], :request, :required},
    FtDexParser.Messages.KVAP => {"KVAP", [1], :response, :required},
    FtDexParser.Messages.KVAQ => {"KVAQ", [1], :request, :required},
    FtDexParser.Messages.KVCA => {"KVCA", [1], :request, :required},
    FtDexParser.Messages.KVCN => {"KVCN", [1], :request, :required},
    FtDexParser.Messages.KVCP => {"KVCP", [1], :response, :required},
    FtDexParser.Messages.KVCQ => {"KVCQ", [1], :request, :required},
    FtDexParser.Messages.KVSP => {"KVSP", [1], :response, :required},
    FtDexParser.Messages.KVSQ => {"KVSQ", [1], :request, :required},
    FtDexParser.Messages.LCRP => {"LCRP", [1], :response, :required},
    FtDexParser.Messages.LPPP => {"LPPP", [1, 2], :response, :required},
    FtDexParser.Messages.LRAP => {"LRAP", [1], :response, :required},
    FtDexParser.Messages.LRRA => {"LRRA", [1], :request, :required},
    FtDexParser.Messages.LRRQ => {"LRRQ", [1, 2], :request, :required},
    FtDexParser.Messages.LSDP => {"LSDP", [1], :response, :required},
    FtDexParser.Messages.LSRP => {"LSRP", [1], :response, :required},
    FtDexParser.Messages.LSTP => {"LSTP", [1], :response, :required},
    FtDexParser.Messages.LSWP => {"LSWP", [1], :response, :required},
    FtDexParser.Messages.MRAQ => {"MRAQ", [1, 2], :request, :required},
    FtDexParser.Messages.MRCQ => {"MRCQ", [1, 2], :request, :required},
    FtDexParser.Messages.MRSQ => {"MRSQ", [1], :request, :required},
    FtDexParser.Messages.MRXQ => {"MRXQ", [1], :request, :required},
    FtDexParser.Messages.NDDA => {"NDDA", [3], :request, :required},
    FtDexParser.Messages.NDDD => {"NDDD", [1], :request, :required},
    FtDexParser.Messages.NDDN => {"NDDN", [7], :request, :required},
    FtDexParser.Messages.NDDP => {"NDDP", [7], :response, :required},
    FtDexParser.Messages.NDDQ => {"NDDQ", [7], :request, :required},
    FtDexParser.Messages.NSDP => {"NSDP", [1], :response, :required},
    FtDexParser.Messages.NSDQ => {"NSDQ", [1], :request, :required},
    FtDexParser.Messages.NTAA => {"NTAA", [1], :request, :required},
    FtDexParser.Messages.NTAN => {"NTAN", [1, 2], :request, :required},
    FtDexParser.Messages.NTAP => {"NTAP", [1, 2], :response, :required},
    FtDexParser.Messages.NTAQ => {"NTAQ", [1, 2], :request, :required},
    FtDexParser.Messages.NTTP => {"NTTP", [1], :response, :required},
    FtDexParser.Messages.NTTQ => {"NTTQ", [1], :request, :required},
    FtDexParser.Messages.NVDP => {"NVDP", [2, 3], :response, :required},
    FtDexParser.Messages.NVDQ => {"NVDQ", [2, 3], :request, :required},
    FtDexParser.Messages.NVTP => {"NVTP", [3, 4], :response, :required},
    FtDexParser.Messages.NVTQ => {"NVTQ", [3, 4], :request, :required},
    FtDexParser.Messages.OAKP => {"OAKP", [1], :response, :optional},
    FtDexParser.Messages.OFIQ => {"OFIQ", [1], :request, :forbidden},
    FtDexParser.Messages.OFNP => {"OFNP", [1], :response, :optional},
    FtDexParser.Messages.OFTP => {"OFTP", [1], :response, :optional},
    FtDexParser.Messages.OFTQ => {"OFTQ", [1], :request, :forbidden},
    FtDexParser.Messages.ONKP => {"ONKP", [1], :response, :optional},
    FtDexParser.Messages.QFCQ => {"QFCQ", [23, 24, 25], :request, :forbidden},
    FtDexParser.Messages.QSPP => {"QSPP", [1], :response, :forbidden},
    FtDexParser.Messages.QSPQ => {"QSPQ", [1], :request, :forbidden}
  }

  @doc false
  def __header_rules__, do: @header_rules

  @doc """
  Encodes a complete `%FtDexParser.File{}` into a wire binary.
  """
  @spec encode(File.t(), keyword()) :: {:ok, binary()} | {:error, Error.t()}
  def encode(%File{header: header, messages: messages, trailer: trailer}, opts \\ []) do
    eol = line_ending!(opts)
    unknown_mode = unknown_mode!(opts)

    with acc when is_binary(acc) <- do_encode_header_into(header, eol, <<>>),
         :ok <- check_item_number(header.item_number, 1),
         :ok <- check_messages_list(messages),
         bin when is_binary(bin) <-
           encode_body_and_trailer_into(
             messages,
             trailer,
             2,
             Header.response?(header),
             unknown_mode,
             eol,
             acc
           ) do
      {:ok, bin}
    end
  end

  @doc """
  Same as `encode/2`, raising `FtDexParser.Error` on failure.
  """
  @spec encode!(File.t(), keyword()) :: binary()
  def encode!(%File{} = file, opts \\ []) do
    case encode(file, opts) do
      {:ok, bin} -> bin
      {:error, error} -> raise error
    end
  end

  @doc """
  Encodes a complete `%FtDexParser.File{}` into validated IOdata.
  """
  @spec encode_iodata(File.t(), keyword()) :: {:ok, iodata()} | {:error, Error.t()}
  def encode_iodata(%File{header: header, messages: messages, trailer: trailer}, opts \\ []) do
    eol = line_ending!(opts)
    unknown_mode = unknown_mode!(opts)

    with header_bin when is_binary(header_bin) <- do_encode_header_into(header, eol, <<>>),
         :ok <- check_item_number(header.item_number, 1),
         :ok <- check_messages_list(messages),
         {:ok, body_bins, next_item} <-
           encode_body_messages(messages, 2, Header.response?(header), unknown_mode, eol, []),
         trailer_bin when is_binary(trailer_bin) <- do_encode_trailer_into(trailer, eol, <<>>),
         :ok <- check_item_number(trailer.item_number, next_item),
         :ok <- check_item_count(trailer.item_count, next_item) do
      {:ok, [header_bin, body_bins, trailer_bin]}
    end
  end

  @doc """
  Encodes a complete `%FtDexParser.File{}` and writes it directly to `path`.
  """
  @spec encode_file(File.t(), Path.t(), keyword()) ::
          :ok | {:error, Error.t() | Elixir.File.posix()}
  def encode_file(%File{} = file, path, opts \\ []) do
    with {:ok, io} <- encode_iodata(file, opts) do
      Elixir.File.write(path, io)
    end
  end

  @doc """
  Encodes a single standalone data sub-message struct (without `ZHDR`/`ZTLR`)
  into a wire binary.
  """
  @spec encode_sub_message(File.sub_message(), keyword()) :: {:ok, binary()} | {:error, Error.t()}
  def encode_sub_message(message, opts \\ []) do
    eol = line_ending!(opts)
    unknown_mode = unknown_mode!(opts)

    case do_encode_sub_message_into(message, nil, unknown_mode, eol, <<>>) do
      bin when is_binary(bin) -> {:ok, bin}
      {:error, _} = err -> err
    end
  end

  @doc """
  Same as `encode_sub_message/2`, raising `FtDexParser.Error` on failure.
  """
  @spec encode_sub_message!(File.sub_message(), keyword()) :: binary()
  def encode_sub_message!(message, opts \\ []) do
    case encode_sub_message(message, opts) do
      {:ok, bin} -> bin
      {:error, error} -> raise error
    end
  end

  @doc """
  Encodes a single standalone data sub-message struct (without `ZHDR`/`ZTLR`)
  into validated IOdata.
  """
  @spec encode_sub_message_iodata(File.sub_message(), keyword()) ::
          {:ok, iodata()} | {:error, Error.t()}
  def encode_sub_message_iodata(message, opts \\ []) do
    encode_sub_message(message, opts)
  end

  @doc """
  Encodes a standalone `%FtDexParser.Header{}` (`ZHDR`) into validated IOdata.
  """
  @spec encode_header_iodata(Header.t(), keyword()) :: {:ok, iodata()} | {:error, Error.t()}
  def encode_header_iodata(header, opts \\ []) do
    case do_encode_header_into(header, line_ending!(opts), <<>>) do
      bin when is_binary(bin) -> {:ok, bin}
      {:error, _} = err -> err
    end
  end

  @doc """
  Encodes a standalone `%FtDexParser.Trailer{}` (`ZTLR`) into validated IOdata.
  """
  @spec encode_trailer_iodata(Trailer.t(), keyword()) :: {:ok, iodata()} | {:error, Error.t()}
  def encode_trailer_iodata(trailer, opts \\ []) do
    case do_encode_trailer_into(trailer, line_ending!(opts), <<>>) do
      bin when is_binary(bin) -> {:ok, bin}
      {:error, _} = err -> err
    end
  end

  @doc """
  Lazily encodes an enumerable of `%FtDexParser.Header{}`, data sub-message
  structs, and `%FtDexParser.Trailer{}` in constant memory, mirroring
  `FtDexParser.parse_stream/2`.

  Yields `{:ok, iodata()}` per item and halts immediately after emitting the
  first `{:error, %FtDexParser.Error{}}`. Enforces full file-envelope rules:
  `ZHDR` first (`item_number == 1`), at least one sequentially numbered data
  sub-message matching request/response direction, `ZTLR` last with matching
  `item_number` and `item_count`, and no trailing items after `ZTLR`.
  """
  @spec encode_stream(Enumerable.t(FtDexParser.stream_item()), keyword()) ::
          Enumerable.t({:ok, iodata()} | {:error, Error.t()})
  def encode_stream(items, opts \\ []) do
    eol = line_ending!(opts)
    unknown_mode = unknown_mode!(opts)

    items
    |> Stream.transform(
      fn -> :header end,
      fn
        _item, :halted ->
          {:halt, :halted}

        %Header{} = header, :header ->
          with bin when is_binary(bin) <- do_encode_header_into(header, eol, <<>>),
               :ok <- check_item_number(header.item_number, 1) do
            {[{:ok, bin}], {:body, 2, Header.response?(header)}}
          else
            {:error, err} -> {[{:error, err}], :halted}
          end

        other, :header ->
          err =
            Error.new(
              :invalid_header,
              "expected file transfer header %FtDexParser.Header{} (ZHDR), got #{inspect(other)}",
              field: ":79:/HSMT/"
            )

          {[{:error, err}], :halted}

        %Trailer{}, {:body, 2, _response?} ->
          err =
            Error.new(
              :missing_data_messages,
              "file transfer message must contain at least one data sub-message (Section 2.4.1)"
            )

          {[{:error, err}], :halted}

        %Trailer{} = trailer, {:body, expected_item, _response?} ->
          with bin when is_binary(bin) <- do_encode_trailer_into(trailer, eol, <<>>),
               :ok <- check_item_number(trailer.item_number, expected_item),
               :ok <- check_item_count(trailer.item_count, expected_item) do
            {[{:ok, bin}], :done}
          else
            {:error, err} -> {[{:error, err}], :halted}
          end

        item, {:body, expected_item, response?} ->
          with bin when is_binary(bin) <-
                 do_encode_sub_message_into(item, response?, unknown_mode, eol, <<>>),
               :ok <- check_item_number(item.header.item_number, expected_item) do
            {[{:ok, bin}], {:body, expected_item + 1, response?}}
          else
            {:error, err} -> {[{:error, err}], :halted}
          end

        _item, :done ->
          err =
            Error.new(
              :unexpected_control_message,
              "unexpected trailing item after ZTLR trailer",
              field: ":79:/HSMT/"
            )

          {[{:error, err}], :halted}
      end,
      fn
        :done ->
          {[], :done}

        :halted ->
          {[], :halted}

        :header ->
          {[{:error, Error.new(:empty_input, "input stream is empty")}], :halted}

        {:body, 2, _response?} ->
          err =
            Error.new(
              :missing_trailer,
              "file transfer message is missing data sub-messages and ZTLR trailer"
            )

          {[{:error, err}], :halted}

        {:body, _expected_item, _response?} ->
          err = Error.new(:invalid_trailer, "missing file transfer trailer ZTLR")
          {[{:error, err}], :halted}
      end,
      fn _state -> :ok end
    )
    |> halt_immediately_on_error()
  end

  # Halts upstream immediately after forwarding an `{:error, _}` tuple so
  # `Stream.transform/5` never pulls an extra element beyond the failing item.
  defp halt_immediately_on_error(stream) do
    fn
      {:halt, inner}, _fun ->
        {:halted, inner}

      {:suspend, inner}, fun ->
        {:suspended, inner, &halt_immediately_on_error(stream).(&1, fun)}

      {:cont, inner}, fun ->
        stream
        |> Enumerable.reduce({:cont, {false, inner}}, fn
          {:error, _} = err, {false, inner_acc} ->
            case fun.(err, inner_acc) do
              {:cont, next} -> {:halt, {true, next}}
              {:halt, next} -> {:halt, {true, next}}
              {:suspend, next} -> {:suspend, {true, next}}
            end

          item, {false, inner_acc} ->
            case fun.(item, inner_acc) do
              {:cont, next} -> {:cont, {false, next}}
              {:halt, next} -> {:halt, {false, next}}
              {:suspend, next} -> {:suspend, {false, next}}
            end
        end)
        |> unwrap_halt_result()
    end
  end

  defp unwrap_halt_result({:done, {_errored?, inner}}), do: {:done, inner}
  defp unwrap_halt_result({:halted, {_errored?, inner}}), do: {:halted, inner}

  defp unwrap_halt_result({:suspended, {true, inner}, cont}) do
    {:suspended, inner,
     fn
       {:suspend, next} ->
         unwrap_halt_result({:suspended, {true, next}, cont})

       {tag, next} when tag in [:cont, :halt] ->
         case cont.({:halt, {true, next}}) do
           {:halted, {_errored?, final}} -> {:halted, final}
           {:done, {_errored?, final}} -> {:done, final}
         end
     end}
  end

  defp unwrap_halt_result({:suspended, {false, inner}, cont}) do
    {:suspended, inner,
     fn {tag, next} when tag in [:cont, :halt, :suspend] ->
       cont.({tag, {false, next}}) |> unwrap_halt_result()
     end}
  end

  # --- Envelope header & trailer ---

  defp do_encode_header_into(%Header{sub_message_type: "ZHDR"} = h, eol, acc) do
    item_num = valid_item_num(h.item_number)
    acc = <<acc::binary, ":79:/HSMT/ZHDR", eol::binary>>

    with bin when is_binary(bin) <-
           append_req(acc, ":79:/HVRN/", h.version, {:fixed_n, 3}, eol, item_num),
         bin when is_binary(bin) <-
           append_req(bin, ":79:/HMDE/", h.mode, @mode_spec, eol, item_num),
         bin when is_binary(bin) <-
           append_req(bin, ":79:/HSEQ/", h.item_number, {:fixed_n, 8}, eol, item_num),
         bin when is_binary(bin) <- append_response_split(bin, h, eol, item_num),
         bin when is_binary(bin) <-
           append_req(bin, ":79:/UFTQ/", h.sequence_number, :sequence_number, eol, item_num),
         bin when is_binary(bin) <-
           append_req(bin, ":79:/IUSE/", h.user_id, :bic, eol, item_num) do
      append_req(bin, ":79:/UOPR/", h.operator_reference, {:max_X, 8}, eol, item_num)
    end
  end

  defp do_encode_header_into(%Header{sub_message_type: other}, _eol, _acc) do
    {:error,
     Error.new(
       :invalid_header,
       "expected file transfer header ZHDR, got #{inspect(other)}",
       field: ":79:/HSMT/"
     )}
  end

  defp do_encode_header_into(other, _eol, _acc) do
    {:error,
     Error.new(
       :invalid_header,
       "expected %FtDexParser.Header{} (ZHDR), got #{inspect(other)}",
       field: ":79:/HSMT/"
     )}
  end

  defp append_response_split(
         acc,
         %Header{response_split_number: nil, more_response_files: nil},
         _eol,
         _item_num
       ) do
    acc
  end

  defp append_response_split(
         acc,
         %Header{response_split_number: n, more_response_files: more?},
         eol,
         item_num
       )
       when not is_nil(n) and not is_nil(more?) do
    case Types.append_formatted(acc, ":79:/HRSC/", {n, more?}, :response_split, eol) do
      bin when is_binary(bin) ->
        bin

      {:error, reason} ->
        {:error,
         Error.new(:invalid_field_value, reason, field: ":79:/HRSC/", item_number: item_num)}
    end
  end

  defp append_response_split(_acc, %Header{}, _eol, item_num) do
    {:error,
     Error.new(
       :invalid_field_value,
       "response_split_number and more_response_files must both be set or both be nil",
       field: ":79:/HRSC/",
       item_number: item_num
     )}
  end

  defp do_encode_trailer_into(%Trailer{sub_message_type: "ZTLR"} = t, eol, acc) do
    item_num = valid_item_num(t.item_number)
    acc = <<acc::binary, ":79:/HSMT/ZTLR", eol::binary>>

    with bin when is_binary(bin) <-
           append_req(acc, ":79:/HVRN/", t.version, {:fixed_n, 3}, eol, item_num),
         bin when is_binary(bin) <-
           append_req(bin, ":79:/HMDE/", t.mode, @mode_spec, eol, item_num),
         bin when is_binary(bin) <-
           append_req(bin, ":79:/HSEQ/", t.item_number, {:fixed_n, 8}, eol, item_num) do
      append_req(bin, ":79:/NFTC/", t.item_count, {:fixed_n, 8}, eol, item_num)
    end
  end

  defp do_encode_trailer_into(%Trailer{sub_message_type: other}, _eol, _acc) do
    {:error,
     Error.new(
       :invalid_trailer,
       "expected file transfer trailer ZTLR, got #{inspect(other)}",
       field: ":79:/HSMT/"
     )}
  end

  defp do_encode_trailer_into(other, _eol, _acc) do
    {:error,
     Error.new(
       :invalid_trailer,
       "expected %FtDexParser.Trailer{} (ZTLR), got #{inspect(other)}",
       field: ":79:/HSMT/"
     )}
  end

  # --- Sub-message dispatch ---

  defp encode_body_and_trailer_into(
         [],
         trailer,
         expected_item,
         _response?,
         _unknown_mode,
         eol,
         acc
       ) do
    with bin when is_binary(bin) <- do_encode_trailer_into(trailer, eol, acc),
         :ok <- check_item_number(trailer.item_number, expected_item),
         :ok <- check_item_count(trailer.item_count, expected_item) do
      bin
    end
  end

  defp encode_body_and_trailer_into(
         [msg | rest],
         trailer,
         expected_item,
         response?,
         unknown_mode,
         eol,
         acc
       ) do
    case do_encode_sub_message_into(msg, response?, unknown_mode, eol, acc) do
      next_acc when is_binary(next_acc) ->
        case check_item_number(msg.header.item_number, expected_item) do
          :ok ->
            encode_body_and_trailer_into(
              rest,
              trailer,
              expected_item + 1,
              response?,
              unknown_mode,
              eol,
              next_acc
            )

          {:error, _} = err ->
            err
        end

      {:error, _} = err ->
        err
    end
  end

  defp encode_body_messages([], expected_item, _response?, _unknown_mode, _eol, acc) do
    {:ok, Enum.reverse(acc), expected_item}
  end

  defp encode_body_messages([msg | rest], expected_item, response?, unknown_mode, eol, acc) do
    case do_encode_sub_message_into(msg, response?, unknown_mode, eol, <<>>) do
      msg_bin when is_binary(msg_bin) ->
        case check_item_number(msg.header.item_number, expected_item) do
          :ok ->
            encode_body_messages(rest, expected_item + 1, response?, unknown_mode, eol, [
              msg_bin | acc
            ])

          {:error, _} = err ->
            err
        end

      {:error, _} = err ->
        err
    end
  end

  defp do_encode_sub_message_into(%Header{sub_message_type: type}, _resp?, _mode, _eol, _acc) do
    {:error,
     Error.new(
       :unexpected_control_message,
       "unexpected control sub-message #{inspect(type)} where a data sub-message was expected",
       field: ":79:/HSMT/"
     )}
  end

  defp do_encode_sub_message_into(%Trailer{sub_message_type: type}, _resp?, _mode, _eol, _acc) do
    {:error,
     Error.new(
       :unexpected_control_message,
       "unexpected control sub-message #{inspect(type)} where a data sub-message was expected",
       field: ":79:/HSMT/"
     )}
  end

  defp do_encode_sub_message_into(
         %RawSubMessage{header: %CrestHeader{} = header, fields: fields},
         response?,
         unknown_mode,
         eol,
         acc
       ) do
    with bin when is_binary(bin) <- encode_crest_header_into(header, eol, acc),
         :ok <- check_response_consistency(header, response?),
         :ok <- check_raw_allowed(header, unknown_mode) do
      encode_raw_fields_into(fields, header.item_number, eol, bin)
    end
  end

  defp do_encode_sub_message_into(%RawSubMessage{header: bad}, _resp?, _mode, _eol, _acc) do
    {:error,
     Error.new(
       :invalid_header,
       "expected %FtDexParser.CrestHeader{}, got #{inspect(bad)}",
       field: ":79:/HSMT/"
     )}
  end

  defp do_encode_sub_message_into(%{__struct__: mod} = msg, response?, _mode, eol, acc) do
    case Map.fetch(@header_rules, mod) do
      {:ok, {type, versions, direction, participant_rule}} ->
        case Map.get(msg, :header) do
          %CrestHeader{} = header ->
            pid_mode =
              case participant_rule do
                map when is_map(map) -> Map.get(map, header.version, :optional)
                atom -> atom
              end

            with bin when is_binary(bin) <- encode_crest_header_into(header, eol, acc),
                 :ok <- check_response_consistency(header, response?),
                 :ok <-
                   CrestHeader.validate(header,
                     type: type,
                     versions: versions,
                     direction: direction,
                     participant_id: pid_mode
                   ),
                 {entries, struct_check, exclusive_check} = mod.__encode_plan__(header.version),
                 :ok <- check_struct_fields(msg, mod, struct_check, header.item_number),
                 :ok <- check_exclusive(msg, exclusive_check, header.item_number) do
              encode_entries_into(entries, msg, header.item_number, eol, bin)
            end

          bad ->
            {:error,
             Error.new(
               :invalid_header,
               "expected %FtDexParser.CrestHeader{} in #{inspect(mod)}.header, got #{inspect(bad)}",
               field: ":79:/HSMT/"
             )}
        end

      :error ->
        {:error,
         Error.new(
           :unsupported_message_type,
           "unsupported sub-message struct #{inspect(mod)}",
           field: ":79:/HSMT/"
         )}
    end
  end

  defp do_encode_sub_message_into(other, _resp?, _mode, _eol, _acc) do
    {:error,
     Error.new(
       :unsupported_message_type,
       "expected a sub-message struct, got #{inspect(other)}",
       field: ":79:/HSMT/"
     )}
  end

  defp check_raw_allowed(_header, :raw), do: :ok

  defp check_raw_allowed(%CrestHeader{} = header, :error) do
    {:error,
     Error.new(
       :unsupported_message_type,
       "unsupported sub-message type #{header.sub_message_type} (version #{header.version})",
       field: ":79:/HSMT/",
       item_number: header.item_number
     )}
  end

  # --- Common CREST Header ---

  defp encode_crest_header_into(%CrestHeader{sub_message_type: type} = h, _eol, _acc)
       when type in @control_types do
    {:error,
     Error.new(
       :unexpected_control_message,
       "unexpected control sub-message #{type} where a data sub-message was expected",
       field: ":79:/HSMT/",
       item_number: valid_item_num(h.item_number)
     )}
  end

  defp encode_crest_header_into(%CrestHeader{} = h, eol, acc) do
    item_num = valid_item_num(h.item_number)

    with bin when is_binary(bin) <-
           append_req(acc, ":79:/HSMT/", h.sub_message_type, {:fixed_a, 4}, eol, item_num),
         bin when is_binary(bin) <-
           append_req(bin, ":79:/HVRN/", h.version, {:fixed_n, 3}, eol, item_num),
         bin when is_binary(bin) <-
           append_req(bin, ":79:/HMDE/", h.mode, @mode_spec, eol, item_num),
         bin when is_binary(bin) <-
           append_req(bin, ":79:/HSEQ/", h.item_number, {:fixed_n, 8}, eol, item_num),
         bin when is_binary(bin) <-
           append_opt(bin, ":79:/HRSQ/", h.item_response_number, {:fixed_n, 8}, eol, item_num) do
      append_participant_pair(bin, h, eol, item_num)
    end
  end

  defp append_participant_pair(
         acc,
         %CrestHeader{function_participant_id: nil, data_participant_id: nil},
         _eol,
         _item_num
       ) do
    acc
  end

  defp append_participant_pair(
         _acc,
         %CrestHeader{function_participant_id: fpi, data_participant_id: nil},
         _eol,
         item_num
       )
       when not is_nil(fpi) do
    {:error,
     Error.new(
       :missing_mandatory_field,
       ":79:/HFPI/ is present without matching :79:/HDPI/ (Section 3.3.2)",
       field: ":79:/HDPI/",
       item_number: item_num
     )}
  end

  defp append_participant_pair(
         _acc,
         %CrestHeader{function_participant_id: nil, data_participant_id: dpi},
         _eol,
         item_num
       )
       when not is_nil(dpi) do
    {:error,
     Error.new(
       :missing_mandatory_field,
       ":79:/HDPI/ is present without matching :79:/HFPI/ (Section 3.3.2)",
       field: ":79:/HFPI/",
       item_number: item_num
     )}
  end

  defp append_participant_pair(
         acc,
         %CrestHeader{function_participant_id: fpi, data_participant_id: dpi},
         eol,
         item_num
       ) do
    with bin when is_binary(bin) <-
           append_req(acc, ":79:/HFPI/", fpi, {:max_an, 5}, eol, item_num) do
      append_req(bin, ":79:/HDPI/", dpi, {:max_an, 5}, eol, item_num)
    end
  end

  # --- RawSubMessage body fields ---

  defp encode_raw_fields_into(fields, item_num, _eol, _acc) when not is_list(fields) do
    {:error,
     Error.new(
       :invalid_field_value,
       "RawSubMessage.fields must be a list of %FtDexParser.Field{}, got #{inspect(fields)}",
       item_number: item_num
     )}
  end

  defp encode_raw_fields_into([], _item_num, _eol, acc), do: acc

  defp encode_raw_fields_into(
         [%Field{value: value} = field | _],
         item_num,
         _eol,
         _acc
       )
       when not is_binary(value) do
    {:error,
     Error.new(
       :invalid_field_value,
       "RawSubMessage field value must be a binary, got #{inspect(value)}",
       field: safe_field_label(field),
       item_number: item_num
     )}
  end

  defp encode_raw_fields_into(
         [%Field{tag: "79", codeword: "HSMT"} | _],
         item_num,
         _eol,
         _acc
       ) do
    {:error,
     Error.new(
       :unexpected_field,
       "RawSubMessage body cannot contain sub-message delimiter :79:/HSMT/",
       field: ":79:/HSMT/",
       item_number: item_num
     )}
  end

  defp encode_raw_fields_into(
         [%Field{tag: "79", codeword: <<g, c1, c2, c3>> = cw, value: value} | rest],
         item_num,
         eol,
         acc
       )
       when is_codeword_group(g) and is_upper_alnum(c1) and is_upper_alnum(c2) and
              is_upper_alnum(c3) and is_binary(value) do
    if no_crlf?(value) do
      next_acc = <<acc::binary, ":79:/", cw::binary, "/", value::binary, eol::binary>>
      encode_raw_fields_into(rest, item_num, eol, next_acc)
    else
      {:error,
       Error.new(
         :invalid_line_ending,
         "field value must not contain CR or LF (Section 3.4.2.3(f))",
         field: ":79:/#{cw}/",
         item_number: item_num
       )}
    end
  end

  defp encode_raw_fields_into([%Field{tag: "79", codeword: cw} | _], item_num, _eol, _acc) do
    {:error,
     Error.new(
       :invalid_codeword,
       "tag :79: must be qualified with /yxxx/ where y is a valid group letter and xxx is uppercase alphanumeric, got #{inspect(cw)}",
       field: ":79:",
       item_number: item_num
     )}
  end

  defp encode_raw_fields_into(
         [%Field{tag: tag, codeword: nil, value: value} | rest],
         item_num,
         eol,
         acc
       )
       when is_binary(tag) and is_binary(value) do
    if valid_numeric_tag?(tag) do
      if no_crlf?(value) do
        next_acc = <<acc::binary, ":", tag::binary, ":", value::binary, eol::binary>>
        encode_raw_fields_into(rest, item_num, eol, next_acc)
      else
        {:error,
         Error.new(
           :invalid_line_ending,
           "field value must not contain CR or LF (Section 3.4.2.3(f))",
           field: ":#{tag}:",
           item_number: item_num
         )}
      end
    else
      {:error,
       Error.new(
         :invalid_field_syntax,
         "invalid field tag #{inspect(tag)}; expected NN or NNA",
         item_number: item_num
       )}
    end
  end

  defp encode_raw_fields_into([other | _], item_num, _eol, _acc) do
    {:error,
     Error.new(
       :invalid_field_syntax,
       "expected valid %FtDexParser.Field{}, got #{inspect(other)}",
       item_number: item_num
     )}
  end

  defp valid_numeric_tag?(<<d1, d2>>) when is_digit(d1) and is_digit(d2), do: true

  defp valid_numeric_tag?(<<d1, d2, letter>>)
       when is_digit(d1) and is_digit(d2) and is_upper(letter),
       do: true

  defp valid_numeric_tag?(_), do: false

  defp no_crlf?(<<c, _::binary>>) when c == ?\r or c == ?\n, do: false
  defp no_crlf?(<<_, rest::binary>>), do: no_crlf?(rest)
  defp no_crlf?(<<>>), do: true

  # --- Template body encoding ---

  defp check_struct_fields(struct, _mod, {expected_size, [], _allowed_map}, _item_num)
       when map_size(struct) == expected_size do
    :ok
  end

  defp check_struct_fields(struct, mod, {expected_size, omitted_keys, _allowed_map}, item_num)
       when map_size(struct) == expected_size do
    check_omitted_keys(omitted_keys, struct, mod, item_num)
  end

  defp check_struct_fields(struct, mod, {_size, _omitted, allowed_map}, item_num) do
    check_struct_keys(:maps.next(:maps.iterator(struct)), mod, allowed_map, item_num)
  end

  defp check_struct_fields(struct, mod, {:dynamic, allowed_map}, item_num) do
    check_struct_keys(:maps.next(:maps.iterator(struct)), mod, allowed_map, item_num)
  end

  defp check_omitted_keys([], _struct, _mod, _item_num), do: :ok

  defp check_omitted_keys([key | rest], struct, mod, item_num) do
    case Map.get(struct, key) do
      val when val == nil or val == [] ->
        check_omitted_keys(rest, struct, mod, item_num)

      _ ->
        {:error,
         Error.new(
           :unexpected_field,
           "field #{inspect(key)} is not allowed in #{inspect(mod)} for this message/version template",
           item_number: item_num
         )}
    end
  end

  defp check_struct_keys(:none, _mod, _allowed, _item_num), do: :ok

  defp check_struct_keys({_key, val, iter}, mod, allowed, item_num)
       when val == nil or val == [] do
    check_struct_keys(:maps.next(iter), mod, allowed, item_num)
  end

  defp check_struct_keys({key, _val, iter}, mod, allowed, item_num) do
    if is_map_key(allowed, key) do
      check_struct_keys(:maps.next(iter), mod, allowed, item_num)
    else
      {:error,
       Error.new(
         :unexpected_field,
         "field #{inspect(key)} is not allowed in #{inspect(mod)} for this message/version template",
         item_number: item_num
       )}
    end
  end

  defp check_exclusive(_msg, nil, _item_num), do: :ok

  defp check_exclusive(msg, {group_a, group_b, labels}, item_num) do
    has_a? = Enum.any?(group_a, &(Map.get(msg, &1) != nil))
    first_b = Enum.find(group_b, &(Map.get(msg, &1) != nil))

    if has_a? and first_b != nil do
      {:error,
       Error.new(
         :conflicting_fields,
         "mutually exclusive field groups cannot both be populated",
         field: Map.get(labels, first_b, ":79:/IDPS/"),
         item_number: item_num
       )}
    else
      :ok
    end
  end

  defp encode_entries_into([], _msg, _item_num, _eol, acc), do: acc

  defp encode_entries_into(
         [{:field, prefix, attr, presence, spec} | rest],
         msg,
         item_num,
         eol,
         acc
       ) do
    case append_scalar(acc, prefix, presence, spec, Map.get(msg, attr), item_num, eol) do
      next_acc when is_binary(next_acc) ->
        encode_entries_into(rest, msg, item_num, eol, next_acc)

      {:error, _} = err ->
        err
    end
  end

  defp encode_entries_into(
         [{:block, attr, min_count, item_cfg, block_check, all_optional?, item_entries} | rest],
         msg,
         item_num,
         eol,
         acc
       ) do
    case encode_block_into(
           acc,
           attr,
           min_count,
           item_cfg,
           block_check,
           all_optional?,
           item_entries,
           Map.get(msg, attr),
           item_num,
           eol
         ) do
      next_acc when is_binary(next_acc) ->
        encode_entries_into(rest, msg, item_num, eol, next_acc)

      {:error, _} = err ->
        err
    end
  end

  defp append_scalar(_acc, prefix, :required, _spec, nil, item_num, _eol) do
    {:error,
     Error.new(
       :missing_mandatory_field,
       "missing mandatory field #{prefix}",
       field: prefix,
       item_number: item_num
     )}
  end

  defp append_scalar(acc, prefix, :required_nullable, _spec, nil, _item_num, eol) do
    <<acc::binary, prefix::binary, eol::binary>>
  end

  defp append_scalar(acc, _prefix, pres, _spec, nil, _item_num, _eol)
       when pres in [:optional, :optional_nullable] do
    acc
  end

  defp append_scalar(acc, prefix, _presence, spec, value, item_num, eol) do
    case Types.append_formatted(acc, prefix, value, spec, eol) do
      bin when is_binary(bin) ->
        bin

      {:error, reason} ->
        {:error, Error.new(:invalid_field_value, reason, field: prefix, item_number: item_num)}
    end
  end

  # --- Repeating blocks ---

  defp encode_block_into(
         _acc,
         attr,
         _min_count,
         _item_cfg,
         _block_check,
         _all_optional?,
         _item_entries,
         items,
         item_num,
         _eol
       )
       when not is_list(items) do
    {:error,
     Error.new(
       :invalid_field_value,
       "repeating block #{attr} must be a list, got #{inspect(items)}",
       field: ":18A:",
       item_number: item_num
     )}
  end

  defp encode_block_into(
         acc,
         attr,
         min_count,
         item_cfg,
         block_check,
         all_optional?,
         item_entries,
         items,
         item_num,
         eol
       ) do
    count = length(items)

    cond do
      count < min_count ->
        {:error,
         Error.new(
           :missing_mandatory_block,
           "block #{attr} requires at least #{min_count} occurrence(s), got #{count}",
           field: ":18A:",
           item_number: item_num
         )}

      count > @max_block_count ->
        {:error,
         Error.new(
           :invalid_field_value,
           "block #{attr} has #{count} occurrences; :18A: supports at most #{@max_block_count}",
           field: ":18A:",
           item_number: item_num
         )}

      count == 0 ->
        <<acc::binary, ":18A:0", eol::binary>>

      all_optional? ->
        with {:ok, item_bins} <-
               encode_all_optional_items(
                 items,
                 attr,
                 item_entries,
                 item_cfg,
                 block_check,
                 item_num,
                 eol,
                 nil,
                 []
               ) do
          acc
          |> append_binaries(item_bins)
          |> append_block_count(count, eol)
        end

      true ->
        case encode_standard_items_into(
               items,
               attr,
               item_entries,
               item_cfg,
               block_check,
               item_num,
               eol,
               acc
             ) do
          next_acc when is_binary(next_acc) ->
            append_block_count(next_acc, count, eol)

          {:error, _} = err ->
            err
        end
    end
  end

  defp append_block_count(acc, count, eol) when count < 10 do
    <<acc::binary, ":18A:", ?0 + count, eol::binary>>
  end

  defp append_block_count(acc, count, eol) do
    <<acc::binary, ":18A:", ?0 + div(count, 10), ?0 + rem(count, 10), eol::binary>>
  end

  defp append_binaries(acc, []), do: acc

  defp append_binaries(acc, [bin | rest]) when is_binary(bin) do
    append_binaries(<<acc::binary, bin::binary>>, rest)
  end

  defp encode_standard_items_into(
         [],
         _attr,
         _item_entries,
         _item_cfg,
         _block_check,
         _item_num,
         _eol,
         acc
       ) do
    acc
  end

  defp encode_standard_items_into(
         [item | rest],
         attr,
         item_entries,
         {:struct, smod} = item_cfg,
         block_check,
         item_num,
         eol,
         acc
       ) do
    case item do
      %{__struct__: ^smod} ->
        with :ok <- check_struct_fields(item, smod, block_check, item_num),
             next_acc when is_binary(next_acc) <-
               encode_std_item_fields_into(item_entries, item, item_num, eol, acc) do
          encode_standard_items_into(
            rest,
            attr,
            item_entries,
            item_cfg,
            block_check,
            item_num,
            eol,
            next_acc
          )
        end

      other ->
        {:error,
         Error.new(
           :invalid_field_value,
           "expected %#{inspect(smod)}{} in repeating block #{attr}, got #{inspect(other)}",
           field: ":18A:",
           item_number: item_num
         )}
    end
  end

  defp encode_standard_items_into(
         [value | rest],
         attr,
         [{prefix, _iattr, presence, spec}] = item_entries,
         {:unwrap, _key} = item_cfg,
         block_check,
         item_num,
         eol,
         acc
       ) do
    case append_scalar(acc, prefix, presence, spec, value, item_num, eol) do
      next_acc when is_binary(next_acc) ->
        encode_standard_items_into(
          rest,
          attr,
          item_entries,
          item_cfg,
          block_check,
          item_num,
          eol,
          next_acc
        )

      {:error, _} = err ->
        err
    end
  end

  defp encode_std_item_fields_into([], _struct, _item_num, _eol, acc), do: acc

  defp encode_std_item_fields_into(
         [{prefix, attr, presence, spec} | rest],
         struct,
         item_num,
         eol,
         acc
       ) do
    case append_scalar(acc, prefix, presence, spec, Map.get(struct, attr), item_num, eol) do
      next_acc when is_binary(next_acc) ->
        encode_std_item_fields_into(rest, struct, item_num, eol, next_acc)

      {:error, _} = err ->
        err
    end
  end

  defp encode_all_optional_items(
         [],
         _attr,
         _item_entries,
         _item_cfg,
         _block_check,
         _item_num,
         _eol,
         _prev_last,
         acc
       ) do
    {:ok, Enum.reverse(acc)}
  end

  defp encode_all_optional_items(
         [item | rest],
         attr,
         item_entries,
         item_cfg,
         block_check,
         item_num,
         eol,
         prev_last_idx,
         acc
       ) do
    with {:ok, map_item} <- unwrap_block_item(item, item_cfg, block_check, attr, item_num),
         {:ok, item_bin, first_idx, last_idx} <-
           encode_opt_item_fields_into(item_entries, map_item, 0, item_num, eol, nil, nil, <<>>),
         {:ok, next_acc, next_last} <-
           anchor_optional_occurrence(
             item_bin,
             first_idx,
             last_idx,
             prev_last_idx,
             acc,
             item_entries,
             attr,
             item_num,
             eol
           ) do
      encode_all_optional_items(
        rest,
        attr,
        item_entries,
        item_cfg,
        block_check,
        item_num,
        eol,
        next_last,
        next_acc
      )
    end
  end

  # First occurrence, all fields nil -> emit first :optional_nullable tag as anchor if available.
  defp anchor_optional_occurrence(_bin, nil, nil, nil, [], item_entries, attr, item_num, eol) do
    case find_nullable_at_or_before(item_entries, length(item_entries)) do
      {idx, prefix} ->
        {:ok, [<<prefix::binary, eol::binary>>], idx}

      nil ->
        {:error,
         Error.new(
           :empty_block_occurrence,
           "repeating block #{attr} contains an all-nil occurrence with no nullable anchor tag",
           field: ":18A:",
           item_number: item_num
         )}
    end
  end

  # First occurrence, non-empty.
  defp anchor_optional_occurrence(
         bin,
         _first,
         last,
         nil,
         [],
         _item_entries,
         _attr,
         _item_num,
         _eol
       ) do
    {:ok, [bin], last}
  end

  # Subsequent occurrence, all fields nil.
  defp anchor_optional_occurrence(
         _bin,
         nil,
         nil,
         prev_last,
         [prev_bin | older],
         item_entries,
         attr,
         item_num,
         eol
       ) do
    case find_nullable_at_or_before(item_entries, prev_last) do
      {idx, prefix} ->
        {:ok, [<<prefix::binary, eol::binary>>, prev_bin | older], idx}

      nil ->
        case find_nullable_at_or_after(item_entries, prev_last + 1) do
          {idx, prefix} ->
            anchor = <<prefix::binary, eol::binary>>
            {:ok, [anchor, <<prev_bin::binary, anchor::binary>> | older], idx}

          nil ->
            {:error,
             Error.new(
               :empty_block_occurrence,
               "repeating block #{attr} contains an all-nil occurrence with no nullable anchor tag",
               field: ":18A:",
               item_number: item_num
             )}
        end
    end
  end

  # Subsequent occurrence whose first emitted tag already triggers a new block occurrence.
  defp anchor_optional_occurrence(
         bin,
         first,
         last,
         prev_last,
         acc,
         _item_entries,
         _attr,
         _item_num,
         _eol
       )
       when first <= prev_last do
    {:ok, [bin | acc], last}
  end

  # Subsequent occurrence whose fields strictly follow prev_last -> anchor boundary if possible.
  defp anchor_optional_occurrence(
         bin,
         first,
         last,
         prev_last,
         [prev_bin | older],
         item_entries,
         attr,
         item_num,
         eol
       ) do
    case find_nullable_at_or_before(item_entries, prev_last) do
      {_idx, prefix} ->
        {:ok, [<<prefix::binary, eol::binary, bin::binary>>, prev_bin | older], last}

      nil ->
        case find_nullable_at_or_after(item_entries, first) do
          {_idx, prefix} ->
            {:ok, [bin, <<prev_bin::binary, prefix::binary, eol::binary>> | older], last}

          nil ->
            {:error,
             Error.new(
               :ambiguous_block_boundary,
               "adjacent occurrences in all-optional repeating block #{attr} cannot be separated unambiguously on the wire without an overlapping or nullable field",
               field: ":18A:",
               item_number: item_num
             )}
        end
    end
  end

  defp find_nullable_at_or_before(item_entries, max_idx) do
    find_nullable_before(item_entries, 0, max_idx)
  end

  defp find_nullable_before([], _idx, _max_idx), do: nil
  defp find_nullable_before(_entries, idx, max_idx) when idx > max_idx, do: nil

  defp find_nullable_before([{prefix, _attr, :optional_nullable, _spec} | _], idx, _max_idx) do
    {idx, prefix}
  end

  defp find_nullable_before([_ | rest], idx, max_idx) do
    find_nullable_before(rest, idx + 1, max_idx)
  end

  defp find_nullable_at_or_after(item_entries, min_idx) do
    find_nullable_after(item_entries, 0, min_idx)
  end

  defp find_nullable_after([], _idx, _min_idx), do: nil

  defp find_nullable_after([{prefix, _attr, :optional_nullable, _spec} | _], idx, min_idx)
       when idx >= min_idx do
    {idx, prefix}
  end

  defp find_nullable_after([_ | rest], idx, min_idx) do
    find_nullable_after(rest, idx + 1, min_idx)
  end

  defp unwrap_block_item(%{__struct__: mod} = item, {:struct, mod}, block_check, _attr, item_num) do
    with :ok <- check_struct_fields(item, mod, block_check, item_num) do
      {:ok, item}
    end
  end

  defp unwrap_block_item(item, {:struct, expected_mod}, _block_check, attr, item_num) do
    {:error,
     Error.new(
       :invalid_field_value,
       "expected %#{inspect(expected_mod)}{} in repeating block #{attr}, got #{inspect(item)}",
       field: ":18A:",
       item_number: item_num
     )}
  end

  defp unwrap_block_item(value, {:unwrap, key}, _block_check, _attr, _item_num) do
    {:ok, %{key => value}}
  end

  defp encode_opt_item_fields_into([], _map_item, _idx, _item_num, _eol, first_idx, last_idx, acc) do
    {:ok, acc, first_idx, last_idx}
  end

  defp encode_opt_item_fields_into(
         [{prefix, attr, _presence, spec} | rest],
         map_item,
         idx,
         item_num,
         eol,
         first_idx,
         last_idx,
         acc
       ) do
    case Map.get(map_item, attr) do
      nil ->
        encode_opt_item_fields_into(
          rest,
          map_item,
          idx + 1,
          item_num,
          eol,
          first_idx,
          last_idx,
          acc
        )

      value ->
        case Types.append_formatted(acc, prefix, value, spec, eol) do
          next_acc when is_binary(next_acc) ->
            new_first = if first_idx == nil, do: idx, else: first_idx

            encode_opt_item_fields_into(
              rest,
              map_item,
              idx + 1,
              item_num,
              eol,
              new_first,
              idx,
              next_acc
            )

          {:error, reason} ->
            {:error,
             Error.new(:invalid_field_value, reason, field: prefix, item_number: item_num)}
        end
    end
  end

  # --- Envelope & formatting helpers ---

  defp append_req(_acc, field_label, nil, _spec, _eol, item_num) do
    {:error,
     Error.new(
       :missing_mandatory_field,
       "missing mandatory field #{field_label}",
       field: field_label,
       item_number: item_num
     )}
  end

  defp append_req(acc, field_label, value, spec, eol, item_num) do
    case Types.append_formatted(acc, field_label, value, spec, eol) do
      bin when is_binary(bin) ->
        bin

      {:error, reason} ->
        {:error,
         Error.new(:invalid_field_value, reason, field: field_label, item_number: item_num)}
    end
  end

  defp append_opt(acc, _field_label, nil, _spec, _eol, _item_num), do: acc

  defp append_opt(acc, field_label, value, spec, eol, item_num) do
    case Types.append_formatted(acc, field_label, value, spec, eol) do
      bin when is_binary(bin) ->
        bin

      {:error, reason} ->
        {:error,
         Error.new(:invalid_field_value, reason, field: field_label, item_number: item_num)}
    end
  end

  defp check_messages_list([]) do
    {:error,
     Error.new(
       :missing_data_messages,
       "file transfer message must contain at least one data sub-message (Section 2.4.1)"
     )}
  end

  defp check_messages_list(messages) when is_list(messages), do: :ok

  defp check_messages_list(other) do
    {:error,
     Error.new(
       :invalid_field_value,
       "File.messages must be a non-empty list, got #{inspect(other)}"
     )}
  end

  defp check_item_number(actual, expected) when actual == expected, do: :ok

  defp check_item_number(actual, expected) do
    {:error,
     Error.new(
       :invalid_item_sequence,
       "expected sequential item number #{expected}, got #{actual} (Annex A2.635)",
       field: ":79:/HSEQ/",
       item_number: actual
     )}
  end

  defp check_item_count(actual, expected) when actual == expected, do: :ok

  defp check_item_count(actual, expected) do
    {:error,
     Error.new(
       :item_count_mismatch,
       "ZTLR item count :79:/NFTC/ is #{actual}, but file contains #{expected} items",
       field: ":79:/NFTC/",
       item_number: expected
     )}
  end

  defp check_response_consistency(_header, nil), do: :ok

  defp check_response_consistency(%CrestHeader{item_response_number: nil} = header, true) do
    {:error,
     Error.new(
       :missing_item_response_number,
       "response file sub-message requires :79:/HRSQ/ (Section 3.3.2)",
       field: ":79:/HRSQ/",
       item_number: header.item_number
     )}
  end

  defp check_response_consistency(%CrestHeader{item_response_number: n} = header, false)
       when not is_nil(n) do
    {:error,
     Error.new(
       :unexpected_item_response_number,
       "request file sub-message must omit :79:/HRSQ/ (Section 3.3.2)",
       field: ":79:/HRSQ/",
       item_number: header.item_number
     )}
  end

  defp check_response_consistency(_header, _response?), do: :ok

  defp safe_field_label(%Field{tag: "79", codeword: cw}) when is_binary(cw),
    do: ":79:/#{cw}/"

  defp safe_field_label(%Field{tag: tag, codeword: nil}) when is_binary(tag),
    do: ":#{tag}:"

  defp safe_field_label(_), do: nil

  defp valid_item_num(n) when is_integer(n) and n >= 0, do: n
  defp valid_item_num(_), do: nil

  defp line_ending!(opts) do
    case Keyword.get(opts, :line_endings, :crlf) do
      :crlf ->
        @crlf

      :lf ->
        @lf

      other ->
        raise ArgumentError,
              "invalid :line_endings option #{inspect(other)}, expected :crlf or :lf"
    end
  end

  defp unknown_mode!(opts) do
    case Keyword.get(opts, :unknown_messages, :raw) do
      mode when mode in [:raw, :error] ->
        mode

      other ->
        raise ArgumentError,
              "invalid :unknown_messages option #{inspect(other)}, expected :raw or :error"
    end
  end
end
