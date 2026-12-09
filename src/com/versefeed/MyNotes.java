package com.versefeed;

import android.content.SharedPreferences;

import org.json.JSONException;
import org.json.JSONObject;

/**
 * What you've written about verses, keyed by the same verse ids as likes (book, chapter and verse), so
 * a note stays with its verse in every translation. Stored as JSON: {"id": {"t": text, "at": millis}}.
 */
final class MyNotes {
    private static final String KEY = "my_notes";
    private final SharedPreferences prefs;
    private JSONObject notes;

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
        prefs.edit().putString(KEY, notes.toString()).apply();
        return true;
    }
}
