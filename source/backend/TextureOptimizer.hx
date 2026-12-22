package backend;

import flixel.FlxG;
import openfl.display.BitmapData;

/**
 * Optimizes textures for low-end devices
 * DOES NOT resize textures to avoid breaking Sparrow XML coordinates
 * Instead, uses GPU memory optimization and disposal strategies
 */
class TextureOptimizer
{
	/**
	 * Optimize a BitmapData based on device tier
	 * Does NOT resize - that breaks Sparrow animations!
	 * Instead applies other optimizations like early GPU upload
	 */
	public static function optimize(bitmap:BitmapData, ?forceTier:Int = -1):BitmapData
	{
		#if !android
		return bitmap;
		#end

		if (bitmap == null || bitmap.image == null || FlxG.stage == null || FlxG.stage.context3D == null)
			return bitmap;

		var tier:Int = forceTier == -1 ? MemoryProfile.getTier() : forceTier;
		if (tier > 2 || !ClientPrefs.data.cacheOnGPU)
			return bitmap;

		try
		{
			bitmap.lock();
			bitmap.image.premultiplied = true;

			// Drop CPU pixels only after the GPU texture has been created successfully.
			var texture = bitmap.getTexture(FlxG.stage.context3D);
			if (texture != null && bitmap.image != null)
				bitmap.disposeImage();
		}
		catch (e:Dynamic)
		{
			trace('[TextureOptimizer] GPU upload failed; keeping CPU bitmap: $e');
		}

		return bitmap;
	}

	/**
	 * Get recommended antialiasing setting based on tier
	 */
	public static inline function shouldUseAntialiasing():Bool
	{
		return true;
	}

	/**
	 * Get recommended max sprite count based on tier
	 */
	public static function getMaxSpriteCount():Int
	{
		return 500;
	}

	/**
	 * Check if we should skip a sprite due to performance
	 */
	public static function shouldSkipSprite(currentCount:Int):Bool
	{
		return currentCount >= getMaxSpriteCount();
	}
}

