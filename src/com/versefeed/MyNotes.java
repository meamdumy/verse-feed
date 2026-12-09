package com.versefeed;

import android.content.SharedPreferences;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.util.ArrayList;
import java.util.Iterator;
import java.util.List;

/**
 * What you've written about verses, keyed by the same verse ids as likes (book, chapter and verse), so
 * a note stays with its verse in every translation. Stored as JSON: {"id": {"t": text, "at": millis}}.
 */
final class MyNotes {
    private static final String KEY = "my_notes";
    private static final int MAX_NOTE = 20_000; // characters kept from an imported note
    private final SharedPreferences prefs;
    private JSONObject notes;

    /** A note: its verse, when it was written, and what it says. */
    static final class Note {
        final int id;
        final long at;
        final String text;

        Note(int id, long at, String text) {
            this.id = id;
            this.at = at;
            this.text = text;
        }
    }

    MyNotes(SharedPreferences prefs) {
        this.prefs = prefs;
        try {
            notes = new JSONObject(prefs.getString(KEY, "{}"));
        } catch (JSONException e) {
            notes = new JSONObject(); // damaged: start over
        }
    }

    String get(int id) {
        JSONObject n = notes.optJSONObject(String.valueOf(id));
        return n == null ? "" : n.optString("t", "");
    }

    boolean has(int id) {
        return !get(id).trim().isEmpty();
    }

    /** Saves a note (an empty one removes it). Whether anything changed. */
    boolean set(int id, String text) {
        String t = text.replaceAll("\\s+$", "").replaceFirst("^\\s*\n", "");
        if (t.equals(get(id))) return false;
        try {
            if (t.trim().isEmpty()) notes.remove(String.valueOf(id));
            else notes.put(String.valueOf(id), new JSONObject().put("t", t).put("at", System.currentTimeMillis()));
        } catch (JSONException e) {
            return false;
        }
        store();
        return true;
    }

    private void store() {
        prefs.edit().putString(KEY, notes.toString()).apply();
    }

    int count() {
        return all().size();
    }

    /** Every note, the newest first. */
    List<Note> all() {
        List<Note> out = new ArrayList<>();
        for (Iterator<String> it = notes.keys(); it.hasNext(); ) {
            String k = it.next();
            JSONObject n = notes.optJSONObject(k);
            if (n == null || n.optString("t", "").trim().isEmpty()) continue;
            try {
                out.add(new Note(Integer.parseInt(k), n.optLong("at", 0), n.optString("t", "")));
            } catch (NumberFormatException ignored) {
                // not a verse id: skip it
            }
        }
        out.sort((a, b) -> a.at != b.at ? Long.compare(b.at, a.at) : Integer.compare(a.id, b.id));
        return out;
    }

    /** Your notes as a file, newest first. The same format on Android, iPhone and the web. */
    String export() {
        try {
            JSONArray list = new JSONArray();
            for (Note n : all()) {
                JSONObject v = new JSONObject();
                v.put("ref", Likes.ref(n.id));
                v.put("book", (n.id >> 16) + 1);
                v.put("chapter", n.id >> 8 & 0xFF);
                v.put("verse", n.id & 0xFF);
                v.put("text", n.text);
                v.put("written", n.at);
                list.put(v);
            }
            JSONObject o = new JSONObject();
            o.put("app", "Verse Feed");
            o.put("type", "notes");
            o.put("version", 1);
            o.put("notes", list);
            return o.toString(2);
        } catch (JSONException e) {
            throw new IllegalStateException(e); // only numbers and plain strings go in
        }
    }

    /**
     * Adds the notes in an exported file; a note you already have on a verse is kept as it is.
     * Returns {added, kept}, or null if this isn't a notes file.
     */
    int[] importFrom(String json, Bible b, long now) {
        JSONArray list;
        try {
            JSONObject o = new JSONObject(json);
            if (!"notes".equals(o.optString("type"))) return null;
            list = o.getJSONArray("notes");
        } catch (JSONException e) {
            return null;
        }
        int added = 0, kept = 0;
        for (int i = 0; i < list.length(); i++) {
            JSONObject v = list.optJSONObject(i);
            if (v == null) continue;
            String text = v.optString("text", "").replaceAll("\\s+$", "");
            if (text.trim().isEmpty()) continue;
            int book = v.optInt("book", 0) - 1, ch = v.optInt("chapter", 0), vs = v.optInt("verse", 0);
            if (book < 0 || book >= Bible.NAMES.length || ch < 1 || ch > b.chapterCount(book) || vs < 1
                    || vs > Likes.lastVerse(b, book, ch)) continue;
            int id = Likes.id(book, ch, vs);
            if (has(id)) {
                kept++;
                continue;
            }
            long t = v.optLong("written", 0);
            try {
                notes.put(String.valueOf(id), new JSONObject()
                        .put("t", text.length() > MAX_NOTE ? text.substring(0, MAX_NOTE) : text)
                        .put("at", t > 0 && t <= now ? t : now));
            } catch (JSONException e) {
                continue;
            }
            added++;
        }
        if (added > 0) store();
        return new int[]{added, kept};
    }
}
