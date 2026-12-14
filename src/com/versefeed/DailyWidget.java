package com.versefeed;

import android.content.Context;
import android.content.SharedPreferences;

import java.time.LocalDate;

/** The verse of the day; its arrows walk through the verses around it. It starts over each day. */
public final class DailyWidget extends VerseWidget {
    private static int offset(SharedPreferences p, int id) {
        // The walk belongs to the day it was taken on.
        if (p.getLong("widget_day_" + id, -1) != LocalDate.now().toEpochDay()) return 0;
        return p.getInt("widget_" + id, 0);
    }

    @Override
    int current(Context c, SharedPreferences p, int id, Text t) {
        return t.dailyIndex() + offset(p, id);
    }

    @Override
    void step(Context c, SharedPreferences p, int id, Text t, int dir) {
        int base = t.dailyIndex(), o = offset(p, id) + dir;
        o = Math.max(-base, Math.min(t.count() - 1 - base, o));
        p.edit().putInt("widget_" + id, o).putLong("widget_day_" + id, LocalDate.now().toEpochDay()).apply();
    }

    @Override
    String heading(Context c, SharedPreferences p, int id, Text t, int verse) {
        int o = verse - t.dailyIndex();
        if (o == 0) return "VERSE OF THE DAY";
        int n = Math.abs(o);
        return "IN CONTEXT · " + n + (n == 1 ? " VERSE " : " VERSES ") + (o > 0 ? "AFTER" : "BEFORE");
    }

    @Override
    int background(SharedPreferences p, int id, int verse) {
        return R.drawable.widget_bg_daily;
    }

    @Override
    boolean canGoBack(SharedPreferences p, int id, Text t) {
        return t.dailyIndex() + offset(p, id) > 0;
    }
}
