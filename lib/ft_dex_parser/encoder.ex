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
  def encode(%File{} = file, opts \\ []) do
    with {:ok, io} <- encode_iodata(file, opts) do
      {:ok, IO.iodata_to_binary(io)}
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

    with {:ok, header_io} <- do_encode_header(header, eol),
         :ok <- check_item_number(header.item_number, 1),
         :ok <- check_messages_list(messages),
         {:ok, body_ios, next_item} <-
           encode_body_messages(messages, 2, Header.response?(header), unknown_mode, eol, []),
         {:ok, trailer_io} <- do_encode_trailer(trailer, eol),
         :ok <- check_item_number(trailer.item_number, next_item),
         :ok <- check_item_count(trailer.item_count, next_item) do
      {:ok, [header_io, body_ios, trailer_io]}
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
    with {:ok, io} <- encode_sub_message_iodata(message, opts) do
      {:ok, IO.iodata_to_binary(io)}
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
    eol = line_ending!(opts)
    unknown_mode = unknown_mode!(opts)
    do_encode_sub_message(message, nil, unknown_mode, eol)
  end

  @doc """
  Encodes a standalone `%FtDexParser.Header{}` (`ZHDR`) into validated IOdata.
  """
  @spec encode_header_iodata(Header.t(), keyword()) :: {:ok, iodata()} | {:error, Error.t()}
  def encode_header_iodata(header, opts \\ []) do
    do_encode_header(header, line_ending!(opts))
  end

  @doc """
  Encodes a standalone `%FtDexParser.Trailer{}` (`ZTLR`) into validated IOdata.
  """
  @spec encode_trailer_iodata(Trailer.t(), keyword()) :: {:ok, iodata()} | {:error, Error.t()}
  def encode_trailer_iodata(trailer, opts \\ []) do
    do_encode_trailer(trailer, line_ending!(opts))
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
          with {:ok, io} <- do_encode_header(header, eol),
               :ok <- check_item_number(header.item_number, 1) do
            {[{:ok, io}], {:body, 2, Header.response?(header)}}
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
          with {:ok, io} <- do_encode_trailer(trailer, eol),
               :ok <- check_item_number(trailer.item_number, expected_item),
               :ok <- check_item_count(trailer.item_count, expected_item) do
            {[{:ok, io}], :done}
          else
            {:error, err} -> {[{:error, err}], :halted}
          end

        item, {:body, expected_item, response?} ->
          with {:ok, io, item_number} <-
                 do_encode_sub_message_with_item(item, response?, unknown_mode, eol),
               :ok <- check_item_number(item_number, expected_item) do
            {[{:ok, io}], {:body, expected_item + 1, response?}}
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

  defp do_encode_header(%Header{sub_message_type: "ZHDR"} = h, eol) do
    item_num = valid_item_num(h.item_number)

    with {:ok, ver} <- fmt_req(h.version, {:fixed_n, 3}, ":79:/HVRN/", item_num),
         {:ok, mode} <-
           fmt_req(h.mode, {:enum, {:fixed_a, 1}, Types.modes()}, ":79:/HMDE/", item_num),
         {:ok, seq} <- fmt_req(h.item_number, {:fixed_n, 8}, ":79:/HSEQ/", item_num),
         {:ok, hrsc_io} <- encode_response_split(h, eol, item_num),
         {:ok, uftq} <- fmt_req(h.sequence_number, :sequence_number, ":79:/UFTQ/", item_num),
         {:ok, iuse} <- fmt_req(h.user_id, :bic, ":79:/IUSE/", item_num),
         {:ok, uopr} <- fmt_req(h.operator_reference, {:max_X, 8}, ":79:/UOPR/", item_num) do
      {:ok,
       [
         ":79:/HSMT/ZHDR",
         eol,
         ":79:/HVRN/",
         ver,
         eol,
         ":79:/HMDE/",
         mode,
         eol,
         ":79:/HSEQ/",
         seq,
         eol,
         hrsc_io,
         ":79:/UFTQ/",
         uftq,
         eol,
         ":79:/IUSE/",
         iuse,
         eol,
         ":79:/UOPR/",
         uopr,
         eol
       ]}
    end
  end

  defp do_encode_header(%Header{sub_message_type: other}, _eol) do
    {:error,
     Error.new(
       :invalid_header,
       "expected file transfer header ZHDR, got #{inspect(other)}",
       field: ":79:/HSMT/"
     )}
  end

  defp do_encode_header(other, _eol) do
    {:error,
     Error.new(
       :invalid_header,
       "expected %FtDexParser.Header{} (ZHDR), got #{inspect(other)}",
       field: ":79:/HSMT/"
     )}
  end

  defp encode_response_split(
         %Header{response_split_number: nil, more_response_files: nil},
         _eol,
         _item_num
       ) do
    {:ok, []}
  end

  defp encode_response_split(
         %Header{response_split_number: n, more_response_files: more?},
         eol,
         item_num
       )
       when not is_nil(n) and not is_nil(more?) do
    case Types.format({n, more?}, :response_split) do
      {:ok, wire} ->
        {:ok, [":79:/HRSC/", wire, eol]}

      {:error, reason} ->
        {:error,
         Error.new(:invalid_field_value, reason, field: ":79:/HRSC/", item_number: item_num)}
    end
  end

  defp encode_response_split(%Header{}, _eol, item_num) do
    {:error,
     Error.new(
       :invalid_field_value,
       "response_split_number and more_response_files must both be set or both be nil",
       field: ":79:/HRSC/",
       item_number: item_num
     )}
  end

  defp do_encode_trailer(%Trailer{sub_message_type: "ZTLR"} = t, eol) do
    item_num = valid_item_num(t.item_number)

    with {:ok, ver} <- fmt_req(t.version, {:fixed_n, 3}, ":79:/HVRN/", item_num),
         {:ok, mode} <-
           fmt_req(t.mode, {:enum, {:fixed_a, 1}, Types.modes()}, ":79:/HMDE/", item_num),
         {:ok, seq} <- fmt_req(t.item_number, {:fixed_n, 8}, ":79:/HSEQ/", item_num),
         {:ok, cnt} <- fmt_req(t.item_count, {:fixed_n, 8}, ":79:/NFTC/", item_num) do
      {:ok,
       [
         ":79:/HSMT/ZTLR",
         eol,
         ":79:/HVRN/",
         ver,
         eol,
         ":79:/HMDE/",
         mode,
         eol,
         ":79:/HSEQ/",
         seq,
         eol,
         ":79:/NFTC/",
         cnt,
         eol
       ]}
    end
  end

  defp do_encode_trailer(%Trailer{sub_message_type: other}, _eol) do
    {:error,
     Error.new(
       :invalid_trailer,
       "expected file transfer trailer ZTLR, got #{inspect(other)}",
       field: ":79:/HSMT/"
     )}
  end

  defp do_encode_trailer(other, _eol) do
    {:error,
     Error.new(
       :invalid_trailer,
       "expected %FtDexParser.Trailer{} (ZTLR), got #{inspect(other)}",
       field: ":79:/HSMT/"
     )}
  end

  # --- Sub-message dispatch ---

  defp encode_body_messages([], expected_item, _response?, _unknown_mode, _eol, acc) do
    {:ok, Enum.reverse(acc), expected_item}
  end

  defp encode_body_messages([msg | rest], expected_item, response?, unknown_mode, eol, acc) do
    with {:ok, io, item_number} <-
           do_encode_sub_message_with_item(msg, response?, unknown_mode, eol),
         :ok <- check_item_number(item_number, expected_item) do
      encode_body_messages(rest, expected_item + 1, response?, unknown_mode, eol, [io | acc])
    end
  end

  defp do_encode_sub_message(msg, response?, unknown_mode, eol) do
    with {:ok, io, _item_number} <-
           do_encode_sub_message_with_item(msg, response?, unknown_mode, eol) do
      {:ok, io}
    end
  end

  defp do_encode_sub_message_with_item(%Header{sub_message_type: type}, _resp?, _mode, _eol) do
    {:error,
     Error.new(
       :unexpected_control_message,
       "unexpected control sub-message #{inspect(type)} where a data sub-message was expected",
       field: ":79:/HSMT/"
     )}
  end

  defp do_encode_sub_message_with_item(%Trailer{sub_message_type: type}, _resp?, _mode, _eol) do
    {:error,
     Error.new(
       :unexpected_control_message,
       "unexpected control sub-message #{inspect(type)} where a data sub-message was expected",
       field: ":79:/HSMT/"
     )}
  end

  defp do_encode_sub_message_with_item(
         %RawSubMessage{header: %CrestHeader{} = header, fields: fields},
         response?,
         unknown_mode,
         eol
       ) do
    with {:ok, header_io} <- encode_crest_header(header, eol),
         :ok <- check_response_consistency(header, response?),
         :ok <- check_raw_allowed(header, unknown_mode),
         {:ok, body_io} <- encode_raw_fields(fields, header.item_number, eol, []) do
      {:ok, [header_io, body_io], header.item_number}
    end
  end

  defp do_encode_sub_message_with_item(%RawSubMessage{header: bad}, _resp?, _mode, _eol) do
    {:error,
     Error.new(
       :invalid_header,
       "expected %FtDexParser.CrestHeader{}, got #{inspect(bad)}",
       field: ":79:/HSMT/"
     )}
  end

  defp do_encode_sub_message_with_item(%{__struct__: mod} = msg, response?, _mode, eol) do
    case Map.fetch(@header_rules, mod) do
      {:ok, {type, versions, direction, participant_rule}} ->
        case Map.get(msg, :header) do
          %CrestHeader{} = header ->
            pid_mode =
              case participant_rule do
                map when is_map(map) -> Map.get(map, header.version, :optional)
                atom -> atom
              end

            with {:ok, header_io} <- encode_crest_header(header, eol),
                 :ok <- check_response_consistency(header, response?),
                 :ok <-
                   CrestHeader.validate(header,
                     type: type,
                     versions: versions,
                     direction: direction,
                     participant_id: pid_mode
                   ),
                 {template, blocks_cfg, exclusive} = mod.__encode_spec__(header.version),
                 :ok <-
                   check_no_unexpected_fields(
                     msg,
                     mod,
                     template,
                     [:__struct__, :header],
                     header.item_number
                   ),
                 :ok <- check_exclusive(msg, exclusive, template, header.item_number),
                 {:ok, body_io} <-
                   encode_entries(template, msg, blocks_cfg, header.item_number, eol, []) do
              {:ok, [header_io, body_io], header.item_number}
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

  defp do_encode_sub_message_with_item(other, _resp?, _mode, _eol) do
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

  defp encode_crest_header(%CrestHeader{sub_message_type: type} = h, _eol)
       when type in @control_types do
    {:error,
     Error.new(
       :unexpected_control_message,
       "unexpected control sub-message #{type} where a data sub-message was expected",
       field: ":79:/HSMT/",
       item_number: valid_item_num(h.item_number)
     )}
  end

  defp encode_crest_header(%CrestHeader{} = h, eol) do
    item_num = valid_item_num(h.item_number)

    with {:ok, hsmt} <- fmt_req(h.sub_message_type, {:fixed_a, 4}, ":79:/HSMT/", item_num),
         {:ok, hvrn} <- fmt_req(h.version, {:fixed_n, 3}, ":79:/HVRN/", item_num),
         {:ok, hmde} <-
           fmt_req(h.mode, {:enum, {:fixed_a, 1}, Types.modes()}, ":79:/HMDE/", item_num),
         {:ok, hseq} <- fmt_req(h.item_number, {:fixed_n, 8}, ":79:/HSEQ/", item_num),
         {:ok, hrsq_io} <-
           fmt_opt_line(h.item_response_number, {:fixed_n, 8}, ":79:/HRSQ/", eol, item_num),
         {:ok, part_io} <- encode_participant_pair(h, eol, item_num) do
      {:ok,
       [
         ":79:/HSMT/",
         hsmt,
         eol,
         ":79:/HVRN/",
         hvrn,
         eol,
         ":79:/HMDE/",
         hmde,
         eol,
         ":79:/HSEQ/",
         hseq,
         eol,
         hrsq_io,
         part_io
       ]}
    end
  end

  defp encode_participant_pair(
         %CrestHeader{function_participant_id: nil, data_participant_id: nil},
         _eol,
         _item_num
       ) do
    {:ok, []}
  end

  defp encode_participant_pair(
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

  defp encode_participant_pair(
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

  defp encode_participant_pair(
         %CrestHeader{function_participant_id: fpi, data_participant_id: dpi},
         eol,
         item_num
       ) do
    with {:ok, fpi_w} <- fmt_req(fpi, {:max_an, 5}, ":79:/HFPI/", item_num),
         {:ok, dpi_w} <- fmt_req(dpi, {:max_an, 5}, ":79:/HDPI/", item_num) do
      {:ok, [":79:/HFPI/", fpi_w, eol, ":79:/HDPI/", dpi_w, eol]}
    end
  end

  # --- RawSubMessage body fields ---

  defp encode_raw_fields(fields, item_num, _eol, _acc) when not is_list(fields) do
    {:error,
     Error.new(
       :invalid_field_value,
       "RawSubMessage.fields must be a list of %FtDexParser.Field{}, got #{inspect(fields)}",
       item_number: item_num
     )}
  end

  defp encode_raw_fields([], _item_num, _eol, acc), do: {:ok, Enum.reverse(acc)}

  defp encode_raw_fields(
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

  defp encode_raw_fields(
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

  defp encode_raw_fields(
         [%Field{tag: "79", codeword: <<g, c1, c2, c3>> = cw, value: value} | rest],
         item_num,
         eol,
         acc
       )
       when is_codeword_group(g) and is_upper_alnum(c1) and is_upper_alnum(c2) and
              is_upper_alnum(c3) and is_binary(value) do
    case check_no_crlf(value, ":79:/#{cw}/", item_num) do
      :ok -> encode_raw_fields(rest, item_num, eol, [[":79:/", cw, "/", value, eol] | acc])
      {:error, _} = err -> err
    end
  end

  defp encode_raw_fields([%Field{tag: "79", codeword: cw} | _], item_num, _eol, _acc) do
    {:error,
     Error.new(
       :invalid_codeword,
       "tag :79: must be qualified with /yxxx/ where y is a valid group letter and xxx is uppercase alphanumeric, got #{inspect(cw)}",
       field: ":79:",
       item_number: item_num
     )}
  end

  defp encode_raw_fields(
         [%Field{tag: tag, codeword: nil, value: value} | rest],
         item_num,
         eol,
         acc
       )
       when is_binary(tag) and is_binary(value) do
    if valid_numeric_tag?(tag) do
      case check_no_crlf(value, ":#{tag}:", item_num) do
        :ok -> encode_raw_fields(rest, item_num, eol, [[":", tag, ":", value, eol] | acc])
        {:error, _} = err -> err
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

  defp encode_raw_fields([other | _], item_num, _eol, _acc) do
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

  defp check_no_crlf(value, field_label, item_num) do
    case :binary.match(value, ["\r", "\n"]) do
      :nomatch ->
        :ok

      _ ->
        {:error,
         Error.new(
           :invalid_line_ending,
           "field value must not contain CR or LF (Section 3.4.2.3(f))",
           field: field_label,
           item_number: item_num
         )}
    end
  end

  # --- Template body encoding ---

  defp check_no_unexpected_fields(struct, mod, template, ignored_keys, item_num) do
    allowed = allowed_attrs(template, ignored_keys)
    check_struct_keys(:maps.next(:maps.iterator(struct)), mod, allowed, item_num)
  end

  defp allowed_attrs(template, ignored_keys) do
    Enum.reduce(template, MapSet.new(ignored_keys), fn
      {:block, attr, _min, _item_tpl}, acc -> MapSet.put(acc, attr)
      {_key, attr, _pres, _spec}, acc -> MapSet.put(acc, attr)
    end)
  end

  defp check_struct_keys(:none, _mod, _allowed, _item_num), do: :ok

  defp check_struct_keys({_key, val, iter}, mod, allowed, item_num)
       when val == nil or val == [] do
    check_struct_keys(:maps.next(iter), mod, allowed, item_num)
  end

  defp check_struct_keys({key, _val, iter}, mod, allowed, item_num) do
    if MapSet.member?(allowed, key) do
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

  defp check_exclusive(_msg, nil, _template, _item_num), do: :ok

  defp check_exclusive(msg, {group_a, group_b}, template, item_num) do
    has_a? = Enum.any?(group_a, &(Map.get(msg, &1) != nil))
    first_b = Enum.find(group_b, &(Map.get(msg, &1) != nil))

    if has_a? and first_b != nil do
      field_label =
        Enum.find_value(template, ":79:/IDPS/", fn
          {key, ^first_b, _, _} -> Field.format_key(key)
          _ -> nil
        end)

      {:error,
       Error.new(
         :conflicting_fields,
         "mutually exclusive field groups cannot both be populated",
         field: field_label,
         item_number: item_num
       )}
    else
      :ok
    end
  end

  defp encode_entries([], _msg, _blocks_cfg, _item_num, _eol, acc) do
    {:ok, Enum.reverse(acc)}
  end

  defp encode_entries(
         [{:block, attr, min_count, item_template} | rest],
         msg,
         blocks_cfg,
         item_num,
         eol,
         acc
       ) do
    items = Map.get(msg, attr)
    item_cfg = Map.fetch!(blocks_cfg, attr)

    with {:ok, block_io} <-
           encode_block(attr, min_count, item_template, item_cfg, items, item_num, eol) do
      encode_entries(rest, msg, blocks_cfg, item_num, eol, [block_io | acc])
    end
  end

  defp encode_entries([{key, attr, presence, spec} | rest], msg, blocks_cfg, item_num, eol, acc) do
    value = Map.get(msg, attr)

    with {:ok, line_io} <- encode_scalar(key, presence, spec, value, item_num, eol) do
      encode_entries(rest, msg, blocks_cfg, item_num, eol, [line_io | acc])
    end
  end

  defp encode_scalar(key, :required, _spec, nil, item_num, _eol) do
    prefix = Field.format_key(key)

    {:error,
     Error.new(
       :missing_mandatory_field,
       "missing mandatory field #{prefix}",
       field: prefix,
       item_number: item_num
     )}
  end

  defp encode_scalar(key, :required_nullable, _spec, nil, _item_num, eol) do
    {:ok, [Field.format_key(key), eol]}
  end

  defp encode_scalar(_key, pres, _spec, nil, _item_num, _eol)
       when pres in [:optional, :optional_nullable] do
    {:ok, []}
  end

  defp encode_scalar(key, _presence, spec, value, item_num, eol) do
    prefix = Field.format_key(key)

    case Types.format(value, spec) do
      {:ok, wire} ->
        {:ok, [prefix, wire, eol]}

      {:error, reason} ->
        {:error, Error.new(:invalid_field_value, reason, field: prefix, item_number: item_num)}
    end
  end

  # --- Repeating blocks ---

  defp encode_block(attr, _min_count, _item_template, _item_cfg, items, item_num, _eol)
       when not is_list(items) do
    {:error,
     Error.new(
       :invalid_field_value,
       "repeating block #{attr} must be a list, got #{inspect(items)}",
       field: ":18A:",
       item_number: item_num
     )}
  end

  defp encode_block(attr, min_count, item_template, item_cfg, items, item_num, eol) do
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
        {:ok, [":18A:0", eol]}

      all_optional_block?(item_template) ->
        allowed = block_allowed_attrs(item_cfg, item_template)

        with {:ok, items_io} <-
               encode_all_optional_items(
                 items,
                 attr,
                 item_template,
                 item_cfg,
                 allowed,
                 item_num,
                 eol,
                 nil,
                 []
               ) do
          {:ok, [items_io, ":18A:", Integer.to_string(count), eol]}
        end

      true ->
        allowed = block_allowed_attrs(item_cfg, item_template)

        with {:ok, items_io} <-
               encode_standard_items(
                 items,
                 attr,
                 item_template,
                 item_cfg,
                 allowed,
                 item_num,
                 eol,
                 []
               ) do
          {:ok, [items_io, ":18A:", Integer.to_string(count), eol]}
        end
    end
  end

  defp block_allowed_attrs({:struct, _mod}, item_template),
    do: allowed_attrs(item_template, [:__struct__])

  defp block_allowed_attrs({:unwrap, _key}, _item_template), do: nil

  defp all_optional_block?(item_template) do
    Enum.all?(item_template, fn {_, _, pres, _} -> pres in [:optional, :optional_nullable] end)
  end

  defp encode_standard_items([], _attr, _item_tpl, _item_cfg, _allowed, _item_num, _eol, acc) do
    {:ok, Enum.reverse(acc)}
  end

  defp encode_standard_items(
         [item | rest],
         attr,
         item_tpl,
         item_cfg,
         allowed,
         item_num,
         eol,
         acc
       ) do
    with {:ok, map_item} <- unwrap_block_item(item, item_cfg, allowed, attr, item_num),
         {:ok, item_io, _first, _last} <-
           encode_item_fields(item_tpl, map_item, 0, item_num, eol, nil, nil, []) do
      encode_standard_items(rest, attr, item_tpl, item_cfg, allowed, item_num, eol, [
        item_io | acc
      ])
    end
  end

  defp encode_all_optional_items(
         [],
         _attr,
         _item_tpl,
         _item_cfg,
         _allowed,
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
         item_tpl,
         item_cfg,
         allowed,
         item_num,
         eol,
         prev_last_idx,
         acc
       ) do
    with {:ok, map_item} <- unwrap_block_item(item, item_cfg, allowed, attr, item_num),
         {:ok, item_io, first_idx, last_idx} <-
           encode_item_fields(item_tpl, map_item, 0, item_num, eol, nil, nil, []),
         {:ok, next_acc, next_last} <-
           anchor_optional_occurrence(
             item_io,
             first_idx,
             last_idx,
             prev_last_idx,
             acc,
             item_tpl,
             attr,
             item_num,
             eol
           ) do
      encode_all_optional_items(
        rest,
        attr,
        item_tpl,
        item_cfg,
        allowed,
        item_num,
        eol,
        next_last,
        next_acc
      )
    end
  end

  # First occurrence, all fields nil -> emit first :optional_nullable tag as anchor if available.
  defp anchor_optional_occurrence(_io, nil, nil, nil, [], item_tpl, attr, item_num, eol) do
    case find_nullable_at_or_before(item_tpl, length(item_tpl)) do
      {idx, key} ->
        {:ok, [[Field.format_key(key), eol]], idx}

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
  defp anchor_optional_occurrence(io, _first, last, nil, [], _item_tpl, _attr, _item_num, _eol) do
    {:ok, [io], last}
  end

  # Subsequent occurrence, all fields nil.
  defp anchor_optional_occurrence(
         _io,
         nil,
         nil,
         prev_last,
         [prev_io | older],
         item_tpl,
         attr,
         item_num,
         eol
       ) do
    case find_nullable_at_or_before(item_tpl, prev_last) do
      {idx, key} ->
        {:ok, [[Field.format_key(key), eol], prev_io | older], idx}

      nil ->
        case find_nullable_at_or_after(item_tpl, prev_last + 1) do
          {idx, key} ->
            anchor = [Field.format_key(key), eol]
            {:ok, [anchor, [prev_io, anchor] | older], idx}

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
         io,
         first,
         last,
         prev_last,
         acc,
         _item_tpl,
         _attr,
         _item_num,
         _eol
       )
       when first <= prev_last do
    {:ok, [io | acc], last}
  end

  # Subsequent occurrence whose fields strictly follow prev_last -> anchor boundary if possible.
  defp anchor_optional_occurrence(
         io,
         first,
         last,
         prev_last,
         [prev_io | older],
         item_tpl,
         attr,
         item_num,
         eol
       ) do
    case find_nullable_at_or_before(item_tpl, prev_last) do
      {_idx, key} ->
        {:ok, [[Field.format_key(key), eol, io], prev_io | older], last}

      nil ->
        case find_nullable_at_or_after(item_tpl, first) do
          {_idx, key} ->
            {:ok, [io, [prev_io, Field.format_key(key), eol] | older], last}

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

  defp find_nullable_at_or_before(item_tpl, max_idx) do
    item_tpl
    |> Enum.with_index()
    |> Enum.find_value(fn
      {{key, _attr, :optional_nullable, _spec}, idx} when idx <= max_idx -> {idx, key}
      _ -> nil
    end)
  end

  defp find_nullable_at_or_after(item_tpl, min_idx) do
    item_tpl
    |> Enum.with_index()
    |> Enum.find_value(fn
      {{key, _attr, :optional_nullable, _spec}, idx} when idx >= min_idx -> {idx, key}
      _ -> nil
    end)
  end

  defp unwrap_block_item(%{__struct__: mod} = item, {:struct, mod}, allowed, _attr, item_num) do
    with :ok <- check_struct_keys(:maps.next(:maps.iterator(item)), mod, allowed, item_num) do
      {:ok, item}
    end
  end

  defp unwrap_block_item(item, {:struct, expected_mod}, _allowed, attr, item_num) do
    {:error,
     Error.new(
       :invalid_field_value,
       "expected %#{inspect(expected_mod)}{} in repeating block #{attr}, got #{inspect(item)}",
       field: ":18A:",
       item_number: item_num
     )}
  end

  defp unwrap_block_item(value, {:unwrap, key}, _allowed, _attr, _item_num) do
    {:ok, %{key => value}}
  end

  defp encode_item_fields([], _map_item, _idx, _item_num, _eol, first_idx, last_idx, acc) do
    {:ok, Enum.reverse(acc), first_idx, last_idx}
  end

  defp encode_item_fields(
         [{key, attr, presence, spec} | rest],
         map_item,
         idx,
         item_num,
         eol,
         first_idx,
         last_idx,
         acc
       ) do
    value = Map.get(map_item, attr)

    case encode_scalar(key, presence, spec, value, item_num, eol) do
      {:ok, []} ->
        encode_item_fields(rest, map_item, idx + 1, item_num, eol, first_idx, last_idx, acc)

      {:ok, line_io} ->
        new_first = if first_idx == nil, do: idx, else: first_idx

        encode_item_fields(rest, map_item, idx + 1, item_num, eol, new_first, idx, [
          line_io | acc
        ])

      {:error, _} = err ->
        err
    end
  end

  # --- Envelope & formatting helpers ---

  defp fmt_req(nil, _spec, field_label, item_num) do
    {:error,
     Error.new(
       :missing_mandatory_field,
       "missing mandatory field #{field_label}",
       field: field_label,
       item_number: item_num
     )}
  end

  defp fmt_req(value, spec, field_label, item_num) do
    case Types.format(value, spec) do
      {:ok, wire} ->
        {:ok, wire}

      {:error, reason} ->
        {:error,
         Error.new(:invalid_field_value, reason, field: field_label, item_number: item_num)}
    end
  end

  defp fmt_opt_line(nil, _spec, _field_label, _eol, _item_num), do: {:ok, []}

  defp fmt_opt_line(value, spec, field_label, eol, item_num) do
    case Types.format(value, spec) do
      {:ok, wire} ->
        {:ok, [field_label, wire, eol]}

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
