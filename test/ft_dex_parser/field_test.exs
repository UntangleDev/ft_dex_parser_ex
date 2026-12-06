defmodule FtDexParser.FieldTest do
  use ExUnit.Case, async: true

  alias FtDexParser.{Error, Field}

  test "tokenizes regular tags, alpha-suffixed tags, and tag 79 codewords" do
    raw =
      Enum.join(
        [
          ":79:/HSMT/LPPP",
          ":35B:ISIN GB0010020041",
          ":20:REF-001",
          ":79:/UCRA/",
          ":79:/VG1U/100,50",
          ""
        ],
        "\r\n"
      )

    assert {:ok,
            [
              %Field{tag: "79", codeword: "HSMT", value: "LPPP", line: 1},
              %Field{tag: "35B", codeword: nil, value: "ISIN GB0010020041", line: 2},
              %Field{tag: "20", codeword: nil, value: "REF-001", line: 3},
              %Field{tag: "79", codeword: "UCRA", value: "", line: 4},
              %Field{tag: "79", codeword: "VG1U", value: "100,50", line: 5}
            ]} = Field.tokenize(raw)
  end

  test "enforces strict CRLF and trailing CRLF by default" do
    assert {:error, %Error{reason: :invalid_line_ending, line: 1}} =
             Field.tokenize(":79:/HSMT/ZHDR\n")

    assert {:error, %Error{reason: :invalid_line_ending, line: 2}} =
             Field.tokenize(":79:/HSMT/ZHDR\r\n:79:/HVRN/001\n")

    assert {:error, %Error{reason: :missing_trailing_crlf, line: 2}} =
             Field.tokenize(":79:/HSMT/ZHDR\r\n:79:/HVRN/001")

    assert {:error, %Error{reason: :invalid_line_ending, line: 1}} =
             Field.tokenize(":79:/HSMT/ZH\rDR\r\n")
  end

  test "accepts LF line endings and optional trailing newline with line_endings: :any" do
    raw = ":79:/HSMT/ZHDR\n:79:/HVRN/001"

    assert {:ok,
            [
              %Field{tag: "79", codeword: "HSMT", value: "ZHDR", line: 1},
              %Field{tag: "79", codeword: "HVRN", value: "001", line: 2}
            ]} = Field.tokenize(raw, line_endings: :any)

    assert {:error, %Error{reason: :invalid_line_ending, line: 1}} =
             Field.tokenize(":79:/HSMT/ZH\rDR\n", line_endings: :any)
  end

  test "rejects empty input, empty lines, malformed tags, and bad tag 79 codewords" do
    assert {:error, %Error{reason: :empty_input}} = Field.tokenize("")
    assert {:error, %Error{reason: :empty_input}} = Field.tokenize("\n", line_endings: :any)

    assert {:error, %Error{reason: :empty_line, line: 2}} =
             Field.tokenize(":79:/HSMT/ZHDR\r\n\r\n:79:/HVRN/001\r\n")

    assert {:error, %Error{reason: :invalid_field_syntax, line: 1}} =
             Field.tokenize(":79/CMCI/M\r\n")

    assert {:error, %Error{reason: :invalid_field_syntax, line: 1}} =
             Field.tokenize(":35b:ISIN GB0010020041\r\n")

    assert {:error, %Error{reason: :invalid_codeword, line: 1, field: ":79:"}} =
             Field.tokenize(":79:/ZBAD/VALUE\r\n")

    assert {:error, %Error{reason: :invalid_codeword, line: 1, field: ":79:"}} =
             Field.tokenize(":79:/hsmt/ZHDR\r\n")

    assert {:error, %Error{reason: :invalid_codeword, line: 1, field: ":79:"}} =
             Field.tokenize(":79:NOCODE\r\n")
  end

  test "split_sub_messages keeps ONKP body :79:/HSMT/ inside the ONKP group" do
    raw =
      Enum.join(
        [
          ":79:/HSMT/ONKP",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000002",
          ":79:/HRSQ/00000002",
          ":79:/UFTQ/0003457",
          ":79:/HSEQ/00000002",
          ":79:/SPRC/20250917120000000000",
          ":79:/NEVT/1042",
          ":79:/HSMT/ADVN",
          ":79:/HVRN/008",
          ":79:/HSMT/ZTLR",
          ":79:/HVRN/001",
          ":79:/HMDE/L",
          ":79:/HSEQ/00000003",
          ":79:/NFTC/00000003",
          ""
        ],
        "\r\n"
      )

    {:ok, fields} = Field.tokenize(raw)
    assert {:ok, [onkp, ztlr]} = Field.split_sub_messages(fields)
    assert length(onkp) == 11
    assert hd(onkp).value == "ONKP"
    assert hd(ztlr).value == "ZTLR"
    assert length(ztlr) == 5
  end

  test "validates all 14 Annex A codeword group prefixes and rejects the other 12 letters" do
    valid_groups = ~c"ACDEFHIMNRSTUV"

    for letter <- ?A..?Z do
      line = <<":79:/", letter, "ABC/VAL\r\n">>

      if letter in valid_groups do
        assert {:ok, [%Field{tag: "79", codeword: <<^letter, "ABC">>, value: "VAL"}]} =
                 Field.tokenize(line)
      else
        assert {:error, %Error{reason: :invalid_codeword, field: ":79:"}} = Field.tokenize(line)
      end
    end
  end

  test "handles format_key/1, empty split_sub_messages/1, and mixed line endings in :any mode" do
    assert Field.format_key(%Field{tag: "35B", codeword: nil, value: "X", line: 1}) == ":35B:"

    assert Field.format_key(%Field{tag: "79", codeword: "HSMT", value: "X", line: 1}) ==
             ":79:/HSMT/"

    assert {:error, %Error{reason: :empty_input}} = Field.split_sub_messages([])

    assert {:error, %Error{reason: :empty_line, line: 1}} = Field.tokenize("\r\n")
    assert {:error, %Error{reason: :empty_input}} = Field.tokenize("\r\n", line_endings: :any)

    mixed = ":79:/HSMT/OFTQ\r\n:79:/HVRN/001\n:79:/HMDE/L\r\n"
    assert {:ok, [_, _, _]} = Field.tokenize(mixed, line_endings: :any)

    assert {:error, %Error{reason: :empty_line, line: 2}} =
             Field.tokenize(":79:/HSMT/OFTQ\n\n:79:/HVRN/001\n", line_endings: :any)
  end
end
