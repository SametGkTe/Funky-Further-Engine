package backend.update;
import haxe.Json;
import backend.modpack.ModpackTier;
import backend.modpack.ModpackPaths;
import backend.modpack.ModpackCatalogTypes;
import backend.modpack.ModDeltaInstaller;
import backend.update.SafeHttp;
import haxe.Json;
import sys.FileSystem;
import sys.io.File;

typedef ModpackListData = {
    @:optional var lastUpdated:String;
    var modpacks:Array<RemoteModpackInfo>;
}

typedef ModpackUpdateInfo = {
    var remote:RemoteModpackInfo;
    var installedVersion:String;
    var newVersion:String;
}

typedef CheckResult = {
    var allModpacks:Array<RemoteModpackInfo>;
    var availableUpdates:Array<ModpackUpdateInfo>;
    var hasUpdates:Bool;
}

typedef RemoteModpackInfo = {
	var id:String;
	var displayName:String;
	var version:String;

	@:optional var versionLabel:String;
	@:optional var author:String;
	@:optional var description:String;
	@:optional var category:String;

	@:optional var downloadMode:String;
	@:optional var directDownloadUrl:String;
	@:optional var externalPageUrl:String;

	@:optional var fileSize:String;
	@:optional var fileSizeBytes:Float;
	@:optional var modCount:Int;

	@:optional var tier:String;
	@:optional var tierLabel:String;

	@:optional var thumbnail:String;
	@:optional var includes:Array<String>;
	@:optional var updatedAt:String;
	@:optional var downloads:Int;
	@:optional var mediafireUrl:String;
	@:optional var githubUrl:String;

	/** Mod-bazlı (delta) güncelleme: içerik reposundaki modpack.json adresi. */
	@:optional var contentCatalogUrl:String;
}

class UpdateChecker {
    public var onError:Null<String->Void> = null;
    public var isChecking:Bool = false;
    public var lastResult:Null<CheckResult> = null;
    public var cachedModpacks:Null<Array<RemoteModpackInfo>> = null;
    public var lastError:String = "";
    public var lastFetchOk:Bool = false;
    var pendingFetchCallbacks:Array<CheckResult->Void> = [];

    public var hasPendingModpackUpdates:Bool = false;

    /** Mağaza güncellemeleri yapılınca rozetin bir daha çıkmaması için temizlenir. */
    public function clearModpackUpdates():Void
    {
        hasPendingModpackUpdates = false;
    }

    // ── Delta-aware tam kontrol (pack sürümü + içerideki mod sürümleri) ──
    // Ana Menü'deki ünlem için: pack güncellenmese bile içindeki tek mod değiştiyse rozet çıkar.
    public function checkAllUpdatesIncludingDelta(?callback:Bool->Void):Void
    {
        fetchModpackList(function(result:CheckResult) {
            var packPending:Bool = (result != null && result.hasUpdates);
            if (packPending)
            {
                hasPendingModpackUpdates = true;
                if (callback != null) callback(true);
                return;
            }
            // Pack sürümü aynı — yine de içerik kataloğundaki mod sürümlerini kontrol et
            checkDeltaUpdates(function(deltaPending:Bool) {
                hasPendingModpackUpdates = deltaPending;
                if (callback != null) callback(deltaPending);
            });
        });
    }

    // Kurulu pack'lerin contentCatalogUrl'lerini çekip ModDeltaInstaller.hasPending ile karşılaştırır
    public function checkDeltaUpdates(?callback:Bool->Void):Void
    {
        #if !sys
        if (callback != null) callback(false);
        return;
        #end
        if (cachedModpacks == null || cachedModpacks.length == 0)
        {
            if (callback != null) callback(false);
            return;
        }
        // Kurulu manifest'leri bul
        var installedIds:Array<String> = [];
        try {
            var dir:String = ModpackPaths.getInstalledDirectory();
            if (FileSystem.exists(dir))
            {
                for (entry in FileSystem.readDirectory(dir))
                {
                    if (!StringTools.endsWith(entry, ".json")) continue;
                    var id:String = entry.substr(0, entry.length - 5);
                    if (id.length > 0) installedIds.push(id);
                }
            }
        } catch (_:Dynamic) {}

        if (installedIds.length == 0)
        {
            if (callback != null) callback(false);
            return;
        }

        // Bu kurulu pack'lere ait RemoteModpackInfo'ları bul (contentCatalogUrl lazım)
        var toCheck:Array<RemoteModpackInfo> = [];
        for (id in installedIds)
        {
            for (mp in cachedModpacks)
            {
                if (Std.string(mp.id) == id && mp.contentCatalogUrl != null && Std.string(mp.contentCatalogUrl).length > 0)
                {
                    toCheck.push(mp);
                    break;
                }
            }
        }

        if (toCheck.length == 0)
        {
            if (callback != null) callback(false);
            return;
        }

        var pendingCount:Int = 0;
        var done:Int = 0;
        var total:Int = toCheck.length;
        var finished:Bool = false;

        function tryFinish():Void
        {
            if (finished) return;
            if (done >= total)
            {
                finished = true;
                if (callback != null) callback(pendingCount > 0);
            }
        }

        for (mp in toCheck)
        {
            var urls:Array<String> = ModpackCatalog.catalogUrls(Std.string(mp.contentCatalogUrl));
            SafeHttp.getFirst(urls, ["User-Agent" => "Further-Engine-Updater"], function(data:String) {
                try {
                    var catalog:ContentCatalog = cast Json.parse(data);
                    if (catalog != null && catalog.mods != null)
                    {
                        var di:ModDeltaInstaller = new ModDeltaInstaller();
                        if (di.hasPending(catalog)) pendingCount++;
                    }
                } catch (_:Dynamic) {}
                done++;
                tryFinish();
            }, function(_err:String) {
                done++;
                tryFinish();
            });
        }
    }


    static var _instance:UpdateChecker;
    public static var instance(get, never):UpdateChecker;

    static function get_instance():UpdateChecker {
        if (_instance == null) _instance = new UpdateChecker();
        return _instance;
    }

    public function new() {}

    public function fetchModpackList(?callback:CheckResult->Void):Void {
        if (callback != null)
            pendingFetchCallbacks.push(callback);
        if (isChecking) return;
        isChecking = true;

        var urls = UpdateConfig.modpackJsonUrls();
        trace('[UpdateChecker] Modpack listesi çekiliyor: ' + urls.join(" | "));

        SafeHttp.getFirst(urls, ["User-Agent" => "Further-Engine-Updater"], function(data:String) {
            try {
                var parsed:ModpackListData = cast Json.parse(data);

                if (parsed.modpacks == null) {
                    dispatchFetchCallbacks(emptyResult(), "modpacks alanı bulunamadı.");
                    return;
                }

                cachedModpacks = parsed.modpacks;

                for (mp in parsed.modpacks) {
                    var tier:Null<ModpackTier> = ModpackTier.fromString(mp.tier != null ? mp.tier : mp.id);
                    if (tier != null) {
                        mp.tier = tier;
                        mp.tierLabel = tier.getLabel();
                    }
                }

                var updates = findUpdates(parsed.modpacks);

                var result:CheckResult = {
                    allModpacks: parsed.modpacks,
                    availableUpdates: updates,
                    hasUpdates: updates.length > 0
                };

                lastResult = result;

                trace('[UpdateChecker] ${parsed.modpacks.length} modpack bulundu, ${updates.length} güncelleme mevcut.');
                dispatchFetchCallbacks(result);
            } catch (e:Dynamic) {
                dispatchFetchCallbacks(emptyResult(), 'JSON parse hatası: ${Std.string(e)}');
            }
        }, function(error:String) {
            trace('[UpdateChecker] Liste alınamadı: $error');
            dispatchFetchCallbacks(emptyResult(), 'Bağlantı hatası: $error');
        });
    }

    function dispatchFetchCallbacks(result:CheckResult, ?error:String):Void {
        isChecking = false;
        lastFetchOk = error == null;
        lastError = error != null ? error : "";

        var callbacks = pendingFetchCallbacks;
        pendingFetchCallbacks = [];

        if (error != null && onError != null)
            onError(error);
        for (cb in callbacks)
            if (cb != null) cb(result);
    }

	function findUpdates(remoteList:Array<RemoteModpackInfo>):Array<ModpackUpdateInfo> {
		var updates:Array<ModpackUpdateInfo> = [];

		for (remote in remoteList) {
			var installedVersion = getInstalledVersion(remote.id);

			if (UpdateConfig.DEBUG_FORCE_UPDATES) {
				// Debug: tüm modpackleri güncelleme olarak göster
				updates.push({
					remote: remote,
					installedVersion: installedVersion != null ? installedVersion : "0.0.0",
					newVersion: remote.version
				});
				trace('[UpdateChecker] DEBUG: Zorla güncelleme eklendi: ${remote.id}');
				continue;
			}

			if (installedVersion == null)
				continue;

			if (isRemoteNewer(installedVersion, remote.version)) {
				updates.push({
					remote: remote,
					installedVersion: installedVersion,
					newVersion: remote.version
				});
			}
		}

		return updates;
	}

    function getInstalledVersion(packId:String):Null<String> {
        var v = getInstalledVersionExact(packId);
        if (v != null) return v;

        for (legacyId in ModpackTier.legacyIdsFor(packId)) {
            v = getInstalledVersionExact(legacyId);
            if (v != null) return v;
        }

        return null;
    }

    function getInstalledVersionExact(packId:String):Null<String> {
        #if sys
        var manifestPath = backend.modpack.ModpackPaths.getInstalledManifestPath(packId);

        if (!sys.FileSystem.exists(manifestPath))
            return null;

        try {
            var raw = sys.io.File.getContent(manifestPath);
            var manifest:Dynamic = Json.parse(raw);
            return manifest.version;
        } catch (e:Dynamic) {
            return null;
        }
        #else
        return null;
        #end
    }

    function emptyResult():CheckResult {
        return {
            allModpacks: [],
            availableUpdates: [],
            hasUpdates: false
        };
    }

    public static function isRemoteNewer(current:String, remote:String):Bool {
        var c = parseVersion(current);
        var r = parseVersion(remote);

        var maxLen = c.length > r.length ? c.length : r.length;

        for (i in 0...maxLen) {
            var cv = i < c.length ? c[i] : 0;
            var rv = i < r.length ? r[i] : 0;
            if (rv > cv) return true;
            if (rv < cv) return false;
        }

        return false;
    }
	
	
	public function fetchStoreList(?callback:Array<RemoteModpackInfo>->Void):Void {
		fetchModpackList(function(result:CheckResult) {
			if (callback != null)
				callback(result.allModpacks);
		});
	}

    static function parseVersion(v:String):Array<Int> {
        if (v == null || v.length == 0)
            return [0, 0, 0];

        var cleaned = v;
        if (StringTools.startsWith(cleaned, "v"))
            cleaned = cleaned.substr(1);

        var dashIdx = cleaned.indexOf("-");
        if (dashIdx != -1)
            cleaned = cleaned.substr(0, dashIdx);

        var spaceIdx = cleaned.indexOf(" ");
        if (spaceIdx != -1)
            cleaned = cleaned.substr(0, spaceIdx);

        var parts = cleaned.split(".");
        var out:Array<Int> = [];

        for (p in parts) {
            var n = Std.parseInt(p);
            out.push(n == null ? 0 : n);
        }

        while (out.length < 3)
            out.push(0);

        return out;
    }
}
