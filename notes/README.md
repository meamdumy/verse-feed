# Notes

`assets/notes.txt` holds the notes that open under a verse when you tap its info button. It is made
by `make-notes.mjs` from three sources:

| Source | What | License |
| --- | --- | --- |
| [Tyndale Open Study Notes](https://tyndaleopenresources.com) (`tyndale_open-studynotes.zip`, `StudyNotes.xml`) | 16,920 study notes, verse by verse | © 2022 Tyndale House Publishers, [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) |
| [World English Bible](https://ebible.org/find/details.php?id=engwebp) (`engwebp_usfm.zip`) | 1,231 footnotes | Public domain |
| [Berean Standard Bible](https://ebible.org/find/details.php?id=engbsb) (`engbsb_usfm.zip`) | 4,846 footnotes | Public domain |

To make it again, download those three, unzip them, and run:

```
node notes/make-notes.mjs "<folder>/Tyndale Open Study Notes/StudyNotes.xml" <WEB usfm folder> <BSB usfm folder>
```

## The Tyndale notes are adapted

Adapted from Tyndale Open Study Notes. The original work by Tyndale House Publishers is available for
free at http://www.tyndaleopenresources.com.

The notes in `assets/notes.txt` (the lines starting with `T`) are under the same license, CC BY-SA 4.0.
These changes were made:

- The study-note markup is turned into four tags (`<p>`, `<b>`, `<i>`, `<a>`), and references into
  links to verses.
- The verse number at the start of each note is left out (the app shows the verse), and notes that
  were run together with bullets are split into paragraphs.
- Pointers to Tyndale's theme notes, profiles and book introductions, which aren't included, are left
  out (168 of them, such as "see “Blessing” Theme Note").
- Notes on a psalm's title go with its first verse; small capitals are written as capitals (LORD).

The app credits them at the end of their part of each verse's notes: "Adapted from Tyndale Open Study Notes, © 2022 Tyndale House Publishers, CC BY-SA 4.0."

## How the app picks notes

Each verse shows the current translation's footnotes on it, then Tyndale's notes on it. A verse
without a Tyndale note of its own shows the note on the shortest passage it belongs to, headed by that
passage (John 11:35 shows the note on 11:1–57). About 97% of verses have something; the rest say
"No notes on this verse".
