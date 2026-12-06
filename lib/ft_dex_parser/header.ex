defmodule FtDexParser.Header do
  @moduledoc """
  File transfer header sub-message (`ZHDR`), per Section 3.2.2.
  """

  alias FtDexParser.{Error, Field, Template, Types}

  @enforce_keys [
    :sub_message_type,
    :version,
    :mode,
    :item_number,
    :sequence_number,
    :user_id,
    :operator_reference
  ]
  defstruct [
    :sub_message_type,
    :version,
    :mode,
    :item_number,
    :response_split_number,
    :more_response_files,
    :sequence_number,
    :user_id,
    :operator_reference
  ]

  @type t :: %__MODULE__{
          sub_message_type: String.t(),
          version: non_neg_integer(),
          mode: String.t(),
          item_number: non_neg_integer(),
          response_split_number: pos_integer() | nil,
          more_response_files: boolean() | nil,
          sequence_number: pos_integer(),
          user_id: String.t(),
          operator_reference: String.t()
        }

  @template [
    {{"79", "HSMT"}, :sub_message_type, :required, {:fixed_a, 4}},
    {{"79", "HVRN"}, :version, :required, {:fixed_n, 3}},
    {{"79", "HMDE"}, :mode, :required, {:enum, {:fixed_a, 1}, Types.modes()}},
    {{"79", "HSEQ"}, :item_number, :required, {:fixed_n, 8}},
    {{"79", "HRSC"}, :response_split, :optional, :response_split},
    {{"79", "UFTQ"}, :sequence_number, :required, :sequence_number},
    {{"79", "IUSE"}, :user_id, :required, :bic},
    {{"79", "UOPR"}, :operator_reference, :required, {:max_X, 8}}
  ]

  @doc """
  Parses a `ZHDR` sub-message from a list of tokenized fields.
  """
  @spec parse([Field.t()]) :: {:ok, t()} | {:error, Error.t()}
  def parse([%Field{tag: "79", codeword: "HSMT", value: "ZHDR"} | _] = fields) do
    with {:ok, attrs} <- Template.parse(fields, @template) do
      {split_num, more?} =
        case Map.get(attrs, :response_split) do
          {n, flag} -> {n, flag}
          nil -> {nil, nil}
        end

      {:ok,
       %__MODULE__{
         sub_message_type: attrs.sub_message_type,
         version: attrs.version,
         mode: attrs.mode,
         item_number: attrs.item_number,
         response_split_number: split_num,
         more_response_files: more?,
         sequence_number: attrs.sequence_number,
         user_id: attrs.user_id,
         operator_reference: attrs.operator_reference
       }}
    end
  end

  def parse([%Field{} = first | _]) do
    {:error,
     Error.new(
       :invalid_header,
       "expected file transfer header ZHDR, got #{inspect(first.value)}",
       line: first.line,
       field: Field.format_key(first)
     )}
  end

  def parse([]) do
    {:error, Error.new(:invalid_header, "missing file transfer header ZHDR")}
  end

  @doc """
  Returns `true` if this header belongs to a response file from CREST
  (indicated by the presence of `:79:/HRSC/`).
  """
  @spec response?(t()) :: boolean()
  def response?(%__MODULE__{response_split_number: split}), do: split != nil
end
