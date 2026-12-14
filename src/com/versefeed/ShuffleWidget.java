package com.versefeed;

import android.content.Context;
import android.content.SharedPreferences;

import org.json.JSONArray;
import org.json.JSONException;

import java.util.Random;

/**
 * Plain Shuffle: a random verse. The right arrow brings another (or, after going back, the next one
 * already shown); the left arrow goes back through the last 50.
 */
public final class ShuffleWidget extends VerseWidget {
    private static final int KEEP = 50;
    private static final Random random = new Random();

    private static JSONArray list(SharedPreferences p, int id) {
        try {
            return new JSONArray(p.getString("widget_list_" + id, "[]"));
        } catch (JSONException e) {
            return new JSONArray();
        }
    }

    @Override
    int current(Context c, SharedPreferences p, int id, Text t) {
        JSONArray l = list(p, id);
        if (l.length() == 0) {
            step(c, p, id, t, 1);
            l = list(p, id);
        }
        int pos = Math.max(0, Math.min(l.length() - 1, p.getInt("widget_pos_" + id, l.length() - 1)));
        return l.optInt(pos, 0);
    }

    @Override
    void step(Context c, SharedPreferences p, int id, Text t, int dir) {
        JSONArray l = list(p, id);
        int pos = Math.max(-1, Math.min(l.length() - 1, p.getInt("widget_pos_" + id, l.length() - 1)));
        if (dir < 0) pos = Math.max(0, pos - 1);
        else if (pos + 1 < l.length()) pos++;
        else {
            l.put(random.nextInt(t.count()));
            if (l.length() > KEEP) {
                JSONArray k = new JSONArray();
                for (int i = l.length() - KEEP; i < l.length(); i++) k.put(l.optInt(i));
                l = k;
            }
            pos = l.length() - 1;
        }
        p.edit().putString("widget_list_" + id, l.toString()).putInt("widget_pos_" + id, pos).apply();
    }

    @Override
    String heading(Context c, SharedPreferences p, int id, Text t, int verse) {
        return "SHUFFLE";
    }

    @Override
    int background(SharedPreferences p, int id, int verse) {
        return PALETTE[verse % PALETTE.length]; // like Colorful: each verse its own colours
    }

    @Override
    boolean canGoBack(SharedPreferences p, int id, Text t) {
        return p.getInt("widget_pos_" + id, 0) > 0;
    }
}
