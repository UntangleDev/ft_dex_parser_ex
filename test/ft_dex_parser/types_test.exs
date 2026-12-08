defmodule FtDexParser.TypesTest do
  use ExUnit.Case, async: true

  alias FtDexParser.{Money, Types}

  describe "numeric and string formats" do
    test "fixed and max whole numbers" do
      assert {:ok, 1} = Types.parse("001", {:fixed_n, 3})
      assert {:error, _} = Types.parse("1", {:fixed_n, 3})
      assert {:error, _} = Types.parse("01A", {:fixed_n, 3})

      assert {:ok, 1} = Types.parse("1", {:max_n, 4})
      assert {:ok, 42} = Types.parse("0042", {:max_n, 4})
      assert {:error, _} = Types.parse("", {:max_n, 4})
      assert {:error, _} = Types.parse("12345", {:max_n, 4})
    end

    test "fixed and max alpha / alphanumeric" do
      assert {:ok, "GB"} = Types.parse("GB", {:fixed_a, 2})
      assert {:error, _} = Types.parse("gb", {:fixed_a, 2})
      assert {:error, _} = Types.parse("G1", {:fixed_a, 2})
      assert {:error, _} = Types.parse("GBR", {:fixed_a, 2})

      assert {:ok, "PRT01"} = Types.parse("PRT01", {:max_an, 5})
      assert {:ok, "A"} = Types.parse("A", {:max_an, 5})
      assert {:error, _} = Types.parse("PRT012", {:max_an, 5})
      assert {:error, _} = Types.parse("prt01", {:max_an, 5})
      assert {:error, _} = Types.parse("PRT-1", {:max_an, 5})
    end

    test "CREST S format (alnum without embedded spaces, or all spaces)" do
      assert {:ok, "ABC001"} = Types.parse("ABC001", {:max_s, 8})
      assert {:ok, "        "} = Types.parse("        ", {:max_s, 8})
      assert {:ok, " "} = Types.parse(" ", {:max_s, 8})
      assert {:error, _} = Types.parse("AB CD", {:max_s, 8})
      assert {:error, _} = Types.parse(" ABC", {:max_s, 8})
      assert {:error, _} = Types.parse("ABC ", {:max_s, 8})
      assert {:error, _} = Types.parse("abc", {:max_s, 8})
      assert {:error, _} = Types.parse("123456789", {:max_s, 8})
    end

    test "CREST X format (Annex B uppercase, excludes all-spaces, quote, pipe)" do
      assert {:ok, "OP001"} = Types.parse("OP001", {:max_X, 8})
      assert {:ok, "OP-01_#"} = Types.parse("OP-01_#", {:max_X, 8})
      assert {:error, _} = Types.parse("   ", {:max_X, 8})
      assert {:error, _} = Types.parse("op001", {:max_X, 8})
      assert {:error, _} = Types.parse("OP\"1", {:max_X, 8})
      assert {:error, _} = Types.parse("OP|1", {:max_X, 8})
      assert {:error, _} = Types.parse("123456789", {:max_X, 8})
    end

    test "CREST x, y, and Y formats (Annex B)" do
      assert {:ok, "Cert-Ref_01a"} = Types.parse("Cert-Ref_01a", {:max_x, 20})
      assert {:ok, "[tilde~ok]"} = Types.parse("[tilde~ok]", {:max_x, 20})
      assert {:error, _} = Types.parse("   ", {:max_x, 20})
      assert {:error, _} = Types.parse("bad\"quote", {:max_x, 20})
      assert {:error, _} = Types.parse("bad|pipe", {:max_x, 20})

      assert {:ok, "Mr John O'Smith {Jr"} = Types.parse("Mr John O'Smith {Jr", {:max_y, 35})

      assert {:ok, "10 High St, London"} = Types.parse("10 High St, London", {:max_y, 35})
      assert {:error, _} = Types.parse("Bad [Bracket]", {:max_y, 35})
      assert {:error, _} = Types.parse("Bad } Brace", {:max_y, 35})
      assert {:error, _} = Types.parse("Bad ~ Tilde", {:max_y, 35})
      assert {:error, _} = Types.parse("Bad ^ Caret", {:max_y, 35})
      assert {:error, _} = Types.parse("Bad ` Tick", {:max_y, 35})
      assert {:error, _} = Types.parse("Bad \" Quote", {:max_y, 35})
      assert {:error, _} = Types.parse("Bad | Pipe", {:max_y, 35})

      assert {:ok, "EC2N 1HQ"} = Types.parse("EC2N 1HQ", {:max_Y, 8})
      assert {:error, _} = Types.parse("ec2n 1hq", {:max_Y, 8})
      assert {:error, _} = Types.parse("EC2N 1HQX", {:max_Y, 8})
    end

    test "flag format (Y/N)" do
      assert {:ok, true} = Types.parse("Y", :flag)
      assert {:ok, false} = Types.parse("N", :flag)
      assert {:error, _} = Types.parse("y", :flag)
      assert {:error, _} = Types.parse("1", :flag)
    end

    test "CREST w and q formats (SWIFT mixed-case)" do
      assert {:ok, "/Ref//2025a/"} = Types.parse("/Ref//2025a/", {:max_w, 16})
      assert {:ok, "   "} = Types.parse("   ", {:max_w, 16})
      assert {:error, _} = Types.parse("", {:max_w, 16})
      assert {:error, _} = Types.parse("Ref_01", {:max_w, 16})
      assert {:error, _} = Types.parse("12345678901234567", {:max_w, 16})

      assert {:ok, "Ref/2025:a+B"} = Types.parse("Ref/2025:a+B", {:max_q, 16})
      assert {:error, _} = Types.parse("/ref01", {:max_q, 16})
      assert {:error, _} = Types.parse("ref01/", {:max_q, 16})
      assert {:error, _} = Types.parse("ref//01", {:max_q, 16})
      assert {:error, _} = Types.parse("ref_01", {:max_q, 16})
      assert {:error, _} = Types.parse("12345678901234567", {:max_q, 16})
    end

    test "CREST W format (SWIFT uppercase, permits leading/trailing '/' and '//')" do
      assert {:ok, "PROXYREF-01"} = Types.parse("PROXYREF-01", {:max_W, 16})
      assert {:ok, "/REF//2025/"} = Types.parse("/REF//2025/", {:max_W, 16})
      assert {:ok, "   "} = Types.parse("   ", {:max_W, 16})
      assert {:error, _} = Types.parse("", {:max_W, 16})
      assert {:error, _} = Types.parse("ref01", {:max_W, 16})
      assert {:error, _} = Types.parse("REF_01", {:max_W, 16})
      assert {:error, _} = Types.parse("12345678901234567", {:max_W, 16})
    end

    test "CREST Q format (SWIFT uppercase, no leading/trailing '/' or '//')" do
      assert {:ok, "TRANSREF-01"} = Types.parse("TRANSREF-01", {:max_Q, 16})
      assert {:ok, "REF/2025:A+B"} = Types.parse("REF/2025:A+B", {:max_Q, 16})
      assert {:error, _} = Types.parse("/REF01", {:max_Q, 16})
      assert {:error, _} = Types.parse("REF01/", {:max_Q, 16})
      assert {:error, _} = Types.parse("REF//01", {:max_Q, 16})
      assert {:error, _} = Types.parse("ref01", {:max_Q, 16})
      assert {:error, _} = Types.parse("REF_01", {:max_Q, 16})
      assert {:error, _} = Types.parse("12345678901234567", {:max_Q, 16})
    end
  end

  describe "decimals, money, identifiers, and temporal types" do
    test "decimal comma format 15d" do
      assert {:ok, d1} = Types.parse("26000,", {:decimal, 15})
      assert d1 == Decimal.new("26000")

      assert {:ok, d2} = Types.parse("0,", {:decimal, 15})
      assert d2 == Decimal.new("0")

      assert {:ok, d3} = Types.parse("55000,00", {:decimal, 15})
      assert d3 == Decimal.new("55000.00")
      assert Decimal.to_string(d3) == "55000.00"

      assert {:ok, d4} = Types.parse("00100,125", {:decimal, 15})
      assert d4 == Decimal.new("100.125")

      assert {:ok, d5} = Types.parse("12345678901234,", {:decimal, 15})
      assert d5 == Decimal.new("12345678901234")

      assert {:error, _} = Types.parse("123456789012345,", {:decimal, 15})
      assert {:error, _} = Types.parse("26000", {:decimal, 15})
      assert {:error, _} = Types.parse(",50", {:decimal, 15})
      assert {:error, _} = Types.parse(",", {:decimal, 15})
      assert {:error, _} = Types.parse("10,00,00", {:decimal, 15})
      assert {:error, _} = Types.parse("N10,00", {:decimal, 15})
      assert {:error, _} = Types.parse("10.00", {:decimal, 15})
    end

    test "fixed decimal format n,n (3n,2n)" do
      assert {:ok, d1} = Types.parse("20,", {:fixed_decimal, 3, 2})
      assert d1 == Decimal.new("20")

      assert {:ok, d2} = Types.parse("0,5", {:fixed_decimal, 3, 2})
      assert d2 == Decimal.new("0.5")

      assert {:ok, d3} = Types.parse("100,00", {:fixed_decimal, 3, 2})
      assert d3 == Decimal.new("100.00")
      assert Decimal.to_string(d3) == "100.00"

      assert {:ok, d4} = Types.parse("007,25", {:fixed_decimal, 3, 2})
      assert d4 == Decimal.new("7.25")

      assert {:ok, d5} = Types.parse("999,99", {:fixed_decimal, 3, 2})
      assert d5 == Decimal.new("999.99")

      assert {:error, _} = Types.parse("", {:fixed_decimal, 3, 2})
      assert {:error, _} = Types.parse("1000,00", {:fixed_decimal, 3, 2})
      assert {:error, _} = Types.parse("20,123", {:fixed_decimal, 3, 2})
      assert {:error, _} = Types.parse("20", {:fixed_decimal, 3, 2})
      assert {:error, _} = Types.parse(",50", {:fixed_decimal, 3, 2})
      assert {:error, _} = Types.parse(",", {:fixed_decimal, 3, 2})
      assert {:error, _} = Types.parse("20.00", {:fixed_decimal, 3, 2})
      assert {:error, _} = Types.parse("N20,00", {:fixed_decimal, 3, 2})
      assert {:error, _} = Types.parse("20,0,0", {:fixed_decimal, 3, 2})
    end

    test "signed fixed decimal format [N]n,n ([N]13n,5n)" do
      assert {:ok, d1} = Types.parse("12,", {:signed_fixed_decimal, 13, 5})
      assert d1 == Decimal.new("12")
      assert d1.sign == 1

      assert {:ok, d2} = Types.parse("N12,", {:signed_fixed_decimal, 13, 5})
      assert d2 == Decimal.new("-12")
      assert d2.sign == -1

      assert {:ok, d3} = Types.parse("N0,00", {:signed_fixed_decimal, 13, 5})
      assert d3 == Decimal.new(-1, 0, -2)
      assert Decimal.equal?(d3, Decimal.new("0"))

      assert {:ok, d4} = Types.parse("007,250", {:signed_fixed_decimal, 13, 5})
      assert d4 == Decimal.new("7.250")
      assert Decimal.to_string(d4) == "7.250"

      assert {:ok, d5} = Types.parse("1234567890123,12345", {:signed_fixed_decimal, 13, 5})
      assert d5 == Decimal.new("1234567890123.12345")

      assert {:ok, d6} = Types.parse("N1234567890123,12345", {:signed_fixed_decimal, 13, 5})
      assert d6 == Decimal.new("-1234567890123.12345")
      assert d6.sign == -1

      assert {:error, _} = Types.parse("", {:signed_fixed_decimal, 13, 5})
      assert {:error, _} = Types.parse("N", {:signed_fixed_decimal, 13, 5})
      assert {:error, _} = Types.parse("N,", {:signed_fixed_decimal, 13, 5})
      assert {:error, _} = Types.parse("N,5", {:signed_fixed_decimal, 13, 5})
      assert {:error, _} = Types.parse("12345678901234,0", {:signed_fixed_decimal, 13, 5})
      assert {:error, _} = Types.parse("N12345678901234,0", {:signed_fixed_decimal, 13, 5})
      assert {:error, _} = Types.parse("1,123456", {:signed_fixed_decimal, 13, 5})
      assert {:error, _} = Types.parse("N1,123456", {:signed_fixed_decimal, 13, 5})
      assert {:error, _} = Types.parse("12", {:signed_fixed_decimal, 13, 5})
      assert {:error, _} = Types.parse("N12", {:signed_fixed_decimal, 13, 5})
      assert {:error, _} = Types.parse("-12,3", {:signed_fixed_decimal, 13, 5})
      assert {:error, _} = Types.parse("+12,3", {:signed_fixed_decimal, 13, 5})
      assert {:error, _} = Types.parse("P12,3", {:signed_fixed_decimal, 13, 5})
      assert {:error, _} = Types.parse("n12,3", {:signed_fixed_decimal, 13, 5})
      assert {:error, _} = Types.parse("NN12,3", {:signed_fixed_decimal, 13, 5})
      assert {:error, _} = Types.parse("12.3", {:signed_fixed_decimal, 13, 5})
      assert {:error, _} = Types.parse("N12,0,0", {:signed_fixed_decimal, 13, 5})
    end

    test "Type 1 signed monetary amount (3a[N]15d)" do
      assert {:ok, %Money{currency: "GBP", amount: pos}} =
               Types.parse("GBP55000,00", :signed_amount)

      assert pos == Decimal.new("55000.00")

      assert {:ok, %Money{currency: "GBP", amount: neg}} =
               Types.parse("GBPN55000,25", :signed_amount)

      assert neg == Decimal.new("-55000.25")
      assert neg.sign == -1

      assert {:ok, %Money{currency: "EUR", amount: max_neg}} =
               Types.parse("EURN12345678901234,", :signed_amount)

      assert max_neg == Decimal.new("-12345678901234")

      assert {:ok, %Money{currency: "USD", amount: neg_zero}} =
               Types.parse("USDN0,00", :signed_amount)

      assert neg_zero == Decimal.new(-1, 0, -2)

      assert {:error, _} = Types.parse("EURN123456789012345,", :signed_amount)
      assert {:error, _} = Types.parse("EUR123456789012345,", :signed_amount)
      assert {:error, _} = Types.parse("gbp10,00", :signed_amount)
      assert {:error, _} = Types.parse("GB10,00", :signed_amount)
      assert {:error, _} = Types.parse("GBPN", :signed_amount)
      assert {:error, _} = Types.parse("GBPN,50", :signed_amount)
      assert {:error, _} = Types.parse("GBP-10,00", :signed_amount)
      assert {:error, _} = Types.parse("GBP100", :signed_amount)
    end

    test "Type 2 unsigned monetary amount" do
      assert {:ok, %Money{currency: "GBP", amount: amount}} =
               Types.parse("GBP55000,00", :unsigned_amount)

      assert amount == Decimal.new("55000.00")

      assert {:ok, %Money{currency: "EUR", amount: amount2}} =
               Types.parse("EUR100,", :unsigned_amount)

      assert amount2 == Decimal.new("100")

      assert {:error, _} = Types.parse("gbp100,00", :unsigned_amount)
      assert {:error, _} = Types.parse("GB100,00", :unsigned_amount)
      assert {:error, _} = Types.parse("GBP100", :unsigned_amount)
      assert {:error, _} = Types.parse("GBPN100,00", :unsigned_amount)
    end

    test "Type 3 signed quantity ([N]15d)" do
      assert {:ok, d1} = Types.parse("26000,", :signed_quantity)
      assert d1 == Decimal.new("26000")
      assert d1.sign == 1

      assert {:ok, d2} = Types.parse("N26000,", :signed_quantity)
      assert d2 == Decimal.new("-26000")
      assert d2.sign == -1

      assert {:ok, d3} = Types.parse("N55000,1250", :signed_quantity)
      assert d3 == Decimal.new("-55000.1250")
      assert Decimal.to_string(d3) == "-55000.1250"

      assert {:ok, d4} = Types.parse("N0,00", :signed_quantity)
      assert d4 == Decimal.new(-1, 0, -2)
      assert Decimal.equal?(d4, Decimal.new("0"))

      assert {:ok, d5} = Types.parse("00100,5", :signed_quantity)
      assert d5 == Decimal.new("100.5")

      # Max length: 15 bytes unsigned, 16 bytes with leading 'N' (Section 3.5.8)
      assert {:ok, d6} = Types.parse("12345678901234,", :signed_quantity)
      assert d6 == Decimal.new("12345678901234")

      assert {:ok, d7} = Types.parse("N12345678901234,", :signed_quantity)
      assert d7 == Decimal.new("-12345678901234")

      assert {:error, _} = Types.parse("123456789012345,", :signed_quantity)
      assert {:error, _} = Types.parse("N123456789012345,", :signed_quantity)
      assert {:error, _} = Types.parse("", :signed_quantity)
      assert {:error, _} = Types.parse("N", :signed_quantity)
      assert {:error, _} = Types.parse("N,", :signed_quantity)
      assert {:error, _} = Types.parse("N,50", :signed_quantity)
      assert {:error, _} = Types.parse("N100", :signed_quantity)
      assert {:error, _} = Types.parse("NN10,00", :signed_quantity)
      assert {:error, _} = Types.parse("-10,00", :signed_quantity)
      assert {:error, _} = Types.parse("+10,00", :signed_quantity)
      assert {:error, _} = Types.parse("n10,00", :signed_quantity)
      assert {:error, _} = Types.parse("N10.00", :signed_quantity)
    end

    test "Type 4 ISIN" do
      assert {:ok, "GB0010020041"} = Types.parse("ISIN GB0010020041", :isin)
      assert {:error, _} = Types.parse("GB0010020041", :isin)
      assert {:error, _} = Types.parse("ISIN GB001002004", :isin)
      assert {:error, _} = Types.parse("ISIN gb0010020041", :isin)
    end

    test "Type 5 BIC" do
      assert {:ok, "UKUSER01"} = Types.parse("UKUSER01", :bic)
      assert {:ok, "BARCGB22XXX"} = Types.parse("BARCGB22XXX", :bic)
      assert {:error, _} = Types.parse("1234GB22", :bic)
      assert {:error, _} = Types.parse("BARC1222", :bic)
      assert {:error, _} = Types.parse("BARCGB22X", :bic)
      assert {:error, _} = Types.parse("barcgb22", :bic)
    end

    test "date, time, and 20-digit timestamp" do
      assert {:ok, ~D[2025-09-17]} = Types.parse("20250917", :date)
      assert {:error, _} = Types.parse("20250230", :date)
      assert {:error, _} = Types.parse("2025917", :date)

      assert {:ok, ~T[10:03:00]} = Types.parse("100300", :time)
      assert {:error, _} = Types.parse("250000", :time)

      assert {:ok, ~N[2025-09-17 12:05:04.123456]} =
               Types.parse("20250917120504123456", :timestamp)

      assert {:error, _} = Types.parse("20250917120504", :timestamp)
      assert {:error, _} = Types.parse("20251317120504000000", :timestamp)
    end

    test "response split number and sequence number" do
      assert {:ok, {1, false}} = Types.parse("0010", :response_split)
      assert {:ok, {12, true}} = Types.parse("0121", :response_split)
      assert {:error, _} = Types.parse("0000", :response_split)
      assert {:error, _} = Types.parse("0012", :response_split)
      assert {:error, _} = Types.parse("010", :response_split)

      assert {:ok, 3457} = Types.parse("0003457", :sequence_number)
      assert {:error, _} = Types.parse("0000000", :sequence_number)
      assert {:error, _} = Types.parse("3457", :sequence_number)
    end

    test "max_a, fixed_an, and Annex B ASCII byte tables (0x00..0x7F) plus non-ASCII rejection" do
      assert {:ok, "AB"} = Types.parse("AB", {:max_a, 3})
      assert {:error, _} = Types.parse("", {:max_a, 3})
      assert {:error, _} = Types.parse("ABCD", {:max_a, 3})
      assert {:error, _} = Types.parse("A1", {:max_a, 3})

      assert {:ok, "AB12"} = Types.parse("AB12", {:fixed_an, 4})
      assert {:error, _} = Types.parse("AB1", {:fixed_an, 4})
      assert {:error, _} = Types.parse("ab12", {:fixed_an, 4})

      # Reject multi-byte UTF-8 across character sets
      for spec <- [
            {:max_x, 10},
            {:max_X, 10},
            {:max_y, 10},
            {:max_Y, 10},
            {:max_w, 10},
            {:max_W, 10},
            {:max_q, 10},
            {:max_Q, 10},
            {:max_s, 10}
          ] do
        assert {:error, _} = Types.parse("£100", spec)
      end

      # Exhaustive 0x00..0x7F check for CREST x, X, y, Y, and Q (paired with 'A' to avoid all-spaces / leading '/')
      for b <- 0x00..0x7F do
        s = <<"A", b, "A">>

        expected_x? = b in 0x20..0x7E and b not in [?", ?|]
        assert match?({:ok, _}, Types.parse(s, {:max_x, 5})) == expected_x?

        expected_upper_x? = expected_x? and b not in ?a..?z
        assert match?({:ok, _}, Types.parse(s, {:max_X, 5})) == expected_upper_x?

        expected_y? = b in 0x20..0x7E and b not in [?", ?[, ?], ?^, ?`, ?|, ?}, ?~]
        assert match?({:ok, _}, Types.parse(s, {:max_y, 5})) == expected_y?

        expected_upper_y? = expected_y? and b not in ?a..?z
        assert match?({:ok, _}, Types.parse(s, {:max_Y, 5})) == expected_upper_y?

        expected_q? =
          b in ?A..?Z or b in ?0..?9 or b in [?\s, ?/, ?-, ??, ?:, ?(, ?), ?., ?,, ?', ?+]

        expected_swift? = expected_q? or b in ?a..?z

        assert match?({:ok, _}, Types.parse(s, {:max_w, 5})) == expected_swift?
        assert match?({:ok, _}, Types.parse(s, {:max_q, 5})) == expected_swift?
        assert match?({:ok, _}, Types.parse(s, {:max_W, 5})) == expected_q?
        assert match?({:ok, _}, Types.parse(s, {:max_Q, 5})) == expected_q?
      end
    end
  end
end
