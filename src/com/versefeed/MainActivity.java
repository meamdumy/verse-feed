package com.versefeed;

import android.animation.Animator;
import android.animation.ArgbEvaluator;
import android.animation.AnimatorListenerAdapter;
import android.animation.ObjectAnimator;
import android.animation.ValueAnimator;
import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.content.res.ColorStateList;
import android.content.res.Configuration;
import android.content.res.Resources;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Insets;
import android.graphics.Rect;
import android.graphics.RectF;
import android.graphics.RenderEffect;
import android.graphics.Shader;
import android.graphics.Typeface;
import android.graphics.drawable.ColorDrawable;
import android.graphics.drawable.Drawable;
import android.graphics.drawable.GradientDrawable;
import android.graphics.drawable.RippleDrawable;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.net.Uri;
import android.os.Looper;
import android.text.Editable;
import android.text.InputType;
import android.text.Layout;
import android.text.SpannableString;
import android.text.Spanned;
import android.text.TextPaint;
import android.text.TextUtils;
import android.text.TextWatcher;
import android.text.style.ForegroundColorSpan;
import android.text.style.StyleSpan;
import android.util.TypedValue;
import android.view.Display;
import android.view.Gravity;
import android.view.HapticFeedbackConstants;
import android.view.MotionEvent;
import android.view.View;
import android.view.ViewGroup;
import android.view.ViewTreeObserver;
import android.view.Window;
import android.view.WindowInsets;
import android.view.WindowInsetsController;
import android.view.WindowManager;
import android.view.animation.AccelerateDecelerateInterpolator;
import android.view.animation.AccelerateInterpolator;
import android.view.animation.DecelerateInterpolator;
import android.view.animation.LinearInterpolator;
import android.view.animation.OvershootInterpolator;
import android.view.animation.PathInterpolator;
import android.view.inputmethod.EditorInfo;
import android.view.inputmethod.InputMethodManager;
import android.widget.BaseAdapter;
import android.widget.EditText;
import android.widget.FrameLayout;
import android.widget.HorizontalScrollView;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.ListView;
import android.widget.ProgressBar;
import android.widget.ScrollView;
import android.widget.SeekBar;
import android.widget.TextView;
import android.widget.Toast;
import android.window.OnBackInvokedDispatcher;

import org.json.JSONException;
import org.json.JSONObject;

import java.io.BufferedReader;
import java.io.ByteArrayOutputStream;
import java.io.InputStreamReader;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Random;
import java.util.function.IntConsumer;
import java.util.function.IntUnaryOperator;

public final class MainActivity extends Activity {

    private static final int SCREEN_HOME = 0;
    private static final int SCREEN_FEED = 1;
    private static final int SCREEN_BOOKS = 2;
    private static final int SCREEN_CHAPTERS = 3;
    private static final int SCREEN_VERSES = 4;
    private static final int SCREEN_SAVED = 5; // the list of liked verses (part of Home)
    private static final int SCREEN_STREAK = 6; // the calendar of days opened (part of Home)
    private static final int SCREEN_STATS = 7; // your recap, favourite topics and Bible progress (part of Home)
    private static final int SCREEN_TESTAMENT = 8; // a testament's books, from Statistics
    private static final int SCREEN_NOTES = 9; // your notes (part of Home)
    private static final int SCREEN_TOPICS = 10; // your top ten topics (part of Home)
    private static final int SCREEN_SETTINGS = 11; // Settings and its pages (part of Home)

    private static final int MODE_READ = 0;
    private static final int MODE_SHUFFLE = 1;
    private static final int MODE_DAILY = 2; // today's verse in context (part of Home; own position)
    private static final int MODE_SAVED = 3; // swiping through the liked verses (part of Home)
    private static final int MODE_LINKED = 4; // a verse a note links to, in context (own position)
    private static final int MODE_TOPIC = 5; // a topic's verses (part of Home)
    private static final int MODE_NOTED = 6; // the verses you've written notes on (part of Home)

    private static final int REQUEST_EXPORT = 1;
    private static final int REQUEST_IMPORT = 2;
    private static final int REQUEST_EXPORT_NOTES = 3;
    private static final int REQUEST_IMPORT_NOTES = 4;
    private static final int REQUEST_NOTIFY = 5;
    private static final int REQUEST_FONT = 6;

    private static final int BG_COLORFUL = 0;
    private static final int BG_BLUR_LIGHT = 1;
    private static final int BG_BLUR_DARK = 2;
    private static final int BG_CUSTOM = 3; // one colour of your own (see customBg)
    static final int DEF_BG = 0x312E81, DEF_BUBBLE = 0xFFFFFF;


    private static final float VERSE_SP = 24f;
    private static final int BOX_MARGIN_DP = 18;
    private static final int BOX_PAD_DP = 22;

    private static final int[][] FEED_GRADIENTS = {
            {0xFF1E1B4B, 0xFF4338CA}, {0xFF0F172A, 0xFF0E7490}, {0xFF052E16, 0xFF15803D},
            {0xFF3B0764, 0xFF9333EA}, {0xFF431407, 0xFFB8400B}, {0xFF172554, 0xFF2563EB},
            {0xFF4C0519, 0xFFBE123C}, {0xFF1C1917, 0xFF57534E}, {0xFF042F2E, 0xFF0F766E},
            {0xFF3A1D04, 0xFF95590A},
    };

    private SwipeFrame root;
    private Bible bible;
    private SharedPreferences prefs;
    private Bundle pendingState;

    private int screen = SCREEN_HOME;
    private int feedMode = MODE_READ;
    private int linkedFrom = MODE_READ; // the feed a note's link was followed from: Back returns to it
    private int browseBook = -1;
    private int browseReturn = SCREEN_HOME;
    private ShuffleFeed shuffle;
    private TextView homeShuffle; // Home's line about Shuffle, which says if the algorithm is on
    private Likes likes;
    private MyNotes myNotes;
    private TopicViews topicViews;
    private int[] topicOrder, notedOrder; // the verses of MODE_TOPIC and MODE_NOTED
    private int testament; // the testament whose books are open
    private String notesQuery = ""; // the search on Your notes
    private ScrollView notesScroll;
    private int pendingNotesScroll = -1;
    private boolean pendingDaily; // opened from the daily reminder: today's verse once the Bible has loaded
    private String pendingRef; // opened from a widget: that verse once the Bible has loaded
    private Progress progress;
    private Runnable feedSeen; // counts the verse on screen as read
    private TextView homeStreak, homePercent, progressStatus;
    private Meter homeMeter;
    private View homeFlame, homeStreakTile, homeProgressTile;
    private PageHolder openNotes; // the page whose notes are open
    private int[] savedOrder; // the verses being swiped through in MODE_SAVED, fixed when it opens
    private VersePager pager; // the feed on screen
    private int pendingSavedRow = -1, pendingSavedTop; // where to put the saved list when coming back to it
    private String pendingImport;
    private ListView savedList;
    private final HashMap<Integer, Long> savedTimes = new HashMap<>(); // as the list opened, for undo

    // Screen transitions
    private static final int SCREEN_LOADING = -1;
    private static final int NAV_NONE = 2; // navDir value: change screens without animating
    private static final Object BAR_TAG = new Object();
    private static final Object SCRIM_TAG = new Object();
    private int shownScreen = SCREEN_LOADING;
    private int navDir = 1; // 1 = forward (slide in from the right), -1 = back, 0 = crossfade
    private boolean navKeepBar; // Read/Shuffle switch: the top bar stays put
    private boolean navVertical; // Home <-> today's verse: slide up/down instead of sideways

    // Bottom bar
    private BlurBar navBar;
    private final ImageView[] navIcons = new ImageView[4];
    private View navHairline, navIndicator;
    private int navActive = -1;
    private int navBottomInset;
    private FrameLayout outgoing;
    private int cascadeIndex;

    // Menu theme: colours come from these resources, swapped in place when the theme changes
    private Resources themed;
    private ScrollView homeScroll;
    private int pendingHomeScroll;
    private ImageView coverView; // picture of the old look that blurs away during a theme switch
    private Bitmap coverShot;

    // Settings card (lives in the window's decor view so it survives screen rebuilds)
    private FrameLayout settingsPanel;
    private FrameLayout noteEditor; // the card for writing your note, while it's open
    private EditText noteInput;
    private PageHolder notePage;
    private int noteId;
    private ImageView gearButton;
    private TextView translationStatus;
    private int translationGen;

    // Search
    private int searchGen;
    private final Handler handler = new Handler(Looper.getMainLooper());

    // The window's top-level layout and the background shared by every screen
    private FrameLayout appFrame;
    private FeedBackground background;

    // Feed state (rebuilt by showFeed)
    private TextView counter;
    private Paginator paginator;
    private int feedWidth;
    private int fText, fSub, fBoxFill, fBoxStroke, fPill;
    private int heartTilt; // alternates the lean of the double-tap hearts
    private boolean fLightBars;

    private int insetTop, insetBottom;
    private final List<InsetTarget> insetTargets = new ArrayList<>();

    private static final class InsetTarget {
        final View view;
        final int baseTop, baseBottom;
        final boolean top, bottom;

        InsetTarget(View v, boolean top, boolean bottom) {
            this.view = v;
            this.baseTop = v.getPaddingTop();
            this.baseBottom = v.getPaddingBottom();
            this.top = top;
            this.bottom = bottom;
        }
    }

    private static final class PageHolder {
        TextView ref, verse, dots, context;
        ImageView share;
        ImageView like;
        HeartDrawable heart;
        ValueAnimator likeAnim;
        int verseId;
        View box, actions;
        WordReveal reveal;
        ValueAnimator intro;
        float shown = -1f;
        // The notes on the verse, open inside the box (null when closed).
        View page;
        ImageView info;
        GradientDrawable infoBg;
        // Your own note (Read, today's verse and linked verses): a dot shows there is one.
        FrameLayout write;
        ImageView writeIcon;
        GradientDrawable writeBg;
        View writeDot, writeGap;
        ImageView cmp;
        ValueAnimator writeAnim;
        ValueAnimator infoAnim;
        LinearLayout notes;
        View notesSep;
        NotesScroll notesScroll;
        ValueAnimator notesAnim;
        int idx, binds;
        boolean notesWait; // info tapped, notes still being read
    }

    // Arrival choreography, as fractions of a page's arrival (0 = off screen, 1 = settled):
    // the box comes in first, the words start only once it has landed, the buttons come last.
    private static final float BOX_END = 0.30f;
    private static final float WORDS_START = 0.30f; // = BOX_END: words wait for the box to land
    private static final float WORDS_END = 0.85f; // text is fully readable before the page settles
    private static final float BUTTONS_START = 0.55f;
    private static final float BUTTONS_END = 0.90f;
    private static final long INTRO_MS = 550;

    // ------------------------------------------------------------------ lifecycle

    /**
     * The background choice themes the whole app: "Blur light" gets the light UI; "Colorful" and
     * "Blur dark" get the dark UI. Applied by overriding the night-mode bits of the configuration.
     */
    @Override
    protected void attachBaseContext(Context base) {
        super.attachBaseContext(base);
        Configuration c = new Configuration();
        c.uiMode = (base.getResources().getConfiguration().uiMode & ~Configuration.UI_MODE_NIGHT_MASK)
                | nightFor(base.getSharedPreferences("state", MODE_PRIVATE));
        applyOverrideConfiguration(c);
    }

    private static int nightFor(SharedPreferences p) {
        return lightLook(p) ? Configuration.UI_MODE_NIGHT_NO : Configuration.UI_MODE_NIGHT_YES;
    }

    /** Light UI (dark words): "Light", or a custom colour pale enough for them. */
    private static boolean lightLook(SharedPreferences p) {
        int s = p.getInt("bg_style", BG_COLORFUL);
        return s == BG_BLUR_LIGHT || (s == BG_CUSTOM && lightColor(p.getInt("custom_bg", DEF_BG)));
    }

    /** WCAG relative luminance above which dark words read better than white ones. */
    static boolean lightColor(int c) {
        double[] v = new double[3];
        for (int k = 0; k < 3; k++) {
            double x = ((c >> (16 - 8 * k)) & 0xFF) / 255.0;
            v[k] = x <= 0.03928 ? x / 12.92 : Math.pow((x + 0.055) / 1.055, 2.4);
        }
        return 0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2] > 0.36;
    }

    /** The shared backdrop behind every screen, in the chosen style. */
    private FeedBackground makeBackground() {
        int bgStyle = prefs.getInt("bg_style", BG_COLORFUL);
        FeedBackground f = new FeedBackground(this,
                bgStyle == BG_COLORFUL ? FeedBackground.STYLE_COLOR
                        : bgStyle == BG_CUSTOM ? FeedBackground.STYLE_CUSTOM : FeedBackground.STYLE_BUBBLES,
                bgStyle == BG_BLUR_DARK);
        applyCustom(f);
        return f;
    }

    /**
     * Each theme has bubbles of your own colour, speed and number, each theme its own (Custom's keys
     * have no suffix; they were there first).
     */
    private String bubbleKey(String key) {
        int s = prefs.getInt("bg_style", BG_COLORFUL);
        return s == BG_CUSTOM ? key : key + "_" + s;
    }

    private void applyCustom(FeedBackground f) {
        f.setCustom(prefs.getInt("custom_bg", DEF_BG), prefs.getInt(bubbleKey("bubble_color"), DEF_BUBBLE),
                prefs.getInt(bubbleKey("bubble_speed"), 100) / 100f, prefs.getInt(bubbleKey("bubble_amount"), 14));
    }

    @Override
    protected void onCreate(Bundle saved) {
        super.onCreate(saved);
        themed = getResources(); // already in the chosen theme (see attachBaseContext)
        prefs = getSharedPreferences("state", MODE_PRIVATE);
        Fonts.load(this, prefs);
        likes = new Likes(prefs);
        myNotes = new MyNotes(prefs);
        progress = new Progress(prefs);
        topicViews = new TopicViews(prefs);
        pendingState = saved;
        pendingDaily = getIntent() != null && getIntent().getBooleanExtra(ReminderJob.OPEN_DAILY, false);
        if (pendingDaily) getIntent().removeExtra(ReminderJob.OPEN_DAILY);
        pendingRef = getIntent() != null ? getIntent().getStringExtra(VerseWidget.OPEN_REF) : null;
        if (pendingRef != null) getIntent().removeExtra(VerseWidget.OPEN_REF);
        setupWindow();

        root = new SwipeFrame(this); // screens go here, over the shared background
        root.setListener(new SwipeFrame.Listener() {
            @Override
            public void onTouch() {
                finishSwipe();
            }

            @Override
            public boolean canSwipe(float x, float y) {
                return swipeAllowed(x, y);
            }

            @Override
            public void onSwipeStart(int dir) {
                startSwipe(dir);
            }

            @Override
            public void onSwipe(float dx) {
                moveSwipe(dx);
            }

            @Override
            public void onSwipeEnd(float vx, boolean canceled) {
                endSwipe(vx, canceled);
            }
        });
        FrameLayout frame = new FrameLayout(this);
        appFrame = frame;
        background = makeBackground();
        frame.addView(background, match());
        frame.addView(root, match());
        buildNavBar(frame);
        frame.setOnApplyWindowInsetsListener((v, insets) -> {
            int nav, ime;
            if (Build.VERSION.SDK_INT >= 30) {
                Insets i = insets.getInsets(WindowInsets.Type.systemBars() | WindowInsets.Type.displayCutout());
                insetTop = i.top;
                nav = i.bottom;
                ime = insets.getInsets(WindowInsets.Type.ime()).bottom;
            } else {
                insetTop = insets.getSystemWindowInsetTop();
                nav = insets.getStableInsetBottom();
                ime = Math.max(0, insets.getSystemWindowInsetBottom() - nav);
            }
            // The note card floats above the keyboard on its own: the screen behind it stays still.
            boolean keyboard = ime > nav && noteEditor == null;
            showNavBar(!keyboard);
            navBottomInset = nav;
            navBar.setPadding(0, 0, 0, nav);
            // Content clears the bottom bar, or the keyboard so search results scroll above it.
            insetBottom = keyboard ? ime : nav + navBarHeight();
            for (InsetTarget t : insetTargets) applyInset(t);
            return insets;
        });
        // Re-paginate the feed when the width changes (rotation, split screen).
        root.addOnLayoutChangeListener((v, l, t, r, b, ol, ot, or, ob) -> {
            if (screen == SCREEN_FEED && bible != null && r - l > 0 && r - l != feedWidth) {
                root.post(() -> {
                    if (screen == SCREEN_FEED && root.getWidth() != feedWidth) {
                        navDir = NAV_NONE;
                        showFeed(feedMode, -1);
                    }
                });
            }
        });
        setContentView(frame);
        registerBack();
        showLoading();

        new Thread(() -> {
            Bible b = loadBible(prefs.getInt("translation", 0));
            // Read the verse notes once the app is up, so the first info tap opens them at once.
            final Context app = getApplicationContext();
            Thread notes = new Thread(() -> {
                try {
                    Thread.sleep(1000);
                    Notes.get(app, b.codes);
                } catch (Exception ignored) {
                    // the first tap tries again
                }
            }, "notes-loader");
            notes.setPriority(Thread.MIN_PRIORITY);
            notes.start();
            runOnUiThread(() -> {
                if (isFinishing() || isDestroyed()) return;
                bible = b;
                topicOrder = topicTag() >= 0 ? topicVerses(b, topicTag()) : null;
                restore(pendingState);
                pendingState = null;
                writeReminders();
                if (pendingRef != null) { // a verse tapped on a widget
                    String ref = pendingRef;
                    pendingRef = null;
                    openRef(ref);
                } else if (pendingDaily) {
                    pendingDaily = false;
                    openDaily();
                } else {
                    root.postDelayed(this::maybeTutorial, transitionsOn() ? 350 : 0); // the first time only
                }
                if (pendingImport != null) {
                    String json = pendingImport;
                    pendingImport = null;
                    finishImport(json);
                }
            });
        }, "bible-loader").start();
    }

    @Override
    protected void onSaveInstanceState(Bundle out) {
        super.onSaveInstanceState(out);
        finishSwipe();
        if (bible == null) {
            if (pendingState != null) out.putAll(pendingState);
            return;
        }
        out.putInt("screen", screen);
        out.putInt("feedMode", feedMode);
        out.putInt("linkedFrom", linkedFrom);
        out.putInt("browseBook", browseBook);
        out.putInt("browseReturn", browseReturn);
        out.putInt("testament", testament);
        out.putString("notesQuery", notesQuery);
        out.putString("settingsPage", settingsPage);
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        String ref = intent.getStringExtra(VerseWidget.OPEN_REF);
        if (ref != null) { // a verse tapped on a widget
            if (bible == null) {
                pendingRef = ref;
                return;
            }
            finishSwipe();
            closeSpot(false);
            closeFilter();
            closeCompare();
            if (noteEditor != null) closeNoteEditor(false);
            openRef(ref);
            return;
        }
        if (!intent.getBooleanExtra(ReminderJob.OPEN_DAILY, false)) return;
        if (bible == null) {
            pendingDaily = true; // once it has loaded
            return;
        }
        finishSwipe();
        if (noteEditor != null) closeNoteEditor(false);
        if (screen == SCREEN_FEED && feedMode == MODE_DAILY) return;
        openDaily();
    }

    private void restore(Bundle s) {
        if (s == null || !s.containsKey("screen")) {
            showHome();
            return;
        }
        feedMode = s.getInt("feedMode", MODE_READ);
        linkedFrom = s.getInt("linkedFrom", MODE_READ);
        browseBook = s.getInt("browseBook", -1);
        browseReturn = s.getInt("browseReturn", SCREEN_HOME);
        testament = s.getInt("testament", 0) == 1 ? 1 : 0;
        notesQuery = s.getString("notesQuery", "");
        int sc = s.getInt("screen");
        int verseBook = prefs.getInt("browse_verses_book", -1);
        int verseChapter = prefs.getInt("browse_verses_chapter", -1);
        if (sc == SCREEN_SAVED || (sc == SCREEN_FEED && feedMode == MODE_SAVED)) showSaved();
        else if (sc == SCREEN_NOTES || (sc == SCREEN_FEED && feedMode == MODE_NOTED)) showNotes();
        else if (sc == SCREEN_TOPICS) showTopics();
        else if (sc == SCREEN_STREAK) showStreak();
        else if (sc == SCREEN_STATS) showStats();
        else if (sc == SCREEN_TESTAMENT) showTestament(testament);
        else if (sc == SCREEN_FEED) showFeed(feedMode, -1);
        else if (sc == SCREEN_BOOKS) showBooks();
        else if (sc == SCREEN_SETTINGS) showSettings(s.getString("settingsPage", ""));
        else if (sc == SCREEN_CHAPTERS && browseBook >= 0) showChapters(browseBook);
        else if (sc == SCREEN_VERSES && verseBook >= 0 && verseChapter > 0) showVerses(verseBook, verseChapter);
        else showHome();
    }

    private void registerBack() {
        if (Build.VERSION.SDK_INT >= 33) {
            getOnBackInvokedDispatcher().registerOnBackInvokedCallback(
                    OnBackInvokedDispatcher.PRIORITY_DEFAULT, this::handleBack);
        }
    }

    @Override
    @SuppressWarnings("deprecation")
    public void onBackPressed() { // Android 12L and older
        handleBack();
    }

    private void handleBack() {
        finishSwipe();
        if (bible == null) {
            finish();
            return;
        }
        if (filterPanel != null) {
            closeFilter();
            return;
        }
        if (comparePanel != null) {
            closeCompare();
            return;
        }
        if (spot != null) {
            closeSpot(true);
            return;
        }
        if (noteEditor != null) {
            closeNoteEditor(false);
            return;
        }
        if (tourPanel != null) {
            closeTutorial();
            return;
        }
        if (openNotes != null && pager != null && pager.currentPage() == openNotes.page) {
            closeNotes(openNotes, true);
            return;
        }
        navDir = -1;
        if (!stepBack()) finish();
    }

    /** True for the pages that open off Home: Back (or a swipe to the right) returns to it. */
    private boolean homePage() {
        return screen == SCREEN_SAVED || screen == SCREEN_STREAK || screen == SCREEN_STATS
                || screen == SCREEN_TESTAMENT || screen == SCREEN_NOTES || screen == SCREEN_TOPICS || screen == SCREEN_SETTINGS;
    }

    private static boolean listFeed(int mode) {
        return mode == MODE_SAVED || mode == MODE_TOPIC || mode == MODE_NOTED;
    }

    /** The verses a feed over a list runs through. */
    private int[] listOf(int mode) {
        int[] l = mode == MODE_SAVED ? savedOrder : mode == MODE_TOPIC ? topicOrder : notedOrder;
        return l == null ? new int[0] : l;
    }

    /** The page a feed over a list is opened from. */
    private void showListPage(int mode) {
        if (mode == MODE_SAVED) showSaved();
        else if (mode == MODE_TOPIC) showTopics();
        else showNotes();
    }

    /** One step back from the screen (its overlays already closed). False on Home: nowhere to go. */
    private boolean stepBack() {
        switch (screen) {
            case SCREEN_FEED:
                if (feedMode == MODE_LINKED) leaveLinked();
                else if (feedMode == MODE_DAILY) leaveDaily(true);
                else if (listFeed(feedMode)) showListPage(feedMode);
                else showHome();
                return true;
            case SCREEN_TESTAMENT:
                showStats();
                return true;
            case SCREEN_SETTINGS:
                if (!settingsPage.isEmpty()) showSettings("");
                else showHome();
                return true;
            case SCREEN_STREAK:
            case SCREEN_STATS:
            case SCREEN_SAVED:
            case SCREEN_NOTES:
            case SCREEN_TOPICS:
                showHome();
                return true;
            case SCREEN_BOOKS:
                if (browseReturn == SCREEN_FEED) showFeed(feedMode, -1);
                else showHome();
                return true;
            case SCREEN_CHAPTERS:
                showBooks();
                return true;
            case SCREEN_VERSES:
                if (bible.chapterCount(browseBook) == 1) showBooks();
                else showChapters(browseBook);
                return true;
            default:
                return false;
        }
    }

    // ------------------------------------------------------------------ window & insets

    @SuppressWarnings("deprecation")
    private void setupWindow() {
        Window w = getWindow();
        w.setStatusBarColor(Color.TRANSPARENT);
        w.setNavigationBarColor(Color.TRANSPARENT);
        if (Build.VERSION.SDK_INT >= 30) {
            w.setDecorFitsSystemWindows(false);
        } else {
            w.getDecorView().setSystemUiVisibility(View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                    | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
                    | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION);
        }
        if (Build.VERSION.SDK_INT >= 29) w.setNavigationBarContrastEnforced(false);
        if (Build.VERSION.SDK_INT >= 28) {
            WindowManager.LayoutParams lp = w.getAttributes();
            lp.layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES;
            w.setAttributes(lp);
        }
    }

    @Override
    protected void onResume() {
        super.onResume();
        requestFastestDisplay(); // again on every return: the screen's modes can change meanwhile
        if (progress.markToday()) refreshStats(true); // a new day, even if the app stayed open
        progress.enter();
    }

    @Override
    protected void onPause() {
        super.onPause();
        progress.exit(); // adds the time just spent to the day's total
        topicViews.flush();
    }

    /**
     * Asks for the screen's highest refresh rate (120 Hz where there is one). Without a request the
     * phone chooses for itself, and many settle on 60 Hz.
     */
    @SuppressWarnings("deprecation")
    private void requestFastestDisplay() {
        Display d = Build.VERSION.SDK_INT >= 30 ? getDisplay() : getWindowManager().getDefaultDisplay();
        if (d == null) return;
        Display.Mode now = d.getMode(), best = now;
        for (Display.Mode m : d.getSupportedModes()) { // only modes at the current resolution
            if (m.getPhysicalWidth() == now.getPhysicalWidth() && m.getPhysicalHeight() == now.getPhysicalHeight()
                    && m.getRefreshRate() > best.getRefreshRate() + 0.5f) {
                best = m;
            }
        }
        Window w = getWindow();
        WindowManager.LayoutParams lp = w.getAttributes();
        if (lp.preferredDisplayModeId != best.getModeId() || lp.preferredRefreshRate != best.getRefreshRate()) {
            lp.preferredDisplayModeId = best.getModeId();
            lp.preferredRefreshRate = best.getRefreshRate();
            w.setAttributes(lp);
        }
        if (Build.VERSION.SDK_INT >= 35) { // Android 15+ also picks a rate per view, and may lower it
            w.setFrameRatePowerSavingsBalanced(false);
            w.getDecorView().setRequestedFrameRate(best.getRefreshRate());
            appFrame.setRequestedFrameRate(best.getRefreshRate());
            background.setRequestedFrameRate(best.getRefreshRate());
        }
    }

    /** true = dark icons for a light background. */
    @SuppressWarnings("deprecation")
    private void setLightBars(boolean light) {
        if (Build.VERSION.SDK_INT >= 30) {
            WindowInsetsController c = getWindow().getInsetsController();
            if (c != null) {
                int mask = WindowInsetsController.APPEARANCE_LIGHT_STATUS_BARS
                        | WindowInsetsController.APPEARANCE_LIGHT_NAVIGATION_BARS;
                c.setSystemBarsAppearance(light ? mask : 0, mask);
            }
        } else {
            View d = getWindow().getDecorView();
            int mask = View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR | View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR;
            int flags = d.getSystemUiVisibility();
            d.setSystemUiVisibility(light ? (flags | mask) : (flags & ~mask));
        }
    }

    private boolean isNight() {
        return (themed.getConfiguration().uiMode & Configuration.UI_MODE_NIGHT_MASK)
                == Configuration.UI_MODE_NIGHT_YES;
    }

    private void insets(View v, boolean top, boolean bottom) {
        InsetTarget t = new InsetTarget(v, top, bottom);
        insetTargets.add(t);
        applyInset(t);
    }

    private void applyInset(InsetTarget t) {
        t.view.setPadding(t.view.getPaddingLeft(),
                t.baseTop + (t.top ? insetTop : 0),
                t.view.getPaddingRight(),
                t.baseBottom + (t.bottom ? insetBottom : 0));
    }

    private static boolean transitionsOn() {
        return ValueAnimator.areAnimatorsEnabled();
    }

    /**
     * Empties the screen for the next one. If the change should animate, the old screen's views
     * are kept in a layer that {@link #runTransition} slides away underneath the new screen.
     */
    private void clearScreen() {
        hideKeyboard();
        if (swipe != null) { // the old screen stays where it is and slides with the finger
            shownScreen = screen;
            insetTargets.clear();
            return;
        }
        boolean animate = transitionsOn() && navDir != NAV_NONE
                && shownScreen != SCREEN_LOADING && screen != SCREEN_LOADING && root.getChildCount() > 0;
        shownScreen = screen;
        if (outgoing != null) {
            outgoing.animate().cancel();
            root.removeView(outgoing);
            outgoing = null;
        }
        if (animate) {
            ArrayList<View> kids = new ArrayList<>();
            for (int i = 0; i < root.getChildCount(); i++) kids.add(root.getChildAt(i));
            root.removeAllViews();
            FrameLayout old = new FrameLayout(this);
            for (View k : kids) {
                k.animate().cancel();
                if (navKeepBar && k.getTag() == BAR_TAG) continue;
                old.addView(k, k.getLayoutParams());
            }
            outgoing = old;
        } else {
            root.removeAllViews();
            navDir = 1;
            navKeepBar = false;
            navVertical = false;
        }
        insetTargets.clear();
    }

    /** Call once a screen's views are in place: slides the new screen in over the old one. */
    private void runTransition() {
        if (swipe != null) {
            placeSwipe();
            return;
        }
        updateNavBar();
        final FrameLayout old = outgoing;
        final int dir = navDir;
        final boolean keepBar = navKeepBar;
        final boolean vertical = navVertical;
        outgoing = null;
        navDir = 1;
        navKeepBar = false;
        navVertical = false;
        if (old == null) return;
        float span = vertical
                ? (root.getHeight() > 0 ? root.getHeight() : getResources().getDisplayMetrics().heightPixels)
                : (root.getWidth() > 0 ? root.getWidth() : getResources().getDisplayMetrics().widthPixels);
        // Screens are see-through (the shared background shows behind them), so the old and new
        // screen must never overlap. A "push": the new one slides fully in from one side while
        // the old one slides fully out of the other, in step, like pages on a strip.
        // (dir 0, e.g. after a translation change, is a fade-out-then-in instead.)
        final boolean fade = dir == 0;
        final long ms = fade ? 200 : 300;
        final PathInterpolator ease = new PathInterpolator(0.2f, 0f, 0f, 1f);
        for (int i = 0; i < root.getChildCount(); i++) {
            View v = root.getChildAt(i);
            if (keepBar && v.getTag() == BAR_TAG) continue;
            if (vertical) v.setTranslationY(dir * span);
            else v.setTranslationX(dir * span);
            v.setAlpha(fade ? 0f : 1f);
            v.animate().translationX(0f).translationY(0f).alpha(1f).setStartDelay(fade ? 120 : 0)
                    .setDuration(ms).setInterpolator(ease).start();
        }
        root.addView(old, 0, match()); // underneath the new screen
        outgoing = old;
        float outBy = -dir * span;
        (vertical ? old.animate().translationY(outBy) : old.animate().translationX(outBy))
                .alpha(fade ? 0f : 1f)
                .setDuration(fade ? 120 : ms)
                .setInterpolator(ease)
                .withEndAction(() -> {
                    root.removeView(old);
                    if (outgoing == old) outgoing = null;
                }).start();
    }

    /** Fades, lifts and pops a view in after {@code delay} ms (used for tiles and results). */
    private void popIn(View v, long delay) {
        if (!transitionsOn()) return;
        v.setAlpha(0f);
        v.setTranslationY(dp(12));
        v.setScaleX(0.94f);
        v.setScaleY(0.94f);
        v.animate().alpha(1f).translationY(0f).scaleX(1f).scaleY(1f).setStartDelay(delay)
                .setDuration(200).setInterpolator(new DecelerateInterpolator(1.6f)).start();
    }

    private void hideKeyboard() {
        InputMethodManager imm = (InputMethodManager) getSystemService(INPUT_METHOD_SERVICE);
        if (imm != null && root != null) imm.hideSoftInputFromWindow(root.getWindowToken(), 0);
    }

    // ------------------------------------------------------------------ screens

    private void showLoading() {
        screen = SCREEN_LOADING;
        clearScreen();
        ProgressBar spinner = new ProgressBar(this);
        root.addView(spinner, new FrameLayout.LayoutParams(dp(48), dp(48), Gravity.CENTER));
    }

    private void showHome() {
        finishSwipe();
        screen = SCREEN_HOME;
        clearScreen();
        setLightBars(!isNight());

        PullScroll scroll = new PullScroll(this);
        scroll.setFillViewport(true);
        LinearLayout col = vertical();
        col.setPadding(dp(20), dp(16), dp(20), dp(16));
        scroll.addView(col);
        insets(col, true, true);

        String today = LocalDate.now().format(DateTimeFormatter.ofPattern("EEEE, MMMM d", Locale.getDefault()));
        TextView date = text(today.toUpperCase(Locale.getDefault()), 12, color(R.color.subtext));
        date.setLetterSpacing(0.08f);
        date.setTypeface(Fonts.bold());
        col.addView(date, matchWrap(0, dp(8)));

        // Title with the settings gear at the top right.
        LinearLayout titleRow = horizontal();
        titleRow.setGravity(Gravity.CENTER_VERTICAL);
        TextView title = text(getString(R.string.app_name), 32, color(R.color.text));
        title.setTypeface(Fonts.bold());
        titleRow.addView(title, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        ImageView gear = new ImageView(this);
        gear.setImageResource(R.drawable.ic_settings);
        gear.setImageTintList(ColorStateList.valueOf(color(R.color.text)));
        gear.setPadding(dp(10), dp(10), dp(10), dp(10));
        gear.setBackground(ripple(color(R.color.surface), dp(22), true));
        gear.setContentDescription("Settings");
        gear.setOnClickListener(v -> {
            bump(v);
            openSettings(true);
        });
        gear.setRotation(settingsPanel != null ? 90f : 0f);
        titleRow.addView(streakPill(), new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, dp(44)));
        titleRow.addView(new View(this), new LinearLayout.LayoutParams(dp(10), 1));
        titleRow.addView(gear, new LinearLayout.LayoutParams(dp(44), dp(44)));
        gearButton = gear;
        col.addView(titleRow, matchWrap(dp(2), dp(18)));

        // Verse of the day
        final int daily = dailyIndex();
        LinearLayout card = vertical();
        GradientDrawable cardBg = new GradientDrawable(GradientDrawable.Orientation.TL_BR,
                new int[]{color(R.color.accent_a), color(R.color.accent_b)});
        cardBg.setCornerRadius(dp(24));
        card.setBackground(cardBg);
        card.setPadding(dp(22), dp(20), dp(22), dp(18));

        TextView label = text("VERSE OF THE DAY", 12, 0xCCFFFFFF);
        label.setTypeface(Fonts.bold());
        label.setLetterSpacing(0.12f);
        card.addView(label, matchWrap(0, dp(12)));

        TextView verse = text(bible.text[daily], 21, Color.WHITE);
        verse.setTypeface(Fonts.serif());
        verse.setLineSpacing(0, 1.25f);
        card.addView(verse, matchWrap(0, dp(12)));

        TextView ref = text(bible.ref(daily), 15, Color.WHITE);
        ref.setTypeface(Fonts.bold());
        card.addView(ref, matchWrap(0, dp(16)));

        // Today's verse can be liked here too: with its heart, or a double tap anywhere on the card.
        final int dailyId = Likes.idOf(bible, daily);
        final ImageView like = new ImageView(this);
        final HeartDrawable heart = new HeartDrawable(Color.WHITE);
        like.setImageDrawable(heart);
        like.setPadding(dp(15), dp(8), dp(15), dp(8));
        like.setScaleType(ImageView.ScaleType.FIT_XY);
        like.setBackground(ripple(0x33FFFFFF, dp(20), false));
        boolean likedNow = likes.time(dailyId) != 0;
        heart.setOn(likedNow ? 1f : 0f);
        like.setSelected(likedNow);
        like.setContentDescription(likedNow ? "Unlike" : "Like");
        final TextView[] savedSub = new TextView[1];
        final java.util.function.Consumer<Boolean> likeDaily = on -> {
            if (on == (likes.time(dailyId) != 0)) return;
            if (on) likes.add(dailyId, System.currentTimeMillis());
            else likes.remove(dailyId);
            like.setSelected(on);
            like.setContentDescription(on ? "Unlike" : "Like");
            if (transitionsOn()) animateHeart(heart, on);
            else heart.setOn(on ? 1f : 0f);
            int c = likes.count();
            if (savedSub[0] != null) savedSub[0].setText(c == 0 ? "Double-tap a verse" : countOf(c));
        };
        like.setOnClickListener(v -> {
            bump(v);
            boolean on = likes.time(dailyId) == 0;
            if (on) v.performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP);
            likeDaily.accept(on);
        });
        // Wraps: with big text or a wide font, a button moves down whole rather than breaking its word.
        Flow buttons = new Flow(this, dp(8), dp(8));
        buttons.addView(pill("Read in context", 0x33FFFFFF, v -> openDaily()));
        buttons.addView(like, new ViewGroup.LayoutParams(dp(52), dp(37)));
        buttons.addView(pill("Share", 0x33FFFFFF, v -> share(daily)));
        card.addView(buttons);
        // In a frame, so the double-tap heart can rise from its corner and float above it.
        final FrameLayout cardFrame = new FrameLayout(this);
        cardFrame.setClipChildren(false);
        col.setClipChildren(false);
        col.setClipToPadding(false);
        cardFrame.addView(card, matchWrap(0, 0));
        final android.view.GestureDetector taps = new android.view.GestureDetector(this,
                new android.view.GestureDetector.SimpleOnGestureListener() {
                    @Override
                    public boolean onDown(MotionEvent e) {
                        return true;
                    }

                    @Override
                    public boolean onDoubleTap(MotionEvent e) {
                        card.performHapticFeedback(Build.VERSION.SDK_INT >= 30 ? HapticFeedbackConstants.CONFIRM
                                : HapticFeedbackConstants.LONG_PRESS);
                        popHeartIn(cardFrame, card.getRight() - dp(22) - dp(38), card.getTop() + dp(6) - dp(38), false);
                        likeDaily.accept(true); // like the feed: a double tap only ever likes
                        return true;
                    }
                });
        card.setOnTouchListener((v, e) -> {
            taps.onTouchEvent(e);
            return true;
        });
        col.addView(cardFrame, matchWrap(0, dp(20)));

        // Actions
        final int readPos = prefs.getInt("read_pos", -1);
        boolean started = readPos >= 0 && readPos < bible.count;
        col.addView(action(started ? "Continue reading" : "Start reading",
                started ? bible.ref(readPos) : "Genesis 1:1, one verse at a time",
                v -> showFeed(MODE_READ, started ? readPos : 0)), matchWrap(0, dp(10)));
        col.addView(progressTile(), matchWrap(0, dp(10)));
        homeShuffle = null;
        homeTopicsRow = action("Topics", topicsSubtitle(), v -> showTopics());
        col.addView(homeTopicsRow, matchWrap(0, dp(10)));
        int n = likes.count();
        // Saved verses and your notes, side by side.
        LinearLayout savedRow = action("Saved verses", n == 0 ? "Double-tap a verse" : countOf(n),
                v -> {
                    pendingSavedRow = -1;
                    savedQuery = "";
                    showSaved();
                });
        savedSub[0] = (TextView) savedRow.getChildAt(1);
        int notes = myNotes.count();
        LinearLayout notesRow = action("Your notes", notes == 0 ? "Tap the pencil" : noteCount(notes),
                v -> {
                    pendingNotesScroll = -1;
                    notesQuery = "";
                    showNotes();
                });
        LinearLayout pair = horizontal();
        pair.addView(savedRow, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.MATCH_PARENT, 1f));
        LinearLayout.LayoutParams nl = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.MATCH_PARENT, 1f);
        nl.leftMargin = dp(10);
        pair.addView(notesRow, nl);
        col.addView(pair, matchWrap(0, dp(10)));
        homePair = pair;

        View spacer = new View(this);
        col.addView(spacer, new LinearLayout.LayoutParams(1, 0, 1f));

        // At the bottom: keep swiping up to read today's verse in context (still part of Home).
        LinearLayout hint = vertical();
        hint.setGravity(Gravity.CENTER_HORIZONTAL);
        final TextView arrow = text("⌃", 22, color(R.color.accent_a));
        arrow.setGravity(Gravity.CENTER);
        hint.addView(arrow);
        final TextView hintText = text("Swipe up to read today’s verse in context", 13, color(R.color.subtext));
        hintText.setTypeface(Fonts.bold());
        hintText.setGravity(Gravity.CENTER);
        hint.addView(hintText);
        col.addView(hint, matchWrap(dp(28), 0));
        if (transitionsOn()) { // a gentle bob so it reads as "swipe me"
            ObjectAnimator bob = ObjectAnimator.ofFloat(arrow, View.TRANSLATION_Y, 0f, -dp(6));
            bob.setDuration(900);
            bob.setRepeatMode(ValueAnimator.REVERSE);
            bob.setRepeatCount(ValueAnimator.INFINITE);
            bob.setInterpolator(new AccelerateDecelerateInterpolator());
            bob.start();
            arrow.addOnAttachStateChangeListener(new View.OnAttachStateChangeListener() {
                @Override
                public void onViewAttachedToWindow(View v) {
                    if (!bob.isStarted()) bob.start();
                }

                @Override
                public void onViewDetachedFromWindow(View v) {
                    bob.cancel();
                }
            });
        }
        scroll.setTopListener(new PullScroll.TopListener() {
            @Override
            public void onTopProgress(float p) {
                if (swipe != null || tourPanel != null) return;
                if (spot == null) spot = makeSpot();
                spot.place(p);
            }

            @Override
            public void onTopRelease(boolean open) {
                if (spot == null) return;
                if (open) openSpot(true);
                else dropSpot();
            }
        });
        scroll.setListener(new PullScroll.Listener() {
            @Override
            public void onProgress(float p) {
                float c = Math.min(1f, p);
                hint.setScaleX(1f + 0.08f * c);
                hint.setScaleY(1f + 0.08f * c);
                arrow.setRotation(0f);
                hintText.setText(p >= 1f ? "Release to open today’s verse"
                        : "Swipe up to read today’s verse in context");
                hintText.setTextColor(p >= 1f ? color(R.color.text) : color(R.color.subtext));
            }

            @Override
            public void onPull() {
                openDaily();
            }
        });

        TextView footer = text(bible.title + " (" + bible.abbr + ") · Public domain · eBible.org", 12,
                color(R.color.subtext));
        footer.setGravity(Gravity.CENTER);
        col.addView(footer, matchWrap(dp(14), 0));

        root.addView(scroll, match());
        addStatusScrim();
        background.animateTo(gradient(daily)); // Colorful: Home wears today's verse's colours
        homeScroll = scroll;
        if (pendingHomeScroll > 0) { // coming back from a theme switch: keep the same spot
            final int y = pendingHomeScroll;
            pendingHomeScroll = 0;
            scroll.post(() -> scroll.scrollTo(0, y));
        }
        runTransition();
    }

    /** A soft fade behind the status bar so scrolled content doesn't run under the clock. */
    private void addStatusScrim() {
        FrameLayout scrim = new FrameLayout(this);
        scrim.setTag(SCRIM_TAG);
        scrim.setBackground(new GradientDrawable(GradientDrawable.Orientation.TOP_BOTTOM,
                new int[]{color(R.color.scrim_top), color(R.color.scrim_top) & 0x00FFFFFF}));
        scrim.setPadding(0, 0, 0, dp(14));
        insets(scrim, true, false);
        root.addView(scrim, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.TOP));
    }

    private void showFeed(int mode, int start) {
        finishSwipe();
        if (listFeed(mode) && listOf(mode).length == 0) {
            showListPage(mode);
            return;
        }
        screen = SCREEN_FEED;
        feedMode = mode;
        clearScreen();

        final int[] list = listFeed(mode) ? listOf(mode) : null;
        final int n = list != null ? list.length : bible.count;
        // Each feed keeps its own place; today's-verse reading never touches "Continue reading".
        final String posKey = new String[]{"read_pos", "shuffle_pos", "daily_pos", "saved_pos", "linked_pos",
                "topic_pos", "noted_pos"}[mode];
        final String partKey = new String[]{"read_part", "shuffle_part", "daily_part", "saved_part", "linked_part",
                "topic_part", "noted_part"}[mode];
        if (mode == MODE_SHUFFLE) ensureShuffle();
        final ShuffleFeed sh = shuffle;
        // The verse at each place of this feed, and the places it runs between (Shuffle never ends).
        final IntUnaryOperator order = mode == MODE_SHUFFLE ? sh::at
                : list != null ? place -> list[place] : IntUnaryOperator.identity();
        final int firstPlace = mode == MODE_SHUFFLE ? sh.first() : 0;
        final int lastPlace = mode == MODE_SHUFFLE ? Integer.MAX_VALUE : n - 1;

        final int bgStyle = prefs.getInt("bg_style", BG_COLORFUL);
        applyFeedStyle(bgStyle);
        setLightBars(fLightBars);

        // Measure verses at the exact width the verse text will have inside its box.
        feedWidth = root.getWidth() > 0 ? root.getWidth() : getResources().getDisplayMetrics().widthPixels;
        int textWidth = feedWidth - 2 * dp(BOX_MARGIN_DP) - 2 * dp(BOX_PAD_DP);
        final Paginator pag = new Paginator(bible.text, new TextPaint(verseText().getPaint()), textWidth, Fonts.lines(prefs));
        paginator = pag;

        int seq = start >= 0 ? start : prefs.getInt(posKey, 0);
        seq = Math.max(firstPlace, Math.min(mode == MODE_SHUFFLE ? sh.seen() : lastPlace, seq));
        int part = start >= 0 ? 0 : prefs.getInt(partKey, 0);
        part = Math.max(0, Math.min(pag.parts(verseAt(order, seq)) - 1, part));
        prefs.edit().putInt(posKey, seq).putInt(partKey, part).apply();
        if (mode == MODE_SHUFFLE) saveShuffle(seq);

        // The shared background carries on behind the feed; ease it into this verse's colours.
        background.startSegment();
        background.animateTo(gradient(verseAt(order, seq)));

        final VersePager pager = new VersePager(this);
        this.pager = pager;
        pager.setAdapter(new VersePager.Adapter() {
            @Override
            public View create(ViewGroup parent) {
                return createPage();
            }

            @Override
            public void bind(View page, long key) {
                bindPage(page, verseAt(order, seqOf(key)), partOf(key), mode);
            }

            @Override
            public long next(long key) {
                int s = seqOf(key), p = partOf(key);
                if (p + 1 < pag.parts(verseAt(order, s))) return key + 1;
                return s < lastPlace ? key(s + 1, 0) : VersePager.NONE;
            }

            @Override
            public long prev(long key) {
                int s = seqOf(key), p = partOf(key);
                if (p > 0) return key - 1;
                return s > firstPlace ? key(s - 1, pag.parts(verseAt(order, s - 1)) - 1) : VersePager.NONE;
            }

            @Override
            public void onOffset(View page, float offset) {
                PageHolder h = (PageHolder) page.getTag();
                if (swipe != null && swipe.arriving == h) return; // it appears as it's swiped in
                if (h.intro != null) {
                    // Let the opening animation run unless the user starts swiping.
                    if (Math.abs(offset) < 0.001f) return;
                    h.intro.cancel();
                    h.intro = null;
                }
                applyReveal(h, 1f - Math.min(1f, Math.abs(offset)));
            }
        }, key(seq, part));
        pager.setListener(new VersePager.Listener() {
            @Override
            public void onPageChanged(long k) {
                prefs.edit().putInt(posKey, seqOf(k)).putInt(partKey, partOf(k)).apply();
                if (mode == MODE_SHUFFLE) {
                    sh.reached(seqOf(k));
                    saveShuffle(seqOf(k));
                }
                setCounter(verseAt(order, seqOf(k)), true);
                if (swipe == null) {
                    progress.mark(bible, verseAt(order, seqOf(k)));
                    if (partOf(k) == 0) topicViews.saw(bible, verseAt(order, seqOf(k)));
                }
            }

            @Override
            public void onScroll(long from, long to, float t, float travel) {
                int[] a = gradient(verseAt(order, seqOf(from)));
                int[] b = to == VersePager.NONE ? a : gradient(verseAt(order, seqOf(to)));
                background.update(a, b, t, travel);
            }

            @Override
            public boolean onHold(float x, float y) {
                PageHolder h = (PageHolder) pager.currentPage().getTag();
                if (h == null || h.box == null || noteEditor != null || comparePanel != null) return false;
                int[] at = new int[2], me = new int[2];
                h.box.getLocationInWindow(at);
                pager.getLocationInWindow(me);
                float bx = x + me[0] - at[0], by = y + me[1] - at[1];
                if (bx < 0 || by < 0 || bx > h.box.getWidth() || by > h.box.getHeight()) return false; // only on the verse
                if (!h.notesWait) toggleNotes(h); // opens the notes, or closes them if they're open
                return true;
            }

            @Override
            public void onDoubleTap(float x, float y) {
                PageHolder h = (PageHolder) pager.currentPage().getTag();
                pager.performHapticFeedback(Build.VERSION.SDK_INT >= 30 ? HapticFeedbackConstants.CONFIRM
                        : HapticFeedbackConstants.LONG_PRESS);
                popHeart((FrameLayout) pager.currentPage(), h);
                setLiked(h, true); // like TikTok: a double tap only ever likes
            }
        });
        root.addView(pager, match());
        // A verse counts as read once it's on screen; not while the screen is only peeked at in a swipe.
        feedSeen = () -> {
            int at = verseAt(order, seqOf(pager.currentKey()));
            progress.mark(bible, at);
            topicViews.saw(bible, at);
        };
        if (swipe == null) feedSeen.run();
        if (swipe == null) {
            playIntro(pager.currentPage());
        } else if (transitionsOn()) {
            swipe.arriving = (PageHolder) pager.currentPage().getTag();
            applyReveal(swipe.arriving, 0f);
        }

        // "verse x/N" in a glass pill, fixed at the top while the verses scroll past; it ticks over
        // when the verse changes. Tagged so it also stays put when you switch Read/Shuffle/Home.
        FrameLayout top = new FrameLayout(this);
        top.setTag(BAR_TAG);
        top.setPadding(0, dp(10), 0, 0);
        insets(top, true, false);
        counter = counterText();
        GradientDrawable glass = new GradientDrawable();
        glass.setColor(fPill);
        glass.setCornerRadius(dp(18));
        glass.setStroke(Math.max(1, dp(1) / 2 + 1), fLightBars ? 0x14000000 : 0x1FFFFFFF);
        counter.setBackground(glass);
        counter.setTextColor(fText);
        counter.setPadding(dp(16), dp(8), dp(16), dp(8));
        top.addView(counter, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT,
                ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.CENTER_HORIZONTAL));
        root.addView(top, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.TOP));
        setCounter(verseAt(order, seq), false);
        runTransition();
    }

    private TextView counterText() {
        TextView t = text("", 14, fSub);
        t.setTypeface(Fonts.bold());
        t.setLetterSpacing(0.04f);
        t.setGravity(Gravity.CENTER);
        t.setFontFeatureSettings("tnum"); // equal-width digits, so numbers don't shift sideways
        return t;
    }

    /**
     * Shows "verse x/N" for verse index {@code idx}. The text simply changes in place (no fade or
     * motion, so it never flickers while scrolling), and the pill is sized for the widest number
     * in the chapter so it doesn't change width as you go from verse 9 to 10.
     */
    private void setCounter(int idx, boolean animate) {
        if (counter == null) return;
        int last = bible.lastVerseNumber(bible.book[idx], bible.chapter[idx]);
        String s = "verse " + bible.verse[idx] + "/" + last;
        if (s.contentEquals(counter.getText())) return; // same verse (e.g. its second half)
        String widest = "verse " + String.valueOf(last).replaceAll("\\d", "8") + "/" + last;
        int min = (int) Math.ceil(counter.getPaint().measureText(widest))
                + counter.getPaddingLeft() + counter.getPaddingRight();
        if (counter.getMinWidth() != min) counter.setMinWidth(min);
        counter.setText(s);
    }

    // ------------------------------------------------------------------ bottom bar

    private static final int TAB_HOME = 0;
    private static final int TAB_READ = 1;
    private static final int TAB_SHUFFLE = 2;
    private static final int TAB_GOTO = 3;
    private static final String[] TAB_LABELS = {"Home", "Read", "Shuffle", "Search"};
    private static final int[] TAB_ICONS = {R.drawable.ic_home, R.drawable.ic_read, R.drawable.ic_shuffle,
            R.drawable.ic_search};

    private int navBarHeight() {
        return dp(73);
    }

    /**
     * The universal bottom bar (Home, Read, Shuffle, Search). It lives outside the screen content,
     * so it stays put while screens slide underneath it.
     */
    private void buildNavBar(FrameLayout frame) {
        BlurBar bar = new BlurBar(this);
        bar.setBehind(background, root);
        bar.clip(root);
        LinearLayout row = horizontal();
        for (int i = 0; i < TAB_LABELS.length; i++) {
            final int tab = i;
            LinearLayout cell = vertical();
            cell.setGravity(Gravity.CENTER);
            cell.setBackground(ripple(Color.TRANSPARENT, dp(20), false));
            // Icons only; the name stays as the content description for screen readers.
            cell.setContentDescription(TAB_LABELS[i]);
            ImageView icon = new ImageView(this);
            icon.setImageResource(TAB_ICONS[i]);
            cell.addView(icon, new LinearLayout.LayoutParams(dp(36), dp(36)));
            cell.setOnClickListener(v -> {
                bump(icon);
                onTab(tab);
            });
            row.addView(cell, new LinearLayout.LayoutParams(0, navBarHeight(), 1f));
            navIcons[i] = icon;
        }
        bar.addView(row, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT));

        navHairline = new View(this);
        bar.addView(navHairline, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT,
                Math.max(1, dp(1) / 2 + 1), Gravity.TOP));

        // A short glowing bar that glides to the active tab.
        navIndicator = new View(this);
        GradientDrawable ind = new GradientDrawable(GradientDrawable.Orientation.LEFT_RIGHT,
                new int[]{color(R.color.accent_a), color(R.color.accent_b)});
        ind.setCornerRadius(dp(2));
        navIndicator.setBackground(ind);
        FrameLayout.LayoutParams ilp = new FrameLayout.LayoutParams(dp(32), dp(4), Gravity.TOP | Gravity.START);
        ilp.topMargin = dp(3);
        bar.addView(navIndicator, ilp);

        frame.addView(bar, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.BOTTOM));
        navBar = bar;
        bar.addOnLayoutChangeListener((v, l, t, r, b, ol, ot, or, ob) -> {
            if (r - l != or - ol) placeIndicator(false);
        });
    }

    private int currentTab() {
        switch (screen) {
            case SCREEN_FEED:
                int m = feedMode == MODE_LINKED ? linkedFrom : feedMode;
                return m == MODE_SHUFFLE ? TAB_SHUFFLE : m == MODE_READ ? TAB_READ : TAB_HOME;
            case SCREEN_BOOKS:
            case SCREEN_CHAPTERS:
            case SCREEN_VERSES:
                return TAB_GOTO;
            default:
                return TAB_HOME;
        }
    }

    private void onTab(int tab) {
        finishSwipe();
        if (bible == null) return;
        int cur = currentTab();
        if (tab == cur) { // tapping the active tab again
            if (screen == SCREEN_FEED && feedMode == MODE_LINKED) leaveLinked(); // back to the note's feed
            else if (tab == TAB_HOME) {
                if (screen == SCREEN_FEED && feedMode == MODE_DAILY) leaveDaily(false);
                else if (screen != SCREEN_HOME) {
                    navDir = -1;
                    showHome();
                }
                else if (homeScroll != null) homeScroll.smoothScrollTo(0, 0);
            }
            return;
        }
        openTab(tab, tab > cur ? 1 : -1); // slide the way the tabs are laid out
    }

    private void openTab(int tab, int dir) {
        navDir = dir;
        navKeepBar = screen == SCREEN_FEED && (tab == TAB_READ || tab == TAB_SHUFFLE);
        switch (tab) {
            case TAB_HOME:
                showHome();
                break;
            case TAB_READ:
                showFeed(MODE_READ, -1);
                break;
            case TAB_SHUFFLE:
                showFeed(MODE_SHUFFLE, -1);
                break;
            default:
                browseReturn = screen == SCREEN_FEED ? SCREEN_FEED : SCREEN_HOME;
                showBooks();
        }
    }

    // ------------------------------------------------------------------ swiping between tabs

    private static final float SWIPE_DISTANCE = 0.3f; // of the width, when let go without a flick
    private static final float SWIPE_FLING_DP = 250f; // per second

    /**
     * A sideways swipe under way. The next screen is built when it starts, beside the one on screen,
     * and both follow the finger like pages on a strip; letting go early puts everything back.
     */
    private final class Swipe {
        final int dir; // 1 = toward the next tab
        final int fromTab = currentTab();
        final boolean back; // from Saved verses and its feed there's no tab to the left: a step back
        final boolean real; // false at the ends, where there is nothing to swipe to
        final List<View> old = new ArrayList<>(), fresh = new ArrayList<>();
        View oldBar, newBar; // the verse counter, if it stays put (between two feeds)
        View oldScrim, newScrim; // the status bar's fade doesn't slide: its edge would show
        PageHolder arriving; // a feed's first verse, which appears as it's swiped in
        boolean keepBar, committed;
        float x, rubber;
        ValueAnimator settle;

        // How everything was, for putting it back
        final int screen0 = screen, feedMode0 = feedMode, browseBook0 = browseBook, browseReturn0 = browseReturn;
        final int shown0 = shownScreen, savedRow0 = pendingSavedRow, savedTop0 = pendingSavedTop, width0 = feedWidth;
        final int[] savedOrder0 = savedOrder;
        final VersePager pager0 = pager;
        final Runnable feedSeen0 = feedSeen;
        final ListView savedList0 = savedList;
        final ScrollView homeScroll0 = homeScroll;
        final TextView homeShuffle0 = homeShuffle, counter0 = counter;
        final ImageView gear0 = gearButton;
        final Paginator paginator0 = paginator;
        final List<InsetTarget> insets0 = new ArrayList<>(insetTargets);
        final boolean startedReading = prefs.contains("read_pos");

        Swipe(int dir) {
            this.dir = dir;
            back = dir < 0 && (homePage() || screen == SCREEN_FEED && (listFeed(feedMode) || feedMode == MODE_LINKED));
            int tab = fromTab + dir;
            real = back || tab >= 0 && tab < TAB_LABELS.length;
        }

        void restore() {
            screen = screen0;
            feedMode = feedMode0;
            browseBook = browseBook0;
            browseReturn = browseReturn0;
            shownScreen = shown0;
            pendingSavedRow = savedRow0;
            pendingSavedTop = savedTop0;
            feedWidth = width0;
            savedOrder = savedOrder0;
            pager = pager0;
            feedSeen = feedSeen0;
            savedList = savedList0;
            homeScroll = homeScroll0;
            homeShuffle = homeShuffle0;
            counter = counter0;
            gearButton = gear0;
            paginator = paginator0;
            insetTargets.clear();
            insetTargets.addAll(insets0);
            for (InsetTarget t : insetTargets) applyInset(t);
            // Looking at Read without going there isn't starting to read.
            if (!startedReading) prefs.edit().remove("read_pos").remove("read_part").apply();
        }
    }

    private Swipe swipe;

    private boolean swipeAllowed(float x, float y) {
        if (bible == null || screen == SCREEN_LOADING || spot != null || filterPanel != null || coverView != null) return false;
        View typing = getCurrentFocus();
        if (typing instanceof EditText) { // dragging inside the search box moves its cursor
            Rect r = new Rect();
            int[] at = new int[2];
            root.getLocationInWindow(at);
            if (typing.getGlobalVisibleRect(r) && r.contains((int) x + at[0], (int) y + at[1])) return false;
        }
        if (screen == SCREEN_SETTINGS && onSlider(root, x, y)) return false; // a slider takes sideways drags
        return root.getWidth() > 0;
    }

    /** Whether (x, y) in root is on a slider (Settings' sizes, speeds and colours). */
    private boolean onSlider(ViewGroup g, float x, float y) {
        int[] at = new int[2], me = new int[2];
        root.getLocationInWindow(me);
        for (int i = 0; i < g.getChildCount(); i++) {
            View v = g.getChildAt(i);
            if (v.getVisibility() != View.VISIBLE) continue;
            if (v instanceof SeekBar) {
                v.getLocationInWindow(at);
                float lx = x + me[0] - at[0], ly = y + me[1] - at[1];
                if (lx >= 0 && ly >= -dp(8) && lx <= v.getWidth() && ly <= v.getHeight() + dp(8)) return true;
            } else if (v instanceof ViewGroup && onSlider((ViewGroup) v, x, y)) return true;
        }
        return false;
    }

    private void startSwipe(int dir) {
        finishSwipe();
        if (outgoing != null) { // a screen was still sliding: straight to where it was going
            outgoing.animate().cancel();
            root.removeView(outgoing);
            outgoing = null;
        }
        Swipe s = new Swipe(dir);
        for (int i = 0; i < root.getChildCount(); i++) {
            View v = root.getChildAt(i);
            v.animate().cancel();
            v.setTranslationX(0f);
            v.setTranslationY(0f);
            v.setAlpha(1f);
            s.old.add(v);
            if (v.getTag() == SCRIM_TAG) s.oldScrim = v;
        }
        swipe = s;
        if (!s.real) return;
        background.hold();
        if (s.back) {
            navDir = dir;
            if (screen == SCREEN_FEED && feedMode == MODE_LINKED) {
                navKeepBar = true;
                showFeed(linkedFrom, -1);
            } else if (screen == SCREEN_FEED) showSaved();
            else showHome();
        } else {
            openTab(s.fromTab + dir, dir);
        }
    }

    /** The next screen's views are in place (called by runTransition while swiping). */
    private void placeSwipe() {
        Swipe s = swipe;
        s.keepBar = navKeepBar;
        navDir = 1;
        navKeepBar = false;
        navVertical = false;
        for (int i = 0; i < root.getChildCount(); i++) {
            View v = root.getChildAt(i);
            if (!s.old.contains(v)) s.fresh.add(v);
        }
        for (View v : s.fresh) if (v.getTag() == SCRIM_TAG) s.newScrim = v;
        if (s.keepBar) {
            for (View v : s.old) if (v.getTag() == BAR_TAG) s.oldBar = v;
            for (View v : s.fresh) if (v.getTag() == BAR_TAG) s.newBar = v;
        }
        layoutSwipe();
    }

    private void moveSwipe(float dx) {
        Swipe s = swipe;
        if (s == null || s.settle != null) return;
        float w = root.getWidth();
        if (s.real) {
            s.x = s.dir > 0 ? Math.max(-w, Math.min(0, dx)) : Math.max(0, Math.min(w, dx));
        } else { // rubber band: pulls less and less
            float d = s.dir > 0 ? Math.min(0, dx) : Math.max(0, dx);
            s.x = Math.signum(d) * w * 0.22f * (1f - 1f / (1f + Math.abs(d) / w * 1.6f));
        }
        layoutSwipe();
    }

    private void layoutSwipe() {
        Swipe s = swipe;
        float w = root.getWidth(), p = w > 0 ? Math.min(1f, Math.abs(s.x) / w) : 0f;
        boolean swapped = p > 0.5f; // the counter changes halfway
        for (View v : s.old) {
            if (v == s.oldBar) v.setVisibility(swapped ? View.INVISIBLE : View.VISIBLE);
            else if (v == s.oldScrim) v.setAlpha(s.newScrim != null || !s.real ? 1f : 1f - p);
            else v.setTranslationX(s.x);
        }
        for (View v : s.fresh) {
            if (v == s.newBar) v.setVisibility(swapped ? View.VISIBLE : View.INVISIBLE);
            else if (v == s.newScrim) v.setAlpha(s.oldScrim != null ? 0f : p);
            else v.setTranslationX(s.x + s.dir * w);
        }
        if (!s.real) return;
        if (s.arriving != null) applyReveal(s.arriving, p);
        background.drag(p);
        if (!s.back && !s.committed && navBar.getWidth() > 0 && s.settle == null) {
            navIndicator.animate().cancel();
            float cell = navBar.getWidth() / (float) navIcons.length;
            navIndicator.setTranslationX(cell * (s.fromTab + s.dir * p) + (cell - dp(32)) / 2f);
        }
    }

    private void endSwipe(float vx, boolean canceled) {
        final Swipe s = swipe;
        if (s == null || s.settle != null) return;
        float w = root.getWidth(), p = w > 0 ? Math.abs(s.x) / w : 0f;
        float fling = SWIPE_FLING_DP * getResources().getDisplayMetrics().density;
        boolean go = p > SWIPE_DISTANCE;
        float speed = 0;
        if (Math.abs(vx) > fling) {
            go = vx < 0 == s.dir > 0 && p > 0; // a flick onward, or back again
            speed = Math.abs(vx);
        }
        s.committed = go && s.real && !canceled;
        final float from = s.x, to = s.committed ? -s.dir * w : 0f;
        if (s.real) {
            if (s.committed) {
                root.performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK);
                updateNavBar();
            } else {
                placeIndicator(true);
            }
        }
        float dist = Math.abs(to - from);
        long ms = speed > 0 && s.committed ? (long) (3f * dist / speed * 1000f) : (long) (160 + 120 * (w > 0 ? dist / w : 0));
        s.settle = ValueAnimator.ofFloat(from, to);
        s.settle.setDuration(Math.max(130, Math.min(280, ms)));
        s.settle.setInterpolator(new DecelerateInterpolator(1.5f));
        s.settle.addUpdateListener(a -> {
            s.x = (float) a.getAnimatedValue();
            layoutSwipe();
        });
        s.settle.addListener(new AnimatorListenerAdapter() {
            @Override
            public void onAnimationEnd(Animator a) {
                swipeDone(s);
            }
        });
        s.settle.start();
    }

    private void swipeDone(Swipe s) {
        if (swipe != s) return;
        s.x = s.committed ? -s.dir * root.getWidth() : 0f;
        layoutSwipe();
        swipe = null;
        for (View v : s.committed ? s.old : s.fresh) root.removeView(v);
        for (View v : s.committed ? s.fresh : s.old) {
            v.setTranslationX(0f);
            v.setAlpha(1f);
            v.setVisibility(View.VISIBLE);
        }
        if (!s.real) return;
        if (!s.committed) s.restore();
        else if (screen == SCREEN_FEED && feedSeen != null) feedSeen.run();
        else if (screen == SCREEN_BOOKS && booksSearch != null) booksSearch.focus();
        background.release(s.committed);
    }

    /** Ends a swipe at once: to where it was going, or back if the finger was still down. */
    private void finishSwipe() {
        final Swipe s = swipe;
        if (s == null || s.real && s.fresh.isEmpty()) return; // none, or it's being built right now
        if (s.settle != null) {
            s.settle.end();
        } else {
            swipeDone(s);
            placeIndicator(true);
        }
    }

    /** Restyles the bottom bar for the current screen and glides its indicator to the active tab. */
    private void updateNavBar() {
        if (navBar == null) return;
        // Frosted glass on every screen, light or dark to match the theme.
        boolean night = isNight();
        navBar.setTint(night ? 0x800E0F12 : 0x8CF4F5F7, night ? 0xD90E0F12 : 0xE8F4F5F7);
        int line = night ? 0x1FFFFFFF : 0x14000000;
        int on = color(R.color.text);
        int off = color(R.color.subtext);
        navHairline.setBackgroundColor(line);
        int active = currentTab();
        for (int i = 0; i < navIcons.length; i++) {
            boolean a = i == active;
            navIcons[i].setImageTintList(ColorStateList.valueOf(a ? on : off));
        }
        boolean changed = active != navActive;
        if (changed && navActive == TAB_GOTO) clearFilter(); // left the Search tab
        navActive = active;
        if (changed && transitionsOn() && navIndicator.getWidth() > 0) {
            ImageView icon = navIcons[active];
            icon.setScaleX(0.8f);
            icon.setScaleY(0.8f);
            icon.animate().scaleX(1f).scaleY(1f).setDuration(260)
                    .setInterpolator(new OvershootInterpolator(2.5f)).start();
        }
        placeIndicator(changed);
    }

    private void placeIndicator(boolean animate) {
        if (navBar == null || navActive < 0) return;
        int w = navBar.getWidth();
        if (w == 0) {
            navBar.post(() -> placeIndicator(false));
            return;
        }
        float cell = w / (float) navIcons.length;
        float x = cell * navActive + (cell - dp(32)) / 2f;
        if (animate && transitionsOn()) {
            navIndicator.animate().translationX(x).setDuration(280)
                    .setInterpolator(new PathInterpolator(0.3f, 0f, 0.1f, 1f)).start();
        } else {
            navIndicator.setTranslationX(x);
        }
    }

    /** Hides the bar while the keyboard is up (it would otherwise ride on top of it). */
    private void showNavBar(boolean show) {
        if (navBar == null || (navBar.getVisibility() == View.VISIBLE) == show) return;
        navBar.setVisibility(show ? View.VISIBLE : View.GONE);
    }

    // ------------------------------------------------------------------ daily verse in context

    /** From the home page, slide up into a feed that starts at today's verse. */
    private void openDaily() {
        navVertical = true;
        navDir = 1;
        showFeed(MODE_DAILY, dailyIndex());
    }

    /** Back down to the home page (to its bottom, where the swipe started, or to its top). */
    private void leaveDaily(boolean toBottom) {
        navVertical = true;
        navDir = -1;
        pendingHomeScroll = toBottom ? 1_000_000 : 0;
        showHome();
    }

    /** When the feed opens, the first verse's words appear one after another. */
    private void playIntro(View page) {
        final PageHolder h = (PageHolder) page.getTag();
        if (h.reveal == null || !ValueAnimator.areAnimatorsEnabled()) return;
        applyReveal(h, 0f);
        // 0-165 ms the box lands; 165-470 ms the words pour in; 300-500 ms the buttons rise.
        final ValueAnimator va = ValueAnimator.ofFloat(0f, 1f);
        va.setDuration(INTRO_MS);
        va.setInterpolator(new LinearInterpolator()); // easing is applied per element
        va.addUpdateListener(a -> {
            if (h.intro == va) applyReveal(h, (float) a.getAnimatedValue());
        });
        va.addListener(new AnimatorListenerAdapter() {
            @Override
            public void onAnimationEnd(Animator a) {
                if (h.intro == va) h.intro = null;
            }
        });
        h.intro = va;
        va.start();
    }

    /**
     * Shows a page's content at arrival progress {@code r} (0 = hidden, 1 = settled). The same
     * curve runs backwards as a page leaves, so buttons go first, then words, then the box.
     */
    private void applyReveal(PageHolder h, float r) {
        r = clamp01(r);
        if (r == h.shown) return;
        h.shown = r;
        float box = easeOut(clamp01(r / BOX_END));
        h.box.setAlpha(box);
        float s = 0.92f + 0.08f * box;
        h.box.setScaleX(s);
        h.box.setScaleY(s);
        h.box.setTranslationY((1f - box) * dp(24));
        if (h.reveal != null && h.reveal.set((r - WORDS_START) / (WORDS_END - WORDS_START))) {
            h.verse.invalidate();
        }
        float btn = easeOut(clamp01((r - BUTTONS_START) / (BUTTONS_END - BUTTONS_START)));
        h.actions.setAlpha(btn);
        h.actions.setTranslationY((1f - btn) * dp(10));
    }

    private static float clamp01(float v) {
        return Math.max(0f, Math.min(1f, v));
    }

    private static float easeOut(float t) {
        float u = 1f - t;
        return 1f - u * u * u;
    }

    /** Colours for the feed's text, verse box, and buttons, to suit the chosen background. */
    private void applyFeedStyle(int bgStyle) {
        if (bgStyle == BG_BLUR_LIGHT || (bgStyle == BG_CUSTOM && lightLook(prefs))) {
            fText = 0xFF1D2025;
            fSub = 0x991D2025;
            fBoxFill = 0xA6FFFFFF;
            fBoxStroke = 0x1F000000;
            fPill = 0x12000000;
            fLightBars = true;
        } else if (bgStyle == BG_BLUR_DARK) {
            fText = Color.WHITE;
            fSub = 0x99FFFFFF;
            fBoxFill = 0x14FFFFFF;
            fBoxStroke = 0x26FFFFFF;
            fPill = 0x1FFFFFFF;
            fLightBars = false;
        } else {
            fText = Color.WHITE;
            fSub = 0xB3FFFFFF;
            fBoxFill = 0x1FFFFFFF;
            fBoxStroke = 0x40FFFFFF;
            fPill = 0x26FFFFFF;
            fLightBars = false;
        }
    }

    /** The verse text view; {@link Paginator} measures with the same settings. */
    private TextView verseText() {
        TextView t = text("", VERSE_SP, fText);
        t.setTypeface(Fonts.serif());
        t.setLineSpacing(0, 1.28f);
        t.setBreakStrategy(Layout.BREAK_STRATEGY_SIMPLE);
        t.setHyphenationFrequency(Layout.HYPHENATION_FREQUENCY_NONE);
        return t;
    }

    private View createPage() {
        FrameLayout page = new FrameLayout(this);
        LinearLayout col = vertical();
        col.setGravity(Gravity.CENTER_HORIZONTAL);
        col.setPadding(0, dp(72), 0, dp(20));
        insets(col, true, true);
        col.addView(new View(this), new LinearLayout.LayoutParams(1, 0, 1f));

        PageHolder h = new PageHolder();
        LinearLayout box = vertical();
        GradientDrawable boxBg = new GradientDrawable();
        boxBg.setColor(fBoxFill);
        boxBg.setCornerRadius(dp(26));
        boxBg.setStroke(Math.max(1, dp(1)), fBoxStroke);
        box.setBackground(boxBg);
        box.setPadding(dp(BOX_PAD_DP), dp(20), dp(BOX_PAD_DP), dp(22));

        h.ref = text("", 12, fSub);
        h.ref.setTypeface(Fonts.bold());
        h.ref.setLetterSpacing(0.12f);
        h.ref.setAllCaps(true);
        box.addView(h.ref, matchWrap(0, dp(4)));

        h.verse = verseText();
        box.addView(h.verse, matchWrap(0, 0));

        h.dots = text("", 11, fSub);
        h.dots.setLetterSpacing(0.25f);
        box.addView(h.dots, matchWrap(dp(14), 0));

        LinearLayout.LayoutParams blp = matchWrap(0, 0);
        blp.leftMargin = dp(BOX_MARGIN_DP);
        blp.rightMargin = dp(BOX_MARGIN_DP);
        col.addView(box, blp);
        h.box = box;

        Flow actions = new Flow(this, dp(8), dp(8));
        actions.setCentered(true);
        actions.setPadding(dp(12), 0, dp(12), 0);
        h.actions = actions;
        h.context = pill("Read in context", fPill, fText, null);
        actions.addView(h.context);
        // The round buttons stay together: when the row is too narrow, "Read in context" takes a line
        // of its own.
        LinearLayout icons = horizontal();
        icons.setGravity(Gravity.CENTER_VERTICAL);
        actions.addView(icons);
        h.like = new ImageView(this);
        h.heart = new HeartDrawable(fText);
        h.like.setImageDrawable(h.heart);
        h.like.setPadding(dp(15), dp(8), dp(15), dp(8));
        h.like.setScaleType(ImageView.ScaleType.FIT_XY);
        h.like.setBackground(ripple(fPill, dp(20), false));
        h.like.setOnClickListener(v -> {
            bump(v);
            boolean on = likes.time(h.verseId) == 0;
            if (on) v.performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP);
            setLiked(h, on);
        });
        icons.addView(h.like, new LinearLayout.LayoutParams(dp(52), dp(37)));
        // Your note on this verse.
        h.writeGap = new View(this);
        FrameLayout write = new FrameLayout(this);
        ImageView writeIcon = new ImageView(this);
        writeIcon.setImageResource(R.drawable.ic_note);
        writeIcon.setImageTintList(ColorStateList.valueOf(fText));
        writeIcon.setPadding(dp(8), dp(8), dp(8), dp(8));
        write.addView(writeIcon, match());
        h.writeBg = new GradientDrawable();
        h.writeBg.setColor(fPill);
        h.writeBg.setCornerRadius(dp(20));
        GradientDrawable writeMask = new GradientDrawable();
        writeMask.setColor(Color.WHITE);
        writeMask.setCornerRadius(dp(20));
        write.setBackground(new RippleDrawable(ColorStateList.valueOf(0x33808080), h.writeBg, writeMask));
        GradientDrawable dotBg = new GradientDrawable();
        dotBg.setShape(GradientDrawable.OVAL);
        dotBg.setColor(fText);
        View dot = new View(this);
        dot.setBackground(dotBg);
        FrameLayout.LayoutParams dlp = new FrameLayout.LayoutParams(dp(7), dp(7), Gravity.TOP | Gravity.RIGHT);
        dlp.topMargin = dp(5);
        dlp.rightMargin = dp(5);
        write.addView(dot, dlp);
        dot.setScaleX(0f);
        dot.setScaleY(0f);
        write.setOnClickListener(v -> {
            bump(v);
            openNoteEditor(h);
        });
        h.write = write;
        h.writeIcon = writeIcon;
        h.writeDot = dot;
        icons.addView(write, iconLp());
        // Notes on this verse: they open inside the box, below the verse.
        ImageView info = new ImageView(this);
        info.setImageResource(R.drawable.ic_info);
        info.setImageTintList(ColorStateList.valueOf(fText));
        info.setPadding(dp(8), dp(8), dp(8), dp(8));
        h.infoBg = new GradientDrawable();
        h.infoBg.setColor(fPill);
        h.infoBg.setCornerRadius(dp(20));
        GradientDrawable infoMask = new GradientDrawable();
        infoMask.setColor(Color.WHITE);
        infoMask.setCornerRadius(dp(20));
        info.setBackground(new RippleDrawable(ColorStateList.valueOf(0x33808080), h.infoBg, infoMask));
        info.setContentDescription("Notes");
        if (Build.VERSION.SDK_INT >= 30) info.setStateDescription("Closed");
        info.setOnClickListener(v -> {
            bump(v);
            toggleNotes(h);
        });
        h.info = info;
        icons.addView(info, iconLp());
        // Share, then both translations of this verse on a card, at the far right.
        h.share = iconPill(R.drawable.ic_share, "Share");
        icons.addView(h.share, iconLp());
        h.cmp = iconPill(R.drawable.ic_compare, "Compare translations");
        h.cmp.setOnClickListener(v -> {
            bump(v);
            openCompare(h);
        });
        icons.addView(h.cmp, iconLp());
        col.addView(actions, matchWrap(dp(18), 0));

        col.addView(new View(this), new LinearLayout.LayoutParams(1, 0, 1f));


        page.addView(col, match());
        page.setTag(h);
        h.page = page;
        return page;
    }

    private void bindPage(View page, int idx, int part, int mode) {
        PageHolder h = (PageHolder) page.getTag();
        int parts = paginator.parts(idx);
        h.binds++;
        if (h.notes != null) closeNotes(h, false);
        if (h.notesWait) {
            h.notesWait = false;
            setInfoOn(h, false, false);
        }
        h.idx = idx;
        h.ref.setText(bible.ref(idx));
        if (h.intro != null) {
            h.intro.cancel();
            h.intro = null;
        }
        h.reveal = new WordReveal(paginator.chunk(idx, part));
        h.verse.setText(h.reveal.text, TextView.BufferType.SPANNABLE);
        h.shown = -1f; // force the next applyReveal to restyle the new words
        if (parts > 1) {
            StringBuilder dots = new StringBuilder();
            for (int i = 0; i < parts; i++) dots.append(i == part ? '●' : '○');
            h.dots.setText(dots);
            h.dots.setVisibility(View.VISIBLE);
        } else {
            h.dots.setVisibility(View.GONE);
        }
        h.verseId = Likes.idOf(bible, idx);
        FrameLayout frame = (FrameLayout) page;
        while (frame.getChildCount() > 1) frame.removeViewAt(1); // a heart from the last verse shown here
        showLiked(h, likes.time(h.verseId) != 0, false);
        // Only Shuffle and Saved need "Read in context" (Read already is; today's verse is read in
        // context already and must not move the Continue reading spot).
        if (mode != MODE_SHUFFLE && mode != MODE_SAVED && mode != MODE_TOPIC) {
            h.context.setVisibility(View.GONE);
        } else {
            h.context.setVisibility(View.VISIBLE);
            h.context.setOnClickListener(v -> {
                navDir = listFeed(mode) ? 1 : -1; // Read sits left of Shuffle, right of Home
                navKeepBar = true;
                showFeed(MODE_READ, idx);
            });
        }
        h.share.setOnClickListener(v -> share(idx));
        boolean writes = mode != MODE_SHUFFLE && mode != MODE_SAVED && mode != MODE_TOPIC;
        h.write.setVisibility(writes ? View.VISIBLE : View.GONE);
        h.writeGap.setVisibility(writes ? View.VISIBLE : View.GONE);
        showHasNote(h, false);
    }

    // ------------------------------------------------------------------ your notes

    private void showHasNote(PageHolder h, boolean animate) {
        boolean on = myNotes.has(h.verseId);
        h.write.setContentDescription(on ? "Your note (written)" : "Write a note");
        float to = on ? 1f : 0f;
        h.writeDot.animate().cancel();
        if (!animate || !transitionsOn()) {
            h.writeDot.setScaleX(to);
            h.writeDot.setScaleY(to);
        } else {
            h.writeDot.animate().scaleX(to).scaleY(to).setDuration(280)
                    .setInterpolator(new OvershootInterpolator(2.2f)).start();
        }
    }

    private void setWriteOn(PageHolder h, boolean on) {
        int fill = on ? fText : fPill, ink = on ? (fLightBars ? Color.WHITE : 0xFF1D2025) : fText;
        if (h.writeAnim != null) h.writeAnim.cancel();
        h.writeAnim = null;
        ((GradientDrawable) h.writeDot.getBackground()).setColor(ink);
        if (!transitionsOn()) {
            h.writeBg.setColor(fill);
            h.writeIcon.setImageTintList(ColorStateList.valueOf(ink));
            return;
        }
        int fill0 = h.writeBg.getColor() == null ? fPill : h.writeBg.getColor().getDefaultColor();
        int ink0 = h.writeIcon.getImageTintList() == null ? fText : h.writeIcon.getImageTintList().getDefaultColor();
        ArgbEvaluator argb = new ArgbEvaluator();
        ValueAnimator va = ValueAnimator.ofFloat(0f, 1f);
        va.setDuration(200);
        va.addUpdateListener(a -> {
            float t = (float) a.getAnimatedValue();
            int c = (int) argb.evaluate(t, ink0, ink);
            h.writeBg.setColor((int) argb.evaluate(t, fill0, fill));
            h.writeIcon.setImageTintList(ColorStateList.valueOf(c));
            ((GradientDrawable) h.writeDot.getBackground()).setColor(c);
        });
        h.writeAnim = va;
        va.start();
    }

    /** A card for your note on a page's verse, grown from its pencil like Settings grows from the gear. */
    private void openNoteEditor(PageHolder h) {
        if (noteEditor != null || settingsPanel != null || bible == null) return;
        if (h.notes != null) closeNotes(h, true);
        final boolean anim = transitionsOn();
        final String ref = bible.ref(h.idx), had = myNotes.get(h.verseId);
        ViewGroup decor = (ViewGroup) getWindow().getDecorView();
        final FrameLayout panel = new FrameLayout(this);
        View scrim = new View(this);
        scrim.setBackgroundColor(0x66000000);
        scrim.setOnClickListener(v -> closeNoteEditor(false));
        panel.addView(scrim, match());

        LinearLayout card = vertical();
        // A touch of frosted glass, like the bar: the screen behind shows through, blurred.
        NoteGlass bg = new NoteGlass(card, color(R.color.sheet), isNight() ? 0.7f : 0.74f, 0x66000000,
                color(R.color.stroke), dp(24), Math.max(1, dp(1) / 2 + 1));
        bg.capture(getWindow(), decor.getWidth(), decor.getHeight());
        card.setBackground(bg);
        card.setElevation(dp(18));
        card.setPadding(dp(16), dp(16), dp(16), dp(16));
        card.setClickable(true); // taps on the card itself don't reach the scrim

        TextView label = text(("Your note · " + ref).toUpperCase(Locale.getDefault()), 12, color(R.color.subtext));
        label.setTypeface(Fonts.bold());
        label.setLetterSpacing(0.1f);
        label.setPadding(dp(2), 0, dp(2), 0);
        card.addView(label, matchWrap(0, dp(10)));

        final EditText input = new EditText(this);
        input.setText(had);
        input.setHint("Write what this verse says to you…");
        input.setTextColor(color(R.color.text));
        input.setHintTextColor(color(R.color.subtext));
        input.setTextSize(TypedValue.COMPLEX_UNIT_SP, Fonts.sp(17));
        input.setTypeface(Fonts.serif());
        input.setLineSpacing(0, 1.18f);
        input.setGravity(Gravity.TOP | Gravity.START);
        input.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE
                | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES | InputType.TYPE_TEXT_FLAG_AUTO_CORRECT);
        input.setMinLines(3);
        input.setMaxLines(9);
        input.setVerticalScrollBarEnabled(true);
        input.setContentDescription("Your note on " + ref);
        GradientDrawable field = new GradientDrawable();
        field.setColor(color(R.color.track));
        field.setCornerRadius(dp(14));
        input.setBackground(field);
        input.setPadding(dp(14), dp(12), dp(14), dp(12));
        card.addView(input, matchWrap(0, 0));

        LinearLayout row = horizontal();
        row.setGravity(Gravity.CENTER_VERTICAL);
        TextView del = pill("Delete", color(R.color.track), color(R.color.text), v -> closeNoteEditor(true));
        del.setVisibility(had.isEmpty() ? View.GONE : View.VISIBLE);
        row.addView(del);
        row.addView(new View(this), new LinearLayout.LayoutParams(0, 1, 1f));
        TextView done = pill("Done", color(R.color.text), color(R.color.bg), v -> closeNoteEditor(false));
        row.addView(done);
        card.addView(row, matchWrap(dp(14), 0));

        // Under the verse counter, clear of the keyboard; it grows out of the pencil.
        int sw = getWindow().getDecorView().getWidth();
        int w = Math.min(dp(420), sw - dp(24));
        int top = insetTop + dp(64);
        if (counter != null && counter.isAttachedToWindow() && counter.getHeight() > 0) {
            int[] at = new int[2];
            counter.getLocationInWindow(at);
            top = at[1] + counter.getHeight() + dp(14);
        }
        FrameLayout.LayoutParams lp = new FrameLayout.LayoutParams(w, ViewGroup.LayoutParams.WRAP_CONTENT,
                Gravity.TOP | Gravity.CENTER_HORIZONTAL);
        lp.topMargin = top;
        panel.addView(card, lp);
        float pivotX = w / 2f, pivotY = dp(200);
        if (h.write.isAttachedToWindow()) {
            int[] at = new int[2];
            h.write.getLocationInWindow(at);
            pivotX = at[0] + h.write.getWidth() / 2f - (sw - w) / 2f;
            pivotY = at[1] + h.write.getHeight() / 2f - top;
        }
        int at = coverView != null && coverView.getParent() == decor
                ? decor.indexOfChild(coverView) : decor.getChildCount();
        decor.addView(panel, at, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT));
        noteEditor = panel;
        noteInput = input;
        notePage = h;
        noteId = h.verseId;
        setWriteOn(h, true);
        input.requestFocus();
        input.setSelection(input.getText().length());
        input.post(() -> {
            InputMethodManager imm = (InputMethodManager) getSystemService(INPUT_METHOD_SERVICE);
            if (imm != null && noteInput == input) imm.showSoftInput(input, InputMethodManager.SHOW_IMPLICIT);
        });
        if (!anim) return;
        scrim.setAlpha(0f);
        scrim.animate().alpha(1f).setDuration(220).start();
        card.setPivotX(pivotX);
        card.setPivotY(pivotY);
        card.setAlpha(0f);
        card.setScaleX(0.4f);
        card.setScaleY(0.4f);
        card.animate().alpha(1f).scaleX(1f).scaleY(1f).setDuration(340)
                .setInterpolator(new OvershootInterpolator(0.9f)).start();
        popIn(label, 70);
        popIn(input, 110);
        popIn(row, 150);
    }


    // ------------------------------------------------------------------ comparing translations

    private FrameLayout comparePanel;
    private final java.util.HashMap<Integer, java.util.HashMap<String, String>> otherTexts = new java.util.HashMap<>();

    /** A translation's verses by reference ("JHN 3:16"), read only for comparing (off the main thread). */
    private java.util.HashMap<String, String> textsOf(int t) throws IOException {
        synchronized (otherTexts) {
            java.util.HashMap<String, String> m = otherTexts.get(t);
            if (m != null) return m;
        }
        java.util.HashMap<String, String> m = new java.util.HashMap<>();
        try (BufferedReader in = new BufferedReader(new InputStreamReader(
                getAssets().open(Bible.TRANSLATION_IDS[t] + ".txt"), StandardCharsets.UTF_8), 1 << 16)) {
            for (String line; (line = in.readLine()) != null; ) {
                if (line.startsWith("﻿")) line = line.substring(1);
                int a = line.indexOf(' '), b = a < 0 ? -1 : line.indexOf(' ', a + 1);
                if (b < 0) continue;
                String text = line.substring(b + 1).trim();
                if (!text.isEmpty()) m.put(line.substring(0, b), text);
            }
        }
        synchronized (otherTexts) {
            otherTexts.put(t, m);
        }
        return m;
    }

    private String codeOf(int book) {
        for (java.util.Map.Entry<String, Integer> e : bible.codes.entrySet()) if (e.getValue() == book) return e.getKey();
        return "";
    }

    /** A verse in both translations, one above the other, on a card that grows out of the compare button. */
    private void openCompare(PageHolder h) {
        if (noteEditor != null || comparePanel != null || bible == null) return;
        final Bible b = bible;
        final int i = h.idx;
        final String key = codeOf(b.book[i]) + " " + b.chapter[i] + ":" + b.verse[i], ref = b.ref(i);
        final boolean anim = transitionsOn();
        ViewGroup decor = (ViewGroup) getWindow().getDecorView();
        final FrameLayout panel = new FrameLayout(this);
        View scrim = new View(this);
        scrim.setBackgroundColor(0x66000000);
        scrim.setOnClickListener(v -> closeCompare());
        panel.addView(scrim, match());
        LinearLayout card = vertical();
        NoteGlass bg = new NoteGlass(card, color(R.color.sheet), isNight() ? 0.7f : 0.74f, 0x66000000,
                color(R.color.stroke), dp(24), Math.max(1, dp(1) / 2 + 1));
        bg.capture(getWindow(), decor.getWidth(), decor.getHeight());
        card.setBackground(bg);
        card.setElevation(dp(18));
        card.setPadding(dp(16), dp(16), dp(16), dp(16));
        card.setClickable(true);
        TextView label = text(("Compare · " + ref).toUpperCase(Locale.getDefault()), 12, color(R.color.subtext));
        label.setTypeface(Fonts.bold());
        label.setLetterSpacing(0.1f);
        label.setPadding(dp(2), 0, dp(2), 0);
        card.addView(label, matchWrap(0, dp(4)));
        final TextView[] words = new TextView[2];
        View[] blocks = new View[2];
        for (int t = 0; t < 2; t++) {
            LinearLayout blk = vertical();
            blk.setPadding(dp(14), dp(12), dp(14), dp(14));
            GradientDrawable fb = new GradientDrawable();
            fb.setColor(color(R.color.track));
            fb.setCornerRadius(dp(14));
            blk.setBackground(fb);
            TextView name = text(Bible.TRANSLATION_ABBR[t] + " · " + Bible.TRANSLATION_TITLES[t]
                    + (t == b.translation ? " · reading" : ""), 12, color(R.color.subtext));
            name.setTypeface(Fonts.bold());
            name.setLetterSpacing(0.04f);
            blk.addView(name, matchWrap(0, dp(6)));
            words[t] = text(t == b.translation ? b.text[i] : "…", 18, color(R.color.text));
            words[t].setTypeface(Fonts.serif());
            words[t].setLineSpacing(0, 1.2f);
            blk.addView(words[t], matchWrap(0, 0));
            blocks[t] = blk;
            card.addView(blk, matchWrap(dp(10), 0));
        }
        LinearLayout row = horizontal();
        row.setGravity(Gravity.END);
        row.addView(pill("Done", color(R.color.text), color(R.color.bg), v -> closeCompare()));
        card.addView(row, matchWrap(dp(14), 0));
        ScrollView sheet = new ScrollView(this);
        sheet.setVerticalScrollBarEnabled(false);
        sheet.setOverScrollMode(View.OVER_SCROLL_NEVER);
        sheet.addView(card);
        int sw = decor.getWidth();
        int w = Math.min(dp(420), sw - dp(24));
        int top = insetTop + dp(64);
        if (counter != null && counter.isAttachedToWindow() && counter.getHeight() > 0) {
            int[] at = new int[2];
            counter.getLocationInWindow(at);
            top = at[1] + counter.getHeight() + dp(14);
        }
        FrameLayout.LayoutParams lp = new FrameLayout.LayoutParams(w, ViewGroup.LayoutParams.WRAP_CONTENT,
                Gravity.TOP | Gravity.CENTER_HORIZONTAL);
        lp.topMargin = top;
        lp.bottomMargin = insetBottom + dp(12);
        panel.addView(sheet, lp);
        float pivotX = w / 2f, pivotY = 0f;
        if (h.cmp != null && h.cmp.isAttachedToWindow()) {
            int[] at = new int[2];
            h.cmp.getLocationInWindow(at);
            pivotX = at[0] + h.cmp.getWidth() / 2f - (sw - w) / 2f;
            pivotY = at[1] + h.cmp.getHeight() / 2f - top;
        }
        decor.addView(panel, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
        comparePanel = panel;
        final int other = 1 - b.translation;
        new Thread(() -> {
            String found;
            try {
                found = textsOf(other).get(key);
                if (found == null) found = "Not in the " + Bible.TRANSLATION_TITLES[other];
            } catch (IOException | RuntimeException e) {
                found = "Couldn’t load the " + Bible.TRANSLATION_TITLES[other];
            }
            final String show = found;
            runOnUiThread(() -> words[other].setText(show));
        }, "compare").start();
        if (!anim) return;
        scrim.setAlpha(0f);
        scrim.animate().alpha(1f).setDuration(220).start();
        sheet.setPivotX(pivotX);
        sheet.setPivotY(pivotY);
        sheet.setAlpha(0f);
        sheet.setScaleX(0.4f);
        sheet.setScaleY(0.4f);
        sheet.animate().alpha(1f).scaleX(1f).scaleY(1f).setDuration(340)
                .setInterpolator(new OvershootInterpolator(0.9f)).start();
        popIn(label, 70);
        popIn(blocks[0], 110);
        popIn(blocks[1], 150);
    }

    private void closeCompare() {
        final FrameLayout panel = comparePanel;
        if (panel == null) return;
        comparePanel = null;
        Runnable gone = () -> {
            ViewGroup parent = (ViewGroup) panel.getParent();
            if (parent != null) parent.removeView(panel);
        };
        if (!transitionsOn()) {
            gone.run();
            return;
        }
        View scrim = panel.getChildAt(0), card = panel.getChildAt(1);
        scrim.setOnClickListener(null);
        card.setClickable(false);
        scrim.animate().alpha(0f).setDuration(200).start();
        card.animate().alpha(0f).scaleX(0.4f).scaleY(0.4f).setDuration(200)
                .setInterpolator(new AccelerateInterpolator(1.4f)).withEndAction(gone).start();
    }

    /** Saves what's written (or deletes it) and shrinks the card back into its pencil. */
    private void closeNoteEditor(boolean remove) {
        final FrameLayout panel = noteEditor;
        if (panel == null) return;
        noteEditor = null;
        EditText input = noteInput;
        noteInput = null;
        PageHolder h = notePage;
        notePage = null;
        boolean changed = myNotes.set(noteId, remove ? "" : input.getText().toString());
        boolean has = myNotes.has(noteId);
        InputMethodManager imm = (InputMethodManager) getSystemService(INPUT_METHOD_SERVICE);
        if (imm != null) imm.hideSoftInputFromWindow(input.getWindowToken(), 0);
        input.clearFocus();
        if (pager != null) {
            for (int i = 0; i < pager.getChildCount(); i++) {
                PageHolder p = (PageHolder) pager.getChildAt(i).getTag();
                if (p != null && p.verseId == noteId) showHasNote(p, true);
            }
        }
        if (h != null) setWriteOn(h, false);
        if (changed) say(has ? "Note saved" : "Note deleted");
        Runnable gone = () -> {
            ViewGroup parent = (ViewGroup) panel.getParent();
            if (parent != null) parent.removeView(panel);
        };
        if (!transitionsOn()) {
            gone.run();
            return;
        }
        View scrim = panel.getChildAt(0), card = panel.getChildAt(1);
        scrim.setOnClickListener(null);
        card.setClickable(false);
        scrim.animate().alpha(0f).setDuration(200).start();
        card.animate().alpha(0f).scaleX(0.4f).scaleY(0.4f).setDuration(200)
                .setInterpolator(new AccelerateInterpolator(1.4f)).withEndAction(gone).start();
    }

    private static long key(int seq, int part) {
        return ((long) seq << 8) | part;
    }

    private static int seqOf(long key) {
        return (int) (key >> 8);
    }

    private static int partOf(long key) {
        return (int) (key & 0xFF);
    }

    private static int verseAt(IntUnaryOperator order, int seq) {
        return order.applyAsInt(seq);
    }

    private static int[] gradient(int verse) {
        return FEED_GRADIENTS[verse % FEED_GRADIENTS.length];
    }

    // ------------------------------------------------------------------ likes

    /** Likes or un-likes a page's verse; every page showing that verse follows. */
    private void setLiked(PageHolder h, boolean on) {
        if (on) likes.add(h.verseId, System.currentTimeMillis());
        else likes.remove(h.verseId);
        if (feedMode == MODE_SHUFFLE && shuffle != null) {
            shuffle.setLikes(likeIndexes()); // what comes next may be different now
            pager.refreshNext();
        }
        if (pager == null) return;
        for (int i = 0; i < pager.getChildCount(); i++) { // a long verse can fill several pages
            PageHolder p = (PageHolder) pager.getChildAt(i).getTag();
            if (p != null && p.verseId == h.verseId) showLiked(p, on, true);
        }
    }

    /** An outlined heart, or a solid one; liking springs it in, un-liking lets it shrink away. */
    private void showLiked(PageHolder h, boolean on, boolean animate) {
        boolean was = h.like.isSelected();
        h.like.setSelected(on);
        h.like.setContentDescription(on ? "Unlike" : "Like");
        if (h.likeAnim != null) h.likeAnim.cancel();
        h.likeAnim = null;
        if (!animate || was == on || !transitionsOn()) h.heart.setOn(on ? 1f : 0f);
        else h.likeAnim = animateHeart(h.heart, on);
    }

    private static ValueAnimator animateHeart(HeartDrawable heart, boolean on) {
        ValueAnimator va = ValueAnimator.ofFloat(heart.getOn(), on ? 1f : 0f);
        va.setDuration(on ? 380 : 200);
        if (on) va.setInterpolator(new OvershootInterpolator(3f));
        else va.setInterpolator(new DecelerateInterpolator(1.6f));
        va.addUpdateListener(a -> heart.setOn((float) a.getAnimatedValue()));
        va.start();
        return va;
    }

    /**
     * The double-tap heart: a pane of the same glass as the verse box springs up at the box's upper
     * right corner, leaning a little, then floats up and fades. It belongs to the page, so it swipes
     * away with it.
     */
    private void popHeart(final FrameLayout page, PageHolder h) {
        popHeartIn(page, h.box.getRight() - dp(22) - dp(38), h.box.getTop() + dp(6) - dp(38), fLightBars);
    }

    /** The glass heart, its top left at (left, top) in host. */
    private void popHeartIn(final FrameLayout page, int left, int top, boolean light) {
        if (!transitionsOn()) return; // the pill still shows the like
        final int size = dp(76);
        final HeartDrawable glass = light
                ? new HeartDrawable(0xF2FFFFFF, 0xCCFFFFFF, 0x33000000, 0x26000000)
                : new HeartDrawable(0x73FFFFFF, 0x40FFFFFF, 0xCCFFFFFF, 0x66FFFFFF);
        final View heart = new View(this);
        heart.setBackground(glass);
        heart.setImportantForAccessibility(View.IMPORTANT_FOR_ACCESSIBILITY_NO);
        final FrameLayout.LayoutParams lp = new FrameLayout.LayoutParams(size, size);
        lp.gravity = Gravity.TOP | Gravity.LEFT;
        lp.leftMargin = left;
        lp.topMargin = top;
        page.addView(heart, lp);
        final float lean = 7f + (heartTilt++ * 5) % 9;
        final OvershootInterpolator spring = new OvershootInterpolator(2.6f);
        final ValueAnimator va = ValueAnimator.ofFloat(0f, 1f);
        va.setDuration(HEART_MS);
        va.setInterpolator(new LinearInterpolator());
        va.addUpdateListener(a -> {
            float ms = (float) a.getAnimatedValue() * HEART_MS;
            float in = clamp01(ms / HEART_IN), out = clamp01((ms - HEART_HOLD) / (HEART_MS - HEART_HOLD));
            float s = spring.getInterpolation(in), away = out * out;
            float scale = (0.35f + 0.65f * s) * (1f + 0.3f * away);
            heart.setScaleX(scale);
            heart.setScaleY(scale);
            heart.setRotation(lean * (1f - 0.4f * away));
            heart.setTranslationY(-dp(64) * away);
            heart.setAlpha(Math.min(clamp01(ms / 60f), 1f - out));
        });
        va.addListener(new AnimatorListenerAdapter() {
            @Override
            public void onAnimationEnd(Animator a) {
                page.removeView(heart);
            }
        });
        heart.setAlpha(0f);
        va.start();
    }

    private static final int HEART_IN = 300, HEART_HOLD = 500, HEART_MS = 900;

    /** Saved verses that exist in this translation, newest first, as verse indexes. */
    private int[] savedIndexes() {
        List<Integer> ids = likes.newestFirst();
        int[] out = new int[ids.size()];
        int n = 0;
        for (int id : ids) {
            int i = Likes.indexIn(bible, id);
            if (i >= 0) out[n++] = i;
        }
        return java.util.Arrays.copyOf(out, n);
    }

    /** The list of liked verses, newest first, with export and import. Rows are reused as it scrolls. */
    private void showSaved() {
        finishSwipe();
        screen = SCREEN_SAVED;
        clearScreen();
        setLightBars(!isNight());
        final List<Integer> all = likes.newestFirst();
        final int n = all.size();
        final List<Integer> ids = new ArrayList<>(all); // the ones the search lets through
        savedOrder = savedIndexes();
        savedTimes.clear();
        for (int id : all) savedTimes.put(id, likes.time(id));

        LinearLayout head = vertical();
        addHeader(head, "Saved verses", n == 0 ? "Verses you like are kept here" : countOf(n));
        LinearLayout tools = horizontal();
        tools.setPadding(dp(4), 0, dp(4), 0);
        if (n > 0) {
            tools.addView(glassPill("Export", v -> exportLikes()));
            tools.addView(new View(this), new LinearLayout.LayoutParams(dp(8), 1));
        }
        tools.addView(glassPill("Import", v -> importLikes()));
        head.addView(tools, matchWrap(dp(2), dp(8)));
        popIn(tools, 70);
        // Its own search: a verse's words or its reference.
        final EditText search = new EditText(this);
        final TextView none = note("No saved verses match");
        final BaseAdapter[] adapter = new BaseAdapter[1];
        if (n > 0) {
            search.setHint("Search your saved verses");
            search.setSingleLine(true);
            search.setTextSize(TypedValue.COMPLEX_UNIT_SP, Fonts.sp(16));
            search.setTypeface(Fonts.regular());
            search.setTextColor(color(R.color.text));
            search.setHintTextColor(color(R.color.subtext));
            search.setImeOptions(EditorInfo.IME_ACTION_SEARCH);
            search.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS);
            search.setBackground(ripple(color(R.color.surface), dp(16), true));
            search.setPadding(dp(16), dp(13), dp(16), dp(13));
            search.setContentDescription("Search your saved verses");
            search.setText(savedQuery);
            head.addView(search, matchWrap(dp(6), dp(6)));
            none.setVisibility(View.GONE);
            head.addView(none, matchWrap(dp(12), 0));
            popIn(search, 90);
            final Runnable apply = () -> {
                savedNeedle = RefSearch.normalizeText(savedQuery.trim());
                ids.clear();
                for (int id : all) {
                    int i = Likes.indexIn(bible, id);
                    if (savedNeedle.isEmpty() || RefSearch.normalizeText(Likes.ref(id)).contains(savedNeedle)
                            || (i >= 0 && RefSearch.normalizeText(bible.text[i]).contains(savedNeedle))) ids.add(id);
                }
                none.setVisibility(ids.isEmpty() ? View.VISIBLE : View.GONE);
                if (adapter[0] != null) adapter[0].notifyDataSetChanged();
            };
            apply.run();
            search.addTextChangedListener(new TextWatcher() {
                @Override
                public void beforeTextChanged(CharSequence q, int a, int b, int c) {
                }

                @Override
                public void onTextChanged(CharSequence q, int a, int b, int c) {
                }

                @Override
                public void afterTextChanged(Editable e) {
                    savedQuery = e.toString();
                    apply.run();
                }
            });
            search.setOnEditorActionListener((v, a, ev) -> {
                hideKeyboard();
                return true;
            });
        } else savedNeedle = "";
        if (n == 0) {
            LinearLayout empty = vertical();
            empty.setGravity(Gravity.CENTER_HORIZONTAL);
            empty.setPadding(dp(24), dp(72), dp(24), 0);
            ImageView heart = new ImageView(this);
            heart.setImageDrawable(new HeartDrawable(color(R.color.subtext)));
            empty.addView(heart, new LinearLayout.LayoutParams(dp(56), dp(56)));
            TextView t = text("No saved verses yet", 17, color(R.color.text));
            t.setTypeface(Fonts.bold());
            t.setGravity(Gravity.CENTER);
            empty.addView(t, matchWrap(dp(16), 0));
            TextView s = text("Double-tap a verse while you read, or tap its heart.", 14, color(R.color.subtext));
            s.setGravity(Gravity.CENTER);
            empty.addView(s, matchWrap(dp(4), 0));
            head.addView(empty, matchWrap(0, 0));
            popIn(empty, 110);
        }

        final ListView list = new ListView(this);
        list.setPadding(dp(16), dp(8), dp(16), dp(24));
        list.setClipToPadding(false);
        list.setDivider(null);
        list.setSelector(new ColorDrawable(Color.TRANSPARENT));
        list.setVerticalScrollBarEnabled(false);
        insets(list, true, true);
        list.addHeaderView(head, null, false);
        final int[] entered = {0}; // the first screenful pops in, once
        final boolean restoring = pendingSavedRow >= 0;
        adapter[0] = new BaseAdapter() {
            @Override
            public int getCount() {
                return ids.size();
            }

            @Override
            public Object getItem(int i) {
                return ids.get(i);
            }

            @Override
            public long getItemId(int i) {
                return ids.get(i);
            }

            @Override
            public boolean isEnabled(int i) {
                return false; // the rows handle their own taps
            }

            @Override
            public View getView(int i, View reuse, ViewGroup parent) {
                View row = reuse != null ? reuse : savedRow();
                bindSavedRow((SavedRow) row.getTag(), ids.get(i));
                if (!restoring && reuse == null && i == entered[0] && i < 12) {
                    entered[0]++;
                    popIn(row, 110 + i * 24L);
                }
                return row;
            }
        };
        list.setAdapter(adapter[0]);
        savedList = list;
        root.addView(list, match());
        if (restoring) {
            // Once it has been laid out (only then does it know its own padding), before it is drawn.
            final int at = pendingSavedRow, top = pendingSavedTop;
            list.getViewTreeObserver().addOnPreDrawListener(new ViewTreeObserver.OnPreDrawListener() {
                @Override
                public boolean onPreDraw() {
                    list.getViewTreeObserver().removeOnPreDrawListener(this);
                    list.setSelectionFromTop(at, top);
                    return false;
                }
            });
        }
        pendingSavedRow = -1;
        addStatusScrim();
        runTransition();
    }

    private static String countOf(int n) {
        return n == 1 ? "1 verse" : String.format(Locale.getDefault(), "%,d verses", n);
    }

    private static final class SavedRow {
        View row, words;
        TextView ref, verse;
        ImageView heart;
        HeartDrawable icon;
        ValueAnimator anim;
        int id, index;
    }

    private View savedRow() {
        final SavedRow r = new SavedRow();
        FrameLayout cell = new FrameLayout(this);
        cell.setPadding(0, dp(4), 0, dp(4));
        LinearLayout row = horizontal();
        row.setGravity(Gravity.CENTER_VERTICAL);
        row.setPadding(dp(16), dp(12), dp(6), dp(12));
        row.setBackground(ripple(color(R.color.surface), dp(16), true));
        LinearLayout words = vertical();
        r.ref = text("", 16, color(R.color.text));
        r.ref.setTypeface(Fonts.bold());
        words.addView(r.ref);
        r.verse = text("", 14, color(R.color.subtext));
        r.verse.setMaxLines(3);
        r.verse.setEllipsize(TextUtils.TruncateAt.END);
        words.addView(r.verse, matchWrap(dp(2), 0));
        row.addView(words, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        r.icon = new HeartDrawable(color(R.color.text));
        r.heart = new ImageView(this);
        r.heart.setScaleType(ImageView.ScaleType.FIT_XY);
        r.heart.setPadding(dp(13), dp(13), dp(13), dp(13));
        r.heart.setImageDrawable(r.icon);
        r.heart.setBackground(ripple(Color.TRANSPARENT, dp(24), false));
        row.addView(r.heart, new LinearLayout.LayoutParams(dp(48), dp(48)));
        cell.addView(row, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT));
        r.row = row;
        r.words = words;
        cell.setTag(r);

        // Un-liking here keeps the row in place (dimmed) until you leave, so a slip is one tap to undo.
        r.heart.setOnClickListener(v -> {
            bump(v);
            boolean on = likes.time(r.id) == 0;
            if (on) likes.add(r.id, savedTimes.get(r.id));
            else likes.remove(r.id);
            savedOrder = savedIndexes();
            r.heart.setContentDescription((on ? "Unlike " : "Like ") + Likes.ref(r.id));
            if (r.anim != null) r.anim.cancel();
            float alpha = on ? 1f : 0.45f;
            if (transitionsOn()) {
                r.anim = animateHeart(r.icon, on);
                r.words.animate().alpha(alpha).setDuration(200).start();
            } else {
                r.icon.setOn(on ? 1f : 0f);
                r.words.setAlpha(alpha);
            }
        });
        row.setOnClickListener(v -> {
            for (int k = 0; r.index >= 0 && k < savedOrder.length; k++) {
                if (savedOrder[k] != r.index) continue;
                View top = savedList.getChildAt(0);
                pendingSavedRow = savedList.getFirstVisiblePosition();
                pendingSavedTop = top == null ? 0 : top.getTop() - savedList.getPaddingTop();
                showFeed(MODE_SAVED, k);
                return;
            }
        });
        return cell;
    }

    private void bindSavedRow(SavedRow r, int id) {
        if (r.anim != null) r.anim.cancel();
        r.words.animate().cancel();
        r.id = id;
        r.index = Likes.indexIn(bible, id);
        boolean on = likes.time(id) != 0;
        r.ref.setText(Likes.ref(id));
        r.verse.setText(r.index >= 0 ? (savedNeedle.isEmpty() ? bible.text[r.index] : highlight(bible.text[r.index], savedNeedle))
                : "Not in the " + bible.title);
        r.icon.setOn(on ? 1f : 0f);
        r.words.setAlpha(on ? 1f : 0.45f);
        r.heart.setContentDescription((on ? "Unlike " : "Like ") + Likes.ref(id));
    }

    private TextView glassPill(String label, View.OnClickListener click) {
        TextView p = text(label, 14, color(R.color.text));
        p.setTypeface(Fonts.bold());
        p.setGravity(Gravity.CENTER);
        p.setPadding(dp(16), dp(9), dp(16), dp(9));
        p.setBackground(ripple(color(R.color.surface), dp(20), true));
        p.setOnClickListener(v -> {
            bump(v);
            click.onClick(v);
        });
        return p;
    }

    private void exportLikes() {
        startFilePicker(new Intent(Intent.ACTION_CREATE_DOCUMENT).setType("application/json")
                .putExtra(Intent.EXTRA_TITLE, "verse-feed-saved-" + LocalDate.now() + ".json"), REQUEST_EXPORT);
    }

    private void importLikes() {
        // Some file apps don't know .json files as JSON, so any file can be picked; it's checked when read.
        startFilePicker(new Intent(Intent.ACTION_OPEN_DOCUMENT).setType("*/*"), REQUEST_IMPORT);
    }

    @SuppressWarnings("deprecation")
    private void startFilePicker(Intent i, int request) {
        try {
            startActivityForResult(i.addCategory(Intent.CATEGORY_OPENABLE), request);
        } catch (android.content.ActivityNotFoundException e) {
            say("No file app found on this phone");
        }
    }

    @Override
    @SuppressWarnings("deprecation")
    protected void onActivityResult(int request, int result, Intent data) {
        super.onActivityResult(request, result, data);
        final Uri uri = result == RESULT_OK && data != null ? data.getData() : null;
        if (uri == null) return;
        if (request == REQUEST_FONT) {
            importFont(uri);
        } else if (request == REQUEST_EXPORT_NOTES) {
            final byte[] out = myNotes.export().getBytes(StandardCharsets.UTF_8);
            final int n = myNotes.count();
            new Thread(() -> {
                boolean ok;
                try (OutputStream o = getContentResolver().openOutputStream(uri, "wt")) {
                    o.write(out);
                    ok = true;
                } catch (IOException | RuntimeException e) {
                    ok = false;
                }
                final String msg = ok ? "Exported " + noteCount(n) : "Couldn’t save the file";
                runOnUiThread(() -> say(msg));
            }, "notes-export").start();
        } else if (request == REQUEST_IMPORT_NOTES) {
            new Thread(() -> {
                final String json = readFile(uri);
                runOnUiThread(() -> finishNotesImport(json));
            }, "notes-import").start();
        } else if (request == REQUEST_EXPORT) {
            final byte[] out = likes.export().getBytes(StandardCharsets.UTF_8);
            final int n = likes.count();
            new Thread(() -> {
                boolean ok;
                try (OutputStream o = getContentResolver().openOutputStream(uri, "wt")) {
                    o.write(out);
                    ok = true;
                } catch (IOException | RuntimeException e) {
                    ok = false;
                }
                final String msg = ok ? "Exported " + verses(n) : "Couldn\u2019t save the file";
                runOnUiThread(() -> say(msg));
            }, "likes-export").start();
        } else if (request == REQUEST_IMPORT) {
            new Thread(() -> {
                final String json = readFile(uri);
                runOnUiThread(() -> finishImport(json));
            }, "likes-import").start();
        }
    }

    private String readFile(Uri uri) {
        try (InputStream in = getContentResolver().openInputStream(uri)) {
            ByteArrayOutputStream all = new ByteArrayOutputStream();
            byte[] buf = new byte[1 << 14];
            for (int k; (k = in.read(buf)) > 0; ) {
                all.write(buf, 0, k);
                if (all.size() > Likes.MAX_FILE_BYTES) return null;
            }
            String s = all.toString("UTF-8");
            return s.startsWith("\uFEFF") ? s.substring(1) : s;
        } catch (IOException | RuntimeException e) {
            return null;
        }
    }

    private void finishImport(String json) {
        if (isFinishing() || isDestroyed()) return;
        finishSwipe();
        if (bible == null) { // the app was restarted behind the file picker: finish once it has loaded
            pendingImport = json == null ? "" : json;
            return;
        }
        int[] r = json == null ? null : likes.importFrom(json, bible, System.currentTimeMillis());
        if (r == null) {
            say("That isn\u2019t a Verse Feed saved-verses file");
            return;
        }
        say(r[0] == 0 ? (r[1] == 0 ? "No verses in that file" : "Already saved: " + verses(r[1]))
                : "Added " + verses(r[0]) + (r[1] > 0 ? ", " + r[1] + " already saved" : ""));
        if (r[0] > 0 && screen == SCREEN_SAVED) {
            navDir = 0; // crossfade to the longer list
            pendingSavedRow = -1;
            showSaved();
        }
    }

    private static String verses(int n) {
        return n == 1 ? "1 verse" : n + " verses";
    }

    private void say(String s) {
        Toast.makeText(this, s, Toast.LENGTH_SHORT).show();
    }

    private void showBooks() {
        finishSwipe();
        screen = SCREEN_BOOKS;
        LinearLayout col = browseScaffold("Search", null);
        final ScrollView scroll = (ScrollView) col.getParent();

        final LinearLayout browse = vertical();
        sectionLabel(browse, "Old Testament");
        String[] ot = new String[Bible.OLD_TESTAMENT_BOOKS];
        System.arraycopy(Bible.NAMES, 0, ot, 0, ot.length);
        browse.addView(grid(ot, 2, i -> openBook(i)));
        sectionLabel(browse, "New Testament");
        String[] nt = new String[Bible.NAMES.length - Bible.OLD_TESTAMENT_BOOKS];
        System.arraycopy(Bible.NAMES, Bible.OLD_TESTAMENT_BOOKS, nt, 0, nt.length);
        browse.addView(grid(nt, 2, i -> openBook(Bible.OLD_TESTAMENT_BOOKS + i)));

        SearchBox box = new SearchBox(scroll, false, idle -> browse.setVisibility(idle ? View.VISIBLE : View.GONE), null);
        col.addView(box.row, matchWrap(dp(6), dp(6)));
        col.addView(box.results, matchWrap(0, 0));
        col.addView(browse, matchWrap(0, 0));
        box.run();
        booksSearch = box;
        // The keyboard comes up as soon as you're here (once a swipe to the tab has finished).
        if (swipe == null) box.focus();
    }

    private SearchBox booksSearch;

    // ------------------------------------------------------------------ one search for everything

    // What the search is narrowed to. Each kind lets any of its choices through; the kinds all have to agree.
    private final java.util.Set<Object> fOnly = new java.util.HashSet<>(), fTestament = new java.util.HashSet<>(),
            fTopics = new java.util.HashSet<>(), fSpeakers = new java.util.HashSet<>();
    private String searchQuery = "";

    private int filterCount() {
        return fOnly.size() + fTestament.size() + fTopics.size() + fSpeakers.size();
    }

    /** Back to no filter: when the swipe-down search closes or you leave the Search tab. */
    private void clearFilter() {
        fOnly.clear();
        fTestament.clear();
        fTopics.clear();
        fSpeakers.clear();
    }

    /** Which verses the filter lets through, or null when nothing is filtered. */
    private boolean[] filterMask() {
        if (filterCount() == 0) return null;
        int n = bible.count;
        boolean[] mask = new boolean[n];
        java.util.Arrays.fill(mask, true);
        Tags tg = bible.tags;
        if (!fOnly.isEmpty()) {
            boolean[] m = new boolean[n];
            if (fOnly.contains("saved")) for (int i : savedIndexes()) m[i] = true;
            if (fOnly.contains("notes")) {
                for (MyNotes.Note no : myNotes.all()) {
                    int i = Likes.indexIn(bible, no.id);
                    if (i >= 0) m[i] = true;
                }
            }
            for (int i = 0; i < n; i++) mask[i] &= m[i];
        }
        if (fTestament.size() == 1) {
            boolean[] m = new boolean[n];
            int t = Integer.valueOf(0).equals(fTestament.iterator().next()) ? tg.oldTestament : tg.newTestament;
            for (int i : tg.versesWith(t)) m[i] = true;
            for (int i = 0; i < n; i++) mask[i] &= m[i];
        }
        for (java.util.Set<Object> set : java.util.Arrays.asList(fTopics, fSpeakers)) {
            if (set.isEmpty()) continue;
            boolean[] m = new boolean[n];
            for (Object t : set) for (int i : tg.versesWith((Integer) t)) m[i] = true;
            for (int i = 0; i < n; i++) mask[i] &= m[i];
        }
        return mask;
    }

    /**
     * The search bar with its filter button, and the results under it: books and verse references,
     * topics and speakers, your notes, your saved verses and every verse whose words match, all narrowed
     * by the filter. More results come as {@code scroll} nears its end.
     */
    private final class SearchBox {
        final EditText edit;
        final LinearLayout row, results;
        final TextView badge;
        final FrameLayout fbtn;
        final ImageView ficon;
        final boolean fresh;
        final ScrollView scroll;
        final java.util.function.Consumer<Boolean> onIdle;
        int gen;
        Runnable more;

        SearchBox(ScrollView scroll, boolean fresh, java.util.function.Consumer<Boolean> onIdle, View extra) {
            this.scroll = scroll;
            this.fresh = fresh;
            this.onIdle = onIdle;
            edit = new EditText(MainActivity.this);
            edit.setHint("Search verses, notes, topics…");
            edit.setSingleLine(true);
            edit.setTextSize(TypedValue.COMPLEX_UNIT_SP, Fonts.sp(16));
            edit.setTypeface(Fonts.regular());
            edit.setTextColor(color(R.color.text));
            edit.setHintTextColor(color(R.color.subtext));
            edit.setImeOptions(EditorInfo.IME_ACTION_SEARCH);
            edit.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS);
            edit.setBackground(ripple(color(R.color.surface), dp(16), true));
            edit.setPadding(dp(16), dp(13), dp(16), dp(13));
            edit.setContentDescription("Search");
            if (!fresh) edit.setText(searchQuery);
            row = horizontal();
            row.setGravity(Gravity.CENTER_VERTICAL);
            row.addView(edit, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
            fbtn = new FrameLayout(MainActivity.this);
            ficon = new ImageView(MainActivity.this);
            ficon.setImageResource(R.drawable.ic_filter);
            ficon.setScaleType(ImageView.ScaleType.FIT_CENTER);
            fbtn.addView(ficon, new FrameLayout.LayoutParams(dp(24), dp(24), Gravity.CENTER));
            badge = text("", 11, color(R.color.accent_a));
            badge.setTypeface(Fonts.bold());
            badge.setGravity(Gravity.CENTER);
            badge.setPadding(dp(5), 0, dp(5), 0);
            GradientDrawable bb = new GradientDrawable();
            bb.setColor(Color.WHITE);
            bb.setCornerRadius(dp(9));
            badge.setBackground(bb);
            badge.setElevation(dp(2));
            badge.setMinWidth(dp(18));
            FrameLayout.LayoutParams blp = new FrameLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, dp(18), Gravity.TOP | Gravity.END);
            blp.topMargin = -dp(4);
            blp.rightMargin = -dp(4);
            fbtn.addView(badge, blp);
            fbtn.setClipChildren(false);
            LinearLayout.LayoutParams flp = new LinearLayout.LayoutParams(dp(48), dp(48));
            flp.leftMargin = dp(8);
            row.addView(fbtn, flp);
            if (extra != null) row.addView(extra);
            row.setClipChildren(false);
            results = vertical();
            fbtn.setOnClickListener(v -> {
                bump(v);
                hideKeyboard();
                openFilter(() -> {
                    showBadge();
                    run();
                });
            });
            showBadge();
            edit.addTextChangedListener(new TextWatcher() {
                @Override
                public void beforeTextChanged(CharSequence q, int a, int b, int c) {
                }

                @Override
                public void onTextChanged(CharSequence q, int a, int b, int c) {
                }

                @Override
                public void afterTextChanged(Editable q) {
                    run();
                }
            });
            edit.setOnEditorActionListener((v, actionId, ev) -> {
                for (int i = 0; i < results.getChildCount(); i++) {
                    View r = results.getChildAt(i);
                    if (r.hasOnClickListeners()) {
                        r.performClick();
                        return true;
                    }
                }
                hideKeyboard();
                return true;
            });
            scroll.setOnScrollChangeListener((v, x, y, ox, oy) -> moreIfNear());
        }

        void moreIfNear() {
            if (more != null && scroll.getChildCount() > 0
                    && scroll.getScrollY() + 2.5f * scroll.getHeight() > scroll.getChildAt(0).getHeight()) more.run();
        }

        void focus() {
            edit.requestFocus();
            edit.setSelection(edit.getText().length());
            edit.post(() -> {
                InputMethodManager imm = (InputMethodManager) getSystemService(INPUT_METHOD_SERVICE);
                if (imm != null) imm.showSoftInput(edit, InputMethodManager.SHOW_IMPLICIT);
            });
        }

        void showBadge() {
            int n = filterCount();
            badge.setText(String.valueOf(n));
            badge.setVisibility(n > 0 ? View.VISIBLE : View.GONE);
            if (n > 0) {
                GradientDrawable g = new GradientDrawable(GradientDrawable.Orientation.TL_BR,
                        new int[]{color(R.color.accent_a), color(R.color.accent_b)});
                g.setCornerRadius(dp(16));
                fbtn.setBackground(new RippleDrawable(ColorStateList.valueOf(0x33808080), g, null));
                ficon.setColorFilter(Color.WHITE);
            } else {
                fbtn.setBackground(ripple(color(R.color.surface), dp(16), true));
                ficon.setColorFilter(color(R.color.text));
            }
            fbtn.setContentDescription(n > 0 ? "Filter, " + n + " on" : "Filter");
        }

        private TextView label(String t) {
            TextView l = note(t);
            l.setTypeface(Fonts.bold());
            l.setLetterSpacing(0.08f);
            return l;
        }

        private void add(View row, int[] shown) {
            results.addView(row, matchWrap(dp(4), dp(4)));
            if (shown[0] < 9) popIn(row, shown[0] * 22L);
            shown[0]++;
        }

        void run() {
            final int my = ++gen;
            final String raw = edit.getText().toString(), q = raw.trim();
            if (!fresh) searchQuery = raw;
            more = null;
            results.removeAllViews();
            final boolean[] mask = filterMask();
            boolean idle = q.isEmpty() && mask == null;
            if (onIdle != null) onIdle.accept(idle);
            if (idle) return;
            final int[] shown = {0};
            final String needle = RefSearch.normalizeText(q);
            if (!q.isEmpty() && mask == null) {
                for (RefSearch.Hit hit : RefSearch.references(bible, q)) {
                    final RefSearch.Hit h = hit;
                    add(resultRow(h.title, h.subtitle, h.kind == RefSearch.KIND_BOOK ? 1 : 3, v -> {
                        closeSpot(false);
                        if (h.kind == RefSearch.KIND_BOOK) openBook(h.book);
                        else openVerse(h.index);
                    }), shown);
                }
                // Topics and speakers by name: they open as a feed of their verses.
                final Tags tg = bible.tags;
                List<int[]> names = new ArrayList<>();
                if (RefSearch.letterCount(needle) >= 2) {
                    for (int t = 0; t < tg.oldTestament; t++) {
                        String nm = RefSearch.normalizeText(tg.names[t]);
                        if (nm.contains(needle)) names.add(new int[]{t, nm.startsWith(needle) ? 0 : 1});
                    }
                }
                names.sort((x, y) -> x[1] != y[1] ? x[1] - y[1] : tg.verses[y[0]] - tg.verses[x[0]]);
                for (int k = 0; k < Math.min(5, names.size()); k++) {
                    final int t = names.get(k)[0];
                    add(resultRow(tg.names[t], (t < tg.messages ? "Topic" : "Speaker") + " · " + countOf(tg.verses[t]), 1, v -> {
                        closeSpot(false);
                        openTopic(t);
                    }), shown);
                }
            }
            // Your notes: the note's words, its reference or its verse's words.
            List<MyNotes.Note> noteHits = new ArrayList<>();
            List<Integer> noteIdx = new ArrayList<>();
            for (MyNotes.Note no : myNotes.all()) {
                int i = Likes.indexIn(bible, no.id);
                if (i < 0 || (mask != null && !mask[i])) continue;
                if (q.isEmpty() || RefSearch.normalizeText(no.text).contains(needle) || RefSearch.normalizeText(Likes.ref(no.id)).contains(needle)
                        || RefSearch.normalizeText(bible.text[i]).contains(needle)) {
                    noteHits.add(no);
                    noteIdx.add(i);
                }
            }
            boolean wantNotes = mask == null || fOnly.isEmpty() || fOnly.contains("notes");
            if (!noteHits.isEmpty() && wantNotes && (!q.isEmpty() || fOnly.contains("notes"))) {
                results.addView(label("YOUR NOTES · " + noteHits.size()), matchWrap(dp(14), dp(4)));
                for (int k = 0; k < Math.min(20, noteHits.size()); k++) {
                    final MyNotes.Note no = noteHits.get(k);
                    final int i = noteIdx.get(k);
                    add(resultRow(Likes.ref(no.id), highlight(no.text.replaceAll("\\s+", " ").trim(), needle), 3, v -> openVerse(i)), shown);
                }
            }
            List<Integer> savedHits = new ArrayList<>();
            for (int i : savedIndexes()) {
                if (mask != null && !mask[i]) continue;
                if (q.isEmpty() || RefSearch.normalizeText(bible.text[i]).contains(needle)
                        || RefSearch.normalizeText(bible.ref(i)).contains(needle)) savedHits.add(i);
            }
            boolean wantSaved = mask == null || fOnly.isEmpty() || fOnly.contains("saved");
            if (!savedHits.isEmpty() && wantSaved && (!q.isEmpty() || fOnly.contains("saved"))) {
                results.addView(label("SAVED VERSES · " + savedHits.size()), matchWrap(dp(14), dp(4)));
                for (int k = 0; k < Math.min(20, savedHits.size()); k++) {
                    final int i = savedHits.get(k);
                    add(resultRow(bible.ref(i), highlight(bible.text[i], needle), 3, v -> openVerse(i)), shown);
                }
            }
            if (!q.isEmpty() && RefSearch.letterCount(needle) < 3 && mask == null) {
                if (shown[0] == 0) results.addView(note("No matches"), matchWrap(dp(12), 0));
                return;
            }
            final TextView status = note(q.isEmpty() ? "Finding verses…" : "Searching verses…");
            results.addView(status, matchWrap(dp(14), dp(4)));
            final Bible b = bible;
            handler.postDelayed(() -> {
                if (my != gen) return; // the user kept typing
                new Thread(() -> {
                    final int[] found;
                    if (!q.isEmpty()) found = b.searchAll(needle, mask);
                    else {
                        int c = 0;
                        for (boolean m : mask) if (m) c++;
                        found = new int[c];
                        for (int i = 0, k = 0; i < mask.length; i++) if (mask[i]) found[k++] = i;
                    }
                    runOnUiThread(() -> {
                        if (my != gen || b != bible) return;
                        if (found.length == 0) {
                            if (shown[0] == 0) status.setText("No matches");
                            else results.removeView(status);
                            return;
                        }
                        status.setText("VERSES · " + String.format(Locale.getDefault(), "%,d", found.length)
                                + (found.length == 1 ? " match" : " matches"));
                        status.setTypeface(Fonts.bold());
                        status.setLetterSpacing(0.08f);
                        final int[] at = {0};
                        more = () -> {
                            int end = Math.min(found.length, at[0] + 30);
                            for (; at[0] < end; at[0]++) {
                                final int idx = found[at[0]];
                                View r = resultRow(b.ref(idx), highlight(b.text[idx], needle), 3, v -> openVerse(idx));
                                results.addView(r, matchWrap(dp(4), dp(4)));
                                if (at[0] < 9) popIn(r, at[0] * 22L);
                            }
                            if (at[0] >= found.length) more = null;
                        };
                        more.run();
                        scroll.post(this::moreIfNear);
                    });
                }, "verse-search").start();
            }, q.isEmpty() ? 0 : 200);
        }
    }

    /** A search result opened: in Read, at that verse (the swipe-down search closes first). */
    private void openVerse(int i) {
        closeSpot(false);
        navDir = 1;
        showFeed(MODE_READ, i);
    }

    // ------------------------------------------------------------------ the filter

    private FrameLayout filterPanel;
    private String savedQuery = "", savedNeedle = "";
    private final List<TextView> filterChips = new ArrayList<>();

    private TextView filterChip(String label, java.util.Set<Object> set, Object value, Runnable changed) {
        final TextView c = text(label, 14, color(R.color.text));
        c.setTypeface(Fonts.bold());
        c.setSingleLine(true);
        c.setPadding(dp(14), dp(8), dp(14), dp(8));
        c.setTag(new Object[]{set, value});
        c.setOnClickListener(v -> {
            bump(v);
            if (!set.remove(value)) set.add(value);
            changed.run();
        });
        filterChips.add(c);
        paintChip(c);
        return c;
    }

    private LinearLayout filterGroup(LinearLayout groups, String name, List<TextView> kids) {
        LinearLayout g = vertical();
        TextView l = text(name, 12, color(R.color.subtext));
        l.setTypeface(Fonts.bold());
        l.setLetterSpacing(0.1f);
        l.setPadding(dp(4), 0, dp(4), 0);
        g.addView(l, matchWrap(dp(14), dp(8)));
        Flow f = new Flow(this, dp(8), dp(8));
        for (TextView k : kids) f.addView(k);
        g.addView(f, matchWrap(0, 0));
        groups.addView(g, matchWrap(0, 0));
        return g;
    }

    /** The filter, as a sheet of choices you can pick any number of. onChange runs after each. */
    private void openFilter(final Runnable onChange) {
        if (filterPanel != null || bible == null) return;
        final Tags tg = bible.tags;
        filterChips.clear();
        ViewGroup decor = (ViewGroup) getWindow().getDecorView();
        final FrameLayout panel = new FrameLayout(this);
        View scrim = new View(this);
        scrim.setBackgroundColor(0x66000000);
        scrim.setOnClickListener(v -> closeFilter());
        panel.addView(scrim, match());
        LinearLayout card = vertical();
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(color(R.color.sheet));
        bg.setCornerRadius(dp(24));
        bg.setStroke(Math.max(1, dp(1) / 2 + 1), color(R.color.stroke));
        card.setBackground(bg);
        card.setElevation(dp(18));
        card.setPadding(dp(18), dp(16), dp(18), dp(14));
        card.setClickable(true);
        LinearLayout head = horizontal();
        head.setGravity(Gravity.CENTER_VERTICAL);
        TextView title = text("Filter", 20, color(R.color.text));
        title.setTypeface(Fonts.bold());
        head.addView(title, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        final TextView clear = pill("Clear", color(R.color.track), color(R.color.text), null);
        head.addView(clear);
        card.addView(head, matchWrap(0, dp(12)));
        final EditText find = new EditText(this);
        find.setHint("Find a topic, tag or speaker");
        find.setSingleLine(true);
        find.setTextSize(TypedValue.COMPLEX_UNIT_SP, Fonts.sp(15));
        find.setTypeface(Fonts.regular());
        find.setTextColor(color(R.color.text));
        find.setHintTextColor(color(R.color.subtext));
        find.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS);
        find.setImeOptions(EditorInfo.IME_ACTION_DONE);
        find.setBackground(ripple(color(R.color.track), dp(14), false));
        find.setPadding(dp(14), dp(11), dp(14), dp(11));
        card.addView(find, matchWrap(0, 0));
        ScrollView body = new ScrollView(this);
        body.setVerticalScrollBarEnabled(false);
        body.setOverScrollMode(View.OVER_SCROLL_NEVER);
        final LinearLayout groups = vertical();
        body.addView(groups);
        final Runnable changed = () -> {
            for (TextView c : filterChips) paintChip(c);
            clear.setVisibility(filterCount() > 0 ? View.VISIBLE : View.GONE);
            onChange.run();
        };
        filterGroup(groups, "SHOW", java.util.Arrays.asList(filterChip("Saved verses", fOnly, "saved", changed),
                filterChip("Your notes", fOnly, "notes", changed)));
        filterGroup(groups, "TESTAMENT", java.util.Arrays.asList(filterChip("Old Testament", fTestament, 0, changed),
                filterChip("New Testament", fTestament, 1, changed)));
        List<TextView> yours = new ArrayList<>();
        for (int[] t : topTopics()) yours.add(filterChip(tg.names[t[0]], fTopics, t[0], changed));
        filterGroup(groups, "YOUR TOPICS", yours);
        Integer[] all = new Integer[tg.messages];
        for (int t = 0; t < all.length; t++) all[t] = t;
        java.util.Arrays.sort(all, (x, y) -> tg.names[x].compareToIgnoreCase(tg.names[y]));
        List<TextView> tagChips = new ArrayList<>();
        for (int t : all) tagChips.add(filterChip(tg.names[t], fTopics, t, changed));
        filterGroup(groups, "ALL TAGS", tagChips);
        Integer[] sp = new Integer[tg.oldTestament - tg.messages];
        for (int k = 0; k < sp.length; k++) sp[k] = tg.messages + k;
        java.util.Arrays.sort(sp, (x, y) -> tg.verses[y] - tg.verses[x]);
        List<TextView> spChips = new ArrayList<>();
        for (int t : sp) spChips.add(filterChip(tg.names[t], fSpeakers, t, changed));
        filterGroup(groups, "SPEAKERS", spChips);
        final TextView nothing = note("Nothing by that name");
        nothing.setVisibility(View.GONE);
        groups.addView(nothing, matchWrap(dp(12), 0));
        find.addTextChangedListener(new TextWatcher() {
            @Override
            public void beforeTextChanged(CharSequence q, int a, int b, int c) {
            }

            @Override
            public void onTextChanged(CharSequence q, int a, int b, int c) {
            }

            @Override
            public void afterTextChanged(Editable e) {
                String q = RefSearch.normalizeText(e.toString().trim());
                boolean any = false;
                for (int k = 0; k < groups.getChildCount() - 1; k++) {
                    LinearLayout g = (LinearLayout) groups.getChildAt(k);
                    if (k < 2) {
                        g.setVisibility(q.isEmpty() ? View.VISIBLE : View.GONE);
                        continue;
                    }
                    Flow f = (Flow) g.getChildAt(1);
                    int n = 0;
                    for (int i = 0; i < f.getChildCount(); i++) {
                        View c = f.getChildAt(i);
                        boolean ok = q.isEmpty() || RefSearch.normalizeText(((TextView) c).getText().toString()).contains(q);
                        c.setVisibility(ok ? View.VISIBLE : View.GONE);
                        if (ok) n++;
                    }
                    g.setVisibility(n > 0 ? View.VISIBLE : View.GONE);
                    if (n > 0) any = true;
                }
                nothing.setVisibility(!q.isEmpty() && !any ? View.VISIBLE : View.GONE);
            }
        });
        find.setOnEditorActionListener((v, a, ev) -> {
            hideKeyboard();
            return true;
        });
        clear.setOnClickListener(v -> {
            clearFilter();
            changed.run();
        });
        clear.setVisibility(filterCount() > 0 ? View.VISIBLE : View.GONE);
        card.addView(body, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f));
        LinearLayout foot = horizontal();
        foot.setGravity(Gravity.END);
        foot.addView(pill("Done", color(R.color.text), isNight() ? 0xFF1D2025 : Color.WHITE, v -> closeFilter()));
        card.addView(foot, matchWrap(dp(12), 0));
        FrameLayout.LayoutParams lp = new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT);
        lp.setMargins(dp(12), insetTop + dp(56), dp(12), navBottomInset + dp(12));
        panel.addView(card, lp);
        decor.addView(panel, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
        filterPanel = panel;
        if (!transitionsOn()) return;
        scrim.setAlpha(0f);
        scrim.animate().alpha(1f).setDuration(220).start();
        card.setAlpha(0f);
        card.setTranslationY(dp(40));
        card.setScaleX(0.94f);
        card.setScaleY(0.94f);
        card.animate().alpha(1f).translationY(0f).scaleX(1f).scaleY(1f).setDuration(340)
                .setInterpolator(new OvershootInterpolator(0.8f)).start();
    }

    private void paintChip(TextView c) {
        Object[] sv = (Object[]) c.getTag();
        boolean on = ((java.util.Set<?>) sv[0]).contains(sv[1]);
        if (on) {
            GradientDrawable g = new GradientDrawable(GradientDrawable.Orientation.TL_BR,
                    new int[]{color(R.color.accent_a), color(R.color.accent_b)});
            g.setCornerRadius(dp(18));
            c.setBackground(new RippleDrawable(ColorStateList.valueOf(0x33808080), g, null));
            c.setTextColor(Color.WHITE);
        } else {
            c.setBackground(ripple(color(R.color.track), dp(18), false));
            c.setTextColor(color(R.color.text));
        }
        c.setSelected(on);
    }

    private void closeFilter() {
        final FrameLayout panel = filterPanel;
        if (panel == null) return;
        filterPanel = null;
        hideKeyboard();
        Runnable remove = () -> {
            ViewGroup parent = (ViewGroup) panel.getParent();
            if (parent != null) parent.removeView(panel);
        };
        if (!transitionsOn()) {
            remove.run();
            return;
        }
        View scrim = panel.getChildAt(0), card = panel.getChildAt(1);
        scrim.setOnClickListener(null);
        scrim.animate().alpha(0f).setDuration(200).start();
        card.animate().alpha(0f).translationY(dp(40)).scaleX(0.96f).scaleY(0.96f).setDuration(200)
                .setInterpolator(new AccelerateInterpolator(1.4f)).withEndAction(remove).start();
    }

    // ------------------------------------------------------------------ swipe down on Home to search

    /** The search that comes down over Home: everything behind blurs and the bar drops in from the top. */
    private final class Spot {
        final FrameLayout panel = new FrameLayout(MainActivity.this);
        final View dim = new View(MainActivity.this);
        final LinearLayout bar;
        final ScrollView scroll = new ScrollView(MainActivity.this);
        final SearchBox box;
        float p;
        ValueAnimator anim;

        Spot() {
            dim.setBackgroundColor(isNight() ? 0x52000000 : 0x4DFFFFFF);
            panel.addView(dim, match());
            scroll.setVerticalScrollBarEnabled(false);
            scroll.setOverScrollMode(View.OVER_SCROLL_NEVER);
            TextView cancel = text("Cancel", 16, color(R.color.text));
            cancel.setTypeface(Fonts.bold());
            cancel.setPadding(dp(12), dp(10), dp(4), dp(10));
            cancel.setBackground(ripple(Color.TRANSPARENT, dp(12), false));
            cancel.setOnClickListener(v -> closeSpot(true));
            box = new SearchBox(scroll, true, null, cancel);
            LinearLayout content = vertical();
            content.setPadding(dp(14), 0, dp(14), dp(24));
            content.addView(box.results, matchWrap(0, 0));
            content.setMinimumHeight(getResources().getDisplayMetrics().heightPixels);
            content.setOnClickListener(v -> closeSpot(true)); // a tap on the blur itself closes it
            scroll.addView(content);
            FrameLayout.LayoutParams slp = new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT);
            slp.topMargin = insetTop + dp(72);
            panel.addView(scroll, slp);
            bar = vertical();
            bar.setPadding(dp(14), insetTop + dp(10), dp(14), dp(6));
            bar.addView(box.row, matchWrap(0, 0));
            bar.setClipChildren(false);
            bar.setClipToPadding(false);
            panel.addView(bar, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.TOP));
            panel.setClickable(true);
        }

        void place(float to) {
            p = to;
            float t = Math.min(1f, to);
            dim.setAlpha(t);
            bar.setAlpha(Math.min(1f, to * 1.4f));
            bar.setTranslationY((t - 1) * dp(64) + Math.max(0f, to - 1) * dp(14));
            if (Build.VERSION.SDK_INT >= 31) {
                float r = dp(22) * t;
                appFrame.setRenderEffect(r < 0.5f ? null : RenderEffect.createBlurEffect(r, r, Shader.TileMode.CLAMP));
            }
        }

        void remove() {
            if (Build.VERSION.SDK_INT >= 31) appFrame.setRenderEffect(null);
            ViewGroup parent = (ViewGroup) panel.getParent();
            if (parent != null) parent.removeView(panel);
        }
    }

    private Spot spot;

    private Spot makeSpot() {
        Spot s = new Spot();
        ((ViewGroup) getWindow().getDecorView()).addView(s.panel, new FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
        s.scroll.setAlpha(0f);
        s.place(0f);
        return s;
    }

    private void openSpot(boolean fromPull) {
        if (spot == null) spot = makeSpot();
        final Spot s = spot;
        final float from = s.p;
        s.box.run();
        s.box.focus();
        if (!transitionsOn()) {
            s.place(1f);
            s.scroll.setAlpha(1f);
            return;
        }
        if (s.anim != null) s.anim.cancel();
        s.anim = ValueAnimator.ofFloat(0f, 1f);
        s.anim.setDuration(fromPull ? 320 : 380);
        s.anim.setInterpolator(new OvershootInterpolator(fromPull ? 0.6f : 1f));
        s.anim.addUpdateListener(a -> s.place(from + (1f - from) * (float) a.getAnimatedValue()));
        s.anim.start();
        s.scroll.setTranslationY(-dp(8));
        s.scroll.animate().alpha(1f).translationY(0f).setStartDelay(90).setDuration(260)
                .setInterpolator(new DecelerateInterpolator(1.6f)).start();
    }

    /** Back up and away; at once when a result was opened. */
    private void closeSpot(boolean animate) {
        final Spot s = spot;
        if (s == null) return;
        spot = null;
        clearFilter();
        if (s.anim != null) s.anim.cancel();
        hideKeyboard();
        if (!animate || !transitionsOn()) {
            s.remove();
            return;
        }
        s.panel.setClickable(false);
        final float from = s.p;
        s.scroll.animate().alpha(0f).setStartDelay(0).setDuration(140).start();
        ValueAnimator va = ValueAnimator.ofFloat(0f, 1f);
        va.setDuration(240);
        va.setInterpolator(new AccelerateInterpolator(1.4f));
        va.addUpdateListener(a -> s.place(from * (1f - (float) a.getAnimatedValue())));
        va.addListener(new AnimatorListenerAdapter() {
            @Override
            public void onAnimationEnd(Animator a) {
                s.remove();
            }
        });
        va.start();
    }

    /** The pull let go short of opening: the search goes back up. */
    private void dropSpot() {
        final Spot s = spot;
        if (s == null) return;
        spot = null;
        final float from = s.p;
        ValueAnimator va = ValueAnimator.ofFloat(0f, 1f);
        va.setDuration(200);
        va.setInterpolator(new DecelerateInterpolator(1.6f));
        va.addUpdateListener(a -> s.place(from * (1f - (float) a.getAnimatedValue())));
        va.addListener(new AnimatorListenerAdapter() {
            @Override
            public void onAnimationEnd(Animator a) {
                s.remove();
            }
        });
        va.start();
    }

    /** Verse text with every occurrence of {@code needle} in bold. */
    private CharSequence highlight(String text, String needle) {
        SpannableString s = new SpannableString(text);
        if (needle == null || needle.isEmpty()) return s; // nothing typed (only a filter): nothing to mark
        String norm = RefSearch.normalizeText(text);
        if (norm.length() != text.length()) return s;
        for (int at = norm.indexOf(needle); at >= 0; at = norm.indexOf(needle, at + needle.length())) {
            s.setSpan(new StyleSpan(Typeface.BOLD), at, at + needle.length(), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
            s.setSpan(new ForegroundColorSpan(color(R.color.text)), at, at + needle.length(),
                    Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
        }
        return s;
    }

    private View resultRow(String title, CharSequence subtitle, int maxLines, View.OnClickListener click) {
        LinearLayout row = vertical();
        row.setPadding(dp(16), dp(12), dp(16), dp(12));
        row.setBackground(ripple(color(R.color.surface), dp(16), true));
        row.setOnClickListener(click);
        TextView t = text(title, 16, color(R.color.text));
        t.setTypeface(Fonts.bold());
        row.addView(t);
        if (subtitle != null && subtitle.length() > 0) {
            TextView s = text("", 14, color(R.color.subtext));
            s.setText(subtitle);
            s.setMaxLines(maxLines);
            s.setEllipsize(TextUtils.TruncateAt.END);
            row.addView(s, matchWrap(dp(2), 0));
        }
        return row;
    }

    private TextView note(String s) {
        TextView t = text(s, 13, color(R.color.subtext));
        t.setPadding(dp(4), 0, dp(4), 0);
        return t;
    }

    private void openBook(int b) {
        browseBook = b;
        if (bible.chapterCount(b) == 1) showVerses(b, 1);
        else showChapters(b);
    }

    private void showChapters(int b) {
        finishSwipe();
        screen = SCREEN_CHAPTERS;
        browseBook = b;
        LinearLayout col = browseScaffold(Bible.NAMES[b], "Choose a chapter");
        String[] labels = new String[bible.chapterCount(b)];
        for (int i = 0; i < labels.length; i++) labels[i] = String.valueOf(i + 1);
        col.addView(grid(labels, 5, i -> showVerses(b, i + 1)));
    }

    private void showVerses(int b, int ch) {
        finishSwipe();
        screen = SCREEN_VERSES;
        browseBook = b;
        prefs.edit().putInt("browse_verses_book", b).putInt("browse_verses_chapter", ch).apply();
        String name = b == 18 ? "Psalm" : Bible.NAMES[b];
        String title = bible.chapterCount(b) == 1 ? Bible.NAMES[b] : name + " " + ch;
        LinearLayout col = browseScaffold(title, "Choose a verse to start scrolling from");
        final int start = bible.chapterStart[b][ch - 1];
        final int end = bible.chapterEnd(b, ch);
        String[] labels = new String[end - start];
        for (int i = 0; i < labels.length; i++) labels[i] = String.valueOf(bible.verse[start + i]);
        col.addView(grid(labels, 5, i -> showFeed(MODE_READ, start + i)));
    }

    /** Common layout for the browse screens; returns the column to fill. */
    private LinearLayout browseScaffold(String title, String subtitle) {
        clearScreen();
        setLightBars(!isNight());
        cascadeIndex = 0;
        ScrollView scroll = new ScrollView(this);
        LinearLayout col = vertical();
        col.setPadding(dp(16), dp(8), dp(16), dp(24));
        scroll.addView(col);
        insets(col, true, true);
        addHeader(col, title, subtitle);
        root.addView(scroll, match());
        addStatusScrim();
        runTransition();
        return col;
    }

    /** Back arrow, title and an optional line under it. */
    private void addHeader(LinearLayout col, String title, String subtitle) {
        LinearLayout header = horizontal();
        header.setGravity(Gravity.CENTER_VERTICAL);
        TextView back = text("‹", 30, color(R.color.text));
        back.setGravity(Gravity.CENTER);
        back.setBackground(ripple(Color.TRANSPARENT, dp(24), false));
        back.setOnClickListener(v -> handleBack());
        back.setContentDescription("Back");
        header.addView(back, new LinearLayout.LayoutParams(dp(48), dp(48)));
        TextView t = text(title, 24, color(R.color.text));
        t.setTypeface(Fonts.bold());
        header.addView(t, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        col.addView(header, matchWrap(0, subtitle == null ? dp(4) : 0));
        if (subtitle != null) {
            TextView s = text(subtitle, 14, color(R.color.subtext));
            s.setPadding(dp(48), 0, 0, 0);
            col.addView(s, matchWrap(0, dp(12)));
        }
    }

    private void sectionLabel(LinearLayout col, String s) {
        TextView t = text(s.toUpperCase(Locale.getDefault()), 12, color(R.color.subtext));
        t.setTypeface(Fonts.bold());
        t.setLetterSpacing(0.1f);
        t.setPadding(dp(4), 0, dp(4), 0);
        col.addView(t, matchWrap(dp(16), dp(8)));
    }

    /** A grid of tiles that pop in one after another, row by row, shortly after the screen slides in. */
    private LinearLayout grid(String[] labels, int cols, IntConsumer onClick) {
        LinearLayout g = vertical();
        for (int r = 0; r * cols < labels.length; r++) {
            LinearLayout row = horizontal();
            for (int c = 0; c < cols; c++) {
                final int i = r * cols + c;
                LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, dp(52), 1f);
                lp.setMargins(dp(4), dp(4), dp(4), dp(4));
                if (i < labels.length) {
                    TextView cell = text(labels[i], 15, color(R.color.text));
                    cell.setGravity(Gravity.CENTER);
                    cell.setSingleLine(true);
                    cell.setPadding(dp(8), 0, dp(8), 0);
                    cell.setBackground(ripple(color(R.color.surface), dp(14), true));
                    cell.setOnClickListener(v -> onClick.accept(i));
                    row.addView(cell, lp);
                    // ~12 ms apart, capped so even long lists finish within ~0.4 s.
                    popIn(cell, 70 + Math.min(cascadeIndex++, 28) * 12L);
                } else {
                    row.addView(new View(this), lp);
                }
            }
            g.addView(row);
        }
        return g;
    }

    // ------------------------------------------------------------------ helpers

    private int dailyIndex() {
        int[] list = bible.daily;
        long day = LocalDate.now().toEpochDay();
        return list[(int) Math.floorMod(day, (long) list.length)];
    }

    /** Shuffle as it was left, with the verses ahead chosen from the likes there are now. */
    private void ensureShuffle() {
        if (shuffle == null) {
            long seed = prefs.getLong("shuffle_seed", 0L);
            if (seed == 0L) {
                seed = new Random().nextLong() | 1L;
                prefs.edit().putLong("shuffle_seed", seed).apply();
            }
            int[] random = ShuffleFeed.randomOrder(seed, bible.count);
            int first, next;
            int[] kept;
            String list = prefs.getString("shuffle_feed", "");
            if (list.isEmpty()) {
                // From before there was an algorithm: Shuffle was this order, up to shuffle_pos.
                int pos = Math.max(0, Math.min(random.length - 1, prefs.getInt("shuffle_pos", 0)));
                first = Math.max(0, pos + 1 - ShuffleFeed.REMEMBER);
                kept = Arrays.copyOfRange(random, first, pos + 1);
                next = pos + 1;
            } else {
                first = prefs.getInt("shuffle_first", 0);
                next = prefs.getInt("shuffle_next", 0);
                String[] ids = list.split(",");
                kept = new int[ids.length];
                for (int k = 0; k < ids.length; k++) {
                    int id = Integer.parseInt(ids[k]);
                    kept[k] = bible.indexAtOrAfter(id >> 16, id >> 8 & 0xFF, id & 0xFF);
                }
            }
            shuffle = new ShuffleFeed(new Algorithm(bible.tags, bible.count), random, first, kept, next,
                    new Random());
        }
        shuffle.setLikes(likeIndexes());
    }

    /** Remembers the verses seen in Shuffle (by book, chapter and verse, like the likes). */
    private void saveShuffle(int place) {
        int to = shuffle.seen();
        int from = Math.max(shuffle.first(), Math.min(place, to + 1 - ShuffleFeed.REMEMBER));
        StringBuilder s = new StringBuilder((to + 1 - from) * 8);
        for (int k = from; k <= to; k++) {
            if (k > from) s.append(',');
            s.append(Likes.idOf(bible, shuffle.at(k)));
        }
        prefs.edit().putString("shuffle_feed", s.toString()).putInt("shuffle_first", from)
                .putInt("shuffle_next", shuffle.randomNext()).apply();
    }

    /**
     * The likes the algorithm learns from, as verses of this translation, most recently liked first:
     * none while it's off, and only those since it was last cleared.
     */
    private int[] likeIndexes() {
        if (!algorithmOn()) return new int[0];
        long cleared = prefs.getLong("algorithm_cleared", 0L);
        List<Integer> ids = likes.newestFirst();
        int[] out = new int[ids.size()];
        int n = 0;
        for (int id : ids) {
            if (likes.time(id) <= cleared) break; // this one and all older ones are cleared
            int i = Likes.indexIn(bible, id);
            if (i >= 0) out[n++] = i;
        }
        return Arrays.copyOf(out, n);
    }

    private void share(int i) {
        String body = "“" + bible.text[i] + "”\n— " + bible.ref(i) + " (" + bible.abbr + ")";
        Intent send = new Intent(Intent.ACTION_SEND)
                .setType("text/plain")
                .putExtra(Intent.EXTRA_TEXT, body);
        startActivity(Intent.createChooser(send, null));
    }

    private LinearLayout action(String title, String subtitle, View.OnClickListener click) {
        LinearLayout row = vertical();
        row.setPadding(dp(18), dp(16), dp(18), dp(16));
        row.setBackground(ripple(color(R.color.surface), dp(18), true));
        row.setOnClickListener(click);
        TextView t = text(title, 17, color(R.color.text));
        t.setTypeface(Fonts.bold());
        row.addView(t);
        TextView s = text(subtitle, 14, color(R.color.subtext));
        row.addView(s, matchWrap(dp(2), 0));
        return row;
    }

    /** Loads a translation on a background thread; falls back to the WEB if it can't be read. */
    private Bible loadBible(int translation) {
        try {
            return Bible.get(this, translation);
        } catch (RuntimeException e) {
            if (translation == 0) throw e;
            prefs.edit().putInt("translation", 0).commit();
            return Bible.get(this, 0);
        }
    }

    // ------------------------------------------------------------------ settings

    /**
     * Opens the settings card. It grows out of the gear (top right of the home screen) while the
     * screen behind dims and the gear turns; its sections pop in one after another.
     */
    /** Settings is a screen of its own: a list of what can be changed, each with a page of its own. */
    private void openSettings(boolean animate) {
        if (bible == null) return;
        navDir = 1;
        showSettings("");
    }

    private String settingsPage = "";
    private String openPicker = ""; // the colour picker open on the Theme page, kept across a rebuild
    private TextView reminderStatus;
    private int keepSettingsTop = -1, keepSettingsScroll;

    private static String pageTitle(String page) {
        switch (page) {
            case "translation": return "Translation";
            case "look": return "Theme";
            case "text": return "Text";
            case "reminder": return "Daily notification";
            case "shuffle": return "Shuffle";
            case "progress": return "Reading progress";
            default: return "Settings";
        }
    }

    private void showSettings(String page) {
        finishSwipe();
        screen = SCREEN_SETTINGS;
        settingsPage = page;
        translationStatus = null;
        algorithmStatus = null;
        progressStatus = null;
        reminderStatus = null;
        final LinearLayout col = browseScaffold(pageTitle(page), null);
        final ScrollView scroll = (ScrollView) col.getParent();
        java.util.List<View> parts = new ArrayList<>();
        switch (page) {
            case "": {
                String[] themes = {"Colorful", "Light", "Dark", "Custom"};
                int st = prefs.getInt("bg_style", BG_COLORFUL);
                String font = fontName(prefs.getString(Fonts.FONT, ""));
                parts.add(action("Translation", bible.title, v -> goSettings("translation")));
                parts.add(action("Theme", st >= 0 && st < 4 ? themes[st] : "Colorful", v -> goSettings("look")));
                parts.add(action("Text", prefs.getInt(Fonts.SCALE, 100) + "% · " + (font == null ? "Default font" : font)
                        + " · " + Fonts.lines(prefs) + " lines a verse", v -> goSettings("text")));
                parts.add(action("Daily notification", prefs.getInt(ReminderJob.ON, 0) == 0 ? "Off"
                        : "Each day at " + timeText(ReminderJob.time(prefs)), v -> goSettings("reminder")));
                parts.add(action("Shuffle", algorithmOn() ? "Learns from the verses you save" : "Random verses", v -> goSettings("shuffle")));
                parts.add(action("Reading progress", progressState(), v -> goSettings("progress")));
                parts.add(action("Replay the tour", "A quick look at how to get around", v -> {
                    navDir = -1;
                    showHome();
                    root.postDelayed(this::showTutorial, transitionsOn() ? 260 : 0);
                }));
                for (View v : parts) col.addView(v, matchWrap(0, dp(10)));
                break;
            }
            case "translation": {
                int n = Bible.TRANSLATION_ABBR.length;
                int[] tValues = new int[n];
                for (int i = 0; i < n; i++) tValues[i] = i;
                LinearLayout s1 = settingSection(col, "Translation", Bible.TRANSLATION_ABBR, tValues,
                        "translation", 0, this::switchTranslation);
                translationStatus = text(bible.title, 13, color(R.color.subtext));
                translationStatus.setPadding(dp(4), 0, dp(4), 0);
                s1.addView(translationStatus, matchWrap(dp(8), 0));
                parts.add(s1);
                break;
            }
            case "look": {
                LinearLayout s2 = settingSection(col, "Theme", new String[]{"Colorful", "Light", "Dark", "Custom"},
                        new int[]{BG_COLORFUL, BG_BLUR_LIGHT, BG_BLUR_DARK, BG_CUSTOM}, "bg_style", BG_COLORFUL,
                        v -> switchTheme());
                s2.addView(bubbleControls(), matchWrap(dp(10), 0));
                parts.add(s2);
                break;
            }
            case "text": {
                LinearLayout box = vertical();
                box.addView(sliderRow("Size", Fonts.SCALE, 80, 150, 5, 100, v -> v + "%", v -> { }, v -> switchTheme()),
                        matchWrap(dp(8), 0));
                box.addView(sliderRow("Lines a verse page shows", Fonts.LINES, 3, 12, 1, 6, String::valueOf, v -> { }, v -> { }),
                        matchWrap(dp(8), 0));
                TextView fl = text("FONT", 12, color(R.color.subtext));
                fl.setTypeface(Fonts.bold());
                fl.setLetterSpacing(0.1f);
                fl.setPadding(dp(4), 0, dp(4), 0);
                box.addView(fl, matchWrap(dp(22), dp(10)));
                box.addView(fontChips(), matchWrap(0, 0));
                col.addView(box, matchWrap(0, 0));
                parts.add(box);
                break;
            }
            case "reminder": {
                // A notification with the verse of the day, at the time you choose (off until turned on).
                LinearLayout s5 = settingSection(col, "Daily notification", new String[]{"On", "Off"}, new int[]{1, 0},
                        ReminderJob.ON, 0, this::reminderChanged);
                reminderStatus = text(reminderState(), 13, color(R.color.subtext));
                reminderStatus.setPadding(dp(4), 0, dp(4), 0);
                s5.addView(reminderStatus, matchWrap(dp(8), 0));
                LinearLayout row = horizontal();
                row.setGravity(Gravity.CENTER_VERTICAL);
                row.setPadding(dp(16), dp(14), dp(16), dp(14));
                row.setBackground(ripple(color(R.color.track), dp(15), false));
                TextView name = text("Time", 15, color(R.color.text));
                row.addView(name, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
                final TextView when = text(timeText(ReminderJob.time(prefs)), 15, color(R.color.text));
                when.setTypeface(Fonts.bold());
                row.addView(when);
                row.setContentDescription("Notification time");
                row.setOnClickListener(v -> {
                    bump(v);
                    int t = ReminderJob.time(prefs);
                    new android.app.TimePickerDialog(this, (tp, hh, mm) -> {
                        prefs.edit().putInt(ReminderJob.TIME, hh * 60 + mm).apply();
                        when.setText(timeText(hh * 60 + mm));
                        if (reminderStatus != null) reminderStatus.setText(reminderState());
                        ReminderJob.schedule(this);
                    }, t / 60, t % 60, android.text.format.DateFormat.is24HourFormat(this)).show();
                });
                s5.addView(row, matchWrap(dp(12), 0));
                parts.add(s5);
                break;
            }
            case "shuffle": {
                LinearLayout s3 = settingSection(col, "Shuffle algorithm", new String[]{"On", "Off"}, new int[]{1, 0},
                        "algorithm", 1, v -> algorithmChanged());
                algorithmStatus = text(algorithmState(), 13, color(R.color.subtext));
                algorithmStatus.setPadding(dp(4), 0, dp(4), 0);
                s3.addView(algorithmStatus, matchWrap(dp(8), 0));
                s3.addView(clearButton("Clear algorithm",
                        () -> prefs.edit().putLong("algorithm_cleared", System.currentTimeMillis()).apply()), matchWrap(dp(10), 0));
                parts.add(s3);
                break;
            }
            case "progress": {
                LinearLayout s4 = vertical();
                TextView l4 = text("READING PROGRESS", 12, color(R.color.subtext));
                l4.setTypeface(Fonts.bold());
                l4.setLetterSpacing(0.1f);
                l4.setPadding(dp(4), 0, dp(4), 0);
                s4.addView(l4, matchWrap(dp(18), dp(8)));
                progressStatus = text(progressState(), 13, color(R.color.subtext));
                progressStatus.setPadding(dp(4), 0, dp(4), 0);
                s4.addView(progressStatus, matchWrap(0, 0));
                s4.addView(clearButton("Clear progress", () -> {
                    progress.clearReading();
                    if (progressStatus != null) progressStatus.setText(progressState());
                    refreshStats(false);
                }), matchWrap(dp(10), 0));
                col.addView(s4, matchWrap(0, 0));
                parts.add(s4);
                break;
            }
            default:
                break;
        }
        if (keepSettingsScroll > 0) {
            final int y = keepSettingsScroll;
            scroll.post(() -> scroll.scrollTo(0, y));
            keepSettingsScroll = 0;
        }
        for (int i = 0; i < parts.size(); i++) popIn(parts.get(i), 70 + i * 40);
    }

    /** The screen's scroller (the newest one in root). */
    private static ScrollView scrollOf(ViewGroup g) {
        for (int i = g.getChildCount() - 1; i >= 0; i--) if (g.getChildAt(i) instanceof ScrollView) return (ScrollView) g.getChildAt(i);
        return null;
    }

    private void goSettings(String page) {
        navDir = 1;
        showSettings(page);
    }

    private String timeText(int minutes) {
        java.time.LocalTime t = java.time.LocalTime.of(minutes / 60, minutes % 60);
        return android.text.format.DateFormat.getTimeFormat(this).format(
                java.util.Date.from(t.atDate(java.time.LocalDate.now()).atZone(java.time.ZoneId.systemDefault()).toInstant()));
    }

    /** A slider with its value beside its name. */
    private View sliderRow(String label, final String key, final int min, final int max, final int step, int def,
                           final java.util.function.IntFunction<String> fmt, final IntConsumer onInput, final IntConsumer onCommit) {
        LinearLayout box = vertical();
        LinearLayout top = horizontal();
        top.setGravity(Gravity.CENTER_VERTICAL);
        top.setPadding(dp(4), 0, dp(4), 0);
        top.addView(text(label, 15, color(R.color.text)), new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        final TextView value = text(fmt.apply(prefs.getInt(key, def)), 13, color(R.color.subtext));
        value.setTypeface(Fonts.bold());
        top.addView(value);
        box.addView(top, matchWrap(0, 0));
        SeekBar bar = new SeekBar(this);
        bar.setMax((max - min) / step);
        bar.setProgress((Math.max(min, Math.min(max, prefs.getInt(key, def))) - min) / step);
        bar.setProgressTintList(ColorStateList.valueOf(color(R.color.accent_b)));
        bar.setProgressBackgroundTintList(ColorStateList.valueOf(color(R.color.text)));
        bar.setThumbTintList(ColorStateList.valueOf(color(R.color.accent_b)));
        bar.setContentDescription(label);
        bar.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener() {
            @Override
            public void onProgressChanged(SeekBar sb, int p, boolean fromUser) {
                if (!fromUser) return;
                int v = min + p * step;
                value.setText(fmt.apply(v));
                prefs.edit().putInt(key, v).apply();
                onInput.accept(v);
            }

            @Override
            public void onStartTrackingTouch(SeekBar sb) {
                sb.getParent().requestDisallowInterceptTouchEvent(true);
            }

            @Override
            public void onStopTrackingTouch(SeekBar sb) {
                onCommit.accept(min + sb.getProgress() * step);
            }
        });
        box.addView(bar, matchWrap(dp(4), 0));
        return box;
    }

    /** The theme's bubbles: their colour, speed and number (and on Custom, the background's colour first). */
    private View bubbleControls() {
        LinearLayout box = vertical();
        box.setPadding(dp(14), dp(4), dp(14), dp(12));
        box.setBackground(ripple(color(R.color.track), dp(15), false));
        final boolean light = lightLook(prefs);
        Runnable restyle = () -> { if (background != null) applyCustom(background); };
        Runnable flip = () -> { if (lightLook(prefs) != light) switchTheme(); };
        if (prefs.getInt("bg_style", BG_COLORFUL) == BG_CUSTOM) {
            box.addView(colorRow("Background", "custom_bg", DEF_BG, restyle, flip), matchWrap(0, 0));
        }
        box.addView(colorRow("Bubbles", bubbleKey("bubble_color"), DEF_BUBBLE, restyle, () -> { }), matchWrap(0, 0));
        box.addView(sliderRow("Bubble speed", bubbleKey("bubble_speed"), 0, 300, 10, 100,
                v -> v == 0 ? "Still" : (v % 100 == 0 ? String.valueOf(v / 100) : String.valueOf(v / 100f)) + "×",
                v -> restyle.run(), v -> { }), matchWrap(dp(8), 0));
        box.addView(sliderRow("Bubble amount", bubbleKey("bubble_amount"), 0, 40, 1, 14,
                v -> v == 0 ? "None" : String.valueOf(v), v -> restyle.run(), v -> { }), matchWrap(dp(8), 0));
        return box;
    }

    private static final int[] PRESETS = {0x312E81, 0x0F172A, 0x14532D, 0x7F1D1D, 0x581C87, 0x0E7490, 0xB45309,
            0x1F2937, 0xF5F5F4, 0xFDE68A, 0xBFDBFE, 0xFBCFE8, 0xFFFFFF, 0xF97316, 0x22C55E, 0x000000};

    /** A colour of your own: tap the swatch for presets and hue, saturation and brightness sliders. */
    private View colorRow(String label, final String key, final int def, final Runnable onInput, final Runnable onCommit) {
        final LinearLayout box = vertical();
        LinearLayout row = horizontal();
        row.setGravity(Gravity.CENTER_VERTICAL);
        row.setMinimumHeight(dp(52));
        row.addView(text(label, 15, color(R.color.text)), new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        final View swatch = new View(this);
        final GradientDrawable sw = new GradientDrawable();
        sw.setShape(GradientDrawable.OVAL);
        sw.setColor(0xFF000000 | prefs.getInt(key, def));
        sw.setStroke(dp(1.5f), color(R.color.stroke));
        swatch.setBackground(sw);
        swatch.setElevation(dp(2));
        row.addView(swatch, new LinearLayout.LayoutParams(dp(34), dp(34)));
        row.setContentDescription(label + " colour");
        box.addView(row, matchWrap(0, 0));
        final LinearLayout picker = vertical();
        picker.setVisibility(key.equals(openPicker) ? View.VISIBLE : View.GONE);
        box.addView(picker, matchWrap(0, dp(6)));
        final float[] hsv = new float[3];
        Color.colorToHSV(0xFF000000 | prefs.getInt(key, def), hsv);
        final SeekBar[] bars = new SeekBar[3];
        final Runnable[] paintBars = new Runnable[1];
        final IntConsumer set = c -> {
            prefs.edit().putInt(key, c & 0xFFFFFF).apply();
            sw.setColor(0xFF000000 | c);
            onInput.run();
        };
        Flow presets = new Flow(this, dp(8), dp(8));
        for (final int pc : PRESETS) {
            View dot = new View(this);
            GradientDrawable d = new GradientDrawable();
            d.setShape(GradientDrawable.OVAL);
            d.setColor(0xFF000000 | pc);
            d.setStroke(dp(1), color(R.color.stroke));
            dot.setBackground(d);
            dot.setOnClickListener(v -> {
                bump(v);
                Color.colorToHSV(0xFF000000 | pc, hsv);
                paintBars[0].run();
                set.accept(pc);
                onCommit.run();
            });
            presets.addView(dot, new ViewGroup.LayoutParams(dp(30), dp(30)));
        }
        picker.addView(presets, matchWrap(dp(4), dp(8)));
        String[] names = {"Hue", "Saturation", "Brightness"};
        for (int k = 0; k < 3; k++) {
            final int which = k;
            SeekBar b = new SeekBar(this);
            b.setMax(k == 0 ? 360 : 100);
            b.setContentDescription(label + " " + names[k].toLowerCase(Locale.ROOT));
            b.setThumbTintList(ColorStateList.valueOf(Color.WHITE));
            b.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener() {
                @Override
                public void onProgressChanged(SeekBar sb, int p, boolean fromUser) {
                    if (!fromUser) return;
                    hsv[which] = which == 0 ? p : p / 100f;
                    paintBars[0].run();
                    set.accept(Color.HSVToColor(hsv));
                }

                @Override
                public void onStartTrackingTouch(SeekBar sb) {
                    sb.getParent().requestDisallowInterceptTouchEvent(true);
                }

                @Override
                public void onStopTrackingTouch(SeekBar sb) {
                    onCommit.run();
                }
            });
            bars[k] = b;
            picker.addView(b, matchWrap(dp(6), 0));
        }
        // Each bar shows what it would do: the rainbow, then from grey to the colour, then from black.
        paintBars[0] = () -> {
            int[] hues = new int[7];
            for (int i = 0; i < 7; i++) hues[i] = Color.HSVToColor(new float[]{i * 60f, 1f, 1f});
            int full = Color.HSVToColor(new float[]{hsv[0], 1f, Math.max(0.2f, hsv[2])});
            int grey = Color.HSVToColor(new float[]{hsv[0], 0f, Math.max(0.2f, hsv[2])});
            int[][] stops = {hues, {grey, full}, {0xFF000000, Color.HSVToColor(new float[]{hsv[0], hsv[1], 1f})}};
            for (int k = 0; k < 3; k++) {
                GradientDrawable g = new GradientDrawable(GradientDrawable.Orientation.LEFT_RIGHT, stops[k]);
                g.setCornerRadius(dp(4));
                g.setSize(1, dp(8));
                bars[k].setProgressDrawable(g);
                bars[k].setProgress(k == 0 ? Math.round(hsv[0]) : Math.round(hsv[k] * 100));
            }
        };
        paintBars[0].run();
        row.setOnClickListener(v -> {
            bump(swatch);
            boolean open = picker.getVisibility() != View.VISIBLE;
            picker.setVisibility(open ? View.VISIBLE : View.GONE);
            openPicker = open ? key : "";
            if (open && transitionsOn()) {
                picker.setAlpha(0f);
                picker.setTranslationY(-dp(8));
                picker.animate().alpha(1f).translationY(0f).setDuration(220).setInterpolator(new DecelerateInterpolator(1.6f)).start();
            }
        });
        return box;
    }

    // ------------------------------------------------------------------ fonts

    /** Fonts you imported: [{"id": file name, "name": shown name}]. */
    private org.json.JSONArray importedFonts() {
        try {
            return new org.json.JSONArray(prefs.getString("fonts", "[]"));
        } catch (JSONException e) {
            return new org.json.JSONArray();
        }
    }

    private String fontName(String id) {
        if (id.isEmpty()) return null;
        org.json.JSONArray a = importedFonts();
        for (int i = 0; i < a.length(); i++) {
            org.json.JSONObject o = a.optJSONObject(i);
            if (o != null && id.equals(o.optString("id"))) return o.optString("name", "Font");
        }
        return null;
    }

    private View chip(String label, boolean on, Typeface face, View.OnClickListener click) {
        TextView c = text(label, 14, on ? Color.WHITE : color(R.color.text));
        c.setTypeface(face != null ? Typeface.create(face, Typeface.BOLD) : Fonts.bold());
        c.setSingleLine(true);
        c.setEllipsize(android.text.TextUtils.TruncateAt.END);
        c.setPadding(dp(14), dp(8), dp(14), dp(8));
        if (on) {
            GradientDrawable g = new GradientDrawable(GradientDrawable.Orientation.TL_BR,
                    new int[]{color(R.color.accent_a), color(R.color.accent_b)});
            g.setCornerRadius(dp(18));
            c.setBackground(new RippleDrawable(ColorStateList.valueOf(0x33808080), g, null));
        } else c.setBackground(ripple(color(R.color.track), dp(18), false));
        c.setOnClickListener(click);
        return c;
    }

    private View fontChips() {
        Flow f = new Flow(this, dp(8), dp(8));
        final String cur = prefs.getString(Fonts.FONT, "");
        f.addView(chip("Default", cur.isEmpty(), null, v -> chooseFont("")));
        org.json.JSONArray a = importedFonts();
        for (int i = 0; i < a.length(); i++) {
            org.json.JSONObject o = a.optJSONObject(i);
            if (o == null) continue;
            final String id = o.optString("id"), name = o.optString("name", "Font");
            Typeface face = null;
            try {
                face = Typeface.createFromFile(new java.io.File(Fonts.dir(this), id));
            } catch (RuntimeException ignored) {
                // shown in the app's own font
            }
            View c = chip(name, id.equals(cur), face, v -> chooseFont(id));
            c.setOnLongClickListener(v -> {
                removeFont(id, name);
                return true;
            });
            c.setContentDescription(name + ". Hold to remove");
            f.addView(c);
        }
        View add = chip("+ Import font", false, null, v -> {
            Intent i = new Intent(Intent.ACTION_OPEN_DOCUMENT).setType("*/*")
                    .putExtra(Intent.EXTRA_MIME_TYPES, new String[]{"font/ttf", "font/otf", "font/sfnt", "application/x-font-ttf",
                            "application/x-font-otf", "application/font-sfnt", "application/vnd.ms-opentype", "application/octet-stream"});
            startFilePicker(i, REQUEST_FONT);
        });
        f.addView(add);
        if (a.length() > 0) {
            TextView hint = text("Hold a font to remove it", 12, color(R.color.subtext));
            LinearLayout box = vertical();
            box.addView(f, matchWrap(0, 0));
            hint.setPadding(dp(4), 0, dp(4), 0);
            box.addView(hint, matchWrap(dp(10), 0));
            return box;
        }
        return f;
    }

    private void chooseFont(String id) {
        if (id.equals(prefs.getString(Fonts.FONT, ""))) return;
        prefs.edit().putString(Fonts.FONT, id).apply();
        switchTheme();
    }

    private void removeFont(String id, String name) {
        org.json.JSONArray a = importedFonts(), b = new org.json.JSONArray();
        for (int i = 0; i < a.length(); i++) {
            org.json.JSONObject o = a.optJSONObject(i);
            if (o != null && !id.equals(o.optString("id"))) b.put(o);
        }
        //noinspection ResultOfMethodCallIgnored
        new java.io.File(Fonts.dir(this), id).delete();
        SharedPreferences.Editor e = prefs.edit().putString("fonts", b.toString());
        if (id.equals(prefs.getString(Fonts.FONT, ""))) e.putString(Fonts.FONT, "");
        e.apply();
        say(name + " removed");
        switchTheme();
    }

    /** A .ttf or .otf from the phone: kept in the app's files, then the font of the whole app. */
    private void importFont(final Uri uri) {
        new Thread(() -> {
            String name = "Font";
            try (android.database.Cursor c = getContentResolver().query(uri, new String[]{android.provider.OpenableColumns.DISPLAY_NAME}, null, null, null)) {
                if (c != null && c.moveToFirst()) name = c.getString(0);
            } catch (RuntimeException ignored) {
                // keep "Font"
            }
            name = name.replaceAll("\\.[^.]+$", "").replaceAll("[-_]+", " ").trim();
            if (name.isEmpty()) name = "Font";
            if (name.length() > 40) name = name.substring(0, 40);
            final String id = Long.toString(System.currentTimeMillis(), 36) + ".font";
            java.io.File out = new java.io.File(Fonts.dir(this), id);
            boolean ok;
            try (InputStream in = getContentResolver().openInputStream(uri); OutputStream o = new java.io.FileOutputStream(out)) {
                byte[] buf = new byte[1 << 14];
                long total = 0;
                for (int k; (k = in.read(buf)) > 0; ) {
                    o.write(buf, 0, k);
                    total += k;
                    if (total > 30_000_000) throw new IOException("too big");
                }
                ok = true;
            } catch (IOException | RuntimeException e) {
                ok = false;
            }
            if (ok) {
                try {
                    Typeface t = Typeface.createFromFile(out);
                    android.graphics.Paint pt = new android.graphics.Paint();
                    pt.setTypeface(t);
                    ok = t != null && pt.measureText("Verse") > 0 && t != Typeface.DEFAULT;
                } catch (RuntimeException e) {
                    ok = false;
                }
            }
            if (!ok) //noinspection ResultOfMethodCallIgnored
                out.delete();
            final boolean good = ok;
            final String shown = name;
            runOnUiThread(() -> {
                if (!good) {
                    say("That file isn’t a font this phone can use");
                    return;
                }
                org.json.JSONArray a = importedFonts();
                try {
                    a.put(new org.json.JSONObject().put("id", id).put("name", shown));
                } catch (JSONException ignored) {
                    // plain strings
                }
                prefs.edit().putString("fonts", a.toString()).putString(Fonts.FONT, id).apply();
                say(shown + " imported");
                switchTheme();
            });
        }, "font-import").start();
    }

    private TextView algorithmStatus;

    private boolean algorithmOn() {
        return prefs.getInt("algorithm", 1) != 0;
    }

    private String shuffleSubtitle() {
        return algorithmOn() ? "An endless feed that learns what you like" : "An endless feed of random verses";
    }

    /** What Shuffle does, under the algorithm's switch in settings. */
    private String algorithmState() {
        return algorithmOn() ? "Shuffle follows your likes" : "Shuffle is completely random";
    }

    private void algorithmChanged() {
        if (homeShuffle != null) homeShuffle.setText(shuffleSubtitle());
        if (algorithmStatus != null) algorithmStatus.setText(algorithmState());
    }

    /** "Clear algorithm" and "Clear progress": tap, slide right, then slide back to clear. The saved verses stay. */
    private View clearButton(final String label, final Runnable clear) {
        return new ClearSlider(this, label, clear, color(R.color.track), color(R.color.text),
                color(R.color.accent_a), color(R.color.accent_b));
    }

    private String progressState() {
        int n = progress.total(bible);
        return verseCount(n) + " read · " + Progress.percent(n, bible.count) + " of the Bible";
    }

    private static String verseCount(int n) {
        return n == 1 ? "1 verse" : String.format(Locale.getDefault(), "%,d verses", n);
    }

    private static String dayCount(int n) {
        return n == 1 ? "1 day" : String.format(Locale.getDefault(), "%,d days", n);
    }

    // ------------------------------------------------------------------ streak and progress

    private int flameColor() {
        return isNight() ? 0xFFFDBA74 : color(R.color.accent_b);
    }

    private Meter meter() {
        return isNight() ? new Meter(this, color(R.color.track), 0xFFC4B5FD, 0xFFF2F1F6)
                : new Meter(this, color(R.color.track), color(R.color.accent_a), color(R.color.accent_b));
    }

    /** The streak, beside the gear: a flame and the days in a row. */
    private View streakPill() {
        int n = progress.streak();
        LinearLayout st = horizontal();
        st.setGravity(Gravity.CENTER_VERTICAL);
        st.setPadding(dp(11), 0, dp(15), 0);
        st.setBackground(ripple(color(R.color.surface), dp(22), true));
        ImageView flame = new ImageView(this);
        flame.setImageResource(R.drawable.ic_flame);
        flame.setImageTintList(ColorStateList.valueOf(flameColor()));
        LinearLayout.LayoutParams fl = new LinearLayout.LayoutParams(dp(22), dp(22));
        fl.rightMargin = dp(5);
        st.addView(flame, fl);
        homeStreak = text(String.valueOf(n), 17, color(R.color.text));
        homeStreak.setTypeface(Fonts.bold());
        st.addView(homeStreak);
        st.setContentDescription("Streak: " + dayCount(n));
        st.setOnClickListener(v -> {
            bump(v);
            showStreak();
        });
        homeFlame = flame;
        homeStreakTile = st;
        return st;
    }

    /** Above the verse of the day: how much of the Bible you've read. */
    private View progressTile() {
        LinearLayout pr = vertical();
        pr.setGravity(Gravity.CENTER_VERTICAL);
        pr.setPadding(dp(14), dp(12), dp(14), dp(12));
        pr.setBackground(ripple(color(R.color.surface), dp(18), true));
        LinearLayout top = horizontal();
        int read = progress.total(bible);
        homePercent = text(Progress.percent(read, bible.count), 22, color(R.color.text));
        homePercent.setTypeface(Fonts.bold());
        top.addView(homePercent);
        TextView of = text("of the Bible", 12, color(R.color.subtext));
        of.setTypeface(Fonts.bold());
        of.setPadding(dp(6), 0, 0, 0);
        top.addView(of);
        pr.addView(top);
        homeMeter = meter();
        homeMeter.set((float) read / bible.count);
        LinearLayout.LayoutParams ml = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(6));
        ml.topMargin = dp(9);
        pr.addView(homeMeter, ml);
        pr.setContentDescription("Statistics: " + Progress.percent(read, bible.count) + " of the Bible read");
        pr.setOnClickListener(v -> {
            bump(v);
            showStats();
        });

        homeProgressTile = pr;
        return pr;
    }

    /** New numbers on Home's tiles. grow: the streak just went up, so its flame gives a little bump. */
    private void refreshStats(boolean grow) {
        if (homeStreak == null || bible == null || screen != SCREEN_HOME) return;
        int n = progress.streak(), read = progress.total(bible);
        String p = Progress.percent(read, bible.count);
        homeStreak.setText(String.valueOf(n));
        homeStreakTile.setContentDescription("Streak: " + dayCount(n));
        homePercent.setText(p);
        homeProgressTile.setContentDescription("Progress: " + p + " of the Bible read");
        homeMeter.set((float) read / bible.count);
        if (grow) bump(homeFlame);
    }

    private LinearLayout statTile(String value, String label) {
        LinearLayout t = vertical();
        t.setGravity(Gravity.CENTER);
        t.setPadding(dp(6), dp(14), dp(6), dp(14));
        t.setBackground(ripple(color(R.color.surface), dp(18), true));
        TextView v = text(value, 22, color(R.color.text));
        v.setTypeface(Fonts.bold());
        v.setGravity(Gravity.CENTER);
        t.addView(v, matchWrap(0, 0));
        TextView l = text(label, 12, color(R.color.subtext));
        l.setTypeface(Fonts.bold());
        l.setGravity(Gravity.CENTER);
        t.addView(l, matchWrap(dp(2), 0));
        return t;
    }

    /** A month at a time, newest first, with the days you opened the app filled in. */
    private void showStreak() {
        finishSwipe();
        screen = SCREEN_STREAK;
        int n = progress.streak();
        progress.flush(); // today's time so far
        pickedMonth = null;
        pickedBox = null;
        LinearLayout col = browseScaffold("Streak", n > 0 ? dayCount(n) + " in a row" : "Open the app each day to start one");
        LinearLayout tiles = horizontal();
        String[][] stats = {{String.valueOf(n), "Current"}, {String.valueOf(progress.longest()), "Longest"},
                {String.format(Locale.getDefault(), "%,d", progress.daysOpened()), "Days opened"}};
        for (int i = 0; i < 3; i++) {
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.MATCH_PARENT, 1f);
            if (i > 0) lp.leftMargin = dp(8);
            tiles.addView(statTile(stats[i][0], stats[i][1]), lp);
        }
        col.addView(tiles, matchWrap(dp(4), dp(6)));
        popIn(tiles, 70);
        LocalDate now = LocalDate.now(), first = LocalDate.ofEpochDay(progress.firstDay());
        java.time.YearMonth m = java.time.YearMonth.from(now), last = java.time.YearMonth.from(first);
        DateTimeFormatter name = DateTimeFormatter.ofPattern("LLLL yyyy", Locale.getDefault());
        for (int k = 0; !m.isBefore(last); k++, m = m.minusMonths(1)) {
            LinearLayout card = vertical();
            card.setPadding(dp(12), dp(16), dp(12), dp(12));
            card.setBackground(ripple(color(R.color.surface), dp(20), true));
            TextView t = text(m.atDay(1).format(name), 16, color(R.color.text));
            t.setTypeface(Fonts.bold());
            t.setPadding(dp(4), 0, dp(4), 0);
            card.addView(t, matchWrap(0, dp(10)));
            MonthView mv = new MonthView(this, progress, m.atDay(1), color(R.color.text), color(R.color.subtext),
                    color(R.color.accent_a), color(R.color.accent_b));
            mv.setPickListener(this::pickDay);
            card.addView(mv, matchWrap(0, 0));
            col.addView(card, matchWrap(dp(6), dp(6)));
            if (k < 6) popIn(card, 110 + k * 45L);
        }
    }

    private MonthView pickedMonth; // the calendar month whose day is open, and the open details
    private View pickedBox;
    private int pickedDay = -1;

    /** A day on the calendar: what you read that day and how long you spent in the app. Again: closes. */
    private void pickDay(MonthView month, int day) {
        boolean same = pickedMonth != null && pickedDay == day;
        if (!same && pickedMonth == month && pickedBox != null) {
            // Another day in the same month: the open details stay put and only their numbers change.
            // (Closing one drawer while opening another in the same card would stack both for a moment.)
            int dir = day > pickedDay ? 1 : -1; // a later day comes in from the right
            month.setPicked(day);
            pickedDay = day;
            swapDay((LinearLayout) pickedBox, day, dir);
            return;
        }
        if (pickedMonth != null) {
            pickedMonth.setPicked(-1);
            collapse(pickedBox);
        }
        pickedMonth = null;
        pickedBox = null;
        pickedDay = -1;
        if (same) return;
        LinearLayout box = vertical();
        box.setPadding(0, dp(12), 0, 0);
        fillDay(box, day);
        ((ViewGroup) month.getParent()).addView(box, matchWrap(0, 0));
        month.setPicked(day);
        pickedMonth = month;
        pickedBox = box;
        pickedDay = day;
        expand(box);
    }

    /** A day's details: its date, then what you read and how long you were in the app. */
    private void fillDay(LinearLayout box, int day) {
        box.removeAllViews();
        FrameLayout slot = new FrameLayout(this); // the date, in a spot of its own so it can slide
        slot.addView(dateText(day), slotParams());
        box.addView(slot, matchWrap(0, dp(8)));
        LinearLayout row = horizontal();
        for (int i = 0; i < 3; i++) {
            FrameLayout tile = new FrameLayout(this);
            tile.setPadding(dp(4), dp(14), dp(4), dp(14));
            GradientDrawable bg = new GradientDrawable();
            bg.setColor(color(R.color.track));
            bg.setCornerRadius(dp(16));
            tile.setBackground(bg);
            tile.setClipToOutline(true); // the sliding text stays inside its tile
            tile.addView(dayText(day, i), slotParams());
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.MATCH_PARENT, 1f);
            if (i > 0) lp.leftMargin = dp(8);
            row.addView(tile, lp);
        }
        box.addView(row, matchWrap(0, 0));
        describeDay(box, day);
    }

    private TextView dateText(int day) {
        TextView t = text(dayLabel(day), 13, color(R.color.subtext));
        t.setTypeface(Fonts.bold());
        t.setPadding(dp(4), 0, dp(4), 0);
        return t;
    }

    private static FrameLayout.LayoutParams slotParams() {
        return new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.CENTER);
    }

    private static String dayLabel(int day) {
        return LocalDate.ofEpochDay(day).format(DateTimeFormatter.ofPattern("EEEE, MMMM d", Locale.getDefault()));
    }

    private void describeDay(View box, int day) {
        int[] o = progress.day(day);
        box.setContentDescription(dayLabel(day) + ": " + o[0] + " verses read, " + Progress.percent(o[2], bible.count)
                + " through the Bible, " + Progress.duration(o[1]) + " in the app");
    }

    private int dayValueHeight = -1; // a 20 sp line, so a smaller value doesn't make its tile shorter

    /** What tile i of a day's details says: a value, and under it what it counts. */
    private LinearLayout dayText(int day, int i) {
        int[] o = progress.day(day);
        String value = i == 0 ? String.format(Locale.getDefault(), "%,d", o[0])
                : i == 1 ? Progress.percent(o[2], bible.count) : Progress.duration(o[1]);
        String sub = i == 0 ? (o[0] == 1 ? "verse read" : "verses read") : i == 1 ? "through the Bible" : "in the app";
        if (dayValueHeight < 0) {
            TextView probe = text("0", 20, 0);
            probe.setTypeface(Fonts.bold());
            probe.measure(View.MeasureSpec.UNSPECIFIED, View.MeasureSpec.UNSPECIFIED);
            dayValueHeight = probe.getMeasuredHeight();
        }
        LinearLayout c = vertical();
        c.setGravity(Gravity.CENTER);
        // Long values ("1 hr 20 min") get a smaller size so they fit on one line.
        TextView v = text(value, value.length() > 7 ? 16 : 20, color(R.color.text));
        v.setTypeface(Fonts.bold());
        v.setGravity(Gravity.CENTER);
        v.setMaxLines(1);
        c.addView(v, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dayValueHeight));
        TextView l = text(sub, 12, color(R.color.subtext));
        l.setTypeface(Fonts.bold());
        l.setGravity(Gravity.CENTER);
        c.addView(l, matchWrap(dp(2), 0));
        return c;
    }

    /**
     * New day in open details. The tiles stay where they are: the text in each, and the date above them,
     * slides and shrinks out one way as the next day's slides and grows in from the other (dir 1: a later
     * day, from the right). The drawer keeps its height.
     */
    private void swapDay(final LinearLayout box, final int day, final int dir) {
        endDrawer(box);
        describeDay(box, day);
        LinearLayout row = (LinearLayout) box.getChildAt(1);
        float w = row.getChildAt(0).getWidth() * 0.6f;
        slideSwap((FrameLayout) box.getChildAt(0), dateText(day), dir, w, true);
        for (int i = 0; i < row.getChildCount(); i++) slideSwap((FrameLayout) row.getChildAt(i), dayText(day, i), dir, w, false);
    }

    /**
     * Puts next in holder in place of what's there: the old slides out (dir 1: to the left) as the new
     * slides in from the other side. Each zooms as it slides (out: shrinking, in: growing), and the new one
     * starts a little later, so the two never sit on top of each other. fromLeft: they zoom around their
     * left edge (text set from the left), not their middle.
     */
    private void slideSwap(final FrameLayout holder, View next, int dir, float w, boolean fromLeft) {
        // A quick second tap: whatever was still leaving goes now.
        for (int k = holder.getChildCount() - 1; k >= 0; k--) {
            View x = holder.getChildAt(k);
            if (x.getTag() != null) {
                x.animate().cancel();
                holder.removeView(x);
            }
        }
        final View prev = holder.getChildCount() > 0 ? holder.getChildAt(0) : null;
        holder.addView(next, slotParams());
        if (prev == null) return;
        if (!transitionsOn()) {
            holder.removeView(prev);
            return;
        }
        if (fromLeft) {
            prev.setPivotX(0);
            next.setPivotX(0);
        }
        prev.setTag("leaving");
        prev.animate().cancel();
        // It starts fading at once (it would seem to blink out if it faded only at the end of its slide).
        ObjectAnimator fadeOut = ObjectAnimator.ofFloat(prev, View.ALPHA, prev.getAlpha(), 0f);
        fadeOut.setDuration(180);
        fadeOut.setInterpolator(new PathInterpolator(0f, 0f, 0.4f, 1f));
        fadeOut.start();
        prev.animate().translationX(-dir * w).scaleX(0.5f).scaleY(0.5f).setDuration(200).setStartDelay(0)
                .setInterpolator(new PathInterpolator(0.4f, 0f, 1f, 1f))
                .withEndAction(() -> holder.removeView(prev)).start();
        next.setTranslationX(dir * w);
        next.setScaleX(0.5f);
        next.setScaleY(0.5f);
        next.setAlpha(0f);
        next.animate().translationX(0f).scaleX(1f).scaleY(1f).alpha(1f).setDuration(300).setStartDelay(90)
                .setInterpolator(new PathInterpolator(0.2f, 0f, 0f, 1f)).start();
    }

    /** Finishes a details drawer's animation at once, if it has one running. */
    private static void endDrawer(View v) {
        if (!(v.getTag() instanceof ValueAnimator)) return;
        ValueAnimator a = (ValueAnimator) v.getTag();
        v.setTag(null);
        a.end();
    }

    /**
     * Grows a view from nothing to its height like a drawer (260 ms); what's in it fades in once the
     * drawer has nearly finished (150-350 ms).
     */
    private void expand(final View v) {
        if (!transitionsOn()) return;
        View parent = (View) v.getParent();
        v.measure(View.MeasureSpec.makeMeasureSpec(parent.getWidth() - parent.getPaddingLeft() - parent.getPaddingRight(),
                View.MeasureSpec.EXACTLY), View.MeasureSpec.UNSPECIFIED);
        final int h = v.getMeasuredHeight();
        v.getLayoutParams().height = 0;
        v.setAlpha(0f);
        final DecelerateInterpolator grow = new DecelerateInterpolator(2f), fade = new DecelerateInterpolator(1.5f);
        ValueAnimator a = ValueAnimator.ofFloat(0f, 350f);
        a.setDuration(350);
        a.setInterpolator(new LinearInterpolator());
        a.addUpdateListener(x -> {
            float ms = (float) x.getAnimatedValue();
            float f = grow.getInterpolation(Math.min(1f, ms / 260f));
            v.getLayoutParams().height = f >= 1f ? ViewGroup.LayoutParams.WRAP_CONTENT : (int) (h * f);
            float w = fade.getInterpolation(Math.max(0f, Math.min(1f, (ms - 150f) / 200f)));
            v.setAlpha(w);
            v.setTranslationY((1f - w) * -dp(6));
            v.requestLayout();
        });
        v.setTag(a);
        a.start();
    }

    /** Shrinks a view away and removes it: what's in it goes first (100 ms), then the drawer closes. */
    private void collapse(final View v) {
        final ViewGroup parent = (ViewGroup) v.getParent();
        if (parent == null) return;
        if (!transitionsOn()) {
            parent.removeView(v);
            return;
        }
        endDrawer(v);
        final int h = v.getHeight();
        final AccelerateInterpolator shrink = new AccelerateInterpolator(1.5f);
        ValueAnimator a = ValueAnimator.ofFloat(0f, 200f);
        a.setDuration(200);
        a.setInterpolator(new LinearInterpolator());
        a.addUpdateListener(x -> {
            float ms = (float) x.getAnimatedValue();
            v.getLayoutParams().height = (int) (h * (1f - shrink.getInterpolation(ms / 200f)));
            v.setAlpha(1f - Math.min(1f, ms / 100f));
            v.requestLayout();
        });
        a.addListener(new AnimatorListenerAdapter() {
            @Override
            public void onAnimationEnd(Animator x) {
                parent.removeView(v);
            }
        });
        a.start();
    }

    /** How much of each book you've read. The bars fill as the page opens. */
    // ------------------------------------------------------------------ statistics

    private static final int[] RECAP_DAYS = {7, 30, 182, 365, 0}; // 0: all time
    private static final String[] RECAP_NAMES = {"Week", "Month", "6 months", "Year", "All time"};

    private static String plural(int n, String one, String many) {
        return n == 1 ? "1 " + one : String.format(Locale.getDefault(), "%,d ", n) + many;
    }

    private static String number(int n) {
        return String.format(Locale.getDefault(), "%,d", n);
    }

    /** A stat in a tile: the number, and what it counts under it. Long values get a smaller size. */
    private LinearLayout recapTile(String value, String label) {
        LinearLayout tile = vertical();
        tile.setGravity(Gravity.CENTER);
        tile.setPadding(dp(4), dp(14), dp(4), dp(14));
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(color(R.color.track));
        bg.setCornerRadius(dp(16));
        tile.setBackground(bg);
        TextView v = text(value, value.length() > 9 ? 14 : value.length() > 7 ? 16 : 20, color(R.color.text));
        v.setTypeface(Fonts.bold());
        v.setGravity(Gravity.CENTER);
        v.setMaxLines(1);
        tile.addView(v, matchWrap(0, 0));
        TextView l = text(label, 12, color(R.color.subtext));
        l.setTypeface(Fonts.bold());
        l.setGravity(Gravity.CENTER);
        tile.addView(l, matchWrap(dp(2), 0));
        return tile;
    }

    private LinearLayout tileRow(View... tiles) {
        LinearLayout row = horizontal();
        for (int i = 0; i < tiles.length; i++) {
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.MATCH_PARENT, 1f);
            if (i > 0) lp.leftMargin = dp(8);
            row.addView(tiles[i], lp);
        }
        return row;
    }

    /** A row with a name, a value on the right, maybe a "›", and a bar under them. */
    private LinearLayout barRow(String name, String value, boolean strong, boolean more, Meter bar, String sub) {
        LinearLayout row = vertical();
        row.setPadding(dp(16), dp(12), dp(16), dp(13));
        row.setBackground(ripple(color(R.color.surface), dp(16), true));
        LinearLayout line = horizontal();
        line.setGravity(Gravity.CENTER_VERTICAL);
        TextView nm = text(name, 15, color(R.color.text));
        nm.setTypeface(Fonts.bold());
        line.addView(nm, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        if (value != null) {
            TextView p = text(value, 14, color(strong ? R.color.text : R.color.subtext));
            if (strong) p.setTypeface(Fonts.bold());
            line.addView(p);
        }
        if (more) {
            TextView m = text("›", 20, color(R.color.subtext));
            m.setPadding(dp(10), 0, 0, 0);
            line.addView(m);
        }
        row.addView(line);
        if (sub != null) row.addView(text(sub, 13, color(R.color.subtext)), matchWrap(dp(2), 0));
        if (bar != null) {
            LinearLayout.LayoutParams bl = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(6));
            bl.topMargin = dp(9);
            row.addView(bar, bl);
        }
        return row;
    }

    /** What you did in the last n days, today included (0: since you started). */
    private final class Recap {
        int opened, read, secs, best, saved, notes;
        List<int[]> topics;

        Recap(int n) {
            progress.flush(); // today's time so far
            int today = Progress.today();
            boolean all = n == 0;
            if (all) n = today - Math.min(progress.firstDay(), progress.firstLogDay()) + 1;
            int first = today - n + 1, run = 0;
            for (int d = first; d <= today; d++) {
                int[] o = progress.day(d);
                read += o[0];
                secs += o[1];
                if (progress.opened(d)) {
                    opened++;
                    best = Math.max(best, ++run);
                } else {
                    run = 0;
                }
            }
            long from = all ? 0 : LocalDate.ofEpochDay(first).atStartOfDay(java.time.ZoneId.systemDefault())
                    .toInstant().toEpochMilli();
            for (int id : likes.newestFirst()) if (likes.time(id) >= from) saved++;
            for (MyNotes.Note note : myNotes.all()) if (note.at >= from) notes++;
            topics = topicViews.since(all ? 0 : first);
        }
    }

    /** Your recap (a week up to all time), your favourite topics, and how much of the Bible you've read. */
    private void showStats() {
        finishSwipe();
        screen = SCREEN_STATS;
        final Tags tg = bible.tags;
        LinearLayout col = browseScaffold("Statistics", "What you’ve read, saved and written");
        final int[] k = {0};
        final java.util.function.IntSupplier next = () -> 70 + Math.min(k[0]++, 14) * 30;

        // The recap, for the time picked above it.
        sectionLabel(col, "Recap");
        LinearLayout recap = vertical();
        recap.setPadding(dp(12), dp(12), dp(12), dp(12));
        recap.setBackground(ripple(color(R.color.surface), dp(20), true));
        final LinearLayout body = vertical();
        int saved = prefs.getInt("recap_days", 7), pick = 7;
        for (int d : RECAP_DAYS) if (d == saved) pick = d;
        final View[] seg = new View[1];
        seg[0] = segmented(RECAP_NAMES, RECAP_DAYS, "recap_days", 7, d -> fillRecap(body, d, true), 13);
        recap.addView(seg[0], matchWrap(0, 0));
        recap.addView(body, matchWrap(0, 0));
        col.addView(recap, matchWrap(dp(6), dp(6)));
        popIn(recap, next.getAsInt());
        fillRecap(body, pick, false);

        // The topics you come back to most, over everything you've saved and written.
        sectionLabel(col, "Favorite topics");
        List<int[]> fav = topicCounts(0);
        if (fav.size() > 5) fav = fav.subList(0, 5);
        if (fav.isEmpty()) {
            TextView none = text("Save verses or write notes, and the topics you come back to most show here.", 14,
                    color(R.color.subtext));
            none.setPadding(dp(4), 0, dp(4), 0);
            col.addView(none, matchWrap(0, 0));
            popIn(none, next.getAsInt());
        }
        for (int[] f : fav) {
            final int t = f[0];
            Meter bar = meter();
            LinearLayout row = barRow(tg.names[t], number(f[1]), true, false, bar, null);
            row.setContentDescription(tg.names[t] + ": " + plural(f[1], "verse", "verses"));
            row.setOnClickListener(v -> openTopic(t));
            col.addView(row, matchWrap(dp(4), dp(4)));
            int d = next.getAsInt();
            popIn(row, d);
            grow(bar, (float) f[1] / fav.get(0)[1], d + 80);
        }

        // How much of the Bible you've read; each testament's books are a page of their own.
        sectionLabel(col, "Bible progress");
        int total = progress.total(bible);
        int[][] per = progress.books(bible);
        LinearLayout head = vertical();
        head.setPadding(dp(12), dp(16), dp(12), dp(12));
        head.setBackground(ripple(color(R.color.surface), dp(20), true));
        LinearLayout big = horizontal();
        TextView pct = text(Progress.percent(total, bible.count), 34, color(R.color.text));
        pct.setTypeface(Fonts.bold());
        big.addView(pct);
        TextView of = text("of the Bible", 14, color(R.color.subtext));
        of.setTypeface(Fonts.bold());
        of.setPadding(dp(8), 0, 0, 0);
        big.addView(of);
        head.addView(big);
        Meter m = meter();
        LinearLayout.LayoutParams ml = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(10));
        ml.topMargin = dp(12);
        head.addView(m, ml);
        TextView count = text(number(total) + " of " + number(bible.count) + " verses read", 13, color(R.color.subtext));
        count.setTypeface(Fonts.bold());
        head.addView(count, matchWrap(dp(10), 0));
        col.addView(head, matchWrap(dp(6), dp(6)));
        int d0 = next.getAsInt();
        popIn(head, d0);
        grow(m, (float) total / bible.count, d0 + 80);
        for (int which = 0; which < 2; which++) {
            final int w = which;
            int a = which == 0 ? 0 : Bible.OLD_TESTAMENT_BOOKS, b = which == 0 ? Bible.OLD_TESTAMENT_BOOKS : Bible.NAMES.length;
            int r = 0, all = 0;
            for (int i = a; i < b; i++) {
                r += per[i][0];
                all += per[i][1];
            }
            String label = which == 0 ? "Old Testament" : "New Testament";
            Meter bar = meter();
            LinearLayout row = barRow(label, Progress.percent(r, all), r > 0, true, bar, null);
            row.setContentDescription(label + ": " + Progress.percent(r, all) + " read");
            row.setOnClickListener(v -> {
                navDir = 1;
                showTestament(w);
            });
            col.addView(row, matchWrap(dp(4), dp(4)));
            int d = next.getAsInt();
            popIn(row, d);
            grow(bar, all > 0 ? (float) r / all : 0f, d + 80);
        }
    }

    /** The recap's numbers for the time picked; a new pick fades them in. */
    private void fillRecap(LinearLayout body, int days, boolean animate) {
        Recap r = new Recap(days);
        body.removeAllViews();
        body.addView(tileRow(recapTile(number(r.opened), r.opened == 1 ? "day opened" : "days opened"),
                recapTile(number(r.read), r.read == 1 ? "verse read" : "verses read"),
                recapTile(Progress.duration(r.secs), "in the app")), matchWrap(dp(12), 0));
        body.addView(tileRow(recapTile(number(r.saved), r.saved == 1 ? "verse saved" : "verses saved"),
                recapTile(number(r.notes), r.notes == 1 ? "note written" : "notes written"),
                recapTile(plural(r.best, "day", "days"), "best streak")), matchWrap(dp(8), 0));
        TextView l = text("MOST VIEWED TOPICS", 12, color(R.color.subtext));
        l.setTypeface(Fonts.bold());
        l.setLetterSpacing(0.1f);
        l.setPadding(dp(4), 0, dp(4), 0);
        body.addView(l, matchWrap(dp(14), dp(8)));
        if (r.topics.isEmpty()) {
            TextView none = text("Read a few verses, and the topics you see most show here.", 13, color(R.color.subtext));
            none.setPadding(dp(4), 0, dp(4), 0);
            body.addView(none, matchWrap(0, 0));
        } else {
            LinearLayout chips = horizontal();
            for (int i = 0; i < Math.min(3, r.topics.size()); i++) {
                final int t = r.topics.get(i)[0];
                TextView c = glassPill(bible.tags.names[t], v -> openTopic(t));
                LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT,
                        ViewGroup.LayoutParams.WRAP_CONTENT);
                if (i > 0) lp.leftMargin = dp(8);
                chips.addView(c, lp);
            }
            HorizontalScrollView hs = new HorizontalScrollView(this);
            hs.setHorizontalScrollBarEnabled(false);
            hs.setOverScrollMode(View.OVER_SCROLL_NEVER);
            hs.addView(chips);
            body.addView(hs, matchWrap(0, 0));
        }
        int at = 0;
        for (int i = 0; i < RECAP_DAYS.length; i++) if (RECAP_DAYS[i] == days) at = i;
        body.setContentDescription(RECAP_NAMES[at] + ": " + plural(r.opened, "day", "days") + " opened, "
                + plural(r.read, "verse", "verses") + " read, " + Progress.duration(r.secs) + " in the app, "
                + plural(r.saved, "verse", "verses") + " saved, " + plural(r.notes, "note", "notes")
                + " written, best streak " + plural(r.best, "day", "days"));
        if (animate && transitionsOn()) {
            body.setAlpha(0f);
            body.setTranslationY(-dp(4));
            body.animate().alpha(1f).translationY(0f).setDuration(220).setInterpolator(new DecelerateInterpolator(1.5f)).start();
        }
    }

    /** A testament's books, each with how much of it you've read. */
    private void showTestament(int which) {
        finishSwipe();
        screen = SCREEN_TESTAMENT;
        testament = which;
        int a = which == 0 ? 0 : Bible.OLD_TESTAMENT_BOOKS, b = which == 0 ? Bible.OLD_TESTAMENT_BOOKS : Bible.NAMES.length;
        int[][] per = progress.books(bible);
        int r = 0, all = 0;
        for (int i = a; i < b; i++) {
            r += per[i][0];
            all += per[i][1];
        }
        LinearLayout col = browseScaffold(which == 0 ? "Old Testament" : "New Testament",
                Progress.percent(r, all) + " read · " + number(r) + " of " + number(all) + " verses");
        for (int i = a, k = 0; i < b; i++, k++) {
            Meter bar = meter();
            LinearLayout row = barRow(Bible.NAMES[i], Progress.percent(per[i][0], per[i][1]), per[i][0] > 0, false, bar, null);
            row.setBackground(ripple(color(R.color.surface), dp(16), true));
            row.setContentDescription(Bible.NAMES[i] + ": " + Progress.percent(per[i][0], per[i][1]) + " read");
            col.addView(row, matchWrap(dp(4), dp(4)));
            long delay = 70 + Math.min(k, 14) * 22L;
            if (k < 15) popIn(row, delay);
            grow(bar, per[i][1] > 0 ? (float) per[i][0] / per[i][1] : 0f, k < 15 ? delay + 80 : 0);
        }
    }

    // ------------------------------------------------------------------ topics

    private int topicTag() {
        return prefs.getInt("topic_tag", -1);
    }

    /**
     * How often each topic (the tags that are messages, not speakers) comes up in the verses you've
     * saved and written notes on, the most first: {tag, count}. Only what you did from `from` (ms).
     */
    private List<int[]> topicCounts(long from) {
        Tags tg = bible.tags;
        HashMap<Integer, Integer> c = new HashMap<>();
        List<Integer> ids = new ArrayList<>();
        for (int id : likes.newestFirst()) if (likes.time(id) >= from) ids.add(id);
        for (MyNotes.Note n : myNotes.all()) if (n.at >= from) ids.add(n.id);
        for (int id : ids) {
            int i = Likes.indexIn(bible, id);
            if (i < 0) continue;
            for (int k = 0; k < Tags.PER_VERSE; k++) {
                int t = tg.get(i, k);
                if (t < 0) break;
                if (t < tg.messages) c.merge(t, 1, Integer::sum);
            }
        }
        List<int[]> out = new ArrayList<>();
        for (Map.Entry<Integer, Integer> e : c.entrySet()) out.add(new int[]{e.getKey(), e.getValue()});
        out.sort((x, y) -> x[1] != y[1] ? Integer.compare(y[1], x[1]) : Integer.compare(x[0], y[0]));
        return out;
    }

    /** The ten topics on the Topics page: yours first, then the Bible's most common ones. {tag, your count}. */
    private List<int[]> topTopics() {
        Tags tg = bible.tags;
        List<int[]> top = new ArrayList<>(topicCounts(0));
        if (top.size() > 10) top = new ArrayList<>(top.subList(0, 10));
        if (top.size() < 10) {
            HashSet<Integer> have = new HashSet<>();
            for (int[] t : top) have.add(t[0]);
            List<Integer> common = new ArrayList<>();
            for (int t = 0; t < tg.messages; t++) if (!have.contains(t)) common.add(t);
            common.sort((x, y) -> tg.verses[x] != tg.verses[y] ? Integer.compare(tg.verses[y], tg.verses[x]) : Integer.compare(x, y));
            for (int t : common) {
                if (top.size() >= 10) break;
                top.add(new int[]{t, 0});
            }
        }
        return top;
    }

    private String topicsSubtitle() {
        List<int[]> top = topTopics();
        StringBuilder s = new StringBuilder();
        for (int i = 0; i < Math.min(3, top.size()); i++) {
            if (i > 0) s.append(", ");
            s.append(bible.tags.names[top.get(i)[0]]);
        }
        return s.append(" and more").toString();
    }

    private void showTopics() {
        finishSwipe();
        screen = SCREEN_TOPICS;
        Tags tg = bible.tags;
        List<int[]> top = topTopics();
        boolean yours = false;
        int most = 1;
        for (int[] t : top) {
            if (t[1] > 0) yours = true;
            most = Math.max(most, t[1]);
        }
        LinearLayout col = browseScaffold("Topics", yours ? "Your top 10, from the verses you save and write about"
                : "Save verses or write notes to make these yours");
        for (int k = 0; k < top.size(); k++) {
            final int t = top.get(k)[0], n = top.get(k)[1];
            String sub = plural(tg.verses[t], "verse", "verses") + (n > 0 ? " · " + number(n) + " of yours" : "");
            Meter bar = n > 0 ? meter() : null;
            LinearLayout row = barRow(tg.names[t], null, false, true, bar, sub);
            ((TextView) ((LinearLayout) row.getChildAt(0)).getChildAt(0)).setTextSize(TypedValue.COMPLEX_UNIT_SP, Fonts.sp(16));
            row.setContentDescription(tg.names[t] + ", " + sub);
            row.setOnClickListener(v -> openTopic(t));
            col.addView(row, matchWrap(dp(4), dp(4)));
            long delay = 70 + k * 30L;
            popIn(row, delay);
            if (bar != null) grow(bar, (float) n / most, delay + 80);
        }
    }

    /**
     * A topic's verses as a feed, in a random order (like Shuffle, without the learning). The last topic you
     * opened keeps its order and your place; another topic gets an order of its own.
     */
    private void openTopic(int t) {
        boolean same = t == topicTag() && prefs.getInt("topic_seed", 0) != 0;
        if (!same) {
            prefs.edit().putInt("topic_tag", t).putInt("topic_pos", 0).putInt("topic_part", 0)
                    .putInt("topic_seed", newSeed()).apply();
        }
        topicOrder = topicVerses(bible, t);
        navDir = 1;
        showFeed(MODE_TOPIC, same ? -1 : 0);
    }

    /** A seed for a topic's order: any 32-bit number but 0 (which means none yet). */
    private static int newSeed() {
        int s = new java.util.Random().nextInt();
        return s == 0 ? 1 : s;
    }

    /** Topic t's verses, shuffled by its seed (the same order every time for the same seed, on every platform). */
    private int[] topicVerses(Bible b, int t) {
        int seed = prefs.getInt("topic_seed", 0);
        if (seed == 0) { // a topic opened before topics were shuffled
            seed = newSeed();
            prefs.edit().putInt("topic_seed", seed).apply();
        }
        return seededShuffle(b.tags.versesWith(t), seed);
    }

    /** A copy of list in an order set by seed (Fisher-Yates, with the small generator mulberry32, as on the web). */
    static int[] seededShuffle(int[] list, int seed) {
        int[] out = list.clone();
        int a = seed;
        for (int i = out.length - 1; i > 0; i--) {
            a += 0x6D2B79F5;
            int t = (a ^ (a >>> 15)) * (1 | a);
            t = (t + (t ^ (t >>> 7)) * (61 | t)) ^ t;
            long r = (t ^ (t >>> 14)) & 0xFFFFFFFFL; // 0 to 2^32 - 1
            int j = (int) ((r * (i + 1)) >>> 32);
            int x = out[i];
            out[i] = out[j];
            out[j] = x;
        }
        return out;
    }

    // ------------------------------------------------------------------ your notes

    private static String noteCount(int n) {
        return plural(n, "note", "notes");
    }

    private static String fold(String s) {
        return s.toLowerCase(Locale.getDefault()).replace('‘', '\'').replace('’', '\'')
                .replace('“', '"').replace('”', '"');
    }

    /** Your notes that match the search (in the note or its reference), the newest first. */
    private List<MyNotes.Note> matchingNotes() {
        String q = fold(notesQuery.trim());
        List<MyNotes.Note> out = new ArrayList<>();
        for (MyNotes.Note n : myNotes.all()) {
            if (q.isEmpty() || fold(n.text).contains(q) || fold(Likes.ref(n.id)).contains(q)) out.add(n);
        }
        return out;
    }

    private int[] notedIndexes(List<MyNotes.Note> notes) {
        int[] out = new int[notes.size()];
        int k = 0;
        for (MyNotes.Note n : notes) {
            int i = Likes.indexIn(bible, n.id);
            if (i >= 0) out[k++] = i;
        }
        return Arrays.copyOf(out, k);
    }

    private void showNotes() {
        finishSwipe();
        screen = SCREEN_NOTES;
        final int all = myNotes.count();
        final LinearLayout col = browseScaffold("Your notes", all == 0 ? "What you write about verses is kept here" : noteCount(all));
        final ScrollView scroll = (ScrollView) col.getParent();
        notesScroll = scroll;
        LinearLayout tools = horizontal();
        tools.setPadding(dp(4), 0, dp(4), 0);
        if (all > 0) {
            tools.addView(glassPill("Export", v -> startFilePicker(new Intent(Intent.ACTION_CREATE_DOCUMENT)
                    .setType("application/json").putExtra(Intent.EXTRA_TITLE, "verse-feed-notes-" + LocalDate.now() + ".json"),
                    REQUEST_EXPORT_NOTES)));
            tools.addView(new View(this), new LinearLayout.LayoutParams(dp(8), 1));
        }
        tools.addView(glassPill("Import", v -> startFilePicker(new Intent(Intent.ACTION_OPEN_DOCUMENT).setType("*/*"),
                REQUEST_IMPORT_NOTES)));
        col.addView(tools, matchWrap(dp(2), dp(8)));
        popIn(tools, 70);
        final LinearLayout list = vertical();
        if (all > 0) {
            final EditText search = new EditText(this);
            search.setTypeface(Fonts.regular());
            search.setHint("Search your notes");
            search.setText(notesQuery);
            search.setSingleLine(true);
            search.setTextSize(TypedValue.COMPLEX_UNIT_SP, Fonts.sp(16));
            search.setTextColor(color(R.color.text));
            search.setHintTextColor(color(R.color.subtext));
            search.setImeOptions(EditorInfo.IME_ACTION_SEARCH);
            search.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS);
            search.setBackground(ripple(color(R.color.surface), dp(16), true));
            search.setPadding(dp(16), dp(13), dp(16), dp(13));
            search.setContentDescription("Search your notes");
            search.setOnEditorActionListener((v, id, e) -> {
                InputMethodManager imm = (InputMethodManager) getSystemService(INPUT_METHOD_SERVICE);
                if (imm != null) imm.hideSoftInputFromWindow(v.getWindowToken(), 0);
                return true;
            });
            search.addTextChangedListener(new TextWatcher() {
                @Override
                public void beforeTextChanged(CharSequence s, int a, int b, int c) {
                }

                @Override
                public void onTextChanged(CharSequence s, int a, int b, int c) {
                }

                @Override
                public void afterTextChanged(Editable s) {
                    notesQuery = s.toString();
                    fillNotes(list, scroll, false);
                }
            });
            col.addView(search, matchWrap(dp(6), dp(6)));
            popIn(search, 90);
        } else {
            LinearLayout empty = vertical();
            empty.setGravity(Gravity.CENTER_HORIZONTAL);
            empty.setPadding(dp(24), dp(72), dp(24), 0);
            ImageView pencil = new ImageView(this);
            pencil.setImageResource(R.drawable.ic_note);
            pencil.setImageTintList(ColorStateList.valueOf(color(R.color.subtext)));
            empty.addView(pencil, new LinearLayout.LayoutParams(dp(56), dp(56)));
            TextView t = text("No notes yet", 17, color(R.color.text));
            t.setTypeface(Fonts.bold());
            t.setGravity(Gravity.CENTER);
            empty.addView(t, matchWrap(dp(16), 0));
            TextView s = text("Tap the pencil beside a verse while you read, and what you write is kept here.", 14,
                    color(R.color.subtext));
            s.setGravity(Gravity.CENTER);
            empty.addView(s, matchWrap(dp(4), 0));
            col.addView(empty, matchWrap(0, 0));
            popIn(empty, 110);
        }
        col.addView(list, matchWrap(0, 0));
        boolean restoring = pendingNotesScroll >= 0;
        fillNotes(list, scroll, !restoring);
        if (restoring) {
            final int y = pendingNotesScroll;
            scroll.getViewTreeObserver().addOnPreDrawListener(new ViewTreeObserver.OnPreDrawListener() {
                @Override
                public boolean onPreDraw() {
                    scroll.getViewTreeObserver().removeOnPreDrawListener(this);
                    scroll.scrollTo(0, y);
                    return true;
                }
            });
        }
        pendingNotesScroll = -1;
    }

    private void fillNotes(LinearLayout list, ScrollView scroll, boolean pop) {
        list.removeAllViews();
        List<MyNotes.Note> rows = matchingNotes();
        notedOrder = notedIndexes(rows);
        if (rows.isEmpty() && myNotes.count() > 0) {
            TextView none = text("No notes match", 13, color(R.color.subtext));
            none.setPadding(dp(4), dp(12), dp(4), 0);
            list.addView(none, matchWrap(0, 0));
        }
        String needle = fold(notesQuery.trim());
        for (int k = 0; k < rows.size(); k++) {
            View row = noteRow(rows.get(k), needle, scroll);
            list.addView(row, matchWrap(dp(4), dp(4)));
            if (pop && k < 12) popIn(row, 110 + k * 24L);
        }
    }

    /** A note in the list: its verse, when you wrote it, and the note (the search's matches in bold). */
    private View noteRow(MyNotes.Note n, String needle, ScrollView scroll) {
        final int idx = Likes.indexIn(bible, n.id);
        LinearLayout row = vertical();
        row.setPadding(dp(16), dp(12), dp(16), dp(12));
        row.setBackground(ripple(color(R.color.surface), dp(16), true));
        LinearLayout top = horizontal();
        top.setGravity(Gravity.CENTER_VERTICAL);
        TextView ref = text(Likes.ref(n.id), 16, color(R.color.text));
        ref.setTypeface(Fonts.bold());
        top.addView(ref, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        LocalDate d = java.time.Instant.ofEpochMilli(n.at).atZone(java.time.ZoneId.systemDefault()).toLocalDate();
        String when = d.format(DateTimeFormatter.ofPattern(d.getYear() == LocalDate.now().getYear() ? "MMM d" : "MMM d, yyyy",
                Locale.getDefault()));
        top.addView(text(when, 12, color(R.color.subtext)));
        row.addView(top);
        String flat = n.text.replaceAll("\\s+", " ").trim();
        android.text.SpannableString body = new android.text.SpannableString(flat);
        if (!needle.isEmpty()) {
            String f = fold(flat);
            if (f.length() == flat.length()) {
                for (int a = f.indexOf(needle); a >= 0; a = f.indexOf(needle, a + needle.length())) {
                    body.setSpan(new android.text.style.StyleSpan(Typeface.BOLD), a, a + needle.length(),
                            android.text.Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
                }
            }
        }
        TextView t = text("", 14, color(R.color.text));
        t.setText(body);
        t.setMaxLines(3);
        t.setEllipsize(TextUtils.TruncateAt.END);
        row.addView(t, matchWrap(dp(2), 0));
        row.setContentDescription(Likes.ref(n.id) + ": " + flat);
        if (idx >= 0) {
            row.setOnClickListener(v -> {
                for (int k = 0; k < notedOrder.length; k++) {
                    if (notedOrder[k] != idx) continue;
                    pendingNotesScroll = scroll.getScrollY();
                    navDir = 1;
                    showFeed(MODE_NOTED, k);
                    return;
                }
            });
        } else {
            row.setAlpha(0.6f); // a verse this translation doesn't have
        }
        return row;
    }

    private void finishNotesImport(String json) {
        if (isFinishing() || isDestroyed() || bible == null) return;
        finishSwipe();
        int[] r = json == null ? null : myNotes.importFrom(json, bible, System.currentTimeMillis());
        if (r == null) {
            say("That isn’t a Verse Feed notes file");
            return;
        }
        say(r[0] == 0 ? (r[1] == 0 ? "No notes in that file" : "You already have notes on " + verses(r[1]))
                : "Added " + noteCount(r[0]) + (r[1] > 0 ? ", " + r[1] + " kept as they were" : ""));
        if (r[0] > 0 && screen == SCREEN_NOTES) {
            navDir = 0; // crossfade to the longer list
            pendingNotesScroll = -1;
            showNotes();
        }
    }

    // ------------------------------------------------------------------ daily reminder

    /** The next two weeks' verses of the day, for the reminder to show without loading the Bible. */
    private void writeReminders() {
        if (bible == null) return;
        try {
            JSONObject o = new JSONObject();
            long today = LocalDate.now().toEpochDay();
            int[] list = bible.daily;
            for (int k = 0; k < 14; k++) {
                int i = list[(int) Math.floorMod(today + k, (long) list.length)];
                o.put(String.valueOf(today + k), new JSONObject().put("ref", bible.ref(i)).put("text", bible.text[i]));
            }
            prefs.edit().putString(ReminderJob.TEXTS, o.toString()).apply();
        } catch (JSONException ignored) {
            // only plain strings go in
        }
        ReminderJob.schedule(this);
    }

    private String reminderState() {
        return prefs.getInt(ReminderJob.ON, 0) == 0 ? "Get the verse of the day as a notification"
                : "The verse of the day, each day at " + timeText(ReminderJob.time(prefs));
    }

    /** Turned on or off in Settings. On asks to post notifications first (Android 13 and up). */
    private void reminderChanged(int on) {
        if (on != 0 && Build.VERSION.SDK_INT >= 33
                && checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
            requestPermissions(new String[]{android.Manifest.permission.POST_NOTIFICATIONS}, REQUEST_NOTIFY);
        }
        if (reminderStatus != null) reminderStatus.setText(reminderState());
        writeReminders();
    }

    @Override
    public void onRequestPermissionsResult(int request, String[] perms, int[] results) {
        super.onRequestPermissionsResult(request, perms, results);
        if (request != REQUEST_NOTIFY) return;
        if (results.length > 0 && results[0] == PackageManager.PERMISSION_GRANTED) return;
        // No notifications allowed: the reminder goes back off, and Settings shows it.
        prefs.edit().putInt(ReminderJob.ON, 0).apply();
        ReminderJob.schedule(this);
        say("Allow notifications for Verse Feed to get the daily reminder");
        if (screen == SCREEN_SETTINGS) refreshScreen();
    }

    // ------------------------------------------------------------------ the tour

    // A guided tour of Home: everything around it dims, a spotlight moves to each thing in turn (the
    // tabs, Topics, your saved verses and notes, Statistics, Settings) and a card beside it says how to
    // use it. Swipes are shown by a finger that slides across the screen. It opens the first time the
    // app is opened, and Settings can play it again. The same steps as on the web and iPhone.
    private static final String[][] TOUR = {
            {"", "Welcome to Verse Feed", "Here’s a quick look at how to get around.", ""},
            {"tab1", "Read", "Tap Read to read the Bible from Genesis on. Swipe up for the next verse, and down to go back.", "up"},
            {"", "Hold a verse", "Hold any verse to open its footnotes and study notes, and hold again to close them. The compare button shows it in both translations.", "hold"},
            {"tab2", "Shuffle", "An endless feed of verses that learns from the ones you save.", ""},
            {"tab3", "Search", "Search everything: verses, your notes and saved verses, topics and who’s speaking. The button beside the bar filters it.", ""},
            {"", "Swipe down to search", "On Home, pull down from the top and the search drops in, wherever you are on the page.", "down"},
            {"", "Swipe between tabs", "Swipe left or right anywhere to move from one tab to the next.", "side"},
            {"topics", "Topics", "Verses gathered by topic, starting with the ones you come back to most.", ""},
            {"pair", "Saved verses and notes", "Double-tap a verse to save it, or tap its pencil to write a note. Both have their own search.", ""},
            {"stats", "Statistics", "Tap here for your recap, favorite topics and how much of the Bible you’ve read. The flame is your streak.", ""},
            {"gear", "Settings", "Your translation, a theme of your own colors, the text size and font, the daily notification, and this tour again.", ""},
    };
    private FrameLayout tourPanel;
    private View homeTopicsRow, homePair;

    /** The first time the app opens (not after an update): the tour. Settings can play it again. */
    private void maybeTutorial() {
        if (prefs.getInt("tutorial_seen", 0) != 0) return;
        // Someone already using the app (from before there was a tutorial) doesn't need it.
        if (progress.firstDay() < Progress.today() || likes.count() > 0 || myNotes.count() > 0 || prefs.contains("read_pos")) {
            prefs.edit().putInt("tutorial_seen", 1).apply();
            return;
        }
        showTutorial();
    }

    private View tourTarget(String key) {
        if (key.startsWith("tab")) return (View) navIcons[key.charAt(3) - '0'].getParent();
        switch (key) {
            case "gear": return gearButton;
            case "stats": return homeProgressTile;
            case "topics": return homeTopicsRow;
            case "pair": return homePair;
            default: return null;
        }
    }

    private void showTutorial() {
        if (tourPanel != null || bible == null) return;
        if (screen != SCREEN_HOME) {
            navDir = 0;
            showHome();
            root.postDelayed(this::showTutorial, transitionsOn() ? 380 : 0);
            return;
        }
        if (homeScroll != null) homeScroll.scrollTo(0, 0);
        final boolean anim = transitionsOn();
        ViewGroup decor = (ViewGroup) getWindow().getDecorView();
        final FrameLayout panel = new FrameLayout(this);
        panel.setClickable(true); // nothing underneath can be tapped during the tour
        final TourSpot spot = new TourSpot(this);
        panel.addView(spot, match());
        final View finger = new View(this);
        GradientDrawable fg = new GradientDrawable();
        fg.setShape(GradientDrawable.OVAL);
        fg.setColor(0xE6FFFFFF);
        fg.setStroke(dp(8), 0x40FFFFFF);
        finger.setBackground(fg);
        finger.setElevation(dp(6));
        finger.setAlpha(0f);
        panel.addView(finger, new FrameLayout.LayoutParams(dp(56), dp(56)));

        final LinearLayout card = vertical();
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(color(R.color.sheet));
        bg.setCornerRadius(dp(24));
        bg.setStroke(Math.max(1, dp(1) / 2 + 1), color(R.color.stroke));
        card.setBackground(bg);
        card.setElevation(dp(18));
        card.setPadding(dp(18), dp(18), dp(18), dp(14));
        final LinearLayout body = vertical();
        final TextView title = text("", 20, color(R.color.text));
        title.setTypeface(Fonts.bold());
        body.addView(title);
        final TextView words = text("", 15, color(R.color.subtext));
        words.setLineSpacing(0, 1.15f);
        body.addView(words, matchWrap(dp(6), 0));
        card.addView(body, matchWrap(0, 0));
        final LinearLayout dots = horizontal();
        final View[] dot = new View[TOUR.length];
        for (int i = 0; i < TOUR.length; i++) {
            dot[i] = new View(this);
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(dp(6), dp(6));
            if (i > 0) lp.leftMargin = dp(6);
            dots.addView(dot[i], lp);
        }
        card.addView(dots, matchWrap(dp(14), 0));
        LinearLayout row = horizontal();
        row.setGravity(Gravity.CENTER_VERTICAL);
        final TextView skip = pill("Skip", Color.TRANSPARENT, color(R.color.subtext), v -> closeTutorial());
        skip.setContentDescription("Skip the tour");
        row.addView(skip);
        row.addView(new View(this), new LinearLayout.LayoutParams(0, 1, 1f));
        final int[] step = {0};
        final TextView[] next = new TextView[1];
        final Runnable[] goRef = new Runnable[1];
        next[0] = pill("Next", color(R.color.text), color(R.color.bg), v -> {
            if (step[0] + 1 < TOUR.length) {
                step[0]++;
                goRef[0].run();
            } else {
                closeTutorial();
            }
        });
        row.addView(next[0]);
        card.addView(row, matchWrap(dp(16), 0));
        int sw = decor.getWidth() > 0 ? decor.getWidth() : getResources().getDisplayMetrics().widthPixels;
        FrameLayout.LayoutParams clp = new FrameLayout.LayoutParams(Math.min(dp(420), sw - dp(32)),
                ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.TOP | Gravity.CENTER_HORIZONTAL);
        panel.addView(card, clp);
        decor.addView(panel, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT));
        tourPanel = panel;

        final ValueAnimator[] gesture = new ValueAnimator[1];
        final Runnable fill = () -> {
            String[] s = TOUR[step[0]];
            title.setText(s[1]);
            words.setText(s[2]);
            boolean last = step[0] == TOUR.length - 1;
            next[0].setText(last ? "Done" : "Next");
            skip.setVisibility(last ? View.INVISIBLE : View.VISIBLE);
            card.setContentDescription("Tour, " + (step[0] + 1) + " of " + TOUR.length + ": " + s[1] + ". " + s[2]);
            for (int i = 0; i < TOUR.length; i++) {
                GradientDrawable d = i == step[0]
                        ? new GradientDrawable(GradientDrawable.Orientation.LEFT_RIGHT, new int[]{color(R.color.accent_a), color(R.color.accent_b)})
                        : new GradientDrawable();
                if (i != step[0]) d.setColor((color(R.color.text) & 0xFFFFFF) | 0x40000000);
                d.setCornerRadius(dp(3));
                dot[i].setBackground(d);
                ViewGroup.LayoutParams lp = dot[i].getLayoutParams();
                lp.width = dp(i == step[0] ? 18 : 6);
                dot[i].setLayoutParams(lp);
            }
        };
        // The spotlight goes to the step's target and the card sits beside it; a finger shows swipes.
        final java.util.function.Consumer<Boolean> place = moving -> {
            String[] s = TOUR[step[0]];
            View t = tourTarget(s[0]);
            RectF r = null;
            if (t != null && t.isAttachedToWindow() && t.getWidth() > 0) {
                int[] at = new int[2];
                t.getLocationInWindow(at);
                int pad = dp(6);
                r = new RectF(at[0] - pad, at[1] - pad, at[0] + t.getWidth() + pad, at[1] + t.getHeight() + pad);
            }
            spot.moveTo(r, dp(t != null && t.getParent() instanceof LinearLayout && s[0].startsWith("tab") ? 20 : 22), moving && anim);
            int h = panel.getHeight() > 0 ? panel.getHeight() : getResources().getDisplayMetrics().heightPixels;
            card.measure(View.MeasureSpec.makeMeasureSpec(clp.width, View.MeasureSpec.EXACTLY), View.MeasureSpec.UNSPECIFIED);
            int ch = card.getMeasuredHeight(), gap = dp(14);
            float top = r == null ? (h - ch) / 2f : r.centerY() < h / 2f ? r.bottom + gap : r.top - gap - ch;
            top = Math.max(insetTop + dp(12), Math.min(h - ch - dp(12), top));
            if (moving && anim && card.getTop() > 0) {
                card.animate().translationY(top - card.getTop()).setDuration(320).setInterpolator(new PathInterpolator(0.2f, 0f, 0f, 1f)).start();
            } else {
                clp.topMargin = (int) top;
                card.setLayoutParams(clp);
                card.setTranslationY(0);
            }
            if (gesture[0] != null) gesture[0].cancel();
            finger.setAlpha(0f);
            if (!s[3].isEmpty()) {
                final String kind = s[3];
                final boolean up = kind.equals("up") || kind.equals("down");
                final float cx = panel.getWidth() / 2f - dp(28);
                final float cy = (r == null ? h * 0.3f : Math.min(r.top, h * 0.62f)) - dp(90);
                if (!anim) {
                    finger.setTranslationX(cx);
                    finger.setTranslationY(cy);
                    finger.setAlpha(1f);
                    return;
                }
                ValueAnimator g = ValueAnimator.ofFloat(0f, 1f);
                g.setDuration(1300);
                g.setRepeatCount(ValueAnimator.INFINITE);
                g.setInterpolator(new PathInterpolator(0.4f, 0f, 0.2f, 1f));
                g.addUpdateListener(a -> {
                    float k = (float) a.getAnimatedValue();
                    float travel = dp(up ? 60 : 90);
                    if (kind.equals("hold")) { // a press that stays down: it sinks in, holds, and lets go
                        finger.setTranslationX(cx);
                        finger.setTranslationY(cy);
                        float sc = k < 0.2f ? 1.25f - 0.25f * (k / 0.2f) : k < 0.7f ? 1f - 0.14f * ((k - 0.2f) / 0.5f) : 0.86f + 0.34f * ((k - 0.7f) / 0.3f);
                        finger.setScaleX(sc);
                        finger.setScaleY(sc);
                    } else if (up) {
                        finger.setScaleX(1f);
                        finger.setScaleY(1f);
                        finger.setTranslationX(cx);
                        float dir = kind.equals("down") ? -1f : 1f;
                        finger.setTranslationY(cy + dir * (travel - 2 * travel * k));
                    } else {
                        finger.setScaleX(1f);
                        finger.setScaleY(1f);
                        finger.setTranslationX(cx + travel - 2 * travel * k);
                        finger.setTranslationY(cy);
                    }
                    finger.setAlpha(k < 0.2f ? k / 0.2f : k > 0.75f ? (1f - k) / 0.25f : 1f);
                });
                g.start();
                gesture[0] = g;
            }
        };
        panel.setTag(gesture); // closeTutorial stops the finger
        goRef[0] = () -> {
            // Home's rows may be below the fold: bring them up first.
            View t = tourTarget(TOUR[step[0]][0]);
            int wait = 0;
            if (t != null && homeScroll != null && isInside(t, homeScroll)) {
                int[] at = new int[2], sv = new int[2];
                t.getLocationInWindow(at);
                homeScroll.getLocationInWindow(sv);
                int bottom = sv[1] + homeScroll.getHeight() - dp(190), top = sv[1] + dp(80);
                int dy = at[1] + t.getHeight() > bottom ? at[1] + t.getHeight() - bottom : at[1] < top ? at[1] - top : 0;
                if (dy != 0) {
                    if (anim) homeScroll.smoothScrollBy(0, dy); else homeScroll.scrollBy(0, dy);
                    wait = anim ? 320 : 0;
                }
            }
            if (!anim) {
                fill.run();
                place.accept(true);
                return;
            }
            final long delay = Math.max(0, wait - 120);
            body.animate().alpha(0f).setDuration(120).withEndAction(() -> body.postDelayed(() -> {
                if (tourPanel != panel) return;
                fill.run();
                place.accept(true);
                body.setTranslationY(dp(4));
                body.animate().alpha(1f).translationY(0f).setDuration(220).setInterpolator(new DecelerateInterpolator()).start();
            }, delay)).start();
        };
        fill.run();
        panel.post(() -> place.accept(false));
        if (!anim) return;
        panel.setAlpha(0f);
        panel.animate().alpha(1f).setDuration(260).start();
        card.setScaleX(0.9f);
        card.setScaleY(0.9f);
        card.animate().scaleX(1f).scaleY(1f).setDuration(380).setInterpolator(new OvershootInterpolator(1.2f)).start();
    }

    private static boolean isInside(View v, View parent) {
        for (Object p = v.getParent(); p instanceof View; p = ((View) p).getParent()) if (p == parent) return true;
        return false;
    }

    private void closeTutorial() {
        final FrameLayout panel = tourPanel;
        if (panel == null) return;
        tourPanel = null;
        prefs.edit().putInt("tutorial_seen", 1).apply();
        if (panel.getTag() instanceof ValueAnimator[]) {
            ValueAnimator g = ((ValueAnimator[]) panel.getTag())[0];
            if (g != null) g.cancel();
        }
        Runnable remove = () -> {
            ViewGroup parent = (ViewGroup) panel.getParent();
            if (parent != null) parent.removeView(panel);
        };
        if (!transitionsOn()) {
            remove.run();
            return;
        }
        panel.setClickable(false);
        panel.animate().alpha(0f).setDuration(220).withEndAction(remove).start();
    }

    private static void grow(Meter m, float share, long delay) {
        if (transitionsOn()) m.grow(share, delay);
        else m.set(share);
    }

    // ------------------------------------------------------------------ notes on a verse

    // The notes open inside the verse's box: it grows, a line is drawn across it, and the notes come
    // up below. Past six lines they scroll, fading out at the bottom while there is more.
    private static final int NOTE_LINE_DP = 21, NOTE_LINES = 6;
    // The Tyndale notes' license asks for credit; it closes their part (the source is named above them).
    private static final String NOTES_CREDIT = "Adapted from Tyndale Open Study Notes, © 2022 Tyndale House Publishers, CC BY-SA 4.0.";

    private void toggleNotes(PageHolder h) {
        if (h.notes != null) {
            closeNotes(h, true);
            return;
        }
        if (h.notesWait) { // tapped again before they came
            h.notesWait = false;
            setInfoOn(h, false, true);
            return;
        }
        // The button fills in at once; the notes follow as soon as they're read.
        final int binds = h.binds, idx = h.idx;
        final Bible b = bible;
        h.notesWait = true;
        setInfoOn(h, true, true);
        new Thread(() -> {
            Notes.Result r;
            try {
                r = Notes.get(this, b.codes).of(b, idx);
            } catch (Exception e) {
                r = null;
            }
            final Notes.Result res = r;
            runOnUiThread(() -> {
                if (!h.notesWait || h.binds != binds) return; // cancelled, or the page shows another verse now
                h.notesWait = false;
                if (res == null) {
                    setInfoOn(h, false, true);
                    say("Couldn’t load the notes");
                    return;
                }
                if (h.notes != null || bible != b || pager == null || h.page.getParent() != pager) {
                    setInfoOn(h, false, false);
                    return; // moved on meanwhile
                }
                openNotes(h, res);
            });
        }).start();
    }

    private TextView noteLabel(String s) {
        TextView t = text(s, 12, fSub);
        t.setTypeface(Fonts.bold());
        t.setLetterSpacing(0.12f);
        t.setAllCaps(true);
        return t;
    }

    /** A note's text: paragraphs, bold, italic, and links to verses. */
    private TextView noteText(String s) {
        android.text.SpannableStringBuilder sb = new android.text.SpannableStringBuilder();
        java.util.ArrayDeque<Object[]> open = new java.util.ArrayDeque<>(); // {tag, start, ref}
        int i = 0, n = s.length();
        while (i < n) {
            int lt = s.indexOf('<', i);
            if (lt < 0) lt = n;
            if (lt > i) sb.append(s, i, lt);
            if (lt >= n) break;
            int gt = s.indexOf('>', lt);
            if (gt < 0) {
                sb.append(s, lt, n);
                break;
            }
            String tag = s.substring(lt + 1, gt);
            if (tag.equals("p")) {
                sb.append('\n');
                int gap = sb.length();
                sb.append('\n'); // a short blank line between paragraphs
                sb.setSpan(new android.text.style.RelativeSizeSpan(0.4f), gap, gap + 1, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
            } else if (tag.equals("b") || tag.equals("i") || tag.startsWith("a ")) {
                open.push(new Object[] {tag.substring(0, 1), sb.length(), tag.startsWith("a ") ? tag.substring(2) : null});
            } else if (tag.startsWith("/") && !open.isEmpty()) {
                Object[] o = open.pop();
                int start = (int) o[1];
                Object span;
                if ("b".equals(o[0])) span = new StyleSpan(Typeface.BOLD);
                else if ("i".equals(o[0])) span = new StyleSpan(Typeface.ITALIC);
                else span = new RefSpan((String) o[2]);
                if (sb.length() > start) sb.setSpan(span, start, sb.length(), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
            }
            i = gt + 1;
        }
        TextView t = text("", 15, fText);
        t.setText(sb);
        t.setLineSpacing(Math.max(0, dp(NOTE_LINE_DP) - t.getPaint().getFontMetricsInt(null)), 1f);
        t.setMovementMethod(android.text.method.LinkMovementMethod.getInstance());
        t.setHighlightColor(Color.TRANSPARENT);
        return t;
    }

    /** A link in a note to a verse ("JOH 3:16"): underlined, in the note's own colour. */
    private final class RefSpan extends android.text.style.ClickableSpan {
        final String ref;

        RefSpan(String ref) {
            this.ref = ref;
        }

        @Override
        public void onClick(View v) {
            openRef(ref);
        }

        @Override
        public void updateDrawState(TextPaint tp) {
            tp.setUnderlineText(true);
        }
    }

    /**
     * Opens a verse a note links to, in context. Like today's verse it keeps its own place: the place in
     * Read stays where it was, and Back returns to the feed the link was in.
     */
    private void openRef(String ref) {
        int sp = ref.indexOf(' '), colon = ref.indexOf(':');
        if (bible == null || sp <= 0 || colon < sp) return;
        Integer b = bible.codes.get(ref.substring(0, sp));
        if (b == null) return;
        int c, v;
        try {
            c = Integer.parseInt(ref.substring(sp + 1, colon));
            v = Integer.parseInt(ref.substring(colon + 1));
        } catch (NumberFormatException e) {
            return;
        }
        int i = bible.indexOf(b, c, v);
        if (i < 0) i = bible.indexAtOrAfter(b, c, v);
        if (!(screen == SCREEN_FEED && feedMode == MODE_LINKED)) {
            linkedFrom = screen == SCREEN_FEED ? feedMode : MODE_READ;
        }
        navDir = 1;
        navKeepBar = true;
        showFeed(MODE_LINKED, i);
    }

    /** Back from a linked verse to the feed its note was in, at the verse it was on. */
    private void leaveLinked() {
        navDir = -1;
        navKeepBar = !listFeed(linkedFrom) || listOf(linkedFrom).length > 0;
        showFeed(linkedFrom, -1);
    }

    /** The info button, filled in while the notes are open. */
    private void setInfoOn(PageHolder h, boolean on, boolean animate) {
        int fill = on ? fText : fPill, ink = on ? (fLightBars ? Color.WHITE : 0xFF1D2025) : fText;
        if (Build.VERSION.SDK_INT >= 30) h.info.setStateDescription(on ? "Open" : "Closed");
        if (h.infoAnim != null) h.infoAnim.cancel();
        h.infoAnim = null;
        if (!animate || !transitionsOn()) {
            h.infoBg.setColor(fill);
            h.info.setImageTintList(ColorStateList.valueOf(ink));
            return;
        }
        int fill0 = h.infoBg.getColor() == null ? fPill : h.infoBg.getColor().getDefaultColor();
        int ink0 = h.info.getImageTintList() == null ? fText : h.info.getImageTintList().getDefaultColor();
        ArgbEvaluator argb = new ArgbEvaluator();
        ValueAnimator va = ValueAnimator.ofFloat(0f, 1f);
        va.setDuration(200);
        va.addUpdateListener(a -> {
            float t = (float) a.getAnimatedValue();
            h.infoBg.setColor((int) argb.evaluate(t, fill0, fill));
            h.info.setImageTintList(ColorStateList.valueOf((int) argb.evaluate(t, ink0, ink)));
        });
        h.infoAnim = va;
        va.start();
    }

    private void openNotes(PageHolder h, Notes.Result r) {
        if (openNotes != null && openNotes != h) closeNotes(openNotes, false);
        LinearLayout list = vertical();
        boolean first = true;
        if (!r.foot.isEmpty()) {
            list.addView(noteLabel(bible.abbr + " footnotes"), matchWrap(0, dp(8)));
            first = false;
            for (int k = 0; k < r.foot.size(); k++) list.addView(noteText(r.foot.get(k)), matchWrap(k == 0 ? 0 : dp(8), 0));
        }
        if (!r.study.isEmpty()) {
            list.addView(noteLabel("Tyndale Open Study Notes"), matchWrap(first ? 0 : dp(16), dp(8)));
            first = false;
            for (int k = 0; k < r.study.size(); k++) list.addView(noteText(r.study.get(k)), matchWrap(k == 0 ? 0 : dp(8), 0));
            list.addView(text(NOTES_CREDIT, 12, fSub), matchWrap(dp(12), 0));
        }
        if (first) list.addView(text("No notes on this verse", 15, fSub), matchWrap(0, 0));

        NotesScroll scroll = new NotesScroll(this, dp(36));
        scroll.addView(list, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        scroll.setContentDescription("Notes on " + bible.ref(h.idx));
        View sep = new View(this);
        sep.setBackgroundColor(fBoxStroke);
        LinearLayout wrap = vertical();
        wrap.addView(sep, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, Math.max(1, dp(1))));
        ((LinearLayout.LayoutParams) sep.getLayoutParams()).topMargin = dp(15);
        ((LinearLayout.LayoutParams) sep.getLayoutParams()).bottomMargin = dp(15);
        wrap.addView(scroll, matchWrap(0, 0));

        // Six lines (and the heading above them), or what's left of the screen if that's less.
        View col = (View) h.box.getParent();
        int room = col.getHeight() - col.getPaddingTop() - col.getPaddingBottom() - h.box.getHeight() - dp(18) - h.actions.getHeight();
        int chrome = dp(15) * 2 + Math.max(1, dp(1));
        int most = Math.max(3 * dp(NOTE_LINE_DP), Math.min(NOTE_LINES * dp(NOTE_LINE_DP) + dp(22), room - chrome));
        scroll.setMaxHeight(most);
        int inner = h.box.getWidth() - h.box.getPaddingLeft() - h.box.getPaddingRight();
        wrap.measure(View.MeasureSpec.makeMeasureSpec(inner, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(0, View.MeasureSpec.UNSPECIFIED));
        final int full = wrap.getMeasuredHeight();

        LinearLayout.LayoutParams lp = matchWrap(0, 0);
        ((LinearLayout) h.box).addView(wrap, lp);
        h.notes = wrap;
        h.notesSep = sep;
        h.notesScroll = scroll;
        openNotes = h;
        setInfoOn(h, true, true);
        if (!transitionsOn()) return;
        lp.height = 0;
        sep.setScaleX(0f);
        sep.setAlpha(0f);
        scroll.setAlpha(0f);
        // The same timings and curves as the iPhone: the box grows over 420 ms; the line draws out
        // from 30 to 290 ms; the notes fade in and rise 10 dp from 100 to 420 ms (iOS's ease-out).
        PathInterpolator glide = new PathInterpolator(0.3f, 0f, 0.1f, 1f);
        PathInterpolator iosEaseOut = new PathInterpolator(0f, 0f, 0.58f, 1f);
        ValueAnimator va = ValueAnimator.ofFloat(0f, 420f);
        va.setDuration(420);
        va.setInterpolator(new LinearInterpolator());
        va.addUpdateListener(a -> {
            float ms = (float) a.getAnimatedValue();
            lp.height = Math.round(full * glide.getInterpolation(ms / 420f));
            wrap.setLayoutParams(lp);
            float line = iosEaseOut.getInterpolation(clamp01((ms - 30f) / 260f));
            sep.setScaleX(line);
            sep.setAlpha(line);
            float words = iosEaseOut.getInterpolation(clamp01((ms - 100f) / 320f));
            scroll.setAlpha(words);
            scroll.setTranslationY((1f - words) * dp(10));
        });
        va.addListener(new AnimatorListenerAdapter() {
            @Override
            public void onAnimationEnd(Animator a) {
                lp.height = ViewGroup.LayoutParams.WRAP_CONTENT;
                wrap.setLayoutParams(lp);
                if (h.notesAnim == va) h.notesAnim = null;
            }
        });
        h.notesAnim = va;
        va.start();
    }

    private void closeNotes(PageHolder h, boolean animate) {
        final LinearLayout wrap = h.notes;
        if (wrap == null) return;
        final View sep = h.notesSep;
        final NotesScroll scroll = h.notesScroll;
        h.notes = null;
        h.notesSep = null;
        h.notesScroll = null;
        if (openNotes == h) openNotes = null;
        if (h.notesAnim != null) {
            ValueAnimator a = h.notesAnim;
            h.notesAnim = null;
            a.removeAllListeners();
            a.cancel();
        }
        setInfoOn(h, false, animate);
        Runnable remove = () -> {
            ViewGroup parent = (ViewGroup) wrap.getParent();
            if (parent != null) parent.removeView(wrap);
        };
        if (!animate || !transitionsOn()) {
            remove.run();
            return;
        }
        final int from = wrap.getHeight();
        final float s0 = scroll.getAlpha();
        final LinearLayout.LayoutParams lp = (LinearLayout.LayoutParams) wrap.getLayoutParams();
        wrap.setEnabled(false);
        scroll.setEnabled(false);
        ValueAnimator va = ValueAnimator.ofFloat(0f, 1f);
        va.setDuration(260);
        va.setInterpolator(new AccelerateInterpolator(1.2f));
        va.addUpdateListener(a -> {
            float t = (float) a.getAnimatedValue();
            lp.height = Math.round(from * (1f - t));
            wrap.setLayoutParams(lp);
            scroll.setAlpha(s0 * (1f - clamp01(t / 0.6f)));
            sep.setAlpha(1f - clamp01(t / 0.8f));
        });
        va.addListener(new AnimatorListenerAdapter() {
            @Override
            public void onAnimationEnd(Animator a) {
                remove.run();
            }
        });
        va.start();
    }

    private void turnGear(boolean open, boolean anim) {
        if (gearButton == null) return;
        float to = open ? 90f : 0f;
        if (anim && transitionsOn()) {
            gearButton.animate().rotation(to).setDuration(320)
                    .setInterpolator(new DecelerateInterpolator(1.8f)).start();
        } else {
            gearButton.setRotation(to);
        }
    }

    private LinearLayout settingSection(LinearLayout card, String label, String[] labels, int[] values,
                                        String prefKey, int def, IntConsumer onPick) {
        LinearLayout sec = vertical();
        TextView l = text(label.toUpperCase(Locale.getDefault()), 12, color(R.color.subtext));
        l.setTypeface(Fonts.bold());
        l.setLetterSpacing(0.1f);
        l.setPadding(dp(4), 0, dp(4), 0);
        sec.addView(l, matchWrap(dp(18), dp(8)));
        sec.addView(segmented(labels, values, prefKey, def, onPick), matchWrap(0, 0));
        card.addView(sec, matchWrap(0, 0));
        return sec;
    }

    /**
     * A segmented control: equal-width options on a track, with a gradient highlight that glides to
     * the option you tap while the labels swap colour and the tapped one gives a little bounce.
     */
    private View segmented(String[] labels, int[] values, String prefKey, int def, IntConsumer onPick) {
        return segmented(labels, values, prefKey, def, onPick, 14);
    }

    /** The same, with labels at another size (13 fits five options across a card). */
    private View segmented(String[] labels, int[] values, String prefKey, int def, IntConsumer onPick, int sp) {
        FrameLayout seg = new FrameLayout(this);
        GradientDrawable track = new GradientDrawable();
        track.setColor(color(R.color.track));
        track.setCornerRadius(dp(15));
        seg.setBackground(track);
        seg.setPadding(dp(4), dp(4), dp(4), dp(4));

        final View hl = new View(this);
        GradientDrawable hlBg = new GradientDrawable(GradientDrawable.Orientation.TL_BR,
                new int[]{color(R.color.accent_a), color(R.color.accent_b)});
        hlBg.setCornerRadius(dp(11));
        hl.setBackground(hlBg);
        seg.addView(hl, new FrameLayout.LayoutParams(0, 0)); // sized to an option once laid out

        final LinearLayout row = horizontal();
        seg.addView(row, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT));
        final TextView[] opts = new TextView[labels.length];
        int current = 0;
        for (int i = 0; i < values.length; i++) if (values[i] == prefs.getInt(prefKey, def)) current = i;
        final int[] sel = {current};
        final int onColor = Color.WHITE, offColor = color(R.color.text);
        for (int i = 0; i < labels.length; i++) {
            final int idx = i;
            TextView o = text(labels[i], sp, i == current ? onColor : offColor);
            o.setTypeface(Fonts.bold());
            o.setGravity(Gravity.CENTER);
            o.setSingleLine(true);
            o.setPadding(dp(sp < 14 ? 1 : 4), dp(10), dp(sp < 14 ? 1 : 4), dp(10));
            o.setBackground(ripple(Color.TRANSPARENT, dp(11), false));
            o.setOnClickListener(v -> {
                bump(v);
                if (idx == sel[0]) return;
                TextView from = opts[sel[0]];
                sel[0] = idx;
                prefs.edit().putInt(prefKey, values[idx]).commit();
                glide(hl, from, (TextView) v, onColor, offColor);
                if (onPick != null) onPick.accept(values[idx]);
            });
            row.addView(o, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
            opts[i] = o;
        }
        row.getViewTreeObserver().addOnPreDrawListener(new ViewTreeObserver.OnPreDrawListener() {
            @Override
            public boolean onPreDraw() {
                row.getViewTreeObserver().removeOnPreDrawListener(this);
                TextView o = opts[sel[0]];
                ViewGroup.LayoutParams lp = hl.getLayoutParams();
                lp.width = o.getWidth();
                lp.height = o.getHeight();
                hl.setLayoutParams(lp);
                hl.setTranslationX(o.getLeft());
                return false; // lay out again with the highlight in place before drawing
            }
        });
        return seg;
    }

    /** Moves a segmented control's highlight from one option to another and swaps their colours. */
    private void glide(View hl, TextView from, TextView to, int onColor, int offColor) {
        float x0 = hl.getTranslationX(), x1 = to.getLeft();
        if (!transitionsOn()) {
            hl.setTranslationX(x1);
            from.setTextColor(offColor);
            to.setTextColor(onColor);
            return;
        }
        ValueAnimator va = ValueAnimator.ofFloat(0f, 1f);
        va.setDuration(260);
        va.setInterpolator(new PathInterpolator(0.3f, 0f, 0.1f, 1f));
        ArgbEvaluator argb = new ArgbEvaluator();
        va.addUpdateListener(a -> {
            float t = (float) a.getAnimatedValue();
            hl.setTranslationX(x0 + (x1 - x0) * t);
            // a slight stretch mid-flight makes the glide feel springy
            hl.setScaleX(1f + 0.08f * (float) Math.sin(Math.PI * t));
            from.setTextColor((int) argb.evaluate(t, onColor, offColor));
            to.setTextColor((int) argb.evaluate(t, offColor, onColor));
        });
        va.start();
    }

    /** Quick press-down-and-spring-back on a tapped control. */
    private void bump(View v) {
        if (!transitionsOn()) return;
        v.animate().cancel();
        v.animate().scaleX(0.92f).scaleY(0.92f).setDuration(70).setInterpolator(new DecelerateInterpolator())
                .withEndAction(() -> v.animate().scaleX(1f).scaleY(1f).setDuration(220)
                        .setInterpolator(new OvershootInterpolator(3f)).start())
                .start();
    }

    /**
     * Loads the translation just picked in the background, keeping the settings card open, then
     * crossfades the screen underneath to the new text. The reading position is carried over by
     * book, chapter and verse (verse indices differ between translations).
     */
    private void switchTranslation(int target) {
        final int gen = ++translationGen;
        if (translationStatus != null) {
            translationStatus.animate().cancel();
            translationStatus.setText("Loading " + Bible.TRANSLATION_TITLES[target] + "…");
            translationStatus.setAlpha(0.5f);
        }
        new Thread(() -> {
            Bible nb = loadBible(target);
            runOnUiThread(() -> {
                if (isFinishing() || isDestroyed() || gen != translationGen) return;
                finishSwipe();
                Bible old = bible;
                SharedPreferences.Editor e = prefs.edit()
                        .putInt("read_part", 0)
                        .putInt("shuffle_part", 0);
                int readPos = prefs.getInt("read_pos", -1);
                if (old != null && readPos >= 0 && readPos < old.count) {
                    e.putInt("read_pos", nb.indexAtOrAfter(old.book[readPos], old.chapter[readPos],
                            old.verse[readPos]));
                }
                e.commit();
                bible = nb;
                VerseWidget.refreshAll(this); // the widgets read the new translation
                paginator = null;
                shuffle = null;
                savedOrder = savedIndexes();
                topicOrder = topicTag() >= 0 ? nb.tags.versesWith(topicTag()) : null;
                if (notedOrder != null) notedOrder = notedIndexes(matchingNotes());
                writeReminders();
                if (translationStatus != null) {
                    translationStatus.setText(nb.title + "  ✓");
                    translationStatus.animate().alpha(1f).setDuration(200).start();
                }
                navDir = 0; // crossfade
                refreshScreen();
            });
        }, "bible-loader").start();
    }

    /** Rebuilds whatever screen is showing (after the translation changes). */
    private void refreshScreen() {
        finishSwipe();
        switch (screen) {
            case SCREEN_FEED:
                showFeed(feedMode, -1);
                break;
            case SCREEN_BOOKS:
                showBooks();
                break;
            case SCREEN_CHAPTERS:
                if (browseBook >= 0) showChapters(browseBook);
                else showBooks();
                break;
            case SCREEN_VERSES:
                showBooks();
                break;
            case SCREEN_SAVED:
                showSaved();
                break;
            case SCREEN_STREAK:
                showStreak();
                break;
            case SCREEN_STATS:
                showStats();
                break;
            case SCREEN_TESTAMENT:
                showTestament(testament);
                break;
            case SCREEN_NOTES:
                showNotes();
                break;
            case SCREEN_TOPICS:
                showTopics();
                break;
            case SCREEN_SETTINGS:
                if (scrollOf(root) != null) keepSettingsScroll = scrollOf(root).getScrollY();
                showSettings(settingsPage);
                break;
            default:
                int y = homeScroll != null ? homeScroll.getScrollY() : 0;
                pendingHomeScroll = y;
                showHome();
        }
    }

    /**
     * Applies the theme (background + light/dark UI) in place: no activity restart, so it starts
     * on the frame you tap.
     * A snapshot of the old look covers the screen and blurs and fades away while the rebuilt
     * screen underneath comes into focus.
     */
    private void switchTheme() {
        Bitmap shot = null;
        View decor = getWindow().getDecorView(); // includes the settings card, if open
        if (transitionsOn() && decor.getWidth() > 0 && decor.getHeight() > 0) {
            try {
                shot = Bitmap.createBitmap(decor.getWidth(), decor.getHeight(), Bitmap.Config.ARGB_8888);
                decor.draw(new Canvas(shot));
            } catch (OutOfMemoryError e) {
                shot = null;
            }
        }
        if (shot != null) coverWith(shot);

        loadThemeResources();
        FeedBackground fresh = makeBackground(); // the shared backdrop in the new style
        appFrame.removeView(background);
        appFrame.addView(fresh, 0, match());
        background = fresh;
        navBar.setBehind(background, root);
        requestFastestDisplay();
        boolean settingsOpen = settingsPanel != null;
        if (settingsOpen && settingsPanel.getChildCount() > 1) { // reopened exactly where it is, scrolled as it is
            View sheet = settingsPanel.getChildAt(1);
            keepSettingsTop = ((FrameLayout.LayoutParams) sheet.getLayoutParams()).topMargin;
            keepSettingsScroll = sheet.getScrollY();
        }
        if (settingsOpen) { // rebuild the card in the new colours, already open
            ViewGroup parent = (ViewGroup) settingsPanel.getParent();
            if (parent != null) parent.removeView(settingsPanel);
            settingsPanel = null;
            translationStatus = null;
        }
        navDir = NAV_NONE;
        refreshScreen();
        if (settingsOpen) {
            // Open once the new screen is laid out, so the card sits right under the gear.
            root.getViewTreeObserver().addOnPreDrawListener(new ViewTreeObserver.OnPreDrawListener() {
                @Override
                public boolean onPreDraw() {
                    root.getViewTreeObserver().removeOnPreDrawListener(this);
                    openSettings(false);
                    return true;
                }
            });
        }
        if (coverView != null) blurAway(coverView);
    }

    /** Resources for the chosen theme: light UI for "Blur light", dark UI otherwise. */
    private void loadThemeResources() {
        Fonts.load(this, prefs);
        int night = nightFor(prefs);
        Configuration c = new Configuration(getResources().getConfiguration());
        c.uiMode = (c.uiMode & ~Configuration.UI_MODE_NIGHT_MASK) | night;
        themed = createConfigurationContext(c).getResources();
    }

    /** Puts a picture of the current screen on top of everything (it also blocks touches). */
    private void coverWith(Bitmap shot) {
        removeCover();
        ImageView cover = new ImageView(this);
        cover.setImageBitmap(shot);
        cover.setScaleType(ImageView.ScaleType.FIT_XY);
        cover.setClickable(true);
        ((ViewGroup) getWindow().getDecorView()).addView(cover,
                new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT,
                        ViewGroup.LayoutParams.MATCH_PARENT));
        coverView = cover;
        coverShot = shot;
    }

    private void removeCover() {
        if (coverView != null) {
            coverView.animate().cancel();
            ViewGroup parent = (ViewGroup) coverView.getParent();
            if (parent != null) parent.removeView(coverView);
        }
        if (root != null && Build.VERSION.SDK_INT >= 31) root.setRenderEffect(null);
        if (coverShot != null) coverShot.recycle();
        coverView = null;
        coverShot = null;
    }

    /**
     * The blur transition: the old look blurs out and fades while the new screen sharpens into
     * focus (Android 12+). Older Android versions get a fade with a slight zoom instead.
     */
    private void blurAway(final ImageView cover) {
        final boolean blur = Build.VERSION.SDK_INT >= 31;
        final float maxBlur = dp(28);
        ValueAnimator va = ValueAnimator.ofFloat(0f, 1f);
        va.setDuration(420);
        va.setInterpolator(new DecelerateInterpolator(1.4f));
        va.addUpdateListener(a -> {
            if (coverView != cover) return;
            float t = (float) a.getAnimatedValue();
            cover.setAlpha(1f - t);
            if (blur) {
                float out = 0.5f + maxBlur * Math.min(1f, t * 1.6f); // old look: sharp -> very blurry
                cover.setRenderEffect(RenderEffect.createBlurEffect(out, out, Shader.TileMode.CLAMP));
                float in = maxBlur * 0.6f * (1f - t); // new look: slightly blurry -> sharp
                root.setRenderEffect(in < 0.5f ? null
                        : RenderEffect.createBlurEffect(in, in, Shader.TileMode.CLAMP));
            } else {
                float s = 1f + 0.04f * t;
                cover.setScaleX(s);
                cover.setScaleY(s);
            }
        });
        va.addListener(new AnimatorListenerAdapter() {
            @Override
            public void onAnimationEnd(Animator a) {
                if (coverView == cover) removeCover();
            }
        });
        va.start();
    }

    /** Where a round button under a verse goes: 8dp after the one before it. */
    private LinearLayout.LayoutParams iconLp() {
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(dp(37), dp(37));
        lp.leftMargin = dp(8);
        return lp;
    }

    /** A round button with an icon, as the ones under a verse. */
    private ImageView iconPill(int icon, String label) {
        ImageView b = new ImageView(this);
        b.setImageResource(icon);
        b.setImageTintList(ColorStateList.valueOf(fText));
        b.setPadding(dp(8), dp(8), dp(8), dp(8));
        b.setBackground(ripple(fPill, dp(20), false));
        b.setContentDescription(label);
        return b;
    }

    private TextView pill(String label, int fill, View.OnClickListener click) {
        return pill(label, fill, Color.WHITE, click);
    }

    private TextView pill(String label, int fill, int textColor, View.OnClickListener click) {
        TextView p = text(label, 14, textColor);
        p.setTypeface(Fonts.bold());
        p.setGravity(Gravity.CENTER);
        p.setPadding(dp(16), dp(9), dp(16), dp(9));
        p.setBackground(ripple(fill, dp(20), false));
        if (click != null) p.setOnClickListener(click);
        return p;
    }

    private TextView tab(String label, boolean active, View.OnClickListener click) {
        TextView t = text(label, 16, active ? fText : fSub);
        t.setTypeface(active ? Fonts.bold() : Fonts.regular());
        t.setPadding(dp(12), dp(8), dp(12), dp(8));
        if (!fLightBars) t.setShadowLayer(dp(4), 0, 0, 0x66000000);
        t.setBackground(ripple(Color.TRANSPARENT, dp(18), false));
        t.setOnClickListener(click);
        return t;
    }

    private Drawable ripple(int fill, int radius, boolean stroke) {
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(fill);
        bg.setCornerRadius(radius);
        if (stroke) bg.setStroke(Math.max(1, dp(1) / 2 + 1), color(R.color.stroke));
        GradientDrawable mask = new GradientDrawable();
        mask.setColor(Color.WHITE);
        mask.setCornerRadius(radius);
        return new RippleDrawable(ColorStateList.valueOf(0x33808080), bg, mask);
    }

    private TextView text(String s, float sp, int color) {
        TextView t = new TextView(this);
        t.setText(s);
        t.setTextSize(TypedValue.COMPLEX_UNIT_SP, Fonts.sp(sp));
        t.setTextColor(color);
        t.setTypeface(Fonts.regular()); // the font Settings chose (callers make it bold where needed)
        return t;
    }

    private LinearLayout vertical() {
        LinearLayout l = new LinearLayout(this);
        l.setOrientation(LinearLayout.VERTICAL);
        return l;
    }

    private LinearLayout horizontal() {
        LinearLayout l = new LinearLayout(this);
        l.setOrientation(LinearLayout.HORIZONTAL);
        return l;
    }

    private static FrameLayout.LayoutParams match() {
        return new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT);
    }

    private static LinearLayout.LayoutParams matchWrap(int top, int bottom) {
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lp.topMargin = top;
        lp.bottomMargin = bottom;
        return lp;
    }

    private int color(int id) {
        return themed.getColor(id, null);
    }

    private int dp(float v) {
        return (int) (v * getResources().getDisplayMetrics().density + 0.5f);
    }
}
