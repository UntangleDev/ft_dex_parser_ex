defmodule FtDexParser.File do
  @moduledoc """
  Represents a complete CREST FT DEX file transfer message (`ZHDR`, one or more
  data sub-messages, and `ZTLR`).
  """

  alias FtDexParser.{Header, RawSubMessage, Trailer}

  alias FtDexParser.Messages.{
    ABAN,
    ABTP,
    ABTQ,
    ACXP,
    ACXQ,
    AEAD,
    AEAN,
    ASCD,
    ASCN,
    ATMP,
    ATMQ,
    AUBD,
    AUBN,
    AUBP,
    AUBQ,
    AVCA,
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
          ASCN.t()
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
