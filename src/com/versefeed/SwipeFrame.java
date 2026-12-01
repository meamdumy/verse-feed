package com.versefeed;

import android.content.Context;
import android.view.MotionEvent;
import android.view.VelocityTracker;
import android.view.ViewConfiguration;
import android.widget.FrameLayout;

/**
 * Holds the screens and spots sideways swipes across them. A drag that starts out sideways is taken
 * from whatever is underneath; one that starts out up or down is left alone until the finger lifts.
 */
final class SwipeFrame extends FrameLayout {

    interface Listener {
        /** A finger came down: anything still sliding should be where it was going. */
        void onTouch();

        boolean canSwipe(float x, float y);

        /** A sideways drag starts. {@code dir} is 1 toward the next tab (finger moving left), else -1. */
        void onSwipeStart(int dir);

        /** The finger's distance from where the drag started, in px. */
        void onSwipe(float dx);

        /** The finger lifted at {@code vx} px/s, or the drag was taken away ({@code canceled}). */
        void onSwipeEnd(float vx, boolean canceled);
    }

    private static final float SIDEWAYS = 1.3f; // how much more sideways than up or down it has to be

    private final int slop, maxFling;
    private Listener listener;
    private VelocityTracker velocity;
    private float downX, downY, startX;
    private int pointer = -1;
    private int began; // the drag's direction once it has been reported
    private boolean open, dragging; // open = this touch may still turn into a swipe

    SwipeFrame(Context c) {
        super(c);
        ViewConfiguration vc = ViewConfiguration.get(c);
        slop = vc.getScaledTouchSlop();
        maxFling = vc.getScaledMaximumFlingVelocity();
    }

    void setListener(Listener l) {
        listener = l;
    }

    @Override
    public boolean dispatchTouchEvent(MotionEvent e) {
        int action = e.getActionMasked();
        if (action == MotionEvent.ACTION_DOWN) {
            if (velocity == null) velocity = VelocityTracker.obtain();
            velocity.clear();
            pointer = e.getPointerId(0);
            downX = e.getX();
            downY = e.getY();
            dragging = false;
            began = 0;
            if (listener != null) listener.onTouch();
            open = listener != null && listener.canSwipe(downX, downY);
        } else if (action == MotionEvent.ACTION_POINTER_DOWN && !dragging) {
            open = false; // two fingers are something else
        }
        if (velocity != null) velocity.addMovement(e);
        return super.dispatchTouchEvent(e);
    }

    /** Whether this touch has just become a sideways swipe. */
    private boolean spot(MotionEvent e) {
        if (!open || e.getActionMasked() != MotionEvent.ACTION_MOVE) return false;
        int i = e.findPointerIndex(pointer);
        if (i < 0) return false;
        float dx = e.getX(i) - downX, dy = e.getY(i) - downY;
        if (Math.abs(dx) > slop && Math.abs(dx) > SIDEWAYS * Math.abs(dy)) {
            open = false;
            dragging = true;
            startX = downX + Math.signum(dx) * slop; // from here, so the screen doesn't jump
            return true;
        }
        if (Math.abs(dy) > slop) open = false;
        return false;
    }

    @Override
    public boolean onInterceptTouchEvent(MotionEvent e) {
        return spot(e);
    }

    @Override
    public boolean onTouchEvent(MotionEvent e) {
        int action = e.getActionMasked();
        spot(e); // when nothing underneath wanted the touch
        if (!dragging) return true;
        boolean lifted = action == MotionEvent.ACTION_UP
                || action == MotionEvent.ACTION_POINTER_UP && e.getPointerId(e.getActionIndex()) == pointer;
        int i = e.findPointerIndex(pointer);
        if (i >= 0 && (action == MotionEvent.ACTION_MOVE || lifted)) {
            float dx = e.getX(i) - startX;
            if (began == 0 && dx != 0) {
                began = startX < downX ? 1 : -1;
                listener.onSwipeStart(began);
            }
            if (began != 0) listener.onSwipe(dx);
        }
        if (lifted || action == MotionEvent.ACTION_CANCEL) {
            float vx = 0;
            if (lifted && velocity != null) {
                velocity.computeCurrentVelocity(1000, maxFling);
                vx = velocity.getXVelocity(pointer);
            }
            if (began != 0) listener.onSwipeEnd(vx, !lifted);
            dragging = false;
            began = 0;
        }
        return true;
    }

    @Override
    public void onWindowFocusChanged(boolean focus) {
        super.onWindowFocusChanged(focus);
        if (!focus && dragging) { // a system panel opened over the app mid-drag
            if (began != 0) listener.onSwipeEnd(0, true);
            dragging = false;
            began = 0;
        }
    }

    @Override
    protected void onDetachedFromWindow() {
        super.onDetachedFromWindow();
        if (velocity != null) velocity.recycle();
        velocity = null;
    }
}
