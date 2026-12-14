package com.versefeed;

import android.animation.ValueAnimator;
import android.content.Context;
import android.graphics.Canvas;
import android.graphics.LinearGradient;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.RectF;
import android.graphics.Shader;
import android.graphics.Typeface;
import android.util.TypedValue;
import android.view.HapticFeedbackConstants;
import android.view.MotionEvent;
import android.view.View;
import android.view.ViewConfiguration;
import android.view.accessibility.AccessibilityManager;
import android.view.accessibility.AccessibilityNodeInfo;
import android.view.animation.DecelerateInterpolator;
import android.view.animation.OvershootInterpolator;

/**
 * "Clear algorithm" and "Clear progress". So nothing is cleared by accident: tap it, slide the knob all
 * the way right, then all the way back. Let go early and the knob goes back to where that slide began;
 * leave it alone for 5 seconds and it's a plain button again. With TalkBack on, a second tap clears.
 */
final class ClearSlider extends View {
    private static final int IDLE = 0, RIGHT = 1, BACK = 2, DONE = 3;
    private static final long TIMEOUT = 5000;

    private final String label;
    private final Runnable clear;
    private final int track, ink, accentA, accentB, warn;
    private final float density, inset, slop;
    private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG), text = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final RectF box = new RectF();
    private final Path chevron = new Path();

    private int state = IDLE;
    private float p; // where the knob is: 0 left, 1 right
    private float knob; // how much of the knob shows (it pops in and out)
    private float flip; // 0: the knob points right, 1: back
    private String shown, previous; // the words on it, and the ones fading out
    private float fade = 1f;
    private float downX, downP;
    private boolean dragging, wasIdle;
    private ValueAnimator pAnim, knobAnim, flipAnim, fadeAnim;
    private final Runnable timeout = () -> {
        if (state == RIGHT || state == BACK) toIdle();
    };
    private final Runnable after = this::toIdle;

    ClearSlider(Context c, String label, Runnable clear, int track, int ink, int accentA, int accentB) {
        super(c);
        this.label = label;
        this.clear = clear;
        this.track = track;
        this.ink = ink;
        this.accentA = accentA;
        this.accentB = accentB;
        this.warn = 0xFFE5484D;
        density = c.getResources().getDisplayMetrics().density;
        inset = 4 * density;
        slop = ViewConfiguration.get(c).getScaledTouchSlop();
        text.setTypeface(Fonts.bold());
        text.setTextAlign(Paint.Align.CENTER);
        text.setTextSize(TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_SP, Fonts.sp(14), c.getResources().getDisplayMetrics()));
        shown = label;
        setClickable(true);
        setFocusable(true);
        setContentDescription(label);
    }

    @Override
    protected void onMeasure(int w, int h) {
        setMeasuredDimension(getDefaultSize(getSuggestedMinimumWidth(), w), Math.round(46 * density));
    }

    private float size() {
        return getHeight() - 2 * inset;
    }

    private float travel() {
        return getWidth() - 2 * inset - size();
    }

    private boolean talkBack() {
        AccessibilityManager am = (AccessibilityManager) getContext().getSystemService(Context.ACCESSIBILITY_SERVICE);
        return am != null && am.isEnabled() && am.isTouchExplorationEnabled();
    }

    @Override
    public boolean onTouchEvent(MotionEvent e) {
        if (!isEnabled()) return false;
        switch (e.getActionMasked()) {
            case MotionEvent.ACTION_DOWN:
                downX = e.getX();
                downP = p;
                dragging = false;
                wasIdle = state == IDLE || state == DONE;
                if (!wasIdle) {
                    getParent().requestDisallowInterceptTouchEvent(true); // the settings card mustn't scroll
                    removeCallbacks(timeout);
                    if (pAnim != null) pAnim.cancel();
                    downP = p;
                }
                setPressed(true);
                animate().scaleX(0.97f).scaleY(0.97f).setDuration(90).start();
                return true;
            case MotionEvent.ACTION_MOVE:
                if (wasIdle) return true;
                float dx = e.getX() - downX;
                if (!dragging && Math.abs(dx) > slop) dragging = true; // from here the knob follows the finger
                if (!dragging) return true;
                setP(Math.max(0f, Math.min(1f, downP + dx / Math.max(1f, travel()))));
                if (state == RIGHT && p >= 1f) {
                    state = BACK;
                    performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK);
                    say("←  Slide back to clear");
                    turn(1f);
                } else if (state == BACK && p <= 0f) {
                    done();
                }
                return true;
            case MotionEvent.ACTION_UP:
            case MotionEvent.ACTION_CANCEL:
                setPressed(false);
                animate().scaleX(1f).scaleY(1f).setDuration(160).start();
                boolean tap = e.getActionMasked() == MotionEvent.ACTION_UP && !dragging;
                if (wasIdle) {
                    if (tap) {
                        playSoundEffect(android.view.SoundEffectConstants.CLICK);
                        arm();
                    }
                    return true;
                }
                if (state == RIGHT) {
                    if (tap) nudge(); else slideTo(0f);
                } else if (state == BACK) {
                    slideTo(1f);
                }
                if (state == RIGHT || state == BACK) postDelayed(timeout, TIMEOUT);
                return true;
        }
        return false;
    }

    @Override
    public boolean performClick() {
        super.performClick();
        // Keyboard, switch access and TalkBack: a click arms it, the next one clears.
        if (state == IDLE || state == DONE) arm();
        else done();
        return true;
    }

    @Override
    public void onInitializeAccessibilityNodeInfo(AccessibilityNodeInfo info) {
        super.onInitializeAccessibilityNodeInfo(info);
        info.setClassName("android.widget.Button");
    }

    /** Tapped: the knob pops in on the left and the button says what to do. */
    private void arm() {
        removeCallbacks(after);
        removeCallbacks(timeout);
        state = RIGHT;
        setP(0f);
        flip = 0f;
        say(talkBack() ? "Tap again to clear" : "Slide right  →");
        animateKnob(1f, 300, new OvershootInterpolator(1.6f));
        postDelayed(timeout, TIMEOUT);
    }

    private void done() {
        removeCallbacks(timeout);
        state = DONE;
        clear.run();
        performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP);
        say("Cleared  ✓");
        animateKnob(0f, 200, new DecelerateInterpolator());
        postDelayed(after, 1800);
    }

    private void toIdle() {
        state = IDLE;
        say(label);
        animateKnob(0f, 200, new DecelerateInterpolator());
        slideTo(0f);
    }

    /** A tap on the armed slider: the knob hops right a little and back, to show it slides. */
    private void nudge() {
        if (pAnim != null) pAnim.cancel();
        pAnim = ValueAnimator.ofFloat(0f, 1f);
        pAnim.setDuration(420);
        pAnim.addUpdateListener(a -> {
            float t = (float) a.getAnimatedValue();
            setP(0.14f * (float) Math.sin(Math.PI * t) * (1f - t * 0.3f));
        });
        pAnim.start();
    }

    private void slideTo(float to) {
        if (pAnim != null) pAnim.cancel();
        if (p == to) return;
        pAnim = ValueAnimator.ofFloat(p, to);
        pAnim.setDuration(Math.round(160 + 160 * Math.abs(to - p)));
        pAnim.setInterpolator(new OvershootInterpolator(0.8f));
        pAnim.addUpdateListener(a -> setP((float) a.getAnimatedValue()));
        pAnim.start();
    }

    private void setP(float v) {
        p = v;
        invalidate();
    }

    private void animateKnob(float to, long ms, android.animation.TimeInterpolator i) {
        if (knobAnim != null) knobAnim.cancel();
        knobAnim = ValueAnimator.ofFloat(knob, to);
        knobAnim.setDuration(ms);
        knobAnim.setInterpolator(i);
        knobAnim.addUpdateListener(a -> {
            knob = (float) a.getAnimatedValue();
            invalidate();
        });
        knobAnim.start();
    }

    private void turn(float to) {
        if (flipAnim != null) flipAnim.cancel();
        flipAnim = ValueAnimator.ofFloat(flip, to);
        flipAnim.setDuration(220);
        flipAnim.setInterpolator(new DecelerateInterpolator(1.5f));
        flipAnim.addUpdateListener(a -> {
            flip = (float) a.getAnimatedValue();
            invalidate();
        });
        flipAnim.start();
    }

    /** New words: the old ones fade out as the new ones fade in. */
    private void say(String s) {
        if (s.equals(shown)) return;
        previous = shown;
        shown = s;
        setContentDescription(s);
        announceForAccessibility(s);
        if (fadeAnim != null) fadeAnim.cancel();
        fade = 0f;
        fadeAnim = ValueAnimator.ofFloat(0f, 1f);
        fadeAnim.setDuration(180);
        fadeAnim.addUpdateListener(a -> {
            fade = (float) a.getAnimatedValue();
            invalidate();
        });
        fadeAnim.start();
    }

    @Override
    protected void onDetachedFromWindow() {
        super.onDetachedFromWindow();
        removeCallbacks(timeout);
        removeCallbacks(after);
    }

    @Override
    protected void onDraw(Canvas c) {
        float w = getWidth(), h = getHeight(), r = 15 * density;
        box.set(0, 0, w, h);
        paint.setShader(null);
        paint.setColor(track);
        c.drawRoundRect(box, r, r, paint);

        float s = size(), cx = inset + s / 2 + p * travel(), cy = h / 2;
        if (knob > 0.001f) {
            // The trail behind the knob, warmer once it's on its way back to clear.
            int tint = blend(accentB, warn, flip);
            paint.setColor((Math.round(0x40 * Math.min(1f, knob)) << 24) | (tint & 0xFFFFFF));
            box.set(inset, inset, cx + s / 2, h - inset);
            float rr = s / 2; // a pill, as round as the knob
            c.drawRoundRect(box, rr, rr, paint);
        }

        // The words: centred in the room the knob leaves.
        float room = knob > 0.001f ? (s + inset) * Math.min(1f, knob) : 0f;
        float tx = w / 2 + room / 2 * (1f - 2f * p), ty = cy - (text.descent() + text.ascent()) / 2;
        float under = knob > 0.001f ? 1f - 0.55f * (state == BACK ? 1f - p : p) : 1f;
        if (previous != null && fade < 1f) {
            text.setColor(withAlpha(ink, (1f - fade) * under));
            c.drawText(previous, tx, ty, text);
        }
        text.setColor(withAlpha(ink, fade * under));
        c.drawText(shown, tx, ty, text);

        if (knob > 0.001f) {
            float kr = s / 2 * knob;
            paint.setShader(new LinearGradient(cx - kr, cy - kr, cx + kr, cy + kr, accentA,
                    blend(accentB, warn, flip * 0.6f), Shader.TileMode.CLAMP));
            c.drawCircle(cx, cy, kr, paint);
            paint.setShader(null);
            // A chevron that turns round once the knob has reached the right.
            paint.setStyle(Paint.Style.STROKE);
            paint.setStrokeWidth(2.4f * density);
            paint.setStrokeCap(Paint.Cap.ROUND);
            paint.setStrokeJoin(Paint.Join.ROUND);
            paint.setColor(withAlpha(0xFFFFFFFF, Math.min(1f, knob)));
            float a = 4.5f * density * knob;
            chevron.reset();
            chevron.moveTo(-a * 0.6f, -a);
            chevron.lineTo(a * 0.6f, 0);
            chevron.lineTo(-a * 0.6f, a);
            int save = c.save();
            c.translate(cx, cy);
            c.rotate(180f * flip);
            c.drawPath(chevron, paint);
            c.restoreToCount(save);
            paint.setStyle(Paint.Style.FILL);
        }
    }

    private static int withAlpha(int color, float a) {
        return (Math.round(((color >>> 24) & 0xFF) * Math.max(0f, Math.min(1f, a))) << 24) | (color & 0xFFFFFF);
    }

    private static int blend(int a, int b, float t) {
        int r = Math.round(((a >> 16) & 0xFF) + (((b >> 16) & 0xFF) - ((a >> 16) & 0xFF)) * t);
        int g = Math.round(((a >> 8) & 0xFF) + (((b >> 8) & 0xFF) - ((a >> 8) & 0xFF)) * t);
        int bl = Math.round((a & 0xFF) + ((b & 0xFF) - (a & 0xFF)) * t);
        return 0xFF000000 | (r << 16) | (g << 8) | bl;
    }
}
