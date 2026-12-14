package com.versefeed;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneId;

/**
 * Wakes the app at the daily notification's time: exactly where the phone allows it, otherwise within
 * ten minutes of it (no special permission needed). It posts the notification and sets the next one;
 * after a restart, the boot broadcast sets it again.
 */
public final class ReminderAlarm extends BroadcastReceiver {
    @Override
    public void onReceive(Context c, Intent intent) {
        ReminderJob.due(c);
        set(c);
    }

    private static PendingIntent intent(Context c) {
        return PendingIntent.getBroadcast(c, 2, new Intent(c, ReminderAlarm.class),
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    /** The next time the notification is due (today if it's still to come and not sent, else tomorrow). */
    static void set(Context c) {
        AlarmManager am = (AlarmManager) c.getSystemService(Context.ALARM_SERVICE);
        if (am == null) return;
        PendingIntent pi = intent(c);
        if (ReminderJob.prefs(c).getInt(ReminderJob.ON, 0) == 0) {
            am.cancel(pi);
            return;
        }
        int t = ReminderJob.time(ReminderJob.prefs(c));
        LocalDate day = LocalDate.now();
        LocalDateTime at = day.atTime(t / 60, t % 60);
        boolean sent = ReminderJob.prefs(c).getLong(ReminderJob.SENT, -1) == day.toEpochDay();
        if (sent || !at.isAfter(LocalDateTime.now())) at = at.plusDays(1);
        long when = at.atZone(ZoneId.systemDefault()).toInstant().toEpochMilli();
        if (android.os.Build.VERSION.SDK_INT < 31 || am.canScheduleExactAlarms()) {
            am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, when, pi);
        } else {
            am.setWindow(AlarmManager.RTC_WAKEUP, when, 10 * 60_000L, pi); // within 10 minutes of the time
        }
    }
}
