# Limits

What a user can set, and what it is for, is in the README under "Limits". This page gives the reason for each number that stands in
the code.

One thing has no number: `CheckName` and the comparison of names judge ASCII letters only. Whether `é.txt` and `É.txt` are one name, or
`é` written as one character and as two, differs from system to system. It shows when you unpack on such a system: create each file and
folder so that it must not be there yet, as [examples/unpack](examples/unpack/src/Main.ob) does.

## defaults
- Value: 65535, 67108864, 268435456
- Why: `Defaults` protects a program that reads archives from strangers. 65,535 is the most entries that a ZIP without ZIP64 can
  have. The other two, 64 MiB for one entry and 256 MiB for all, are chosen: every content is in memory at once with the archive, and
  that much fits on common machines. All three can be raised or lowered in `OpenWith`, up to the largest INTEGER.
- At the limit: `Open` or `Next` gives `TooLarge`.

## length-of-a-name
- Value: 1024, 255
- Why: a name that no system can store is of no use to the person who extracts it. macOS takes paths of 1,024 bytes, and macOS, Linux
  and Windows take 255 between two slashes. It also limits the work for one name.
- At the limit: the entry is `Unsafe` with the problem `NameTooLong`, and the writers refuse the name.

## levels-of-the-index
- Value: 40, 8, 4096
- Why: the names seen so far are kept in runs of 1, 2, 4 and so on, one for each level. 40 levels hold 1,099,511,627,775 names.
  A run keeps the place of each name in eight bytes, the size of an INTEGER, and is written in blocks of 4,096 bytes, because adding
  a few bytes at a time copies the whole run each time.
- At the limit: nothing happens. No memory holds so many names.

## what-a-zip-can-hold
- Value: 65535, 4294967295, 315532800, 4354819199
- Why: a ZIP counts entries in 16 bits and bytes in 32, and its times go from 1980 to 2107 in years of 7 bits. ZIP64 would hold more,
  and this library reads it but does not write it yet.
- At the limit: `Zip.Add` and `Zip.AddEntry` give `TooLarge`. A time after 2107 gives `InvalidRange`, and one from 1970 to 1979 is
  written as 1 January 1980.

## what-a-tar-can-hold
- Value: 8589934591, 100, 155
- Why: ustar has eleven octal digits for a size and for a time, 100 bytes for a name and 155 for the folders in front.
- At the limit: a longer name is written with a pax record. A larger content gives `TooLarge`, a later time `InvalidRange`.

## largest-integer
- Value: 9223372036854775807, 36028797018963967, 922337203685477580
- Why: an INTEGER has 64 bits, and this is the largest. The others are it divided by 256 and by 10: a number in an archive is read a
  byte or a digit at a time, and a larger one would overflow in the next step.
- At the limit: the archive is `Corrupt`.

## fixed-by-the-formats
- Value: 2, 3, 4, 5, 8, 11, 12, 20, 22, 24, 30, 46, 56, 60, 100, 128, 420, 493, 512, 1024, 16877, 33188, 33261, 65535, 2147483648
- Why: POSIX and APPNOTE fix them: the block of a TAR, the sizes of the ZIP headers and their fields, the longest comment of a ZIP, where
  each field lies, and the hours and minutes of a day. 420 and 493 are the permissions 644 and 755, and the numbers from 16877 to 33261
  are these with the kind of entry in front. With any other number no other program could read the archive.
- At the limit: an archive that breaks them is `Corrupt`.

## blocks-for-copying
- Value: 256, 512, 4096, 16384
- Why: bytes are gathered in an array and added to a value of type BYTES or STRING a block at a time, because adding them one by
  one copies the whole value each time.
- At the limit: nothing happens. The block is handed over and the next one begins.
