defmodule FtDexParser.File do
  @moduledoc """
  Represents a complete CREST FT DEX file transfer message (`ZHDR`, one or more
  data sub-messages, and `ZTLR`).
  """

  alias FtDexParser.{Header, RawSubMessage, Trailer}

  alias FtDexParser.Messages.{
    ABTP,
    ABTQ,
    AUBD,
    AUBN,
    AUBP,
    AUBQ,
    FSRP,
    FSRQ,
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
          LRRA.t()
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
          | RawSubMessage.t()

  @type t :: %__MODULE__{
          header: Header.t(),
          messages: [sub_message()],
          trailer: Trailer.t()
        }
end
