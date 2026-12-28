package com.oneboxx.notify;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public class ReminderReceiver extends BroadcastReceiver {
	@Override
	public void onReceive(Context context, Intent intent) {
		String title = intent != null ? intent.getStringExtra(ReminderStore.EXTRA_TITLE) : null;
		String body = intent != null ? intent.getStringExtra(ReminderStore.EXTRA_BODY) : null;
		ReminderStore.showNotification(context, title, body);
	}
}
