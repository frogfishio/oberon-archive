# Archive for Oberon

Archive inspects a conservative ZIP32 subset in caller-owned memory and verifies an entry before copying its bytes. It performs no filesystem operations.

## Getting started

```sh
curl -fsSL https://get.gritpack.org/install/gritpack | sh
export PATH="$HOME/.frogfish/gritpack/bin:$PATH"
gritpack install oberon
oberon new demo
cd demo
gritpack add @oberon/archive '=0.1.0'
gritpack add @oberon/stdlib '=1.0.0'
```

Put this in `src/main.ob`:

```oberon
(* SPDX-FileCopyrightText: Copyright (C) Alexander R. Croft *)
(* SPDX-License-Identifier: MIT *)
MODULE Main;
IMPORT A := Archive, IO, C := IO.Console;
PROCEDURE main(): INTEGER;
VAR zip: ARRAY 22 OF BYTE; count: INTEGER;
BEGIN
  zip[0] := 80; zip[1] := 75; zip[2] := 5; zip[3] := 6;
  ASSERT(A.Inspect(zip, 22, 10, 1024, 4096, count) = A.Ok);
  ASSERT(count = 0); ASSERT(C.PrintLine("empty archive") = IO.Ok)
RETURN 0 END main;
END Main.
```

`oberon run` prints:

```text
empty archive
```

## Reference

`Inspect(src, used, maxEntries, maxEntryBytes, maxTotal, count)` validates all archive metadata, size limits and path collisions. On success it writes the entry count; on failure count is unchanged. `PathWith(src, used, index, maxEntries, dst, length)` revalidates metadata with the caller-selected entry count and copies the indexed path only when it fits. `Path(src, used, index, dst, length)` is the compatibility form with a 1024-entry budget. `Read(src, used, index, maxEntries, maxEntryBytes, maxTotal, scratch, dst, written)` revalidates metadata, decodes into scratch, checks the exact decoded size, compressed extent and CRC-32, and copies to dst only on success. On failure dst and written are unchanged; scratch may change. `Path` and `PathWith` do not impose per-entry or cumulative uncompressed-size budgets; they still validate all metadata, extents and paths. `Inspect`, `Path`, and `PathWith` do not verify payload CRCs; use `Read` for verified data.

All arrays are caller-owned. Source, scratch and destination must be disjoint, and source must remain unchanged during each call. Each call revalidates the source, so earlier inspection does not establish trust in later mutated input. Indexes are zero-based. The input span is the first `used` bytes. `Ok`, `InvalidInput`, `Corrupt`, `Unsupported`, `UnsafePath`, `TooLarge`, `NoSpace` and `Missing` distinguish outcomes.

The supported subset contains one disk, regular files with stored or raw DEFLATE data, ordered contiguous local records followed by matching central records and a comment-free end record. ZIP64, descriptors, encryption, extras, comments, directories, nonregular files, prefixes and gaps are refused. Creator systems must be DOS or Unix. Names use ASCII letters, digits, slash, period, hyphen and underscore; they must be relative, with no empty segments, trailing periods or Windows reserved device basenames. Duplicate names and file/descendant collisions are compared without ASCII case and rejected. Case is retained by `Path`.

## Limits and cost

`Inspect`, `Read`, and `PathWith` enforce the caller-selected entry count; legacy `Path` retains a 1024-entry budget. ZIP32 names use a 16-bit byte length and must fit the archive and the caller's destination. `Inspect` and `Read` also enforce caller-selected single-entry and total declared output caps. `Read` requires scratch and destination buffers each large enough for the entry; it checks actual output against the declaration. Metadata validation compares paths pairwise, taking quadratic work in entry count and time proportional to the bytes compared; choose the entry budget to fit the caller's workload and threat model. Reads also cost time proportional to compressed and output bytes. The decoder uses a fixed DEFLATE history. The benchmark inspects and reads a three-byte stored file, checking the result each time; one work unit performs 1,000 inspect-and-read cycles. Performance is not yet measured.

## Running the tests

```sh
git clone https://github.com/frogfishio/oberon-archive
cd oberon-archive
gritpack sync
oberon run --member tests
```

Success exits zero. No extraction or filesystem containment guarantee is provided.

## Learn more

See the [ZIP specification](https://pkware.cachefly.net/webdocs/casestudies/APPNOTE.TXT) and [oberonlang.org](https://oberonlang.org).

## Licence

[MIT](LICENSE). Copyright (c) 2026 Alexander R. Croft. Published by Frogfish LLC.
