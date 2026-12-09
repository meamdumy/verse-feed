package com.versefeed;

import android.content.SharedPreferences;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;

/**
 * How often you've seen each topic, day by day, for the recap's most viewed topics: a verse on screen
 * counts once for each of its topics. Stored as "day:tag.count,tag.count;…", as on the web and iPhone
 * (the topics are the same in both translations).
 */
final class TopicViews {
    private static final String KEY = "topic_views";
    private final SharedPreferences prefs;
    private final TreeMap<Integer, HashMap<Integer, Integer>> days = new TreeMap<>();
    private boolean dirty;

    TopicViews(SharedPreferences prefs) {
        this.prefs = prefs;
        for (String p : prefs.getString(KEY, "").split(";")) {
            int c = p.indexOf(':');
            if (c <= 0) continue;
            try {
                HashMap<Integer, Integer> d = new HashMap<>();
                for (String q : p.substring(c + 1).split(",")) {
                    int dot = q.indexOf('.');
                    if (dot > 0) d.put(Integer.parseInt(q.substring(0, dot)), Integer.parseInt(q.substring(dot + 1)));
                }
                days.put(Integer.parseInt(p.substring(0, c)), d);
            } catch (NumberFormatException ignored) {
                // a damaged day: skip it
            }
        }
    }

    /** Verse i came on screen. Kept in memory until flush(). */
    void saw(Bible b, int i) {
        Tags t = b.tags;
        HashMap<Integer, Integer> d = days.get(Progress.today());
        if (d == null) days.put(Progress.today(), d = new HashMap<>());
        for (int k = 0; k < Tags.PER_VERSE; k++) {
            int tag = t.get(i, k);
            if (tag < 0) break;
            if (tag < t.messages) d.merge(tag, 1, Integer::sum);
        }
        dirty = true;
    }

    void flush() {
        if (!dirty) return;
        dirty = false;
        StringBuilder s = new StringBuilder();
        for (Map.Entry<Integer, HashMap<Integer, Integer>> e : days.entrySet()) {
            if (s.length() > 0) s.append(';');
            s.append(e.getKey()).append(':');
            boolean first = true;
            for (Map.Entry<Integer, Integer> t : e.getValue().entrySet()) {
                if (!first) s.append(',');
                first = false;
                s.append(t.getKey()).append('.').append(t.getValue());
            }
        }
        prefs.edit().putString(KEY, s.toString()).apply();
    }

    /** {tag, views} from that day on, the most first. */
    List<int[]> since(int from) {
        HashMap<Integer, Integer> c = new HashMap<>();
        for (HashMap<Integer, Integer> d : days.tailMap(from, true).values()) {
            for (Map.Entry<Integer, Integer> t : d.entrySet()) c.merge(t.getKey(), t.getValue(), Integer::sum);
        }
        List<int[]> out = new ArrayList<>();
        for (Map.Entry<Integer, Integer> e : c.entrySet()) out.add(new int[]{e.getKey(), e.getValue()});
        out.sort((a, b) -> a[1] != b[1] ? Integer.compare(b[1], a[1]) : Integer.compare(a[0], b[0]));
        return out;
    }
}
