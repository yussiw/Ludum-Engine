package com.yussiw.ludumengine;

import android.app.Activity;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.os.Build;
import android.os.Environment;
import android.provider.Settings;
import org.libsdl.app.SDLActivity;

/** Permissao pra ler/escrever em /storage/emulated/0/.ludumDare47/mods (chamada via JNI pelo Paths.hx). */
public class StoragePermission
{
	private static Activity activity()
	{
		return (Activity) SDLActivity.getContext();
	}

	public static boolean hasAccess()
	{
		if (Build.VERSION.SDK_INT >= 30)
			return Environment.isExternalStorageManager();
		return activity().checkSelfPermission("android.permission.WRITE_EXTERNAL_STORAGE") == PackageManager.PERMISSION_GRANTED;
	}

	public static void request()
	{
		final Activity a = activity();
		if (hasAccess())
			return;

		a.runOnUiThread(new Runnable()
		{
			public void run()
			{
				try
				{
					if (Build.VERSION.SDK_INT >= 30)
					{
						Intent i = new Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION, Uri.parse("package:" + a.getPackageName()));
						a.startActivity(i);
					}
					else
					{
						a.requestPermissions(new String[] {
							"android.permission.READ_EXTERNAL_STORAGE",
							"android.permission.WRITE_EXTERNAL_STORAGE"
						}, 1);
					}
				}
				catch (Exception e)
				{
					try
					{
						a.startActivity(new Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION));
					}
					catch (Exception ignored) {}
				}
			}
		});
	}
}
