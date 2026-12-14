package com.versefeed;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.job.JobInfo;
import android.app.job.JobParameters;
import android.app.job.JobScheduler;
import android.app.job.JobService;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.os.Build;

import org.json.JSONException;
import org.json.JSONObject;

import java.time.LocalDate;
import java.time.LocalTime;

/**
 * The daily notification (off unless turned on in Settings): the verse of the day, once a day, at the
 * time Settings chose (8 in the morning unless changed). An inexact alarm (see {@link ReminderAlarm})
 * posts it about then; this job, run about once an hour, posts it if the alarm didn't. The app
 * writes the next two weeks' verses ahead of time ("reminder_texts"), so nothing has to be loaded;
 * past those it just says today's verse is waiting.
 */
public final class ReminderJob extends JobService {
    static final String ON = "reminder", TEXTS = "reminder_texts", SENT = "reminder_sent", TIME = "reminder_time";
    static final String OPEN_DAILY = "open_daily";
    private static final int JOB = 1;
    private static final int DEFAULT_TIME = 8 * 60; // 8 in the morning, unless Settings says otherwise
    private static final String CHANNEL = "daily";

    /** When the notification comes, in minutes after midnight. */
    static int time(SharedPreferences p) {
        return Math.max(0, Math.min(24 * 60 - 1, p.getInt(TIME, DEFAULT_TIME)));
    }

    static SharedPreferences prefs(Context c) {
        return c.getSharedPreferences("state", Context.MODE_PRIVATE);
    }

    /**
     * Sets the alarm for the next time the notification is due, and starts the hourly check that
     * backs it up (after a restart, say); or stops both if the notification is off.
     */
    static void schedule(Context c) {
        ReminderAlarm.set(c);
        JobScheduler js = (JobScheduler) c.getSystemService(Context.JOB_SCHEDULER_SERVICE);
        if (js == null) return;
        if (prefs(c).getInt(ON, 0) == 0) {
            js.cancel(JOB);
            return;
        }
        if (js.getPendingJob(JOB) != null) return; // already running every hour
        js.schedule(new JobInfo.Builder(JOB, new ComponentName(c, ReminderJob.class))
                .setPeriodic(60 * 60_000L, 30 * 60_000L)
                .setPersisted(true) // carries on after the phone restarts
                .build());
    }

    @Override
    public boolean onStartJob(JobParameters params) {
        due(this);
        ReminderAlarm.set(this);
        return false; // done
    }

    @Override
    public boolean onStopJob(JobParameters params) {
        return true; // try again later
    }

    /** Posts today's notification if its time has come and it hasn't been posted yet. */
    static void due(Context c) {
        SharedPreferences p = prefs(c);
        long today = LocalDate.now().toEpochDay();
        LocalTime now = LocalTime.now();
        int minute = now.getHour() * 60 + now.getMinute();
        if (p.getInt(ON, 0) != 0 && p.getLong(SENT, -1) != today && minute >= time(p)) {
            if (post(c, p, today)) p.edit().putLong(SENT, today).apply();
        }
    }

    private static boolean post(Context c, SharedPreferences p, long today) {
        NotificationManager nm = (NotificationManager) c.getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm == null || (Build.VERSION.SDK_INT >= 33 && !nm.areNotificationsEnabled())) return false;
        nm.createNotificationChannel(new NotificationChannel(CHANNEL, "Daily verse", NotificationManager.IMPORTANCE_DEFAULT));
        String ref = null, text = null;
        try {
            JSONObject day = new JSONObject(p.getString(TEXTS, "{}")).optJSONObject(String.valueOf(today));
            if (day != null) {
                ref = day.optString("ref", null);
                text = day.optString("text", null);
            }
        } catch (JSONException ignored) {
            // nothing written ahead: the plain notification
        }
        Intent open = new Intent(c, MainActivity.class).putExtra(OPEN_DAILY, true)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP | Intent.FLAG_ACTIVITY_SINGLE_TOP);
        PendingIntent tap = PendingIntent.getActivity(c, 1, open, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
        String title = ref != null ? "Verse of the day · " + ref : "Verse of the day";
        String body = text != null ? text : "Today’s verse is waiting for you."; // verses carry their own quotes
        nm.notify(1, new Notification.Builder(c, CHANNEL)
                .setSmallIcon(R.drawable.ic_stat_verse)
                .setColor(0xFF7C3AED)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(new Notification.BigTextStyle().bigText(body))
                .setContentIntent(tap)
                .setAutoCancel(true)
                .build());
        return true;
    }
}
