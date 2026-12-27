# Changelog

## 1.0.0

- The first version.
- Read TAR archives: ustar and older headers, pax path, link, size and time records, GNU long names.
- Read ZIP archives: stored and DEFLATE entries, with every header checked before anything is unpacked.
- Read ZIP64, which `zip` and others use for small archives when they write to a pipe.
- Write both, with the same bytes for the same input.
- Check entry names against the rules of POSIX and Windows, and against the names before them.
- Check that the target of a link stays in the folder, also through hard links to symbolic links.
- Limit entries, the size of one and the total by what is really there.
- Remember in `Archive.Paths` what a program that unpacks has made, whatever names somebody chose.
