package com.versefeed;

import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.ColorFilter;
import android.graphics.Matrix;
import android.graphics.Outline;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.PixelFormat;
import android.graphics.Rect;
import android.graphics.RectF;
import android.graphics.drawable.Drawable;
import android.os.Handler;
import android.os.Looper;
import android.view.PixelCopy;
import android.view.View;
import android.view.Window;

/**
 * The note card's frosted glass: a blurred picture of the screen behind it (taken once as the card
 * opens; the feed holds still while you write), dimmed like the screen around it, under a see-through
 * tint. Until the picture is ready, or if it can't be taken, the tint is drawn solid.
 */
final class NoteGlass extends Drawable {
    private static final int SHRINK = 10; // the picture is taken at a tenth of the screen's size

    private final View card;
    private final int tint, solid, dim, stroke;
    private final float radius, strokeWidth;
    private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG | Paint.FILTER_BITMAP_FLAG);
    private final Path clip = new Path();
    private final RectF box = new RectF();
    private final Matrix place = new Matrix();
    private Bitmap blurred;

    /** tint: the sheet colour, drawn at {@code glass} opacity over the picture. dim: the scrim's colour. */
    NoteGlass(View card, int sheet, float glass, int dim, int stroke, float radius, float strokeWidth) {
        this.card = card;
        this.solid = sheet | 0xFF000000;
        this.tint = (Math.round(255 * glass) << 24) | (sheet & 0xFFFFFF);
        this.dim = dim;
        this.stroke = stroke;
        this.radius = radius;
        this.strokeWidth = strokeWidth;
    }

    /** Takes the picture of what's on screen now (before the card is shown) and blurs it. */
    void capture(Window window, int width, int height) {
        if (width <= 0 || height <= 0) return;
        final Bitmap shot = Bitmap.createBitmap(Math.max(1, width / SHRINK), Math.max(1, height / SHRINK),
                Bitmap.Config.ARGB_8888);
        try {
            PixelCopy.request(window, shot, result -> {
                if (result != PixelCopy.SUCCESS) return;
                blur(shot, 3);
                blurred = shot;
                invalidateSelf();
            }, new Handler(Looper.getMainLooper()));
        } catch (RuntimeException e) {
            // no picture: the card stays solid
        }
    }

    @Override
    public void draw(Canvas c) {
        Rect b = getBounds();
        box.set(b);
        clip.reset();
        clip.addRoundRect(box, radius, radius, Path.Direction.CW);
        paint.setStyle(Paint.Style.FILL);
        if (blurred == null) {
            paint.setColor(solid);
            c.drawPath(clip, paint);
        } else {
            int save = c.save();
            c.clipPath(clip);
            // Lined up with the screen: the card's place in the window, ignoring its grow-in scale
            // (it is at rest by the time the glass can be seen properly).
            View p = (View) card.getParent();
            float x = card.getLeft() + (p != null ? p.getLeft() : 0), y = card.getTop() + (p != null ? p.getTop() : 0);
            place.setScale(SHRINK, SHRINK);
            place.postTranslate(-x, -y);
            paint.setColor(0xFF000000);
            c.drawBitmap(blurred, place, paint);
            paint.setColor(dim);
            c.drawRect(box, paint);
            paint.setColor(tint);
            c.drawRect(box, paint);
            c.restoreToCount(save);
        }
        paint.setStyle(Paint.Style.STROKE);
        paint.setStrokeWidth(strokeWidth);
        paint.setColor(stroke);
        float h = strokeWidth / 2;
        box.inset(h, h);
        c.drawRoundRect(box, radius - h, radius - h, paint);
    }

    /** A box blur, run {@code passes} times each way (three passes look like a Gaussian). */
    private static void blur(Bitmap bm, int passes) {
        int w = bm.getWidth(), h = bm.getHeight(), r = 2;
        int[] px = new int[w * h], tmp = new int[w * h];
        bm.getPixels(px, 0, w, 0, 0, w, h);
        for (int n = 0; n < passes; n++) {
            pass(px, tmp, w, h, r, true);
            pass(tmp, px, w, h, r, false);
        }
        bm.setPixels(px, 0, w, 0, 0, w, h);
    }

    private static void pass(int[] in, int[] out, int w, int h, int r, boolean across) {
        int lines = across ? h : w, len = across ? w : h, step = across ? 1 : w;
        int span = 2 * r + 1;
        for (int line = 0; line < lines; line++) {
            int base = across ? line * w : line;
            int sr = 0, sg = 0, sb = 0;
            for (int i = -r; i <= r; i++) {
                int c = in[base + clamp(i, len) * step];
                sr += (c >> 16) & 0xFF;
                sg += (c >> 8) & 0xFF;
                sb += c & 0xFF;
            }
            for (int i = 0; i < len; i++) {
                out[base + i * step] = 0xFF000000 | ((sr / span) << 16) | ((sg / span) << 8) | (sb / span);
                int add = in[base + clamp(i + r + 1, len) * step], drop = in[base + clamp(i - r, len) * step];
                sr += ((add >> 16) & 0xFF) - ((drop >> 16) & 0xFF);
                sg += ((add >> 8) & 0xFF) - ((drop >> 8) & 0xFF);
                sb += (add & 0xFF) - (drop & 0xFF);
            }
        }
    }

    private static int clamp(int i, int len) {
        return i < 0 ? 0 : i >= len ? len - 1 : i;
    }

    @Override
    public void getOutline(Outline o) {
        o.setRoundRect(getBounds(), radius);
        o.setAlpha(0.6f); // a softer shadow: it shows a little through the glass
    }

    @Override
    public void setAlpha(int alpha) {
    }

    @Override
    public void setColorFilter(ColorFilter cf) {
    }

    @Override
    public int getOpacity() {
        return PixelFormat.TRANSLUCENT;
    }
}
