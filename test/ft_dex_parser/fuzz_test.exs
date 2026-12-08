defmodule FtDexParser.FuzzTest do
  @moduledoc """
  Property-based and mutation fuzzing tests for `FtDexParser`.

  Override iteration counts with `FUZZ_RUNS`, e.g.:

      FUZZ_RUNS=5000 mix test test/ft_dex_parser/fuzz_test.exs
  """

  use ExUnit.Case, async: true
  use ExUnitProperties

  alias FtDexParser.{Cursor, Error, Field, File, Types}

  alias FtDexParser.Messages.{
    ABTP,
    ASMP,
    CT0002,
    CT0018,
    CT0020,
    CT0075,
    CT0083,
    CT0212,
    CT0221,
    FSRP,
    QFCQ
  }

  alias FtDexParser.Test.Generators, as: Gen

  @moduletag :fuzz
  @runs String.to_integer(System.get_env("FUZZ_RUNS", "200"))

  @all_type_specs [
    {:fixed_n, 3},
    {:fixed_n, 8},
    {:max_n, 2},
    {:max_n, 4},
    {:max_n, 8},
    {:fixed_a, 1},
    {:fixed_a, 2},
    {:fixed_a, 4},
    {:max_a, 5},
    {:fixed_an, 2},
    {:fixed_an, 12},
    {:max_an, 5},
    {:max_an, 16},
    {:max_an, 20},
    {:max_s, 8},
    {:max_x, 20},
    {:max_x, 200},
    {:max_X, 10},
    {:max_X, 21},
    {:max_y, 35},
    {:max_Y, 8},
    {:max_w, 35},
    {:max_W, 16},
    {:max_q, 34},
    {:max_Q, 16},
    {:decimal, 15},
    {:fixed_decimal, 3, 2},
    {:fixed_decimal, 16, 2},
    {:fixed_decimal, 3, 6},
    {:signed_fixed_decimal, 13, 5},
    :flag,
    :date,
    :time,
    :timestamp,
    :isin,
    :bic,
    :signed_amount,
    :unsigned_amount,
    :signed_quantity,
    :response_split,
    :sequence_number,
    {:enum, {:fixed_a, 1}, Types.modes()},
    {:enum, {:fixed_a, 1}, CT0018.registration_request_statuses()},
    {:enum, {:fixed_a, 3}, CT0018.transaction_types()},
    {:enum, {:fixed_a, 1}, CT0020.party_transaction_statuses()},
    {:enum, {:fixed_a, 4}, CT0020.csdr_transaction_types()},
    {:enum, {:max_an, 4}, CT0020.sse_failure_reasons()},
    {:enum, {:max_s, 1}, CT0020.reg_s_certifications()},
    {:enum, {:max_a, 6}, ASMP.debit_or_credit_values()},
    {:enum, {:fixed_a, 1}, CT0221.reg_batch_statuses()},
    {:enum, {:fixed_a, 1}, ABTP.transaction_statuses()},
    {:enum, {:fixed_a, 1}, FSRP.security_statuses()},
    {:enum, {:fixed_a, 1}, FSRP.full_recon_statuses()},
    {:enum, {:fixed_a, 1}, CT0212.transaction_report_statuses()},
    {:enum, {:max_y, 1}, CT0212.instrument_identifier_types()},
    {:enum, {:fixed_a, 1}, QFCQ.file_change_categories()},
    {:enum, {:fixed_a, 3}, CT0002.corporate_action_types()},
    {:enum, {:max_s, 4}, CT0002.election_forms()},
    {:enum, {:max_s, 1}, CT0002.srdii_eligible_indicators()},
    {:enum, {:fixed_a, 4}, CT0075.participation_methods()},
    {:enum, {:fixed_an, 4}, CT0083.modalities_of_counting()}
  ]

  defp assert_valid_result({:ok, _}), do: :ok

  defp assert_valid_result({:error, %Error{reason: reason, message: msg}})
       when is_atom(reason) and is_binary(msg) and byte_size(msg) > 0,
       do: :ok

  defp assert_valid_result(other) do
    flunk("expected {:ok, _} or {:error, %FtDexParser.Error{}}, got: #{inspect(other)}")
  end

  property "arbitrary raw binaries never crash parse/2, parse_sub_message/2, or Field.tokenize/2" do
    check all(
            raw <- binary(max_length: 512),
            line_endings <- member_of([:crlf, :any]),
            unknown <- member_of([:raw, :error]),
            max_runs: @runs * 2
          ) do
      opts = [line_endings: line_endings, unknown_messages: unknown]
      assert_valid_result(Field.tokenize(raw, line_endings: line_endings))
      assert_valid_result(FtDexParser.parse(raw, opts))
      assert_valid_result(FtDexParser.parse_sub_message(raw, opts))
    end
  end

  property "adversarial tagged-line wire sequences never crash any parser entry point" do
    check all(
            raw <- Gen.adversarial_wire_gen(),
            line_endings <- member_of([:crlf, :any]),
            unknown <- member_of([:raw, :error]),
            max_runs: @runs * 2
          ) do
      opts = [line_endings: line_endings, unknown_messages: unknown]
      assert_valid_result(FtDexParser.parse(raw, opts))
      assert_valid_result(FtDexParser.parse_sub_message(raw, opts))
    end
  end

  property "arbitrary binaries never crash Types.parse/2 across all component specs" do
    check all(
            raw <- binary(max_length: 256),
            spec <- member_of(@all_type_specs),
            max_runs: @runs * 3
          ) do
      case Types.parse(raw, spec) do
        {:ok, _} -> :ok
        {:error, msg} when is_binary(msg) and byte_size(msg) > 0 -> :ok
        other -> flunk("unexpected Types.parse/2 return for #{inspect(spec)}: #{inspect(other)}")
      end
    end
  end

  property "valid 15d decimals round-trip to Decimal preserving exact wire scale" do
    check all({wire, expected, frac_len} <- Gen.decimal_gen(15), max_runs: @runs * 2) do
      assert {:ok, %Decimal{} = parsed} = Types.parse(wire, {:decimal, 15})
      assert parsed == expected
      assert parsed.exp == -frac_len
      assert parsed.sign == 1
    end
  end

  property "valid Type 3 signed quantities round-trip identically in Types and Cursor preserving sign and scale" do
    check all({wire, expected, frac_len, sign} <- Gen.signed_quantity_gen(), max_runs: @runs * 2) do
      assert {:ok, %Decimal{} = parsed} = Types.parse(wire, :signed_quantity)
      assert parsed == expected
      assert parsed.exp == -frac_len
      assert parsed.sign == sign
      assert {:ok, ^expected, "TAIL"} = Cursor.signed_quantity(wire <> "\r\nTAIL")
    end
  end

  property "valid fixed decimals (3n,2n), signed fixed decimals ([N]13n,5n), and Type 1 signed amounts round-trip identically in Types and Cursor" do
    check all(
            {rate_wire, rate_exp, rate_frac} <- Gen.fixed_decimal_gen(3, 2),
            {price_wire, price_exp, price_frac, price_sign} <- Gen.signed_fixed_decimal_gen(13, 5),
            {amt_wire, amt_exp} <- Gen.signed_money_gen(),
            max_runs: @runs * 2
          ) do
      assert {:ok, ^rate_exp} = Types.parse(rate_wire, {:fixed_decimal, 3, 2})
      assert rate_exp.exp == -rate_frac
      assert {:ok, ^rate_exp, "TAIL"} = Cursor.fixed_decimal(rate_wire <> "\r\nTAIL", 3, 2)

      assert {:ok, ^price_exp} = Types.parse(price_wire, {:signed_fixed_decimal, 13, 5})
      assert price_exp.exp == -price_frac
      assert price_exp.sign == price_sign

      assert {:ok, ^price_exp, "TAIL"} =
               Cursor.signed_fixed_decimal(price_wire <> "\r\nTAIL", 13, 5)

      assert {:ok, ^amt_exp} = Types.parse(amt_wire, :signed_amount)
      assert {:ok, ^amt_exp, "TAIL"} = Cursor.signed_amount(amt_wire <> "\r\nTAIL")
    end
  end

  property "every generated valid standalone message parses to its exact expected struct" do
    check all({lines, expected} <- Gen.any_message_gen(2), max_runs: @runs * 2) do
      raw_crlf = Enum.join(lines, "\r\n") <> "\r\n"
      assert {:ok, ^expected} = FtDexParser.parse_sub_message(raw_crlf, unknown_messages: :error)

      raw_lf = Enum.join(lines, "\n")

      assert {:ok, ^expected} =
               FtDexParser.parse_sub_message(raw_lf, line_endings: :any, unknown_messages: :error)
    end
  end

  property "every generated valid complete file (request or response) parses identically under CRLF and LF" do
    check all({raw_crlf, expected} <- Gen.valid_file_gen(), max_runs: @runs) do
      assert {:ok, %File{} = parsed} = FtDexParser.parse(raw_crlf, unknown_messages: :error)
      assert parsed == expected

      raw_lf = String.replace(raw_crlf, "\r\n", "\n")

      assert {:error, %Error{reason: :invalid_line_ending}} = FtDexParser.parse(raw_lf)

      assert {:ok, ^expected} =
               FtDexParser.parse(raw_lf, line_endings: :any, unknown_messages: :error)
    end
  end

  property "mutating valid generated files never crashes and always returns a structured tuple" do
    check all(
            {raw, _expected} <- Gen.valid_file_gen(),
            mutated <- Gen.mutate_binary_gen(raw),
            line_endings <- member_of([:crlf, :any]),
            max_runs: @runs * 2
          ) do
      assert_valid_result(FtDexParser.parse(mutated, line_endings: line_endings))
    end
  end

  property "truncating any valid generated file is always rejected" do
    check all(
            {raw, _expected} <- Gen.valid_file_gen(),
            cut <- integer(0..(byte_size(raw) - 1)),
            max_runs: @runs
          ) do
      truncated = binary_part(raw, 0, cut)
      assert {:error, %Error{}} = FtDexParser.parse(truncated)
    end
  end

  property "compiled binary cursor matches field-based parser verbatim on valid, mutated, and adversarial inputs" do
    check all(
            raw <-
              one_of([
                map(Gen.valid_file_gen(), &elem(&1, 0)),
                bind(Gen.valid_file_gen(), fn {r, _} -> Gen.mutate_binary_gen(r) end),
                Gen.adversarial_wire_gen(),
                binary(max_length: 256)
              ]),
            unknown <- member_of([:raw, :error]),
            max_runs: @runs * 2
          ) do
      opts = [line_endings: :crlf, unknown_messages: unknown]
      assert FtDexParser.parse(raw, opts) == FtDexParser.parse_fields(raw, opts)

      assert FtDexParser.parse_sub_message(raw, opts) ==
               FtDexParser.parse_sub_message_fields(raw, opts)
    end
  end

  property "parse_stream/2 matches parse/2 across arbitrary random chunk boundaries" do
    check all(
            {raw_crlf, expected} <- Gen.valid_file_gen(),
            chunk_sizes <- list_of(integer(1..48), min_length: 1, max_length: 20),
            line_endings <- member_of([:crlf, :any]),
            max_runs: @runs
          ) do
      raw = if line_endings == :any, do: String.replace(raw_crlf, "\r\n", "\n"), else: raw_crlf
      chunks = split_by_sizes(raw, chunk_sizes)

      expected_events =
        Enum.map([expected.header | expected.messages] ++ [expected.trailer], &{:ok, &1})

      assert Enum.to_list(
               FtDexParser.parse_stream(chunks,
                 line_endings: line_endings,
                 unknown_messages: :error
               )
             ) == expected_events
    end
  end

  property "Types.format/2 round-trips numeric and monetary types preserving exact sign and scale" do
    check all(
            {_dw, dec, dec_frac} <- Gen.decimal_gen(15),
            {_sqw, sq, sq_frac, sq_sign} <- Gen.signed_quantity_gen(),
            {_fdw, fd, fd_frac} <- Gen.fixed_decimal_gen(3, 6),
            {_sfdw, sfd, sfd_frac, sfd_sign} <- Gen.signed_fixed_decimal_gen(13, 5),
            {_uw, um} <- Gen.money_gen(),
            {_sw, sm} <- Gen.signed_money_gen(),
            max_runs: @runs * 2
          ) do
      assert {:ok, dw} = Types.format(dec, {:decimal, 15})
      assert {:ok, ^dec} = Types.parse(dw, {:decimal, 15})
      assert dec.exp == -dec_frac

      assert {:ok, sqw} = Types.format(sq, :signed_quantity)
      assert {:ok, ^sq} = Types.parse(sqw, :signed_quantity)
      assert sq.exp == -sq_frac
      assert sq.sign == sq_sign

      assert {:ok, fdw} = Types.format(fd, {:fixed_decimal, 3, 6})
      assert {:ok, ^fd} = Types.parse(fdw, {:fixed_decimal, 3, 6})
      assert fd.exp == -fd_frac

      assert {:ok, sfdw} = Types.format(sfd, {:signed_fixed_decimal, 13, 5})
      assert {:ok, ^sfd} = Types.parse(sfdw, {:signed_fixed_decimal, 13, 5})
      assert sfd.exp == -sfd_frac
      assert sfd.sign == sfd_sign

      assert {:ok, uw} = Types.format(um, :unsigned_amount)
      assert {:ok, ^um} = Types.parse(uw, :unsigned_amount)

      assert {:ok, sw} = Types.format(sm, :signed_amount)
      assert {:ok, ^sm} = Types.parse(sw, :signed_amount)
    end
  end

  property "every generated valid standalone message and complete file round-trips through Encoder" do
    check all(
            {_raw, expected_file} <- Gen.valid_file_gen(),
            {_lines, expected_msg} <- Gen.any_message_gen(2),
            max_runs: @runs * 2
          ) do
      assert {:ok, msg_crlf} =
               FtDexParser.encode_sub_message(expected_msg, unknown_messages: :error)

      assert {:ok, ^expected_msg} =
               FtDexParser.parse_sub_message(msg_crlf, unknown_messages: :error)

      assert {:ok, msg_lf} =
               FtDexParser.encode_sub_message(expected_msg,
                 line_endings: :lf,
                 unknown_messages: :error
               )

      assert {:ok, ^expected_msg} =
               FtDexParser.parse_sub_message(msg_lf,
                 line_endings: :any,
                 unknown_messages: :error
               )

      assert {:ok, file_crlf} = FtDexParser.encode(expected_file, unknown_messages: :error)
      assert {:ok, ^expected_file} = FtDexParser.parse(file_crlf, unknown_messages: :error)
      assert {:ok, ^expected_file} = FtDexParser.parse_fields(file_crlf, unknown_messages: :error)

      items = [expected_file.header | expected_file.messages] ++ [expected_file.trailer]

      streamed_bin =
        items
        |> FtDexParser.encode_stream(unknown_messages: :error)
        |> Enum.map(fn {:ok, io} -> io end)
        |> IO.iodata_to_binary()

      assert streamed_bin == file_crlf
    end
  end

  defp split_by_sizes("", _sizes), do: []

  defp split_by_sizes(bin, [s | rest]) when byte_size(bin) > s do
    <<chunk::binary-size(^s), tail::binary>> = bin
    [chunk | split_by_sizes(tail, rest ++ [s])]
  end

  defp split_by_sizes(bin, _sizes), do: [bin]
end
