package com.versefeed;

import android.animation.ValueAnimator;
import android.content.Context;
import android.graphics.Canvas;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.RectF;
import android.view.View;
import android.view.animation.PathInterpolator;

/**
 * The tour's dimming: the whole screen darkens except a rounded spotlight around the thing being
 * explained, and the spotlight glides from one thing to the next. An empty spotlight dims it all.
 */
final class TourSpot extends View {
    private final Paint dim = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Path path = new Path();
    private final RectF hole = new RectF(), from = new RectF(), to = new RectF();
    private float radius, fromRadius, toRadius;
    private ValueAnimator anim;

    TourSpot(Context c) {
        super(c);
        dim.setColor(0x9E000000); // about 62% black, as on the web and iPhone
    }

    /** Moves the spotlight to r (window coordinates), or closes it if r is null. */
    void moveTo(RectF r, float corner, boolean animate) {
        if (anim != null) anim.cancel();
        from.set(hole);
        fromRadius = radius;
        if (r == null) to.set(getWidth() / 2f, getHeight() / 2f, getWidth() / 2f, getHeight() / 2f);
        else to.set(r);
        toRadius = r == null ? 0 : corner;
        if (!animate || from.isEmpty() && hole.left == 0 && hole.top == 0) {
            hole.set(to);
            radius = toRadius;
            invalidate();
            return;
        }
        anim = ValueAnimator.ofFloat(0f, 1f);
        anim.setDuration(320);
        anim.setInterpolator(new PathInterpolator(0.2f, 0f, 0f, 1f));
        anim.addUpdateListener(a -> {
            float t = (float) a.getAnimatedValue();
            hole.set(from.left + (to.left - from.left) * t, from.top + (to.top - from.top) * t,
                    from.right + (to.right - from.right) * t, from.bottom + (to.bottom - from.bottom) * t);
            radius = fromRadius + (toRadius - fromRadius) * t;
            invalidate();
        });
        anim.start();
    }

    @Override
    protected void onDraw(Canvas c) {
        path.reset();
        path.setFillType(Path.FillType.EVEN_ODD);
        path.addRect(0, 0, getWidth(), getHeight(), Path.Direction.CW);
        if (hole.width() > 0 && hole.height() > 0) path.addRoundRect(hole, radius, radius, Path.Direction.CW);
        c.drawPath(path, dim);
    }
}
