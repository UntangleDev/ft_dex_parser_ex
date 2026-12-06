defmodule FtDexParserTest do
  use ExUnit.Case, async: true

  alias FtDexParser.{CrestHeader, Error, File, Header, Money, RawSubMessage, Trailer}
  alias FtDexParser.Messages.{LPPP, OAKP, OFTP}

  defp crlf(lines), do: Enum.join(lines, "\r\n") <> "\r\n"

  defp zhdr_lines(opts \\ []) do
    split = Keyword.get(opts, :split, "0010")

    base = [
      ":79:/HSMT/ZHDR",
      ":79:/HVRN/001",
      ":79:/HMDE/#{Keyword.get(opts, :mode, "L")}",
      ":79:/HSEQ/#{Keyword.get(opts, :seq, "00000001")}"
    ]

    split_line = if split, do: [":79:/HRSC/#{split}"], else: []

    base ++
      split_line ++
      [
        ":79:/UFTQ/#{Keyword.get(opts, :uftq, "0003457")}",
        ":79:/IUSE/#{Keyword.get(opts, :user, "UKUSER01")}",
        ":79:/UOPR/#{Keyword.get(opts, :opr, "OP001")}"
      ]
  end

  defp ztlr_lines(seq, count) do
    [
      ":79:/HSMT/ZTLR",
      ":79:/HVRN/001",
      ":79:/HMDE/L",
      ":79:/HSEQ/#{seq}",
      ":79:/NFTC/#{count}"
    ]
  end

  defp minimal_lppp_lines(opts \\ []) do
    version = Keyword.get(opts, :version, "001")
    seq = Keyword.get(opts, :seq, "00000002")
    rsq = Keyword.get(opts, :rsq, "00000002")
    credit_acct = Keyword.get(opts, :credit_account, "CRACCT01")
    debit_acct = Keyword.get(opts, :debit_account, "DBACCT01")

    [
      ":79:/HSMT/LPPP",
      ":79:/HVRN/#{version}",
      ":79:/HMDE/L",
      ":79:/HSEQ/#{seq}",
      ":79:/HRSQ/#{rsq}",
      ":79:/HFPI/REG01",
      ":79:/HDPI/REG01",
      ":79:/ITXN/TXN0000000000001",
      ":35B:ISIN GB0010020041",
      ":79:/NRRD/1",
      ":79:/SRUR/20250917090000123456",
      ":79:/ICPS/PRT02",
      ":79:/UCRA/#{credit_acct}",
      ":79:/IDPS/PRT01",
      ":79:/UDRA/#{debit_acct}",
      ":35A:26000,",
      ":79:/STAK/20250917090100000000",
      ":79:/CRRS/T",
      ":79:/SVAL/20250917085959500000",
      ":79:/CTXT/DEL"
    ]
  end

  defp full_lppp_v2_lines(seq \\ "00000002") do
    [
      ":79:/HSMT/LPPP",
      ":79:/HVRN/002",
      ":79:/HMDE/L",
      ":79:/HSEQ/#{seq}",
      ":79:/HRSQ/00000002",
      ":79:/HFPI/REG01",
      ":79:/HDPI/REG01",
      ":79:/ITXN/A1B2C3D4E5F60001",
      ":35B:ISIN GB00B03MLX29",
      ":79:/NRRD/0002",
      ":79:/SRUR/20250917090000123456",
      ":79:/ICPS/PRT02",
      ":79:/UCRA/MEM00002",
      ":79:/CNDC/GB",
      ":79:/IDPS/PRT01",
      ":79:/UDRA/MEM00001",
      ":79:/CNDD/IE",
      ":35A:1500,7500",
      ":32B:GBP55000,00",
      ":79:/IBRK/BRK01",
      ":79:/SCIR/20250917085958000001",
      ":20:TRANSREF-01/A",
      ":79:/STAK/20250917090100000000",
      ":79:/EREG/20250917",
      ":79:/TREG/091530",
      ":79:/SRES/20250917091531654321",
      ":79:/CRRS/B",
      ":79:/SVAL/20250917085959500000",
      ":79:/CBDR/I",
      ":79:/CTXT/DEL",
      ":79:/CBDS/C",
      ":79:/VG1U/1000,2500",
      ":79:/VG2U/500,5000",
      ":79:/UCPR/CREDIT-REF-01",
      ":79:/UDPR/DEBIT-REF-01"
    ]
  end

  describe "LPPP v001 and v002 parsing" do
    test "parses a complete file containing a minimal LPPP v001 message" do
      raw = crlf(zhdr_lines() ++ minimal_lppp_lines() ++ ztlr_lines("00000003", "00000003"))

      assert {:ok,
              %File{
                header: %Header{
                  sub_message_type: "ZHDR",
                  version: 1,
                  mode: "L",
                  item_number: 1,
                  response_split_number: 1,
                  more_response_files: false,
                  sequence_number: 3457,
                  user_id: "UKUSER01",
                  operator_reference: "OP001"
                },
                messages: [
                  %LPPP{
                    header: %CrestHeader{
                      sub_message_type: "LPPP",
                      version: 1,
                      mode: "L",
                      item_number: 2,
                      item_response_number: 2,
                      function_participant_id: "REG01",
                      data_participant_id: "REG01"
                    },
                    transaction_id: "TXN0000000000001",
                    isin: "GB0010020041",
                    registration_request_drop_number: 1,
                    rur_available_timestamp: ~N[2025-09-17 09:00:00.123456],
                    credit_party_stock_id: "PRT02",
                    credit_account_id: "CRACCT01",
                    credit_nationality_declaration: nil,
                    debit_party_stock_id: "PRT01",
                    debit_account_id: "DBACCT01",
                    debit_nationality_declaration: nil,
                    quantity: quantity,
                    consideration: nil,
                    broker_id: nil,
                    settled_by_circles_timestamp: nil,
                    transaction_reference: nil,
                    taken_timestamp: ~N[2025-09-17 09:01:00.000000],
                    registered_date: nil,
                    registered_time: nil,
                    responded_timestamp: nil,
                    registration_request_status: "T",
                    value_timestamp: ~N[2025-09-17 08:59:59.500000],
                    bad_delivery_reason: nil,
                    transaction_type: "DEL",
                    bad_delivery_status: nil,
                    group_1_units: nil,
                    group_2_units: nil,
                    credit_party_transaction_reference: nil,
                    debit_party_transaction_reference: nil
                  }
                ],
                trailer: %Trailer{
                  sub_message_type: "ZTLR",
                  version: 1,
                  mode: "L",
                  item_number: 3,
                  item_count: 3
                }
              }} = FtDexParser.parse(raw)

      assert quantity == Decimal.new("26000")
    end

    test "parses a full LPPP v002 message with all 28 body fields" do
      raw = crlf(full_lppp_v2_lines())

      assert {:ok, %LPPP{} = msg} = FtDexParser.parse_sub_message(raw)
      assert msg.header.version == 2
      assert msg.transaction_id == "A1B2C3D4E5F60001"
      assert msg.isin == "GB00B03MLX29"
      assert msg.registration_request_drop_number == 2
      assert msg.credit_nationality_declaration == "GB"
      assert msg.debit_nationality_declaration == "IE"
      assert msg.quantity == Decimal.new("1500.7500")
      assert msg.consideration == %Money{currency: "GBP", amount: Decimal.new("55000.00")}
      assert msg.broker_id == "BRK01"
      assert msg.settled_by_circles_timestamp == ~N[2025-09-17 08:59:58.000001]
      assert msg.transaction_reference == "TRANSREF-01/A"
      assert msg.registered_date == ~D[2025-09-17]
      assert msg.registered_time == ~T[09:15:30]
      assert msg.responded_timestamp == ~N[2025-09-17 09:15:31.654321]
      assert msg.registration_request_status == "B"
      assert msg.bad_delivery_reason == "I"
      assert msg.transaction_type == "DEL"
      assert msg.bad_delivery_status == "C"
      assert msg.group_1_units == Decimal.new("1000.2500")
      assert msg.group_2_units == Decimal.new("500.5000")
      assert msg.credit_party_transaction_reference == "CREDIT-REF-01"
      assert msg.debit_party_transaction_reference == "DEBIT-REF-01"
    end

    test "accepts empty tag (nil) and all-spaces (undesignated) for Y/N account IDs" do
      raw = crlf(minimal_lppp_lines(credit_account: "", debit_account: "        "))

      assert {:ok, %LPPP{credit_account_id: nil, debit_account_id: "        "}} =
               FtDexParser.parse_sub_message(raw)
    end

    test "rejects omitted :79:/UCRA/ tag even though its value is nullable (Y/N)" do
      lines = Enum.reject(minimal_lppp_lines(), &String.starts_with?(&1, ":79:/UCRA/"))

      assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/UCRA/"}} =
               FtDexParser.parse_sub_message(crlf(lines))
    end

    test "rejects empty value on mandatory non-nullable field" do
      lines =
        Enum.map(minimal_lppp_lines(), fn
          ":79:/ICPS/" <> _ -> ":79:/ICPS/"
          other -> other
        end)

      assert {:error, %Error{reason: :empty_field_value, field: ":79:/ICPS/"}} =
               FtDexParser.parse_sub_message(crlf(lines))
    end

    test "rejects v002-only fields inside an LPPP v001 message" do
      v1_with_tx_ref =
        minimal_lppp_lines(version: "001")
        |> List.insert_at(16, ":20:TRANSREF-01")

      assert {:error, %Error{reason: :unexpected_field, field: ":20:"}} =
               FtDexParser.parse_sub_message(crlf(v1_with_tx_ref))

      v1_with_vg1u = minimal_lppp_lines(version: "001") ++ [":79:/VG1U/100,"]

      assert {:error, %Error{reason: :unexpected_field, field: ":79:/VG1U/"}} =
               FtDexParser.parse_sub_message(crlf(v1_with_vg1u))
    end

    test "rejects out-of-order, duplicate, and unknown fields" do
      # Swap :79:/IBRK/ (optional) after :79:/STAK/ (required)
      out_of_order =
        minimal_lppp_lines()
        |> List.insert_at(17, ":79:/IBRK/BRK01")

      assert {:error, %Error{reason: :out_of_order_field, field: ":79:/IBRK/"}} =
               FtDexParser.parse_sub_message(crlf(out_of_order))

      duplicate =
        minimal_lppp_lines()
        |> List.insert_at(10, ":79:/NRRD/2")

      assert {:error, %Error{reason: :duplicate_field, field: ":79:/NRRD/"}} =
               FtDexParser.parse_sub_message(crlf(duplicate))

      unknown = minimal_lppp_lines() ++ [":79:/UDES/CERT01"]

      assert {:error, %Error{reason: :unexpected_field, field: ":79:/UDES/"}} =
               FtDexParser.parse_sub_message(crlf(unknown))
    end

    test "rejects invalid enum codes and unsupported LPPP version" do
      bad_status =
        Enum.map(minimal_lppp_lines(), fn
          ":79:/CRRS/T" -> ":79:/CRRS/Z"
          other -> other
        end)

      assert {:error, %Error{reason: :invalid_field_value, field: ":79:/CRRS/"}} =
               FtDexParser.parse_sub_message(crlf(bad_status))

      bad_tx_type =
        Enum.map(minimal_lppp_lines(), fn
          ":79:/CTXT/DEL" -> ":79:/CTXT/ZZZ"
          other -> other
        end)

      assert {:error, %Error{reason: :invalid_field_value, field: ":79:/CTXT/"}} =
               FtDexParser.parse_sub_message(crlf(bad_tx_type))

      bad_ver = minimal_lppp_lines(version: "003")

      assert {:error, %Error{reason: :unsupported_version, field: ":79:/HVRN/"}} =
               FtDexParser.parse_sub_message(crlf(bad_ver))
    end

    test "requires :79:/HRSQ/, :79:/HFPI/, and :79:/HDPI/ on standalone LPPP" do
      no_hrsq = Enum.reject(minimal_lppp_lines(), &String.starts_with?(&1, ":79:/HRSQ/"))

      assert {:error, %Error{reason: :missing_item_response_number, field: ":79:/HRSQ/"}} =
               FtDexParser.parse_sub_message(crlf(no_hrsq))

      no_participants =
        Enum.reject(minimal_lppp_lines(), fn line ->
          String.starts_with?(line, ":79:/HFPI/") or String.starts_with?(line, ":79:/HDPI/")
        end)

      assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/HDPI/"}} =
               FtDexParser.parse_sub_message(crlf(no_participants))

      only_hfpi = Enum.reject(minimal_lppp_lines(), &String.starts_with?(&1, ":79:/HDPI/"))

      assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/HDPI/"}} =
               FtDexParser.parse_sub_message(crlf(only_hfpi))
    end

    test "exposes Annex A code lookup maps" do
      assert LPPP.registration_request_statuses()["R"] == "Registered"
      assert map_size(LPPP.registration_request_statuses()) == 7
      assert LPPP.bad_delivery_reasons()["I"] == "Insufficient stock"
      assert map_size(LPPP.bad_delivery_reasons()) == 12
      assert LPPP.bad_delivery_statuses()["C"] == "Confirmed"
      assert map_size(LPPP.bad_delivery_statuses()) == 8
      assert LPPP.transaction_types()["DEL"] == "Standard delivery"
      assert map_size(LPPP.transaction_types()) == 42
    end
  end

  describe "envelope and mixed file parsing" do
    test "parses the Manual Section 3.7.2 outgoing response example (OFTP + OAKP)" do
      manual_example =
        crlf([
          ":79:/HSMT/ZHDR",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000001",
          ":79:/HRSC/0010",
          ":79:/UFTQ/0003457",
          ":79:/IUSE/UKUSER01",
          ":79:/UOPR/OP001",
          ":79:/HSMT/OFTP",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000002",
          ":79:/HRSQ/00000000",
          ":79:/UFTQ/0003457",
          ":79:/SINP/20190131120504000000",
          ":79:/NFTS/1",
          ":79:/NFTI/0",
          ":79:/NFTU/0",
          ":79:/HSMT/OAKP",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000003",
          ":79:/HRSQ/00000002",
          ":79:/HFPI/PRT01",
          ":79:/HDPI/PRT01",
          ":79:/UFTQ/0003457",
          ":79:/HSEQ/00000002",
          ":79:/SPRC/20190131120506000000",
          ":79:/HSMT/ZTLR",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000004",
          ":79:/NFTC/00000004"
        ])

      assert {:ok, %File{header: header, messages: [oftp, oakp], trailer: trailer}} =
               FtDexParser.parse(manual_example)

      assert Header.response?(header)

      assert %OFTP{
               header: %CrestHeader{
                 sub_message_type: "OFTP",
                 version: 1,
                 item_number: 2,
                 item_response_number: 0,
                 function_participant_id: nil,
                 data_participant_id: nil
               },
               sequence_number: 3457,
               input_timestamp: ~N[2019-01-31 12:05:04.000000],
               successful_items: 1,
               invalid_items: 0,
               unsuccessful_items: 0
             } = oftp

      assert %OAKP{
               header: %CrestHeader{
                 sub_message_type: "OAKP",
                 version: 1,
                 item_number: 3,
                 item_response_number: 2,
                 function_participant_id: "PRT01",
                 data_participant_id: "PRT01"
               },
               sequence_number: 3457,
               item_number: 2,
               processed_timestamp: ~N[2019-01-31 12:05:06.000000]
             } = oakp

      assert trailer.item_count == 4
    end

    test "parses mixed file with unimplemented message + LPPP v1 + LPPP v2 and rejects unknown when configured" do
      unimplemented = [
        ":79:/HSMT/ATXP",
        ":79:/HVRN/018",
        ":79:/HMDE/L",
        ":79:/HSEQ/00000002",
        ":79:/HRSQ/00000002",
        ":79:/ITXN/TXN0000000000099"
      ]

      raw =
        crlf(
          zhdr_lines(split: "0021") ++
            unimplemented ++
            minimal_lppp_lines(version: "001", seq: "00000003") ++
            full_lppp_v2_lines("00000004") ++
            ztlr_lines("00000005", "00000005")
        )

      assert {:ok, %File{header: header, messages: [%RawSubMessage{}, %LPPP{}, %LPPP{}]}} =
               FtDexParser.parse(raw)

      assert header.response_split_number == 2
      assert header.more_response_files == true

      assert {:error, %Error{reason: :unsupported_message_type, item_number: 2}} =
               FtDexParser.parse(raw, unknown_messages: :error)
    end

    test "validates envelope integrity (header, trailer, sequence numbers, item count, response mode)" do
      # Empty file (ZHDR + ZTLR only)
      empty_env = crlf(zhdr_lines() ++ ztlr_lines("00000002", "00000002"))

      assert {:error, %Error{reason: :missing_data_messages}} = FtDexParser.parse(empty_env)

      # Only ZHDR
      assert {:error, %Error{reason: :missing_trailer}} = FtDexParser.parse(crlf(zhdr_lines()))

      # Missing ZHDR
      no_hdr = crlf(minimal_lppp_lines() ++ ztlr_lines("00000003", "00000003"))
      assert {:error, %Error{reason: :invalid_header}} = FtDexParser.parse(no_hdr)

      # Missing ZTLR
      no_tlr = crlf(zhdr_lines() ++ minimal_lppp_lines())
      assert {:error, %Error{reason: :invalid_trailer}} = FtDexParser.parse(no_tlr)

      # Gap in item sequence number
      bad_seq =
        crlf(
          zhdr_lines() ++
            minimal_lppp_lines(seq: "00000005") ++
            ztlr_lines("00000003", "00000003")
        )

      assert {:error, %Error{reason: :invalid_item_sequence, item_number: 5}} =
               FtDexParser.parse(bad_seq)

      # Trailer item count mismatch
      bad_count = crlf(zhdr_lines() ++ minimal_lppp_lines() ++ ztlr_lines("00000003", "00000099"))

      assert {:error, %Error{reason: :item_count_mismatch, field: ":79:/NFTC/"}} =
               FtDexParser.parse(bad_count)

      # Request file (no HRSC) containing response sub-message (has HRSQ)
      req_with_rsq =
        crlf(
          zhdr_lines(split: nil) ++
            minimal_lppp_lines() ++
            ztlr_lines("00000003", "00000003")
        )

      assert {:error, %Error{reason: :unexpected_item_response_number, item_number: 2}} =
               FtDexParser.parse(req_with_rsq)

      # Extra ZHDR inside body
      nested_zhdr =
        crlf(
          zhdr_lines() ++
            zhdr_lines(seq: "00000002") ++
            ztlr_lines("00000003", "00000003")
        )

      assert {:error, %Error{reason: :unexpected_control_message}} =
               FtDexParser.parse(nested_zhdr)
    end

    test "parse!/2 raises Error, parse_sub_message/2 rejects control or multiple messages, parse_file/2 reads disk" do
      assert_raise Error, fn ->
        FtDexParser.parse!("")
      end

      assert {:error, %Error{reason: :unexpected_control_message}} =
               FtDexParser.parse_sub_message(crlf(zhdr_lines()))

      two_msgs = crlf(minimal_lppp_lines(seq: "00000002") ++ minimal_lppp_lines(seq: "00000003"))

      assert {:error, %Error{reason: :multiple_sub_messages}} =
               FtDexParser.parse_sub_message(two_msgs)

      raw = crlf(zhdr_lines() ++ full_lppp_v2_lines() ++ ztlr_lines("00000003", "00000003"))
      tmp = Path.join(System.tmp_dir!(), "ft_dex_lppp_#{System.unique_integer([:positive])}.dat")

      try do
        Elixir.File.write!(tmp, raw)
        assert {:ok, %File{messages: [%LPPP{isin: "GB00B03MLX29"}]}} = FtDexParser.parse_file(tmp)
      after
        Elixir.File.rm(tmp)
      end

      assert {:error, :enoent} = FtDexParser.parse_file(tmp)
    end
  end
end
