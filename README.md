# FtDexParser

Elixir parser for the Euroclear UK & International (CREST) File Transfer Data Exchange (FT DEX) messaging format (**Version 29.0**).

Currently implements:

- Field tokenizer for `:tag:value` and `:79:/codeword/value` CRLF-delimited wire format (Chapter 3.4), including `ONKP` embedded `:79:/HSMT/` handling
- Repeating-block template engine with `:18A:` block count verification (Chapter 4.3.1)
- File envelope parsing and validation: `ZHDR` (`FtDexParser.Header`) and `ZTLR` (`FtDexParser.Trailer`)
- Common CREST Header (`FtDexParser.CrestHeader`)
- **Template `CT0018` — Register Update Requests** (Chapter 21.2):
  - `LRRA` (v001) — RUR Action Response
  - `LRRQ` (v001, v002) — RUR Request
  - `LSDP` (v001) — RUR Stock Deposit Response (with certificate, shape, and investor repeating blocks)
  - `LSWP` (v001) — RUR Stock Withdrawal Response (with shape and investor repeating blocks)
  - `LPPP` (v001, v002) — RUR Participant to Participant Response
  - `LCRP` (v001) — Optimisation Control Record Response
  - `LRAP` (v001) — RUR Receiving Agent Response
  - `LSTP` (v001) — RUR Strip and Reconstitution Response
  - `LSRP` (v001) — Strips Control Record Response
- **Template `CT0015` — Status Requests / File-Ack Messages** (Chapter 26.2):
  - `OFTQ` (v001) — File Transfer Request
  - `OFTP` (v001) — File Transfer Ack Response
  - `OFNP` (v001) — File Transfer Nak Response
  - `OFIQ` (v001) — File Transfer Item Request
  - `OAKP` (v001) — File Transfer Item Ack Response
  - `ONKP` (v001) — File Transfer Item Nak Response
- Exact `Decimal` values for quantities, unit breakdowns, certificate shapes, and `%FtDexParser.Money{}` amounts (preserving wire scale)
- Fallback `%FtDexParser.RawSubMessage{}` preservation for other message types

## Usage

```elixir
# Parse a complete FT DEX file (ZHDR ... messages ... ZTLR)
{:ok, file} = FtDexParser.parse_file("path/to/response.dat")

# Or from a binary
{:ok, file} = FtDexParser.parse(raw_binary)

# Stream a large FT DEX file lazily in constant memory (default 64 KiB chunks)
"path/to/large_eod.dat"
|> FtDexParser.stream_file()
|> Stream.each(fn
  {:ok, %FtDexParser.Header{} = header} -> IO.inspect(header)
  {:ok, %FtDexParser.Messages.LPPP{} = lppp} -> IO.inspect(lppp)
  {:ok, %FtDexParser.Trailer{} = trailer} -> IO.inspect(trailer)
  {:ok, _other} -> :ok
  {:error, %FtDexParser.Error{} = err} -> raise err
end)
|> Stream.run()

# Or stream from any enumerable of binary chunks (arbitrary chunk boundaries)
stream = FtDexParser.parse_stream(chunks)

# Parse a standalone sub-message (with LF line endings allowed)
{:ok, %FtDexParser.Messages.LPPP{} = lppp} =
  FtDexParser.parse_sub_message(snippet, line_endings: :any)

# Reject unrecognized sub-message types instead of returning RawSubMessage
{:error, %FtDexParser.Error{reason: :unsupported_message_type}} =
  FtDexParser.parse(raw_binary, unknown_messages: :error)
```

## Options

- `line_endings: :crlf | :any` — defaults to `:crlf` (strict per Section 3.4.1.3). Pass `:any` to accept `\n` line endings and an optional trailing newline.
- `unknown_messages: :raw | :error` — defaults to `:raw`, returning `%FtDexParser.RawSubMessage{}` for unimplemented message types.

## Running Tests & Fuzzing

```sh
mix test

# Run deeper property-based / mutation fuzzing
FUZZ_RUNS=5000 mix test --only fuzz

# Run Benchee throughput & memory benchmarks
mix run bench/parse_bench.exs
```

## License

Copyright 2026 Billy Grant. Licensed under the [Apache License, Version 2.0](LICENSE).
