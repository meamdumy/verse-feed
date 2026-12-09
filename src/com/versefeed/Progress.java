package com.versefeed;

import android.content.SharedPreferences;

import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.HashMap;
import java.util.Map;
import java.util.TreeMap;
import java.util.TreeSet;

/**
 * The streak (the days the app was opened) and the verses you've read.
 *
 * <p>Days are counted on the phone's own calendar, as days since 1 January 1970. Verses are kept by
 * book, chapter and verse number, so both translations share them: each chapter is a row of hex
 * digits, digit k holding verses 4k+1 to 4k+4 with the lowest bit first.
 */
final class Progress {

    private static final String DAYS = "days_opened", READ = "read_verses", LOG = "day_stats";

    private final SharedPreferences prefs;
    private final TreeSet<Integer> days = new TreeSet<>();
    private final HashMap<Integer, byte[]> chapters = new HashMap<>(); // book * 256 + chapter -> digits
    private Bible totalOf; // the translation `total` was counted in
    private int total;
    // What you did each day: {verses read for the first time, seconds in the app, verses read in all
    // by the end of it (-1: none read that day)}.
    private final TreeMap<Integer, int[]> log = new TreeMap<>();
    private long since; // when the app came on screen (ms); forgotten once it's added to the day's time

    Progress(SharedPreferences prefs) {
        this.prefs = prefs;
        for (String p : prefs.getString(DAYS, "").split(",")) {
            try {
                if (!p.isEmpty()) days.add(Integer.parseInt(p));
            } catch (NumberFormatException ignored) {
                // a damaged entry: skip it
            }
        }
        for (String part : prefs.getString(LOG, "").split(";")) {
            String[] x = part.split(":");
            if (x.length < 3 || x.length > 4) continue;
            try {
                log.put(Integer.parseInt(x[0]), new int[]{Integer.parseInt(x[1]), Integer.parseInt(x[2]),
                        x.length == 4 ? Integer.parseInt(x[3]) : -1});
            } catch (NumberFormatException ignored) {
                // skip it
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

    /** The first day the day log counted anything (today if nothing yet). */
    int firstLogDay() {
        return log.isEmpty() ? today() : log.firstKey();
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
        int[] day = at(today());
        day[0]++;
        day[2] = total(bible);
        storeLog();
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
        at(today())[2] = 0; // from today it counts from nothing
        storeLog();
    }

    // ------------------------------------------------------------------ each day

    private int[] at(int day) {
        int[] o = log.get(day);
        if (o == null) log.put(day, o = new int[]{0, 0, -1});
        return o;
    }

    private void storeLog() {
        StringBuilder s = new StringBuilder();
        for (Map.Entry<Integer, int[]> e : log.entrySet()) {
            int[] o = e.getValue();
            if (s.length() > 0) s.append(';');
            s.append(e.getKey()).append(':').append(o[0]).append(':').append(o[1]).append(':').append(o[2]);
        }
        prefs.edit().putString(LOG, s.toString()).apply();
    }

    /** {verses read that day, seconds in the app, verses read in all by the end of it}. */
    int[] day(int day) {
        int[] o = log.get(day);
        int v = o == null ? 0 : o[0], s = o == null ? 0 : o[1], all = o == null ? -1 : o[2];
        if (all < 0) { // nothing read that day: as it was after the last day something was
            all = 0;
            for (Map.Entry<Integer, int[]> e : log.headMap(day, false).descendingMap().entrySet()) {
                if (e.getValue()[2] >= 0) {
                    all = e.getValue()[2];
                    break;
                }
            }
        }
        return new int[]{v, s, all};
    }

    /** The app came on screen. */
    void enter() {
        if (since == 0) since = System.currentTimeMillis();
    }

    /** The app left the screen: the time since it came on is added to each day it covers (split at midnight). */
    void exit() {
        if (since == 0) return;
        long a = since, end = System.currentTimeMillis();
        since = 0;
        ZoneId zone = ZoneId.systemDefault();
        while (a < end) {
            LocalDate d = Instant.ofEpochMilli(a).atZone(zone).toLocalDate();
            long b = Math.min(end, d.plusDays(1).atStartOfDay(zone).toInstant().toEpochMilli());
            at((int) d.toEpochDay())[1] += (int) Math.round((b - a) / 1000.0);
            a = b;
        }
        storeLog();
    }

    /** Counts the time so far (to show it) and carries on. */
    void flush() {
        if (since == 0) return;
        exit();
        since = System.currentTimeMillis();
    }

    /** How long, in words: "Under 1 min", "18 min", "1 hr 5 min". */
    static String duration(int seconds) {
        int min = seconds / 60;
        if (min < 1) return "Under 1 min";
        if (min < 60) return min + " min";
        return min / 60 + " hr" + (min % 60 > 0 ? " " + min % 60 + " min" : "");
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
