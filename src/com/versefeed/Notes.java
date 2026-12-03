package com.versefeed;

import android.content.Context;

import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * The notes behind each verse's info button (assets/notes.txt, made by notes/make-notes.mjs): the
 * Tyndale Open Study Notes, and each translation's own footnotes. Loaded the first time a verse's
 * notes are opened; {@link #get} reads the file, so call it off the main thread.
 *
 * <p>One note per line: source (T, W or B), tab, reference ("JOH 3:16" or a passage, "JOH 11:1-57"),
 * tab, text with {@code <p>}, {@code <b>}, {@code <i>} and {@code <a JOH 3:16>} links.
 */
final class Notes {
    /** A translation's footnotes on a verse, and Tyndale's notes on it. */
    static final class Result {
        final List<String> foot, study;

        Result(List<String> foot, List<String> study) {
            this.foot = foot;
            this.study = study;
        }
    }

    private static final class Passage {
        final int from, to;
        final String text;

        Passage(int from, int to, String text) {
            this.from = from;
            this.to = to;
            this.text = text;
        }
    }

    private static Notes instance;

    static synchronized Notes get(Context ctx, Map<String, Integer> codes) throws IOException {
        if (instance == null) instance = new Notes(ctx.getApplicationContext(), codes);
        return instance;
    }

    private final List<HashMap<Integer, List<String>>> study = new ArrayList<>();
    private final List<List<Passage>> passages = new ArrayList<>();
    private final List<List<HashMap<Integer, List<String>>>> foot = new ArrayList<>(); // [translation][book]

    private static int at(int c, int v) {
        return c * 1000 + v;
    }

    private Notes(Context ctx, Map<String, Integer> codes) throws IOException {
        int books = Bible.NAMES.length;
        for (int b = 0; b < books; b++) {
            study.add(new HashMap<>());
            passages.add(new ArrayList<>());
        }
        for (int t = 0; t < 2; t++) {
            List<HashMap<Integer, List<String>>> l = new ArrayList<>();
            for (int b = 0; b < books; b++) l.add(new HashMap<>());
            foot.add(l);
        }
        try (BufferedReader r = new BufferedReader(new InputStreamReader(
                ctx.getAssets().open("notes.txt"), StandardCharsets.UTF_8), 1 << 16)) {
            String line;
            while ((line = r.readLine()) != null) {
                if (line.isEmpty() || line.charAt(0) == '#') continue;
                int t1 = line.indexOf('\t'), t2 = t1 < 0 ? -1 : line.indexOf('\t', t1 + 1);
                if (t1 != 1 || t2 < 0) continue;
                char src = line.charAt(0);
                String ref = line.substring(t1 + 1, t2), text = line.substring(t2 + 1);
                int sp = ref.indexOf(' '), colon = ref.indexOf(':'), dash = ref.indexOf('-');
                if (sp <= 0 || colon < sp || text.isEmpty()) continue;
                Integer b = codes.get(ref.substring(0, sp));
                if (b == null) continue;
                int c, v;
                try {
                    c = Integer.parseInt(ref.substring(sp + 1, colon));
                    v = Integer.parseInt(ref.substring(colon + 1, dash < 0 ? ref.length() : dash));
                } catch (NumberFormatException e) {
                    continue;
                }
                if (src == 'W' || src == 'B') {
                    add(foot.get(src == 'W' ? 0 : 1).get(b), at(c, v), text);
                } else if (src == 'T' && dash < 0) {
                    add(study.get(b), at(c, v), text);
                } else if (src == 'T') {
                    String end = ref.substring(dash + 1);
                    int c2 = c, v2;
                    int colon2 = end.indexOf(':');
                    try {
                        if (colon2 >= 0) {
                            c2 = Integer.parseInt(end.substring(0, colon2));
                            v2 = Integer.parseInt(end.substring(colon2 + 1));
                        } else {
                            v2 = Integer.parseInt(end);
                        }
                    } catch (NumberFormatException e) {
                        continue;
                    }
                    String label = c + ":" + v + "–" + (colon2 >= 0 ? c2 + ":" : "") + v2;
                    passages.get(b).add(new Passage(at(c, v), at(c2, v2), "<b>" + label + "</b> " + text));
                }
            }
        }
    }

    private static void add(HashMap<Integer, List<String>> map, int key, String text) {
        List<String> l = map.get(key);
        if (l == null) map.put(key, l = new ArrayList<>(1));
        l.add(text);
    }

    /**
     * The notes on verse {@code i} of {@code bible}. A verse without a note of its own gets the note
     * on the shortest passage it's in, headed by that passage.
     */
    Result of(Bible bible, int i) {
        int b = bible.book[i], k = at(bible.chapter[i], bible.verse[i]);
        List<String> s = study.get(b).get(k);
        if (s == null) {
            Passage best = null;
            for (Passage p : passages.get(b)) {
                if (p.from <= k && k <= p.to && (best == null || p.to - p.from < best.to - best.from)) best = p;
            }
            s = best == null ? Collections.emptyList() : Collections.singletonList(best.text);
        }
        List<String> f = foot.get(bible.translation).get(b).get(k);
        return new Result(f == null ? Collections.emptyList() : f, s);
    }
}
