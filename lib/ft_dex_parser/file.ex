defmodule FtDexParser.File do
  @moduledoc """
  Represents a complete CREST FT DEX file transfer message (`ZHDR`, one or more
  data sub-messages, and `ZTLR`).
  """

  alias FtDexParser.{Header, RawSubMessage, Trailer}

  alias FtDexParser.Messages.{
    LCRP,
    LPPP,
    LRAP,
    LRRA,
    LRRQ,
    LSDP,
    LSRP,
    LSTP,
    LSWP,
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
