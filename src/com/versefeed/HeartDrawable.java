package com.versefeed;

import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.ColorFilter;
import android.graphics.LinearGradient;
import android.graphics.Matrix;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.PixelFormat;
import android.graphics.Rect;
import android.graphics.Shader;
import android.graphics.drawable.Drawable;

/**
 * The like heart. As an icon it is an outline that fills in solid; as glass it is the see-through
 * heart that pops up on a double tap, made like the verse box: a translucent fill with a thin edge.
 */
final class HeartDrawable extends Drawable {

    private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Path heart = new Path(), inner = new Path();
    private final int color; // icon colour
    private final int fillTop, fillBottom, edgeTop, edgeBottom; // glass colours
    private final boolean glass;
    private Shader fill, edge;
    private float unit; // pixels per icon unit (the heart is drawn on a 24-unit grid)
    private float on; // 0 = outline, 1 = solid; may overshoot

    /** An icon in one colour. */
    HeartDrawable(int color) {
        this.color = color;
        glass = false;
        fillTop = fillBottom = edgeTop = edgeBottom = 0;
        paint.setStrokeJoin(Paint.Join.ROUND);
    }

    /** A pane of glass: fill and edge colours from top to bottom. */
    HeartDrawable(int fillTop, int fillBottom, int edgeTop, int edgeBottom) {
        this.fillTop = fillTop;
        this.fillBottom = fillBottom;
        this.edgeTop = edgeTop;
        this.edgeBottom = edgeBottom;
        color = 0;
        glass = true;
        on = 1f;
        paint.setStrokeJoin(Paint.Join.ROUND);
    }

    void setOn(float v) {
        on = v;
        invalidateSelf();
    }

    float getOn() {
        return on;
    }

    @Override
    protected void onBoundsChange(Rect b) {
        unit = Math.min(b.width(), b.height()) / 24f;
        heart.reset(); // the Material "favorite" shape
        heart.moveTo(12, 21.35f);
        heart.rLineTo(-1.45f, -1.32f);
        heart.cubicTo(5.4f, 15.36f, 2, 12.28f, 2, 8.5f);
        heart.cubicTo(2, 5.42f, 4.42f, 3, 7.5f, 3);
        heart.cubicTo(9.24f, 3, 10.91f, 3.81f, 12, 5.09f);
        heart.cubicTo(13.09f, 3.81f, 14.76f, 3, 16.5f, 3);
        heart.cubicTo(19.58f, 3, 22, 5.42f, 22, 8.5f);
        heart.cubicTo(22, 12.28f, 18.6f, 15.36f, 13.45f, 20.04f);
        heart.close();
        Matrix m = new Matrix();
        m.setScale(0.91f, 0.91f, 12, 12.2f);
        heart.transform(m, inner);
        if (glass) {
            fill = new LinearGradient(0, 3, 0, 21.4f, fillTop, fillBottom, Shader.TileMode.CLAMP);
            edge = new LinearGradient(0, 3, 0, 21.4f, edgeTop, edgeBottom, Shader.TileMode.CLAMP);
        }
    }

    @Override
    public void draw(Canvas c) {
        if (unit <= 0) return;
        Rect b = getBounds();
        c.save();
        c.translate(b.exactCenterX(), b.exactCenterY());
        c.scale(unit, unit);
        c.translate(-12, -12);
        if (glass) {
            paint.setColor(Color.BLACK);
            paint.setStyle(Paint.Style.FILL);
            paint.setShader(fill);
            c.drawPath(heart, paint);
            paint.setStyle(Paint.Style.STROKE);
            paint.setStrokeWidth(0.5f);
            paint.setShader(edge);
            c.drawPath(heart, paint);
        } else {
            float shown = Math.max(0f, Math.min(1f, on));
            paint.setColor(color);
            if (shown < 1f) {
                paint.setStyle(Paint.Style.STROKE);
                paint.setStrokeWidth(1.9f);
                c.drawPath(inner, paint);
            }
            if (on > 0.01f) {
                c.scale(on, on, 12, 12.5f);
                paint.setStyle(Paint.Style.FILL);
                c.drawPath(heart, paint);
            }
        }
        c.restore();
    }

    @Override
    public void setAlpha(int alpha) {
        // faded through the view that shows it
    }

    @Override
    public void setColorFilter(ColorFilter f) {
        // its colours are its own
    }

    @Override
    @SuppressWarnings("deprecation")
    public int getOpacity() {
        return PixelFormat.TRANSLUCENT;
    }
}
