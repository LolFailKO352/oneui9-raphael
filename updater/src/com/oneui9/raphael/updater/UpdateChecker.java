package com.oneui9.raphael.updater;

import android.content.Context;
import android.content.pm.PackageInfo;

import org.json.JSONArray;
import org.json.JSONObject;

import java.io.BufferedInputStream;
import java.io.BufferedReader;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.lang.reflect.Method;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.List;
import java.util.Locale;
import java.util.concurrent.atomic.AtomicBoolean;

public class UpdateChecker {
    public static final String DEFAULT_REPO = "LolFailKO352/oneui9-raphael";
    public static final String DEFAULT_BUILD_DATE = "2026.12.27.2";
    private static final String USER_AGENT = "OneUI9-Raphael-Updater/2026.12.27.2";

    public static class AssetPart {
        public final String name;
        public final String url;
        public final long size;

        public AssetPart(String name, String url, long size) {
            this.name = name;
            this.url = url;
            this.size = size;
        }
    }

    public static class ReleaseInfo {
        public final String tagName;
        public final String title;
        public final String body;
        public final String htmlUrl;
        public final String zipName;
        public final String expectedSha256;
        public final long totalBytes;
        public final List<AssetPart> parts;

        public ReleaseInfo(String tagName, String title, String body, String htmlUrl,
                           String zipName, String expectedSha256, long totalBytes,
                           List<AssetPart> parts) {
            this.tagName = tagName;
            this.title = title;
            this.body = body;
            this.htmlUrl = htmlUrl;
            this.zipName = zipName;
            this.expectedSha256 = expectedSha256;
            this.totalBytes = totalBytes;
            this.parts = parts;
        }
    }

    public interface DownloadCallback {
        void onProgress(int partIndex, int totalParts, long downloadedBytes, long totalBytes, String phase);
    }

    public static String getSysProp(String key, String fallback) {
        try {
            Class<?> sp = Class.forName("android.os.SystemProperties");
            Method get = sp.getMethod("get", String.class, String.class);
            String val = (String) get.invoke(null, key, fallback);
            if (val != null && !val.trim().isEmpty()) {
                return val.trim();
            }
        } catch (Exception ignored) {
        }
        return fallback;
    }

    public static String getRepo(Context ctx) {
        return getSysProp("ro.oneui9.ota.repo", DEFAULT_REPO);
    }

    public static String getCurrentVersion(Context ctx) {
        String prop = getSysProp("ro.oneui9.build.date", "");
        if (!prop.isEmpty()) {
            return prop;
        }
        try {
            PackageInfo pi = ctx.getPackageManager().getPackageInfo(ctx.getPackageName(), 0);
            if (pi.versionName != null && !pi.versionName.isEmpty()) {
                return pi.versionName;
            }
        } catch (Exception ignored) {
        }
        return DEFAULT_BUILD_DATE;
    }

    public static String normalizeVersion(String raw) {
        if (raw == null) return "";
        String s = raw.trim();
        if (s.startsWith("v") || s.startsWith("V")) {
            s = s.substring(1);
        }
        return s.trim();
    }

    public static boolean isNewerVersion(String remote, String local) {
        String r = normalizeVersion(remote);
        String l = normalizeVersion(local);
        if (r.isEmpty()) return false;
        String[] rp = r.split("[._-]");
        String[] lp = l.split("[._-]");
        int len = Math.max(rp.length, lp.length);
        for (int i = 0; i < len; i++) {
            String rs = i < rp.length ? rp[i] : "0";
            String ls = i < lp.length ? lp[i] : "0";
            try {
                int ri = Integer.parseInt(rs);
                int li = Integer.parseInt(ls);
                if (ri != li) return ri > li;
            } catch (NumberFormatException e) {
                int cmp = rs.compareToIgnoreCase(ls);
                if (cmp != 0) return cmp > 0;
            }
        }
        return false;
    }

    private static HttpURLConnection openGet(String urlStr, String accept) throws Exception {
        String current = urlStr;
        for (int hop = 0; hop < 6; hop++) {
            URL url = new URL(current);
            if (!"https".equalsIgnoreCase(url.getProtocol())) {
                throw new SecurityException("Only HTTPS URLs are allowed");
            }
            HttpURLConnection conn = (HttpURLConnection) url.openConnection();
            conn.setInstanceFollowRedirects(false);
            conn.setConnectTimeout(15000);
            conn.setReadTimeout(30000);
            conn.setRequestMethod("GET");
            conn.setRequestProperty("User-Agent", USER_AGENT);
            if (accept != null) {
                conn.setRequestProperty("Accept", accept);
            }
            int code = conn.getResponseCode();
            if (code == 301 || code == 302 || code == 303 || code == 307 || code == 308) {
                String loc = conn.getHeaderField("Location");
                conn.disconnect();
                if (loc == null || loc.isEmpty()) {
                    throw new Exception("Redirect without Location header");
                }
                current = new URL(url, loc).toString();
                continue;
            }
            if (code < 200 || code >= 300) {
                String msg = "HTTP " + code;
                conn.disconnect();
                throw new Exception(msg);
            }
            return conn;
        }
        throw new Exception("Too many redirects");
    }

    private static String fetchString(String urlStr, String accept) throws Exception {
        HttpURLConnection conn = openGet(urlStr, accept);
        try (InputStream is = conn.getInputStream();
             BufferedReader br = new BufferedReader(new InputStreamReader(is, StandardCharsets.UTF_8))) {
            StringBuilder sb = new StringBuilder();
            String line;
            while ((line = br.readLine()) != null) {
                sb.append(line).append('\n');
            }
            return sb.toString();
        } finally {
            conn.disconnect();
        }
    }

    public static ReleaseInfo fetchLatestRelease(String repo) throws Exception {
        String apiUrl = "https://api.github.com/repos/" + repo + "/releases/latest";
        String raw = fetchString(apiUrl, "application/vnd.github+json");
        JSONObject obj = new JSONObject(raw);

        String tagName = obj.optString("tag_name", "");
        String title = obj.optString("name", tagName);
        String body = obj.optString("body", "");
        String htmlUrl = obj.optString("html_url", "https://github.com/" + repo + "/releases/latest");
        JSONArray assets = obj.optJSONArray("assets");

        String updateJsonUrl = null;
        String shaSumsUrl = null;
        List<AssetPart> singleZips = new ArrayList<>();
        List<AssetPart> splitParts = new ArrayList<>();

        if (assets != null) {
            for (int i = 0; i < assets.length(); i++) {
                JSONObject a = assets.getJSONObject(i);
                String name = a.optString("name", "");
                String dl = a.optString("browser_download_url", "");
                long size = a.optLong("size", 0L);
                String lower = name.toLowerCase(Locale.ROOT);
                if (lower.equals("update.json")) {
                    updateJsonUrl = dl;
                } else if (lower.equals("sha256sums.txt")) {
                    shaSumsUrl = dl;
                } else if (lower.matches(".*\\.zip\\.[0-9]{3}$")) {
                    splitParts.add(new AssetPart(name, dl, size));
                } else if (lower.endsWith(".zip")) {
                    singleZips.add(new AssetPart(name, dl, size));
                }
            }
        }

        Collections.sort(splitParts, Comparator.comparing(p -> p.name));

        String zipName = "";
        String expectedSha = "";
        long totalBytes = 0L;
        List<AssetPart> chosenParts = new ArrayList<>();

        if (updateJsonUrl != null) {
            try {
                JSONObject meta = new JSONObject(fetchString(updateJsonUrl, "application/json"));
                String metaVer = meta.optString("version", "");
                if (!metaVer.isEmpty()) tagName = metaVer;
                zipName = meta.optString("zipName", "");
                expectedSha = meta.optString("sha256", "").trim().toLowerCase(Locale.ROOT);
                totalBytes = meta.optLong("totalBytes", 0L);
                String metaNotes = meta.optString("notes", "");
                if (body.trim().isEmpty() && !metaNotes.isEmpty()) {
                    body = metaNotes;
                }
                JSONArray mParts = meta.optJSONArray("parts");
                if (mParts != null && mParts.length() > 0) {
                    for (int i = 0; i < mParts.length(); i++) {
                        String wantName = mParts.getString(i);
                        AssetPart found = findAssetByName(assets, wantName);
                        if (found != null) {
                            chosenParts.add(found);
                        }
                    }
                }
            } catch (Exception ignored) {
            }
        }

        if (chosenParts.isEmpty()) {
            if (!splitParts.isEmpty()) {
                chosenParts.addAll(splitParts);
                String first = splitParts.get(0).name;
                zipName = first.substring(0, first.lastIndexOf('.'));
            } else if (!singleZips.isEmpty()) {
                chosenParts.add(singleZips.get(0));
                zipName = singleZips.get(0).name;
            }
        }

        if (totalBytes <= 0L) {
            for (AssetPart p : chosenParts) {
                totalBytes += p.size;
            }
        }

        if (expectedSha.isEmpty() && shaSumsUrl != null && !zipName.isEmpty()) {
            try {
                String sums = fetchString(shaSumsUrl, "text/plain");
                for (String line : sums.split("\n")) {
                    String trimmed = line.trim();
                    if (trimmed.isEmpty()) continue;
                    String[] toks = trimmed.split("\\s+");
                    if (toks.length >= 2) {
                        String fname = toks[1].replaceFirst("^\\*", "");
                        if (fname.equals(zipName)) {
                            expectedSha = toks[0].toLowerCase(Locale.ROOT);
                            break;
                        }
                    }
                }
            } catch (Exception ignored) {
            }
        }

        return new ReleaseInfo(tagName, title, body, htmlUrl, zipName, expectedSha, totalBytes, chosenParts);
    }

    private static AssetPart findAssetByName(JSONArray assets, String target) {
        if (assets == null) return null;
        for (int i = 0; i < assets.length(); i++) {
            JSONObject a = assets.optJSONObject(i);
            if (a == null) continue;
            if (target.equals(a.optString("name", ""))) {
                return new AssetPart(target, a.optString("browser_download_url", ""), a.optLong("size", 0L));
            }
        }
        return null;
    }

    public static File downloadAndVerify(Context ctx, ReleaseInfo info, AtomicBoolean cancelled,
                                         DownloadCallback cb) throws Exception {
        if (info.parts == null || info.parts.isEmpty() || info.zipName.isEmpty()) {
            throw new Exception("No flashable ZIP asset in release");
        }
        File dir = ctx.getExternalFilesDir(null);
        if (dir == null) {
            throw new Exception("External app storage unavailable");
        }
        if (!dir.exists() && !dir.mkdirs()) {
            throw new Exception("Cannot create download directory");
        }

        File finalFile = new File(dir, info.zipName);
        if (info.parts.size() == 1) {
            File tmp = new File(dir, info.zipName + ".part");
            downloadSingleFile(info.parts.get(0).url, tmp, 0, 1, 0L, info.totalBytes, cancelled, cb);
            if (!tmp.renameTo(finalFile)) {
                throw new Exception("Failed to finalize downloaded ZIP");
            }
        } else {
            List<File> downloaded = new ArrayList<>();
            long completedBefore = 0L;
            for (int i = 0; i < info.parts.size(); i++) {
                if (cancelled.get()) {
                    cleanupFiles(downloaded);
                    throw new InterruptedException("Cancelled");
                }
                AssetPart part = info.parts.get(i);
                File pf = new File(dir, part.name + ".part");
                downloadSingleFile(part.url, pf, i + 1, info.parts.size(), completedBefore,
                        info.totalBytes, cancelled, cb);
                downloaded.add(pf);
                completedBefore += pf.length();
            }

            cb.onProgress(info.parts.size(), info.parts.size(), info.totalBytes, info.totalBytes, "merge");
            File tmpFinal = new File(dir, info.zipName + ".merging");
            byte[] buf = new byte[256 * 1024];
            try (FileOutputStream fos = new FileOutputStream(tmpFinal)) {
                for (File pf : downloaded) {
                    try (BufferedInputStream bis = new BufferedInputStream(new FileInputStream(pf))) {
                        int n;
                        while ((n = bis.read(buf)) != -1) {
                            if (cancelled.get()) {
                                tmpFinal.delete();
                                cleanupFiles(downloaded);
                                throw new InterruptedException("Cancelled");
                            }
                            fos.write(buf, 0, n);
                        }
                    }
                }
                fos.getFD().sync();
            }
            cleanupFiles(downloaded);
            if (finalFile.exists()) finalFile.delete();
            if (!tmpFinal.renameTo(finalFile)) {
                throw new Exception("Failed to rename merged ZIP");
            }
        }

        if (info.expectedSha256 != null && !info.expectedSha256.isEmpty()) {
            cb.onProgress(info.parts.size(), info.parts.size(), finalFile.length(), finalFile.length(), "verify");
            String actual = computeSha256(finalFile, cancelled);
            if (!actual.equalsIgnoreCase(info.expectedSha256)) {
                finalFile.delete();
                throw new Exception("SHA256_MISMATCH");
            }
        }

        return finalFile;
    }

    private static void downloadSingleFile(String url, File dest, int partIdx, int totalParts,
                                           long baseBytes, long totalBytes, AtomicBoolean cancelled,
                                           DownloadCallback cb) throws Exception {
        HttpURLConnection conn = openGet(url, "application/octet-stream");
        long written = 0L;
        long lastNotify = 0L;
        byte[] buf = new byte[128 * 1024];
        try (InputStream is = conn.getInputStream();
             FileOutputStream fos = new FileOutputStream(dest)) {
            int n;
            while ((n = is.read(buf)) != -1) {
                if (cancelled.get()) {
                    throw new InterruptedException("Cancelled");
                }
                fos.write(buf, 0, n);
                written += n;
                long now = System.currentTimeMillis();
                if (now - lastNotify > 200) {
                    cb.onProgress(Math.max(1, partIdx), totalParts, baseBytes + written, totalBytes, "download");
                    lastNotify = now;
                }
            }
            fos.getFD().sync();
            cb.onProgress(Math.max(1, partIdx), totalParts, baseBytes + written, totalBytes, "download");
        } catch (Exception e) {
            dest.delete();
            throw e;
        } finally {
            conn.disconnect();
        }
    }

    private static void cleanupFiles(List<File> files) {
        for (File f : files) {
            if (f != null && f.exists()) f.delete();
        }
    }

    public static String computeSha256(File file, AtomicBoolean cancelled) throws Exception {
        MessageDigest md = MessageDigest.getInstance("SHA-256");
        byte[] buf = new byte[256 * 1024];
        try (BufferedInputStream bis = new BufferedInputStream(new FileInputStream(file))) {
            int n;
            while ((n = bis.read(buf)) != -1) {
                if (cancelled.get()) throw new InterruptedException("Cancelled");
                md.update(buf, 0, n);
            }
        }
        byte[] digest = md.digest();
        StringBuilder sb = new StringBuilder();
        for (byte b : digest) {
            sb.append(String.format(Locale.ROOT, "%02x", b));
        }
        return sb.toString();
    }

    public static String formatBytes(long bytes) {
        if (bytes < 1024L) return bytes + " B";
        double kb = bytes / 1024.0;
        if (kb < 1024.0) return String.format(Locale.ROOT, "%.1f KB", kb);
        double mb = kb / 1024.0;
        if (mb < 1024.0) return String.format(Locale.ROOT, "%.1f MB", mb);
        return String.format(Locale.ROOT, "%.2f GB", mb / 1024.0);
    }

    public static boolean hasRoot() {
        Process p = null;
        try {
            p = Runtime.getRuntime().exec(new String[]{"su", "-c", "id"});
            BufferedReader br = new BufferedReader(new InputStreamReader(p.getInputStream()));
            String line = br.readLine();
            int rc = p.waitFor();
            return rc == 0 && line != null && line.contains("uid=0");
        } catch (Exception e) {
            return false;
        } finally {
            if (p != null) p.destroy();
        }
    }

    public static boolean scheduleRecoveryInstall(File zipFile) {
        String path = zipFile.getAbsolutePath();
        // Convert /storage/emulated/0/... to /data/media/0/... for OrangeFox recovery
        String recPath = path.replaceFirst("^/storage/emulated/0/", "/data/media/0/");
        String safePath = recPath.replace("'", "'\"'\"'");
        String cmd = "mkdir -p /cache/recovery && " +
                "printf 'install %s\\nwipe cache\\nreboot\\n' '" + safePath + "' > /cache/recovery/openrecoveryscript && " +
                "chmod 0644 /cache/recovery/openrecoveryscript && sync && " +
                "test -s /cache/recovery/openrecoveryscript && reboot recovery";
        Process p = null;
        try {
            p = Runtime.getRuntime().exec(new String[]{"su", "-c", cmd});
            int rc = p.waitFor();
            return rc == 0;
        } catch (Exception e) {
            return false;
        } finally {
            if (p != null) p.destroy();
        }
    }
}
