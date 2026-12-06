defmodule FtDexParser.Messages.CT0015Test do
  use ExUnit.Case, async: true

  alias FtDexParser.{CrestHeader, Error, File}
  alias FtDexParser.Messages.{OAKP, OFIQ, OFNP, OFTP, OFTQ, ONKP}

  defp crlf(lines), do: Enum.join(lines, "\r\n") <> "\r\n"

  describe "OFTQ and OFIQ (status requests)" do
    test "parses OFTQ and OFIQ in a request file" do
      raw =
        crlf([
          ":79:/HSMT/ZHDR",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000001",
          ":79:/UFTQ/0000100",
          ":79:/IUSE/UKUSER01",
          ":79:/UOPR/OP001",
          ":79:/HSMT/OFTQ",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000002",
          ":79:/HSMT/OFIQ",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000003",
          ":79:/UFTQ/0000099",
          ":79:/HSMT/ZTLR",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000004",
          ":79:/NFTC/00000004"
        ])

      assert {:ok,
              %File{
                messages: [
                  %OFTQ{header: %CrestHeader{sub_message_type: "OFTQ", item_number: 2}},
                  %OFIQ{
                    header: %CrestHeader{sub_message_type: "OFIQ", item_number: 3},
                    sequence_number: 99
                  }
                ]
              }} = FtDexParser.parse(raw)
    end

    test "rejects participant IDs on OFTQ and OFIQ and body fields on OFTQ" do
      oftq_with_part =
        crlf([
          ":79:/HSMT/OFTQ",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000002",
          ":79:/HFPI/PRT01",
          ":79:/HDPI/PRT01"
        ])

      assert {:error, %Error{reason: :unexpected_field, field: ":79:/HDPI/"}} =
               FtDexParser.parse_sub_message(oftq_with_part)

      oftq_with_body =
        crlf([
          ":79:/HSMT/OFTQ",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000002",
          ":79:/UFTQ/0000001"
        ])

      assert {:error, %Error{reason: :unexpected_field, field: ":79:/UFTQ/"}} =
               FtDexParser.parse_sub_message(oftq_with_body)

      ofiq_with_part =
        crlf([
          ":79:/HSMT/OFIQ",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000002",
          ":79:/HFPI/PRT01",
          ":79:/HDPI/PRT01",
          ":79:/UFTQ/0000001"
        ])

      assert {:error, %Error{reason: :unexpected_field, field: ":79:/HDPI/"}} =
               FtDexParser.parse_sub_message(ofiq_with_part)
    end
  end

  describe "OFNP (file transfer nak response)" do
    test "parses OFNP with and without optional user_parameter and participant IDs" do
      minimal =
        crlf([
          ":79:/HSMT/OFNP",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000002",
          ":79:/HRSQ/00000000",
          ":79:/UFTQ/0003457",
          ":79:/SPRC/20250917120504000000",
          ":79:/NEVT/0042"
        ])

      assert {:ok,
              %OFNP{
                sequence_number: 3457,
                processed_timestamp: ~N[2025-09-17 12:05:04.000000],
                event_number: 42,
                user_parameter: nil
              }} = FtDexParser.parse_sub_message(minimal)

      full =
        crlf([
          ":79:/HSMT/OFNP",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000002",
          ":79:/HRSQ/00000000",
          ":79:/HFPI/PRT01",
          ":79:/HDPI/PRT01",
          ":79:/UFTQ/0003457",
          ":79:/SPRC/20250917120504000000",
          ":79:/NEVT/1234",
          ":79:/UPAR/Bad operator ref"
        ])

      assert {:ok, %OFNP{event_number: 1234, user_parameter: "Bad operator ref"}} =
               FtDexParser.parse_sub_message(full)
    end
  end

  describe "OFTP, OAKP, and ONKP inside a full response file" do
    test "parses OFTP + OAKP + back-to-back ONKP (minimal and full) without splitting on ONKP body :79:/HSMT/" do
      raw =
        crlf([
          ":79:/HSMT/ZHDR",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000001",
          ":79:/HRSC/0010",
          ":79:/UFTQ/0003457",
          ":79:/IUSE/UKUSER01",
          ":79:/UOPR/OP001",
          # OFTP
          ":79:/HSMT/OFTP",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000002",
          ":79:/HRSQ/00000000",
          ":79:/UFTQ/0003457",
          ":79:/SINP/20250917120000000000",
          ":79:/NFTS/1",
          ":79:/NFTI/0",
          ":79:/NFTU/2",
          # OAKP
          ":79:/HSMT/OAKP",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000003",
          ":79:/HRSQ/00000002",
          ":79:/HFPI/REG01",
          ":79:/HDPI/REG01",
          ":79:/UFTQ/0003457",
          ":79:/HSEQ/00000002",
          ":79:/SPRC/20250917120001000000",
          # ONKP (minimal: ends right at :79:/HVRN/ before the next ONKP)
          ":79:/HSMT/ONKP",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000004",
          ":79:/HRSQ/00000003",
          ":79:/HFPI/REG01",
          ":79:/HDPI/REG01",
          ":79:/UFTQ/0003457",
          ":79:/HSEQ/00000003",
          ":79:/SPRC/20250917120002000000",
          ":79:/NEVT/501",
          ":79:/HSMT/LRRA",
          ":79:/HVRN/001",
          # ONKP (full: with UPAR, ITAG, and 18A block_count)
          ":79:/HSMT/ONKP",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000005",
          ":79:/HRSQ/00000004",
          ":79:/UFTQ/0003457",
          ":79:/HSEQ/00000004",
          ":79:/SPRC/20250917120003000000",
          ":79:/NEVT/902",
          ":79:/UPAR/Invalid ISIN",
          ":79:/HSMT/ADVN",
          ":79:/HVRN/008",
          ":79:/ITAG/:35B:",
          ":18A:2",
          # ZTLR
          ":79:/HSMT/ZTLR",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000006",
          ":79:/NFTC/00000006"
        ])

      assert {:ok, %File{messages: [oftp, oakp, onkp1, onkp2]}} =
               FtDexParser.parse(raw, unknown_messages: :error)

      assert %OFTP{successful_items: 1, invalid_items: 0, unsuccessful_items: 2} = oftp
      assert %OAKP{sequence_number: 3457, item_number: 2} = oakp

      assert %ONKP{
               sequence_number: 3457,
               item_number: 3,
               processed_timestamp: ~N[2025-09-17 12:00:02.000000],
               event_number: 501,
               user_parameter: nil,
               sub_message_type: "LRRA",
               version: 1,
               field_tag: nil,
               block_count: nil
             } = onkp1

      assert %ONKP{
               sequence_number: 3457,
               item_number: 4,
               processed_timestamp: ~N[2025-09-17 12:00:03.000000],
               event_number: 902,
               user_parameter: "Invalid ISIN",
               sub_message_type: "ADVN",
               version: 8,
               field_tag: ":35B:",
               block_count: 2
             } = onkp2
    end

    test "reports missing mandatory :79:/HVRN/ inside malformed standalone ONKP" do
      bad_onkp =
        crlf([
          ":79:/HSMT/ONKP",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000002",
          ":79:/HRSQ/00000002",
          ":79:/UFTQ/0003457",
          ":79:/HSEQ/00000002",
          ":79:/SPRC/20250917120002000000",
          ":79:/NEVT/501",
          ":79:/HSMT/LRRA"
        ])

      assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/HVRN/"}} =
               FtDexParser.parse_sub_message(bad_onkp)
    end
  end
end
