package com.versefeed;

import android.content.Context;
import android.content.SharedPreferences;
import android.graphics.Typeface;

import java.io.File;

/**
 * The text size and font Settings chose, for every word in the app: sizes go through {@link #sp},
 * typefaces through {@link #regular}, {@link #bold} and {@link #serif}. An imported font (a .ttf or
 * .otf kept in the app's files) replaces both the sans-serif and the serif.
 */
final class Fonts {
    static final String SCALE = "text_scale", FONT = "font", LINES = "verse_lines";
    private static float scale = 1f;
    private static Typeface regular = Typeface.DEFAULT, bold = Typeface.DEFAULT_BOLD, serif = Typeface.SERIF;

    private Fonts() {
    }

    static File dir(Context c) {
        File d = new File(c.getFilesDir(), "fonts");
        //noinspection ResultOfMethodCallIgnored
        d.mkdirs();
        return d;
    }

    /** Reads the choices again (at start, and when Settings changes them). */
    static void load(Context c, SharedPreferences p) {
        scale = Math.max(0.8f, Math.min(1.5f, p.getInt(SCALE, 100) / 100f));
        String id = p.getString(FONT, "");
        Typeface custom = null;
        if (!id.isEmpty()) {
            File f = new File(dir(c), id);
            if (f.isFile()) {
                try {
                    custom = Typeface.createFromFile(f);
                } catch (RuntimeException e) {
                    custom = null;
                }
            }
        }
        if (custom != null) {
            regular = custom;
            bold = Typeface.create(custom, Typeface.BOLD);
            serif = custom;
        } else {
            regular = Typeface.DEFAULT;
            bold = Typeface.DEFAULT_BOLD;
            serif = Typeface.SERIF;
        }
    }

    static float scale() {
        return scale;
    }

    /** A text size in sp, at the size Settings chose. */
    static float sp(float sp) {
        return sp * scale;
    }

    static Typeface regular() {
        return regular;
    }

    static Typeface bold() {
        return bold;
    }

    static Typeface serif() {
        return serif;
    }

    static Typeface serif(int style) {
        return style == Typeface.NORMAL ? serif : Typeface.create(serif, style);
    }

    /** A verse page's most lines (3 to 12; 6 unless changed). */
    static int lines(SharedPreferences p) {
        return Math.max(3, Math.min(12, p.getInt(LINES, 6)));
    }
}
