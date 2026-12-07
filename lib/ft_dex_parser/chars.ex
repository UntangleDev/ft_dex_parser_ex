defmodule FtDexParser.Chars do
  @moduledoc false

  # Shared Annex B / Section 3.4 / Section 3.5 ASCII byte guards.

  @codeword_groups ~c"ACDEFHIMNRSTUV"

  defguard is_digit(c) when c in ?0..?9
  defguard is_upper(c) when c in ?A..?Z
  defguard is_lower(c) when c in ?a..?z
  defguard is_upper_alnum(c) when is_upper(c) or is_digit(c)
  defguard is_codeword_group(c) when c in @codeword_groups

  # SWIFT uppercase character set W (Section 3.5.2.1(b)(viii)-(ix) & Annex B).
  defguard is_swift_upper(c)
           when is_upper_alnum(c) or
                  c in [?\s, ?/, ?-, ??, ?:, ?(, ?), ?., ?,, ?', ?+]

  # SWIFT mixed-case character set w/q (Section 3.5.2.1(b)(viii) & (x) & Annex B).
  defguard is_swift(c) when is_swift_upper(c) or is_lower(c)

  # CREST ASCII character set x (Annex B, excluding ", |, CR, LF).
  defguard is_crest_x(c) when c in 0x20..0x7E and c not in [?", ?|]

  # CREST ASCII character set X (Annex B, as x without lowercase a-z).
  defguard is_crest_upper_x(c) when is_crest_x(c) and c not in ?a..?z

  # CREST ASCII character set y (Annex B, excluding ", [, ], ^, `, |, }, ~, CR, LF).
  defguard is_crest_y(c)
           when c in 0x20..0x7E and c not in [?", ?[, ?], ?^, ?`, ?|, ?}, ?~]

  # CREST ASCII character set Y (Annex B, as y without lowercase a-z).
  defguard is_crest_upper_y(c) when is_crest_y(c) and c not in ?a..?z
end
