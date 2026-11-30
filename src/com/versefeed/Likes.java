package com.versefeed;

import android.content.SharedPreferences;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * The verses you've liked. Kept by book, chapter and verse (not by position in a translation), so
 * the list survives switching between translations, along with when each one was saved.
 */
final class Likes {

    /** Largest file the import reads, and most verses a list may hold (every verse there is). */
    static final int MAX_FILE_BYTES = 8 << 20;
    private static final int MAX_VERSES = 31_200;
    private static final String PREF = "likes";

    private final SharedPreferences prefs;
    private final HashMap<Integer, Long> saved = new HashMap<>(); // verse id -> time saved (ms)

    Likes(SharedPreferences prefs) {
        this.prefs = prefs;
        for (String part : prefs.getString(PREF, "").split(";")) {
            int at = part.indexOf('=');
            if (at <= 0) continue;
            try {
                saved.put(Integer.parseInt(part.substring(0, at)), Long.parseLong(part.substring(at + 1)));
            } catch (NumberFormatException ignored) {
                // a damaged entry: skip it, keep the rest
            }
        }
    }

    static int id(int book, int chapter, int verse) {
        return book << 16 | chapter << 8 | verse;
    }

    static int idOf(Bible b, int i) {
        return id(b.book[i], b.chapter[i], b.verse[i]);
    }

    boolean has(Bible b, int i) {
        return saved.containsKey(idOf(b, i));
    }

    int count() {
        return saved.size();
    }

    /** When this verse was saved, or 0. */
    long time(int id) {
        Long t = saved.get(id);
        return t == null ? 0 : t;
    }

    void add(int id, long time) {
        if (saved.containsKey(id)) return;
        saved.put(id, time);
        store();
    }

    void remove(int id) {
        if (saved.remove(id) != null) store();
    }

    /** Verse ids, most recently saved first. */
    List<Integer> newestFirst() {
        ArrayList<Integer> ids = new ArrayList<>(saved.keySet());
        ids.sort((x, y) -> {
            int c = Long.compare(saved.get(y), saved.get(x));
            return c != 0 ? c : Integer.compare(x, y);
        });
        return ids;
    }

    /** Index of a saved verse in this translation, or -1 where the translation leaves it out. */
    static int indexIn(Bible b, int id) {
        return b.indexOf(id >> 16, id >> 8 & 0xFF, id & 0xFF);
    }

    static String ref(int id) {
        int book = id >> 16;
        return (book == 18 ? "Psalm" : Bible.NAMES[book]) + " " + (id >> 8 & 0xFF) + ":" + (id & 0xFF);
    }

    private void store() {
        StringBuilder s = new StringBuilder(saved.size() * 22);
        for (Map.Entry<Integer, Long> e : saved.entrySet()) {
            if (s.length() > 0) s.append(';');
            s.append(e.getKey()).append('=').append(e.getValue());
        }
        prefs.edit().putString(PREF, s.toString()).apply();
    }

    // ------------------------------------------------------------------ export and import

    /** The list as a file, newest first. The same format on Android, iPhone and the web. */
    String export() {
        try {
            JSONArray verses = new JSONArray();
            for (int id : newestFirst()) {
                JSONObject v = new JSONObject();
                v.put("ref", ref(id));
                v.put("book", (id >> 16) + 1);
                v.put("chapter", id >> 8 & 0xFF);
                v.put("verse", id & 0xFF);
                v.put("saved", time(id));
                verses.put(v);
            }
            JSONObject o = new JSONObject();
            o.put("app", "Verse Feed");
            o.put("type", "saved-verses");
            o.put("version", 1);
            o.put("verses", verses);
            return o.toString(2);
        } catch (JSONException e) {
            throw new IllegalStateException(e); // only numbers and plain strings go in
        }
    }

    /** Highest verse number a chapter has in either translation (they differ only in Romans 14 and 16). */
    private static int lastVerse(Bible b, int book, int ch) {
        int last = b.lastVerseNumber(book, ch);
        if (book == 44) return Math.max(last, ch == 14 ? 26 : ch == 16 ? 27 : 0);
        return last;
    }

    /**
     * Adds the verses in an exported file to the list; nothing already saved is lost or changed.
     * Returns {added, already saved}, or null if this isn't a saved-verses file.
     */
    int[] importFrom(String json, Bible b, long now) {
        JSONArray verses;
        try {
            JSONObject o = new JSONObject(json);
            if (!"saved-verses".equals(o.optString("type"))) return null;
            verses = o.getJSONArray("verses");
        } catch (JSONException e) {
            return null;
        }
        int added = 0, had = 0;
        for (int i = 0; i < verses.length() && saved.size() < MAX_VERSES; i++) {
            JSONObject v = verses.optJSONObject(i);
            if (v == null) continue;
            int book = v.optInt("book", 0) - 1, ch = v.optInt("chapter", 0), vs = v.optInt("verse", 0);
            if (book < 0 || book >= Bible.NAMES.length || ch < 1 || ch > b.chapterCount(book) || vs < 1
                    || vs > lastVerse(b, book, ch)) continue;
            int id = id(book, ch, vs);
            if (saved.containsKey(id)) {
                had++;
                continue;
            }
            long t = v.optLong("saved", 0);
            saved.put(id, t > 0 && t <= now ? t : now);
            added++;
        }
        if (added > 0) store();
        return new int[]{added, had};
    }
}
