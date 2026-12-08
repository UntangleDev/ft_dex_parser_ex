defmodule FtDexParser.Types do
  @moduledoc """
  Component format parsers and validators per Chapter 3.5, Annex A, and Annex B
  of the Euroclear UK & International File Transfer Data Exchange Manual v29.0.
  """

  import FtDexParser.Chars

  alias FtDexParser.Money

  @type spec ::
          {:fixed_n, pos_integer()}
          | {:max_n, pos_integer()}
          | {:fixed_a, pos_integer()}
          | {:max_a, pos_integer()}
          | {:fixed_an, pos_integer()}
          | {:max_an, pos_integer()}
          | {:max_s, pos_integer()}
          | {:max_x, pos_integer()}
          | {:max_X, pos_integer()}
          | {:max_y, pos_integer()}
          | {:max_Y, pos_integer()}
          | {:max_w, pos_integer()}
          | {:max_W, pos_integer()}
          | {:max_q, pos_integer()}
          | {:max_Q, pos_integer()}
          | {:decimal, pos_integer()}
          | {:fixed_decimal, pos_integer(), pos_integer()}
          | {:signed_fixed_decimal, pos_integer(), pos_integer()}
          | :flag
          | :date
          | :time
          | :timestamp
          | :isin
          | :bic
          | :signed_amount
          | :unsigned_amount
          | :signed_quantity
          | :response_split
          | :sequence_number
          | {:enum, spec(), %{String.t() => String.t()}}

  # Annex A2.975 MODE (:79:/HMDE/)
  @modes %{
    "L" => "Live",
    "R" => "Test",
    "T" => "Trialling E",
    "C" => "Trialling F",
    "G" => "Trialling G",
    "O" => "Trialling H",
    "P" => "Trialling P",
    "Q" => "Trialling Q",
    "V" => "Trialling V",
    "N" => "Trialling N"
  }

  @doc """
  Returns the map of valid CREST message mode codes (Annex A2.975).
  """
  @spec modes() :: %{String.t() => String.t()}
  def modes, do: @modes

  @doc """
  Parses and validates a raw component value according to `spec`.
  """
  @spec parse(binary(), spec()) :: {:ok, term()} | {:error, String.t()}
  def parse(value, {:fixed_n, len}) when is_binary(value) do
    if byte_size(value) == len do
      case parse_uint(value, 0) do
        {:ok, n} -> {:ok, n}
        :error -> {:error, "expected fixed #{len}-digit number, got #{inspect(value)}"}
      end
    else
      {:error, "expected fixed #{len}-digit number, got #{inspect(value)}"}
    end
  end

  def parse(value, {:max_n, max}) when is_binary(value) do
    if byte_size(value) in 1..max do
      case parse_uint(value, 0) do
        {:ok, n} -> {:ok, n}
        :error -> {:error, "expected 1..#{max} digit number, got #{inspect(value)}"}
      end
    else
      {:error, "expected 1..#{max} digit number, got #{inspect(value)}"}
    end
  end

  def parse(value, {:fixed_a, len}) when is_binary(value) do
    if byte_size(value) == len and all_upper?(value) do
      {:ok, value}
    else
      {:error, "expected fixed #{len} uppercase letters, got #{inspect(value)}"}
    end
  end

  def parse(value, {:max_a, max}) when is_binary(value) do
    if byte_size(value) in 1..max and all_upper?(value) do
      {:ok, value}
    else
      {:error, "expected 1..#{max} uppercase letters, got #{inspect(value)}"}
    end
  end

  def parse(value, {:fixed_an, len}) when is_binary(value) do
    if byte_size(value) == len and all_upper_alnum?(value) do
      {:ok, value}
    else
      {:error, "expected fixed #{len} uppercase alphanumeric characters, got #{inspect(value)}"}
    end
  end

  def parse(value, {:max_an, max}) when is_binary(value) do
    if byte_size(value) in 1..max and all_upper_alnum?(value) do
      {:ok, value}
    else
      {:error, "expected 1..#{max} uppercase alphanumeric characters, got #{inspect(value)}"}
    end
  end

  def parse(value, {:max_s, max}) when is_binary(value) do
    if byte_size(value) in 1..max and (all_upper_alnum?(value) or all_spaces?(value)) do
      {:ok, value}
    else
      {:error,
       "expected 1..#{max} uppercase alphanumeric characters (no embedded spaces) or all spaces, got #{inspect(value)}"}
    end
  end

  def parse(value, {:max_x, max}) when is_binary(value) do
    cond do
      byte_size(value) not in 1..max ->
        {:error, "expected 1..#{max} CREST x characters, got #{inspect(value)}"}

      all_spaces?(value) ->
        {:error, "CREST x component must not consist of all spaces"}

      not all_crest_x?(value) ->
        {:error, "contains characters outside CREST x character set: #{inspect(value)}"}

      true ->
        {:ok, value}
    end
  end

  def parse(value, {:max_X, max}) when is_binary(value) do
    cond do
      byte_size(value) not in 1..max ->
        {:error, "expected 1..#{max} CREST X characters, got #{inspect(value)}"}

      all_spaces?(value) ->
        {:error, "CREST X component must not consist of all spaces"}

      not all_crest_upper_x?(value) ->
        {:error, "contains characters outside CREST X character set: #{inspect(value)}"}

      true ->
        {:ok, value}
    end
  end

  def parse(value, {:max_y, max}) when is_binary(value) do
    cond do
      byte_size(value) not in 1..max ->
        {:error, "expected 1..#{max} CREST y characters, got #{inspect(value)}"}

      not all_crest_y?(value) ->
        {:error, "contains characters outside CREST y character set: #{inspect(value)}"}

      true ->
        {:ok, value}
    end
  end

  def parse(value, {:max_Y, max}) when is_binary(value) do
    cond do
      byte_size(value) not in 1..max ->
        {:error, "expected 1..#{max} CREST Y characters, got #{inspect(value)}"}

      not all_crest_upper_y?(value) ->
        {:error, "contains characters outside CREST Y character set: #{inspect(value)}"}

      true ->
        {:ok, value}
    end
  end

  def parse(value, {:max_w, max}) when is_binary(value) do
    cond do
      byte_size(value) not in 1..max ->
        {:error, "expected 1..#{max} CREST w characters, got #{inspect(value)}"}

      not all_swift?(value) ->
        {:error, "contains characters outside CREST w character set: #{inspect(value)}"}

      true ->
        {:ok, value}
    end
  end

  def parse(value, {:max_W, max}) when is_binary(value) do
    cond do
      byte_size(value) not in 1..max ->
        {:error, "expected 1..#{max} CREST W characters, got #{inspect(value)}"}

      not all_swift_upper?(value) ->
        {:error, "contains characters outside CREST W character set: #{inspect(value)}"}

      true ->
        {:ok, value}
    end
  end

  def parse(value, {:max_q, max}) when is_binary(value) do
    cond do
      byte_size(value) not in 1..max ->
        {:error, "expected 1..#{max} CREST q characters, got #{inspect(value)}"}

      not all_swift?(value) ->
        {:error, "contains characters outside CREST q character set: #{inspect(value)}"}

      String.starts_with?(value, "/") or String.ends_with?(value, "/") ->
        {:error, "CREST q component must not begin or end with '/': #{inspect(value)}"}

      :binary.match(value, "//") != :nomatch ->
        {:error, "CREST q component must not contain '//': #{inspect(value)}"}

      true ->
        {:ok, value}
    end
  end

  def parse(value, {:max_Q, max}) when is_binary(value) do
    cond do
      byte_size(value) not in 1..max ->
        {:error, "expected 1..#{max} CREST Q characters, got #{inspect(value)}"}

      not all_swift_upper?(value) ->
        {:error, "contains characters outside CREST Q character set: #{inspect(value)}"}

      String.starts_with?(value, "/") or String.ends_with?(value, "/") ->
        {:error, "CREST Q component must not begin or end with '/': #{inspect(value)}"}

      :binary.match(value, "//") != :nomatch ->
        {:error, "CREST Q component must not contain '//': #{inspect(value)}"}

      true ->
        {:ok, value}
    end
  end

  def parse(value, {:decimal, max}) when is_binary(value) do
    parse_decimal(value, max)
  end

  def parse(value, {:fixed_decimal, max_int, max_frac})
      when is_binary(value) and max_int >= 1 and max_frac >= 1 do
    parse_fixed_decimal(value, max_int, max_frac)
  end

  def parse(<<"N", rest::binary>>, {:signed_fixed_decimal, max_int, max_frac})
      when max_int >= 1 and max_frac >= 1 do
    case parse_fixed_decimal(rest, max_int, max_frac, -1) do
      {:ok, dec} ->
        {:ok, dec}

      {:error, reason} ->
        {:error, "invalid signed decimal [N]#{max_int}n,#{max_frac}n: #{reason}"}
    end
  end

  def parse(value, {:signed_fixed_decimal, max_int, max_frac})
      when is_binary(value) and max_int >= 1 and max_frac >= 1 do
    case parse_fixed_decimal(value, max_int, max_frac, 1) do
      {:ok, dec} ->
        {:ok, dec}

      {:error, reason} ->
        {:error, "invalid signed decimal [N]#{max_int}n,#{max_frac}n: #{reason}"}
    end
  end

  def parse("Y", :flag), do: {:ok, true}
  def parse("N", :flag), do: {:ok, false}

  def parse(value, :flag) when is_binary(value) do
    {:error, "expected flag 'Y' or 'N', got #{inspect(value)}"}
  end

  def parse(<<y1, y2, y3, y4, m1, m2, d1, d2>> = value, :date)
      when is_digit(y1) and is_digit(y2) and is_digit(y3) and is_digit(y4) and
             is_digit(m1) and is_digit(m2) and is_digit(d1) and is_digit(d2) do
    y = (y1 - ?0) * 1000 + (y2 - ?0) * 100 + (y3 - ?0) * 10 + (y4 - ?0)
    m = (m1 - ?0) * 10 + (m2 - ?0)
    d = (d1 - ?0) * 10 + (d2 - ?0)

    case Date.new(y, m, d) do
      {:ok, date} -> {:ok, date}
      {:error, _} -> {:error, "expected valid 8-digit CCYYMMDD date, got #{inspect(value)}"}
    end
  end

  def parse(value, :date) when is_binary(value) do
    {:error, "expected valid 8-digit CCYYMMDD date, got #{inspect(value)}"}
  end

  def parse(<<h1, h2, m1, m2, s1, s2>> = value, :time)
      when is_digit(h1) and is_digit(h2) and is_digit(m1) and is_digit(m2) and
             is_digit(s1) and is_digit(s2) do
    h = (h1 - ?0) * 10 + (h2 - ?0)
    m = (m1 - ?0) * 10 + (m2 - ?0)
    s = (s1 - ?0) * 10 + (s2 - ?0)

    case Time.new(h, m, s) do
      {:ok, time} -> {:ok, time}
      {:error, _} -> {:error, "expected valid 6-digit HHMMSS time, got #{inspect(value)}"}
    end
  end

  def parse(value, :time) when is_binary(value) do
    {:error, "expected valid 6-digit HHMMSS time, got #{inspect(value)}"}
  end

  def parse(
        <<y1, y2, y3, y4, mo1, mo2, d1, d2, h1, h2, mi1, mi2, s1, s2, u1, u2, u3, u4, u5, u6>> =
          value,
        :timestamp
      )
      when is_digit(y1) and is_digit(y2) and is_digit(y3) and is_digit(y4) and
             is_digit(mo1) and is_digit(mo2) and is_digit(d1) and is_digit(d2) and
             is_digit(h1) and is_digit(h2) and is_digit(mi1) and is_digit(mi2) and
             is_digit(s1) and is_digit(s2) and is_digit(u1) and is_digit(u2) and
             is_digit(u3) and is_digit(u4) and is_digit(u5) and is_digit(u6) do
    y = (y1 - ?0) * 1000 + (y2 - ?0) * 100 + (y3 - ?0) * 10 + (y4 - ?0)
    mo = (mo1 - ?0) * 10 + (mo2 - ?0)
    d = (d1 - ?0) * 10 + (d2 - ?0)
    h = (h1 - ?0) * 10 + (h2 - ?0)
    mi = (mi1 - ?0) * 10 + (mi2 - ?0)
    s = (s1 - ?0) * 10 + (s2 - ?0)

    us =
      (u1 - ?0) * 100_000 + (u2 - ?0) * 10_000 + (u3 - ?0) * 1000 +
        (u4 - ?0) * 100 + (u5 - ?0) * 10 + (u6 - ?0)

    case NaiveDateTime.new(y, mo, d, h, mi, s, {us, 6}) do
      {:ok, ndt} ->
        {:ok, ndt}

      {:error, _} ->
        {:error, "expected valid 20-digit CCYYMMDDHHMMSSSSSSSS timestamp, got #{inspect(value)}"}
    end
  end

  def parse(value, :timestamp) when is_binary(value) do
    {:error, "expected valid 20-digit CCYYMMDDHHMMSSSSSSSS timestamp, got #{inspect(value)}"}
  end

  def parse(<<"ISIN ", isin::binary-size(12)>>, :isin) do
    if all_upper_alnum?(isin) do
      {:ok, isin}
    else
      {:error,
       "expected 'ISIN ' followed by 12 uppercase alphanumeric characters, got #{inspect("ISIN " <> isin)}"}
    end
  end

  def parse(value, :isin) when is_binary(value) do
    {:error,
     "expected 'ISIN ' followed by 12 uppercase alphanumeric characters, got #{inspect(value)}"}
  end

  def parse(value, :bic) when is_binary(value) do
    valid? =
      case value do
        <<bank::binary-size(4), country::binary-size(2), loc::binary-size(2)>> ->
          all_upper?(bank) and all_upper?(country) and all_upper_alnum?(loc)

        <<bank::binary-size(4), country::binary-size(2), loc::binary-size(2),
          branch::binary-size(3)>> ->
          all_upper?(bank) and all_upper?(country) and all_upper_alnum?(loc) and
            all_upper_alnum?(branch)

        _ ->
          false
      end

    if valid? do
      {:ok, value}
    else
      {:error, "expected Type 5 BIC (4a2a2an[3an]), got #{inspect(value)}"}
    end
  end

  def parse(<<currency::binary-size(3), amount::binary>>, :signed_amount) do
    with true <- all_upper?(currency),
         {:ok, normalized} <- parse(amount, :signed_quantity) do
      {:ok, %Money{currency: currency, amount: normalized}}
    else
      false ->
        {:error, "expected 3-letter uppercase ISO 4217 currency code, got #{inspect(currency)}"}

      {:error, reason} ->
        {:error, "invalid amount in Type 1 field: #{reason}"}
    end
  end

  def parse(value, :signed_amount) when is_binary(value) do
    {:error, "expected Type 1 signed amount (3a[N]15d), got #{inspect(value)}"}
  end

  def parse(<<currency::binary-size(3), amount::binary>>, :unsigned_amount) do
    with true <- all_upper?(currency),
         {:ok, normalized} <- parse_decimal(amount, 15) do
      {:ok, %Money{currency: currency, amount: normalized}}
    else
      false ->
        {:error, "expected 3-letter uppercase ISO 4217 currency code, got #{inspect(currency)}"}

      {:error, reason} ->
        {:error, "invalid amount in Type 2 field: #{reason}"}
    end
  end

  def parse(value, :unsigned_amount) when is_binary(value) do
    {:error, "expected Type 2 unsigned amount (3a15d), got #{inspect(value)}"}
  end

  def parse(<<"N", rest::binary>>, :signed_quantity) do
    case parse_decimal(rest, 15, -1) do
      {:ok, dec} -> {:ok, dec}
      {:error, reason} -> {:error, "invalid Type 3 signed quantity: #{reason}"}
    end
  end

  def parse(value, :signed_quantity) when is_binary(value) do
    case parse_decimal(value, 15, 1) do
      {:ok, dec} -> {:ok, dec}
      {:error, reason} -> {:error, "invalid Type 3 signed quantity: #{reason}"}
    end
  end

  def parse(<<s1, s2, s3, code>>, :response_split)
      when is_digit(s1) and is_digit(s2) and is_digit(s3) and code in [?0, ?1] do
    n = (s1 - ?0) * 100 + (s2 - ?0) * 10 + (s3 - ?0)

    if n >= 1 do
      {:ok, {n, code == ?1}}
    else
      {:error,
       "expected 3-digit split number (>= 001) followed by '0' or '1', got #{inspect(<<s1, s2, s3, code>>)}"}
    end
  end

  def parse(<<_::binary-size(4)>> = value, :response_split) do
    {:error,
     "expected 3-digit split number (>= 001) followed by '0' or '1', got #{inspect(value)}"}
  end

  def parse(value, :response_split) when is_binary(value) do
    {:error,
     "expected fixed 4-digit response split number and code (3n1n), got #{inspect(value)}"}
  end

  def parse(value, :sequence_number) when is_binary(value) do
    with {:ok, n} <- parse(value, {:fixed_n, 7}),
         true <- n >= 1 do
      {:ok, n}
    else
      _ ->
        {:error,
         "expected 7-digit sequence number between 0000001 and 9999999, got #{inspect(value)}"}
    end
  end

  def parse(value, {:enum, base_spec, valid_map}) when is_binary(value) and is_map(valid_map) do
    with {:ok, parsed} <- parse(value, base_spec) do
      if Map.has_key?(valid_map, parsed) do
        {:ok, parsed}
      else
        allowed = valid_map |> Map.keys() |> Enum.sort() |> Enum.join(", ")
        {:error, "invalid code #{inspect(parsed)}; allowed values: #{allowed}"}
      end
    end
  end

  # Section 3.5.7: zd where max includes the mandatory decimal comma.
  defp parse_decimal(value, max, sign \\ 1) do
    size = byte_size(value)

    if size < 2 or size > max do
      {:error, "expected decimal of length 2..#{max} including ',', got #{inspect(value)}"}
    else
      case parse_dec_int(value, 0, false) do
        {:ok, coef, frac_len} ->
          {:ok, Decimal.new(sign, coef, -frac_len)}

        :missing_comma ->
          {:error,
           "decimal must have at least one integer digit and a mandatory ',', got #{inspect(value)}"}

        :invalid_char ->
          {:error, "decimal must contain only digits and a single ',', got #{inspect(value)}"}
      end
    end
  end

  defp parse_dec_int(<<c, rest::binary>>, acc, _has_int?) when is_digit(c) do
    parse_dec_int(rest, acc * 10 + (c - ?0), true)
  end

  defp parse_dec_int(<<",", rest::binary>>, acc, true) do
    parse_dec_frac(rest, acc, 0)
  end

  defp parse_dec_int(<<",", _::binary>>, _acc, false), do: :missing_comma
  defp parse_dec_int(<<>>, _acc, _has_int?), do: :missing_comma
  defp parse_dec_int(_, _acc, _has_int?), do: :invalid_char

  defp parse_dec_frac(<<c, rest::binary>>, acc, frac_len) when is_digit(c) do
    parse_dec_frac(rest, acc * 10 + (c - ?0), frac_len + 1)
  end

  defp parse_dec_frac(<<>>, acc, frac_len), do: {:ok, acc, frac_len}
  defp parse_dec_frac(_, _acc, _frac_len), do: :invalid_char

  # Section 3.5.7.1(b), 3.5.7.6 & 3.5.8: [N]n,n where sign and comma are additional to integer and fractional max lengths.
  defp parse_fixed_decimal(value, max_int, max_frac, sign \\ 1) do
    case parse_fixed_dec_int(value, 0, 0, max_int, max_frac) do
      {:ok, coef, frac_len} ->
        {:ok, Decimal.new(sign, coef, -frac_len)}

      :missing_comma ->
        {:error,
         "decimal #{max_int}n,#{max_frac}n must have 1..#{max_int} integer digits and a mandatory ',', got #{inspect(value)}"}

      :int_too_long ->
        {:error,
         "expected at most #{max_int} integer digits in #{max_int}n,#{max_frac}n decimal, got #{inspect(value)}"}

      :frac_too_long ->
        {:error,
         "expected at most #{max_frac} fractional digits in #{max_int}n,#{max_frac}n decimal, got #{inspect(value)}"}

      :invalid_char ->
        {:error,
         "decimal #{max_int}n,#{max_frac}n must contain only digits and a single ',', got #{inspect(value)}"}
    end
  end

  defp parse_fixed_dec_int(<<c, rest::binary>>, acc, int_len, max_int, max_frac)
       when is_digit(c) do
    if int_len < max_int do
      parse_fixed_dec_int(rest, acc * 10 + (c - ?0), int_len + 1, max_int, max_frac)
    else
      :int_too_long
    end
  end

  defp parse_fixed_dec_int(<<",", rest::binary>>, acc, int_len, _max_int, max_frac)
       when int_len >= 1 do
    parse_fixed_dec_frac(rest, acc, 0, max_frac)
  end

  defp parse_fixed_dec_int(<<",", _::binary>>, _acc, 0, _max_int, _max_frac), do: :missing_comma
  defp parse_fixed_dec_int(<<>>, _acc, _int_len, _max_int, _max_frac), do: :missing_comma
  defp parse_fixed_dec_int(_, _acc, _int_len, _max_int, _max_frac), do: :invalid_char

  defp parse_fixed_dec_frac(<<c, rest::binary>>, acc, frac_len, max_frac) when is_digit(c) do
    if frac_len < max_frac do
      parse_fixed_dec_frac(rest, acc * 10 + (c - ?0), frac_len + 1, max_frac)
    else
      :frac_too_long
    end
  end

  defp parse_fixed_dec_frac(<<>>, acc, frac_len, _max_frac), do: {:ok, acc, frac_len}
  defp parse_fixed_dec_frac(_, _acc, _frac_len, _max_frac), do: :invalid_char

  defp parse_uint(<<c, rest::binary>>, acc) when is_digit(c) do
    parse_uint(rest, acc * 10 + (c - ?0))
  end

  defp parse_uint(<<>>, acc), do: {:ok, acc}
  defp parse_uint(_, _acc), do: :error

  defp all_upper?(<<>>), do: true
  defp all_upper?(<<c, rest::binary>>) when is_upper(c), do: all_upper?(rest)
  defp all_upper?(_), do: false

  defp all_upper_alnum?(<<>>), do: true
  defp all_upper_alnum?(<<c, rest::binary>>) when is_upper_alnum(c), do: all_upper_alnum?(rest)
  defp all_upper_alnum?(_), do: false

  defp all_spaces?(<<>>), do: true
  defp all_spaces?(<<?\s, rest::binary>>), do: all_spaces?(rest)
  defp all_spaces?(_), do: false

  defp all_swift?(<<>>), do: true
  defp all_swift?(<<c, rest::binary>>) when is_swift(c), do: all_swift?(rest)
  defp all_swift?(_), do: false

  defp all_swift_upper?(<<>>), do: true
  defp all_swift_upper?(<<c, rest::binary>>) when is_swift_upper(c), do: all_swift_upper?(rest)
  defp all_swift_upper?(_), do: false

  defp all_crest_x?(<<>>), do: true
  defp all_crest_x?(<<c, rest::binary>>) when is_crest_x(c), do: all_crest_x?(rest)
  defp all_crest_x?(_), do: false

  defp all_crest_upper_x?(<<>>), do: true

  defp all_crest_upper_x?(<<c, rest::binary>>) when is_crest_upper_x(c),
    do: all_crest_upper_x?(rest)

  defp all_crest_upper_x?(_), do: false

  defp all_crest_y?(<<>>), do: true
  defp all_crest_y?(<<c, rest::binary>>) when is_crest_y(c), do: all_crest_y?(rest)
  defp all_crest_y?(_), do: false

  defp all_crest_upper_y?(<<>>), do: true

  defp all_crest_upper_y?(<<c, rest::binary>>) when is_crest_upper_y(c),
    do: all_crest_upper_y?(rest)

  defp all_crest_upper_y?(_), do: false
end
