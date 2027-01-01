# Limits

The legacy `Path` entry point keeps its established 1024-entry budget to
preserve compatibility and bound pairwise name checks. `PathWith` takes a
caller-selected budget instead. `Inspect` and `Read` also take caller-selected
entry budgets. Larger budgets can increase comparison work quadratically.

## zip-layout
- Value: 22, 30, 46, 65535, 4294967295
- Why: The [ZIP application note](https://pkware.cachefly.net/webdocs/casestudies/APPNOTE.TXT) defines fixed 22-byte end, 30-byte local and 46-byte central record prefixes. ZIP32 uses all-one count and size/offset fields as ZIP64 sentinels; ZIP64 is outside this implementation's supported subset.
- At the limit: Missing fixed bytes or invalid extents return `Corrupt`. ZIP64 sentinels return `Unsupported`; they are not treated as ordinary ZIP32 values. Names must be nonempty; the 16-bit name-length field otherwise permits up to 65535 bytes when the archive and destination contain them.

## device-names
- Value: 3, 4
- Why: Portable extraction requires rejecting Windows reserved basenames, including three-letter CON, PRN, AUX and NUL and four-character COM1 through COM9 and LPT1 through LPT9, even with extensions. The comparisons fold ASCII case.
- At the limit: Those reserved basenames return `UnsafePath`; ordinary names are not limited to these lengths.
