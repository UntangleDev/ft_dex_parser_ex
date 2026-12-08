defmodule FtDexParser.Cursor do
  @moduledoc false

  # Single-pass CRLF binary component scanners.
  # Every function receives the binary positioned immediately after a field's
  # tag prefix (e.g. after ":79:/ITXN/") and returns `{:ok, value, rest}` where
  # `rest` begins right after the terminating `\r\n`, or `:error` on any
  # validation or framing failure.

  import FtDexParser.Chars

  alias FtDexParser.{Field, Money}

  # --- Integers ---

  def fixed_n(<<d1, d2, d3, "\r\n", rest::binary>>, 3)
      when is_digit(d1) and is_digit(d2) and is_digit(d3) do
    {:ok, (d1 - ?0) * 100 + (d2 - ?0) * 10 + (d3 - ?0), rest}
  end

  def fixed_n(<<d1, d2, d3, d4, d5, d6, d7, d8, "\r\n", rest::binary>>, 8)
      when is_digit(d1) and is_digit(d2) and is_digit(d3) and is_digit(d4) and
             is_digit(d5) and is_digit(d6) and is_digit(d7) and is_digit(d8) do
    n =
      (d1 - ?0) * 10_000_000 + (d2 - ?0) * 1_000_000 + (d3 - ?0) * 100_000 +
        (d4 - ?0) * 10_000 + (d5 - ?0) * 1000 + (d6 - ?0) * 100 + (d7 - ?0) * 10 + (d8 - ?0)

    {:ok, n, rest}
  end

  def fixed_n(bin, len) when is_integer(len) and len > 0 do
    scan_fixed_n(bin, len, 0)
  end

  defp scan_fixed_n(<<"\r\n", rest::binary>>, 0, acc), do: {:ok, acc, rest}

  defp scan_fixed_n(<<c, rest::binary>>, rem, acc) when rem > 0 and is_digit(c) do
    scan_fixed_n(rest, rem - 1, acc * 10 + (c - ?0))
  end

  defp scan_fixed_n(_, _, _), do: :error

  def max_n(<<c, rest::binary>>, max) when is_digit(c) and max >= 1 do
    scan_max_n(rest, max - 1, c - ?0)
  end

  def max_n(_, _), do: :error

  defp scan_max_n(<<"\r\n", rest::binary>>, _rem, acc), do: {:ok, acc, rest}

  defp scan_max_n(<<c, rest::binary>>, rem, acc) when rem > 0 and is_digit(c) do
    scan_max_n(rest, rem - 1, acc * 10 + (c - ?0))
  end

  defp scan_max_n(_, _, _), do: :error

  def sequence_number(<<d1, d2, d3, d4, d5, d6, d7, "\r\n", rest::binary>>)
      when is_digit(d1) and is_digit(d2) and is_digit(d3) and is_digit(d4) and
             is_digit(d5) and is_digit(d6) and is_digit(d7) do
    n =
      (d1 - ?0) * 1_000_000 + (d2 - ?0) * 100_000 + (d3 - ?0) * 10_000 +
        (d4 - ?0) * 1000 + (d5 - ?0) * 100 + (d6 - ?0) * 10 + (d7 - ?0)

    if n >= 1, do: {:ok, n, rest}, else: :error
  end

  def sequence_number(_), do: :error

  def response_split(<<s1, s2, s3, code, "\r\n", rest::binary>>)
      when is_digit(s1) and is_digit(s2) and is_digit(s3) and code in [?0, ?1] do
    n = (s1 - ?0) * 100 + (s2 - ?0) * 10 + (s3 - ?0)
    if n >= 1, do: {:ok, {n, code == ?1}, rest}, else: :error
  end

  def response_split(_), do: :error

  # --- Alphabetic & alphanumeric ---

  def fixed_a(<<c1, "\r\n", rest::binary>>, 1) when is_upper(c1) do
    {:ok, <<c1>>, rest}
  end

  def fixed_a(<<c1, c2, "\r\n", rest::binary>>, 2) when is_upper(c1) and is_upper(c2) do
    {:ok, <<c1, c2>>, rest}
  end

  def fixed_a(<<c1, c2, c3, "\r\n", rest::binary>>, 3)
      when is_upper(c1) and is_upper(c2) and is_upper(c3) do
    {:ok, <<c1, c2, c3>>, rest}
  end

  def fixed_a(<<c1, c2, c3, c4, "\r\n", rest::binary>>, 4)
      when is_upper(c1) and is_upper(c2) and is_upper(c3) and is_upper(c4) do
    {:ok, <<c1, c2, c3, c4>>, rest}
  end

  def fixed_a(bin, len) when is_integer(len) and len > 4 do
    scan_fixed_a(bin, bin, len, 0)
  end

  def fixed_a(_, _), do: :error

  defp scan_fixed_a(<<"\r\n", rest::binary>>, orig, 0, len) do
    {:ok, binary_part(orig, 0, len), rest}
  end

  defp scan_fixed_a(<<c, rest::binary>>, orig, rem, len) when rem > 0 and is_upper(c) do
    scan_fixed_a(rest, orig, rem - 1, len + 1)
  end

  defp scan_fixed_a(_, _, _, _), do: :error

  def max_a(<<c, rest::binary>> = orig, max) when is_upper(c) and max >= 1 do
    scan_max_a(rest, orig, max - 1, 1)
  end

  def max_a(_, _), do: :error

  defp scan_max_a(<<"\r\n", rest::binary>>, orig, _rem, len) do
    {:ok, binary_part(orig, 0, len), rest}
  end

  defp scan_max_a(<<c, rest::binary>>, orig, rem, len) when rem > 0 and is_upper(c) do
    scan_max_a(rest, orig, rem - 1, len + 1)
  end

  defp scan_max_a(_, _, _, _), do: :error

  def fixed_an(bin, len) when is_integer(len) and len > 0 do
    scan_fixed_an(bin, bin, len, 0)
  end

  defp scan_fixed_an(<<"\r\n", rest::binary>>, orig, 0, len) do
    {:ok, binary_part(orig, 0, len), rest}
  end

  defp scan_fixed_an(<<c, rest::binary>>, orig, rem, len) when rem > 0 and is_upper_alnum(c) do
    scan_fixed_an(rest, orig, rem - 1, len + 1)
  end

  defp scan_fixed_an(_, _, _, _), do: :error

  def max_an(<<c, rest::binary>> = orig, max) when is_upper_alnum(c) and max >= 1 do
    scan_max_an(rest, orig, max - 1, 1)
  end

  def max_an(_, _), do: :error

  defp scan_max_an(<<"\r\n", rest::binary>>, orig, _rem, len) do
    {:ok, binary_part(orig, 0, len), rest}
  end

  defp scan_max_an(<<c, rest::binary>>, orig, rem, len) when rem > 0 and is_upper_alnum(c) do
    scan_max_an(rest, orig, rem - 1, len + 1)
  end

  defp scan_max_an(_, _, _, _), do: :error

  # --- CREST S, x, X, y, Y, Q ---

  def max_s(<<?\s, rest::binary>> = orig, max) when max >= 1 do
    scan_spaces(rest, orig, max - 1, 1)
  end

  def max_s(<<c, rest::binary>> = orig, max) when is_upper_alnum(c) and max >= 1 do
    scan_max_an(rest, orig, max - 1, 1)
  end

  def max_s(_, _), do: :error

  defp scan_spaces(<<"\r\n", rest::binary>>, orig, _rem, len) do
    {:ok, binary_part(orig, 0, len), rest}
  end

  defp scan_spaces(<<?\s, rest::binary>>, orig, rem, len) when rem > 0 do
    scan_spaces(rest, orig, rem - 1, len + 1)
  end

  defp scan_spaces(_, _, _, _), do: :error

  def max_x(<<c, rest::binary>> = orig, max) when is_crest_x(c) and max >= 1 do
    scan_max_x(rest, orig, max - 1, 1, c != ?\s)
  end

  def max_x(_, _), do: :error

  defp scan_max_x(<<"\r\n", rest::binary>>, orig, _rem, len, true) do
    {:ok, binary_part(orig, 0, len), rest}
  end

  defp scan_max_x(<<c, rest::binary>>, orig, rem, len, non_space?)
       when rem > 0 and is_crest_x(c) do
    scan_max_x(rest, orig, rem - 1, len + 1, non_space? or c != ?\s)
  end

  defp scan_max_x(_, _, _, _, _), do: :error

  def max_upper_x(<<c, rest::binary>> = orig, max) when is_crest_upper_x(c) and max >= 1 do
    scan_max_upper_x(rest, orig, max - 1, 1, c != ?\s)
  end

  def max_upper_x(_, _), do: :error

  defp scan_max_upper_x(<<"\r\n", rest::binary>>, orig, _rem, len, true) do
    {:ok, binary_part(orig, 0, len), rest}
  end

  defp scan_max_upper_x(<<c, rest::binary>>, orig, rem, len, non_space?)
       when rem > 0 and is_crest_upper_x(c) do
    scan_max_upper_x(rest, orig, rem - 1, len + 1, non_space? or c != ?\s)
  end

  defp scan_max_upper_x(_, _, _, _, _), do: :error

  def max_y(<<c, rest::binary>> = orig, max) when is_crest_y(c) and max >= 1 do
    scan_max_y(rest, orig, max - 1, 1)
  end

  def max_y(_, _), do: :error

  defp scan_max_y(<<"\r\n", rest::binary>>, orig, _rem, len) do
    {:ok, binary_part(orig, 0, len), rest}
  end

  defp scan_max_y(<<c, rest::binary>>, orig, rem, len) when rem > 0 and is_crest_y(c) do
    scan_max_y(rest, orig, rem - 1, len + 1)
  end

  defp scan_max_y(_, _, _, _), do: :error

  def max_upper_y(<<c, rest::binary>> = orig, max) when is_crest_upper_y(c) and max >= 1 do
    scan_max_upper_y(rest, orig, max - 1, 1)
  end

  def max_upper_y(_, _), do: :error

  defp scan_max_upper_y(<<"\r\n", rest::binary>>, orig, _rem, len) do
    {:ok, binary_part(orig, 0, len), rest}
  end

  defp scan_max_upper_y(<<c, rest::binary>>, orig, rem, len)
       when rem > 0 and is_crest_upper_y(c) do
    scan_max_upper_y(rest, orig, rem - 1, len + 1)
  end

  defp scan_max_upper_y(_, _, _, _), do: :error

  def max_w(<<c, rest::binary>> = orig, max) when is_swift(c) and max >= 1 do
    scan_max_w(rest, orig, max - 1, 1)
  end

  def max_w(_, _), do: :error

  defp scan_max_w(<<"\r\n", rest::binary>>, orig, _rem, len) do
    {:ok, binary_part(orig, 0, len), rest}
  end

  defp scan_max_w(<<c, rest::binary>>, orig, rem, len) when rem > 0 and is_swift(c) do
    scan_max_w(rest, orig, rem - 1, len + 1)
  end

  defp scan_max_w(_, _, _, _), do: :error

  def max_upper_w(<<c, rest::binary>> = orig, max) when is_swift_upper(c) and max >= 1 do
    scan_max_upper_w(rest, orig, max - 1, 1)
  end

  def max_upper_w(_, _), do: :error

  defp scan_max_upper_w(<<"\r\n", rest::binary>>, orig, _rem, len) do
    {:ok, binary_part(orig, 0, len), rest}
  end

  defp scan_max_upper_w(<<c, rest::binary>>, orig, rem, len)
       when rem > 0 and is_swift_upper(c) do
    scan_max_upper_w(rest, orig, rem - 1, len + 1)
  end

  defp scan_max_upper_w(_, _, _, _), do: :error

  def max_lower_q(<<c, rest::binary>> = orig, max)
      when is_swift(c) and c != ?/ and max >= 1 do
    scan_max_lower_q(rest, orig, max - 1, 1, false)
  end

  def max_lower_q(_, _), do: :error

  defp scan_max_lower_q(<<"\r\n", rest::binary>>, orig, _rem, len, false) do
    {:ok, binary_part(orig, 0, len), rest}
  end

  defp scan_max_lower_q(<<"/", rest::binary>>, orig, rem, len, false) when rem > 0 do
    scan_max_lower_q(rest, orig, rem - 1, len + 1, true)
  end

  defp scan_max_lower_q(<<c, rest::binary>>, orig, rem, len, _prev_slash?)
       when rem > 0 and is_swift(c) and c != ?/ do
    scan_max_lower_q(rest, orig, rem - 1, len + 1, false)
  end

  defp scan_max_lower_q(_, _, _, _, _), do: :error

  def max_q(<<c, rest::binary>> = orig, max) when is_swift_upper(c) and c != ?/ and max >= 1 do
    scan_max_q(rest, orig, max - 1, 1, false)
  end

  def max_q(_, _), do: :error

  defp scan_max_q(<<"\r\n", rest::binary>>, orig, _rem, len, false) do
    {:ok, binary_part(orig, 0, len), rest}
  end

  defp scan_max_q(<<"/", rest::binary>>, orig, rem, len, false) when rem > 0 do
    scan_max_q(rest, orig, rem - 1, len + 1, true)
  end

  defp scan_max_q(<<c, rest::binary>>, orig, rem, len, _prev_slash?)
       when rem > 0 and is_swift_upper(c) and c != ?/ do
    scan_max_q(rest, orig, rem - 1, len + 1, false)
  end

  defp scan_max_q(_, _, _, _, _), do: :error

  # --- Decimals, flags, amounts, identifiers, temporal ---

  def decimal(<<c, rest::binary>>, max) when is_digit(c) and max >= 2 do
    scan_dec_int(rest, max - 1, c - ?0, 1)
  end

  def decimal(_, _), do: :error

  def signed_quantity(<<"N", c, rest::binary>>) when is_digit(c) do
    scan_dec_int(rest, 14, c - ?0, -1)
  end

  def signed_quantity(<<c, rest::binary>>) when is_digit(c) do
    scan_dec_int(rest, 14, c - ?0, 1)
  end

  def signed_quantity(_), do: :error

  defp scan_dec_int(<<c, rest::binary>>, rem, acc, sign) when rem > 0 and is_digit(c) do
    scan_dec_int(rest, rem - 1, acc * 10 + (c - ?0), sign)
  end

  defp scan_dec_int(<<",", rest::binary>>, rem, acc, sign) when rem > 0 do
    scan_dec_frac(rest, rem - 1, acc, 0, sign)
  end

  defp scan_dec_int(_, _, _, _), do: :error

  defp scan_dec_frac(<<"\r\n", rest::binary>>, _rem, acc, frac_len, sign) do
    {:ok, Decimal.new(sign, acc, -frac_len), rest}
  end

  defp scan_dec_frac(<<c, rest::binary>>, rem, acc, frac_len, sign)
       when rem > 0 and is_digit(c) do
    scan_dec_frac(rest, rem - 1, acc * 10 + (c - ?0), frac_len + 1, sign)
  end

  defp scan_dec_frac(_, _, _, _, _), do: :error

  def fixed_decimal(<<c, rest::binary>>, max_int, max_frac)
      when is_digit(c) and max_int >= 1 and max_frac >= 1 do
    scan_fixed_dec_int(rest, max_int - 1, max_frac, c - ?0, 1)
  end

  def fixed_decimal(_, _, _), do: :error

  def signed_fixed_decimal(<<"N", c, rest::binary>>, max_int, max_frac)
      when is_digit(c) and max_int >= 1 and max_frac >= 1 do
    scan_fixed_dec_int(rest, max_int - 1, max_frac, c - ?0, -1)
  end

  def signed_fixed_decimal(<<c, rest::binary>>, max_int, max_frac)
      when is_digit(c) and max_int >= 1 and max_frac >= 1 do
    scan_fixed_dec_int(rest, max_int - 1, max_frac, c - ?0, 1)
  end

  def signed_fixed_decimal(_, _, _), do: :error

  defp scan_fixed_dec_int(<<c, rest::binary>>, rem_int, max_frac, acc, sign)
       when rem_int > 0 and is_digit(c) do
    scan_fixed_dec_int(rest, rem_int - 1, max_frac, acc * 10 + (c - ?0), sign)
  end

  defp scan_fixed_dec_int(<<",", rest::binary>>, _rem_int, max_frac, acc, sign) do
    scan_dec_frac(rest, max_frac, acc, 0, sign)
  end

  defp scan_fixed_dec_int(_, _, _, _, _), do: :error

  def flag(<<"Y\r\n", rest::binary>>), do: {:ok, true, rest}
  def flag(<<"N\r\n", rest::binary>>), do: {:ok, false, rest}
  def flag(_), do: :error

  def signed_amount(<<c1, c2, c3, after_ccy::binary>>)
      when is_upper(c1) and is_upper(c2) and is_upper(c3) do
    case signed_quantity(after_ccy) do
      {:ok, amount, rest} -> {:ok, %Money{currency: <<c1, c2, c3>>, amount: amount}, rest}
      :error -> :error
    end
  end

  def signed_amount(_), do: :error

  def unsigned_amount(<<c1, c2, c3, after_ccy::binary>>)
      when is_upper(c1) and is_upper(c2) and is_upper(c3) do
    case decimal(after_ccy, 15) do
      {:ok, amount, rest} -> {:ok, %Money{currency: <<c1, c2, c3>>, amount: amount}, rest}
      :error -> :error
    end
  end

  def unsigned_amount(_), do: :error

  def isin(<<"ISIN ", c1, c2, c3, c4, c5, c6, c7, c8, c9, c10, c11, c12, "\r\n", rest::binary>>)
      when is_upper_alnum(c1) and is_upper_alnum(c2) and is_upper_alnum(c3) and
             is_upper_alnum(c4) and is_upper_alnum(c5) and is_upper_alnum(c6) and
             is_upper_alnum(c7) and is_upper_alnum(c8) and is_upper_alnum(c9) and
             is_upper_alnum(c10) and is_upper_alnum(c11) and is_upper_alnum(c12) do
    {:ok, <<c1, c2, c3, c4, c5, c6, c7, c8, c9, c10, c11, c12>>, rest}
  end

  def isin(_), do: :error

  def bic(<<b1, b2, b3, b4, c1, c2, l1, l2, "\r\n", rest::binary>>)
      when is_upper(b1) and is_upper(b2) and is_upper(b3) and is_upper(b4) and
             is_upper(c1) and is_upper(c2) and is_upper_alnum(l1) and is_upper_alnum(l2) do
    {:ok, <<b1, b2, b3, b4, c1, c2, l1, l2>>, rest}
  end

  def bic(<<b1, b2, b3, b4, c1, c2, l1, l2, r1, r2, r3, "\r\n", rest::binary>>)
      when is_upper(b1) and is_upper(b2) and is_upper(b3) and is_upper(b4) and
             is_upper(c1) and is_upper(c2) and is_upper_alnum(l1) and is_upper_alnum(l2) and
             is_upper_alnum(r1) and is_upper_alnum(r2) and is_upper_alnum(r3) do
    {:ok, <<b1, b2, b3, b4, c1, c2, l1, l2, r1, r2, r3>>, rest}
  end

  def bic(_), do: :error

  def date(<<y1, y2, y3, y4, m1, m2, d1, d2, "\r\n", rest::binary>>)
      when is_digit(y1) and is_digit(y2) and is_digit(y3) and is_digit(y4) and
             is_digit(m1) and is_digit(m2) and is_digit(d1) and is_digit(d2) do
    y = (y1 - ?0) * 1000 + (y2 - ?0) * 100 + (y3 - ?0) * 10 + (y4 - ?0)
    m = (m1 - ?0) * 10 + (m2 - ?0)
    d = (d1 - ?0) * 10 + (d2 - ?0)

    case Date.new(y, m, d) do
      {:ok, date} -> {:ok, date, rest}
      {:error, _} -> :error
    end
  end

  def date(_), do: :error

  def time(<<h1, h2, m1, m2, s1, s2, "\r\n", rest::binary>>)
      when is_digit(h1) and is_digit(h2) and is_digit(m1) and is_digit(m2) and
             is_digit(s1) and is_digit(s2) do
    h = (h1 - ?0) * 10 + (h2 - ?0)
    m = (m1 - ?0) * 10 + (m2 - ?0)
    s = (s1 - ?0) * 10 + (s2 - ?0)

    case Time.new(h, m, s) do
      {:ok, time} -> {:ok, time, rest}
      {:error, _} -> :error
    end
  end

  def time(_), do: :error

  def timestamp(
        <<y1, y2, y3, y4, mo1, mo2, d1, d2, h1, h2, mi1, mi2, s1, s2, u1, u2, u3, u4, u5, u6,
          "\r\n", rest::binary>>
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
      {:ok, ndt} -> {:ok, ndt, rest}
      {:error, _} -> :error
    end
  end

  def timestamp(_), do: :error

  # --- Raw unimplemented sub-message body reader ---

  def read_raw_fields(<<":79:/HSMT/", _::binary>> = rest, line, acc) do
    {:ok, Enum.reverse(acc), rest, line}
  end

  def read_raw_fields(<<>>, line, acc) do
    {:ok, Enum.reverse(acc), <<>>, line}
  end

  def read_raw_fields(<<":79:/", g, c1, c2, c3, "/", rest::binary>>, line, acc)
      when is_codeword_group(g) and is_upper_alnum(c1) and is_upper_alnum(c2) and
             is_upper_alnum(c3) do
    case scan_raw_value(rest, rest, 0) do
      {:ok, value, next_rest} ->
        field = %Field{tag: "79", codeword: <<g, c1, c2, c3>>, value: value, line: line}
        read_raw_fields(next_rest, line + 1, [field | acc])

      :error ->
        :error
    end
  end

  def read_raw_fields(<<":79:", _::binary>>, _line, _acc), do: :error

  def read_raw_fields(<<":", d1, d2, ":", rest::binary>>, line, acc)
      when is_digit(d1) and is_digit(d2) do
    case scan_raw_value(rest, rest, 0) do
      {:ok, value, next_rest} ->
        field = %Field{tag: <<d1, d2>>, codeword: nil, value: value, line: line}
        read_raw_fields(next_rest, line + 1, [field | acc])

      :error ->
        :error
    end
  end

  def read_raw_fields(<<":", d1, d2, letter, ":", rest::binary>>, line, acc)
      when is_digit(d1) and is_digit(d2) and is_upper(letter) do
    case scan_raw_value(rest, rest, 0) do
      {:ok, value, next_rest} ->
        field = %Field{tag: <<d1, d2, letter>>, codeword: nil, value: value, line: line}
        read_raw_fields(next_rest, line + 1, [field | acc])

      :error ->
        :error
    end
  end

  def read_raw_fields(_, _line, _acc), do: :error

  defp scan_raw_value(<<"\r\n", rest::binary>>, orig, len) do
    {:ok, binary_part(orig, 0, len), rest}
  end

  defp scan_raw_value(<<"\r", _::binary>>, _orig, _len), do: :error
  defp scan_raw_value(<<"\n", _::binary>>, _orig, _len), do: :error

  defp scan_raw_value(<<_, rest::binary>>, orig, len) do
    scan_raw_value(rest, orig, len + 1)
  end

  defp scan_raw_value(<<>>, _orig, _len), do: :error
end
