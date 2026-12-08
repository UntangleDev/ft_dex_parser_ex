defmodule FtDexParser.EncoderTest do
  @moduledoc """
  Unit, synchronization, edge-case, streaming, and full 299-template round-trip
  tests for `FtDexParser.Encoder` and `FtDexParser.Types.format/2`.
  """

  use ExUnit.Case, async: true

  alias FtDexParser.{
    CrestHeader,
    Encoder,
    Error,
    Field,
    File,
    Header,
    Money,
    RawSubMessage,
    Trailer,
    Types
  }

  alias FtDexParser.Messages.{
    ATRP,
    ATRQ,
    ATXA,
    CT0002,
    FMIN,
    FSEP,
    KCAP,
    LSTP,
    NDDA,
    ONKP,
    QFCQ
  }

  alias FtDexParser.Messages.CT0020.Participant, as: TxParticipant
  alias FtDexParser.Messages.CT0031.Participant, as: DbvParticipant
  alias FtDexParser.Messages.CT0200.CouponPayment

  # --- Helpers for parametric 299-template matrix ---

  defp sample_val(:flag), do: true
  defp sample_val(:date), do: ~D[2025-09-17]
  defp sample_val(:time), do: ~T[14:30:15]
  defp sample_val(:timestamp), do: ~N[2025-09-17 14:30:15.000123]
  defp sample_val(:isin), do: "GB00B03MLX29"
  defp sample_val(:bic), do: "BARCGB22XXX"
  defp sample_val(:unsigned_amount), do: %Money{currency: "GBP", amount: Decimal.new("125.50")}
  defp sample_val(:signed_amount), do: %Money{currency: "EUR", amount: Decimal.new("-42.25")}
  defp sample_val(:signed_quantity), do: Decimal.new("-500.25")
  defp sample_val(:response_split), do: {1, false}
  defp sample_val(:sequence_number), do: 42
  defp sample_val({:decimal, _max}), do: Decimal.new("100.25")
  defp sample_val({:fixed_decimal, _mi, _mf}), do: Decimal.new("5.25")
  defp sample_val({:signed_fixed_decimal, _mi, _mf}), do: Decimal.new("-42.50000")
  defp sample_val({:fixed_n, _len}), do: 7
  defp sample_val({:max_n, _max}), do: 12
  defp sample_val({:fixed_a, len}), do: String.duplicate("A", len)
  defp sample_val({:max_a, _max}), do: "A"
  defp sample_val({:fixed_an, len}), do: String.duplicate("A", len)
  defp sample_val({:max_an, max}), do: String.slice("AB1", 0, max)
  defp sample_val({:max_s, max}), do: String.slice("ACC1", 0, max)
  defp sample_val({:max_x, max}), do: String.slice("Text 1", 0, max)
  defp sample_val({:max_X, max}), do: String.slice("TEXT 1", 0, max)
  defp sample_val({:max_y, max}), do: String.slice("Text 1", 0, max)
  defp sample_val({:max_Y, max}), do: String.slice("TEXT 1", 0, max)
  defp sample_val({:max_w, max}), do: String.slice("Text 1", 0, max)
  defp sample_val({:max_W, max}), do: String.slice("TEXT 1", 0, max)
  defp sample_val({:max_q, max}), do: String.slice("Ref/1", 0, max)
  defp sample_val({:max_Q, max}), do: String.slice("REF/1", 0, max)
  defp sample_val({:enum, _base, map}), do: map |> Map.keys() |> Enum.sort() |> hd()

  defp make_header(type, ver, dir, pid_mode, item_num \\ 2) do
    {fpi, dpi} = if pid_mode == :required, do: {"PRT01", "PRT01"}, else: {nil, nil}

    %CrestHeader{
      sub_message_type: type,
      version: ver,
      mode: "L",
      item_number: item_num,
      item_response_number: if(dir == :response, do: item_num, else: nil),
      function_participant_id: fpi,
      data_participant_id: dpi
    }
  end

  defp build_struct(mod, header, mode) do
    {template, blocks_cfg, exclusive} = mod.__encode_spec__(header.version)
    skip_attrs = if exclusive, do: elem(exclusive, 1), else: []

    attrs =
      Enum.reduce(template, %{header: header}, fn
        {:block, attr, min_count, item_tpl}, acc ->
          cfg = Map.fetch!(blocks_cfg, attr)

          items =
            case {mode, min_count} do
              {:minimal, 0} ->
                []

              {:minimal, 1} ->
                [build_block_item(item_tpl, cfg, :minimal)]

              {:full, _} ->
                [build_block_item(item_tpl, cfg, :full)]
            end

          Map.put(acc, attr, items)

        {_key, attr, pres, spec}, acc ->
          val =
            cond do
              attr in skip_attrs -> nil
              mode == :full -> sample_val(spec)
              pres == :required -> sample_val(spec)
              true -> nil
            end

          Map.put(acc, attr, val)
      end)

    struct!(mod, attrs)
  end

  defp build_block_item(item_tpl, {:unwrap, item_attr}, _mode) do
    {_key, ^item_attr, _pres, spec} = hd(item_tpl)
    sample_val(spec)
  end

  defp build_block_item(item_tpl, {:struct, smod}, mode) do
    attrs =
      Enum.reduce(item_tpl, %{}, fn {_key, attr, pres, spec}, acc ->
        val =
          cond do
            mode == :full -> sample_val(spec)
            pres == :required -> sample_val(spec)
            true -> nil
          end

        Map.put(acc, attr, val)
      end)

    struct!(smod, attrs)
  end

  defp file_header(response?) do
    %Header{
      sub_message_type: "ZHDR",
      version: 1,
      mode: "L",
      item_number: 1,
      response_split_number: if(response?, do: 1, else: nil),
      more_response_files: if(response?, do: false, else: nil),
      sequence_number: 123,
      user_id: "BARCGB22XXX",
      operator_reference: "OP01"
    }
  end

  defp file_trailer(total) do
    %Trailer{
      sub_message_type: "ZTLR",
      version: 1,
      mode: "L",
      item_number: total,
      item_count: total
    }
  end

  # --- Tests ---

  describe "Types.format/2" do
    test "formats integers, sequence numbers, response splits, flags, ISINs, and BICs" do
      assert {:ok, "000"} = Types.format(0, {:fixed_n, 3})
      assert {:ok, "007"} = Types.format(7, {:fixed_n, 3})
      assert {:ok, "999"} = Types.format(999, {:fixed_n, 3})
      assert {:error, _} = Types.format(-1, {:fixed_n, 3})
      assert {:error, _} = Types.format(1000, {:fixed_n, 3})
      assert {:error, _} = Types.format("007", {:fixed_n, 3})

      assert {:ok, "0"} = Types.format(0, {:max_n, 4})
      assert {:ok, "9999"} = Types.format(9999, {:max_n, 4})
      assert {:error, _} = Types.format(-1, {:max_n, 4})
      assert {:error, _} = Types.format(10_000, {:max_n, 4})

      assert {:ok, "0000001"} = Types.format(1, :sequence_number)
      assert {:ok, "9999999"} = Types.format(9_999_999, :sequence_number)
      assert {:error, _} = Types.format(0, :sequence_number)
      assert {:error, _} = Types.format(10_000_000, :sequence_number)

      assert {:ok, "0010"} = Types.format({1, false}, :response_split)
      assert {:ok, "9991"} = Types.format({999, true}, :response_split)
      assert {:error, _} = Types.format({0, false}, :response_split)
      assert {:error, _} = Types.format({1000, true}, :response_split)
      assert {:error, _} = Types.format({1, 0}, :response_split)

      assert {:ok, "Y"} = Types.format(true, :flag)
      assert {:ok, "N"} = Types.format(false, :flag)
      assert {:error, _} = Types.format("Y", :flag)
      assert {:error, _} = Types.format(nil, :flag)

      assert {:ok, "ISIN GB00B03MLX29"} = Types.format("GB00B03MLX29", :isin)
      assert {:error, _} = Types.format("ISIN GB00B03MLX29", :isin)
      assert {:error, _} = Types.format("gb00b03mlx29", :isin)
      assert {:error, _} = Types.format("GB00", :isin)

      assert {:ok, "BARCGB22"} = Types.format("BARCGB22", :bic)
      assert {:ok, "BARCGB22XXX"} = Types.format("BARCGB22XXX", :bic)
      assert {:error, _} = Types.format("1234GB22", :bic)
      assert {:error, _} = Types.format(:barc, :bic)
    end

    test "formats dates, times, and timestamps strictly" do
      assert {:ok, "20250917"} = Types.format(~D[2025-09-17], :date)
      assert {:ok, "00010101"} = Types.format(~D[0001-01-01], :date)

      assert {:error, _} =
               Types.format(%Date{year: 2025, month: 2, day: 30, calendar: Calendar.ISO}, :date)

      assert {:error, _} =
               Types.format(%Date{year: 10_000, month: 1, day: 1, calendar: Calendar.ISO}, :date)

      assert {:error, _} = Types.format("20250917", :date)

      assert {:ok, "090501"} = Types.format(~T[09:05:01], :time)
      assert {:ok, "090501"} = Types.format(~T[09:05:01.000000], :time)
      assert {:error, _} = Types.format(~T[09:05:01.000001], :time)
      assert {:error, _} = Types.format("090501", :time)

      assert {:ok, "20250917090501000042"} =
               Types.format(~N[2025-09-17 09:05:01.000042], :timestamp)

      assert {:ok, "20250917090501000000"} = Types.format(~N[2025-09-17 09:05:01], :timestamp)
      assert {:error, _} = Types.format("20250917090501000000", :timestamp)
    end

    test "formats unsigned/signed decimals, fixed decimals, and Money safely" do
      assert {:ok, "0,"} = Types.format(Decimal.new(1, 0, 0), {:decimal, 15})
      assert {:ok, "0,"} = Types.format(Decimal.new(1, 0, 500), {:decimal, 15})
      assert {:ok, "500,"} = Types.format(Decimal.new(1, 5, 2), {:decimal, 15})
      assert {:ok, "0,005"} = Types.format(Decimal.new("0.005"), {:decimal, 15})
      assert {:ok, "0,00"} = Types.format(Decimal.new("0.00"), {:decimal, 15})
      assert {:ok, "0,0000000000000"} = Types.format(Decimal.new(1, 0, -13), {:decimal, 15})
      assert {:error, _} = Types.format(Decimal.new(1, 0, -14), {:decimal, 15})
      assert {:error, _} = Types.format(Decimal.new(1, 5, 10_000_000), {:decimal, 15})
      assert {:error, _} = Types.format(Decimal.new(1, 5, -10_000_000), {:decimal, 15})
      assert {:error, _} = Types.format(Decimal.new("-1.00"), {:decimal, 15})
      assert {:error, _} = Types.format(Decimal.new(-1, 0, -2), {:decimal, 15})
      assert {:error, _} = Types.format(Decimal.new("Infinity"), {:decimal, 15})
      assert {:error, _} = Types.format(Decimal.new("NaN"), {:decimal, 15})

      assert {:ok, "N0,00"} = Types.format(Decimal.new(-1, 0, -2), :signed_quantity)
      assert {:ok, "N0,"} = Types.format(Decimal.new(-1, 0, 0), :signed_quantity)

      assert {:ok, "N12345678901234,"} =
               Types.format(Decimal.new("-12345678901234"), :signed_quantity)

      assert {:error, _} = Types.format(Decimal.new("-123456789012345"), :signed_quantity)
      assert {:error, _} = Types.format(Decimal.new("-Infinity"), :signed_quantity)

      assert {:ok, "999,99"} = Types.format(Decimal.new("999.99"), {:fixed_decimal, 3, 2})
      assert {:ok, "500,"} = Types.format(Decimal.new(1, 5, 2), {:fixed_decimal, 3, 2})
      assert {:error, _} = Types.format(Decimal.new("1000.00"), {:fixed_decimal, 3, 2})
      assert {:error, _} = Types.format(Decimal.new("1.234"), {:fixed_decimal, 3, 2})
      assert {:error, _} = Types.format(Decimal.new("-1.00"), {:fixed_decimal, 3, 2})

      assert {:ok, "N1234567890123,12345"} =
               Types.format(Decimal.new("-1234567890123.12345"), {:signed_fixed_decimal, 13, 5})

      assert {:ok, "N0,00"} =
               Types.format(Decimal.new(-1, 0, -2), {:signed_fixed_decimal, 13, 5})

      assert {:error, _} =
               Types.format(Decimal.new("-12345678901234.0"), {:signed_fixed_decimal, 13, 5})

      assert {:error, _} =
               Types.format(Decimal.new("1.123456"), {:signed_fixed_decimal, 13, 5})

      assert {:ok, "GBP55000,00"} =
               Types.format(
                 %Money{currency: "GBP", amount: Decimal.new("55000.00")},
                 :unsigned_amount
               )

      assert {:error, _} =
               Types.format(
                 %Money{currency: "GBP", amount: Decimal.new("-1.00")},
                 :unsigned_amount
               )

      assert {:error, _} =
               Types.format(
                 %Money{currency: "gbp", amount: Decimal.new("1.00")},
                 :unsigned_amount
               )

      assert {:ok, "EURN12,50"} =
               Types.format(
                 %Money{currency: "EUR", amount: Decimal.new("-12.50")},
                 :signed_amount
               )
    end

    test "validates string character sets and space-valued enums" do
      assert {:ok, "    "} = Types.format("    ", {:enum, {:max_s, 4}, CT0002.election_forms()})

      assert {:ok, " "} =
               Types.format(" ", {:enum, {:max_s, 1}, CT0002.srdii_eligible_indicators()})

      assert {:error, _} = Types.format("BAD!", {:enum, {:max_s, 4}, CT0002.election_forms()})
      assert {:error, _} = Types.format("   ", {:max_x, 10})
      assert {:error, _} = Types.format("/LEAD", {:max_Q, 16})
      assert {:error, _} = Types.format("A//B", {:max_q, 16})
      assert {:error, _} = Types.format("bad\"quote", {:max_x, 20})
      assert {:error, _} = Types.format(123, {:max_an, 5})
    end
  end

  test "Encoder header rules stay 100% synchronized with all 245 message modules" do
    parser_mods = FtDexParser.__message_parsers__() |> Map.values() |> MapSet.new()
    rule_mods = Encoder.__header_rules__() |> Map.keys() |> MapSet.new()
    assert MapSet.size(parser_mods) == 245
    assert rule_mods == parser_mods

    for {mod, {type, versions, dir, pid_rule}} <- Encoder.__header_rules__() do
      for v <- versions do
        assert {_tpl, _blocks, _excl} = mod.__encode_spec__(v)

        pid_mode =
          case pid_rule do
            m when is_map(m) -> Map.fetch!(m, v)
            a -> a
          end

        # Valid header should pass CrestHeader.validate (not fail with header error)
        good_hdr = make_header(type, v, dir, pid_mode)
        assert header_ok?(mod.parse(good_hdr, []))

        # Participant ID contract
        case pid_mode do
          :required ->
            no_pid = %{good_hdr | function_participant_id: nil, data_participant_id: nil}

            assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/HDPI/"}} =
                     mod.parse(no_pid, [])

          :forbidden ->
            with_pid = %{
              good_hdr
              | function_participant_id: "PRT01",
                data_participant_id: "PRT01"
            }

            assert {:error, %Error{reason: :unexpected_field, field: ":79:/HDPI/"}} =
                     mod.parse(with_pid, [])

          :optional ->
            no_pid = %{good_hdr | function_participant_id: nil, data_participant_id: nil}

            with_pid = %{
              good_hdr
              | function_participant_id: "PRT01",
                data_participant_id: "PRT01"
            }

            assert header_ok?(mod.parse(no_pid, []))
            assert header_ok?(mod.parse(with_pid, []))
        end

        # Wrong direction
        wrong_rsq = if dir == :request, do: 2, else: nil
        wrong_dir = %{good_hdr | item_response_number: wrong_rsq}

        expected_dir_reason =
          if dir == :request,
            do: :unexpected_item_response_number,
            else: :missing_item_response_number

        assert {:error, %Error{reason: ^expected_dir_reason}} = mod.parse(wrong_dir, [])
      end

      # Unsupported version
      bad_v = Enum.max(versions) + 1
      bad_ver_hdr = make_header(type, bad_v, dir, :required)
      assert {:error, %Error{reason: :unsupported_version}} = mod.parse(bad_ver_hdr, [])

      # Wrong sub_message_type
      wrong_type_hdr = make_header("ZZZZ", hd(versions), dir, :required)
      assert {:error, %Error{reason: :invalid_message_type}} = mod.parse(wrong_type_hdr, [])
    end
  end

  defp header_ok?({:ok, _}), do: true

  defp header_ok?({:error, %Error{reason: :missing_mandatory_field, field: ":79:/HDPI/"}}),
    do: false

  defp header_ok?({:error, %Error{reason: :missing_mandatory_field}}), do: true
  defp header_ok?({:error, %Error{reason: :missing_mandatory_block}}), do: true
  defp header_ok?(_), do: false

  @tag :tmp_dir
  test "full and minimal round-trip matrix across all 299 versioned templates", %{tmp_dir: tmp} do
    all_variants =
      for {mod, {type, versions, dir, pid_rule}} <- Enum.sort(Encoder.__header_rules__()),
          v <- versions do
        pid_mode = if is_map(pid_rule), do: Map.fetch!(pid_rule, v), else: pid_rule
        {mod, type, v, dir, pid_mode}
      end

    assert length(all_variants) == 299

    for {mod, type, v, dir, pid_mode} <- all_variants, mode <- [:full, :minimal] do
      hdr = make_header(type, v, dir, pid_mode)
      msg = build_struct(mod, hdr, mode)

      assert {:ok, bin_crlf} = FtDexParser.encode_sub_message(msg)
      assert FtDexParser.encode_sub_message!(msg) == bin_crlf
      assert {:ok, io} = FtDexParser.encode_sub_message_iodata(msg)
      assert IO.iodata_to_binary(io) == bin_crlf

      assert {:ok, ^msg} = FtDexParser.parse_sub_message(bin_crlf, unknown_messages: :error)

      assert {:ok, ^msg} =
               FtDexParser.parse_sub_message_fields(bin_crlf, unknown_messages: :error)

      assert {:ok, bin_lf} = FtDexParser.encode_sub_message(msg, line_endings: :lf)
      refute String.contains?(bin_lf, "\r")

      assert {:ok, ^msg} =
               FtDexParser.parse_sub_message(bin_lf, line_endings: :any, unknown_messages: :error)
    end

    # Whole-file round-trip (encode/2, encode_file/3, encode_stream/2 -> parse/2, parse_file/2, parse_stream/2)
    for {resp?, dir} <- [{false, :request}, {true, :response}] do
      msgs =
        all_variants
        |> Enum.filter(&(elem(&1, 3) == dir))
        |> Enum.with_index(2)
        |> Enum.map(fn {{mod, type, v, d, pm}, seq} ->
          build_struct(mod, make_header(type, v, d, pm, seq), :full)
        end)

      file = %File{
        header: file_header(resp?),
        messages: msgs,
        trailer: file_trailer(length(msgs) + 2)
      }

      assert {:ok, bin} = FtDexParser.encode(file)
      assert FtDexParser.encode!(file) == bin
      assert {:ok, ^file} = FtDexParser.parse(bin, unknown_messages: :error)
      assert {:ok, ^file} = FtDexParser.parse_fields(bin, unknown_messages: :error)

      path = Path.join(tmp, "#{dir}_all.dat")
      assert :ok = FtDexParser.encode_file(file, path)
      assert {:ok, ^file} = FtDexParser.parse_file(path, unknown_messages: :error)

      stream_items = [file.header | file.messages] ++ [file.trailer]

      encoded_chunks =
        stream_items
        |> FtDexParser.encode_stream(unknown_messages: :error)
        |> Enum.map(fn {:ok, io} -> IO.iodata_to_binary(io) end)

      assert IO.iodata_to_binary(encoded_chunks) == bin

      assert Enum.to_list(FtDexParser.parse_stream(encoded_chunks, unknown_messages: :error)) ==
               Enum.map(stream_items, &{:ok, &1})
    end
  end

  test "ONKP embedded :79:/HSMT/ inside multi-message file round-trips cleanly" do
    onkp = %ONKP{
      header: make_header("ONKP", 1, :response, :optional, 2),
      sequence_number: 55,
      item_number: 3,
      processed_timestamp: ~N[2025-09-17 12:00:00.000001],
      event_number: 42,
      user_parameter: "PARAM1",
      sub_message_type: "LPPP",
      version: 2,
      field_tag: "83C",
      block_count: 1
    }

    atrp = build_struct(ATRP, make_header("ATRP", 1, :response, :required, 3), :minimal)
    file = %File{header: file_header(true), messages: [onkp, atrp], trailer: file_trailer(4)}

    assert {:ok, bin} = FtDexParser.encode(file)
    assert {:ok, ^file} = FtDexParser.parse(bin, unknown_messages: :error)
    assert {:ok, ^file} = FtDexParser.parse_fields(bin, unknown_messages: :error)
  end

  test "LSTP enforces mutually exclusive credit and debit party groups" do
    base = build_struct(LSTP, make_header("LSTP", 1, :response, :required), :minimal)

    both = %{base | credit_party_stock_id: "CRD01", debit_party_stock_id: "DBT01"}

    assert {:error, %Error{reason: :conflicting_fields, field: ":79:/IDPS/"}} =
             FtDexParser.encode_sub_message(both)

    debit_only = %{base | debit_party_stock_id: "DBT01", debit_account_id: "ACC1"}
    assert {:ok, bin} = FtDexParser.encode_sub_message(debit_only)
    assert {:ok, ^debit_only} = FtDexParser.parse_sub_message(bin)
  end

  test "FSEP v4 forbids participants while v5 allows them optionally" do
    fsep_v4 = build_struct(FSEP, make_header("FSEP", 4, :response, :forbidden), :minimal)
    assert {:ok, _} = FtDexParser.encode_sub_message(fsep_v4)

    fsep_v4_pid = %{
      fsep_v4
      | header: %{fsep_v4.header | function_participant_id: "PRT01", data_participant_id: "PRT01"}
    }

    assert {:error, %Error{reason: :unexpected_field, field: ":79:/HDPI/"}} =
             FtDexParser.encode_sub_message(fsep_v4_pid)

    fsep_v5_pid = build_struct(FSEP, make_header("FSEP", 5, :response, :required), :minimal)
    assert {:ok, bin} = FtDexParser.encode_sub_message(fsep_v5_pid)
    assert {:ok, ^fsep_v5_pid} = FtDexParser.parse_sub_message(bin)
  end

  test "all-optional repeating block boundary anchoring and rejection" do
    ndda_hdr = make_header("NDDA", 3, :request, :required)

    # All-nil first occurrence anchored with :83C:
    ndda_empty_occ = %NDDA{header: ndda_hdr, dbv_id: "DBV1", participants: [%DbvParticipant{}]}
    assert {:ok, bin1} = FtDexParser.encode_sub_message(ndda_empty_occ)
    assert String.contains?(bin1, ":83C:\r\n:18A:1\r\n")
    assert {:ok, ^ndda_empty_occ} = FtDexParser.parse_sub_message(bin1)

    # Non-overlapping adjacent occurrences anchored with :83C: before second
    ndda_split = %NDDA{
      header: ndda_hdr,
      dbv_id: "DBV1",
      participants: [
        %DbvParticipant{nationality_declaration: "GB"},
        %DbvParticipant{shared_note: "Second note"},
        %DbvParticipant{}
      ]
    }

    assert {:ok, bin2} = FtDexParser.encode_sub_message(ndda_split)
    assert {:ok, ^ndda_split} = FtDexParser.parse_sub_message(bin2)
    assert {:ok, ^ndda_split} = FtDexParser.parse_sub_message_fields(bin2)

    # ATXA trailing anchor when first occurrence only sets non-nullable idx 0 (shared_note)
    atxa_hdr = make_header("ATXA", 6, :request, :required)

    atxa = %{
      build_struct(ATXA, atxa_hdr, :minimal)
      | transaction_id: "TX1",
        participants: [
          %TxParticipant{shared_note: "First"},
          %TxParticipant{charity_id: "CHAR1"},
          %TxParticipant{}
        ]
    }

    assert {:ok, bin3} = FtDexParser.encode_sub_message(atxa)
    assert {:ok, ^atxa} = FtDexParser.parse_sub_message(bin3)
    assert {:ok, ^atxa} = FtDexParser.parse_sub_message_fields(bin3)

    # FMIN coupon_payments has NO :optional_nullable field
    fmin_base = build_struct(FMIN, make_header("FMIN", 3, :request, :required), :minimal)

    assert {:error, %Error{reason: :empty_block_occurrence}} =
             FtDexParser.encode_sub_message(%{fmin_base | coupon_payments: [%CouponPayment{}]})

    assert {:error, %Error{reason: :ambiguous_block_boundary}} =
             FtDexParser.encode_sub_message(%{
               fmin_base
               | coupon_payments: [
                   %CouponPayment{payment_date: ~D[2025-10-01]},
                   %CouponPayment{dividend_rate: Decimal.new("1.50")}
                 ]
             })

    # Overlapping FMIN coupon_payments encode unambiguously
    fmin_ok = %{
      fmin_base
      | coupon_payments: [
          %CouponPayment{payment_date: ~D[2025-10-01]},
          %CouponPayment{payment_date: ~D[2026-04-01]}
        ]
    }

    assert {:ok, bin4} = FtDexParser.encode_sub_message(fmin_ok)
    assert {:ok, ^fmin_ok} = FtDexParser.parse_sub_message(bin4)
  end

  test "rejects populated fields absent from active version or block template" do
    # Shared nested struct field absent from ATXA v6 participants template
    atxa_hdr = make_header("ATXA", 6, :request, :required)

    atxa_bad = %{
      build_struct(ATXA, atxa_hdr, :minimal)
      | transaction_id: "TX1",
        participants: [%TxParticipant{participant_id: "PRT01"}]
    }

    assert {:error, %Error{reason: :unexpected_field, message: msg1}} =
             FtDexParser.encode_sub_message(atxa_bad)

    assert msg1 =~ ":participant_id"

    # Version-conditional scalar (v008+) and repeating block (v009+) on KCAP v007
    kcap_v7 = build_struct(KCAP, make_header("KCAP", 7, :response, :optional), :minimal)

    assert {:error, %Error{reason: :unexpected_field, message: msg2}} =
             FtDexParser.encode_sub_message(%{kcap_v7 | fractions_paid_by_issuer: "Y"})

    assert msg2 =~ ":fractions_paid_by_issuer"

    assert {:error, %Error{reason: :unexpected_field, message: msg3}} =
             FtDexParser.encode_sub_message(%{
               kcap_v7
               | link_to_web_pages: ["https://example.com"]
             })

    assert msg3 =~ ":link_to_web_pages"

    # Arbitrary extra map key injected into a struct
    assert {:error, %Error{reason: :unexpected_field, message: msg4}} =
             FtDexParser.encode_sub_message(Map.put(kcap_v7, :extra_key, true))

    assert msg4 =~ ":extra_key"
  end

  test "repeating block validation errors (min_count, >99, wrong struct, non-list)" do
    atrq_hdr = make_header("ATRQ", 1, :request, :required)

    assert {:error, %Error{reason: :missing_mandatory_block, field: ":18A:"}} =
             FtDexParser.encode_sub_message(%ATRQ{header: atrq_hdr, selections: []})

    assert {:error, %Error{reason: :invalid_field_value, field: ":18A:"}} =
             FtDexParser.encode_sub_message(%ATRQ{header: atrq_hdr, selections: :not_a_list})

    assert {:error, %Error{reason: :invalid_field_value, field: ":18A:"}} =
             FtDexParser.encode_sub_message(%ATRQ{header: atrq_hdr, selections: [%{wrong: true}]})

    sel = %FtDexParser.Messages.CT0212.Selection{
      transaction_reference_number: "R1",
      fca_report_status: "N"
    }

    assert {:error, %Error{reason: :invalid_field_value, field: ":18A:"}} =
             FtDexParser.encode_sub_message(%ATRQ{
               header: atrq_hdr,
               selections: List.duplicate(sel, 100)
             })
  end

  test "RawSubMessage encoding, unknown_messages option, and field sanitization" do
    raw_msg = %RawSubMessage{
      header: make_header("ZZZZ", 1, :request, :forbidden, 2),
      fields: [
        %Field{tag: "79", codeword: "UTST", value: "HELLO", line: 1},
        %Field{tag: "20", codeword: nil, value: "REF1", line: 2},
        %Field{tag: "35B", codeword: nil, value: "ISIN GB00B03MLX29", line: 3}
      ]
    }

    assert {:ok, bin} = FtDexParser.encode_sub_message(raw_msg)
    assert {:ok, %RawSubMessage{} = parsed} = FtDexParser.parse_sub_message(bin)
    assert parsed.header == raw_msg.header

    assert Enum.map(parsed.fields, &{&1.tag, &1.codeword, &1.value}) ==
             Enum.map(raw_msg.fields, &{&1.tag, &1.codeword, &1.value})

    assert {:error, %Error{reason: :unsupported_message_type}} =
             FtDexParser.encode_sub_message(raw_msg, unknown_messages: :error)

    # Embedded :79:/HSMT/ rejected
    assert {:error, %Error{reason: :unexpected_field, field: ":79:/HSMT/"}} =
             FtDexParser.encode_sub_message(%{
               raw_msg
               | fields: [%Field{tag: "79", codeword: "HSMT", value: "QFCQ", line: 1}]
             })

    # Invalid codeword group letter rejected
    assert {:error, %Error{reason: :invalid_codeword}} =
             FtDexParser.encode_sub_message(%{
               raw_msg
               | fields: [%Field{tag: "79", codeword: "ZZZZ", value: "X", line: 1}]
             })

    # Invalid numeric tag rejected
    assert {:error, %Error{reason: :invalid_field_syntax}} =
             FtDexParser.encode_sub_message(%{
               raw_msg
               | fields: [%Field{tag: "999", codeword: nil, value: "X", line: 1}]
             })

    # Non-binary field value rejected without crashing
    assert {:error, %Error{reason: :invalid_field_value}} =
             FtDexParser.encode_sub_message(%{
               raw_msg
               | fields: [%Field{tag: "79", codeword: 123, value: :bad, line: 1}]
             })

    # Embedded CR / LF rejected
    for bad <- ["A\r\nB", "A\nB", "A\rB"] do
      assert {:error, %Error{reason: :invalid_line_ending}} =
               FtDexParser.encode_sub_message(%{
                 raw_msg
                 | fields: [%Field{tag: "20", codeword: nil, value: bad, line: 1}]
               })
    end
  end

  test "envelope, header/trailer, raising variants, and option validation errors" do
    qfcq = %QFCQ{
      header: make_header("QFCQ", 25, :request, :forbidden, 2),
      file_change_category: "S"
    }

    assert {:error, %Error{reason: :invalid_header}} =
             Encoder.encode_header_iodata(%{file_header(false) | sub_message_type: "BAD!"})

    assert {:error, %Error{reason: :invalid_field_value, field: ":79:/HRSC/"}} =
             Encoder.encode_header_iodata(%{file_header(false) | response_split_number: 1})

    assert {:error, %Error{reason: :invalid_trailer}} =
             Encoder.encode_trailer_iodata(%{file_trailer(3) | sub_message_type: "BAD!"})

    assert {:error, %Error{reason: :invalid_item_sequence}} =
             FtDexParser.encode(%File{
               header: %{file_header(false) | item_number: 2},
               messages: [qfcq],
               trailer: file_trailer(3)
             })

    assert {:error, %Error{reason: :missing_data_messages}} =
             FtDexParser.encode(%File{
               header: file_header(false),
               messages: [],
               trailer: file_trailer(2)
             })

    assert {:error, %Error{reason: :missing_item_response_number}} =
             FtDexParser.encode(%File{
               header: file_header(true),
               messages: [qfcq],
               trailer: file_trailer(3)
             })

    assert {:error, %Error{reason: :item_count_mismatch}} =
             FtDexParser.encode(%File{
               header: file_header(false),
               messages: [qfcq],
               trailer: %{file_trailer(3) | item_count: 99}
             })

    assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/HDPI/"}} =
             FtDexParser.encode_sub_message(%{
               qfcq
               | header: %{qfcq.header | function_participant_id: "PRT01"}
             })

    assert {:error, %Error{reason: :unexpected_control_message}} =
             FtDexParser.encode_sub_message(file_header(false))

    assert {:error, %Error{reason: :unexpected_control_message}} =
             FtDexParser.encode_sub_message(file_trailer(3))

    assert {:error, %Error{reason: :unsupported_message_type}} =
             FtDexParser.encode_sub_message(%URI{})

    assert_raise Error, fn ->
      FtDexParser.encode!(%File{
        header: file_header(false),
        messages: [],
        trailer: file_trailer(2)
      })
    end

    assert_raise Error, fn ->
      FtDexParser.encode_sub_message!(%{qfcq | file_change_category: "Z"})
    end

    assert_raise ArgumentError, fn ->
      FtDexParser.encode_sub_message(qfcq, line_endings: :any)
    end

    assert_raise ArgumentError, fn ->
      FtDexParser.encode_sub_message(qfcq, unknown_messages: :ignore)
    end
  end

  test "encode_stream/2 envelope errors and lazy halt on first error" do
    qfcq = %QFCQ{
      header: make_header("QFCQ", 25, :request, :forbidden, 2),
      file_change_category: "D"
    }

    assert [{:error, %Error{reason: :empty_input}}] = Enum.to_list(FtDexParser.encode_stream([]))

    assert [{:error, %Error{reason: :invalid_header}}] =
             Enum.to_list(FtDexParser.encode_stream([qfcq]))

    assert [{:ok, _}, {:error, %Error{reason: :missing_trailer}}] =
             Enum.to_list(FtDexParser.encode_stream([file_header(false)]))

    assert [{:ok, _}, {:error, %Error{reason: :missing_data_messages}}] =
             Enum.to_list(FtDexParser.encode_stream([file_header(false), file_trailer(2)]))

    assert [{:ok, _}, {:ok, _}, {:error, %Error{reason: :invalid_trailer}}] =
             Enum.to_list(FtDexParser.encode_stream([file_header(false), qfcq]))

    assert [{:ok, _}, {:ok, _}, {:ok, _}, {:error, %Error{reason: :unexpected_control_message}}] =
             Enum.to_list(
               FtDexParser.encode_stream([file_header(false), qfcq, file_trailer(3), qfcq])
             )

    # Infinite stream halts immediately after emitting the first error
    infinite =
      Stream.concat(
        [file_header(false), %{qfcq | file_change_category: "BAD"}],
        Stream.repeatedly(fn -> raise "should not pull" end)
      )

    assert [{:ok, _}, {:error, %Error{reason: :invalid_field_value}}] =
             Enum.to_list(FtDexParser.encode_stream(infinite))

    # Suspended consumer (Stream.zip) also halts immediately without pulling upstream
    assert [{{:ok, _}, 1}, {{:error, %Error{reason: :invalid_field_value}}, 2}] =
             infinite
             |> FtDexParser.encode_stream()
             |> Stream.zip(1..10)
             |> Enum.to_list()
  end
end
