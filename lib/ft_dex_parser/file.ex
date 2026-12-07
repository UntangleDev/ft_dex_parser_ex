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
    APYN,
    ARAN,
    ARCN,
    ARPN,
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
    AVCA,
    AXDN,
    FSRP,
    FSRQ,
    HIAA,
    HIDA,
    HPIA,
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
    OAKP,
    OFIQ,
    OFNP,
    OFTP,
    OFTQ,
    ONKP
  }

  @enforce_keys [:header, :messages, :trailer]
  defstruct [:header, :messages, :trailer]

  @type sub_message ::
          ADVN.t()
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
          | OFTQ.t()
          | OFTP.t()
          | OFNP.t()
          | OFIQ.t()
          | OAKP.t()
          | ONKP.t()
          | HIDA.t()
          | HIAA.t()
          | HPIA.t()
          | RawSubMessage.t()

  @type t :: %__MODULE__{
          header: Header.t(),
          messages: [sub_message()],
          trailer: Trailer.t()
        }
end
