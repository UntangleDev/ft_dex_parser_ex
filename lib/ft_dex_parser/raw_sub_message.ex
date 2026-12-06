defmodule FtDexParser.RawSubMessage do
  @moduledoc """
  Fallback representation for FT DEX sub-messages whose type does not yet have a
  dedicated parser (for example `OFTP`, `OAKP`, `LCRP`, `LSDP`).
  """

  alias FtDexParser.{CrestHeader, Field}

  @enforce_keys [:header, :fields]
  defstruct [:header, :fields]

  @type t :: %__MODULE__{
          header: CrestHeader.t(),
          fields: [Field.t()]
        }
end
