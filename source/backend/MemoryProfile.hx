package backend;

class MemoryProfile
{
	static var cachedSystemRAMMB:Float = -1;

	public static function getSystemRAMMB():Float
	{
		if (cachedSystemRAMMB >= 0)
			return cachedSystemRAMMB;
		var detected:Float = MemoryUtil.getSystemRAM();
		#if android
		cachedSystemRAMMB = detected > 0 && detected < 1000000 ? detected : 3072;
		#else
		cachedSystemRAMMB = detected > 0 && detected < 1000000 ? detected : 4096;
		#end
		return cachedSystemRAMMB;
	}

	/** 0: up to 2 GB, 1: up to 3 GB, 2: up to 4 GB, 3: above 4 GB. */
	public static function getTier():Int
	{
		var ram:Float = getSystemRAMMB();
		if (ram <= 2048) return 0;
		if (ram <= 3072) return 1;
		if (ram <= 4096) return 2;
		return 3;
	}

	/** Avoid simultaneous bitmap-decoding peaks on low-memory Android devices. */
	public static function getLoadingThreadLimit():Int
	{
		return switch (getTier())
		{
			case 0, 1, 2: 1;
			default: 3;
		};
	}

	/** Keep only the active chart plan on devices with 4 GB RAM or less. */
	public static function getCachedChartPlanLimit():Int
	{
		return getTier() <= 2 ? 1 : 2;
	}

	/** Pending serialized charts retain their source object until the save is flushed. */
	public static function getPendingChartSaveLimit():Int
	{
		return getTier() <= 2 ? 1 : 2;
	}

	public static function getAnalyzerBudgetBytes():Int
	{
		return switch (getTier())
		{
			case 0: 16 * 1024 * 1024;
			case 1: 24 * 1024 * 1024;
			case 2: 32 * 1024 * 1024;
			default: 64 * 1024 * 1024;
		};
	}

	public static function getMinAllocationGrowthBytes():Float
	{
		return switch (getTier())
		{
			case 0: 3 * 1024 * 1024;
			case 1: 4 * 1024 * 1024;
			case 2: 6 * 1024 * 1024;
			default: 12 * 1024 * 1024;
		};
	}

	public static function getMinReleasedAssets():Int
	{
		return switch (getTier())
		{
			case 0, 1: 2;
			case 2: 3;
			default: 6;
		};
	}

	public static function getMinUsefulReclaimBytes():Float
	{
		return switch (getTier())
		{
			case 0, 1: 1024 * 1024;
			case 2: 1536 * 1024;
			default: 3 * 1024 * 1024;
		};
	}

	public static function getCollectionCooldown():Float
		return getTier() <= 2 ? 4.0 : 3.0;

	public static function getCleanupThresholdMB():Float
	{
		return switch (getTier())
		{
			case 0: 280;
			case 1: 360;
			case 2: 480;
			default: 720;
		};
	}

	public static function getChartProcessLimitMB():Float
	{
		return switch (getTier())
		{
			case 0: 512;
			case 1: 768;
			case 2: 1024;
			default: 1280;
		};
	}
}
