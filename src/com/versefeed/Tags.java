package com.versefeed;

import java.io.BufferedReader;
import java.io.IOException;
import java.util.ArrayList;
import java.util.Arrays;

/**
 * What each verse is about: its messages, its speakers, and Old or New Testament.
 * Read from assets/tags.txt, which is made from tags/verse-tags.csv. The tags belong to the verse,
 * so both translations share them.
 */
final class Tags {

    /** Room for the most tags a verse can have (messages, speakers and one testament). */
    static final int PER_VERSE = 9;

    /** Tag names: the messages, then the speakers, then the two testaments. */
    final String[] names;
    final int messages;
    final int oldTestament, newTestament;
    /** Verse i's tags are of[i * PER_VERSE] onwards; -1 fills the places left over. */
    private final short[] of;
    private final byte[] books;
    /** How many verses of this translation carry each tag. */
    final int[] verses;

    /** Which verse a (book, chapter, verse) is, in the translation the tags are read for. */
    interface Index {
        int count();

        int chapterStart(int book, int chapter);

        int chapterEnd(int book, int chapter);

        int verse(int i);

        int book(int i);
    }

    Tags(BufferedReader in, Index bible, int oldTestamentBooks) throws IOException {
        of = new short[bible.count() * PER_VERSE];
        books = new byte[bible.count()];
        Arrays.fill(of, (short) -1);
        ArrayList<String> all = new ArrayList<>();
        int m = 0;
        int book = -1;
        String code = "";
        String line;
        while ((line = in.readLine()) != null) {
            if (line.isEmpty() || line.charAt(0) == '#') continue;
            if (line.startsWith("M ")) {
                all.addAll(Arrays.asList(line.substring(2).split("\\|")));
                m = all.size();
                continue;
            }
            if (line.startsWith("S ")) {
                all.addAll(Arrays.asList(line.substring(2).split("\\|")));
                continue;
            }
            String[] part = line.split(" ");
            if (!part[0].equals(code)) {
                code = part[0];
                book++;
            }
            int chapter = Integer.parseInt(part[1]);
            int end = bible.chapterEnd(book, chapter);
            for (int i = bible.chapterStart(book, chapter); i < end; i++) {
                int p = bible.verse(i) + 1;
                if (p < part.length) read(part[p], m, i * PER_VERSE);
            }
        }
        messages = m;
        oldTestament = all.size();
        newTestament = oldTestament + 1;
        all.add("Old Testament");
        all.add("New Testament");
        names = all.toArray(new String[0]);
        verses = new int[names.length];
        for (int i = 0, n = bible.count(); i < n; i++) {
            books[i] = (byte) bible.book(i);
            int at = i * PER_VERSE;
            while (of[at] >= 0) at++;
            of[at] = (short) (bible.book(i) < oldTestamentBooks ? oldTestament : newTestament);
            for (int k = i * PER_VERSE; k <= at; k++) verses[of[k]]++;
        }
    }

    /** "3.12/0" = messages 3 and 12, speaker 0. */
    private void read(String s, int firstSpeaker, int at) {
        int n = -1, add = 0;
        for (int k = 0; k <= s.length(); k++) {
            char c = k < s.length() ? s.charAt(k) : '.';
            if (c >= '0' && c <= '9') {
                n = (n < 0 ? 0 : n * 10) + c - '0';
                continue;
            }
            if (n >= 0) of[at++] = (short) (n + add);
            n = -1;
            if (c == '/') add = firstSpeaker;
        }
    }

    int book(int verse) {
        return books[verse];
    }

    /** The k-th tag of a verse (k from 0 to PER_VERSE - 1), or -1 when it has fewer. */
    int get(int verse, int k) {
        return of[verse * PER_VERSE + k];
    }

    private int[][] lists;

    /** The verses that have a tag, in Bible order (gathered the first time a topic is asked for). */
    synchronized int[] versesWith(int tag) {
        if (lists == null) {
            lists = new int[names.length][];
            int[] at = new int[names.length];
            for (int t = 0; t < names.length; t++) lists[t] = new int[verses[t]];
            for (int i = 0, n = books.length; i < n; i++) {
                for (int k = i * PER_VERSE, e = k + PER_VERSE; k < e && of[k] >= 0; k++) {
                    int t = of[k];
                    if (at[t] < lists[t].length) lists[t][at[t]++] = i;
                }
            }
        }
        return lists[tag];
    }
}
