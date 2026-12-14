package com.versefeed;

import android.content.Context;
import android.view.View;
import android.view.ViewGroup;

/** Children in rows, wrapping to the next row when one is full (like CSS flex-wrap): chips. */
final class Flow extends ViewGroup {
    private final int gapX, gapY;
    private boolean centered;

    /** Rows centred, as a row of buttons under a verse. */
    void setCentered(boolean c) {
        centered = c;
        requestLayout();
    }

    Flow(Context c, int gapX, int gapY) {
        super(c);
        this.gapX = gapX;
        this.gapY = gapY;
    }

    @Override
    protected void onMeasure(int wSpec, int hSpec) {
        int width = MeasureSpec.getSize(wSpec), inner = width - getPaddingLeft() - getPaddingRight();
        int x = 0, y = 0, rowH = 0;
        for (int i = 0; i < getChildCount(); i++) {
            View c = getChildAt(i);
            if (c.getVisibility() == GONE) continue;
            LayoutParams lp = c.getLayoutParams();
            int ws = lp != null && lp.width >= 0 ? MeasureSpec.makeMeasureSpec(Math.min(lp.width, inner), MeasureSpec.EXACTLY)
                    : MeasureSpec.makeMeasureSpec(inner, MeasureSpec.AT_MOST);
            int hs = lp != null && lp.height >= 0 ? MeasureSpec.makeMeasureSpec(lp.height, MeasureSpec.EXACTLY)
                    : MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED);
            c.measure(ws, hs);
            int cw = c.getMeasuredWidth(), ch = c.getMeasuredHeight();
            if (x > 0 && x + cw > inner) {
                x = 0;
                y += rowH + gapY;
                rowH = 0;
            }
            x += cw + gapX;
            rowH = Math.max(rowH, ch);
        }
        setMeasuredDimension(width, y + rowH + getPaddingTop() + getPaddingBottom());
    }

    @Override
    protected void onLayout(boolean changed, int l, int t, int r, int b) {
        int inner = r - l - getPaddingLeft() - getPaddingRight();
        int x = 0, y = 0, rowH = 0, rowStart = 0;
        for (int i = 0; i <= getChildCount(); i++) {
            View c = i < getChildCount() ? getChildAt(i) : null;
            if (c != null && c.getVisibility() == GONE) continue;
            int cw = c == null ? 0 : c.getMeasuredWidth();
            if (c == null || (x > 0 && x + cw > inner)) {
                // Place the row that just ended (centred if asked), each child in the middle of its row.
                int used = Math.max(0, x - gapX), shift = centered ? (inner - used) / 2 : 0, px = 0;
                for (int k = rowStart; k < i; k++) {
                    View v = getChildAt(k);
                    if (v.getVisibility() == GONE) continue;
                    int vw = v.getMeasuredWidth(), vh = v.getMeasuredHeight(), vy = y + (rowH - vh) / 2;
                    v.layout(getPaddingLeft() + shift + px, getPaddingTop() + vy, getPaddingLeft() + shift + px + vw, getPaddingTop() + vy + vh);
                    px += vw + gapX;
                }
                if (c == null) break;
                rowStart = i;
                y += rowH + gapY;
                x = 0;
                rowH = 0;
            }
            x += cw + gapX;
            rowH = Math.max(rowH, c.getMeasuredHeight());
        }
    }
}
