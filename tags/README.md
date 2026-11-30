# Verse tags

`verse-tags.csv` gives every verse at least 3 tags: its messages, its speakers, and Old or New
Testament. It covers the whole Berean Standard Bible, plus the 15 verses only the World English
Bible has. Both translations use the same tags. The apps read `assets/tags.txt`, a small copy of it.

How the tags were made (`source/`, run with `node tags/source/export.cjs`):

- Speakers: every quotation in the text is found and matched to who says it (`speak.cjs`,
  `resolve.cjs`), with corrections by hand (`ov*.txt`). A verse without a quotation is tagged with its
  narrator or the book's traditional author.
- Messages: a hand-written outline of all 1,189 chapters (`out*.txt`), adjusted verse by verse to the
  words of the verse (`build.cjs`), with corrections by hand (`manual.txt`).
- Pairs: topics the outline treats as one, like wisdom and folly, are two separate tags. A verse gets
  the half its words point to, and both when that isn't clear (`split.cjs`).
