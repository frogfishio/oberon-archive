# Archive · safe inspection before extraction

Phase 6 · @oberon/archive is reserved. Depend on @oberon/compress for DEFLATE and stdlib Binary, Bytes, Path and IO. Coordinate a direct @oberon/hash dependency for ZIP CRC verification if not provided by the decoder. Path is lexical and IO.Directories.Inspect is a snapshot. Neither guarantees containment against concurrent filesystem changes.

## Proposed first client

```oberon
IMPORT T := Archive.Tar;
VAR reader: T.Reader; entry: T.Entry; block: ARRAY 512 OF BYTE;
    rc, consumed: INTEGER;
BEGIN
  ASSERT(T.Open(reader, 100, 1048576, 8388608) = T.Ok);
  (* block contains the next 512 bytes from a fixture. *)
  rc := T.Next(reader, block, 0, LEN(block), consumed, entry)
```

```oberon
PROCEDURE Open*(VAR r: Reader; maxEntries, maxEntryBytes, maxTotal: INTEGER): INTEGER;
PROCEDURE Next*(VAR r: Reader; src: ARRAY OF BYTE; start, count: INTEGER;
                VAR consumed: INTEGER; VAR item: Entry): INTEGER;
PROCEDURE Finish*(VAR r: Reader): INTEGER;
```

Use a bounded header accumulator and a copied path with a published byte limit per Entry. Next returns EntryReady, Data, EntryEnd or Done. Data carries an absolute span into the current caller array, valid until reuse. NeedInput preserves the partial header and reports consumed. Expose size, kind, path and checksum outcome. A separate report carries member number and absolute offset on failure. InvalidRange is recoverable without progress. Corrupt, Truncated, UnsafePath, Unsupported and TooLarge stop extraction.

## Delivery and checks

- [ ] Implement read-only ustar listing, regular files and directories. Validate octal fields, header checksums, 512-byte padding, two zero end blocks and cumulative sizes. Split a header at 511 bytes and follow a three-byte payload with another entry. Reject a bad checksum and partial final block.
- [ ] Implement ZIP inspection with explicit seek capability or a bounded caller-provided archive. Check local and central names, offsets, sizes, CRC and nonoverlapping ranges. Support stored and DEFLATE entries. Reject encryption, ZIP64 and unknown descriptors until separately implemented. Enforce actual decompressed totals independent of declared size.
- [ ] Add a pure extraction policy before touching disk. Reject absolute, drive, UNC, NUL, mixed-separator parent traversal, duplicate normalized paths, symlink and hardlink entries, devices and path collisions. Bound depth, names, file count and aggregate bytes. Check ../escape, a/../../b, C:\\x and a/..\\x against both path flavors.
- [ ] Keep Extract unavailable until a checked directory-relative host API supports contained no-follow creation and safe publication. Test a symlink replacement race in an isolated directory. No write may escape the root. Publish a file only after integrity checks, clean up partial staging and report already committed entries separately. Never imply whole-archive rollback.
