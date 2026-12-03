package com.versefeed;

import android.content.Context;
import android.view.MotionEvent;
import android.widget.ScrollView;

/**
 * The notes under a verse: as tall as they are, up to {@link #setMaxHeight}; past that they scroll
 * like a page, fading out at the bottom while there is more below. While they can scroll, a swipe
 * that starts on them scrolls them instead of moving to the next verse.
 */
final class NotesScroll extends ScrollView {
    private int maxHeight;

    NotesScroll(Context c, int fade) {
        super(c);
        setVerticalScrollBarEnabled(false);
        setVerticalFadingEdgeEnabled(true);
        setFadingEdgeLength(fade);
        setOverScrollMode(OVER_SCROLL_NEVER);
    }

    void setMaxHeight(int h) {
        maxHeight = h;
        requestLayout();
    }

    boolean canScroll() {
        return canScrollVertically(1) || canScrollVertically(-1);
    }

    @Override
    protected void onMeasure(int widthSpec, int heightSpec) {
        if (maxHeight > 0) heightSpec = MeasureSpec.makeMeasureSpec(maxHeight, MeasureSpec.AT_MOST);
        super.onMeasure(widthSpec, heightSpec);
    }

    @Override
    protected float getTopFadingEdgeStrength() {
        return 0f; // the fade is only at the bottom, where there's more to read
    }

    @Override
    public boolean dispatchTouchEvent(MotionEvent e) {
        if (e.getActionMasked() == MotionEvent.ACTION_DOWN && canScroll() && getParent() != null) {
            getParent().requestDisallowInterceptTouchEvent(true);
        }
        return super.dispatchTouchEvent(e);
    }
}
