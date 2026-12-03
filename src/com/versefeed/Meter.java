package com.versefeed;

import android.animation.ValueAnimator;
import android.content.Context;
import android.graphics.Canvas;
import android.graphics.LinearGradient;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.RectF;
import android.graphics.Shader;
import android.view.View;
import android.view.animation.DecelerateInterpolator;

/** A rounded progress bar: a track, filled from the left with a gradient. It can fill up as it appears. */
final class Meter extends View {

    private final Paint track = new Paint(Paint.ANTI_ALIAS_FLAG), fill = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final int from, to;
    private final Path clip = new Path();
    private final RectF box = new RectF();
    private float share, shown;
    private ValueAnimator anim;

    Meter(Context c, int trackColor, int from, int to) {
        super(c);
        track.setColor(trackColor);
        this.from = from;
        this.to = to;
    }

    /** Shows this share (0 to 1) at once. */
    void set(float s) {
        if (anim != null) anim.cancel();
        share = shown = Math.max(0f, Math.min(1f, s));
        invalidate();
    }

    /** Fills up to this share after {@code delay} ms. */
    void grow(float s, long delay) {
        set(s);
        if (share <= 0f) return;
        shown = 0f;
        anim = ValueAnimator.ofFloat(0f, share);
        anim.setDuration(520);
        anim.setStartDelay(delay);
        anim.setInterpolator(new DecelerateInterpolator(1.6f));
        anim.addUpdateListener(a -> {
            shown = (float) a.getAnimatedValue();
            invalidate();
        });
        anim.start();
    }

    @Override
    protected void onDetachedFromWindow() {
        super.onDetachedFromWindow();
        if (anim != null) anim.end();
    }

    @Override
    protected void onDraw(Canvas canvas) {
        float w = getWidth(), h = getHeight(), r = h / 2f;
        box.set(0, 0, w, h);
        canvas.drawRoundRect(box, r, r, track);
        float fw = w * shown;
        if (share > 0f) fw = Math.max(fw, h * shown / share); // a sliver shows once there's anything at all
        if (fw <= 0f) return;
        clip.reset();
        clip.addRoundRect(box, r, r, Path.Direction.CW);
        canvas.save();
        canvas.clipPath(clip);
        fill.setShader(new LinearGradient(0, 0, Math.max(1f, fw), 0, from, to, Shader.TileMode.CLAMP));
        float rr = Math.min(r, fw / 2f);
        box.set(0, 0, fw, h);
        canvas.drawRoundRect(box, rr, rr, fill);
        canvas.restore();
    }
}
