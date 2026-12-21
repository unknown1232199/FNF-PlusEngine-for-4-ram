package backend;

class MemoryProfile
{
	static var cachedSystemRAMMB:Float = -1;

	public static function getSystemRAMMB():Float
	{
		if (cachedSystemRAMMB >= 0)
			return cachedSystemRAMMB;

		var detected:Float = MemoryUtil.getSystemRAM();
		cachedSystemRAMMB = detected > 0 && detected < 1000000 ? detected : 4096;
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

	public static function getLoadingThreadLimit():Int
	{
		return switch (getTier())
		{
			case 0: 1;
			case 1, 2: 2;
			default: 3;
		};
	}

	public static function getAnalyzerBudgetBytes():Int
	{
		return switch (getTier())
		{
			case 0: 24 * 1024 * 1024;
			case 1: 40 * 1024 * 1024;
			case 2: 64 * 1024 * 1024;
			default: 96 * 1024 * 1024;
		};
	}

	public static function getMinAllocationGrowthBytes():Float
	{
		return switch (getTier())
		{
			case 0: 4 * 1024 * 1024;
			case 1: 6 * 1024 * 1024;
			case 2: 8 * 1024 * 1024;
			default: 16 * 1024 * 1024;
		};
	}

	public static function getMinReleasedAssets():Int
	{
		return switch (getTier())
		{
			case 0: 2;
			case 1: 3;
			case 2: 4;
			default: 8;
		};
	}

	public static function getMinUsefulReclaimBytes():Float
	{
		return switch (getTier())
		{
			case 0: 1024 * 1024;
			case 1: 1536 * 1024;
			case 2: 2 * 1024 * 1024;
			default: 4 * 1024 * 1024;
		};
	}

	public static function getCollectionCooldown():Float
		return getTier() <= 1 ? 5.0 : 3.0;

	public static function getCleanupThresholdMB():Float
	{
		return switch (getTier())
		{
			case 0: 300;
			case 1: 400;
			case 2: 520;
			default: 720;
		};
	}
}
