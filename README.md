# ChapterCheck

A small Ruby command-line tool that checks timestamped audio or video chapter lists before you publish them. It catches malformed timestamps, empty titles, duplicates, out-of-order chapters, and entries beyond a supplied media duration.

## Quick start

Requires Ruby 3.4 or newer. Save chapters in a text file, one per line:

```text
00:00:00 Intro
00:02:15 First topic
00:06:40 Questions
```

Check and normalize them:

```bash
ruby exe/chaptercheck --duration 00:10:00 chapters.txt
```

Valid chapters are printed in a consistent `HH:MM:SS Title` format. Pass `-` instead of a filename to read from standard input.

## Limits

The tool validates timestamps and order; it does not inspect audio or video files, enforce a platform's publishing rules, or edit media. Blank lines and lines beginning with `#` are ignored.

## Tests

Ruby's standard Minitest library is used; no project dependencies need to be installed:

```bash
ruby -Ilib test/test_chapter_check.rb
```

## Future work

- Read chapter lists from a common media metadata format

