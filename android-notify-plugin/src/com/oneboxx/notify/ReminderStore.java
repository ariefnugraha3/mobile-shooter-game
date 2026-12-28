package com.oneboxx.notify;

import android.app.AlarmManager;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.os.Build;
import android.os.SystemClock;

public final class ReminderStore {
	private static final String PREFS = "oneboxx_reminder_prefs";
	private static final String KEY_PENDING = "pending";
	private static final String KEY_TRIGGER_WALL_MS = "trigger_wall_ms";
	private static final String KEY_TITLE = "title";
	private static final String KEY_BODY = "body";

	public static final String CHANNEL_ID = "oneboxx_play_reminder";
	public static final String EXTRA_TITLE = "title";
	public static final String EXTRA_BODY = "body";
	public static final int NOTIFICATION_ID = 1201;
	public static final int REQUEST_CODE = 1201;

	private ReminderStore() {}

	public static boolean hasNotificationPermission(Context ctx) {
		if (ctx == null) {
			return false;
		}
		if (Build.VERSION.SDK_INT < 33) {
			return true;
		}
		return ctx.checkSelfPermission("android.permission.POST_NOTIFICATIONS") == PackageManager.PERMISSION_GRANTED;
	}

	public static void scheduleAlarm(Context ctx, long delayMs, String title, String body) {
		if (ctx == null) {
			return;
		}
		long safeDelay = Math.max(delayMs, 5_000L);
		String safeTitle = (title != null && !title.isEmpty()) ? title : "ONEBOXX MANYGAMES";
		String safeBody = (body != null && !body.isEmpty()) ? body : "Ready for a quick pocket game?";
		long triggerAtWall = System.currentTimeMillis() + safeDelay;

		SharedPreferences prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
		prefs.edit()
				.putBoolean(KEY_PENDING, true)
				.putLong(KEY_TRIGGER_WALL_MS, triggerAtWall)
				.putString(KEY_TITLE, safeTitle)
				.putString(KEY_BODY, safeBody)
				.apply();

		AlarmManager am = (AlarmManager) ctx.getSystemService(Context.ALARM_SERVICE);
		if (am == null) {
			return;
		}
		PendingIntent pi = buildBroadcastIntent(ctx, safeTitle, safeBody);
		am.cancel(pi);
		long triggerAtElapsed = SystemClock.elapsedRealtime() + safeDelay;
		if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
			am.setAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME_WAKEUP, triggerAtElapsed, pi);
		} else {
			am.set(AlarmManager.ELAPSED_REALTIME_WAKEUP, triggerAtElapsed, pi);
		}
	}

	public static void cancelAlarmAndNotification(Context ctx) {
		if (ctx == null) {
			return;
		}
		clearPending(ctx);
		AlarmManager am = (AlarmManager) ctx.getSystemService(Context.ALARM_SERVICE);
		if (am != null) {
			PendingIntent pi = buildBroadcastIntent(ctx, "", "");
			am.cancel(pi);
		}
		dismissNotification(ctx);
	}

	public static void dismissNotification(Context ctx) {
		if (ctx == null) {
			return;
		}
		NotificationManager nm = (NotificationManager) ctx.getSystemService(Context.NOTIFICATION_SERVICE);
		if (nm != null) {
			nm.cancel(NOTIFICATION_ID);
		}
	}

	public static void clearPending(Context ctx) {
		if (ctx == null) {
			return;
		}
		SharedPreferences prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
		prefs.edit().clear().apply();
	}

	public static void rescheduleAfterBoot(Context ctx) {
		if (ctx == null) {
			return;
		}
		SharedPreferences prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
		if (!prefs.getBoolean(KEY_PENDING, false)) {
			return;
		}
		long triggerWall = prefs.getLong(KEY_TRIGGER_WALL_MS, 0L);
		String title = prefs.getString(KEY_TITLE, "ONEBOXX MANYGAMES");
		String body = prefs.getString(KEY_BODY, "Ready for a quick pocket game?");
		long remaining = Math.max(60_000L, triggerWall - System.currentTimeMillis());
		scheduleAlarm(ctx, remaining, title, body);
	}

	public static void showNotification(Context ctx, String title, String body) {
		if (ctx == null) {
			return;
		}
		SharedPreferences prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
		String finalTitle = (title != null && !title.isEmpty()) ? title : prefs.getString(KEY_TITLE, "ONEBOXX MANYGAMES");
		String finalBody = (body != null && !body.isEmpty()) ? body : prefs.getString(KEY_BODY, "Ready for a quick pocket game?");
		clearPending(ctx);

		if (!hasNotificationPermission(ctx)) {
			return;
		}
		NotificationManager nm = (NotificationManager) ctx.getSystemService(Context.NOTIFICATION_SERVICE);
		if (nm == null) {
			return;
		}
		if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
			NotificationChannel channel = new NotificationChannel(
					CHANNEL_ID,
					"Play Reminders",
					NotificationManager.IMPORTANCE_DEFAULT);
			channel.setDescription("Friendly 12-hour play reminder for ONEBOXX MANYGAMES");
			nm.createNotificationChannel(channel);
		}

		Intent launchIntent = ctx.getPackageManager().getLaunchIntentForPackage(ctx.getPackageName());
		if (launchIntent == null) {
			return;
		}
		launchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP | Intent.FLAG_ACTIVITY_SINGLE_TOP);
		int piFlags = PendingIntent.FLAG_UPDATE_CURRENT;
		if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
			piFlags |= PendingIntent.FLAG_IMMUTABLE;
		}
		PendingIntent contentIntent = PendingIntent.getActivity(ctx, REQUEST_CODE, launchIntent, piFlags);

		int iconRes = ctx.getResources().getIdentifier("ic_oneboxx_notify", "drawable", ctx.getPackageName());
		if (iconRes == 0) {
			iconRes = ctx.getApplicationInfo().icon;
		}

		Notification.Builder builder = (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
				? new Notification.Builder(ctx, CHANNEL_ID)
				: new Notification.Builder(ctx);
		builder.setSmallIcon(iconRes)
				.setContentTitle(finalTitle)
				.setContentText(finalBody)
				.setStyle(new Notification.BigTextStyle().bigText(finalBody))
				.setAutoCancel(true)
				.setContentIntent(contentIntent)
				.setCategory(Notification.CATEGORY_REMINDER);

		nm.notify(NOTIFICATION_ID, builder.build());
	}

	private static PendingIntent buildBroadcastIntent(Context ctx, String title, String body) {
		Intent intent = new Intent(ctx, ReminderReceiver.class);
		intent.setPackage(ctx.getPackageName());
		intent.putExtra(EXTRA_TITLE, title);
		intent.putExtra(EXTRA_BODY, body);
		int flags = PendingIntent.FLAG_UPDATE_CURRENT;
		if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
			flags |= PendingIntent.FLAG_IMMUTABLE;
		}
		return PendingIntent.getBroadcast(ctx, REQUEST_CODE, intent, flags);
	}
}
