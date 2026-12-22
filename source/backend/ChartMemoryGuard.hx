package backend;

class ChartMemoryGuard
{
	static inline final RESERVE_BYTES:Float = 134217728.0;
	public static inline final MESSAGE:String = 'Chart memory guard: process or system memory is approaching its safety limit.';
	static var lastAndroidSample:Float = -1;
	static var cachedAndroidNearLimit:Bool = false;

	public static function limitBytes():Float
	{
		var gigabytes:Float = ClientPrefs.data.chartMemoryLimitGB;
		if (!Math.isFinite(gigabytes) || gigabytes < 0.5) gigabytes = 0.5;
		return gigabytes * 1073741824.0;
	}

	public static function isNearLimit():Bool
	{
		#if (windows && cpp)
		if (!ClientPrefs.data.chartMemoryGuard) return false;
		var bytes = slushithings.windows.WindowsCPP.getProcessPrivateMemory();
		var availableMB = slushithings.windows.WindowsCPP.getAvailableSystemRAM();
		return bytes >= Math.max(0, limitBytes() - RESERVE_BYTES) || (availableMB > 0 && availableMB < 512);
		#elseif android
		if (!ClientPrefs.data.chartMemoryGuard) return false;
		var now:Float = haxe.Timer.stamp();
		if (lastAndroidSample >= 0 && now - lastAndroidSample < 0.5)
			return cachedAndroidNearLimit;
		lastAndroidSample = now;
		var processBytes:Float = MemoryUtil.getTaskMemory();
		var configuredLimit:Float = limitBytes();
		var profileLimit:Float = MemoryProfile.getChartProcessLimitMB() * 1024 * 1024;
		var effectiveLimit:Float = Math.min(profileLimit, configuredLimit - RESERVE_BYTES);
		cachedAndroidNearLimit = processBytes > 0 && processBytes >= Math.max(0, effectiveLimit);
		return cachedAndroidNearLimit;
		#else
		return false;
		#end
	}
}
