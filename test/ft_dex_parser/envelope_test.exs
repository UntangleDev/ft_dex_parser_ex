defmodule FtDexParser.EnvelopeTest do
  use ExUnit.Case, async: true

  alias FtDexParser.{CrestHeader, Error, Field, File, Header, Trailer}

  alias FtDexParser.Messages.{
    LCRP,
    LPPP,
    LRAP,
    LSDP,
    LSRP,
    LSTP,
    LSWP,
    OAKP,
    OFNP,
    OFTP,
    ONKP
  }

  defp crlf(lines), do: Enum.join(lines, "\r\n") <> "\r\n"

  defp tokenize!(lines) do
    {:ok, fields} = Field.tokenize(crlf(lines))
    fields
  end

  @valid_zhdr [
    {":79:/HSMT/", ":79:/HSMT/ZHDR", true, ":79:/HSMT/ZHD"},
    {":79:/HVRN/", ":79:/HVRN/001", true, ":79:/HVRN/1"},
    {":79:/HMDE/", ":79:/HMDE/L", true, ":79:/HMDE/Z"},
    {":79:/HSEQ/", ":79:/HSEQ/00000001", true, ":79:/HSEQ/1"},
    {":79:/HRSC/", ":79:/HRSC/0010", false, ":79:/HRSC/0000"},
    {":79:/UFTQ/", ":79:/UFTQ/0000001", true, ":79:/UFTQ/0000000"},
    {":79:/IUSE/", ":79:/IUSE/BARCGB22XXX", true, ":79:/IUSE/12345678"},
    {":79:/UOPR/", ":79:/UOPR/OP-01_#A", true, ":79:/UOPR/   "}
  ]

  @valid_ztlr [
    {":79:/HSMT/", ":79:/HSMT/ZTLR", ":79:/HSMT/ZTL"},
    {":79:/HVRN/", ":79:/HVRN/001", ":79:/HVRN/01"},
    {":79:/HMDE/", ":79:/HMDE/L", ":79:/HMDE/X"},
    {":79:/HSEQ/", ":79:/HSEQ/00000003", ":79:/HSEQ/003"},
    {":79:/NFTC/", ":79:/NFTC/00000003", ":79:/NFTC/ABC"}
  ]

  describe "Header (ZHDR) exhaustive field validation" do
    test "parses request header (without HRSC) and response header (with 11-char BIC and HRSC)" do
      resp_lines = Enum.map(@valid_zhdr, &elem(&1, 1))
      assert {:ok, %Header{} = h} = Header.parse(tokenize!(resp_lines))
      assert Header.response?(h)
      assert h.sub_message_type == "ZHDR"
      assert h.version == 1
      assert h.mode == "L"
      assert h.item_number == 1
      assert h.response_split_number == 1
      assert h.more_response_files == false
      assert h.sequence_number == 1
      assert h.user_id == "BARCGB22XXX"
      assert h.operator_reference == "OP-01_#A"

      req_lines = Enum.reject(resp_lines, &String.starts_with?(&1, ":79:/HRSC/"))
      assert {:ok, %Header{} = req_h} = Header.parse(tokenize!(req_lines))
      refute Header.response?(req_h)
      assert req_h.response_split_number == nil
      assert req_h.more_response_files == nil
    end

    test "accepts boundary sequence number 9999999 and split 9991" do
      lines =
        @valid_zhdr
        |> Enum.map(&elem(&1, 1))
        |> Enum.map(fn
          ":79:/HRSC/" <> _ -> ":79:/HRSC/9991"
          ":79:/UFTQ/" <> _ -> ":79:/UFTQ/9999999"
          other -> other
        end)

      assert {:ok,
              %Header{
                response_split_number: 999,
                more_response_files: true,
                sequence_number: 9_999_999
              }} =
               Header.parse(tokenize!(lines))
    end

    test "validates every single ZHDR field for missing, empty, invalid, and duplicate" do
      base = Enum.map(@valid_zhdr, &elem(&1, 1))

      for {{label, line, required?, bad_line}, idx} <- Enum.with_index(@valid_zhdr), idx > 0 do
        if required? do
          omitted = List.delete_at(base, idx)

          assert {:error, %Error{reason: :missing_mandatory_field, field: ^label}} =
                   Header.parse(tokenize!(omitted))
        end

        empty = List.replace_at(base, idx, label)

        assert {:error, %Error{reason: :empty_field_value, field: ^label}} =
                 Header.parse(tokenize!(empty))

        invalid = List.replace_at(base, idx, bad_line)

        assert {:error, %Error{reason: :invalid_field_value, field: ^label}} =
                 Header.parse(tokenize!(invalid))

        dup = List.insert_at(base, idx + 1, line)

        assert {:error, %Error{reason: :duplicate_field, field: ^label}} =
                 Header.parse(tokenize!(dup))
      end

      assert {:error, %Error{reason: :invalid_header}} = Header.parse([])

      assert {:error, %Error{reason: :invalid_header}} =
               Header.parse(tokenize!([":79:/HSMT/OFTP"]))

      assert {:error, %Error{reason: :unexpected_field, field: ":79:/NFTC/"}} =
               Header.parse(tokenize!(base ++ [":79:/NFTC/00000001"]))
    end
  end

  describe "Trailer (ZTLR) exhaustive field validation" do
    test "validates every single ZTLR field for missing, empty, invalid, duplicate, and extra" do
      base = Enum.map(@valid_ztlr, &elem(&1, 1))

      assert {:ok, %Trailer{version: 1, mode: "L", item_number: 3, item_count: 3}} =
               Trailer.parse(tokenize!(base))

      for {{label, line, bad_line}, idx} <- Enum.with_index(@valid_ztlr), idx > 0 do
        assert {:error, %Error{reason: :missing_mandatory_field, field: ^label}} =
                 Trailer.parse(tokenize!(List.delete_at(base, idx)))

        assert {:error, %Error{reason: :empty_field_value, field: ^label}} =
                 Trailer.parse(tokenize!(List.replace_at(base, idx, label)))

        assert {:error, %Error{reason: :invalid_field_value, field: ^label}} =
                 Trailer.parse(tokenize!(List.replace_at(base, idx, bad_line)))

        assert {:error, %Error{reason: :duplicate_field, field: ^label}} =
                 Trailer.parse(tokenize!(List.insert_at(base, idx + 1, line)))
      end

      assert {:error, %Error{reason: :invalid_trailer}} = Trailer.parse([])

      assert {:error, %Error{reason: :invalid_trailer}} =
               Trailer.parse(tokenize!([":79:/HSMT/ZHDR"]))

      assert {:error, %Error{reason: :unexpected_field, field: ":79:/UOPR/"}} =
               Trailer.parse(tokenize!(base ++ [":79:/UOPR/OP001"]))
    end
  end

  describe "CrestHeader exhaustive validation" do
    test "validates empty input, missing mandatory fields, unpaired HDPI, and trailing body fields" do
      assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/HSMT/"}} =
               CrestHeader.parse([])

      assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/HVRN/"}} =
               CrestHeader.parse(tokenize!([":79:/HSMT/OFTQ"]))

      assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/HMDE/"}} =
               CrestHeader.parse(
                 tokenize!([":79:/HSMT/OFTQ", ":79:/HVRN/001", ":79:/HSEQ/00000002"])
               )

      assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/HSEQ/"}} =
               CrestHeader.parse(tokenize!([":79:/HSMT/OFTQ", ":79:/HVRN/001", ":79:/HMDE/L"]))

      # HDPI without HFPI
      only_hdpi =
        tokenize!([
          ":79:/HSMT/OFTP",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000002",
          ":79:/HRSQ/00000000",
          ":79:/HDPI/PRT01"
        ])

      assert {:error, %Error{reason: :missing_mandatory_field, field: ":79:/HFPI/"}} =
               CrestHeader.parse(only_hdpi)

      # Regulator case: distinct HFPI and HDPI (Section 3.3.3 & Annex A2.694)
      regulator =
        tokenize!([
          ":79:/HSMT/OFTP",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000002",
          ":79:/HRSQ/00000000",
          ":79:/HFPI/REG99",
          ":79:/HDPI/PRT01",
          ":79:/UFTQ/0000001"
        ])

      assert {:ok, %CrestHeader{function_participant_id: "REG99", data_participant_id: "PRT01"},
              [%Field{codeword: "UFTQ"}]} = CrestHeader.parse(regulator)
    end
  end

  describe "FtDexParser top-level edge cases and full all-response file" do
    test "rejects ZHDR starting at item_number != 1, response file missing HRSQ, mid-file ZTLR, and bad options" do
      bad_start =
        crlf([
          ":79:/HSMT/ZHDR",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000002",
          ":79:/UFTQ/0000001",
          ":79:/IUSE/UKUSER01",
          ":79:/UOPR/OP001",
          ":79:/HSMT/OFTQ",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000003",
          ":79:/HSMT/ZTLR",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000004",
          ":79:/NFTC/00000004"
        ])

      assert {:error, %Error{reason: :invalid_item_sequence, item_number: 2}} =
               FtDexParser.parse(bad_start)

      resp_missing_hrsq =
        crlf([
          ":79:/HSMT/ZHDR",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000001",
          ":79:/HRSC/0010",
          ":79:/UFTQ/0000001",
          ":79:/IUSE/UKUSER01",
          ":79:/UOPR/OP001",
          ":79:/HSMT/ATXP",
          ":79:/HVRN/018",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000002",
          ":79:/HSMT/ZTLR",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000003",
          ":79:/NFTC/00000003"
        ])

      assert {:error, %Error{reason: :missing_item_response_number, item_number: 2}} =
               FtDexParser.parse(resp_missing_hrsq)

      mid_ztlr =
        crlf([
          ":79:/HSMT/ZHDR",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000001",
          ":79:/UFTQ/0000001",
          ":79:/IUSE/UKUSER01",
          ":79:/UOPR/OP001",
          ":79:/HSMT/ZTLR",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000002",
          ":79:/NFTC/00000002",
          ":79:/HSMT/ZTLR",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000003",
          ":79:/NFTC/00000003"
        ])

      assert {:error, %Error{reason: :unexpected_control_message}} = FtDexParser.parse(mid_ztlr)

      assert_raise ArgumentError, fn ->
        FtDexParser.parse("", line_endings: :cr_only)
      end

      assert_raise ArgumentError, fn ->
        FtDexParser.parse("", unknown_messages: :ignore)
      end

      assert {:error, %Error{reason: :expected_sub_message_type, field: ":20:"}} =
               FtDexParser.parse(":20:REF\r\n")
    end

    test "parse!/2 succeeds on a file containing every supported response message type" do
      raw =
        crlf([
          ":79:/HSMT/ZHDR",
          ":79:/HVRN/001",
          ":79:/HMDE/R",
          ":79:/HSEQ/00000001",
          ":79:/HRSC/0010",
          ":79:/UFTQ/0000042",
          ":79:/IUSE/UKUSER01",
          ":79:/UOPR/OP001",
          # 2: OFTP
          ":79:/HSMT/OFTP",
          ":79:/HVRN/001",
          ":79:/HMDE/R",
          ":79:/HSEQ/00000002",
          ":79:/HRSQ/00000000",
          ":79:/UFTQ/0000042",
          ":79:/SINP/20250917120000000000",
          ":79:/NFTS/9",
          ":79:/NFTI/0",
          ":79:/NFTU/1",
          # 3: OFNP
          ":79:/HSMT/OFNP",
          ":79:/HVRN/001",
          ":79:/HMDE/R",
          ":79:/HSEQ/00000003",
          ":79:/HRSQ/00000000",
          ":79:/UFTQ/0000041",
          ":79:/SPRC/20250917115900000000",
          ":79:/NEVT/100",
          # 4: OAKP
          ":79:/HSMT/OAKP",
          ":79:/HVRN/001",
          ":79:/HMDE/R",
          ":79:/HSEQ/00000004",
          ":79:/HRSQ/00000002",
          ":79:/UFTQ/0000042",
          ":79:/HSEQ/00000002",
          ":79:/SPRC/20250917120001000000",
          # 5: ONKP
          ":79:/HSMT/ONKP",
          ":79:/HVRN/001",
          ":79:/HMDE/R",
          ":79:/HSEQ/00000005",
          ":79:/HRSQ/00000003",
          ":79:/UFTQ/0000042",
          ":79:/HSEQ/00000003",
          ":79:/SPRC/20250917120002000000",
          ":79:/NEVT/404",
          ":79:/HSMT/LRRA",
          ":79:/HVRN/001",
          # 6: LCRP
          ":79:/HSMT/LCRP",
          ":79:/HVRN/001",
          ":79:/HMDE/R",
          ":79:/HSEQ/00000006",
          ":79:/HRSQ/00000004",
          ":79:/HFPI/REG01",
          ":79:/HDPI/REG01",
          ":35B:ISIN GB0010020041",
          ":79:/SCIR/20250917120000000000",
          ":79:/NRUR/2",
          # 7: LSRP
          ":79:/HSMT/LSRP",
          ":79:/HVRN/001",
          ":79:/HMDE/R",
          ":79:/HSEQ/00000007",
          ":79:/HRSQ/00000004",
          ":79:/HFPI/REG01",
          ":79:/HDPI/REG01",
          ":79:/ITXN/STR001",
          ":79:/NRUR/1",
          # 8: LPPP v1
          ":79:/HSMT/LPPP",
          ":79:/HVRN/001",
          ":79:/HMDE/R",
          ":79:/HSEQ/00000008",
          ":79:/HRSQ/00000004",
          ":79:/HFPI/REG01",
          ":79:/HDPI/REG01",
          ":79:/ITXN/PPP001",
          ":35B:ISIN GB0010020041",
          ":79:/NRRD/1",
          ":79:/SRUR/20250917090000000000",
          ":79:/ICPS/PRT02",
          ":79:/UCRA/ACC2",
          ":79:/IDPS/PRT01",
          ":79:/UDRA/ACC1",
          ":35A:100,",
          ":79:/STAK/20250917090100000000",
          ":79:/CRRS/T",
          ":79:/SVAL/20250917090000000000",
          ":79:/CTXT/DEL",
          # 9: LPPP v2
          ":79:/HSMT/LPPP",
          ":79:/HVRN/002",
          ":79:/HMDE/R",
          ":79:/HSEQ/00000009",
          ":79:/HRSQ/00000004",
          ":79:/HFPI/REG01",
          ":79:/HDPI/REG01",
          ":79:/ITXN/PPP002",
          ":35B:ISIN GB0010020041",
          ":79:/NRRD/1",
          ":79:/SRUR/20250917090000000000",
          ":79:/ICPS/PRT02",
          ":79:/UCRA/",
          ":79:/IDPS/PRT01",
          ":79:/UDRA/",
          ":35A:200,5",
          ":20:TXREF2",
          ":79:/STAK/20250917090100000000",
          ":79:/CRRS/R",
          ":79:/SVAL/20250917090000000000",
          ":79:/CTXT/DEL",
          ":79:/VG1U/150,5",
          ":79:/VG2U/50,",
          # 10: LSDP
          ":79:/HSMT/LSDP",
          ":79:/HVRN/001",
          ":79:/HMDE/R",
          ":79:/HSEQ/00000010",
          ":79:/HRSQ/00000004",
          ":79:/HFPI/REG01",
          ":79:/HDPI/REG01",
          ":79:/ITXN/DEP001",
          ":35B:ISIN GB0010020041",
          ":79:/NRRD/1",
          ":79:/SRUR/20250917090000000000",
          ":79:/ICPS/PRT02",
          ":79:/UCRA/ACC2",
          ":35A:50,",
          ":79:/UDES/DES1",
          ":20:DEPREF1",
          ":79:/STAK/20250917090100000000",
          ":79:/CRRS/T",
          ":79:/CCLN/C",
          ":79:/FDMT/Y",
          ":18A:0",
          ":18A:0",
          ":79:/CIVT/I",
          ":79:/MINV/Jane Doe",
          ":79:/ALN1/1 Main St",
          ":18A:1",
          # 11: LSWP
          ":79:/HSMT/LSWP",
          ":79:/HVRN/001",
          ":79:/HMDE/R",
          ":79:/HSEQ/00000011",
          ":79:/HRSQ/00000004",
          ":79:/HFPI/REG01",
          ":79:/HDPI/REG01",
          ":79:/ITXN/WDL001",
          ":35B:ISIN GB0010020041",
          ":79:/NRRD/1",
          ":79:/SRUR/20250917090000000000",
          ":79:/IDPS/PRT01",
          ":79:/UDRA/ACC1",
          ":35A:25,",
          ":79:/UDES/DES2",
          ":79:/STAK/20250917090100000000",
          ":79:/CRRS/T",
          ":79:/SVAL/20250917090000000000",
          ":79:/CCLN/Y",
          ":18A:0",
          ":79:/CIVT/C",
          ":79:/MINV/Corp Ltd",
          ":79:/ALN1/2 High St",
          ":18A:1",
          # 12: LRAP
          ":79:/HSMT/LRAP",
          ":79:/HVRN/001",
          ":79:/HMDE/R",
          ":79:/HSEQ/00000012",
          ":79:/HRSQ/00000004",
          ":79:/HFPI/REG01",
          ":79:/HDPI/REG01",
          ":79:/ITXN/RAP001",
          ":35B:ISIN GB0010020041",
          ":79:/NRRD/1",
          ":79:/SRUR/20250917090000000000",
          ":35A:75,",
          ":79:/STAK/20250917090100000000",
          ":79:/CRRS/C",
          ":79:/SVAL/20250917090000000000",
          ":79:/CTXT/REG",
          # 13: LSTP
          ":79:/HSMT/LSTP",
          ":79:/HVRN/001",
          ":79:/HMDE/R",
          ":79:/HSEQ/00000013",
          ":79:/HRSQ/00000004",
          ":79:/HFPI/REG01",
          ":79:/HDPI/REG01",
          ":79:/ITXN/STR001",
          ":35B:ISIN GB0010020041",
          ":79:/NRRD/1",
          ":79:/SRUR/20250917090000000000",
          ":79:/ICPS/PRT02",
          ":35A:300,",
          ":79:/STAK/20250917090100000000",
          ":79:/CRRS/T",
          ":79:/CTXT/STR",
          # 14: ZTLR
          ":79:/HSMT/ZTLR",
          ":79:/HVRN/001",
          ":79:/HMDE/R",
          ":79:/HSEQ/00000014",
          ":79:/NFTC/00000014"
        ])

      file = FtDexParser.parse!(raw, unknown_messages: :error)

      assert %File{
               messages: [
                 %OFTP{},
                 %OFNP{},
                 %OAKP{},
                 %ONKP{},
                 %LCRP{},
                 %LSRP{},
                 %LPPP{header: %{version: 1}},
                 %LPPP{header: %{version: 2}},
                 %LSDP{},
                 %LSWP{},
                 %LRAP{},
                 %LSTP{}
               ],
               trailer: %Trailer{item_count: 14}
             } = file
    end
  end
end
