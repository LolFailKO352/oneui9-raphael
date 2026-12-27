package com.oneui9.raphael.updater;

import android.Manifest;
import android.app.Activity;
import android.app.AlertDialog;
import android.app.job.JobInfo;
import android.app.job.JobScheduler;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.view.View;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ProgressBar;
import android.widget.Switch;
import android.widget.TextView;
import android.widget.Toast;

import java.io.File;
import java.text.DateFormat;
import java.util.Date;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.atomic.AtomicBoolean;

public class MainActivity extends Activity {
    public static final String PREFS = "oneui9_updater_prefs";
    public static final String KEY_AUTO_CHECK = "auto_check";
    public static final String KEY_LAST_CHECKED = "last_checked";
    public static final String KEY_READY_FILE = "ready_file";
    public static final String KEY_READY_VER = "ready_ver";
    public static final int JOB_ID = 9001;

    private enum State { IDLE, CHECKING, UPDATE_AVAILABLE, DOWNLOADING, READY, ERROR }

    private final Handler main = new Handler(Looper.getMainLooper());
    private final ExecutorService pool = Executors.newSingleThreadExecutor();
    private final AtomicBoolean cancelled = new AtomicBoolean(false);

    private State state = State.IDLE;
    private UpdateChecker.ReleaseInfo latestRelease;
    private File readyZip;
    private String repo;
    private String currentVersion;
    private SharedPreferences prefs;

    private TextView tvBadge, tvStatusTitle, tvStatusSub, tvProgressDetail, tvProgressPct;
    private TextView tvReleaseNotes, tvInfoVersion, tvInfoDevice, tvInfoSystem, tvInfoKernel;
    private TextView tvInfoRepo, tvInfoLastChecked, tvRootStatus;
    private LinearLayout layoutProgress, cardNotes;
    private ProgressBar progressBar;
    private Button btnPrimary, btnSecondary;
    private Switch switchAuto;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);

        prefs = getSharedPreferences(PREFS, MODE_PRIVATE);
        repo = UpdateChecker.getRepo(this);
        currentVersion = UpdateChecker.getCurrentVersion(this);

        tvBadge = findViewById(R.id.tv_badge);
        tvStatusTitle = findViewById(R.id.tv_status_title);
        tvStatusSub = findViewById(R.id.tv_status_sub);
        tvProgressDetail = findViewById(R.id.tv_progress_detail);
        tvProgressPct = findViewById(R.id.tv_progress_pct);
        tvReleaseNotes = findViewById(R.id.tv_release_notes);
        tvInfoVersion = findViewById(R.id.tv_info_version);
        tvInfoDevice = findViewById(R.id.tv_info_device);
        tvInfoSystem = findViewById(R.id.tv_info_system);
        tvInfoKernel = findViewById(R.id.tv_info_kernel);
        tvInfoRepo = findViewById(R.id.tv_info_repo);
        tvInfoLastChecked = findViewById(R.id.tv_info_last_checked);
        tvRootStatus = findViewById(R.id.tv_root_status);
        layoutProgress = findViewById(R.id.layout_progress);
        cardNotes = findViewById(R.id.card_notes);
        progressBar = findViewById(R.id.progress_bar);
        btnPrimary = findViewById(R.id.btn_primary);
        btnSecondary = findViewById(R.id.btn_secondary);
        switchAuto = findViewById(R.id.switch_auto_check);

        populateInfo();
        restoreReadyPackage();

        boolean auto = prefs.getBoolean(KEY_AUTO_CHECK, true);
        switchAuto.setChecked(auto);
        switchAuto.setOnCheckedChangeListener((b, isChecked) -> {
            prefs.edit().putBoolean(KEY_AUTO_CHECK, isChecked).apply();
            if (isChecked) {
                scheduleDailyCheck(this);
            } else {
                cancelDailyCheck(this);
            }
        });
        if (auto) scheduleDailyCheck(this);

        View btnBack = findViewById(R.id.btn_back);
        if (btnBack != null) btnBack.setOnClickListener(v -> finish());

        findViewById(R.id.row_repo).setOnClickListener(v ->
                openUrl("https://github.com/" + repo + "/releases"));

        btnPrimary.setOnClickListener(v -> onPrimaryClick());
        btnSecondary.setOnClickListener(v -> onSecondaryClick());

        requestNotifPermission();
        checkRootAsync();

        if (state == State.IDLE) {
            checkForUpdates();
        }
    }

    private void populateInfo() {
        tvInfoVersion.setText(currentVersion);
        tvInfoDevice.setText("Redmi K20 Pro / Mi 9T Pro (raphael)");
        String oneui = UpdateChecker.getSysProp("ro.build.version.oneui", "90000");
        tvInfoSystem.setText("One UI " + (oneui.startsWith("9") ? "9.0" : oneui) + " • Android " + Build.VERSION.RELEASE);
        String kernel = System.getProperty("os.version", "4.14.357-KSUN-SuSFS");
        tvInfoKernel.setText(kernel);
        tvInfoRepo.setText(repo);
        updateLastCheckedText();
    }

    private void updateLastCheckedText() {
        long ts = prefs.getLong(KEY_LAST_CHECKED, 0L);
        if (ts > 0L) {
            tvInfoLastChecked.setText(DateFormat.getDateTimeInstance(DateFormat.MEDIUM, DateFormat.SHORT)
                    .format(new Date(ts)));
        } else {
            tvInfoLastChecked.setText(R.string.never);
        }
    }

    private void restoreReadyPackage() {
        String path = prefs.getString(KEY_READY_FILE, "");
        String ver = prefs.getString(KEY_READY_VER, "");
        if (!path.isEmpty() && !ver.isEmpty()) {
            File f = new File(path);
            if (f.exists() && f.length() > 1024L && UpdateChecker.isNewerVersion(ver, currentVersion)) {
                readyZip = f;
                showReadyState(ver);
            } else {
                prefs.edit().remove(KEY_READY_FILE).remove(KEY_READY_VER).apply();
            }
        }
    }

    private void requestNotifPermission() {
        if (Build.VERSION.SDK_INT >= 33) {
            if (checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                requestPermissions(new String[]{Manifest.permission.POST_NOTIFICATIONS}, 101);
            }
        }
    }

    private void checkRootAsync() {
        pool.execute(() -> {
            boolean ok = UpdateChecker.hasRoot();
            main.post(() -> {
                tvRootStatus.setText(ok ? R.string.root_ok : R.string.root_missing);
                tvRootStatus.setTextColor(getColor(ok ? R.color.oui_ok : R.color.oui_warn));
            });
        });
    }

    private void onPrimaryClick() {
        switch (state) {
            case IDLE:
            case ERROR:
                checkForUpdates();
                break;
            case UPDATE_AVAILABLE:
                startDownload();
                break;
            case DOWNLOADING:
                cancelled.set(true);
                break;
            case READY:
                confirmInstall();
                break;
            case CHECKING:
                break;
        }
    }

    private void onSecondaryClick() {
        if (state == State.READY && readyZip != null) {
            if (readyZip.exists()) readyZip.delete();
            readyZip = null;
            prefs.edit().remove(KEY_READY_FILE).remove(KEY_READY_VER).apply();
            state = State.IDLE;
            checkForUpdates();
        } else if (latestRelease != null && latestRelease.htmlUrl != null) {
            openUrl(latestRelease.htmlUrl);
        } else {
            openUrl("https://github.com/" + repo + "/releases/latest");
        }
    }

    private void checkForUpdates() {
        state = State.CHECKING;
        tvBadge.setText(R.string.badge_checking);
        tvBadge.setTextColor(getColor(R.color.oui_badge_text));
        tvStatusTitle.setText(R.string.status_checking);
        tvStatusSub.setText(R.string.status_checking_sub);
        layoutProgress.setVisibility(View.GONE);
        btnPrimary.setEnabled(false);
        btnPrimary.setText(R.string.badge_checking);
        btnSecondary.setVisibility(View.GONE);

        pool.execute(() -> {
            try {
                UpdateChecker.ReleaseInfo info = UpdateChecker.fetchLatestRelease(repo);
                prefs.edit().putLong(KEY_LAST_CHECKED, System.currentTimeMillis()).apply();
                main.post(() -> onCheckSuccess(info));
            } catch (Exception e) {
                main.post(() -> onCheckError(e.getMessage()));
            }
        });
    }

    private void onCheckSuccess(UpdateChecker.ReleaseInfo info) {
        latestRelease = info;
        updateLastCheckedText();
        btnPrimary.setEnabled(true);

        String notes = (info.body == null || info.body.trim().isEmpty())
                ? getString(R.string.no_notes) : formatReleaseNotes(info.body.trim());
        tvReleaseNotes.setText(notes);
        cardNotes.setVisibility(View.VISIBLE);

        if (UpdateChecker.isNewerVersion(info.tagName, currentVersion)) {
            if (info.parts.isEmpty()) {
                state = State.ERROR;
                tvBadge.setText(R.string.badge_update_avail);
                tvStatusTitle.setText(R.string.status_available);
                tvStatusSub.setText(R.string.no_zip_assets);
                btnPrimary.setText(R.string.btn_check);
                btnSecondary.setText(R.string.btn_open_github);
                btnSecondary.setVisibility(View.VISIBLE);
                return;
            }
            state = State.UPDATE_AVAILABLE;
            tvBadge.setText(R.string.badge_update_avail);
            tvBadge.setTextColor(getColor(R.color.oui_badge_text));
            tvStatusTitle.setText(R.string.status_available);
            tvStatusSub.setText(getString(R.string.status_available_sub, info.tagName,
                    UpdateChecker.formatBytes(info.totalBytes)));
            btnPrimary.setText(R.string.btn_download_install);
            btnSecondary.setText(R.string.btn_open_github);
            btnSecondary.setVisibility(View.VISIBLE);
        } else {
            state = State.IDLE;
            tvBadge.setText(R.string.badge_up_to_date);
            tvBadge.setTextColor(getColor(R.color.oui_ok));
            tvStatusTitle.setText(R.string.status_idle);
            tvStatusSub.setText(getString(R.string.status_idle_sub) + " (" + info.tagName + ")");
            btnPrimary.setText(R.string.btn_check);
            btnSecondary.setText(R.string.btn_open_github);
            btnSecondary.setVisibility(View.VISIBLE);
        }
    }

    private String formatReleaseNotes(String raw) {
        String s = raw.replace("\r\n", "\n");
        s = s.replaceAll("(?m)^#{1,6}\\s+", "");
        s = s.replace("**", "").replace("__", "").replace("`", "");
        s = s.replaceAll("\\[([^\\]]+)\\]\\([^)]+\\)", "$1");
        s = s.replaceAll("(?m)^\\s*[-*]\\s+", "• ");
        return s.trim();
    }

    private void onCheckError(String msg) {
        state = State.ERROR;
        btnPrimary.setEnabled(true);
        tvBadge.setText(R.string.status_error);
        tvBadge.setTextColor(getColor(R.color.oui_warn));
        tvStatusTitle.setText(R.string.status_error);
        tvStatusSub.setText(msg != null ? msg : "Network error");
        btnPrimary.setText(R.string.btn_check);
        btnSecondary.setText(R.string.btn_open_github);
        btnSecondary.setVisibility(View.VISIBLE);
    }

    private void startDownload() {
        if (latestRelease == null) return;
        state = State.DOWNLOADING;
        cancelled.set(false);
        layoutProgress.setVisibility(View.VISIBLE);
        progressBar.setIndeterminate(false);
        progressBar.setProgress(0);
        tvStatusTitle.setText(R.string.status_downloading);
        tvStatusSub.setText(latestRelease.zipName);
        btnPrimary.setText(R.string.btn_cancel);
        btnSecondary.setVisibility(View.GONE);

        final UpdateChecker.ReleaseInfo target = latestRelease;
        pool.execute(() -> {
            try {
                File zip = UpdateChecker.downloadAndVerify(this, target, cancelled,
                        (partIdx, totalParts, done, total, phase) -> main.post(() -> {
                            if ("merge".equals(phase)) {
                                progressBar.setIndeterminate(true);
                                tvStatusTitle.setText(R.string.status_merging);
                                tvProgressDetail.setText(target.zipName);
                                tvProgressPct.setText("");
                            } else if ("verify".equals(phase)) {
                                progressBar.setIndeterminate(true);
                                tvStatusTitle.setText(R.string.status_verifying);
                                tvProgressDetail.setText(UpdateChecker.formatBytes(total));
                                tvProgressPct.setText("SHA-256");
                            } else {
                                progressBar.setIndeterminate(false);
                                int pct = total > 0 ? (int) Math.min(100L, (done * 100L) / total) : 0;
                                progressBar.setProgress(pct);
                                tvProgressDetail.setText(getString(R.string.part_label, partIdx, totalParts,
                                        UpdateChecker.formatBytes(done), UpdateChecker.formatBytes(total)));
                                tvProgressPct.setText(pct + "%");
                            }
                        }));
                prefs.edit()
                        .putString(KEY_READY_FILE, zip.getAbsolutePath())
                        .putString(KEY_READY_VER, target.tagName)
                        .apply();
                readyZip = zip;
                main.post(() -> showReadyState(target.tagName));
            } catch (InterruptedException e) {
                main.post(() -> {
                    Toast.makeText(this, R.string.download_cancelled, Toast.LENGTH_SHORT).show();
                    onCheckSuccess(target);
                });
            } catch (Exception e) {
                main.post(() -> {
                    String msg = "SHA256_MISMATCH".equals(e.getMessage())
                            ? getString(R.string.sha_mismatch) : e.getMessage();
                    layoutProgress.setVisibility(View.GONE);
                    onCheckError(msg);
                });
            }
        });
    }

    private void showReadyState(String version) {
        state = State.READY;
        layoutProgress.setVisibility(View.GONE);
        tvBadge.setText(R.string.badge_ready);
        tvBadge.setTextColor(getColor(R.color.oui_ok));
        tvStatusTitle.setText(R.string.status_ready);
        tvStatusSub.setText(getString(R.string.status_ready_sub, version));
        btnPrimary.setEnabled(true);
        btnPrimary.setText(R.string.btn_install_now);
        btnSecondary.setText(R.string.btn_delete_pkg);
        btnSecondary.setVisibility(View.VISIBLE);
    }

    private void confirmInstall() {
        if (readyZip == null || !readyZip.exists()) {
            state = State.IDLE;
            checkForUpdates();
            return;
        }
        String ver = prefs.getString(KEY_READY_VER, "");
        new AlertDialog.Builder(this)
                .setTitle(getString(R.string.dialog_install_title, ver))
                .setMessage(R.string.dialog_install_msg)
                .setPositiveButton(R.string.dialog_install_pos, (d, w) -> runInstall())
                .setNegativeButton(R.string.dialog_install_neg, null)
                .show();
    }

    private void runInstall() {
        pool.execute(() -> {
            boolean ok = UpdateChecker.scheduleRecoveryInstall(readyZip);
            if (!ok) {
                Intent ksuIntent = findKsuManagerIntent();
                main.post(() -> {
                    AlertDialog.Builder b = new AlertDialog.Builder(this)
                            .setTitle(R.string.dialog_noroot_title)
                            .setMessage(getString(R.string.dialog_noroot_msg, readyZip.getAbsolutePath()))
                            .setPositiveButton(android.R.string.ok, null);
                    if (ksuIntent != null) {
                        b.setNeutralButton(R.string.btn_open_ksu, (d, w) -> {
                            try {
                                startActivity(ksuIntent);
                            } catch (Exception ignored) {
                            }
                        });
                    }
                    b.show();
                });
            }
        });
    }

    private Intent findKsuManagerIntent() {
        String[] pkgs = {"kwlkkw.odbaum.pebxnq", "kqvdie.zeykvw.hpbcyd", "com.rifsxd.ksunext", "me.weishu.kernelsu"};
        PackageManager pm = getPackageManager();
        for (String pkg : pkgs) {
            Intent i = pm.getLaunchIntentForPackage(pkg);
            if (i != null) return i;
        }
        return null;
    }

    private void openUrl(String url) {
        try {
            startActivity(new Intent(Intent.ACTION_VIEW, Uri.parse(url)));
        } catch (Exception ignored) {
        }
    }

    public static void scheduleDailyCheck(Context ctx) {
        JobScheduler js = (JobScheduler) ctx.getSystemService(Context.JOB_SCHEDULER_SERVICE);
        if (js == null) return;
        ComponentName comp = new ComponentName(ctx, UpdateCheckJobService.class);
        JobInfo job = new JobInfo.Builder(JOB_ID, comp)
                .setPeriodic(24L * 60L * 60L * 1000L)
                .setRequiredNetworkType(JobInfo.NETWORK_TYPE_UNMETERED)
                .setPersisted(true)
                .build();
        js.schedule(job);
    }

    public static void cancelDailyCheck(Context ctx) {
        JobScheduler js = (JobScheduler) ctx.getSystemService(Context.JOB_SCHEDULER_SERVICE);
        if (js != null) js.cancel(JOB_ID);
    }

    @Override
    protected void onDestroy() {
        cancelled.set(true);
        pool.shutdownNow();
        super.onDestroy();
    }
}
