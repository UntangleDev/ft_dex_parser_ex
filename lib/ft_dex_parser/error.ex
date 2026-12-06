defmodule FtDexParser.Error do
  @moduledoc """
  Structured parse error for CREST FT DEX messages and files.
  """

  defexception [:reason, :message, :line, :field, :item_number]

  @type t :: %__MODULE__{
          reason: atom(),
          message: String.t(),
          line: pos_integer() | nil,
          field: String.t() | nil,
          item_number: non_neg_integer() | nil
        }

  @doc """
  Builds a new `%FtDexParser.Error{}` with optional location metadata.
  """
  @spec new(atom(), String.t(), keyword()) :: t()
  def new(reason, message, opts \\ []) when is_atom(reason) and is_binary(message) do
    %__MODULE__{
      reason: reason,
      message: message,
      line: Keyword.get(opts, :line),
      field: Keyword.get(opts, :field),
      item_number: Keyword.get(opts, :item_number)
    }
  end
end
