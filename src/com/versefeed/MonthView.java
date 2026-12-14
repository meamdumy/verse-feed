package com.versefeed;

import android.content.Context;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.LinearGradient;
import android.graphics.Paint;
import android.graphics.Shader;
import android.graphics.Typeface;
import android.util.TypedValue;
import android.view.MotionEvent;
import android.view.View;
import android.view.ViewConfiguration;

import java.time.LocalDate;
import java.time.format.TextStyle;
import java.util.Locale;

/**
 * One month of the streak calendar, Sunday first: the days the app was opened are filled in, days
 * in a row are joined by a band, today has a ring, and days still to come are faint.
 */
final class MonthView extends View {

    private final Progress progress;
    private final int first, count, startCol, today; // first: the 1st, as a day number
    private final int text, sub, accentA, accentB;
    private final Paint letters = new Paint(Paint.ANTI_ALIAS_FLAG), numbers = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint dot = new Paint(Paint.ANTI_ALIAS_FLAG), band = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint ring = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final float cell, gap, radius, head;
    private final String[] days = new String[7];
    private int picked = -1; // the day whose details are open
    private PickListener pick;
    private float downX, downY;

    /** A tap on a day the app was opened. */
    interface PickListener {
        void onPick(MonthView month, int day);
    }

    void setPickListener(PickListener l) {
        pick = l;
    }

    void setPicked(int day) {
        picked = day;
        invalidate();
    }

    /** The day under a point, or -1. */
    private int dayAt(float x, float y) {
        float colW = getWidth() / 7f;
        if (y < head + gap) return -1;
        int row = (int) ((y - head - gap) / (cell + gap)), col = (int) (x / colW);
        int i = row * 7 + col - startCol;
        return col >= 0 && col < 7 && i >= 0 && i < count ? first + i : -1;
    }

    @Override
    public boolean onTouchEvent(MotionEvent e) {
        switch (e.getActionMasked()) {
            case MotionEvent.ACTION_DOWN:
                downX = e.getX();
                downY = e.getY();
                int d = dayAt(downX, downY);
                return pick != null && d >= 0 && progress.opened(d);
            case MotionEvent.ACTION_UP:
                int slop = ViewConfiguration.get(getContext()).getScaledTouchSlop();
                if (Math.abs(e.getX() - downX) < slop && Math.abs(e.getY() - downY) < slop) {
                    int day = dayAt(e.getX(), e.getY());
                    if (day >= 0 && progress.opened(day)) {
                        playSoundEffect(android.view.SoundEffectConstants.CLICK);
                        pick.onPick(this, day);
                    }
                }
                return true;
            default:
                return true;
        }
    }

    MonthView(Context c, Progress progress, LocalDate month, int text, int sub, int accentA, int accentB) {
        super(c);
        this.progress = progress;
        LocalDate one = month.withDayOfMonth(1);
        first = (int) one.toEpochDay();
        count = one.lengthOfMonth();
        startCol = one.getDayOfWeek().getValue() % 7; // Monday = 1 ... Sunday = 7 -> 0
        today = Progress.today();
        this.text = text;
        this.sub = sub;
        this.accentA = accentA;
        this.accentB = accentB;
        float d = getResources().getDisplayMetrics().density;
        cell = 38 * d;
        gap = 4 * d;
        radius = 17 * d;
        letters.setTextSize(sp(Fonts.sp(12)));
        letters.setTypeface(Fonts.bold());
        letters.setTextAlign(Paint.Align.CENTER);
        letters.setColor(sub);
        numbers.setTextSize(sp(Fonts.sp(14)));
        numbers.setTextAlign(Paint.Align.CENTER);
        band.setColor(accentB);
        band.setAlpha(89); // 35%
        ring.setStyle(Paint.Style.STROKE);
        ring.setStrokeWidth(1.6f * d);
        Paint.FontMetrics fm = letters.getFontMetrics();
        head = (float) Math.ceil(fm.bottom - fm.top) + 4 * d;
        java.time.DayOfWeek sunday = java.time.DayOfWeek.SUNDAY;
        for (int i = 0; i < 7; i++) {
            days[i] = sunday.plus(i).getDisplayName(TextStyle.NARROW, Locale.getDefault());
        }
        StringBuilder cd = new StringBuilder();
        for (int i = 0; i < count; i++) if (progress.opened(first + i)) cd.append(i + 1).append(' ');
        setContentDescription(cd.length() == 0 ? "No days opened" : "Opened on " + cd.toString().trim());
    }

    private float sp(float v) {
        return TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_SP, v, getResources().getDisplayMetrics());
    }

    private int rows() {
        return (startCol + count + 6) / 7;
    }

    @Override
    protected void onMeasure(int widthSpec, int heightSpec) {
        int w = MeasureSpec.getSize(widthSpec);
        int h = (int) Math.ceil(head + gap + rows() * (cell + gap) - gap);
        setMeasuredDimension(w, h);
    }

    @Override
    protected void onDraw(Canvas canvas) {
        float colW = getWidth() / 7f;
        Paint.FontMetrics fl = letters.getFontMetrics();
        float base = -fl.top;
        for (int i = 0; i < 7; i++) canvas.drawText(days[i], (i + 0.5f) * colW, base, letters);
        Paint.FontMetrics fn = numbers.getFontMetrics();
        float mid = -(fn.ascent + fn.descent) / 2f;
        for (int i = 0; i < count; i++) {
            int d = first + i, pos = startCol + i, col = pos % 7, row = pos / 7;
            float cx = (col + 0.5f) * colW, top = head + gap + row * (cell + gap), cy = top + cell / 2f;
            boolean on = progress.opened(d), isToday = d == today;
            boolean left = on && col > 0 && i > 0 && progress.opened(d - 1);
            boolean right = on && col < 6 && i < count - 1 && progress.opened(d + 1);
            int alpha = d > today ? 89 : 255;
            if (left || right) {
                canvas.drawRect(left ? col * colW : cx, top + 2 * cell / 38f, right ? (col + 1) * colW : cx,
                        top + cell - 2 * cell / 38f, band);
            }
            if (on) {
                float r = d == picked ? radius * 1.14f : radius;
                dot.setShader(new LinearGradient(cx - r, cy - r, cx + r, cy + r, accentA, accentB,
                        Shader.TileMode.CLAMP));
                dot.setAlpha(alpha);
                canvas.drawCircle(cx, cy, r, dot);
            }
            if (isToday) {
                float s = ring.getStrokeWidth();
                if (on) {
                    ring.setColor(Color.WHITE);
                    canvas.drawCircle(cx, cy, radius - s / 2f, ring);
                    ring.setColor(text);
                    canvas.drawCircle(cx, cy, radius + s / 2f, ring);
                } else {
                    ring.setColor(text);
                    canvas.drawCircle(cx, cy, radius - s / 2f, ring);
                }
            }
            numbers.setColor(on ? Color.WHITE : text);
            numbers.setAlpha(alpha);
            numbers.setTypeface(on || isToday ? Fonts.bold() : Fonts.regular());
            canvas.drawText(String.valueOf(i + 1), cx, cy + mid, numbers);
        }
    }
}
