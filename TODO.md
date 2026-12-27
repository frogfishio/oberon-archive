# Archive · what remains

- [ ] Extract to disk. It needs a host interface that creates files relative to an open folder without
      following links. `Path` works on text only and `IO.Directories.Inspect` is a snapshot, so neither can
      promise that a write stays inside while another program changes the folder. Then test a link that
      replaces a folder during extraction, publish each file only after its checks, and report which
      entries were written. Never suggest that a whole archive can be undone.
- [ ] Read a TAR from a stream in fixed memory, for archives larger than memory.
- [ ] Skip the content of entries that a caller only wants to list.
- [ ] Write links. Decide first how a reader is protected from them.
- [ ] Write ZIP64, for archives over 4 GiB or 65535 entries. Reading it works.
