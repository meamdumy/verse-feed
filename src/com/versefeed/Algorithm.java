package com.versefeed;

import java.util.Random;

/**
 * Chooses the verses of Shuffle from what you like. Liking a verse gives one point to each of its
 * tags. With enough points, Shuffle leans towards the tags that have the most; every fifth verse
 * stays random, so a change of interest is noticed.
 *
 * <p>Only the newest likes count, as many as fit in {@link #MAX_POINTS}: the points always follow
 * from the list of likes, and the ones marked longest ago drop out first.
 */
final class Algorithm {

    /** Below this many points Shuffle is completely random. */
    static final int MIN_POINTS = 20;
    static final int MAX_POINTS = 150;
    /** A verse isn't shown again within this many verses. */
    static final int SPAN = 20;
    /** Every fifth verse is random. */
    static final int RANDOM_EVERY = 5;

    /** How strongly close matches are preferred over looser ones. */
    private static final int CLOSENESS = 9;
    /** A tag on fewer verses than this leads less often. */
    private static final int RARE = 60;
    /** How many verses back the balance between tags is kept. */
    private static final int RECENT = 100;
    /** Some chance for every tag and like, whatever the balance says. */
    private static final double LEAD = 0.2, AIM = 0.3, SLACK = 0.3;
    /** How much less likely a verse gets each time it was shown, and when it's saved already. */
    private static final double SHOWN = 0.1, SAVED = 0.1;
    /** The same for verses from a book that was on screen within the last few verses. */
    private static final double SAME_BOOK = 0.25;
    private static final int LAST_FEW = 4;

    private final Tags tags;
    private final int[] points;
    private int total;
    private int[] counted = {}; // the likes whose points count, newest first
    private final int count;
    private final double[] balance, behind; // per tag
    private final double[] chance; // running total, per verse

    Algorithm(Tags tags, int verseCount) {
        this.tags = tags;
        count = verseCount;
        points = new int[tags.names.length];
        balance = new double[points.length];
        behind = new double[points.length];
        chance = new double[verseCount];
    }

    /** Recounts the points. {@code likes} are verse indices, most recently liked first. */
    void setLikes(int[] likes) {
        java.util.Arrays.fill(points, 0);
        total = 0;
        int used = 0;
        for (int v : likes) {
            int n = size(v);
            if (total + n > MAX_POINTS) break; // this one and all older ones have dropped out
            for (int k = 0; k < n; k++) points[tags.get(v, k)]++;
            total += n;
            used++;
        }
        counted = java.util.Arrays.copyOf(likes, used);
    }

    int total() {
        return total;
    }

    int points(int tag) {
        return points[tag];
    }

    boolean active() {
        return total >= MIN_POINTS;
    }

    /** True when the verse at this place in Shuffle (counted from 0) is chosen from your likes. */
    boolean chooses(int place) {
        return active() && place % RANDOM_EVERY != RANDOM_EVERY - 1;
    }

    /** What the chooser needs to know about verses that were on screen before. */
    interface History {
        /** True if this verse was one of the last {@link #SPAN} shown. */
        boolean justShown(int verse);

        /** The verse n places before the one being chosen (0 = the last one), or -1. */
        int back(int n);

        int timesShown(int verse);

        boolean liked(int verse);
    }

    /**
     * A verse that fits. First one of the likes that still hold points is drawn, so each tag is
     * aimed at as often as it has points; then a verse, the likelier the closer its tags are to
     * that like's. So the tags with the most points show the most, and the closest matches come
     * up most, though not only the perfect ones.
     */
    int choose(Random r, History h) {
        balance(h);
        int aim = aim(r);
        int wanted = size(aim);
        int lead = leadTag(aim, r);
        boolean[] bookShown = new boolean[128];
        for (int k = 0; k < LAST_FEW && h.back(k) >= 0; k++) bookShown[tags.book(h.back(k))] = true;
        double run = 0;
        for (int i = 0; i < count; i++) {
            int same = 0, n = 0;
            boolean leads = false;
            double w = 1;
            for (; n < Tags.PER_VERSE; n++) {
                int t = tags.get(i, n);
                if (t < 0) break;
                if (t == lead) leads = true;
                w *= balance[t];
                for (int k = 0; k < wanted; k++) if (tags.get(aim, k) == t) same++;
            }
            if (leads && !h.justShown(i)) {
                double close = same / (double) (wanted + n - same); // 1 = the same tags
                for (int k = 0; k < CLOSENESS; k++) w *= close;
                for (int k = h.timesShown(i); k > 0; k--) w *= SHOWN;
                if (h.liked(i)) w *= SAVED;
                if (bookShown[tags.book(i)]) w *= SAME_BOOK;
                run += w;
            }
            chance[i] = run;
        }
        if (run <= 0) return -1; // every match was shown just now
        double pick = r.nextDouble() * run;
        int lo = 0, hi = count - 1; // the first verse whose running total passes the pick
        while (lo < hi) {
            int mid = (lo + hi) >>> 1;
            if (chance[mid] > pick) hi = mid;
            else lo = mid + 1;
        }
        return lo;
    }

    /**
     * Compares how often each tag came up lately with how often its points ask for. Tags that are
     * ahead are held back, and tags that are behind are aimed at more.
     */
    private void balance(History h) {
        java.util.Arrays.fill(balance, 0);
        int n = 0;
        for (; n < RECENT; n++) {
            int v = h.back(n);
            if (v < 0) break;
            for (int k = 0; k < size(v); k++) balance[tags.get(v, k)]++;
        }
        for (int t = 0; t < balance.length; t++) {
            double due = points[t] * n * (1 - 1.0 / RANDOM_EVERY) / counted.length;
            double lag = Math.max(0, due - balance[t]);
            behind[t] = lag * lag * common(t); // the further behind, the more it matters
            double b = Math.min(3, (due + SLACK) / (balance[t] + SLACK));
            balance[t] = b * b * b * b;
        }
    }

    /** The like to aim at: one of those that hold points, sooner if its tags are behind. */
    private int aim(Random r) {
        double sum = 0;
        for (int v : counted) sum += AIM + behind(v);
        double at = r.nextDouble() * sum;
        for (int v : counted) {
            at -= AIM + behind(v);
            if (at < 0) return v;
        }
        return counted[counted.length - 1];
    }

    private double behind(int verse) {
        double sum = 0;
        for (int k = 0, n = size(verse) - 1; k < n; k++) sum += behind[tags.get(verse, k)];
        return sum;
    }

    /** The tag of the aimed-at verse that the choice must have: one of its messages or speakers. */
    private int leadTag(int verse, Random r) {
        int n = size(verse) - 1; // the last tag is the testament
        double sum = 0;
        for (int k = 0; k < n; k++) sum += LEAD * common(tags.get(verse, k)) + behind[tags.get(verse, k)];
        double at = r.nextDouble() * sum;
        for (int k = 0; k < n; k++) {
            at -= LEAD * common(tags.get(verse, k)) + behind[tags.get(verse, k)];
            if (at < 0) return tags.get(verse, k);
        }
        return tags.get(verse, 0);
    }

    /** 1, or less for a tag on only a few verses: those few would keep coming back. */
    private double common(int tag) {
        return Math.min(1, tags.verses[tag] / (double) RARE);
    }

    private int size(int verse) {
        int n = 0;
        while (n < Tags.PER_VERSE && tags.get(verse, n) >= 0) n++;
        return n;
    }
}
