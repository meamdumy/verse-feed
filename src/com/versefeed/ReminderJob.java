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
 * The daily notification (off unless turned on in Settings): the verse of the day, once a day, in the
 * morning. No alarm: the system runs this job about once an hour whenever it suits the phone (it
 * never wakes it), and the first run from 8 in the morning posts the day's notification. The app
 * writes the next two weeks' verses ahead of time ("reminder_texts"), so nothing has to be loaded;
 * past those it just says today's verse is waiting.
 */
public final class ReminderJob extends JobService {
    static final String ON = "reminder", TEXTS = "reminder_texts", SENT = "reminder_sent";
    static final String OPEN_DAILY = "open_daily";
    private static final int JOB = 1;
    private static final int FROM_HOUR = 8, UNTIL_HOUR = 21; // not before 8 in the morning, nor late at night
    private static final String CHANNEL = "daily";

    static SharedPreferences prefs(Context c) {
        return c.getSharedPreferences("state", Context.MODE_PRIVATE);
    }

    /** Starts the hourly check, or stops it if the notification is off. */
    static void schedule(Context c) {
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
        SharedPreferences p = prefs(this);
        long today = LocalDate.now().toEpochDay();
        int hour = LocalTime.now().getHour();
        if (p.getInt(ON, 0) != 0 && p.getLong(SENT, -1) != today && hour >= FROM_HOUR && hour < UNTIL_HOUR) {
            if (post(this, p, today)) p.edit().putLong(SENT, today).apply();
        }
        return false; // done
    }

    @Override
    public boolean onStopJob(JobParameters params) {
        return true; // try again later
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
