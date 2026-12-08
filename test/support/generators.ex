defmodule FtDexParser.Test.Generators do
  @moduledoc false

  import StreamData

  alias FtDexParser.{CrestHeader, Header, Money, Trailer, Types}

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
    CT0002,
    CT0007,
    CT0018,
    CT0020,
    CT0031,
    CT0075,
    CT0083,
    CT0200,
    CT0212,
    CT0221,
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

  alias FtDexParser.Messages.ABAN.Acceptance
  alias FtDexParser.Messages.AEAD.Rejection
  alias FtDexParser.Messages.ATXQ.Selection
  alias FtDexParser.Messages.CT0018.{Certificate, Investor}

  @upper Enum.to_list(?A..?Z)
  @lower Enum.to_list(?a..?z)
  @digits Enum.to_list(?0..?9)
  @upper_alnum @upper ++ @digits
  @crest_x Enum.filter(0x20..0x7E, &(&1 not in [?", ?|]))
  @crest_upper_x Enum.filter(@crest_x, &(&1 not in ?a..?z))
  @crest_y Enum.filter(0x20..0x7E, &(&1 not in [?", ?[, ?], ?^, ?`, ?|, ?}, ?~]))
  @crest_upper_y Enum.filter(@crest_y, &(&1 not in ?a..?z))
  @swift_upper @upper_alnum ++ [?\s, ?/, ?-, ??, ?:, ?(, ?), ?., ?,, ?', ?+]
  @swift @swift_upper ++ @lower

  @known_tags [
    ":79:/HSMT/",
    ":79:/HVRN/",
    ":79:/HMDE/",
    ":79:/HSEQ/",
    ":79:/HRSQ/",
    ":79:/HRSC/",
    ":79:/HFPI/",
    ":79:/HDPI/",
    ":79:/UFTQ/",
    ":79:/IUSE/",
    ":79:/UOPR/",
    ":79:/NFTC/",
    ":79:/NFTS/",
    ":79:/NFTI/",
    ":79:/NFTU/",
    ":79:/SINP/",
    ":79:/SPRC/",
    ":79:/NEVT/",
    ":79:/UPAR/",
    ":79:/ITAG/",
    ":79:/ITXN/",
    ":79:/NRRD/",
    ":79:/ERUR/",
    ":79:/SRUR/",
    ":79:/ICPS/",
    ":79:/UCRA/",
    ":79:/CNDC/",
    ":79:/IDPS/",
    ":79:/UDRA/",
    ":79:/CNDD/",
    ":79:/IBRK/",
    ":79:/SCIR/",
    ":79:/UDES/",
    ":79:/STAK/",
    ":79:/EREG/",
    ":79:/TREG/",
    ":79:/SRES/",
    ":79:/CRRS/",
    ":79:/SVAL/",
    ":79:/CBDR/",
    ":79:/CTXT/",
    ":79:/ECET/",
    ":79:/UCTR/",
    ":79:/CBDS/",
    ":79:/NRUR/",
    ":79:/CCLN/",
    ":79:/FDMT/",
    ":79:/VG1U/",
    ":79:/VG2U/",
    ":79:/UCPR/",
    ":79:/UDPR/",
    ":79:/VCSQ/",
    ":79:/CIVT/",
    ":79:/MINV/",
    ":79:/ALN1/",
    ":79:/ALN2/",
    ":79:/ALN3/",
    ":79:/ALN4/",
    ":79:/ALN5/",
    ":79:/APCD/",
    ":79:/ACTY/",
    ":79:/IPRT/",
    ":79:/FLRM/",
    ":79:/VG1B/",
    ":79:/VG2B/",
    ":79:/IRGS/",
    ":79:/IRBI/",
    ":79:/EISD/",
    ":79:/NRCN/",
    ":79:/VRCQ/",
    ":79:/CRBS/",
    ":79:/NRTR/",
    ":79:/VRQR/",
    ":79:/CTXS/",
    ":79:/ESEL/",
    ":79:/CSCS/",
    ":79:/CSRE/",
    ":79:/FROV/",
    ":79:/CBAS/",
    ":79:/SBRC/",
    ":79:/CARS/",
    ":79:/SARC/",
    ":79:/CFUS/",
    ":79:/SFRC/",
    ":79:/CIRS/",
    ":79:/SIDT/",
    ":79:/ESRD/",
    ":79:/SUPD/",
    ":79:/NCPU/",
    ":79:/IPII/",
    ":79:/UPIF/",
    ":79:/NSRN/",
    ":79:/ILTI/",
    ":79:/ICOP/",
    ":79:/VOGC/",
    ":79:/DSHN/",
    ":79:/CTVB/",
    ":79:/VHDG/",
    ":79:/VSIR/",
    ":79:/VGDP/",
    ":79:/VTCD/",
    ":79:/VWHT/",
    ":79:/VWTR/",
    ":79:/VTXR/",
    ":79:/VNTT/",
    ":79:/VSDP/",
    ":79:/VCBF/",
    ":79:/VNDP/",
    ":79:/VCSA/",
    ":79:/VCCF/",
    ":79:/EBGD/",
    ":79:/EBSD/",
    ":79:/VSTP/",
    ":79:/VCGA/",
    ":79:/EESD/",
    ":79:/CTSU/",
    ":79:/DBRF/",
    ":79:/FNGM/",
    ":79:/FNCC/",
    ":79:/CBGC/",
    ":79:/CTRO/",
    ":79:/FSRV/",
    ":79:/USHR/",
    ":79:/ERRD/",
    ":79:/VIRT/",
    ":79:/VRPM/",
    ":79:/FBSB/",
    ":79:/FBII/",
    ":79:/FIDH/",
    ":79:/UTRF/",
    ":79:/TTRD/",
    ":79:/FSPP/",
    ":79:/FIND/",
    ":79:/DPRT/",
    ":79:/CTSS/",
    ":79:/VSTC/",
    ":79:/FNDL/",
    ":79:/RDRE/",
    ":79:/NSDN/",
    ":79:/IOTX/",
    ":79:/IPTX/",
    ":79:/UOTR/",
    ":79:/UPTR/",
    ":79:/CMCI/",
    ":79:/DCML/",
    ":79:/CDCP/",
    ":79:/CTRM/",
    ":79:/NSTI/",
    ":79:/FPTU/",
    ":79:/CSFR/",
    ":79:/IPOT/",
    ":79:/FRSC/",
    ":79:/CBLT/",
    ":79:/DCLR/",
    ":79:/CPTS/",
    ":79:/CCTS/",
    ":79:/CCTT/",
    ":79:/CCMT/",
    ":79:/CPYT/",
    ":79:/SSCH/",
    ":79:/IICD/",
    ":79:/DUC1/",
    ":79:/NSPB/",
    ":79:/NSRP/",
    ":79:/VSAM/",
    ":79:/FFRX/",
    ":79:/UEWA/",
    ":79:/IEWG/",
    ":79:/SBAL/",
    ":79:/VRPB/",
    ":79:/VRTO/",
    ":79:/VRTI/",
    ":79:/VUCB/",
    ":79:/IBNK/",
    ":79:/UCAP/",
    ":79:/IBAC/",
    ":79:/IEAC/",
    ":79:/EVAL/",
    ":79:/IMBI/",
    ":79:/IBRM/",
    ":79:/VCRV/",
    ":79:/V12T/",
    ":79:/EGBD/",
    ":79:/DSEA/",
    ":79:/INRG/",
    ":79:/FNDR/",
    ":79:/ESSD/",
    ":79:/ESED/",
    ":79:/FSTA/",
    ":79:/FDVA/",
    ":79:/FRUR/",
    ":79:/VSOP/",
    ":79:/VNBP/",
    ":79:/VNOP/",
    ":79:/CSCI/",
    ":79:/SBPT/",
    ":79:/SSCP/",
    ":79:/SNPR/",
    ":79:/FSSE/",
    ":79:/NBDP/",
    ":79:/CSTC/",
    ":79:/CSMC/",
    ":79:/RSDR/",
    ":79:/CSHG/",
    ":79:/CSTR/",
    ":79:/CDRT/",
    ":79:/CPRI/",
    ":79:/VSTM/",
    ":79:/VMSQ/",
    ":79:/VNTS/",
    ":79:/VNTR/",
    ":79:/FWBL/",
    ":79:/FESR/",
    ":79:/CSCT/",
    ":79:/ELSD/",
    ":79:/VUOT/",
    ":79:/CCSD/",
    ":79:/CUON/",
    ":79:/IINI/",
    ":79:/VNAI/",
    ":79:/VNAU/",
    ":79:/VPAI/",
    ":79:/EDOI/",
    ":79:/EFPD/",
    ":79:/CPFQ/",
    ":79:/ECLD/",
    ":79:/FDPL/",
    ":79:/FCIS/",
    ":79:/VSPD/",
    ":79:/ELDT/",
    ":79:/FIDB/",
    ":79:/CMSC/",
    ":79:/CTXC/",
    ":79:/FNPR/",
    ":79:/VMTA/",
    ":79:/FRPI/",
    ":79:/CCBG/",
    ":79:/FASN/",
    ":79:/FADI/",
    ":79:/IAAI/",
    ":79:/CEOQ/",
    ":79:/CCOQ/",
    ":79:/UMMR/",
    ":79:/IPIS/",
    ":79:/ISEI/",
    ":79:/IISA/",
    ":79:/INIA/",
    ":79:/IPAI/",
    ":79:/INPA/",
    ":79:/CINT/",
    ":79:/EAMD/",
    ":79:/EPPD/",
    ":79:/FEAR/",
    ":79:/CDCC/",
    ":79:/DGUA/",
    ":79:/FLCD/",
    ":79:/FPDC/",
    ":79:/FEAW/",
    ":79:/COSD/",
    ":79:/IPRP/",
    ":79:/INPP/",
    ":79:/CRTT/",
    ":79:/CNRT/",
    ":79:/FOIA/",
    ":79:/IILE/",
    ":79:/CILS/",
    ":79:/CICN/",
    ":79:/CCOL/",
    ":79:/CCSY/",
    ":79:/CCPC/",
    ":79:/CPRO/",
    ":79:/VCBP/",
    ":79:/SCBP/",
    ":79:/VCOP/",
    ":79:/SCOP/",
    ":79:/VACI/",
    ":79:/SACI/",
    ":79:/VNCB/",
    ":79:/VNCO/",
    ":79:/VNAC/",
    ":79:/FBRQ/",
    ":79:/ISTI/",
    ":79:/UCAN/",
    ":79:/VBNR/",
    ":79:/VSTQ/",
    ":79:/VSTB/",
    ":79:/ICCP/",
    ":79:/ECPD/",
    ":79:/VCSB/",
    ":79:/VCSM/",
    ":79:/VCSO/",
    ":79:/DMMD/",
    ":79:/EAPD/",
    ":79:/CPRT/",
    ":79:/FSTH/",
    ":79:/FCSH/",
    ":79:/MPRT/",
    ":79:/APL1/",
    ":79:/APL2/",
    ":79:/APL3/",
    ":79:/APL4/",
    ":79:/APL5/",
    ":79:/APPC/",
    ":79:/APCY/",
    ":79:/MPSN/",
    ":79:/CPRS/",
    ":79:/VLLT/",
    ":79:/VLPN/",
    ":79:/FSTO/",
    ":79:/IRGL/",
    ":79:/FMKT/",
    ":79:/FTOL/",
    ":79:/FSTP/",
    ":79:/FCBC/",
    ":79:/CDPC/",
    ":79:/FPCO/",
    ":79:/IDMA/",
    ":79:/MCMC/",
    ":79:/FSNP/",
    ":79:/FDVM/",
    ":79:/IRFI/",
    ":79:/CRFC/",
    ":79:/CCRD/",
    ":79:/FNSO/",
    ":79:/CSGT/",
    ":79:/FUTM/",
    ":79:/IPLI/",
    ":79:/CPLS/",
    ":79:/CPCN/",
    ":79:/INPI/",
    ":79:/CNPS/",
    ":79:/FCUS/",
    ":79:/ICSI/",
    ":79:/ISFI/",
    ":79:/CTDC/",
    ":79:/ISPI/",
    ":79:/CTFP/",
    ":79:/IDFI/",
    ":79:/CHCI/",
    ":79:/ICLM/",
    ":79:/INCM/",
    ":79:/FTIA/",
    ":79:/CCCS/",
    ":79:/ITPI/",
    ":79:/CTPS/",
    ":79:/IMII/",
    ":79:/MMIN/",
    ":79:/CMIS/",
    ":79:/CMAX/",
    ":79:/DMAD/",
    ":79:/CMAC/",
    ":79:/CMAT/",
    ":79:/INBK/",
    ":79:/UNCP/",
    ":79:/CMAS/",
    ":79:/EADD/",
    ":79:/CADS/",
    ":79:/CADF/",
    ":79:/FNRI/",
    ":79:/FSCI/",
    ":79:/FNSC/",
    ":79:/CCAY/",
    ":79:/CDIP/",
    ":79:/FOIS/",
    ":79:/CDND/",
    ":79:/ISNP/",
    ":79:/IVSP/",
    ":79:/INVS/",
    ":79:/CMVO/",
    ":79:/FAPT/",
    ":79:/VMSP/",
    ":79:/VSCL/",
    ":79:/VUSL/",
    ":79:/VCUR/",
    ":79:/VRPV/",
    ":79:/CCPS/",
    ":79:/EEFF/",
    ":79:/VMSV/",
    ":79:/VRPL/",
    ":79:/ESEL/",
    ":79:/VHDR/",
    ":79:/SCPP/",
    ":79:/DCMA/",
    ":79:/FPTA/",
    ":79:/CCMS/",
    ":79:/SCHP/",
    ":79:/VDCP/",
    ":79:/VCCP/",
    ":79:/ICOB/",
    ":79:/VMDS/",
    ":79:/VMCS/",
    ":79:/VUDS/",
    ":79:/VUCS/",
    ":79:/FUAC/",
    ":79:/VMDC/",
    ":79:/VMCC/",
    ":79:/VUDC/",
    ":79:/VUCC/",
    ":79:/CSDC/",
    ":79:/CCDC/",
    ":79:/IDBV/",
    ":79:/UDBV/",
    ":79:/CDBC/",
    ":79:/FDCL/",
    ":79:/VDVS/",
    ":79:/VDTV/",
    ":79:/VDTC/",
    ":79:/VDBI/",
    ":79:/CICP/",
    ":79:/ERET/",
    ":79:/FMTM/",
    ":79:/FABH/",
    ":79:/CDVS/",
    ":79:/CDRC/",
    ":79:/CGOT/",
    ":79:/CDPS/",
    ":79:/TVAL/",
    ":79:/VTSV/",
    ":79:/VCSV/",
    ":79:/VUSV/",
    ":79:/VASV/",
    ":79:/VAVB/",
    ":79:/NSTL/",
    ":79:/CEXR/",
    ":79:/ESDF/",
    ":79:/ESDO/",
    ":79:/FSIT/",
    ":79:/VCMV/",
    ":79:/VBVS/",
    ":79:/VLEV/",
    ":79:/VBCD/",
    ":79:/VNBV/",
    ":79:/VNCN/",
    ":79:/ITRN/",
    ":79:/CFRT/",
    ":79:/CTRP/",
    ":79:/ECDT/",
    ":79:/EFTD/",
    ":79:/TFTT/",
    ":79:/CFBS/",
    ":79:/CTCP/",
    ":79:/IIST/",
    ":79:/CIIT/",
    ":79:/DINS/",
    ":79:/IUII/",
    ":79:/CFIT/",
    ":79:/EMED/",
    ":79:/CDRV/",
    ":79:/CPCI/",
    ":79:/VSTK/",
    ":79:/NPMX/",
    ":79:/VUTP/",
    ":79:/CPNT/",
    ":79:/VFQY/",
    ":79:/DCPC/",
    ":79:/CCUC/",
    ":79:/IVNI/",
    ":79:/DCLC/",
    ":79:/CCLT/",
    ":79:/DBCS/",
    ":79:/DSCS/",
    ":79:/VTRP/",
    ":79:/DBCH/",
    ":79:/DSCH/",
    ":79:/ICSB/",
    ":79:/DRVE/",
    ":79:/CFCC/",
    ":79:/TFCT/",
    ":79:/CCAT/",
    ":79:/IRCA/",
    ":79:/ESXD/",
    ":79:/EREC/",
    ":79:/CCAS/",
    ":79:/FGNC/",
    ":79:/DCAC/",
    ":79:/DCA2/",
    ":79:/DCA3/",
    ":79:/DCA4/",
    ":79:/FSTF/",
    ":79:/NCAO/",
    ":79:/CBNT/",
    ":79:/IBSC/",
    ":79:/VBPC/",
    ":79:/IASL/",
    ":79:/COST/",
    ":79:/NMON/",
    ":79:/ETFD/",
    ":79:/ELAD/",
    ":79:/TLAT/",
    ":79:/CMVI/",
    ":79:/CDVT/",
    ":79:/CGON/",
    ":79:/UCAR/",
    ":79:/FCTE/",
    ":79:/CETT/",
    ":79:/FWDE/",
    ":79:/CCDT/",
    ":79:/VFTO/",
    ":79:/FATE/",
    ":79:/NDON/",
    ":79:/EFCD/",
    ":79:/ESCD/",
    ":79:/EFLC/",
    ":79:/ELPS/",
    ":79:/EUCD/",
    ":79:/EWUC/",
    ":79:/ECPS/",
    ":79:/ECPE/",
    ":79:/ELCI/",
    ":79:/TLCI/",
    ":79:/EMDD/",
    ":79:/TMDD/",
    ":79:/ILCI/",
    ":79:/ULCN/",
    ":79:/CELF/",
    ":79:/FFPI/",
    ":79:/ILWP/",
    ":79:/ESEP/",
    ":79:/ELPD/",
    ":79:/FSEL/",
    ":79:/CDPT/",
    ":79:/FSKT/",
    ":79:/NCPO/",
    ":79:/FCST/",
    ":79:/CTCO/",
    ":79:/IDVE/",
    ":79:/UDER/",
    ":79:/FEVG/",
    ":79:/CDTT/",
    ":79:/NNOS/",
    ":79:/FNCE/",
    ":79:/CDRS/",
    ":79:/DCTD/",
    ":79:/CDVE/",
    ":79:/CERR/",
    ":79:/DERN/",
    ":79:/SLAT/",
    ":79:/IARN/",
    ":79:/DIMR/",
    ":79:/CMGT/",
    ":79:/DMT1/",
    ":79:/DMT2/",
    ":79:/DMT3/",
    ":79:/DMT4/",
    ":79:/ALOM/",
    ":79:/ALO2/",
    ":79:/ALO3/",
    ":79:/ALO4/",
    ":79:/MINA/",
    ":79:/IIAI/",
    ":79:/VRHD/",
    ":79:/VRET/",
    ":79:/EMTG/",
    ":79:/TTOM/",
    ":79:/EETT/",
    ":79:/TETT/",
    ":79:/ELTA/",
    ":79:/TLTA/",
    ":79:/CMTG/",
    ":79:/FFVA/",
    ":79:/FAVA/",
    ":79:/FDVT/",
    ":79:/FVWA/",
    ":79:/CPME/",
    ":79:/ENOD/",
    ":79:/TNOT/",
    ":79:/EVOD/",
    ":79:/TVOT/",
    ":79:/CPXA/",
    ":79:/DPAD/",
    ":79:/DPA2/",
    ":79:/DPA3/",
    ":79:/IRNM/",
    ":79:/CRSJ/",
    ":79:/CRMT/",
    ":79:/DRS1/",
    ":79:/DRS2/",
    ":79:/DRS3/",
    ":79:/DRS4/",
    ":79:/DRS5/",
    ":79:/CSBB/",
    ":79:/CRLS/",
    ":79:/CRVO/",
    ":79:/CVTT/",
    ":79:/DREU/",
    ":79:/DMDD/",
    ":79:/EMFD/",
    ":79:/TMFT/",
    ":79:/CRSR/",
    ":79:/NTVF/",
    ":79:/NTVA/",
    ":79:/NTVW/",
    ":79:/FECR/",
    ":79:/MSNA/",
    ":79:/ISLI/",
    ":79:/ISNI/",
    ":79:/CPIS/",
    ":79:/SOIT/",
    ":79:/CIAS/",
    ":79:/SART/",
    ":79:/SMVR/",
    ":79:/SVRT/",
    ":79:/MSTP/",
    ":79:/CMOC/",
    ":79:/VQTF/",
    ":79:/VTHF/",
    ":79:/VQTA/",
    ":79:/VTHA/",
    ":79:/VQTW/",
    ":79:/VTHW/",
    ":79:/VQTD/",
    ":79:/VTHD/",
    ":79:/VQAB/",
    ":79:/VTAB/",
    ":79:/VQAM/",
    ":79:/VTAM/",
    ":79:/VQTB/",
    ":79:/VTHB/",
    ":79:/VQTC/",
    ":79:/VTHC/",
    ":79:/VQNA/",
    ":79:/VTNA/",
    ":79:/VQ1Y/",
    ":79:/VT1Y/",
    ":79:/VQ2Y/",
    ":79:/VT2Y/",
    ":79:/VQ3Y/",
    ":79:/VT3Y/",
    ":79:/VQWM/",
    ":79:/VTWM/",
    ":79:/FRSW/",
    ":18A:",
    ":20:",
    ":23:",
    ":26E:",
    ":31C:",
    ":31F:",
    ":31P:",
    ":31X:",
    ":32B:",
    ":32E:",
    ":33B:",
    ":35A:",
    ":35B:",
    ":35E:",
    ":35F:",
    ":36:",
    ":37J:",
    ":37L:",
    ":60B:",
    ":64:",
    ":67A:",
    ":83C:"
  ]

  @sub_types [
    "ZHDR",
    "ZTLR",
    "FSEQ",
    "FSEP",
    "FSPQ",
    "FSPP",
    "FSFQ",
    "FSFP",
    "FXSQ",
    "FXSP",
    "FSDQ",
    "FSDP",
    "FXRQ",
    "FXRP",
    "FCPQ",
    "FCPP",
    "FIIQ",
    "FIIP",
    "FMIN",
    "FMIA",
    "FMID",
    "FMIQ",
    "FMIP",
    "GPAN",
    "GPAD",
    "GPAQ",
    "GPAP",
    "GPTQ",
    "GPTP",
    "GPVQ",
    "GPRQ",
    "GPRP",
    "GPAA",
    "GTSQ",
    "GTSP",
    "GCCQ",
    "GCCP",
    "QSPQ",
    "QSPP",
    "GTPQ",
    "GTPP",
    "GIRQ",
    "GIRP",
    "GIEQ",
    "GIEP",
    "IMAN",
    "IMAA",
    "IMAD",
    "IMAQ",
    "IMAP",
    "IMRQ",
    "IMRP",
    "IDIQ",
    "IDIP",
    "IDIA",
    "INOQ",
    "INOP",
    "INOA",
    "IVOA",
    "IVOQ",
    "IVOP",
    "KVAQ",
    "KVAP",
    "IASQ",
    "IASP",
    "IASA",
    "JCPN",
    "JCPA",
    "JCPD",
    "JCBD",
    "JCPQ",
    "JCPP",
    "JCSA",
    "JCUQ",
    "JCUP",
    "JCMN",
    "JCMA",
    "JCMQ",
    "JCMP",
    "KCAQ",
    "KCAP",
    "ACON",
    "ACOD",
    "ACOQ",
    "ACOP",
    "KMAN",
    "KMAA",
    "KMAD",
    "KMAQ",
    "KMAP",
    "KMRA",
    "KMRQ",
    "KMRP",
    "KPIN",
    "KPIA",
    "KPID",
    "KPIP",
    "KPIQ",
    "KPHQ",
    "KPSQ",
    "KPSP",
    "KAHQ",
    "KAHP",
    "KPAQ",
    "KVCN",
    "KVCA",
    "KVCP",
    "KVCQ",
    "KMIN",
    "KMIA",
    "KMID",
    "KMIQ",
    "KMIP",
    "KMHQ",
    "KMHP",
    "ADVN",
    "AATN",
    "ACDN",
    "ALNN",
    "ARAN",
    "ASDN",
    "ASWN",
    "ATEN",
    "AFEN",
    "AUSN",
    "ARTN",
    "AXDN",
    "ARCN",
    "ASTN",
    "AESN",
    "ARPN",
    "ASBN",
    "APYN",
    "ATXA",
    "ATXD",
    "ATXP",
    "ATSQ",
    "ATXQ",
    "ATHQ",
    "ATSP",
    "ASMQ",
    "ASMP",
    "AFTQ",
    "AFTP",
    "NDDN",
    "NDDA",
    "NDDD",
    "NDDQ",
    "NDDP",
    "NSDQ",
    "NSDP",
    "NVTQ",
    "NVTP",
    "NVDQ",
    "NVDP",
    "NTAN",
    "NTAA",
    "NTAQ",
    "NTAP",
    "NTTQ",
    "NTTP",
    "ASCN",
    "ASCD",
    "ABAN",
    "ACXQ",
    "ACXP",
    "ATMQ",
    "ATMP",
    "AEAN",
    "AEAD",
    "AVCA",
    "CCPQ",
    "CCPP",
    "CMPQ",
    "CMPP",
    "CBPQ",
    "CBPP",
    "EBPQ",
    "EBPP",
    "ECPQ",
    "ECPP",
    "BSBQ",
    "BSBP",
    "BEBQ",
    "BEBP",
    "BSRQ",
    "BSRP",
    "BCBQ",
    "BCBP",
    "BSCQ",
    "BSCP",
    "DSPQ",
    "DSPP",
    "DEPQ",
    "DEPP",
    "AOCQ",
    "AOCP",
    "BRBQ",
    "BRBP",
    "KVSQ",
    "KVSP",
    "BFGQ",
    "BFGP",
    "BOSQ",
    "BOSP",
    "BOCQ",
    "BOCP",
    "AOTQ",
    "AOTP",
    "AUTQ",
    "AUTP",
    "LRRA",
    "LRRQ",
    "LSDP",
    "LSWP",
    "LPPP",
    "LCRP",
    "LRAP",
    "LSTP",
    "LSRP",
    "MRSQ",
    "MRAQ",
    "MRCQ",
    "MRXQ",
    "AUBN",
    "AUBD",
    "AUBQ",
    "AUBP",
    "ABTQ",
    "ABTP",
    "FSRQ",
    "FSRP",
    "QFCQ",
    "OFTQ",
    "OFTP",
    "OFNP",
    "OFIQ",
    "OAKP",
    "ONKP",
    "HIDA",
    "HIAA",
    "HPIA",
    "ATRQ",
    "ATRP",
    "ATRD",
    "ARSQ",
    "ARSP",
    "ZZZZ"
  ]

  # --- Primitive component generators ---

  def mode_gen, do: member_of(Map.keys(Types.modes()))
  def crrs_gen, do: member_of(Map.keys(CT0018.registration_request_statuses()))
  def cbdr_gen, do: member_of(Map.keys(CT0018.bad_delivery_reasons()))
  def cbds_gen, do: member_of(Map.keys(CT0018.bad_delivery_statuses()))
  def ccln_gen, do: member_of(Map.keys(CT0018.counter_locations()))
  def civt_gen, do: member_of(Map.keys(CT0018.investor_types()))
  def ctxt_gen, do: member_of(Map.keys(CT0018.transaction_types()))
  def crbs_gen, do: member_of(Map.keys(CT0221.reg_batch_statuses()))
  def ctxs_gen, do: member_of(Map.keys(ABTP.transaction_statuses()))
  def cscs_gen, do: member_of(Map.keys(FSRP.security_statuses()))
  def csre_gen, do: member_of(Map.keys(FSRP.reconciliation_statuses()))
  def cbas_gen, do: member_of(Map.keys(FSRP.balance_recon_statuses()))
  def cars_gen, do: member_of(Map.keys(FSRP.account_recon_statuses()))
  def cfus_gen, do: member_of(Map.keys(FSRP.full_recon_statuses()))
  def cirs_gen, do: member_of(Map.keys(FSRP.intra_day_recon_statuses()))

  def fixed_a(len), do: ascii_string(@upper, len, len)
  def max_an(max), do: ascii_string(@upper_alnum, 1, max)

  def max_n(max) do
    bind(integer(1..max), fn len ->
      map(ascii_string(@digits, len, len), fn s -> {s, String.to_integer(s)} end)
    end)
  end

  def max_s(max) do
    frequency([
      {4, ascii_string(@upper_alnum, 1, max)},
      {1, map(integer(1..max), &String.duplicate(" ", &1))}
    ])
  end

  def nullable_s(max) do
    frequency([
      {3, map(max_s(max), &{&1, &1})},
      {1, constant({"", nil})}
    ])
  end

  def max_x(max) do
    filter(ascii_string(@crest_x, 1, max), &(String.trim(&1) != ""))
  end

  def max_upper_x(max) do
    filter(ascii_string(@crest_upper_x, 1, max), &(String.trim(&1) != ""))
  end

  def max_y(max), do: ascii_string(@crest_y, 1, max)
  def max_upper_y(max), do: ascii_string(@crest_upper_y, 1, max)
  def max_w(max), do: ascii_string(@swift, 1, max)
  def max_upper_w(max), do: ascii_string(@swift_upper, 1, max)

  def max_lower_q(max) do
    filter(ascii_string(@swift, 1, max), fn s ->
      not String.starts_with?(s, "/") and
        not String.ends_with?(s, "/") and
        :binary.match(s, "//") == :nomatch
    end)
  end

  def max_q(max) do
    filter(ascii_string(@swift_upper, 1, max), fn s ->
      not String.starts_with?(s, "/") and
        not String.ends_with?(s, "/") and
        :binary.match(s, "//") == :nomatch
    end)
  end

  def decimal_gen(max \\ 15) do
    bind(integer(1..(max - 1)), fn int_len ->
      max_frac = max - 1 - int_len

      bind(integer(0..max_frac), fn frac_len ->
        tuple(
          {ascii_string(@digits, int_len, int_len), ascii_string(@digits, frac_len, frac_len)}
        )
        |> map(fn {int_part, frac_part} ->
          wire = int_part <> "," <> frac_part

          dec =
            if frac_part == "" do
              Decimal.new(1, String.to_integer(int_part), 0)
            else
              Decimal.new(1, String.to_integer(int_part <> frac_part), -byte_size(frac_part))
            end

          {wire, dec, byte_size(frac_part)}
        end)
      end)
    end)
  end

  def money_gen do
    map(tuple({fixed_a(3), decimal_gen(15)}), fn {ccy, {amt_wire, dec, _}} ->
      {ccy <> amt_wire, %Money{currency: ccy, amount: dec}}
    end)
  end

  def signed_quantity_gen do
    map(tuple({boolean(), decimal_gen(15)}), fn
      {true, {wire, %Decimal{coef: coef, exp: exp}, frac_len}} ->
        {"N" <> wire, Decimal.new(-1, coef, exp), frac_len, -1}

      {false, {wire, dec, frac_len}} ->
        {wire, dec, frac_len, 1}
    end)
  end

  def signed_money_gen do
    map(tuple({fixed_a(3), signed_quantity_gen()}), fn {ccy, {amt_wire, dec, _, _}} ->
      {ccy <> amt_wire, %Money{currency: ccy, amount: dec}}
    end)
  end

  def fixed_decimal_gen(max_int, max_frac) do
    bind(integer(1..max_int), fn int_len ->
      bind(integer(0..max_frac), fn frac_len ->
        tuple(
          {ascii_string(@digits, int_len, int_len), ascii_string(@digits, frac_len, frac_len)}
        )
        |> map(fn {int_part, frac_part} ->
          wire = int_part <> "," <> frac_part

          dec =
            if frac_part == "" do
              Decimal.new(1, String.to_integer(int_part), 0)
            else
              Decimal.new(1, String.to_integer(int_part <> frac_part), -byte_size(frac_part))
            end

          {wire, dec, byte_size(frac_part)}
        end)
      end)
    end)
  end

  def signed_fixed_decimal_gen(max_int, max_frac) do
    map(tuple({boolean(), fixed_decimal_gen(max_int, max_frac)}), fn
      {true, {wire, %Decimal{coef: coef, exp: exp}, frac_len}} ->
        {"N" <> wire, Decimal.new(-1, coef, exp), frac_len, -1}

      {false, {wire, dec, frac_len}} ->
        {wire, dec, frac_len, 1}
    end)
  end

  def isin_gen do
    map(ascii_string(@upper_alnum, 12, 12), fn code -> {"ISIN " <> code, code} end)
  end

  def bic_gen do
    bind(boolean(), fn has_branch? ->
      branch_gen = if has_branch?, do: ascii_string(@upper_alnum, 3, 3), else: constant("")

      map(
        tuple({fixed_a(4), fixed_a(2), ascii_string(@upper_alnum, 2, 2), branch_gen}),
        fn {b, c, l, br} -> b <> c <> l <> br end
      )
    end)
  end

  def date_gen do
    bind(integer(1990..2099), fn y ->
      bind(integer(1..12), fn m ->
        max_d = Date.days_in_month(Date.new!(y, m, 1))

        map(integer(1..max_d), fn d ->
          wire = pad(y, 4) <> pad(m, 2) <> pad(d, 2)
          {wire, Date.new!(y, m, d)}
        end)
      end)
    end)
  end

  def time_gen do
    map(tuple({integer(0..23), integer(0..59), integer(0..59)}), fn {h, m, s} ->
      {pad(h, 2) <> pad(m, 2) <> pad(s, 2), Time.new!(h, m, s)}
    end)
  end

  def timestamp_gen do
    map(tuple({date_gen(), time_gen(), integer(0..999_999)}), fn {{dw, d}, {tw, t}, us} ->
      wire = dw <> tw <> pad(us, 6)
      ndt = NaiveDateTime.new!(d, %{t | microsecond: {us, 6}})
      {wire, ndt}
    end)
  end

  def flag_gen do
    member_of([{"Y", true}, {"N", false}])
  end

  def seq_num_gen do
    map(integer(1..9_999_999), fn n -> {pad(n, 7), n} end)
  end

  # --- Header / Trailer / Message generators (returning {lines, expected_struct}) ---

  def header_gen(response?) do
    split_gen =
      if response? do
        map(tuple({integer(1..999), boolean()}), fn {n, more?} -> {n, more?} end)
      else
        constant(nil)
      end

    map(
      tuple({integer(0..999), mode_gen(), split_gen, seq_num_gen(), bic_gen(), max_upper_x(8)}),
      fn {ver, mode, split, {uftq_w, uftq}, bic, opr} ->
        {split_lines, split_num, more?} =
          case split do
            nil -> {[], nil, nil}
            {n, flag} -> {[":79:/HRSC/#{pad(n, 3)}#{if flag, do: "1", else: "0"}"], n, flag}
          end

        lines =
          [
            ":79:/HSMT/ZHDR",
            ":79:/HVRN/#{pad(ver, 3)}",
            ":79:/HMDE/#{mode}",
            ":79:/HSEQ/00000001"
          ] ++
            split_lines ++
            [
              ":79:/UFTQ/#{uftq_w}",
              ":79:/IUSE/#{bic}",
              ":79:/UOPR/#{opr}"
            ]

        expected = %Header{
          sub_message_type: "ZHDR",
          version: ver,
          mode: mode,
          item_number: 1,
          response_split_number: split_num,
          more_response_files: more?,
          sequence_number: uftq,
          user_id: bic,
          operator_reference: opr
        }

        {lines, expected}
      end
    )
  end

  def trailer_gen(item_number) do
    map(tuple({integer(0..999), mode_gen()}), fn {ver, mode} ->
      lines = [
        ":79:/HSMT/ZTLR",
        ":79:/HVRN/#{pad(ver, 3)}",
        ":79:/HMDE/#{mode}",
        ":79:/HSEQ/#{pad(item_number, 8)}",
        ":79:/NFTC/#{pad(item_number, 8)}"
      ]

      expected = %Trailer{
        sub_message_type: "ZTLR",
        version: ver,
        mode: mode,
        item_number: item_number,
        item_count: item_number
      }

      {lines, expected}
    end)
  end

  def request_message_gen(item_number) do
    one_of([
      template_msg_gen(FSEQ, "FSEQ", [4, 5], :request, :forbidden, item_number),
      template_msg_gen(FSPQ, "FSPQ", [3], :request, :forbidden, item_number),
      template_msg_gen(FSFQ, "FSFQ", [14], :request, :optional, item_number),
      template_msg_gen(FXSQ, "FXSQ", [2], :request, :forbidden, item_number),
      template_msg_gen(FSDQ, "FSDQ", [2], :request, :forbidden, item_number),
      template_msg_gen(FXRQ, "FXRQ", [2], :request, :required, item_number),
      template_msg_gen(FCPQ, "FCPQ", [1], :request, :forbidden, item_number),
      template_msg_gen(FIIQ, "FIIQ", [1], :request, :forbidden, item_number),
      template_msg_gen(
        FMIN,
        "FMIN",
        [3],
        :request,
        :required,
        item_number,
        CT0200.block_configs()
      ),
      template_msg_gen(
        FMIA,
        "FMIA",
        [3],
        :request,
        :required,
        item_number,
        CT0200.block_configs()
      ),
      template_msg_gen(FMID, "FMID", [1], :request, :required, item_number),
      template_msg_gen(FMIQ, "FMIQ", [3], :request, :required, item_number),
      template_msg_gen(
        GPAN,
        "GPAN",
        [6],
        :request,
        :forbidden,
        item_number,
        CT0007.block_configs()
      ),
      template_msg_gen(GPAD, "GPAD", [1], :request, :forbidden, item_number),
      template_msg_gen(GPAQ, "GPAQ", [12], :request, :forbidden, item_number),
      template_msg_gen(GPTQ, "GPTQ", [2], :request, :forbidden, item_number),
      template_msg_gen(GPVQ, "GPVQ", [12], :request, :required, item_number),
      template_msg_gen(GPRQ, "GPRQ", [2], :request, :forbidden, item_number),
      template_msg_gen(
        GPAA,
        "GPAA",
        [2, 3],
        :request,
        :forbidden,
        item_number,
        CT0007.block_configs()
      ),
      template_msg_gen(GTSQ, "GTSQ", [1], :request, :required, item_number),
      template_msg_gen(GCCQ, "GCCQ", [1, 2], :request, :required, item_number),
      template_msg_gen(QSPQ, "QSPQ", [1], :request, :forbidden, item_number),
      template_msg_gen(GTPQ, "GTPQ", [1], :request, :required, item_number),
      template_msg_gen(GIRQ, "GIRQ", [1], :request, :required, item_number),
      template_msg_gen(GIEQ, "GIEQ", [1], :request, :forbidden, item_number),
      template_msg_gen(IMAN, "IMAN", [5], :request, :required, item_number),
      template_msg_gen(IMAA, "IMAA", [5], :request, :required, item_number),
      template_msg_gen(IMAD, "IMAD", [1], :request, :required, item_number),
      template_msg_gen(IMAQ, "IMAQ", [5], :request, :required, item_number),
      template_msg_gen(IMRQ, "IMRQ", [1], :request, :required, item_number),
      template_msg_gen(IDIQ, "IDIQ", [2, 3], :request, :required, item_number),
      template_msg_gen(IDIA, "IDIA", [2, 3], :request, :required, item_number),
      template_msg_gen(INOQ, "INOQ", [2], :request, :required, item_number),
      template_msg_gen(INOA, "INOA", [2], :request, :required, item_number),
      template_msg_gen(IVOA, "IVOA", [1], :request, :required, item_number),
      template_msg_gen(IVOQ, "IVOQ", [1], :request, :required, item_number),
      template_msg_gen(KVAQ, "KVAQ", [1], :request, :required, item_number),
      template_msg_gen(IASQ, "IASQ", [1], :request, :required, item_number),
      template_msg_gen(IASA, "IASA", [1], :request, :required, item_number),
      template_msg_gen(JCPN, "JCPN", [1, 2], :request, :required, item_number),
      template_msg_gen(JCPA, "JCPA", [1, 2], :request, :required, item_number),
      template_msg_gen(JCPD, "JCPD", [1], :request, :required, item_number),
      template_msg_gen(JCBD, "JCBD", [1], :request, :required, item_number),
      template_msg_gen(JCPQ, "JCPQ", [2, 3], :request, :required, item_number),
      template_msg_gen(JCSA, "JCSA", [2], :request, :required, item_number),
      template_msg_gen(JCUQ, "JCUQ", [1], :request, :required, item_number),
      template_msg_gen(JCMN, "JCMN", [1], :request, :required, item_number),
      template_msg_gen(JCMA, "JCMA", [1], :request, :required, item_number),
      template_msg_gen(JCMQ, "JCMQ", [1], :request, :required, item_number),
      template_msg_gen(KCAQ, "KCAQ", [7, 8, 9], :request, :forbidden, item_number),
      template_msg_gen(ACON, "ACON", [1], :request, :required, item_number),
      template_msg_gen(ACOD, "ACOD", [1], :request, :required, item_number),
      template_msg_gen(ACOQ, "ACOQ", [3, 4], :request, :required, item_number),
      template_msg_gen(
        KMAN,
        "KMAN",
        [2, 3],
        :request,
        :required,
        item_number,
        CT0075.block_configs()
      ),
      template_msg_gen(
        KMAA,
        "KMAA",
        [2, 3],
        :request,
        :required,
        item_number,
        CT0075.block_configs()
      ),
      template_msg_gen(KMAD, "KMAD", [1], :request, :required, item_number),
      template_msg_gen(KMAQ, "KMAQ", [2, 3], :request, :forbidden, item_number),
      template_msg_gen(
        KMRA,
        "KMRA",
        [1],
        :request,
        :required,
        item_number,
        CT0075.block_configs()
      ),
      template_msg_gen(KMRQ, "KMRQ", [1], :request, :forbidden, item_number),
      template_msg_gen(
        KPIN,
        "KPIN",
        [1, 2],
        :request,
        :required,
        item_number,
        CT0083.block_configs()
      ),
      template_msg_gen(
        KPIA,
        "KPIA",
        [1, 2],
        :request,
        :required,
        item_number,
        CT0083.block_configs()
      ),
      template_msg_gen(KPID, "KPID", [1], :request, :required, item_number),
      template_msg_gen(
        KPIQ,
        "KPIQ",
        [1, 2],
        :request,
        :required,
        item_number,
        CT0083.block_configs()
      ),
      template_msg_gen(KPHQ, "KPHQ", [1, 2], :request, :required, item_number),
      template_msg_gen(KPSQ, "KPSQ", [1, 2], :request, :required, item_number),
      template_msg_gen(KAHQ, "KAHQ", [1], :request, :required, item_number),
      template_msg_gen(KPAQ, "KPAQ", [1, 2], :request, :required, item_number),
      template_msg_gen(
        KVCN,
        "KVCN",
        [1],
        :request,
        :required,
        item_number,
        CT0083.execution_block_configs()
      ),
      template_msg_gen(
        KVCA,
        "KVCA",
        [1],
        :request,
        :required,
        item_number,
        CT0083.execution_block_configs()
      ),
      template_msg_gen(
        KVCQ,
        "KVCQ",
        [1],
        :request,
        :required,
        item_number,
        CT0083.block_configs()
      ),
      template_msg_gen(KMIN, "KMIN", [1], :request, :required, item_number),
      template_msg_gen(KMIA, "KMIA", [1], :request, :required, item_number),
      template_msg_gen(KMID, "KMID", [1], :request, :required, item_number),
      template_msg_gen(KMIQ, "KMIQ", [1], :request, :required, item_number),
      template_msg_gen(KMHQ, "KMHQ", [1], :request, :required, item_number),
      ct0020_gen(ADVN, "ADVN", [8], :request, item_number),
      ct0020_gen(AATN, "AATN", [7], :request, item_number),
      ct0020_gen(ACDN, "ACDN", [3], :request, item_number),
      ct0020_gen(ALNN, "ALNN", [4], :request, item_number),
      ct0020_gen(ARAN, "ARAN", [1, 2], :request, item_number),
      ct0020_gen(ASDN, "ASDN", [5], :request, item_number),
      ct0020_gen(ASWN, "ASWN", [5], :request, item_number),
      ct0020_gen(ATEN, "ATEN", [1], :request, item_number),
      ct0020_gen(AFEN, "AFEN", [1], :request, item_number),
      ct0020_gen(AUSN, "AUSN", [1], :request, item_number),
      ct0020_gen(ARTN, "ARTN", [4], :request, item_number),
      ct0020_gen(AXDN, "AXDN", [4], :request, item_number),
      ct0020_gen(ARCN, "ARCN", [2], :request, item_number),
      ct0020_gen(ASTN, "ASTN", [2], :request, item_number),
      ct0020_gen(AESN, "AESN", [1], :request, item_number),
      ct0020_gen(ARPN, "ARPN", [2], :request, item_number),
      ct0020_gen(ASBN, "ASBN", [1], :request, item_number),
      ct0020_gen(APYN, "APYN", [1], :request, item_number),
      ct0020_gen(ATXA, "ATXA", [6], :request, item_number),
      ct0020_gen(ATXD, "ATXD", [1], :request, item_number),
      ct0020_gen(ATSQ, "ATSQ", [3], :request, item_number),
      atxq_gen(item_number),
      athq_gen(item_number),
      asmq_gen(item_number),
      aftq_gen(item_number),
      template_msg_gen(
        NDDN,
        "NDDN",
        [7],
        :request,
        :required,
        item_number,
        CT0031.block_configs()
      ),
      template_msg_gen(
        NDDA,
        "NDDA",
        [3],
        :request,
        :required,
        item_number,
        CT0031.block_configs()
      ),
      template_msg_gen(NDDD, "NDDD", [1], :request, :required, item_number),
      template_msg_gen(NDDQ, "NDDQ", [7], :request, :required, item_number),
      template_msg_gen(
        NSDQ,
        "NSDQ",
        [1],
        :request,
        :required,
        item_number,
        CT0031.block_configs()
      ),
      template_msg_gen(NVTQ, "NVTQ", [3, 4], :request, :required, item_number),
      template_msg_gen(NVDQ, "NVDQ", [2, 3], :request, :required, item_number),
      template_msg_gen(NTAN, "NTAN", [1, 2], :request, :required, item_number),
      template_msg_gen(NTAA, "NTAA", [1], :request, :required, item_number),
      template_msg_gen(NTAQ, "NTAQ", [1, 2], :request, :required, item_number),
      template_msg_gen(NTTQ, "NTTQ", [1], :request, :required, item_number),
      ascn_gen(item_number),
      ascd_gen(item_number),
      aban_gen(item_number),
      acxq_gen(item_number),
      atmq_gen(item_number),
      aean_gen(item_number),
      aead_gen(item_number),
      avca_gen(item_number),
      template_msg_gen(CCPQ, "CCPQ", [2], :request, :optional, item_number),
      template_msg_gen(CMPQ, "CMPQ", [2], :request, :required, item_number),
      template_msg_gen(CBPQ, "CBPQ", [1], :request, :required, item_number),
      template_msg_gen(EBPQ, "EBPQ", [2], :request, :required, item_number),
      template_msg_gen(ECPQ, "ECPQ", [1, 2], :request, :required, item_number),
      template_msg_gen(BSBQ, "BSBQ", [3, 4, 5], :request, :optional, item_number),
      template_msg_gen(BEBQ, "BEBQ", [1], :request, :optional, item_number),
      template_msg_gen(BSRQ, "BSRQ", [1], :request, :required, item_number),
      template_msg_gen(BCBQ, "BCBQ", [1], :request, :required, item_number),
      template_msg_gen(BSCQ, "BSCQ", [1], :request, :required, item_number),
      template_msg_gen(DSPQ, "DSPQ", [1, 2], :request, :required, item_number),
      template_msg_gen(DEPQ, "DEPQ", [1], :request, :required, item_number),
      template_msg_gen(AOCQ, "AOCQ", [1], :request, :required, item_number),
      template_msg_gen(BRBQ, "BRBQ", [1], :request, :required, item_number),
      template_msg_gen(KVSQ, "KVSQ", [1], :request, :required, item_number),
      template_msg_gen(BFGQ, "BFGQ", [1], :request, :optional, item_number),
      template_msg_gen(BOSQ, "BOSQ", [1], :request, :required, item_number),
      template_msg_gen(BOCQ, "BOCQ", [1], :request, :required, item_number),
      template_msg_gen(AOTQ, "AOTQ", [1], :request, :required, item_number),
      template_msg_gen(AUTQ, "AUTQ", [1, 2], :request, :required, item_number),
      lrra_gen(item_number),
      lrrq_gen(item_number),
      mrsq_gen(item_number),
      mraq_gen(item_number),
      mrcq_gen(item_number),
      mrxq_gen(item_number),
      aubn_gen(item_number),
      aubd_gen(item_number),
      aubq_gen(item_number),
      abtq_gen(item_number),
      fsrq_gen(item_number),
      template_msg_gen(QFCQ, "QFCQ", [23, 24, 25], :request, :forbidden, item_number),
      oftq_gen(item_number),
      ofiq_gen(item_number),
      hida_gen(item_number),
      hiaa_gen(item_number),
      hpia_gen(item_number),
      template_msg_gen(
        ATRQ,
        "ATRQ",
        [1],
        :request,
        :required,
        item_number,
        CT0212.block_configs()
      ),
      template_msg_gen(ATRD, "ATRD", [1], :request, :required, item_number),
      template_msg_gen(ARSQ, "ARSQ", [1], :request, :required, item_number)
    ])
  end

  def response_message_gen(item_number) do
    one_of([
      template_msg_gen(FSEP, "FSEP", [4], :response, :forbidden, item_number),
      template_msg_gen(FSEP, "FSEP", [5], :response, :optional, item_number),
      template_msg_gen(FSPP, "FSPP", [3], :response, :forbidden, item_number),
      template_msg_gen(FSFP, "FSFP", [14], :response, :optional, item_number),
      template_msg_gen(FXSP, "FXSP", [2], :response, :forbidden, item_number),
      template_msg_gen(FSDP, "FSDP", [2], :response, :forbidden, item_number),
      template_msg_gen(FXRP, "FXRP", [2], :response, :required, item_number),
      template_msg_gen(FCPP, "FCPP", [1], :response, :forbidden, item_number),
      template_msg_gen(FIIP, "FIIP", [1], :response, :forbidden, item_number),
      template_msg_gen(
        FMIP,
        "FMIP",
        [3],
        :response,
        :required,
        item_number,
        CT0200.block_configs()
      ),
      template_msg_gen(
        GPAP,
        "GPAP",
        [12],
        :response,
        :optional,
        item_number,
        CT0007.block_configs()
      ),
      template_msg_gen(GPTP, "GPTP", [2], :response, :forbidden, item_number),
      template_msg_gen(
        GPRP,
        "GPRP",
        [2],
        :response,
        :forbidden,
        item_number,
        CT0007.block_configs()
      ),
      template_msg_gen(GTSP, "GTSP", [1], :response, :required, item_number),
      template_msg_gen(GCCP, "GCCP", [1, 2], :response, :required, item_number),
      template_msg_gen(QSPP, "QSPP", [1], :response, :forbidden, item_number),
      template_msg_gen(GTPP, "GTPP", [1], :response, :required, item_number),
      template_msg_gen(GIRP, "GIRP", [1], :response, :required, item_number),
      template_msg_gen(GIEP, "GIEP", [1], :response, :forbidden, item_number),
      template_msg_gen(IMAP, "IMAP", [5], :response, :required, item_number),
      template_msg_gen(IMRP, "IMRP", [1], :response, :required, item_number),
      template_msg_gen(IDIP, "IDIP", [2, 3], :response, :required, item_number),
      template_msg_gen(INOP, "INOP", [2], :response, :required, item_number),
      template_msg_gen(IVOP, "IVOP", [1], :response, :required, item_number),
      template_msg_gen(KVAP, "KVAP", [1], :response, :required, item_number),
      template_msg_gen(IASP, "IASP", [1], :response, :required, item_number),
      template_msg_gen(JCPP, "JCPP", [2, 3], :response, :required, item_number),
      template_msg_gen(JCUP, "JCUP", [1], :response, :required, item_number),
      template_msg_gen(JCMP, "JCMP", [1], :response, :required, item_number),
      template_msg_gen(
        KCAP,
        "KCAP",
        [7, 8, 9],
        :response,
        :forbidden,
        item_number,
        CT0002.block_configs()
      ),
      template_msg_gen(ACOP, "ACOP", [3, 4], :response, :required, item_number),
      template_msg_gen(
        KMAP,
        "KMAP",
        [2, 3],
        :response,
        :forbidden,
        item_number,
        CT0075.block_configs()
      ),
      template_msg_gen(
        KMRP,
        "KMRP",
        [1],
        :response,
        :forbidden,
        item_number,
        CT0075.block_configs()
      ),
      template_msg_gen(
        KPIP,
        "KPIP",
        [1, 2],
        :response,
        :required,
        item_number,
        CT0083.block_configs()
      ),
      template_msg_gen(KPSP, "KPSP", [1, 2], :response, :required, item_number),
      template_msg_gen(KAHP, "KAHP", [1], :response, :required, item_number),
      template_msg_gen(
        KVCP,
        "KVCP",
        [1],
        :response,
        :required,
        item_number,
        CT0083.execution_block_configs()
      ),
      template_msg_gen(KMIP, "KMIP", [1], :response, :required, item_number),
      template_msg_gen(KMHP, "KMHP", [1], :response, :required, item_number),
      ct0020_gen(ATXP, "ATXP", [18], :response, item_number),
      atsp_gen(item_number),
      asmp_gen(item_number),
      aftp_gen(item_number),
      template_msg_gen(
        NDDP,
        "NDDP",
        [7],
        :response,
        :required,
        item_number,
        CT0031.block_configs()
      ),
      template_msg_gen(
        NSDP,
        "NSDP",
        [1],
        :response,
        :required,
        item_number,
        CT0031.block_configs()
      ),
      template_msg_gen(NVTP, "NVTP", [3, 4], :response, :required, item_number),
      template_msg_gen(NVDP, "NVDP", [2, 3], :response, :required, item_number),
      template_msg_gen(NTAP, "NTAP", [1, 2], :response, :required, item_number),
      template_msg_gen(NTTP, "NTTP", [1], :response, :required, item_number),
      acxp_gen(item_number),
      atmp_gen(item_number),
      template_msg_gen(CCPP, "CCPP", [2], :response, :optional, item_number),
      template_msg_gen(CMPP, "CMPP", [2], :response, :required, item_number),
      template_msg_gen(CBPP, "CBPP", [1], :response, :required, item_number),
      template_msg_gen(EBPP, "EBPP", [2], :response, :required, item_number),
      template_msg_gen(ECPP, "ECPP", [1, 2], :response, :required, item_number),
      template_msg_gen(BSBP, "BSBP", [3, 4, 5], :response, :optional, item_number),
      template_msg_gen(BEBP, "BEBP", [1], :response, :optional, item_number),
      template_msg_gen(BSRP, "BSRP", [1], :response, :required, item_number),
      template_msg_gen(BCBP, "BCBP", [1], :response, :required, item_number),
      template_msg_gen(BSCP, "BSCP", [1], :response, :required, item_number),
      template_msg_gen(DSPP, "DSPP", [1, 2], :response, :required, item_number),
      template_msg_gen(DEPP, "DEPP", [1], :response, :required, item_number),
      template_msg_gen(AOCP, "AOCP", [1], :response, :required, item_number),
      template_msg_gen(BRBP, "BRBP", [1], :response, :required, item_number),
      template_msg_gen(KVSP, "KVSP", [1], :response, :required, item_number),
      template_msg_gen(BFGP, "BFGP", [1], :response, :optional, item_number),
      template_msg_gen(BOSP, "BOSP", [1], :response, :required, item_number),
      template_msg_gen(BOCP, "BOCP", [1], :response, :required, item_number),
      template_msg_gen(AOTP, "AOTP", [1], :response, :required, item_number),
      template_msg_gen(AUTP, "AUTP", [1, 2], :response, :required, item_number),
      lppp_gen(item_number),
      lsdp_gen(item_number),
      lswp_gen(item_number),
      lcrp_gen(item_number),
      lrap_gen(item_number),
      lstp_gen(item_number),
      lsrp_gen(item_number),
      aubp_gen(item_number),
      abtp_gen(item_number),
      fsrp_gen(item_number),
      oftp_gen(item_number),
      ofnp_gen(item_number),
      oakp_gen(item_number),
      onkp_gen(item_number),
      template_msg_gen(
        ATRP,
        "ATRP",
        [1],
        :response,
        :required,
        item_number,
        CT0212.block_configs()
      ),
      template_msg_gen(ARSP, "ARSP", [1], :response, :required, item_number)
    ])
  end

  def any_message_gen(item_number \\ 2) do
    one_of([request_message_gen(item_number), response_message_gen(item_number)])
  end

  def valid_file_gen do
    bind(boolean(), fn response? ->
      bind(integer(1..6), fn count ->
        msg_gens =
          for idx <- 2..(count + 1) do
            if response?, do: response_message_gen(idx), else: request_message_gen(idx)
          end

        map(
          tuple({header_gen(response?), fixed_list(msg_gens), trailer_gen(count + 2)}),
          fn {{h_lines, h_exp}, msgs, {t_lines, t_exp}} ->
            m_lines = Enum.flat_map(msgs, &elem(&1, 0))
            m_exps = Enum.map(msgs, &elem(&1, 1))
            raw = Enum.join(h_lines ++ m_lines ++ t_lines, "\r\n") <> "\r\n"

            {raw, %FtDexParser.File{header: h_exp, messages: m_exps, trailer: t_exp}}
          end
        )
      end)
    end)
  end

  # --- Individual message generators ---

  defp crest_header_gen(type, versions, direction, participant_mode, item_number) do
    rsq_gen = if direction == :response, do: integer(0..99_999_999), else: constant(nil)

    part_gen =
      case participant_mode do
        :required -> tuple({max_an(5), max_an(5)})
        :forbidden -> constant(nil)
        :optional -> one_of([constant(nil), tuple({max_an(5), max_an(5)})])
      end

    map(tuple({member_of(versions), mode_gen(), rsq_gen, part_gen}), fn {ver, mode, rsq, part} ->
      {fpi, dpi, part_lines} =
        case part do
          nil -> {nil, nil, []}
          {f, d} -> {f, d, [":79:/HFPI/#{f}", ":79:/HDPI/#{d}"]}
        end

      rsq_lines = if is_nil(rsq), do: [], else: [":79:/HRSQ/#{pad(rsq, 8)}"]

      lines =
        [
          ":79:/HSMT/#{type}",
          ":79:/HVRN/#{pad(ver, 3)}",
          ":79:/HMDE/#{mode}",
          ":79:/HSEQ/#{pad(item_number, 8)}"
        ] ++ rsq_lines ++ part_lines

      header = %CrestHeader{
        sub_message_type: type,
        version: ver,
        mode: mode,
        item_number: item_number,
        item_response_number: rsq,
        function_participant_id: fpi,
        data_participant_id: dpi
      }

      {lines, header}
    end)
  end

  defp lrra_gen(item_number) do
    map(
      tuple({
        crest_header_gen("LRRA", [1], :request, :required, item_number),
        max_an(16),
        isin_gen(),
        max_n(4),
        opt(date_gen()),
        opt(time_gen()),
        opt(cbdr_gen())
      }),
      fn {{h_lines, hdr}, itxn, {isin_w, isin}, {nrrd_w, nrrd}, ereg, treg, cbdr} ->
        {b_lines, attrs} =
          build_fields([
            {:req, ":79:/ITXN/", :transaction_id, itxn, itxn},
            {:req, ":35B:", :isin, isin_w, isin},
            {:req, ":79:/NRRD/", :registration_request_drop_number, nrrd_w, nrrd},
            {:opt_pair, ":79:/EREG/", :registered_date, ereg},
            {:opt_pair, ":79:/TREG/", :registered_time, treg},
            {:opt, ":79:/CBDR/", :bad_delivery_reason, cbdr}
          ])

        {h_lines ++ b_lines, struct!(LRRA, Map.put(attrs, :header, hdr))}
      end
    )
  end

  defp lrrq_gen(item_number) do
    map(
      tuple({
        crest_header_gen("LRRQ", [1, 2], :request, :required, item_number),
        opt(date_gen()),
        crrs_gen()
      }),
      fn {{h_lines, hdr}, erur, crrs} ->
        {b_lines, attrs} =
          build_fields([
            {:opt_pair, ":79:/ERUR/", :rur_available_date, erur},
            {:req, ":79:/CRRS/", :registration_request_status, crrs, crrs}
          ])

        {h_lines ++ b_lines, struct!(LRRQ, Map.put(attrs, :header, hdr))}
      end
    )
  end

  defp lppp_gen(item_number) do
    bind(crest_header_gen("LPPP", [1, 2], :response, :required, item_number), fn {h_lines, hdr} ->
      v2? = hdr.version == 2

      fixed_list([
        max_an(16),
        isin_gen(),
        max_n(4),
        timestamp_gen(),
        max_an(5),
        nullable_s(8),
        opt(fixed_a(2)),
        max_an(5),
        nullable_s(8),
        opt(fixed_a(2)),
        decimal_gen(15),
        opt(money_gen()),
        opt(max_an(5)),
        opt(timestamp_gen()),
        if(v2?, do: opt(max_q(16)), else: constant(nil)),
        timestamp_gen(),
        opt(date_gen()),
        opt(time_gen()),
        opt(timestamp_gen()),
        crrs_gen(),
        timestamp_gen(),
        opt(cbdr_gen()),
        ctxt_gen(),
        opt(cbds_gen()),
        if(v2?, do: opt(decimal_gen(15)), else: constant(nil)),
        if(v2?, do: opt(decimal_gen(15)), else: constant(nil)),
        if(v2?, do: opt(max_q(16)), else: constant(nil)),
        if(v2?, do: opt(max_q(16)), else: constant(nil))
      ])
      |> map(fn [
                  itxn,
                  {isin_w, isin},
                  {nrrd_w, nrrd},
                  {srur_w, srur},
                  icps,
                  {ucra_w, ucra},
                  cndc,
                  idps,
                  {udra_w, udra},
                  cndd,
                  {qty_w, qty, _},
                  cons,
                  ibrk,
                  scir,
                  tx_ref,
                  {stak_w, stak},
                  ereg,
                  treg,
                  sres,
                  crrs,
                  {sval_w, sval},
                  cbdr,
                  ctxt,
                  cbds,
                  vg1u,
                  vg2u,
                  ucpr,
                  udpr
                ] ->
        {b_lines, attrs} =
          build_fields([
            {:req, ":79:/ITXN/", :transaction_id, itxn, itxn},
            {:req, ":35B:", :isin, isin_w, isin},
            {:req, ":79:/NRRD/", :registration_request_drop_number, nrrd_w, nrrd},
            {:req, ":79:/SRUR/", :rur_available_timestamp, srur_w, srur},
            {:req, ":79:/ICPS/", :credit_party_stock_id, icps, icps},
            {:req, ":79:/UCRA/", :credit_account_id, ucra_w, ucra},
            {:opt, ":79:/CNDC/", :credit_nationality_declaration, cndc},
            {:req, ":79:/IDPS/", :debit_party_stock_id, idps, idps},
            {:req, ":79:/UDRA/", :debit_account_id, udra_w, udra},
            {:opt, ":79:/CNDD/", :debit_nationality_declaration, cndd},
            {:req, ":35A:", :quantity, qty_w, qty},
            {:opt_pair, ":32B:", :consideration, cons},
            {:opt, ":79:/IBRK/", :broker_id, ibrk},
            {:opt_pair, ":79:/SCIR/", :settled_by_circles_timestamp, scir},
            {:opt, ":20:", :transaction_reference, tx_ref},
            {:req, ":79:/STAK/", :taken_timestamp, stak_w, stak},
            {:opt_pair, ":79:/EREG/", :registered_date, ereg},
            {:opt_pair, ":79:/TREG/", :registered_time, treg},
            {:opt_pair, ":79:/SRES/", :responded_timestamp, sres},
            {:req, ":79:/CRRS/", :registration_request_status, crrs, crrs},
            {:req, ":79:/SVAL/", :value_timestamp, sval_w, sval},
            {:opt, ":79:/CBDR/", :bad_delivery_reason, cbdr},
            {:req, ":79:/CTXT/", :transaction_type, ctxt, ctxt},
            {:opt, ":79:/CBDS/", :bad_delivery_status, cbds},
            {:opt_dec, ":79:/VG1U/", :group_1_units, vg1u},
            {:opt_dec, ":79:/VG2U/", :group_2_units, vg2u},
            {:opt, ":79:/UCPR/", :credit_party_transaction_reference, ucpr},
            {:opt, ":79:/UDPR/", :debit_party_transaction_reference, udpr}
          ])

        {h_lines ++ b_lines, struct!(LPPP, Map.put(attrs, :header, hdr))}
      end)
    end)
  end

  defp lsdp_gen(item_number) do
    fixed_list([
      crest_header_gen("LSDP", [1], :response, :required, item_number),
      max_an(16),
      isin_gen(),
      max_n(4),
      timestamp_gen(),
      max_an(5),
      nullable_s(8),
      opt(fixed_a(2)),
      opt(fixed_a(2)),
      decimal_gen(15),
      opt(max_an(5)),
      max_s(8),
      max_q(16),
      timestamp_gen(),
      opt(date_gen()),
      opt(time_gen()),
      opt(timestamp_gen()),
      crrs_gen(),
      opt(timestamp_gen()),
      opt(cbdr_gen()),
      opt(date_gen()),
      opt(max_x(20)),
      opt(cbds_gen()),
      ccln_gen(),
      flag_gen(),
      list_of(certificate_gen(), min_length: 0, max_length: 5),
      list_of(decimal_gen(15), min_length: 0, max_length: 5),
      list_of(investor_gen(), min_length: 1, max_length: 4)
    ])
    |> map(fn [
                {h_lines, hdr},
                itxn,
                {isin_w, isin},
                {nrrd_w, nrrd},
                {srur_w, srur},
                icps,
                {ucra_w, ucra},
                cndc,
                cndd,
                {qty_w, qty, _},
                ibrk,
                udes,
                tx_ref,
                {stak_w, stak},
                ereg,
                treg,
                sres,
                crrs,
                sval,
                cbdr,
                ecet,
                uctr,
                cbds,
                ccln,
                {fdmt_w, fdmt},
                certs,
                shapes,
                investors
              ] ->
      {b_lines, attrs} =
        build_fields([
          {:req, ":79:/ITXN/", :transaction_id, itxn, itxn},
          {:req, ":35B:", :isin, isin_w, isin},
          {:req, ":79:/NRRD/", :registration_request_drop_number, nrrd_w, nrrd},
          {:req, ":79:/SRUR/", :rur_available_timestamp, srur_w, srur},
          {:req, ":79:/ICPS/", :credit_party_stock_id, icps, icps},
          {:req, ":79:/UCRA/", :credit_account_id, ucra_w, ucra},
          {:opt, ":79:/CNDC/", :credit_nationality_declaration, cndc},
          {:opt, ":79:/CNDD/", :debit_nationality_declaration, cndd},
          {:req, ":35A:", :quantity, qty_w, qty},
          {:opt, ":79:/IBRK/", :broker_id, ibrk},
          {:req, ":79:/UDES/", :designation, udes, udes},
          {:req, ":20:", :transaction_reference, tx_ref, tx_ref},
          {:req, ":79:/STAK/", :taken_timestamp, stak_w, stak},
          {:opt_pair, ":79:/EREG/", :registered_date, ereg},
          {:opt_pair, ":79:/TREG/", :registered_time, treg},
          {:opt_pair, ":79:/SRES/", :responded_timestamp, sres},
          {:req, ":79:/CRRS/", :registration_request_status, crrs, crrs},
          {:opt_pair, ":79:/SVAL/", :value_timestamp, sval},
          {:opt, ":79:/CBDR/", :bad_delivery_reason, cbdr},
          {:opt_pair, ":79:/ECET/", :certification_date, ecet},
          {:opt, ":79:/UCTR/", :certification_reference, uctr},
          {:opt, ":79:/CBDS/", :bad_delivery_status, cbds},
          {:req, ":79:/CCLN/", :counter_location, ccln, ccln},
          {:req, ":79:/FDMT/", :dematerialisation_only, fdmt_w, fdmt}
        ])

      cert_lines = Enum.flat_map(certs, &elem(&1, 0)) ++ [":18A:#{length(certs)}"]

      shape_lines =
        Enum.map(shapes, fn {w, _, _} -> ":79:/VCSQ/#{w}" end) ++ [":18A:#{length(shapes)}"]

      inv_lines = Enum.flat_map(investors, &elem(&1, 0)) ++ [":18A:#{length(investors)}"]

      full_attrs =
        attrs
        |> Map.put(:header, hdr)
        |> Map.put(:stock_deposit_certificates, Enum.map(certs, &elem(&1, 1)))
        |> Map.put(:certificate_shapes, Enum.map(shapes, &elem(&1, 1)))
        |> Map.put(:investor_details, Enum.map(investors, &elem(&1, 1)))

      {h_lines ++ b_lines ++ cert_lines ++ shape_lines ++ inv_lines, struct!(LSDP, full_attrs)}
    end)
  end

  defp lswp_gen(item_number) do
    fixed_list([
      crest_header_gen("LSWP", [1], :response, :required, item_number),
      max_an(16),
      isin_gen(),
      max_n(4),
      timestamp_gen(),
      opt(fixed_a(2)),
      max_an(5),
      nullable_s(8),
      opt(fixed_a(2)),
      decimal_gen(15),
      opt(max_an(5)),
      opt(timestamp_gen()),
      max_s(8),
      timestamp_gen(),
      opt(date_gen()),
      opt(time_gen()),
      opt(timestamp_gen()),
      crrs_gen(),
      timestamp_gen(),
      opt(cbdr_gen()),
      opt(cbds_gen()),
      ccln_gen(),
      list_of(decimal_gen(15), min_length: 0, max_length: 5),
      list_of(investor_gen(), min_length: 1, max_length: 4)
    ])
    |> map(fn [
                {h_lines, hdr},
                itxn,
                {isin_w, isin},
                {nrrd_w, nrrd},
                {srur_w, srur},
                cndc,
                idps,
                {udra_w, udra},
                cndd,
                {qty_w, qty, _},
                ibrk,
                scir,
                udes,
                {stak_w, stak},
                ereg,
                treg,
                sres,
                crrs,
                {sval_w, sval},
                cbdr,
                cbds,
                ccln,
                shapes,
                investors
              ] ->
      {b_lines, attrs} =
        build_fields([
          {:req, ":79:/ITXN/", :transaction_id, itxn, itxn},
          {:req, ":35B:", :isin, isin_w, isin},
          {:req, ":79:/NRRD/", :registration_request_drop_number, nrrd_w, nrrd},
          {:req, ":79:/SRUR/", :rur_available_timestamp, srur_w, srur},
          {:opt, ":79:/CNDC/", :credit_nationality_declaration, cndc},
          {:req, ":79:/IDPS/", :debit_party_stock_id, idps, idps},
          {:req, ":79:/UDRA/", :debit_account_id, udra_w, udra},
          {:opt, ":79:/CNDD/", :debit_nationality_declaration, cndd},
          {:req, ":35A:", :quantity, qty_w, qty},
          {:opt, ":79:/IBRK/", :broker_id, ibrk},
          {:opt_pair, ":79:/SCIR/", :settled_by_circles_timestamp, scir},
          {:req, ":79:/UDES/", :designation, udes, udes},
          {:req, ":79:/STAK/", :taken_timestamp, stak_w, stak},
          {:opt_pair, ":79:/EREG/", :registered_date, ereg},
          {:opt_pair, ":79:/TREG/", :registered_time, treg},
          {:opt_pair, ":79:/SRES/", :responded_timestamp, sres},
          {:req, ":79:/CRRS/", :registration_request_status, crrs, crrs},
          {:req, ":79:/SVAL/", :value_timestamp, sval_w, sval},
          {:opt, ":79:/CBDR/", :bad_delivery_reason, cbdr},
          {:opt, ":79:/CBDS/", :bad_delivery_status, cbds},
          {:req, ":79:/CCLN/", :counter_location, ccln, ccln}
        ])

      shape_lines =
        Enum.map(shapes, fn {w, _, _} -> ":79:/VCSQ/#{w}" end) ++ [":18A:#{length(shapes)}"]

      inv_lines = Enum.flat_map(investors, &elem(&1, 0)) ++ [":18A:#{length(investors)}"]

      full_attrs =
        attrs
        |> Map.put(:header, hdr)
        |> Map.put(:certificate_shapes, Enum.map(shapes, &elem(&1, 1)))
        |> Map.put(:investor_details, Enum.map(investors, &elem(&1, 1)))

      {h_lines ++ b_lines ++ shape_lines ++ inv_lines, struct!(LSWP, full_attrs)}
    end)
  end

  defp lcrp_gen(item_number) do
    map(
      tuple({
        crest_header_gen("LCRP", [1], :response, :required, item_number),
        isin_gen(),
        timestamp_gen(),
        max_n(8)
      }),
      fn {{h_lines, hdr}, {isin_w, isin}, {scir_w, scir}, {nrur_w, nrur}} ->
        lines =
          h_lines ++ [":35B:#{isin_w}", ":79:/SCIR/#{scir_w}", ":79:/NRUR/#{nrur_w}"]

        exp = %LCRP{
          header: hdr,
          isin: isin,
          settled_by_circles_timestamp: scir,
          number_of_rurs: nrur
        }

        {lines, exp}
      end
    )
  end

  defp lrap_gen(item_number) do
    fixed_list([
      crest_header_gen("LRAP", [1], :response, :required, item_number),
      max_an(16),
      isin_gen(),
      max_n(4),
      timestamp_gen(),
      opt(max_an(5)),
      opt(nullable_s(8)),
      opt(fixed_a(2)),
      opt(max_an(5)),
      opt(nullable_s(8)),
      opt(fixed_a(2)),
      decimal_gen(15),
      opt(timestamp_gen()),
      opt(max_q(16)),
      timestamp_gen(),
      opt(timestamp_gen()),
      crrs_gen(),
      timestamp_gen(),
      ctxt_gen()
    ])
    |> map(fn [
                {h_lines, hdr},
                itxn,
                {isin_w, isin},
                {nrrd_w, nrrd},
                {srur_w, srur},
                icps,
                ucra,
                cndc,
                idps,
                udra,
                cndd,
                {qty_w, qty, _},
                scir,
                tx_ref,
                {stak_w, stak},
                sres,
                crrs,
                {sval_w, sval},
                ctxt
              ] ->
      {b_lines, attrs} =
        build_fields([
          {:req, ":79:/ITXN/", :transaction_id, itxn, itxn},
          {:req, ":35B:", :isin, isin_w, isin},
          {:req, ":79:/NRRD/", :registration_request_drop_number, nrrd_w, nrrd},
          {:req, ":79:/SRUR/", :rur_available_timestamp, srur_w, srur},
          {:opt, ":79:/ICPS/", :credit_party_stock_id, icps},
          {:opt_pair, ":79:/UCRA/", :credit_account_id, ucra},
          {:opt, ":79:/CNDC/", :credit_nationality_declaration, cndc},
          {:opt, ":79:/IDPS/", :debit_party_stock_id, idps},
          {:opt_pair, ":79:/UDRA/", :debit_account_id, udra},
          {:opt, ":79:/CNDD/", :debit_nationality_declaration, cndd},
          {:req, ":35A:", :quantity, qty_w, qty},
          {:opt_pair, ":79:/SCIR/", :settled_by_circles_timestamp, scir},
          {:opt, ":20:", :transaction_reference, tx_ref},
          {:req, ":79:/STAK/", :taken_timestamp, stak_w, stak},
          {:opt_pair, ":79:/SRES/", :responded_timestamp, sres},
          {:req, ":79:/CRRS/", :registration_request_status, crrs, crrs},
          {:req, ":79:/SVAL/", :value_timestamp, sval_w, sval},
          {:req, ":79:/CTXT/", :transaction_type, ctxt, ctxt}
        ])

      {h_lines ++ b_lines, struct!(LRAP, Map.put(attrs, :header, hdr))}
    end)
  end

  defp lstp_gen(item_number) do
    side_gen =
      one_of([
        map(tuple({opt(max_an(5)), opt(nullable_s(8))}), fn {p, a} -> {p, a, nil, nil} end),
        map(tuple({opt(max_an(5)), opt(nullable_s(8))}), fn {p, a} -> {nil, nil, p, a} end)
      ])

    fixed_list([
      crest_header_gen("LSTP", [1], :response, :required, item_number),
      max_an(16),
      isin_gen(),
      max_n(4),
      timestamp_gen(),
      side_gen,
      decimal_gen(15),
      opt(timestamp_gen()),
      timestamp_gen(),
      opt(date_gen()),
      opt(time_gen()),
      opt(timestamp_gen()),
      crrs_gen(),
      opt(timestamp_gen()),
      opt(cbdr_gen()),
      ctxt_gen(),
      opt(cbds_gen())
    ])
    |> map(fn [
                {h_lines, hdr},
                itxn,
                {isin_w, isin},
                {nrrd_w, nrrd},
                {srur_w, srur},
                {icps, ucra, idps, udra},
                {qty_w, qty, _},
                scir,
                {stak_w, stak},
                ereg,
                treg,
                sres,
                crrs,
                sval,
                cbdr,
                ctxt,
                cbds
              ] ->
      {b_lines, attrs} =
        build_fields([
          {:req, ":79:/ITXN/", :transaction_id, itxn, itxn},
          {:req, ":35B:", :isin, isin_w, isin},
          {:req, ":79:/NRRD/", :registration_request_drop_number, nrrd_w, nrrd},
          {:req, ":79:/SRUR/", :rur_available_timestamp, srur_w, srur},
          {:opt, ":79:/ICPS/", :credit_party_stock_id, icps},
          {:opt_pair, ":79:/UCRA/", :credit_account_id, ucra},
          {:opt, ":79:/IDPS/", :debit_party_stock_id, idps},
          {:opt_pair, ":79:/UDRA/", :debit_account_id, udra},
          {:req, ":35A:", :quantity, qty_w, qty},
          {:opt_pair, ":79:/SCIR/", :settled_by_circles_timestamp, scir},
          {:req, ":79:/STAK/", :taken_timestamp, stak_w, stak},
          {:opt_pair, ":79:/EREG/", :registered_date, ereg},
          {:opt_pair, ":79:/TREG/", :registered_time, treg},
          {:opt_pair, ":79:/SRES/", :responded_timestamp, sres},
          {:req, ":79:/CRRS/", :registration_request_status, crrs, crrs},
          {:opt_pair, ":79:/SVAL/", :value_timestamp, sval},
          {:opt, ":79:/CBDR/", :bad_delivery_reason, cbdr},
          {:req, ":79:/CTXT/", :transaction_type, ctxt, ctxt},
          {:opt, ":79:/CBDS/", :bad_delivery_status, cbds}
        ])

      {h_lines ++ b_lines, struct!(LSTP, Map.put(attrs, :header, hdr))}
    end)
  end

  defp lsrp_gen(item_number) do
    map(
      tuple({
        crest_header_gen("LSRP", [1], :response, :required, item_number),
        max_an(16),
        opt(timestamp_gen()),
        max_n(8)
      }),
      fn {{h_lines, hdr}, itxn, scir, {nrur_w, nrur}} ->
        {b_lines, attrs} =
          build_fields([
            {:req, ":79:/ITXN/", :transaction_id, itxn, itxn},
            {:opt_pair, ":79:/SCIR/", :settled_by_circles_timestamp, scir},
            {:req, ":79:/NRUR/", :number_of_rurs, nrur_w, nrur}
          ])

        {h_lines ++ b_lines, struct!(LSRP, Map.put(attrs, :header, hdr))}
      end
    )
  end

  defp oftq_gen(item_number) do
    map(crest_header_gen("OFTQ", [1], :request, :forbidden, item_number), fn {h_lines, hdr} ->
      {h_lines, %OFTQ{header: hdr}}
    end)
  end

  defp ofiq_gen(item_number) do
    map(
      tuple({crest_header_gen("OFIQ", [1], :request, :forbidden, item_number), seq_num_gen()}),
      fn {{h_lines, hdr}, {uftq_w, uftq}} ->
        {h_lines ++ [":79:/UFTQ/#{uftq_w}"], %OFIQ{header: hdr, sequence_number: uftq}}
      end
    )
  end

  defp oftp_gen(item_number) do
    map(
      tuple({
        crest_header_gen("OFTP", [1], :response, :optional, item_number),
        seq_num_gen(),
        timestamp_gen(),
        max_n(8),
        max_n(8),
        max_n(8)
      }),
      fn {{h_lines, hdr}, {uftq_w, uftq}, {sinp_w, sinp}, {s_w, s}, {i_w, i}, {u_w, u}} ->
        lines =
          h_lines ++
            [
              ":79:/UFTQ/#{uftq_w}",
              ":79:/SINP/#{sinp_w}",
              ":79:/NFTS/#{s_w}",
              ":79:/NFTI/#{i_w}",
              ":79:/NFTU/#{u_w}"
            ]

        exp = %OFTP{
          header: hdr,
          sequence_number: uftq,
          input_timestamp: sinp,
          successful_items: s,
          invalid_items: i,
          unsuccessful_items: u
        }

        {lines, exp}
      end
    )
  end

  defp ofnp_gen(item_number) do
    map(
      tuple({
        crest_header_gen("OFNP", [1], :response, :optional, item_number),
        seq_num_gen(),
        timestamp_gen(),
        max_n(4),
        opt(max_x(20))
      }),
      fn {{h_lines, hdr}, {uftq_w, uftq}, {sprc_w, sprc}, {nevt_w, nevt}, upar} ->
        {b_lines, attrs} =
          build_fields([
            {:req, ":79:/UFTQ/", :sequence_number, uftq_w, uftq},
            {:req, ":79:/SPRC/", :processed_timestamp, sprc_w, sprc},
            {:req, ":79:/NEVT/", :event_number, nevt_w, nevt},
            {:opt, ":79:/UPAR/", :user_parameter, upar}
          ])

        {h_lines ++ b_lines, struct!(OFNP, Map.put(attrs, :header, hdr))}
      end
    )
  end

  defp oakp_gen(item_number) do
    map(
      tuple({
        crest_header_gen("OAKP", [1], :response, :optional, item_number),
        seq_num_gen(),
        integer(0..99_999_999),
        timestamp_gen()
      }),
      fn {{h_lines, hdr}, {uftq_w, uftq}, ack_item, {sprc_w, sprc}} ->
        lines =
          h_lines ++
            [
              ":79:/UFTQ/#{uftq_w}",
              ":79:/HSEQ/#{pad(ack_item, 8)}",
              ":79:/SPRC/#{sprc_w}"
            ]

        exp = %OAKP{
          header: hdr,
          sequence_number: uftq,
          item_number: ack_item,
          processed_timestamp: sprc
        }

        {lines, exp}
      end
    )
  end

  defp onkp_gen(item_number) do
    rejected_type_gen =
      frequency([
        {3, member_of(@sub_types)},
        {1, fixed_a(4)}
      ])

    fixed_list([
      crest_header_gen("ONKP", [1], :response, :optional, item_number),
      seq_num_gen(),
      integer(0..99_999_999),
      timestamp_gen(),
      max_n(4),
      opt(max_x(20)),
      rejected_type_gen,
      integer(0..999),
      opt(max_upper_x(10)),
      opt(max_n(2))
    ])
    |> map(fn [
                {h_lines, hdr},
                {uftq_w, uftq},
                nak_item,
                {sprc_w, sprc},
                {nevt_w, nevt},
                upar,
                rej_type,
                rej_ver,
                itag,
                blk_cnt
              ] ->
      {b_lines, attrs} =
        build_fields([
          {:req, ":79:/UFTQ/", :sequence_number, uftq_w, uftq},
          {:req, ":79:/HSEQ/", :item_number, pad(nak_item, 8), nak_item},
          {:req, ":79:/SPRC/", :processed_timestamp, sprc_w, sprc},
          {:req, ":79:/NEVT/", :event_number, nevt_w, nevt},
          {:opt, ":79:/UPAR/", :user_parameter, upar},
          {:req, ":79:/HSMT/", :sub_message_type, rej_type, rej_type},
          {:req, ":79:/HVRN/", :version, pad(rej_ver, 3), rej_ver},
          {:opt, ":79:/ITAG/", :field_tag, itag},
          {:opt_pair, ":18A:", :block_count, blk_cnt}
        ])

      {h_lines ++ b_lines, struct!(ONKP, Map.put(attrs, :header, hdr))}
    end)
  end

  defp mrsq_gen(item_number) do
    map(
      tuple({
        crest_header_gen("MRSQ", [1], :request, :required, item_number),
        isin_gen(),
        date_gen(),
        signed_quantity_gen()
      }),
      fn {{h_lines, hdr}, {isin_w, isin}, {dt_w, dt}, {bal_w, bal, _, _}} ->
        lines =
          h_lines ++
            [
              ":35B:#{isin_w}",
              ":67A:#{dt_w}",
              ":60B:#{bal_w}"
            ]

        {lines, %MRSQ{header: hdr, isin: isin, balance_date: dt, balance: bal}}
      end
    )
  end

  defp mraq_gen(item_number), do: recon_account_gen("MRAQ", MRAQ, [1, 2], item_number)
  defp mrcq_gen(item_number), do: recon_account_gen("MRCQ", MRCQ, [1, 2], item_number)
  defp mrxq_gen(item_number), do: recon_account_gen("MRXQ", MRXQ, [1], item_number)

  defp recon_account_gen(type, mod, versions, item_number) do
    fixed_list([
      crest_header_gen(type, versions, :request, :required, item_number),
      isin_gen(),
      date_gen(),
      opt(signed_quantity_gen()),
      opt(max_an(5)),
      opt(nullable_s(8)),
      opt(flag_gen()),
      opt(signed_quantity_gen()),
      opt(signed_quantity_gen())
    ])
    |> map(fn [{h_lines, hdr}, {isin_w, isin}, {dt_w, dt}, bal, iprt, acct, flrm, vg1b, vg2b] ->
      v2? = hdr.version == 2

      entries =
        [
          {:req, ":35B:", :isin, isin_w, isin},
          {:req, ":67A:", :balance_date, dt_w, dt},
          {:opt_sdec, ":60B:", :balance, bal},
          {:opt, ":79:/IPRT/", :participant_id, iprt},
          {:opt_pair, ":83C:", :account_id, acct},
          {:opt_pair, ":79:/FLRM/", :last_reconciliation_message, flrm}
        ] ++
          if(v2?,
            do: [
              {:opt_sdec, ":79:/VG1B/", :group_1_balance, vg1b},
              {:opt_sdec, ":79:/VG2B/", :group_2_balance, vg2b}
            ],
            else: []
          )

      {b_lines, attrs} = build_fields(entries)
      {h_lines ++ b_lines, struct!(mod, Map.put(attrs, :header, hdr))}
    end)
  end

  defp aubn_gen(item_number) do
    fixed_list([
      crest_header_gen("AUBN", [1], :request, :required, item_number),
      max_an(5),
      max_an(20),
      isin_gen(),
      date_gen(),
      max_n(8),
      decimal_gen(15)
    ])
    |> map(fn [
                {h_lines, hdr},
                irgs,
                irbi,
                {isin_w, isin},
                {eisd_w, eisd},
                {nrcn_w, nrcn},
                {vrcq_w, vrcq, _}
              ] ->
      lines =
        h_lines ++
          [
            ":79:/IRGS/#{irgs}",
            ":79:/IRBI/#{irbi}",
            ":35B:#{isin_w}",
            ":79:/EISD/#{eisd_w}",
            ":79:/NRCN/#{nrcn_w}",
            ":79:/VRCQ/#{vrcq_w}"
          ]

      exp = %AUBN{
        header: hdr,
        registrar_id: irgs,
        reg_batch_id: irbi,
        isin: isin,
        intended_settlement_date: eisd,
        reg_control_number_regs: nrcn,
        reg_control_quantity: vrcq
      }

      {lines, exp}
    end)
  end

  defp aubd_gen(item_number) do
    fixed_list([
      crest_header_gen("AUBD", [1], :request, :required, item_number),
      max_an(5),
      max_an(20),
      isin_gen(),
      date_gen()
    ])
    |> map(fn [{h_lines, hdr}, irgs, irbi, {isin_w, isin}, {eisd_w, eisd}] ->
      lines =
        h_lines ++
          [
            ":79:/IRGS/#{irgs}",
            ":79:/IRBI/#{irbi}",
            ":35B:#{isin_w}",
            ":79:/EISD/#{eisd_w}"
          ]

      exp = %AUBD{
        header: hdr,
        registrar_id: irgs,
        reg_batch_id: irbi,
        isin: isin,
        intended_settlement_date: eisd
      }

      {lines, exp}
    end)
  end

  defp aubq_gen(item_number) do
    map(
      tuple({
        crest_header_gen("AUBQ", [1], :request, :required, item_number),
        opt(date_gen()),
        opt(crbs_gen())
      }),
      fn {{h_lines, hdr}, eisd, crbs} ->
        {b_lines, attrs} =
          build_fields([
            {:opt_pair, ":79:/EISD/", :intended_settlement_date, eisd},
            {:opt, ":79:/CRBS/", :reg_batch_status, crbs}
          ])

        {h_lines ++ b_lines, struct!(AUBQ, Map.put(attrs, :header, hdr))}
      end
    )
  end

  defp aubp_gen(item_number) do
    fixed_list([
      crest_header_gen("AUBP", [1], :response, :required, item_number),
      max_an(20),
      isin_gen(),
      date_gen(),
      crbs_gen(),
      max_n(8),
      decimal_gen(15),
      max_n(8),
      decimal_gen(15)
    ])
    |> map(fn [
                {h_lines, hdr},
                irbi,
                {isin_w, isin},
                {eisd_w, eisd},
                crbs,
                {nrcn_w, nrcn},
                {vrcq_w, vrcq, _},
                {nrtr_w, nrtr},
                {vrqr_w, vrqr, _}
              ] ->
      lines =
        h_lines ++
          [
            ":79:/IRBI/#{irbi}",
            ":35B:#{isin_w}",
            ":79:/EISD/#{eisd_w}",
            ":79:/CRBS/#{crbs}",
            ":79:/NRCN/#{nrcn_w}",
            ":79:/VRCQ/#{vrcq_w}",
            ":79:/NRTR/#{nrtr_w}",
            ":79:/VRQR/#{vrqr_w}"
          ]

      exp = %AUBP{
        header: hdr,
        reg_batch_id: irbi,
        isin: isin,
        intended_settlement_date: eisd,
        reg_batch_status: crbs,
        reg_control_number_regs: nrcn,
        reg_control_quantity: vrcq,
        reg_total_number_received: nrtr,
        reg_total_quantity_received: vrqr
      }

      {lines, exp}
    end)
  end

  defp abtq_gen(item_number) do
    fixed_list([
      crest_header_gen("ABTQ", [1], :request, :required, item_number),
      opt(max_an(20)),
      opt(isin_gen()),
      opt(date_gen()),
      opt(max_an(16)),
      opt(max_q(16))
    ])
    |> map(fn [{h_lines, hdr}, irbi, isin, eisd, itxn, ref] ->
      {b_lines, attrs} =
        build_fields([
          {:opt, ":79:/IRBI/", :reg_batch_id, irbi},
          {:opt_pair, ":35B:", :isin, isin},
          {:opt_pair, ":79:/EISD/", :intended_settlement_date, eisd},
          {:opt, ":79:/ITXN/", :transaction_id, itxn},
          {:opt, ":20:", :transaction_reference, ref}
        ])

      {h_lines ++ b_lines, struct!(ABTQ, Map.put(attrs, :header, hdr))}
    end)
  end

  defp abtp_gen(item_number) do
    fixed_list([
      crest_header_gen("ABTP", [1], :response, :required, item_number),
      max_an(20),
      isin_gen(),
      date_gen(),
      max_an(16),
      opt(max_q(16)),
      decimal_gen(15),
      ctxs_gen()
    ])
    |> map(fn [
                {h_lines, hdr},
                irbi,
                {isin_w, isin},
                {eisd_w, eisd},
                itxn,
                ref,
                {qty_w, qty, _},
                ctxs
              ] ->
      {b_lines, attrs} =
        build_fields([
          {:req, ":79:/IRBI/", :reg_batch_id, irbi, irbi},
          {:req, ":35B:", :isin, isin_w, isin},
          {:req, ":79:/EISD/", :intended_settlement_date, eisd_w, eisd},
          {:req, ":79:/ITXN/", :transaction_id, itxn, itxn},
          {:opt, ":20:", :transaction_reference, ref},
          {:req, ":35A:", :quantity, qty_w, qty},
          {:req, ":79:/CTXS/", :transaction_status, ctxs, ctxs}
        ])

      {h_lines ++ b_lines, struct!(ABTP, Map.put(attrs, :header, hdr))}
    end)
  end

  defp fsrq_gen(item_number) do
    map(
      tuple({
        crest_header_gen("FSRQ", [1], :request, :required, item_number),
        date_gen(),
        isin_gen()
      }),
      fn {{h_lines, hdr}, {esel_w, esel}, {isin_w, isin}} ->
        lines = h_lines ++ [":79:/ESEL/#{esel_w}", ":35B:#{isin_w}"]
        {lines, %FSRQ{header: hdr, selection_date: esel, isin: isin}}
      end
    )
  end

  defp fsrp_gen(item_number) do
    fixed_list([
      crest_header_gen("FSRP", [1], :response, :required, item_number),
      isin_gen(),
      max_an(5),
      cscs_gen(),
      signed_quantity_gen(),
      csre_gen(),
      flag_gen(),
      cbas_gen(),
      timestamp_gen(),
      cars_gen(),
      timestamp_gen(),
      cfus_gen(),
      timestamp_gen(),
      cirs_gen(),
      timestamp_gen(),
      date_gen(),
      timestamp_gen(),
      max_n(8)
    ])
    |> map(fn [
                {h_lines, hdr},
                {isin_w, isin},
                irgs,
                cscs,
                {bal_w, bal, _, _},
                csre,
                {frov_w, frov},
                cbas,
                {sbrc_w, sbrc},
                cars,
                {sarc_w, sarc},
                cfus,
                {sfrc_w, sfrc},
                cirs,
                {sidt_w, sidt},
                {esrd_w, esrd},
                {supd_w, supd},
                {ncpu_w, ncpu}
              ] ->
      lines =
        h_lines ++
          [
            ":35B:#{isin_w}",
            ":79:/IRGS/#{irgs}",
            ":79:/CSCS/#{cscs}",
            ":60B:#{bal_w}",
            ":79:/CSRE/#{csre}",
            ":79:/FROV/#{frov_w}",
            ":79:/CBAS/#{cbas}",
            ":79:/SBRC/#{sbrc_w}",
            ":79:/CARS/#{cars}",
            ":79:/SARC/#{sarc_w}",
            ":79:/CFUS/#{cfus}",
            ":79:/SFRC/#{sfrc_w}",
            ":79:/CIRS/#{cirs}",
            ":79:/SIDT/#{sidt_w}",
            ":79:/ESRD/#{esrd_w}",
            ":79:/SUPD/#{supd_w}",
            ":79:/NCPU/#{ncpu_w}"
          ]

      exp = %FSRP{
        header: hdr,
        isin: isin,
        registrar_id: irgs,
        security_status: cscs,
        balance: bal,
        reconciliation_status: csre,
        recon_override: frov,
        balance_recon_status: cbas,
        balance_reconciliation_timestamp: sbrc,
        account_recon_status: cars,
        account_reconciliation_timestamp: sarc,
        full_recon_status: cfus,
        full_reconciliation_timestamp: sfrc,
        intra_day_recon_status: cirs,
        intra_day_recon_timestamp: sidt,
        security_reconciliation_date: esrd,
        update_timestamp: supd,
        cpu_pin: ncpu
      }

      {lines, exp}
    end)
  end

  defp hida_gen(item_number), do: investor_txn_gen("HIDA", HIDA, item_number)
  defp hiaa_gen(item_number), do: investor_txn_gen("HIAA", HIAA, item_number)

  defp investor_txn_gen(type, mod, item_number) do
    fixed_list([
      crest_header_gen(type, [1], :request, :required, item_number),
      opt(max_an(16)),
      opt(max_q(16)),
      list_of(investor_gen(), min_length: 0, max_length: 4)
    ])
    |> map(fn [{h_lines, hdr}, itxn, ref, investors] ->
      {b_lines, attrs} =
        build_fields([
          {:opt, ":79:/ITXN/", :transaction_id, itxn},
          {:opt, ":20:", :transaction_reference, ref}
        ])

      inv_lines = Enum.flat_map(investors, &elem(&1, 0)) ++ [":18A:#{length(investors)}"]
      inv_structs = Enum.map(investors, &elem(&1, 1))

      exp =
        struct!(
          mod,
          attrs |> Map.put(:header, hdr) |> Map.put(:investor_details, inv_structs)
        )

      {h_lines ++ b_lines ++ inv_lines, exp}
    end)
  end

  defp hpia_gen(item_number) do
    fixed_list([
      crest_header_gen("HPIA", [1], :request, :required, item_number),
      opt(max_an(10)),
      opt(max_upper_w(16)),
      list_of(investor_gen(), min_length: 0, max_length: 4)
    ])
    |> map(fn [{h_lines, hdr}, ipii, upif, investors] ->
      {b_lines, attrs} =
        build_fields([
          {:opt, ":79:/IPII/", :proxy_instruction_id, ipii},
          {:opt, ":79:/UPIF/", :proxy_instruction_reference, upif}
        ])

      inv_lines = Enum.flat_map(investors, &elem(&1, 0)) ++ [":18A:#{length(investors)}"]
      inv_structs = Enum.map(investors, &elem(&1, 1))

      exp =
        struct!(
          HPIA,
          attrs |> Map.put(:header, hdr) |> Map.put(:investor_details, inv_structs)
        )

      {h_lines ++ b_lines ++ inv_lines, exp}
    end)
  end

  defp ascn_gen(item_number), do: cert_msg_gen("ASCN", ASCN, item_number)
  defp ascd_gen(item_number), do: cert_msg_gen("ASCD", ASCD, item_number)

  defp cert_msg_gen(type, mod, item_number) do
    fixed_list([
      crest_header_gen(type, [1], :request, :required, item_number),
      opt(max_an(16)),
      opt(max_q(16)),
      opt(max_x(12)),
      opt(max_x(25))
    ])
    |> map(fn [{h_lines, hdr}, itxn, ref, cert, folio] ->
      {b_lines, attrs} =
        build_fields([
          {:opt, ":79:/ITXN/", :transaction_id, itxn},
          {:opt, ":20:", :transaction_reference, ref},
          {:opt, ":35E:", :certificate_number, cert},
          {:opt, ":35F:", :registrars_account_folio_number, folio}
        ])

      {h_lines ++ b_lines, struct!(mod, Map.put(attrs, :header, hdr))}
    end)
  end

  defp aban_gen(item_number) do
    acc_gen =
      tuple({
        one_of([constant({"", nil}), map(max_an(16), &{&1, &1})]),
        one_of([constant({"", nil}), map(max_upper_x(21), &{&1, &1})])
      })
      |> map(fn {{tw, t}, {nw, n}} ->
        {[":79:/ITXN/#{tw}", ":79:/NSRN/#{nw}"],
         %Acceptance{transaction_id: t, stock_deposit_reference: n}}
      end)

    map(
      tuple({
        crest_header_gen("ABAN", [2], :request, :required, item_number),
        list_of(acc_gen, min_length: 1, max_length: 5)
      }),
      fn {{h_lines, hdr}, items} ->
        lines = h_lines ++ Enum.flat_map(items, &elem(&1, 0)) ++ [":18A:#{length(items)}"]
        {lines, %ABAN{header: hdr, acceptances: Enum.map(items, &elem(&1, 1))}}
      end
    )
  end

  defp acxq_gen(item_number) do
    map(
      tuple({
        crest_header_gen("ACXQ", [2], :request, :required, item_number),
        max_an(16)
      }),
      fn {{h_lines, hdr}, link_id} ->
        {h_lines ++ [":79:/ILTI/#{link_id}"], %ACXQ{header: hdr, link_id: link_id}}
      end
    )
  end

  defp acxp_gen(item_number) do
    fixed_list([
      crest_header_gen("ACXP", [2], :response, :required, item_number),
      max_an(16),
      opt(max_q(16)),
      ctxt_gen(),
      max_an(16)
    ])
    |> map(fn [{h_lines, hdr}, itxn, ref, ctxt, link_id] ->
      {b_lines, attrs} =
        build_fields([
          {:req, ":79:/ITXN/", :transaction_id, itxn, itxn},
          {:opt, ":20:", :transaction_reference, ref},
          {:req, ":79:/CTXT/", :transaction_type, ctxt, ctxt},
          {:req, ":79:/ILTI/", :link_id, link_id, link_id}
        ])

      {h_lines ++ b_lines, struct!(ACXP, Map.put(attrs, :header, hdr))}
    end)
  end

  defp atmq_gen(item_number) do
    map(
      tuple({
        crest_header_gen("ATMQ", [1], :request, :required, item_number),
        opt(date_gen()),
        opt(max_an(5))
      }),
      fn {{h_lines, hdr}, eisd, icop} ->
        {b_lines, attrs} =
          build_fields([
            {:opt_pair, ":79:/EISD/", :intended_settlement_date, eisd},
            {:opt, ":79:/ICOP/", :counterparty_id, icop}
          ])

        {h_lines ++ b_lines, struct!(ATMQ, Map.put(attrs, :header, hdr))}
      end
    )
  end

  defp atmp_gen(item_number) do
    fixed_list([
      crest_header_gen("ATMP", [1], :response, :required, item_number),
      max_an(16),
      max_q(16),
      ctxt_gen(),
      date_gen(),
      opt(max_an(5)),
      money_gen(),
      money_gen()
    ])
    |> map(fn [
                {h_lines, hdr},
                itxn,
                ref,
                ctxt,
                {eisd_w, eisd},
                icop,
                {cons_w, cons},
                {orig_w, orig}
              ] ->
      {b_lines, attrs} =
        build_fields([
          {:req, ":79:/ITXN/", :transaction_id, itxn, itxn},
          {:req, ":20:", :transaction_reference, ref, ref},
          {:req, ":79:/CTXT/", :transaction_type, ctxt, ctxt},
          {:req, ":79:/EISD/", :intended_settlement_date, eisd_w, eisd},
          {:opt, ":79:/ICOP/", :counterparty_id, icop},
          {:req, ":32B:", :consideration, cons_w, cons},
          {:req, ":79:/VOGC/", :original_consideration, orig_w, orig}
        ])

      {h_lines ++ b_lines, struct!(ATMP, Map.put(attrs, :header, hdr))}
    end)
  end

  defp aean_gen(item_number) do
    map(
      tuple({
        crest_header_gen("AEAN", [1], :request, :required, item_number),
        list_of(max_an(16), min_length: 1, max_length: 5)
      }),
      fn {{h_lines, hdr}, ids} ->
        lines = h_lines ++ Enum.map(ids, &":79:/ITXN/#{&1}") ++ [":18A:#{length(ids)}"]
        {lines, %AEAN{header: hdr, transaction_ids: ids}}
      end
    )
  end

  defp aead_gen(item_number) do
    rej_gen =
      map(tuple({max_an(16), opt(max_x(60))}), fn
        {id, nil} ->
          {[":79:/ITXN/#{id}"], %Rejection{transaction_id: id, shared_note: nil}}

        {id, note} ->
          {[":79:/ITXN/#{id}", ":79:/DSHN/#{note}"],
           %Rejection{transaction_id: id, shared_note: note}}
      end)

    map(
      tuple({
        crest_header_gen("AEAD", [1], :request, :required, item_number),
        list_of(rej_gen, min_length: 1, max_length: 5)
      }),
      fn {{h_lines, hdr}, items} ->
        lines = h_lines ++ Enum.flat_map(items, &elem(&1, 0)) ++ [":18A:#{length(items)}"]
        {lines, %AEAD{header: hdr, rejections: Enum.map(items, &elem(&1, 1))}}
      end
    )
  end

  defp avca_gen(item_number) do
    nullable_pair = fn gen ->
      opt(frequency([{3, gen}, {1, constant({"", nil})}]))
    end

    dec_pair = map(decimal_gen(15), fn {w, d, _} -> {w, d} end)
    rate_pair = map(fixed_decimal_gen(3, 2), fn {w, d, _} -> {w, d} end)

    fixed_list([
      crest_header_gen("AVCA", [1], :request, :required, item_number),
      opt(max_an(16)),
      opt(max_q(16)),
      opt(date_gen()),
      nullable_pair.(map(fixed_a(3), &{&1, &1})),
      nullable_pair.(dec_pair),
      opt(decimal_gen(15)),
      opt(decimal_gen(15)),
      nullable_pair.(money_gen()),
      nullable_pair.(money_gen()),
      nullable_pair.(money_gen()),
      nullable_pair.(rate_pair),
      nullable_pair.(rate_pair),
      nullable_pair.(money_gen()),
      nullable_pair.(money_gen()),
      nullable_pair.(money_gen()),
      nullable_pair.(money_gen()),
      nullable_pair.(money_gen()),
      nullable_pair.(money_gen()),
      nullable_pair.(date_gen()),
      nullable_pair.(date_gen()),
      nullable_pair.(money_gen()),
      nullable_pair.(signed_money_gen())
    ])
    |> map(fn [
                {h_lines, hdr},
                itxn,
                ref,
                pdate,
                ctvb,
                fx,
                vhdg,
                vsir,
                vgdp,
                vtcd,
                vwht,
                vwtr,
                vtxr,
                vntt,
                vsdp,
                vcbf,
                vndp,
                vcsa,
                vccf,
                ebgd,
                ebsd,
                vstp,
                vcga
              ] ->
      {b_lines, attrs} =
        build_fields([
          {:opt, ":79:/ITXN/", :transaction_id, itxn},
          {:opt, ":20:", :transaction_reference, ref},
          {:opt_pair, ":31C:", :payment_date, pdate},
          {:opt_pair, ":79:/CTVB/", :tax_voucher_base_currency, ctvb},
          {:opt_pair, ":36:", :exchange_rate, fx},
          {:opt_dec, ":79:/VHDG/", :holding_on_record_date, vhdg},
          {:opt_dec, ":79:/VSIR/", :dividend_rate, vsir},
          {:opt_pair, ":79:/VGDP/", :gross_dividend_payable, vgdp},
          {:opt_pair, ":79:/VTCD/", :tax_credit_or_deducted, vtcd},
          {:opt_pair, ":79:/VWHT/", :withholding_tax, vwht},
          {:opt_pair, ":79:/VWTR/", :withholding_tax_rate, vwtr},
          {:opt_pair, ":79:/VTXR/", :tax_rate, vtxr},
          {:opt_pair, ":79:/VNTT/", :notional_tax, vntt},
          {:opt_pair, ":79:/VSDP/", :scrip_drip_price, vsdp},
          {:opt_pair, ":79:/VCBF/", :cash_brought_forward, vcbf},
          {:opt_pair, ":79:/VNDP/", :notional_dividend_payable, vndp},
          {:opt_pair, ":79:/VCSA/", :cost_of_shares_allotted, vcsa},
          {:opt_pair, ":79:/VCCF/", :cash_carried_forward, vccf},
          {:opt_pair, ":79:/EBGD/", :bargain_date, ebgd},
          {:opt_pair, ":79:/EBSD/", :bargain_settlement_date, ebsd},
          {:opt_pair, ":79:/VSTP/", :stamp_amount, vstp},
          {:opt_pair, ":79:/VCGA/", :charge_amount, vcga}
        ])

      {h_lines ++ b_lines, struct!(AVCA, Map.put(attrs, :header, hdr))}
    end)
  end

  defp ct0020_gen(mod, type, versions, direction, item_number) do
    template_msg_gen(
      mod,
      type,
      versions,
      direction,
      :required,
      item_number,
      CT0020.block_configs()
    )
  end

  defp template_msg_gen(
         mod,
         type,
         versions,
         direction,
         participant_mode,
         item_number,
         block_configs \\ %{}
       ) do
    bind(
      crest_header_gen(type, versions, direction, participant_mode, item_number),
      fn {h_lines, hdr} ->
        template = mod.__template__(hdr.version)
        entry_gens = Enum.map(template, &template_entry_gen(&1, block_configs))

        map(fixed_list(entry_gens), fn parts ->
          {b_lines, attrs} =
            Enum.reduce(parts, {[], %{header: hdr}}, fn {ls, k, v}, {la, aa} ->
              {la ++ ls, Map.put(aa, k, v)}
            end)

          {h_lines ++ b_lines, struct!(mod, attrs)}
        end)
      end
    )
  end

  defp template_entry_gen({:block, attr, min_count, item_tpl}, block_configs) do
    all_optional? =
      Enum.all?(item_tpl, fn {_, _, p, _} -> p in [:optional, :optional_nullable] end)

    cfg = Map.fetch!(block_configs, attr)

    item_gen =
      item_tpl
      |> Enum.with_index()
      |> Enum.map(fn {{key, iattr, ipres, itype}, idx} ->
        map(field_presence_gen(key, ipres, itype), fn
          :omit -> nil
          {line, val} -> {idx, line, iattr, val}
        end)
      end)
      |> fixed_list()
      |> map(&Enum.reject(&1, fn x -> is_nil(x) end))

    item_gen =
      if all_optional? do
        # Guarantee each candidate occurrence has at least one field; fall back to first field if empty
        {k0, a0, p0, t0} = hd(item_tpl)

        bind(item_gen, fn
          [] ->
            fallback =
              if p0 == :optional_nullable do
                one_of([constant({"", nil}), value_for_type_gen(t0)])
              else
                value_for_type_gen(t0)
              end

            map(fallback, fn {w, v} -> [{0, fmt_prefix(k0) <> w, a0, v}] end)

          non_empty ->
            constant(non_empty)
        end)
      else
        item_gen
      end

    map(list_of(item_gen, min_length: min_count, max_length: 3), fn raw_items ->
      # Merge consecutive non-overlapping items in all-optional blocks to match greedy wire grouping
      grouped =
        if all_optional? do
          merge_greedy_items(raw_items)
        else
          raw_items
        end

      lines =
        Enum.flat_map(grouped, fn item -> Enum.map(item, &elem(&1, 1)) end) ++
          [":18A:#{length(grouped)}"]

      structs =
        Enum.map(grouped, fn item ->
          m = Map.new(item, fn {_idx, _line, iattr, val} -> {iattr, val} end)

          case cfg do
            {:struct, smod} -> struct!(smod, m)
            {:unwrap, iattr} -> Map.fetch!(m, iattr)
          end
        end)

      {lines, attr, structs}
    end)
  end

  defp template_entry_gen({key, attr, pres, type_spec}, _block_configs) do
    map(field_presence_gen(key, pres, type_spec), fn
      :omit -> {[], attr, nil}
      {line, val} -> {[line], attr, val}
    end)
  end

  defp merge_greedy_items([]), do: []

  defp merge_greedy_items([first | rest]) do
    rest
    |> Enum.reduce([first], fn cur, [prev | tail] ->
      prev_last = prev |> List.last() |> elem(0)
      cur_first = cur |> hd() |> elem(0)

      if cur_first > prev_last do
        [prev ++ cur | tail]
      else
        [cur, prev | tail]
      end
    end)
    |> Enum.reverse()
  end

  defp field_presence_gen(key, :required, type_spec) do
    prefix = fmt_prefix(key)
    map(value_for_type_gen(type_spec), fn {w, v} -> {prefix <> w, v} end)
  end

  defp field_presence_gen(key, :required_nullable, type_spec) do
    prefix = fmt_prefix(key)

    frequency([
      {3, map(value_for_type_gen(type_spec), fn {w, v} -> {prefix <> w, v} end)},
      {1, constant({prefix, nil})}
    ])
  end

  defp field_presence_gen(key, :optional, type_spec) do
    prefix = fmt_prefix(key)

    frequency([
      {2, constant(:omit)},
      {1, map(value_for_type_gen(type_spec), fn {w, v} -> {prefix <> w, v} end)}
    ])
  end

  defp field_presence_gen(key, :optional_nullable, type_spec) do
    prefix = fmt_prefix(key)

    frequency([
      {3, constant(:omit)},
      {2, map(value_for_type_gen(type_spec), fn {w, v} -> {prefix <> w, v} end)},
      {1, constant({prefix, nil})}
    ])
  end

  defp value_for_type_gen({:fixed_n, len}),
    do: map(ascii_string(@digits, len, len), &{&1, String.to_integer(&1)})

  defp value_for_type_gen({:max_n, max}), do: max_n(max)
  defp value_for_type_gen({:fixed_a, len}), do: map(fixed_a(len), &{&1, &1})
  defp value_for_type_gen({:max_a, max}), do: map(ascii_string(@upper, 1, max), &{&1, &1})

  defp value_for_type_gen({:fixed_an, len}),
    do: map(ascii_string(@upper_alnum, len, len), &{&1, &1})

  defp value_for_type_gen({:max_an, max}), do: map(max_an(max), &{&1, &1})
  defp value_for_type_gen({:max_s, max}), do: map(max_s(max), &{&1, &1})
  defp value_for_type_gen({:max_x, max}), do: map(max_x(min(max, 35)), &{&1, &1})
  defp value_for_type_gen({:max_X, max}), do: map(max_upper_x(max), &{&1, &1})
  defp value_for_type_gen({:max_y, max}), do: map(max_y(min(max, 35)), &{&1, &1})
  defp value_for_type_gen({:max_Y, max}), do: map(max_upper_y(max), &{&1, &1})
  defp value_for_type_gen({:max_w, max}), do: map(max_w(min(max, 35)), &{&1, &1})
  defp value_for_type_gen({:max_W, max}), do: map(max_upper_w(max), &{&1, &1})
  defp value_for_type_gen({:max_q, max}), do: map(max_lower_q(min(max, 35)), &{&1, &1})
  defp value_for_type_gen({:max_Q, max}), do: map(max_q(max), &{&1, &1})
  defp value_for_type_gen({:decimal, max}), do: map(decimal_gen(max), fn {w, d, _} -> {w, d} end)

  defp value_for_type_gen({:fixed_decimal, mi, mf}),
    do: map(fixed_decimal_gen(mi, mf), fn {w, d, _} -> {w, d} end)

  defp value_for_type_gen({:signed_fixed_decimal, mi, mf}),
    do: map(signed_fixed_decimal_gen(mi, mf), fn {w, d, _, _} -> {w, d} end)

  defp value_for_type_gen(:flag), do: flag_gen()
  defp value_for_type_gen(:date), do: date_gen()
  defp value_for_type_gen(:time), do: time_gen()
  defp value_for_type_gen(:timestamp), do: timestamp_gen()
  defp value_for_type_gen(:isin), do: isin_gen()
  defp value_for_type_gen(:bic), do: map(bic_gen(), &{&1, &1})
  defp value_for_type_gen(:unsigned_amount), do: money_gen()
  defp value_for_type_gen(:signed_amount), do: signed_money_gen()

  defp value_for_type_gen(:signed_quantity),
    do: map(signed_quantity_gen(), fn {w, d, _, _} -> {w, d} end)

  defp value_for_type_gen({:enum, _base, m}), do: map(member_of(Map.keys(m)), &{&1, &1})

  defp fmt_prefix({"79", cw}), do: ":79:/#{cw}/"
  defp fmt_prefix({tag, nil}), do: ":#{tag}:"

  defp atxq_gen(item_number) do
    sel_gen =
      tuple({
        one_of([constant({"", nil}), map(max_an(16), &{&1, &1})]),
        one_of([constant({"", nil}), map(max_q(16), &{&1, &1})])
      })
      |> map(fn {{tw, t}, {rw, r}} ->
        {[":79:/ITXN/#{tw}", ":20:#{rw}"],
         %Selection{transaction_id: t, transaction_reference: r}}
      end)

    map(
      tuple({
        crest_header_gen("ATXQ", [18], :request, :required, item_number),
        list_of(sel_gen, min_length: 1, max_length: 4)
      }),
      fn {{h_lines, hdr}, sels} ->
        lines = h_lines ++ Enum.flat_map(sels, &elem(&1, 0)) ++ [":18A:#{length(sels)}"]
        {lines, %ATXQ{header: hdr, selections: Enum.map(sels, &elem(&1, 1))}}
      end
    )
  end

  defp athq_gen(item_number), do: txn_id_ref_gen("ATHQ", ATHQ, [3], item_number)
  defp asmq_gen(item_number), do: txn_id_ref_gen("ASMQ", ASMQ, [2], item_number)

  defp txn_id_ref_gen(type, mod, versions, item_number) do
    map(
      tuple({
        crest_header_gen(type, versions, :request, :required, item_number),
        opt(max_an(16)),
        opt(max_q(16))
      }),
      fn {{h_lines, hdr}, itxn, ref} ->
        {b_lines, attrs} =
          build_fields([
            {:opt, ":79:/ITXN/", :transaction_id, itxn},
            {:opt, ":20:", :transaction_reference, ref}
          ])

        {h_lines ++ b_lines, struct!(mod, Map.put(attrs, :header, hdr))}
      end
    )
  end

  defp atsp_gen(item_number) do
    cpts_gen = member_of(Map.keys(CT0020.party_transaction_statuses()))

    fixed_list([
      crest_header_gen("ATSP", [3], :response, :required, item_number),
      max_an(16),
      opt(max_q(16)),
      ctxs_gen(),
      cpts_gen,
      cpts_gen,
      timestamp_gen(),
      ctxt_gen(),
      opt(max_n(4)),
      flag_gen()
    ])
    |> map(fn [
                {h_lines, hdr},
                itxn,
                ref,
                ctxs,
                cpts,
                ccts,
                {ssch_w, ssch},
                ctxt,
                nsdn,
                {fptu_w, fptu}
              ] ->
      {b_lines, attrs} =
        build_fields([
          {:req, ":79:/ITXN/", :transaction_id, itxn, itxn},
          {:opt, ":20:", :transaction_reference, ref},
          {:req, ":79:/CTXS/", :transaction_status, ctxs, ctxs},
          {:req, ":79:/CPTS/", :party_transaction_status, cpts, cpts},
          {:req, ":79:/CCTS/", :counterparty_transaction_status, ccts, ccts},
          {:req, ":79:/SSCH/", :status_changed_timestamp, ssch_w, ssch},
          {:req, ":79:/CTXT/", :transaction_type, ctxt, ctxt},
          {:opt_pair, ":79:/NSDN/", :stock_deposit_link_drop_number, nsdn},
          {:req, ":79:/FPTU/", :pending_transaction_update, fptu_w, fptu}
        ])

      {h_lines ++ b_lines, struct!(ATSP, Map.put(attrs, :header, hdr))}
    end)
  end

  defp asmp_gen(item_number) do
    fixed_list([
      crest_header_gen("ASMP", [2], :response, :required, item_number),
      max_an(16),
      opt(max_q(16)),
      nullable_s(8),
      ctxt_gen(),
      isin_gen(),
      decimal_gen(15),
      member_of(["CREDIT", "DEBIT"])
    ])
    |> map(fn [{h_lines, hdr}, itxn, ref, {aw, a}, ctxt, {iw, i}, {qw, q, _}, dc] ->
      {b_lines, attrs} =
        build_fields([
          {:req, ":79:/ITXN/", :transaction_id, itxn, itxn},
          {:opt, ":20:", :transaction_reference, ref},
          {:req, ":83C:", :account_id, aw, a},
          {:req, ":79:/CTXT/", :transaction_type, ctxt, ctxt},
          {:req, ":35B:", :isin, iw, i},
          {:req, ":35A:", :quantity, qw, q},
          {:req, ":23:", :debit_or_credit, dc, dc}
        ])

      {h_lines ++ b_lines, struct!(ASMP, Map.put(attrs, :header, hdr))}
    end)
  end

  defp aftq_gen(item_number) do
    map(crest_header_gen("AFTQ", [1], :request, :required, item_number), fn {h_lines, hdr} ->
      {h_lines, %AFTQ{header: hdr}}
    end)
  end

  defp aftp_gen(item_number) do
    fixed_list([
      crest_header_gen("AFTP", [1], :response, :required, item_number),
      max_n(2),
      max_n(2),
      date_gen(),
      fixed_decimal_gen(16, 2),
      max_an(16),
      opt(max_q(16)),
      ctxt_gen(),
      opt(max_an(5)),
      member_of(Map.keys(CT0020.sse_failure_reasons())),
      flag_gen()
    ])
    |> map(fn [
                {h_lines, hdr},
                {nspb_w, nspb},
                {nsrp_w, nsrp},
                {eisd_w, eisd},
                {vsam_w, vsam, _},
                itxn,
                ref,
                ctxt,
                icop,
                csfr,
                {ffrx_w, ffrx}
              ] ->
      {b_lines, attrs} =
        build_fields([
          {:req, ":79:/NSPB/", :sequence_priority_band, nspb_w, nspb},
          {:req, ":79:/NSRP/", :sequence_resource_priority, nsrp_w, nsrp},
          {:req, ":79:/EISD/", :intended_settlement_date, eisd_w, eisd},
          {:req, ":79:/VSAM/", :sequence_amount, vsam_w, vsam},
          {:req, ":79:/ITXN/", :transaction_id, itxn, itxn},
          {:opt, ":20:", :transaction_reference, ref},
          {:req, ":79:/CTXT/", :transaction_type, ctxt, ctxt},
          {:opt, ":79:/ICOP/", :counterparty_id, icop},
          {:req, ":79:/CSFR/", :sse_failure_reason, csfr, csfr},
          {:req, ":79:/FFRX/", :fail_received, ffrx_w, ffrx}
        ])

      {h_lines ++ b_lines, struct!(AFTP, Map.put(attrs, :header, hdr))}
    end)
  end

  defp certificate_gen do
    cert_gen = one_of([constant({"", nil}), map(max_x(12), &{&1, &1})])
    folio_gen = one_of([constant({"", nil}), map(max_x(25), &{&1, &1})])

    map(tuple({cert_gen, folio_gen}), fn {{cw, c}, {fw, f}} ->
      {[":35E:#{cw}", ":35F:#{fw}"],
       %Certificate{certificate_number: c, registrars_account_folio_number: f}}
    end)
  end

  defp investor_gen do
    fixed_list([
      civt_gen(),
      max_y(40),
      max_y(35),
      opt(max_y(35)),
      opt(max_y(35)),
      opt(max_y(35)),
      opt(max_y(35)),
      opt(max_upper_y(8)),
      opt(fixed_a(2))
    ])
    |> map(fn [civt, minv, a1, a2, a3, a4, a5, apcd, acty] ->
      {lines, attrs} =
        build_fields([
          {:req, ":79:/CIVT/", :investor_type, civt, civt},
          {:req, ":79:/MINV/", :name_investor, minv, minv},
          {:req, ":79:/ALN1/", :address_line_1, a1, a1},
          {:opt, ":79:/ALN2/", :address_line_2, a2},
          {:opt, ":79:/ALN3/", :address_line_3, a3},
          {:opt, ":79:/ALN4/", :address_line_4, a4},
          {:opt, ":79:/ALN5/", :address_line_5, a5},
          {:opt, ":79:/APCD/", :post_code, apcd},
          {:opt, ":79:/ACTY/", :country_of_addressee, acty}
        ])

      {lines, struct!(Investor, attrs)}
    end)
  end

  # --- Adversarial / semi-valid fuzz generators ---

  def adversarial_wire_gen do
    line_gen =
      frequency([
        {5,
         map(
           tuple({member_of(@known_tags), adversarial_value_gen()}),
           fn {tag, val} -> tag <> val end
         )},
        {2, map(member_of(@sub_types), &":79:/HSMT/#{&1}")},
        {1, binary(max_length: 40)}
      ])

    sep_gen = member_of(["\r\n", "\n", "\r", "\r\n\r\n", ""])

    map(tuple({list_of(line_gen, max_length: 40), sep_gen, sep_gen}), fn {lines, sep, tail} ->
      Enum.join(lines, sep) <> tail
    end)
  end

  defp adversarial_value_gen do
    one_of([
      constant(""),
      constant("001"),
      constant("002"),
      constant("00000001"),
      constant("00000002"),
      constant("00000000"),
      constant("L"),
      constant("0"),
      constant("1"),
      constant("99"),
      constant("ISIN GB0010020041"),
      constant("26000,"),
      constant("N26000,"),
      constant("N0,00"),
      constant("GBP55000,00"),
      constant("GBPN12,50"),
      constant("15,00"),
      constant("20.00"),
      constant("20250917090000123456"),
      constant("        "),
      member_of(@sub_types),
      string(:printable, max_length: 30),
      binary(max_length: 30)
    ])
  end

  def mutate_binary_gen(binary) when is_binary(binary) and byte_size(binary) > 0 do
    size = byte_size(binary)

    one_of([
      # Flip one byte
      map(tuple({integer(0..(size - 1)), integer(0..255)}), fn {pos, byte} ->
        <<pre::binary-size(^pos), _orig, post::binary>> = binary
        <<pre::binary, byte, post::binary>>
      end),
      # Truncate
      map(integer(0..(size - 1)), fn len -> binary_part(binary, 0, len) end),
      # Delete a slice
      map(tuple({integer(0..(size - 1)), integer(1..min(size, 32))}), fn {pos, len} ->
        actual_len = min(len, size - pos)
        <<pre::binary-size(^pos), _drop::binary-size(^actual_len), post::binary>> = binary
        pre <> post
      end),
      # Insert random bytes
      map(tuple({integer(0..size), binary(min_length: 1, max_length: 24)}), fn {pos, ins} ->
        <<pre::binary-size(^pos), post::binary>> = binary
        pre <> ins <> post
      end),
      # Line-level mutation (drop, duplicate, swap, or inject control marker)
      mutate_lines_gen(binary)
    ])
  end

  defp mutate_lines_gen(binary) do
    lines = binary |> String.trim_trailing("\r\n") |> :binary.split("\r\n", [:global])
    count = length(lines)

    one_of([
      map(integer(0..(count - 1)), fn i ->
        lines |> List.delete_at(i) |> join_crlf()
      end),
      map(integer(0..(count - 1)), fn i ->
        lines |> List.insert_at(i, Enum.at(lines, i)) |> join_crlf()
      end),
      map(tuple({integer(0..(count - 1)), integer(0..(count - 1))}), fn {i, j} ->
        li = Enum.at(lines, i)
        lj = Enum.at(lines, j)

        lines
        |> List.replace_at(i, lj)
        |> List.replace_at(j, li)
        |> join_crlf()
      end),
      map(
        tuple(
          {integer(0..count),
           member_of([":79:/HSMT/ONKP", ":79:/HSMT/ZTLR", ":18A:0", ":18A:99"])}
        ),
        fn {i, extra} ->
          lines |> List.insert_at(i, extra) |> join_crlf()
        end
      )
    ])
  end

  # --- Helpers ---

  defp join_crlf([]), do: ""
  defp join_crlf(lines), do: Enum.join(lines, "\r\n") <> "\r\n"

  defp opt(gen), do: one_of([constant(nil), gen])

  defp ascii_string(alphabet, min_len, max_len) do
    map(
      list_of(member_of(alphabet), min_length: min_len, max_length: max_len),
      &IO.iodata_to_binary/1
    )
  end

  defp pad(n, width), do: n |> Integer.to_string() |> String.pad_leading(width, "0")

  defp build_fields(entries) do
    Enum.reduce(entries, {[], %{}}, fn
      {:req, prefix, attr, wire, val}, {lines, acc} ->
        {[prefix <> wire | lines], Map.put(acc, attr, val)}

      {:opt, _prefix, _attr, nil}, state ->
        state

      {:opt, prefix, attr, val}, {lines, acc} ->
        {[prefix <> val | lines], Map.put(acc, attr, val)}

      {:opt_pair, _prefix, _attr, nil}, state ->
        state

      {:opt_pair, prefix, attr, {wire, val}}, {lines, acc} ->
        {[prefix <> wire | lines], Map.put(acc, attr, val)}

      {:opt_dec, _prefix, _attr, nil}, state ->
        state

      {:opt_dec, prefix, attr, {wire, dec, _}}, {lines, acc} ->
        {[prefix <> wire | lines], Map.put(acc, attr, dec)}

      {:opt_sdec, _prefix, _attr, nil}, state ->
        state

      {:opt_sdec, prefix, attr, {wire, dec, _, _}}, {lines, acc} ->
        {[prefix <> wire | lines], Map.put(acc, attr, dec)}
    end)
    |> then(fn {lines, acc} -> {Enum.reverse(lines), acc} end)
  end
end
