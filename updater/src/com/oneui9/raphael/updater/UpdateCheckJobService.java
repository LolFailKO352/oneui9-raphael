package com.oneui9.raphael.updater;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.job.JobParameters;
import android.app.job.JobService;
import android.content.Intent;

public class UpdateCheckJobService extends JobService {
    private static final String CHANNEL_ID = "oneui9_ota";

    @Override
    public boolean onStartJob(JobParameters params) {
        new Thread(() -> {
            try {
                String repo = UpdateChecker.getRepo(this);
                String local = UpdateChecker.getCurrentVersion(this);
                UpdateChecker.ReleaseInfo info = UpdateChecker.fetchLatestRelease(repo);
                getSharedPreferences(MainActivity.PREFS, MODE_PRIVATE)
                        .edit()
                        .putLong(MainActivity.KEY_LAST_CHECKED, System.currentTimeMillis())
                        .apply();
                if (UpdateChecker.isNewerVersion(info.tagName, local) && !info.parts.isEmpty()) {
                    postNotification(info.tagName);
                }
            } catch (Exception ignored) {
            } finally {
                jobFinished(params, false);
            }
        }).start();
        return true;
    }

    @Override
    public boolean onStopJob(JobParameters params) {
        return true;
    }

    private void postNotification(String version) {
        NotificationManager nm = getSystemService(NotificationManager.class);
        if (nm == null) return;
        NotificationChannel ch = new NotificationChannel(CHANNEL_ID,
                getString(R.string.notif_channel), NotificationManager.IMPORTANCE_DEFAULT);
        nm.createNotificationChannel(ch);

        Intent i = new Intent(this, MainActivity.class);
        i.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
        PendingIntent pi = PendingIntent.getActivity(this, 0, i,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        Notification n = new Notification.Builder(this, CHANNEL_ID)
                .setSmallIcon(android.R.drawable.stat_sys_download_done)
                .setContentTitle(getString(R.string.notif_title))
                .setContentText(getString(R.string.notif_text, version))
                .setContentIntent(pi)
                .setAutoCancel(true)
                .build();
        nm.notify(9001, n);
    }
}
