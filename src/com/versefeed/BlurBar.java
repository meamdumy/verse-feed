package com.versefeed;

import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.Paint;
import android.graphics.RecordingCanvas;
import android.graphics.Rect;
import android.graphics.RenderEffect;
import android.graphics.RenderNode;
import android.graphics.Shader;
import android.os.Build;
import android.view.View;
import android.view.ViewTreeObserver;
import android.widget.FrameLayout;

/**
 * A bar of frosted glass: blurs the views behind it, live, under a tint (Android 12+; older phones
 * get the tint alone). The views behind are redrawn at an eighth of their size, blurred by the GPU
 * and scaled back up, which is cheap and, being blurred, looks the same.
 */
final class BlurBar extends FrameLayout {

    private static final int SHRINK = 8;
    private static final float RADIUS_DP = 22f;

    private final float radius;
    private final int spill; // how far above the bar to blur, so its top edge has real neighbours
    private final Paint smooth = new Paint(Paint.FILTER_BITMAP_FLAG);
    private View[] behind = {};
    private View clipped; // drawn only down to the bar, so nothing sharp shows through the glass
    private RenderNode node;
    private int tint, solidTint;
    private boolean refreshing; // this frame was asked for by the bar itself
    private final ViewTreeObserver.OnPreDrawListener follow = () -> {
        // Whatever is behind may have changed: redraw along with it, every second frame. That is
        // plenty for something this blurred, costs next to nothing (the picture is kept in its own
        // texture in between), and never keeps a still screen busy.
        refreshing = !refreshing;
        if (refreshing) invalidate();
        return true;
    };

    BlurBar(Context c) {
        super(c);
        radius = RADIUS_DP * c.getResources().getDisplayMetrics().density;
        spill = Math.round(radius * 2);
        setWillNotDraw(false);
    }

    /** The views to blur, back to front; they and the bar share a parent of the same size. */
    void setBehind(View... views) {
        behind = views;
        invalidate();
    }

    /** Stops drawing {@code v} where the bar starts: under the bar only its blurred copy is seen. */
    void clip(View v) {
        clipped = v;
        updateClip();
    }

    private void updateClip() {
        if (clipped == null || !supported()) return;
        clipped.setClipBounds(getVisibility() == VISIBLE && getHeight() > 0
                ? new Rect(0, 0, 1 << 20, getTop()) : null);
    }

    @Override
    protected void onLayout(boolean changed, int l, int t, int r, int b) {
        super.onLayout(changed, l, t, r, b);
        updateClip();
    }

    @Override
    public void setVisibility(int v) {
        super.setVisibility(v);
        updateClip();
    }

    /** {@code glass} over the blur; {@code solid} where there is no blur. */
    void setTint(int glass, int solid) {
        tint = glass;
        solidTint = solid;
        invalidate();
    }

    static boolean supported() {
        return Build.VERSION.SDK_INT >= 31;
    }

    @Override
    protected void onAttachedToWindow() {
        super.onAttachedToWindow();
        if (supported()) getViewTreeObserver().addOnPreDrawListener(follow);
    }

    @Override
    protected void onDetachedFromWindow() {
        getViewTreeObserver().removeOnPreDrawListener(follow);
        super.onDetachedFromWindow();
    }

    @Override
    protected void onDraw(Canvas c) {
        int w = getWidth(), h = getHeight();
        if (!supported() || w == 0 || h == 0 || behind.length == 0) {
            c.drawColor(solidTint);
            return;
        }
        c.save();
        c.clipRect(0, 0, w, h);
        if (c.isHardwareAccelerated()) drawGpu(c, w, h);
        else drawSoft(c, w, h);
        c.restore();
        c.drawColor(tint);
    }

    private void paintBehind(Canvas c) {
        c.scale(1f / SHRINK, 1f / SHRINK);
        c.translate(-getLeft(), -(getTop() - spill));
        for (View v : behind) {
            if (v.getVisibility() == VISIBLE) v.draw(c);
        }
    }

    private void drawGpu(Canvas c, int w, int h) {
        if (node == null) {
            node = new RenderNode("behind-blurred");
            node.setRenderEffect(RenderEffect.createBlurEffect(radius / SHRINK, radius / SHRINK, Shader.TileMode.CLAMP));
            node.setUseCompositingLayer(true, null); // kept small, and kept between frames
        }
        int nw = (w + SHRINK - 1) / SHRINK, nh = (h + spill + SHRINK - 1) / SHRINK;
        node.setPosition(0, 0, nw, nh);
        RecordingCanvas rc = node.beginRecording(nw, nh);
        try {
            paintBehind(rc);
        } finally {
            node.endRecording();
        }
        c.translate(0, -spill);
        c.scale(SHRINK, SHRINK);
        c.drawRenderNode(node);
    }

    /** For pictures of the screen (the theme switch takes one): the same blur, done on the CPU. */
    private void drawSoft(Canvas c, int w, int h) {
        int nw = (w + SHRINK - 1) / SHRINK, nh = (h + spill + SHRINK - 1) / SHRINK;
        Bitmap b = Bitmap.createBitmap(nw, nh, Bitmap.Config.ARGB_8888);
        paintBehind(new Canvas(b));
        int[] px = new int[nw * nh], tmp = new int[nw * nh];
        b.getPixels(px, 0, nw, 0, 0, nw, nh);
        int r = Math.max(1, Math.round((radius / SHRINK * 0.577f + 0.5f) * 0.95f)); // three box blurs make a Gaussian
        for (int i = 0; i < 3; i++) {
            box(px, tmp, nw, nh, r, 1, nw);
            box(tmp, px, nh, nw, r, nw, 1);
        }
        b.setPixels(px, 0, nw, 0, 0, nw, nh);
        c.drawBitmap(b, null, new Rect(0, -spill, nw * SHRINK, nh * SHRINK - spill), smooth);
        b.recycle();
    }

    /** One box-blur pass along lines of {@code n} pixels, {@code step} apart. */
    private static void box(int[] in, int[] out, int n, int lines, int r, int step, int lineStep) {
        for (int l = 0; l < lines; l++) {
            int at = l * lineStep, a = 0, red = 0, g = 0, b = 0, size = 2 * r + 1;
            for (int i = -r; i <= r; i++) {
                int p = in[at + Math.max(0, Math.min(n - 1, i)) * step];
                a += p >>> 24;
                red += p >> 16 & 255;
                g += p >> 8 & 255;
                b += p & 255;
            }
            for (int i = 0; i < n; i++) {
                out[at + i * step] = a / size << 24 | red / size << 16 | g / size << 8 | b / size;
                int p = in[at + Math.min(n - 1, i + r + 1) * step], q = in[at + Math.max(0, i - r) * step];
                a += (p >>> 24) - (q >>> 24);
                red += (p >> 16 & 255) - (q >> 16 & 255);
                g += (p >> 8 & 255) - (q >> 8 & 255);
                b += (p & 255) - (q & 255);
            }
        }
    }
}
