package com.versefeed;

import java.util.Arrays;
import java.util.HashMap;
import java.util.HashSet;
import java.util.Random;

/**
 * The endless list of verses in Shuffle. Verses you have seen keep their places, so swiping back
 * works; the ones ahead are made as you get to them, and made anew when your likes change.
 */
final class ShuffleFeed implements Algorithm.History {

    /** How many of the verses you have seen are remembered. */
    static final int REMEMBER = 300;

    private final Algorithm algorithm;
    private final int[] random; // every verse in a random order, for the random places
    private final Random r;
    private int[] verses = new int[REMEMBER * 2];
    private int[] randomAt = new int[REMEMBER * 2]; // how much of `random` was used up before each place
    private int size;
    private final int first; // place of verses[0], counted from the very first verse of Shuffle
    private int randomNext;
    private int seen; // the furthest place reached
    private final HashMap<Integer, Integer> shown = new HashMap<>(); // verse -> times among the last REMEMBER
    private HashSet<Integer> liked = new HashSet<>();

    /**
     * @param first      place of {@code kept[0]}
     * @param kept       the verses seen so far, oldest first
     * @param randomNext how much of the random order is used up
     */
    ShuffleFeed(Algorithm algorithm, int[] random, int first, int[] kept, int randomNext, Random r) {
        this.algorithm = algorithm;
        this.random = random;
        this.first = first;
        this.randomNext = randomNext;
        this.r = r;
        for (int v : kept) add(v);
        seen = Math.max(first, first + kept.length - 1);
        if (size == 0) make();
    }

    /** The random order: the same for the same seed and number of verses. */
    static int[] randomOrder(long seed, int n) {
        int[] order = new int[n];
        for (int i = 0; i < n; i++) order[i] = i;
        Random r = new Random(seed);
        for (int i = n - 1; i > 0; i--) {
            int j = r.nextInt(i + 1);
            int t = order[i];
            order[i] = order[j];
            order[j] = t;
        }
        return order;
    }

    int first() {
        return first;
    }

    int seen() {
        return seen;
    }

    int randomNext() {
        return seen + 1 < first + size ? randomAt[seen + 1 - first] : randomNext;
    }

    /** The verse at a place; makes it if it's the next one. */
    int at(int place) {
        while (place >= first + size) make();
        return verses[place - first];
    }

    /** Call when a place comes on screen: from then on it stays as it is. */
    void reached(int place) {
        at(place);
        seen = Math.max(seen, place);
    }

    /** New likes (verse indices, newest first): the verses not seen yet are chosen again. */
    void setLikes(int[] likes) {
        algorithm.setLikes(likes);
        liked = new HashSet<>();
        for (int v : likes) liked.add(v);
        while (first + size > seen + 1) {
            size--;
            randomNext = randomAt[size];
            count(verses[size], -1);
            if (size >= REMEMBER) count(verses[size - REMEMBER], 1);
        }
    }

    private void make() {
        int place = first + size;
        int before = randomNext;
        int v = algorithm.chooses(place) ? algorithm.choose(r, this) : -1;
        while (v < 0) {
            int next = random[randomNext++ % random.length];
            if (!justShown(next)) v = next;
        }
        add(v);
        randomAt[size - 1] = before;
    }

    private void add(int v) {
        if (size == verses.length) {
            verses = Arrays.copyOf(verses, size * 2);
            randomAt = Arrays.copyOf(randomAt, size * 2);
        }
        verses[size] = v;
        randomAt[size++] = randomNext;
        count(v, 1);
        if (size > REMEMBER) count(verses[size - 1 - REMEMBER], -1); // long enough ago
    }

    private void count(int verse, int change) {
        int n = timesShown(verse) + change;
        if (n > 0) shown.put(verse, n);
        else shown.remove(verse);
    }

    @Override
    public boolean justShown(int verse) {
        for (int k = Math.max(0, size - Algorithm.SPAN); k < size; k++) if (verses[k] == verse) return true;
        return false;
    }

    @Override
    public int back(int n) {
        return n < size ? verses[size - 1 - n] : -1;
    }

    @Override
    public int timesShown(int verse) {
        Integer n = shown.get(verse);
        return n == null ? 0 : n;
    }

    @Override
    public boolean liked(int verse) {
        return liked.contains(verse);
    }
}
