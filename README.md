# @oberon/archive

Reads and writes TAR and ZIP archives held in memory. Archives from strangers are the normal case:
every read has limits, every entry name is checked, and nothing is written to disk.

```oberon
MODULE Main;
(* Pack two files into a .tar.gz, then read it back as if a stranger had sent it. *)
IMPORT Archive, Tar := Archive.Tar, Compress, Gzip := Compress.Gzip, Text, IO, Out := IO.Console;

CONST Limit = 10000000;   (* the most bytes we accept, however small the file is *)

PROCEDURE Say(line: STRING);
BEGIN ASSERT(Out.PrintLine(line) = IO.Ok)
END Say;

PROCEDURE Pack(VAR file: BYTES): BOOLEAN;
VAR w: Tar.Writer; status: INTEGER;
BEGIN
  status := Tar.Add(w, "notes/today.txt", Text.Encode("low tide at six"));
  IF status = Archive.Ok THEN status := Tar.Add(w, "notes/later.txt", Text.Encode("buy rope")) END;
  IF status = Archive.Ok THEN file := Gzip.Compress(Tar.Finish(w)) ELSE Say(Archive.Describe(status)) END
RETURN status = Archive.Ok
END Pack;

PROCEDURE List(tar: BYTES): BOOLEAN;
VAR r: Tar.Reader; entry: Archive.Entry; status: INTEGER;
BEGIN
  status := Tar.Open(r, tar);
  IF status = Archive.Ok THEN status := Tar.Next(r, entry) END;
  WHILE status = Archive.Ok DO
    IF entry.kind = Archive.File THEN
      Say(entry.name + ", " + Text.FromInt(LEN(entry.content)) + " bytes")
    END;
    status := Tar.Next(r, entry)
  END;
  (* A name like ../escape is Unsafe, so the loop stops before using it. Only Done means that all is well. *)
  IF status # Archive.Done THEN Say(Archive.Describe(status)) END
RETURN status = Archive.Done
END List;

PROCEDURE main(): INTEGER;
VAR file, tar: BYTES; ok: BOOLEAN; status: INTEGER;
BEGIN
  ok := Pack(file);
  IF ok THEN
    status := Gzip.Decompress(file, Limit, tar);
    IF status = Compress.Ok THEN ok := List(tar) ELSE ok := FALSE; Say(Compress.Describe(status)) END
  END
RETURN ORD(~ok)
END main;
END Main.
```

It prints:

```text
notes/today.txt, 15 bytes
notes/later.txt, 8 bytes
```

A `.gz` file can consist of several members, as when two were joined with `cat`. `Gzip.Decompress` then says
`TrailingData`. `Gzip.DecompressAll` gives the content of all of them.

For a ZIP archive use `Archive.Zip` in place of `Archive.Tar`, without gzip. The calls are the same.
Every value here can be assigned and never needs closing.

## Install

The commands below use a Unix shell. Gritpack shows you the [Oberon](https://oberonlang.org) compiler licence and asks you to accept it.

```sh
curl -fsSL https://get.gritpack.org/install/gritpack | sh
export PATH="$HOME/.frogfish/gritpack/bin:$PATH"
gritpack install oberon
oberon new demo
cd demo
gritpack add @oberon/archive 1.0.0
gritpack add @oberon/compress 1.0.0
gritpack add @oberon/stdlib 1.0.0
```

Then put the program above in `src/main.ob` and run it with `oberon run`.

## Read an archive

| Call | Result |
|---|---|
| `Tar.Open(reader, data)` | Start on a `BYTES` value |
| `Tar.OpenWith(reader, data, limits)` | The same with limits of your own |
| `Tar.Next(reader, entry)` | The next entry |
| `Tar.ErrorAt(reader)` | Offset of what stopped `Open` or `Next`, or -1 |
| `Tar.Find(data, name, entry)` | The one entry with exactly this name |

`Next` returns one of these:

| Status | Meaning |
|---|---|
| `Archive.Ok` | `entry` is complete, and its name and the target of a link are safe |
| `Archive.Unsafe` | `entry` is complete, and `entry.problem` says what is wrong. The next call goes on |
| `Archive.Done` | There are no more entries, and the archive ended properly |
| Any other | The archive is refused. `entry` is unchanged, and later calls return the same |

A loop that runs while the status is `Ok` therefore stops at the first unsafe name. To list
everything, go on while it is `Ok` or `Unsafe`. Entries come one at a time, so a damaged archive can
fail after good entries. If you need all or nothing, wait for `Done` before you act.

| Field of `Archive.Entry` | Meaning |
|---|---|
| `name` | As the archive has it. Never changed |
| `kind` | `File`, `Folder`, `SymLink`, `HardLink`, or `Special` for a device or pipe. What `zip` reads from a pipe is a `File` |
| `content` | The bytes of a file, checked. `LEN(entry.content)` is its size. Empty for other kinds |
| `modified` | Seconds since 1970. See the notes on time below |
| `executable` | Whether the owner may run it. No other permission is reported |
| `target` | Where a link points. Never followed. See "Links" below |
| `problem` | `Ok`, or why the name or the target of a link is unsafe |
| `rawName` | The bytes of the name, for one that is not valid text |

`Zip.Open` compares the directory with every local header, and checks that no two entries share
bytes, before anything is unpacked. `Zip.Next` then unpacks one entry and checks its size and CRC-32.
TAR has a checksum for its headers and **none for content**, so damage there cannot be noticed.

`Zip.Find` unpacks only the entry it returns, but checks all headers first, as `Zip.Open` does. A ZIP with one
encrypted entry is therefore refused as a whole. `Tar.Find` reads the whole archive. After `Ok` and `Unsafe`,
`entry` is set. After everything else it is what it was: `Missing`, `Several` when more than one entry has
exactly this name, or a failure.

## Names

`Archive.CheckName(name)` looks at one name and nothing else. The readers also compare each name with
those before it. A name is safe when it is safe under the rules of POSIX and of Windows together.

| Problem | Example |
|---|---|
| `EmptyName` | `""`, or a file called `a/` |
| `AbsolutePath` | `/etc/x`, `\x`, `C:\x`, `C:x`, `\\host\share` |
| `ParentPath` | `../x`, `a/../../b`, `a/..\x`, and `.. /x`, which Windows reads as `../x` |
| `BadCharacter` | A NUL or another control character |
| `BadEncoding` | Bytes that are not UTF-8, in the name or a link's target, or a ZIP name in an unstated character set |
| `NameTooLong` | More than 1024 bytes, or 255 between two slashes |
| `Duplicate` | `Read.me` after `read.me` or `./read.me` |
| `Conflict` | `a/b` when `a` is a file or a link |
| `NotPortable` | `a\b`, `x:y`, `a?`, `nul.txt`, `a.`: ordinary on POSIX, not allowed on Windows |

A name with several problems reports one of them, and `NotPortable` only when there is nothing worse. A
program that runs on POSIX only can therefore accept `NotPortable`: such a name was still compared with
the others.

`./a`, `a//b` and a leading `./` entry are safe. Folders may differ in letter case when only files in
them are listed: `A/x` and `a/y` are both safe, and share a folder on macOS and Windows.

Only ASCII letters are compared without case. `É.txt` and `é.txt` are two names here, and so are `é` as one
character and as `e` with an accent behind it. On macOS and Windows such a pair can be one file, and that
shows only when you unpack there, see [below](#there-is-no-extract). When you pack, avoid such pairs.

A safe name can still look like another one. The character U+202E turns the reading direction round: `a`, U+202E and `txt.exe` are
shown as `aexe.txt`. Before you show a name from a stranger, replace such characters, U+200E, U+200F, U+202A to U+202E and U+2066 to
U+2069, for example by `?`.

## Links

An archive can hold a link `data` to `/etc`, or to `../..`. A program that extracts it and then writes `data/x` has left the folder.
The readers report such a link as `Unsafe` with the problem `OutsideTarget`. A target is safe if it is not a full path, goes up no
further than the link lies deep, and has no `..` behind another name. So `../x` is safe for the link `a/l`, and `b/../x` is not:
`b` can be a link itself.

A hard link gives one more name to an earlier entry. Its target counts from the folder that you extract to, and has to be the name
of a file or link that came before it in the archive. If that is a symbolic link, the new name is one too, and it leads somewhere
else when it lies in another folder: with `a/b/s` to `../..`, which is safe, a hard link `t` to `a/b/s` would lead out. So the way is
judged again from the place of the hard link, also through several of them. A hard link to anything else is `OutsideTarget`, because
nobody can say where it leads. The `tar` and `cpio` of macOS write none.

This looks at the archive only. It cannot know which links are in your folder already, and it is true only if you leave out the
entries that are `Unsafe`.

**If you create links, that is not enough where the system takes two spellings for one name.** Take a link `a/b/é` to `../..` and then a
link `a/b/É/s` to `../../..`. Both are safe by their text. But on a Mac the second goes through the first, lies in the top folder, and
leads out. So create each file, folder and link so that it must not be there yet, and stop as soon as the system has a name that your
program did not make. Also, nobody else may write into the folder meanwhile: whoever can replace one of its folders by a link decides
where the next files go.

## There is no Extract

This version does not write to disk, on purpose. A safe name is not enough: a link that is already in
the folder, or that another program puts there meanwhile, can lead a write elsewhere. The standard
library cannot yet create a file relative to an open folder without following links, so this library
could not keep the promise that an `Extract` would make.

You can still save a file you have checked. Put it in a new folder that only your program uses, under a
name you choose. This is the program [examples/save](examples/save/src/Main.ob):

```oberon
MODULE Main;
(* Take one file out of a ZIP archive and save it in a folder of our own. *)
IMPORT Archive, Zip := Archive.Zip, Text, IO, Files := IO.Files, Folders := IO.Directories;

(* Save the entry `name` of the archive as folder/saved. The folder is new, so no link and no file
   of someone else can be in it, and the file name is ours, not the archive's. *)
PROCEDURE Save(archive: BYTES; name, folder, saved: STRING): BOOLEAN;
VAR entry: Archive.Entry; report: Files.Report; why: INTEGER; ok: BOOLEAN;
BEGIN
  ok := (Zip.Find(archive, name, entry) = Archive.Ok) & (entry.kind = Archive.File);
  ok := ok & (Folders.Create(folder, why) = IO.Ok);
  ok := ok & (Files.Replace(folder + "/" + saved, entry.content, report) = IO.Ok)
RETURN ok
END Save;

PROCEDURE main(): INTEGER;
VAR w: Zip.Writer; text: STRING; report: Files.Report;
BEGIN
  ASSERT(Zip.Add(w, "docs/tide.txt", Text.Encode("low tide at six")) = Archive.Ok);
  ASSERT(Save(Zip.Finish(w), "docs/tide.txt", "new-folder", "tide.txt"));
  ASSERT(Files.ReadText("new-folder/tide.txt", 1000, text, report) = IO.Ok);
  ASSERT(text = "low tide at six");
  ASSERT(~Save(Zip.Finish(w), "docs/other.txt", "another", "tide.txt"))
RETURN 0 END main;
END Main.
```

To unpack a whole archive under its own names, follow [examples/unpack](examples/unpack/src/Main.ob). It is a small program,
`unpack ARCHIVE FOLDER`:

- It starts with a new folder, takes only entries that `Next` returned with `Ok`, and creates no links: it names each and leaves it out.
  At an unsafe entry it stops and names it. Nothing beside the new folder is touched.
- It makes each file and folder so that it must not be there yet: `Files.Create` and `Folders.Create` fail if the name is taken.
- If a name is taken although the program did not make that very name, the system takes two spellings for one name. It stops and names
  both, even if you would allow files to be replaced. It finds the other spelling by asking the system. So `É.txt` never replaces
  `é.txt` in silence.
- It remembers what it made in a set of `Archive.Paths`: `Has`, `Add`, and `Next` to go through them in order. No choice of names in an archive
  can make that slow, which a table of your own may not give you.
- Use it in a place where only you can write.

## Write an archive

| Call | Result |
|---|---|
| `Tar.Add(w, name, content)` | Add a file |
| `Tar.AddFolder(w, name)` | Add a folder. Only an empty one needs this |
| `Tar.AddEntry(w, entry)` | Add a file or folder with its own `modified` and `executable`. Set `entry.kind` too: a new `Entry` has none, which is `Unsupported` |
| `Tar.Finish(w)` | The archive as `BYTES`. It cannot fail, and `w` can take more entries |

A new `Tar.Writer` or `Zip.Writer` is an empty archive and needs no opening. The names must be safe and
new, or the call returns the problem from the table above. A failed call changes nothing, and the name stays
free. Links and devices are `Unsupported`.

**The same input gives the same bytes.** Entries carry the time `w.modified`, which is 0 until you set
it, no owner, and permissions 644 or 755. ZIP compresses a file when that makes it smaller. The bytes can
change with the version of `@oberon/compress`. TAR writes a pax record for a name that ustar cannot hold.

## Statuses

`Archive.Describe(status)` says in words what they mean, for every status and problem of this library. For a status of
`Compress` use `Compress.Describe`: the two libraries use the same numbers for different things.

| Status | Meaning |
|---|---|
| `InvalidRange` | A negative limit; content in a folder; a time before 1970, after 2107 in ZIP or after 2242 in TAR |
| `InvalidState` | The reader was never opened |
| `TooLarge` | Over a limit, or too large for the format when writing |
| `Truncated` | The archive ends too early |
| `Corrupt` | Damaged, contradictory, or not in this format |
| `Unsupported` | See below |
| `TrailingData` | Other data follows the end |
| `Missing` | `Find` did not find the name |
| `Several` | `Find` found more than one entry with exactly this name |

## Limits

Start from `Archive.Defaults(limits)`, change what you need and call `OpenWith`.

| Limit | Default | Counts |
|---|---|---|
| `entries` | 65535 | Entries in the archive |
| `entryBytes` | 64 MiB | Content of one entry, and of one TAR extension header |
| `totalBytes` | 256 MiB | Content of all entries read |

The limits count the bytes that come out, not the size that the archive claims. A ZIP entry that claims more
than the limit is `TooLarge` without being unpacked. One that unpacks to more than it claims is stopped at the
claimed size and is `Corrupt`.

The defaults bound memory more than time. In an optimized build on one busy Apple computer, a ZIP of
326 KB that unpacks to more than 256 MiB took about 6 seconds of processor time until it was refused, and
names outside ASCII cost about 10 milliseconds for each kilobyte. 2,000 entries with ASCII names of 900
bytes took 2 seconds. [LIMITS.md](LIMITS.md) has the reasons for the numbers. For uploads from strangers, set limits near what you expect.

## Formats

- TAR: ustar and older headers, the pax records `path`, `linkpath`, `size` and `mtime`, and GNU long
  names. Other pax records are ignored. An archive must end with two zero blocks, as POSIX says. Some
  programs leave them out, and their archives are `Truncated` here.
- ZIP: stored and DEFLATE entries, with sizes before or after the data, and archive comments. Zero bytes
  after the end are accepted, because bsdtar writes them to a pipe.
- ZIP64 is read, because programs that write to a pipe use it for small archives too. A 64-bit number must
  agree with the 32-bit one beside it, or the archive is `Corrupt`. ZIP64 is never written: a ZIP that
  would need it is `TooLarge`.
- Time: TAR times are UTC. ZIP has local time without a zone, in steps of two seconds. It is read as if
  it were UTC, unless the entry also has the UTC field that zip and bsdtar write. An impossible date gives
  0. ZIP cannot hold a time before 1980: a time from 1970 to 1979 is written as 1 January 1980.
- ZIP names: without the UTF-8 flag the standard says code page 437. zip, bsdtar and ditto on macOS write
  UTF-8 without the flag, so that is accepted from archives marked as made on Unix or macOS. In other
  archives a name outside ASCII without the flag is `BadEncoding`.

**Unsupported**: encryption, several volumes, ZIP methods other than stored and DEFLATE, sparse
files, global pax records that would change entries, TAR links and folders that declare content, and TAR
entry types this library does not know. In ZIP, one such entry refuses the whole archive.

Bytes between ZIP entries that no header mentions are ignored. Some ZIP files have a program in front, so that
they unpack themselves. Such a file is read if the offsets written in it count from the start of the whole
file, and is `Corrupt` if they count from the start of the ZIP.

## Running the tests

```sh
git clone https://github.com/frogfishio/oberon-archive.git
cd oberon-archive
gritpack sync
oberon run --member tests
oberon run --member tests/oracle
oberon run --member tests/tar
oberon run --member tests/zip
```

Exit status 0 means that every test passed. A failure names the line that failed.

`oberon run --member tests/oracle -- seeded 7 1000` compares on 1,000 rounds of archives from another seed. Two scripts need macOS and
take a built program and an empty folder:

```sh
oberon build --member tests/oracle -o oracle.bin
oberon build --member examples/unpack -o unpack.bin
mkdir files unpacked
sh tests/oracle/archivers.sh ./oracle.bin files
sh tests/oracle/unpack.sh ./unpack.bin unpacked
```

`archivers.sh` runs bsdtar, unzip, zip and ditto. `unpack.sh` tries the example with archives of zip, among them links, unsafe names, two
spellings of one name, and 8,000 folders.

## Checking

Checked on macOS arm64 and Linux x86-64 with Oberon 1.2.0, and on Linux with 1.3.1, with and without optimization, and with no live records
left at exit. The two scripts ran on macOS only.

`tests/oracle` holds 60 archives recorded from GNU tar, bsdtar, zip and ditto, with what must be read in them, and two archives this
library must write byte for byte. For 48 of them GNU tar and zip packed folders that the test makes from a seed, so the seed says what
must be read; `record.sh` shows how. A second reader and writer, written from POSIX, the GNU tar manual and APPNOTE, share nothing with
the library and must agree with every one of them. `tests/tar` and `tests/zip` hold damaged and hostile archives built field by field.

The same test compares the library with the second reader on seeded archives in every form that the formats allow and the library reads,
and on damaged ones: what the library accepts, the second reader must read the same. The TAR archives that the library writes must be
those of the second writer, byte for byte. In `archivers.sh` bsdtar and unzip unpack what the library writes, and the library reads what
bsdtar, zip and ditto pack again.

MIT licensed. Depends on `@oberon/compress`, `@oberon/hash` and `@oberon/stdlib`.
