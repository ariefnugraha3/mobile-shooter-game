package com.oneboxx.notify;

import android.app.Activity;
import android.os.Build;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

public class OneBoxxNotifyPlugin extends GodotPlugin {
	private static final int PERMISSION_REQUEST_CODE = 9120;

	public OneBoxxNotifyPlugin(Godot godot) {
		super(godot);
	}

	@Override
	public String getPluginName() {
		return "OneBoxxNotify";
	}

	@Override
	public void onMainResume() {
		ReminderStore.dismissNotification(getContext());
	}

	@UsedByGodot
	public boolean hasPermission() {
		return ReminderStore.hasNotificationPermission(getContext());
	}

	@UsedByGodot
	public void requestPermission() {
		if (Build.VERSION.SDK_INT < 33) {
			return;
		}
		Activity activity = getActivity();
		if (activity == null || ReminderStore.hasNotificationPermission(activity)) {
			return;
		}
		runOnUiThread(() -> activity.requestPermissions(
				new String[] { "android.permission.POST_NOTIFICATIONS" },
				PERMISSION_REQUEST_CODE));
	}

	@UsedByGodot
	public void scheduleReminder(long delaySeconds, String title, String body) {
		ReminderStore.scheduleAlarm(getContext(), delaySeconds * 1000L, title, body);
	}

	@UsedByGodot
	public void cancelReminder() {
		ReminderStore.cancelAlarmAndNotification(getContext());
	}
}
