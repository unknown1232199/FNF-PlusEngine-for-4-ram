package backend;

#if sys
import haxe.crypto.Md5;
import haxe.io.Bytes;
import haxe.io.Path;
import sys.FileSystem;
import sys.io.File;
#end

/**
 * Stores derived mod resources in Android's private cache directory.
 * Original mod files are never changed by this class.
 */
class ModCache
{
	#if sys
	private static var rootPath:String = null;

	public static function getRootDirectory():String
	{
		if (rootPath != null)
			return rootPath;

		#if android
		try
		{
			var getPath = lime.system.JNI.createStaticMethod(
				'com/leninasto/fnfplusoptgine/EngineAndroidBridge',
				'getModCacheDirectoryPath',
				'()Ljava/lang/String;'
			);
			rootPath = getPath();
		}
		catch (e:Dynamic)
		{
			trace('Mod cache directory lookup failed: ${Std.string(e)}');
		}
		#else
		rootPath = Path.join([lime.system.System.applicationStorageDirectory, 'cache', 'plus_engine', 'mods']);
		#end

		if (rootPath == null || rootPath.length == 0)
			return null;

		rootPath = Path.normalize(rootPath);
		return rootPath;
	}

	public static function getCachedPath(modId:String, sourcePath:String, processorVersion:String):Null<String>
	{
		final entry = resolveEntry(modId, sourcePath, processorVersion);
		if (entry == null || !FileSystem.exists(entry.path) || !FileSystem.exists(entry.metaPath))
			return null;

		try
		{
			if (File.getContent(entry.metaPath) == entry.fingerprint)
				return entry.path;
			removeEntry(entry.path, entry.metaPath);
		}
		catch (e:Dynamic)
		{
			removeEntry(entry.path, entry.metaPath);
		}
		return null;
	}

	public static function storeProcessed(modId:String, sourcePath:String, processorVersion:String, bytes:Bytes):Null<String>
	{
		if (bytes == null)
			return null;

		final entry = resolveEntry(modId, sourcePath, processorVersion);
		if (entry == null)
			return null;

		try
		{
			ensureDirectory(entry.directory);
			final temporaryPath = entry.path + '.tmp';
			File.saveBytes(temporaryPath, bytes);
			FileSystem.rename(temporaryPath, entry.path);
			File.saveContent(entry.metaPath, entry.fingerprint);
			return entry.path;
		}
		catch (e:Dynamic)
		{
			trace('Mod cache write failed: ${Std.string(e)}');
			removeEntry(entry.path + '.tmp', entry.metaPath);
			return null;
		}
	}

	public static function invalidateMod(modId:String):Bool
	{
		if (!isSafeModId(modId))
			return false;
		final root = getRootDirectory();
		if (root == null)
			return false;
		return deleteDirectory(Path.join([root, modId]));
	}

	private static function resolveEntry(modId:String, sourcePath:String, processorVersion:String):Null<Dynamic>
	{
		if (!isSafeModId(modId) || sourcePath == null || processorVersion == null || processorVersion.length == 0)
			return null;
		if (!FileSystem.exists(sourcePath))
			return null;

		final root = getRootDirectory();
		if (root == null)
			return null;

		try
		{
			final stat = FileSystem.stat(sourcePath);
			final fingerprint = Md5.encode(sourcePath + '|' + stat.size + '|' + stat.mtime.getTime() + '|' + processorVersion);
			final directory = Path.join([root, modId]);
			final path = Path.join([directory, fingerprint + '.bin']);
			return {
				directory: directory,
				path: path,
				metaPath: path + '.meta',
				fingerprint: fingerprint
			};
		}
		catch (e:Dynamic)
		{
			trace('Mod cache source check failed: ${Std.string(e)}');
			return null;
		}
	}

	private static function isSafeModId(modId:String):Bool
	{
		return modId != null && modId.length > 0 && modId.length <= 96
			&& ~/^[A-Za-z0-9_-]+$/.match(modId);
	}

	private static function ensureDirectory(path:String):Void
	{
		if (FileSystem.exists(path))
			return;
		final parent = Path.directory(path);
		if (parent != null && parent != path && !FileSystem.exists(parent))
			ensureDirectory(parent);
		FileSystem.createDirectory(path);
	}

	private static function removeEntry(path:String, metaPath:String):Void
	{
		try if (FileSystem.exists(path) && !FileSystem.isDirectory(path)) FileSystem.deleteFile(path) catch (_:Dynamic) {}
		try if (FileSystem.exists(metaPath) && !FileSystem.isDirectory(metaPath)) FileSystem.deleteFile(metaPath) catch (_:Dynamic) {}
	}

	private static function deleteDirectory(path:String):Bool
	{
		if (!FileSystem.exists(path))
			return true;
		try
		{
			if (!FileSystem.isDirectory(path))
				return FileSystem.deleteFile(path);
			for (name in FileSystem.readDirectory(path))
				if (!deleteDirectory(Path.join([path, name])))
					return false;
			FileSystem.deleteDirectory(path);
			return true;
		}
		catch (e:Dynamic)
		{
			trace('Mod cache cleanup failed: ${Std.string(e)}');
			return false;
		}
	}
	#end
}
