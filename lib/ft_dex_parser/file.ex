defmodule FtDexParser.File do
  @moduledoc """
  Represents a complete CREST FT DEX file transfer message (`ZHDR`, one or more
  data sub-messages, and `ZTLR`).
  """

  alias FtDexParser.{Header, RawSubMessage, Trailer}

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

  @enforce_keys [:header, :messages, :trailer]
  defstruct [:header, :messages, :trailer]

  @type sub_message ::
          FSEQ.t()
          | FSEP.t()
          | FSPQ.t()
          | FSPP.t()
          | FSFQ.t()
          | FSFP.t()
          | FXSQ.t()
          | FXSP.t()
          | FSDQ.t()
          | FSDP.t()
          | FXRQ.t()
          | FXRP.t()
          | FCPQ.t()
          | FCPP.t()
          | FIIQ.t()
          | FIIP.t()
          | FMIN.t()
          | FMIA.t()
          | FMID.t()
          | FMIQ.t()
          | FMIP.t()
          | GPAN.t()
          | GPAD.t()
          | GPAQ.t()
          | GPAP.t()
          | GPTQ.t()
          | GPTP.t()
          | GPVQ.t()
          | GPRQ.t()
          | GPRP.t()
          | GPAA.t()
          | GTSQ.t()
          | GTSP.t()
          | GCCQ.t()
          | GCCP.t()
          | QSPQ.t()
          | QSPP.t()
          | GTPQ.t()
          | GTPP.t()
          | GIRQ.t()
          | GIRP.t()
          | GIEQ.t()
          | GIEP.t()
          | IMAN.t()
          | IMAA.t()
          | IMAD.t()
          | IMAQ.t()
          | IMAP.t()
          | IMRQ.t()
          | IMRP.t()
          | IDIQ.t()
          | IDIP.t()
          | IDIA.t()
          | INOQ.t()
          | INOP.t()
          | INOA.t()
          | IVOA.t()
          | IVOQ.t()
          | IVOP.t()
          | KVAQ.t()
          | KVAP.t()
          | IASQ.t()
          | IASP.t()
          | IASA.t()
          | JCPN.t()
          | JCPA.t()
          | JCPD.t()
          | JCBD.t()
          | JCPQ.t()
          | JCPP.t()
          | JCSA.t()
          | JCUQ.t()
          | JCUP.t()
          | JCMN.t()
          | JCMA.t()
          | JCMQ.t()
          | JCMP.t()
          | KCAQ.t()
          | KCAP.t()
          | ACON.t()
          | ACOD.t()
          | ACOQ.t()
          | ACOP.t()
          | KMAN.t()
          | KMAA.t()
          | KMAD.t()
          | KMAQ.t()
          | KMAP.t()
          | KMRA.t()
          | KMRQ.t()
          | KMRP.t()
          | KPIN.t()
          | KPIA.t()
          | KPID.t()
          | KPIP.t()
          | KPIQ.t()
          | KPHQ.t()
          | KPSQ.t()
          | KPSP.t()
          | KAHQ.t()
          | KAHP.t()
          | KPAQ.t()
          | KVCN.t()
          | KVCA.t()
          | KVCP.t()
          | KVCQ.t()
          | KMIN.t()
          | KMIA.t()
          | KMID.t()
          | KMIQ.t()
          | KMIP.t()
          | KMHQ.t()
          | KMHP.t()
          | ADVN.t()
          | AATN.t()
          | ACDN.t()
          | ALNN.t()
          | ARAN.t()
          | ASDN.t()
          | ASWN.t()
          | ATEN.t()
          | AFEN.t()
          | AUSN.t()
          | ARTN.t()
          | AXDN.t()
          | ARCN.t()
          | ASTN.t()
          | AESN.t()
          | ARPN.t()
          | ASBN.t()
          | APYN.t()
          | ATXA.t()
          | ATXD.t()
          | ATXP.t()
          | ATSQ.t()
          | ATXQ.t()
          | ATHQ.t()
          | ATSP.t()
          | ASMQ.t()
          | ASMP.t()
          | AFTQ.t()
          | AFTP.t()
          | NDDN.t()
          | NDDA.t()
          | NDDD.t()
          | NDDQ.t()
          | NDDP.t()
          | NSDQ.t()
          | NSDP.t()
          | NVTQ.t()
          | NVTP.t()
          | NVDQ.t()
          | NVDP.t()
          | NTAN.t()
          | NTAA.t()
          | NTAQ.t()
          | NTAP.t()
          | NTTQ.t()
          | NTTP.t()
          | ASCN.t()
          | ASCD.t()
          | ABAN.t()
          | ACXQ.t()
          | ACXP.t()
          | ATMQ.t()
          | ATMP.t()
          | AEAN.t()
          | AEAD.t()
          | AVCA.t()
          | CCPQ.t()
          | CCPP.t()
          | CMPQ.t()
          | CMPP.t()
          | CBPQ.t()
          | CBPP.t()
          | EBPQ.t()
          | EBPP.t()
          | ECPQ.t()
          | ECPP.t()
          | BSBQ.t()
          | BSBP.t()
          | BEBQ.t()
          | BEBP.t()
          | BSRQ.t()
          | BSRP.t()
          | BCBQ.t()
          | BCBP.t()
          | BSCQ.t()
          | BSCP.t()
          | DSPQ.t()
          | DSPP.t()
          | DEPQ.t()
          | DEPP.t()
          | AOCQ.t()
          | AOCP.t()
          | BRBQ.t()
          | BRBP.t()
          | KVSQ.t()
          | KVSP.t()
          | BFGQ.t()
          | BFGP.t()
          | BOSQ.t()
          | BOSP.t()
          | BOCQ.t()
          | BOCP.t()
          | AOTQ.t()
          | AOTP.t()
          | AUTQ.t()
          | AUTP.t()
          | LRRA.t()
          | LRRQ.t()
          | LSDP.t()
          | LSWP.t()
          | LPPP.t()
          | LCRP.t()
          | LRAP.t()
          | LSTP.t()
          | LSRP.t()
          | MRSQ.t()
          | MRAQ.t()
          | MRCQ.t()
          | MRXQ.t()
          | AUBN.t()
          | AUBD.t()
          | AUBQ.t()
          | AUBP.t()
          | ABTQ.t()
          | ABTP.t()
          | FSRQ.t()
          | FSRP.t()
          | QFCQ.t()
          | OFTQ.t()
          | OFTP.t()
          | OFNP.t()
          | OFIQ.t()
          | OAKP.t()
          | ONKP.t()
          | HIDA.t()
          | HIAA.t()
          | HPIA.t()
          | ATRQ.t()
          | ATRP.t()
          | ATRD.t()
          | ARSQ.t()
          | ARSP.t()
          | RawSubMessage.t()

  @type t :: %__MODULE__{
          header: Header.t(),
          messages: [sub_message()],
          trailer: Trailer.t()
        }
end
