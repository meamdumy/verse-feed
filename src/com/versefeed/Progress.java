package com.versefeed;

import android.content.SharedPreferences;

import java.time.LocalDate;
import java.util.HashMap;
import java.util.Map;
import java.util.TreeSet;

/**
 * The streak (the days the app was opened) and the verses you've read.
 *
 * <p>Days are counted on the phone's own calendar, as days since 1 January 1970. Verses are kept by
 * book, chapter and verse number, so both translations share them: each chapter is a row of hex
 * digits, digit k holding verses 4k+1 to 4k+4 with the lowest bit first.
 */
final class Progress {

    private static final String DAYS = "days_opened", READ = "read_verses";

    private final SharedPreferences prefs;
    private final TreeSet<Integer> days = new TreeSet<>();
    private final HashMap<Integer, byte[]> chapters = new HashMap<>(); // book * 256 + chapter -> digits
    private Bible totalOf; // the translation `total` was counted in
    private int total;

    Progress(SharedPreferences prefs) {
        this.prefs = prefs;
        for (String p : prefs.getString(DAYS, "").split(",")) {
            try {
                if (!p.isEmpty()) days.add(Integer.parseInt(p));
            } catch (NumberFormatException ignored) {
                // a damaged entry: skip it
            }
        }
        for (String part : prefs.getString(READ, "").split(";")) {
            int dot = part.indexOf('.'), eq = part.indexOf('=');
            if (dot <= 0 || eq <= dot + 1 || eq == part.length() - 1) continue;
            try {
                int b = Integer.parseInt(part.substring(0, dot)), c = Integer.parseInt(part.substring(dot + 1, eq));
                String hex = part.substring(eq + 1);
                byte[] d = new byte[hex.length()];
                for (int i = 0; i < d.length; i++) {
                    int v = Character.digit(hex.charAt(i), 16);
                    if (v < 0) throw new NumberFormatException();
                    d[i] = (byte) v;
                }
                chapters.put(b * 256 + c, d);
            } catch (NumberFormatException ignored) {
                // skip it, keep the rest
            }
        }
    }

    static int today() {
        return (int) LocalDate.now().toEpochDay();
    }

    // ------------------------------------------------------------------ the streak

    /** Counts today. True if it wasn't yet. */
    boolean markToday() {
        if (!days.add(today())) return false;
        StringBuilder s = new StringBuilder();
        for (int d : days) {
            if (s.length() > 0) s.append(',');
            s.append(d);
        }
        prefs.edit().putString(DAYS, s.toString()).apply();
        return true;
    }

    boolean opened(int day) {
        return days.contains(day);
    }

    int daysOpened() {
        return days.size();
    }

    int firstDay() {
        return days.isEmpty() ? today() : days.first();
    }

    /** Days in a row up to today (or up to yesterday, until today is counted). */
    int streak() {
        int d = today(), n = 0;
        if (!days.contains(d)) d--;
        while (days.contains(d - n)) n++;
        return n;
    }

    int longest() {
        int best = 0;
        for (int d : days) {
            if (days.contains(d - 1)) continue;
            int n = 1;
            while (days.contains(d + n)) n++;
            best = Math.max(best, n);
        }
        return best;
    }

    // ------------------------------------------------------------------ reading

    private boolean has(int b, int c, int v) {
        byte[] d = chapters.get(b * 256 + c);
        int k = (v - 1) >> 2;
        return d != null && k < d.length && (d[k] >> ((v - 1) & 3) & 1) == 1;
    }

    boolean has(Bible bible, int i) {
        return has(bible.book[i], bible.chapter[i], bible.verse[i]);
    }

    /** Counts verse i as read. */
    void mark(Bible bible, int i) {
        int b = bible.book[i], c = bible.chapter[i], v = bible.verse[i];
        if (has(b, c, v)) return;
        int key = b * 256 + c, k = (v - 1) >> 2;
        byte[] d = chapters.get(key);
        if (d == null || d.length <= k) {
            byte[] longer = new byte[k + 1];
            if (d != null) System.arraycopy(d, 0, longer, 0, d.length);
            chapters.put(key, d = longer);
        }
        d[k] |= (byte) (1 << ((v - 1) & 3));
        if (totalOf == bible) total++;
        store();
    }

    private void store() {
        StringBuilder s = new StringBuilder();
        for (Map.Entry<Integer, byte[]> e : chapters.entrySet()) {
            byte[] d = e.getValue();
            int end = d.length;
            while (end > 0 && d[end - 1] == 0) end--;
            if (end == 0) continue;
            if (s.length() > 0) s.append(';');
            s.append(e.getKey() >> 8).append('.').append(e.getKey() & 255).append('=');
            for (int i = 0; i < end; i++) s.append(Character.forDigit(d[i], 16));
        }
        prefs.edit().putString(READ, s.toString()).apply();
    }

    /** How many verses of this translation you've read. */
    int total(Bible bible) {
        if (totalOf != bible) {
            totalOf = bible;
            total = 0;
            for (int i = 0; i < bible.count; i++) if (has(bible, i)) total++;
        }
        return total;
    }

    /** {read, verses} for each book. */
    int[][] books(Bible bible) {
        int[][] out = new int[Bible.NAMES.length][2];
        for (int i = 0; i < bible.count; i++) {
            int[] o = out[bible.book[i]];
            o[1]++;
            if (has(bible, i)) o[0]++;
        }
        return out;
    }

    void clearReading() {
        chapters.clear();
        total = 0;
        prefs.edit().remove(READ).apply();
    }

    /** A share as a percentage: tenths below 10%, and never rounded up to 100. */
    static String percent(int part, int whole) {
        if (part <= 0 || whole <= 0) return "0%";
        if (part >= whole) return "100%";
        double p = 100.0 * part / whole;
        if (p < 10) {
            double t = Math.max(0.1, Math.floor(p * 10) / 10);
            return (t == Math.floor(t) ? String.valueOf((int) t) : String.valueOf(t)) + "%";
        }
        return Math.min(99, (int) Math.floor(p)) + "%";
    }
}
