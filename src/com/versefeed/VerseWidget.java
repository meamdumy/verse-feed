package com.versefeed;

import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.widget.RemoteViews;

import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.util.HashMap;

/**
 * The two home screen widgets. Each shows one verse with an up and a down arrow on its right: the
 * verse of the day, whose arrows walk through the verses around it (its context), and Shuffle,
 * whose arrows step back through the verses it showed and on to new random ones. Tapping the verse
 * opens it in the app.
 */
public abstract class VerseWidget extends AppWidgetProvider {
    static final String OPEN_REF = "open_ref";
    private static final String PREV = "com.versefeed.widget.PREV", NEXT = "com.versefeed.widget.NEXT";
    static final int[] PALETTE = {R.drawable.widget_bg_0, R.drawable.widget_bg_1, R.drawable.widget_bg_2,
            R.drawable.widget_bg_3, R.drawable.widget_bg_4, R.drawable.widget_bg_5, R.drawable.widget_bg_6,
            R.drawable.widget_bg_7, R.drawable.widget_bg_8, R.drawable.widget_bg_9};

    /** The text of one translation: references, verses and the verse-of-the-day list, read once. */
    static final class Text {
        final String[] keys, refs, texts;
        final int[] daily;
        final HashMap<String, Integer> at = new HashMap<>();

        Text(String[] keys, String[] refs, String[] texts, int[] daily) {
            this.keys = keys;
            this.refs = refs;
            this.texts = texts;
            this.daily = daily;
            for (int i = 0; i < keys.length; i++) at.put(keys[i], i);
        }

        int count() {
            return texts.length;
        }

        int dailyIndex() {
            return daily[(int) Math.floorMod(LocalDate.now().toEpochDay(), (long) daily.length)];
        }
    }

    private static final Text[] cache = new Text[Bible.TRANSLATION_IDS.length];

    static synchronized Text text(Context c, int t) throws IOException {
        if (t < 0 || t >= cache.length) t = 0;
        if (cache[t] != null) return cache[t];
        java.util.ArrayList<String> keys = new java.util.ArrayList<>(), refs = new java.util.ArrayList<>(),
                texts = new java.util.ArrayList<>();
        HashMap<String, Integer> books = new HashMap<>();
        try (BufferedReader in = new BufferedReader(new InputStreamReader(
                c.getAssets().open(Bible.TRANSLATION_IDS[t] + ".txt"), StandardCharsets.UTF_8), 1 << 16)) {
            for (String line; (line = in.readLine()) != null; ) {
                if (line.startsWith("﻿")) line = line.substring(1);
                int a = line.indexOf(' '), b = a < 0 ? -1 : line.indexOf(' ', a + 1);
                if (b < 0) continue;
                String body = line.substring(b + 1).trim(), code = line.substring(0, a), cv = line.substring(a + 1, b);
                if (body.isEmpty() || cv.indexOf(':') < 0) continue;
                Integer bk = books.get(code);
                if (bk == null) books.put(code, bk = books.size());
                String name = bk == 18 ? "Psalm" : bk < Bible.NAMES.length ? Bible.NAMES[bk] : code;
                keys.add(code + " " + cv);
                refs.add(name + " " + cv);
                texts.add(body);
            }
        }
        HashMap<String, Integer> at = new HashMap<>();
        for (int i = 0; i < keys.size(); i++) at.put(keys.get(i), i);
        java.util.ArrayList<Integer> daily = new java.util.ArrayList<>();
        try (BufferedReader in = new BufferedReader(new InputStreamReader(c.getAssets().open("daily.txt"), StandardCharsets.UTF_8))) {
            for (String line; (line = in.readLine()) != null; ) {
                line = line.trim();
                Integer i = line.startsWith("#") ? null : at.get(line);
                if (i != null) daily.add(i);
            }
        }
        if (daily.isEmpty()) daily.add(0);
        int[] d = new int[daily.size()];
        for (int i = 0; i < d.length; i++) d[i] = daily.get(i);
        return cache[t] = new Text(keys.toArray(new String[0]), refs.toArray(new String[0]), texts.toArray(new String[0]), d);
    }

    static SharedPreferences prefs(Context c) {
        return c.getSharedPreferences("state", Context.MODE_PRIVATE);
    }

    /** The verse this widget shows now. */
    abstract int current(Context c, SharedPreferences p, int id, Text t);

    /** An arrow: -1 back, 1 forward. */
    abstract void step(Context c, SharedPreferences p, int id, Text t, int dir);

    /** The small heading above the verse. */
    abstract String heading(Context c, SharedPreferences p, int id, Text t, int verse);

    abstract int background(SharedPreferences p, int id, int verse);

    abstract boolean canGoBack(SharedPreferences p, int id, Text t);

    @Override
    public void onUpdate(Context c, AppWidgetManager m, int[] ids) {
        final PendingResult r = goAsync();
        new Thread(() -> {
            try {
                for (int id : ids) draw(c, m, id);
            } finally {
                r.finish();
            }
        }, "widget").start();
    }

    @Override
    public void onReceive(Context c, Intent i) {
        String a = i.getAction();
        if (PREV.equals(a) || NEXT.equals(a)) {
            final int id = i.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID);
            if (id == AppWidgetManager.INVALID_APPWIDGET_ID) return;
            final int dir = NEXT.equals(a) ? 1 : -1;
            final PendingResult r = goAsync();
            new Thread(() -> {
                try {
                    SharedPreferences p = prefs(c);
                    step(c, p, id, text(c, p.getInt("translation", 0)), dir);
                    draw(c, AppWidgetManager.getInstance(c), id);
                } catch (IOException ignored) {
                    // the text couldn't be read: leave it as it is
                } finally {
                    r.finish();
                }
            }, "widget-step").start();
            return;
        }
        super.onReceive(c, i);
    }

    @Override
    public void onDeleted(Context c, int[] ids) {
        SharedPreferences.Editor e = prefs(c).edit();
        for (int id : ids) e.remove("widget_" + id).remove("widget_day_" + id).remove("widget_list_" + id).remove("widget_pos_" + id);
        e.apply();
    }

    void draw(Context c, AppWidgetManager m, int id) {
        SharedPreferences p = prefs(c);
        RemoteViews v = new RemoteViews(c.getPackageName(), R.layout.widget_verse);
        try {
            Text t = text(c, p.getInt("translation", 0));
            int verse = Math.max(0, Math.min(t.count() - 1, current(c, p, id, t)));
            v.setTextViewText(R.id.widget_heading, heading(c, p, id, t, verse));
            v.setTextViewText(R.id.widget_ref, t.refs[verse]);
            v.setTextViewText(R.id.widget_text, t.texts[verse]);
            v.setInt(R.id.widget_root, "setBackgroundResource", background(p, id, verse));
            v.setBoolean(R.id.widget_prev, "setEnabled", canGoBack(p, id, t));
            v.setFloat(R.id.widget_prev, "setAlpha", canGoBack(p, id, t) ? 1f : 0.35f);
            Intent open = new Intent(c, MainActivity.class).putExtra(OPEN_REF, t.keys[verse])
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP | Intent.FLAG_ACTIVITY_SINGLE_TOP);
            v.setOnClickPendingIntent(R.id.widget_body, PendingIntent.getActivity(c, id, open,
                    PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE));
        } catch (IOException e) {
            v.setTextViewText(R.id.widget_text, "Open Verse Feed to read today’s verse.");
        }
        v.setOnClickPendingIntent(R.id.widget_prev, arrow(c, id, PREV));
        v.setOnClickPendingIntent(R.id.widget_next, arrow(c, id, NEXT));
        m.updateAppWidget(id, v);
    }

    private PendingIntent arrow(Context c, int id, String action) {
        Intent i = new Intent(c, getClass()).setAction(action).putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id);
        return PendingIntent.getBroadcast(c, id * 2 + (NEXT.equals(action) ? 1 : 0), i,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    /** Draws every widget again (the translation changed, say). */
    static void refreshAll(Context c) {
        AppWidgetManager m = AppWidgetManager.getInstance(c);
        for (Class<?> k : new Class<?>[]{DailyWidget.class, ShuffleWidget.class}) {
            int[] ids = m.getAppWidgetIds(new ComponentName(c, k));
            if (ids.length == 0) continue;
            Intent i = new Intent(c, k).setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE)
                    .putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids);
            c.sendBroadcast(i);
        }
    }
}
