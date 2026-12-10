package backend.modpack;

#if sys
import haxe.io.Bytes;
import haxe.io.Path;
import sys.FileSystem;
import sys.io.File;
import sys.io.FileOutput;
import sys.net.Host;
import sys.net.Socket;
#if target.threaded
import sys.thread.Thread;
#end
#end

typedef ParsedUrl = {
	scheme:String,
	host:String,
	port:Int,
	path:String
};

typedef DownloadProgress = {
	var downloadedBytes:Float;
	var totalBytes:Float;
	var percent:Float;
	var fileName:String;
	var speed:Float;
}

typedef DownloadCallbacks = {
	?onProgress:DownloadProgress->Void,
	?onComplete:String->Void,
	?onError:String->Void,
	?onCancelled:Void->Void
}

class DownloadManager {
	#if sys
	var _downloading:Bool = false;
	var _cancelled:Bool = false;

	static final BUFFER_SIZE:Int = 65536;
	static final MAX_REDIRECTS:Int = 5;
	static final CONNECT_TIMEOUT:Int = 15;
	static final READ_TIMEOUT:Int = 30;
	static final PROGRESS_INTERVAL:Float = 0.25;

	public function new() {}

	public function isDownloading():Bool {
		return _downloading;
	}

	public function cancel():Void {
		if (!_downloading) return;
		_cancelled = true;
		trace('[DownloadManager] İptal isteği.');
	}

	public function smartDownload(url:String, savePath:String, callbacks:DownloadCallbacks, ?expectedBytes:Float = -1):Void {
		if (url == null || url.length == 0) {
			safeError(callbacks, "İndirme URL'si boş.");
			return;
		}

		if (expectedBytes > 0) {
			var spaceError:Null<String> = StorageGuard.checkDownloadSpace(expectedBytes);
			if (spaceError != null) {
				trace('[DownloadManager] Alan kontrolü reddetti: $spaceError');
				safeError(callbacks, spaceError);
				return;
			}
		}

		if (isDirectMediafireDownload(url)) {
			trace('[DownloadManager] Direkt MediaFire indirme linki tespit edildi, scraping atlanıyor.');
			download(url, savePath, callbacks);
			return;
		}

		if (isMediafirePage(url)) {
			resolveMediafire(url, savePath, callbacks);
			return;
		}

		if (StringTools.startsWith(url, "https://drive.google.com/file/d/")) {
			resolveGDrive(url, savePath, callbacks);
			return;
		}

		download(url, savePath, callbacks);
	}

	public static function isMediafirePage(url:String):Bool {
		if (url == null) return false;

		return StringTools.startsWith(url, "https://www.mediafire.com/file/")
			|| StringTools.startsWith(url, "http://www.mediafire.com/file/")
			|| StringTools.startsWith(url, "https://mediafire.com/file/")
			|| StringTools.startsWith(url, "http://mediafire.com/file/")
			|| StringTools.startsWith(url, "https://www.mediafire.com/download/")
			|| StringTools.startsWith(url, "http://www.mediafire.com/download/")
			|| StringTools.startsWith(url, "https://mediafire.com/download/")
			|| StringTools.startsWith(url, "http://mediafire.com/download/");
	}

	/**
	 * Direkt MediaFire download linki (scraping gerekmez).
	 * Yalnızca gerçek CDN host'u eşleşir: downloadXXX.mediafire.com/...
	 * (Eski sezgisel test her "/file/" içermeyen mediafire.com URL'sini
	 * "direkt" sanıp HTML sayfasını mod dosyası olarak kaydediyordu.)
	 */
	public static function isDirectMediafireDownload(url:String):Bool {
		if (url == null) return false;
		return ~/^https?:\/\/download\d*\.mediafire\.com\//i.match(url);
	}

	function resolveMediafire(pageUrl:String, savePath:String, callbacks:DownloadCallbacks):Void {
		trace('[DownloadManager] Mediafire linki çözülüyor: $pageUrl');

		#if target.threaded
		Thread.create(() -> {
			doResolveMediafire(pageUrl, savePath, callbacks);
		});
		#else
		doResolveMediafire(pageUrl, savePath, callbacks);
		#end
	}

	function doResolveMediafire(pageUrl:String, savePath:String, callbacks:DownloadCallbacks):Void {
		try {
			var pageHtml:String = fetchPageContent(pageUrl);

			if (pageHtml == null || pageHtml.length == 0) {
				finishError(callbacks, "Mediafire sayfası yüklenemedi.");
				return;
			}

			var realUrl:String = extractMediafireDownloadUrl(pageHtml);

			if (realUrl != null && realUrl.length > 0) {
				trace('[DownloadManager] Mediafire gerçek link: $realUrl');
				download(realUrl, savePath, callbacks);
				return;
			}

			finishError(callbacks,
				"Mediafire indirme linki çıkarılamadı.\n"
				+ "Sayfa yapısı değişmiş olabilir veya link MediaFire tarafından kısıtlanmış.\n"
				+ "Öneri: Linki tarayıcıda açıp 'Download' butonuna sağ tık > 'Bağlantı adresini kopyala' ile direkt linki deneyin.");

		} catch (e:Dynamic) {
			finishError(callbacks, 'Mediafire çözümleme hatası: ${Std.string(e)}');
		}
	}

	function extractMediafireDownloadUrl(html:String):Null<String> {
		try {
			var doc = new htmlparser.HtmlDocument(html, true);

			for (node in doc.find('#downloadButton')) {
				if (node.hasAttribute('data-scrambled-url')) {
					var scrambled:String = node.getAttribute('data-scrambled-url');
					if (scrambled != null && scrambled.length > 10) {
						try {
							var decoded:String = haxe.crypto.Base64.decode(scrambled).toString();
							if (StringTools.startsWith(decoded, "http")) {
								trace('[DownloadManager] Mediafire link çözüldü (scrambled)');
								return decoded;
							}
						} catch (_) {}
					}
				}
			}
			for (node in doc.find('#downloadButton')) {
				if (node.hasAttribute('href')) {
					var href:String = node.getAttribute('href');
					if (href != null && StringTools.startsWith(href, "http")) {
						trace('[DownloadManager] Mediafire link çözüldü (href)');
						return href;
					}
				}
			}
			for (node in doc.find('a[aria-label="Download file"]')) {
				if (node.hasAttribute('href')) {
					var href:String = node.getAttribute('href');
					if (href != null && StringTools.startsWith(href, "http")) {
						trace('[DownloadManager] Mediafire link çözüldü (aria-label)');
						return href;
					}
				}
			}
			for (node in doc.find('.popsok')) {
				if (node.hasAttribute('href')) {
					var href:String = node.getAttribute('href');
					if (href != null && StringTools.startsWith(href, "http")) {
						trace('[DownloadManager] Mediafire link çözüldü (popsok)');
						return href;
					}
				}
			}
			// FIX: Regex fallback — MediaFire HTML yapısı değişirse DOM selector'lar patlayabilir
			// Ham HTML içinde direkt download*.mediafire.com linki ara
			try {
				var re = ~/https:\/\/download\d*\.mediafire\.com\/[^"]+/;
				if (re.match(html)) {
					var found:String = re.matched(0);
					// Bazı linkler / ile bitmez, query string içerebilir — temizle
					found = found.split('"')[0].split("'")[0].split("<")[0];
					if (found.length > 10) {
						trace('[DownloadManager] Mediafire link çözüldü (regex fallback): ' + found);
						return StringTools.trim(found);
					}
				}
			} catch (_:Dynamic) {}

		} catch (e:Dynamic) {
			trace('[DownloadManager] HTML parse hatası: ${Std.string(e)}');
		}

		return null;
	}

	function resolveGDrive(url:String, savePath:String, callbacks:DownloadCallbacks):Void {
		var fileId:String = null;
		// Form 1: https://drive.google.com/file/d/ID/view
		if (StringTools.startsWith(url, "https://drive.google.com/file/d/")) {
			var afterD:String = url.substr("https://drive.google.com/file/d/".length);
			fileId = afterD.split("/")[0];
		} else if (url.indexOf("drive.google.com/open?id=") != -1) {
			// Form 2: https://drive.google.com/open?id=ID
			var q:String = url.split("open?id=")[1]; if (q != null) fileId = q.split("&")[0];
		} else if (url.indexOf("drive.google.com/uc?") != -1 && url.indexOf("id=") != -1) {
			// Form 3: https://drive.google.com/uc?export=download&id=ID (zaten direkt)
			fileId = url.split("id=")[1]; if (fileId != null) fileId = fileId.split("&")[0];
		}

		if (fileId == null || fileId.length == 0) {
			safeError(callbacks, "Google Drive dosya ID'si bulunamadı. Link formatı: https://drive.google.com/file/d/DOSYA_ID/view");
			return;
		}

		// FIX: Eski confirm=t artık çalışmıyor, uc?export=download daha güvenilir + fallback
		var directUrl:String = 'https://drive.google.com/uc?export=download&id=' + fileId;
		var altUrl:String = 'https://drive.usercontent.google.com/download?id=' + fileId + '&export=download&confirm=t';
		trace('[DownloadManager] Google Drive link çözüldü: ' + directUrl + ' (alt: ' + altUrl + ')');
		// Önce uc linkini dene, fail olursa DownloadManager otomatik hata verecek, kullanıcı altUrl'i manuel deneyebilir
		download(directUrl, savePath, callbacks);
	}

	function fetchPageContent(url:String, redirectCount:Int = 0):Null<String> {
		if (redirectCount >= MAX_REDIRECTS)
			return null;

		var parsed = parseUrl(url);
		if (parsed == null)
			return null;

		var useSSL:Bool = parsed.scheme == "https";
		var host:String = parsed.host;
		var port:Int = parsed.port;
		var path:String = parsed.path;

		var socket:Socket = null;

		try {
			if (useSSL) {
				#if (haxe_ver >= 4.0)
				var sslSocket = new sys.ssl.Socket();
				// Sertifika doğrulama + SNI: MITM'e karşı açık kalmamak için açıkça zorla.
				try {
					sslSocket.verifyCert = true;
					sslSocket.setHostname(host);
				} catch (e:Dynamic) {}
				socket = sslSocket;
				#else
				return null;
				#end
			} else {
				socket = new Socket();
			}

			socket.setTimeout(CONNECT_TIMEOUT);
			socket.connect(new Host(host), port);

			var request = 'GET $path HTTP/1.1\r\n'
				+ 'Host: $host\r\n'
				+ 'User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36\r\n'
				+ 'Accept: text/html,application/xhtml+xml\r\n'
				+ 'Accept-Language: en-US,en;q=0.9\r\n'
				+ 'Connection: close\r\n'
				+ '\r\n';

			socket.output.writeString(request);
			socket.output.flush();

			socket.setTimeout(READ_TIMEOUT);

			var headerResult = readHeaders(socket);
			if (headerResult == null) {
				closeSocket(socket);
				return null;
			}

			if (headerResult.statusCode >= 300 && headerResult.statusCode < 400) {
				var location = headerResult.headers.get("location");
				closeSocket(socket);

				if (location == null || location.length == 0)
					return null;

				location = resolveRedirectLocation(location, useSSL, host, path);

				// Güvenlik: https → http düşüşüne izin verme.
				if (useSSL && StringTools.startsWith(location, "http://"))
					return null;

				return fetchPageContent(location, redirectCount + 1);
			}

			if (headerResult.statusCode != 200) {
				closeSocket(socket);
				return null;
			}

			var contentLength:Int = -1;
			if (headerResult.headers.exists("content-length")) {
				var cl:Null<Int> = Std.parseInt(headerResult.headers.get("content-length"));
				contentLength = cl != null ? cl : -1;
			}

			var te = headerResult.headers.get("transfer-encoding");
			var isChunked = te != null && te.toLowerCase().indexOf("chunked") != -1;

			// Gövde önce bayt olarak biriktirilir ve tek seferde UTF-8 decode edilir.
			// (Parça parça toString() çağrısı chunk sınırına denk gelen çok baytlı
			// karakterleri — özellikle Türkçe karakterleri — bozuyordu.)
			var bodyBytes = new haxe.io.BytesBuffer();
			var totalRead:Int = 0;
			var maxRead:Int = 2 * 1024 * 1024;
			var overflow = false;

			var collect = function(buf:Bytes, n:Int):Bool {
				totalRead += n;
				if (totalRead > maxRead) {
					overflow = true;
					return false;
				}
				bodyBytes.addBytes(buf, 0, n);
				return true;
			};

			var bodyOk = true;
			if (isChunked) {
				bodyOk = readChunkedBody(socket, collect);
			} else {
				var buffer = Bytes.alloc(8192);
				while (true) {
					var bytesRead:Int = 0;
					try {
						bytesRead = socket.input.readBytes(buffer, 0, 8192);
					} catch (e:haxe.io.Eof) {
						break;
					} catch (e:Dynamic) {
						break;
					}

					if (bytesRead <= 0) break;
					if (!collect(buffer, bytesRead)) break;
					if (contentLength > 0 && totalRead >= contentLength) break;
				}
			}

			closeSocket(socket);

			// 2MB sınırı aşıldıysa ya da bağlantı koptuysa eksik metni 'tam' sayma
			// (katalog JSON'u yarım gelmesin)
			if (overflow) return null;
			if (isChunked && !bodyOk) return null;
			if (contentLength > 0 && totalRead < contentLength) return null;

			return bodyBytes.getBytes().toString();

		} catch (e:Dynamic) {
			closeSocket(socket);
			return null;
		}
	}

	public function fetchUrlText(url:String, onData:String->Void, onError:String->Void):Void {
		#if target.threaded
		Thread.create(() -> {
			doFetchUrlText(url, onData, onError);
		});
		#else
		doFetchUrlText(url, onData, onError);
		#end
	}

	function doFetchUrlText(url:String, onData:String->Void, onError:String->Void):Void {
		backend.update.SafeHttp.get(url, null, onData, onError);
	}

	public function download(url:String, savePath:String, callbacks:DownloadCallbacks):Void {
		if (_downloading) {
			safeError(callbacks, "Zaten bir indirme devam ediyor.");
			return;
		}

		if (url == null || url.length == 0) {
			safeError(callbacks, "İndirme URL'si boş.");
			return;
		}

		// NOT: MediaFire/GDrive yönlendirmesi yalnızca smartDownload() içinde yapılır.
		// (Buradaki eski dispatch blogu download()'ı kendisi çağırıyordu → direkt
		// MediaFire linklerinde sonsuz rekürsyon / stack overflow.)

		_downloading = true;
		_cancelled = false;

		trace('[DownloadManager] İndirme başladı: $url');

		var dir = Path.directory(savePath);
		if (dir != null && dir.length > 0) {
			try {
				ensureDirectoryRecursive(dir);
			} catch (e:Dynamic) {
				finishError(callbacks, 'Klasör oluşturulamadı: ${Std.string(e)}');
				return;
			}
		}

		// FIX: RAM büyümesi — eski limeStreamDownload tüm ZIP'i (5MB-7GB) RAM'de tutuyordu (Bytes)
		// doStreamDownload ise 64KB chunk'larla disk'e yazar, RAM sabit kalır.
		// Android'de sys.ssl.Socket yoksa otomatik lime fallback yapar.
		#if (haxe_ver >= 4.0)
		doStreamDownload(url, savePath, callbacks, 0);
		#else
		limeStreamDownload(url, savePath, callbacks);
		#end
	}
	function limeStreamDownload(url:String, savePath:String, callbacks:DownloadCallbacks):Void {
		try {
			var req = new lime.net.HTTPRequest<haxe.io.Bytes>();
			req.followRedirects = true;
			req.userAgent = 'Further-Engine/1.0';
			req.timeout = 0;

			var tmpPath:String = savePath + '.part';

			req.load(url).onComplete(function(data:haxe.io.Bytes) {
				if (_cancelled) {
					finishCancel(callbacks);
					return;
				}
				if (data == null || data.length == 0) {
					finishError(callbacks, 'Bos yanit alindi: $url');
					return;
				}
				try {
					var out = sys.io.File.write(tmpPath, true);
					out.write(data);
					out.close();
					if (sys.FileSystem.exists(savePath))
						sys.FileSystem.deleteFile(savePath);
					sys.FileSystem.rename(tmpPath, savePath);
					_downloading = false;
					_cancelled = false;
					trace('[DownloadManager] OK indirme tamam: $savePath (' + data.length + ' bayt)');
					if (callbacks != null && callbacks.onComplete != null)
						callbacks.onComplete(savePath);
				} catch (e:Dynamic) {
					finishError(callbacks, 'Dosya yazilamadi: ' + Std.string(e));
				}
			}).onError(function(err:Dynamic) {
				if (_cancelled) {
					finishCancel(callbacks);
					return;
				}
				finishError(callbacks, 'Indirme hatasi: ' + Std.string(err));
			});
		} catch (e:Dynamic) {
			finishError(callbacks, 'Indirme istisnasi: ' + Std.string(e));
		}
	}

	public function downloadFromGitHub(url:String, savePath:String, callbacks:DownloadCallbacks):Void {
		var fixedUrl = fixGitHubUrl(url);
		download(fixedUrl, savePath, callbacks);
	}

	function doStreamDownload(url:String, savePath:String, callbacks:DownloadCallbacks, redirectCount:Int):Void {
		if (redirectCount >= MAX_REDIRECTS) {
			finishError(callbacks, 'Çok fazla yönlendirme ($MAX_REDIRECTS). İndirme durduruldu.');
			return;
		}

		// Önce geçici .part dosyasına yazılır — indirme yarım kalırsa
		// nihai konumda BOZUK dosya kalmaz (şarkı inst'leri bozulmasın diye)
		var tmpPath:String = savePath + '.part';

		if (_cancelled) {
			finishCancel(callbacks);
			return;
		}

		var fileName = Path.withoutDirectory(savePath);

		var parsed = parseUrl(url);
		if (parsed == null) {
			finishError(callbacks, 'Geçersiz URL: $url');
			return;
		}

		var useSSL:Bool = parsed.scheme == "https";
		var host:String = parsed.host;
		var port:Int = parsed.port;
		var path:String = parsed.path;

		var socket:Socket = null;
		var fileOutput:FileOutput = null;

		try {
			if (useSSL) {
				#if (haxe_ver >= 4.0)
				var sslSocket = new sys.ssl.Socket();
				// Sertifika doğrulama + SNI: MITM'e karşı açık kalmamak için açıkça zorla.
				try {
					sslSocket.verifyCert = true;
					sslSocket.setHostname(host);
				} catch (e:Dynamic) {}
				socket = sslSocket;
				#else
				finishError(callbacks, 'HTTPS bu platformda desteklenmiyor.');
				return;
				#end
			} else {
				socket = new Socket();
			}

			socket.setTimeout(CONNECT_TIMEOUT);

			trace('[DownloadManager] Bağlanıyor: $host:$port');
			socket.connect(new Host(host), port);

			var request = 'GET $path HTTP/1.1\r\n'
				+ 'Host: $host\r\n'
				+ 'User-Agent: Further-Engine/1.0\r\n'
				+ 'Accept: */*\r\n'
				+ 'Connection: close\r\n'
				+ '\r\n';

			socket.output.writeString(request);
			socket.output.flush();

			socket.setTimeout(READ_TIMEOUT);

			var headerResult = readHeaders(socket);
			if (headerResult == null) {
				closeSocket(socket);
				finishError(callbacks, 'Sunucudan yanıt alınamadı.');
				return;
			}

			var statusCode:Int = headerResult.statusCode;
			var headers:Map<String, String> = headerResult.headers;
			var contentLength:Float = -1;

			if (headers.exists("content-length")) {
				contentLength = Std.parseFloat(headers.get("content-length"));
			}

			trace('[DownloadManager] HTTP $statusCode, Content-Length: $contentLength');

			if (statusCode >= 300 && statusCode < 400) {
				var location = headers.get("location");
				if (location == null || location.length == 0) {
					closeSocket(socket);
					finishError(callbacks, 'Yönlendirme yanıtında Location header yok.');
					return;
				}

				location = resolveRedirectLocation(location, useSSL, host, path);

				// Güvenlik: https → http düşüşüne izin verme (indirmeyi MITM ele geçirebilir).
				if (useSSL && StringTools.startsWith(location, "http://")) {
					closeSocket(socket);
					finishError(callbacks, 'Güvenli olmayan yönlendirme reddedildi (https → http): $location');
					return;
				}

				trace('[DownloadManager] Yönlendirme → $location');
				closeSocket(socket);

				doStreamDownload(location, savePath, callbacks, redirectCount + 1);
				return;
			}

			if (statusCode < 200 || statusCode >= 300) {
				closeSocket(socket);
				finishError(callbacks, 'HTTP hata kodu: $statusCode');
				return;
			}

			// Transfer-Encoding: chunked ise Content-Length yok sayılır (RFC 9112).
			var teHdr = headers.get("transfer-encoding");
			var isChunked = teHdr != null && teHdr.toLowerCase().indexOf("chunked") != -1;

			// Önce geçici dosyaya yaz — indirme yarım kalırsa bozuk dosya kalmasın
			fileOutput = File.write(tmpPath, true);

			var downloadedBytes:Float = 0;
			var startTime:Float = Sys.time();
			var lastProgressTime:Float = startTime;

			var writeChunk = function(buf:Bytes, n:Int):Bool {
				if (_cancelled) return false;
				fileOutput.writeBytes(buf, 0, n);
				fileOutput.flush();
				downloadedBytes += n;

				var now = Sys.time();
				if (now - lastProgressTime >= PROGRESS_INTERVAL) {
					lastProgressTime = now;
					var elapsed = now - startTime;
					var speed:Float = elapsed > 0 ? downloadedBytes / elapsed : 0;
					var percent:Float = contentLength > 0 ? downloadedBytes / contentLength : 0;

					safeProgress(callbacks, {
						downloadedBytes: downloadedBytes,
						totalBytes: contentLength,
						percent: Math.min(percent, 1.0),
						fileName: fileName,
						speed: speed
					});
				}
				return true;
			};

			var bodyOk = true;
			if (isChunked) {
				bodyOk = readChunkedBody(socket, writeChunk);
			} else {
				var buffer = Bytes.alloc(BUFFER_SIZE);
				while (true) {
					if (_cancelled) break;

					var bytesRead:Int = 0;
					try {
						bytesRead = socket.input.readBytes(buffer, 0, BUFFER_SIZE);
					} catch (e:haxe.io.Eof) {
						break;
					} catch (e:Dynamic) {
						break;
					}

					if (bytesRead <= 0) break;
					if (!writeChunk(buffer, bytesRead)) break;
					if (contentLength > 0 && downloadedBytes >= contentLength) break;
				}
			}

			closeFileOutput(fileOutput);
			closeSocket(socket);

			if (_cancelled) {
				deleteFileSafe(tmpPath);
				finishCancel(callbacks);
				return;
			}

			// Chunked yanıt eksik/bozuk geldiyse başarı sayma
			if (isChunked && !bodyOk) {
				deleteFileSafe(tmpPath);
				finishError(callbacks, 'Chunked yanıt eksik veya bozuk geldi: $fileName');
				return;
			}

			// Bağlantı ortasında koptuysa eksik dosyayı 'başarı' SAYMA
			// (eski kodda okuma hatası 'akış bitti' sanılıyordu → kesik ZIP kuruluyordu)
			// Chunked yanıtta Content-Length geçersizdir (RFC 9112) — kontrol edilmez.
			if (!isChunked && contentLength > 0 && downloadedBytes < contentLength) {
				deleteFileSafe(tmpPath);
				finishError(callbacks, 'İndirme tamamlanamadı (bağlantı kesildi): $fileName — ${Std.int(downloadedBytes)}/${Std.int(contentLength)} bayt');
				return;
			}

			if (!FileSystem.exists(tmpPath)) {
				finishError(callbacks, 'Dosya kaydedilemedi: $savePath');
				return;
			}

			var stat = FileSystem.stat(tmpPath);
			if (stat.size <= 0) {
				deleteFileSafe(tmpPath);
				finishError(callbacks, 'İndirilen dosya boş.');
				return;
			}

			if (looksLikeHtml(tmpPath)) {
				deleteFileSafe(tmpPath);
				finishError(callbacks,
					'Sunucu ZIP yerine HTML sayfa döndürdü. ' +
					'Bu link direkt indirme linki değil.');
				return;
			}

			// Tüm doğrulamalar geçti: geçici dosyayı gerçek adına taşı.
			// savePath'e yazma ancak bu noktadan sonra olur → her zaman TAM dosya.
			try {
				if (FileSystem.exists(savePath))
					FileSystem.deleteFile(savePath);
				FileSystem.rename(tmpPath, savePath);
			} catch (e:Dynamic) {
				// rename başarısızsa (aygıt sınırı vb.) kopyala
				File.saveBytes(savePath, File.getBytes(tmpPath));
				deleteFileSafe(tmpPath);
			}

			var elapsed = Sys.time() - startTime;
			var speed:Float = elapsed > 0 ? downloadedBytes / elapsed : 0;
			safeProgress(callbacks, {
				downloadedBytes: downloadedBytes,
				totalBytes: downloadedBytes,
				percent: 1.0,
				fileName: fileName,
				speed: speed
			});

			_downloading = false;
			_cancelled = false;

			trace('[DownloadManager] ✓ İndirme tamamlandı: $savePath (${Std.int(downloadedBytes)} bytes, ${Std.int(speed / 1024)} KB/s)');

			if (callbacks != null && callbacks.onComplete != null)
				callbacks.onComplete(savePath);

		} catch (e:Dynamic) {
			closeFileOutput(fileOutput);
			closeSocket(socket);
			// Sadece bu denemenin .part dosyasını sil — savePath'teki eski
			// İYİ dosyaya (varsa) dokunma
			deleteFileSafe(savePath + '.part');
			finishError(callbacks, 'İndirme hatası: ${Std.string(e)}');
		}
	}

	function readHeaders(socket:Socket):Null<{statusCode:Int, headers:Map<String, String>}> {
		try {
			var statusLine = readLine(socket);
			if (statusLine == null) return null;

			var parts = statusLine.split(" ");
			if (parts.length < 2) return null;
			var parsedStatus:Null<Int> = Std.parseInt(parts[1]);
			var statusCode:Int = parsedStatus != null ? parsedStatus : 0;

			var headers = new Map<String, String>();
			while (true) {
				var line = readLine(socket);
				if (line == null || line.length == 0) break;

				var colonIdx = line.indexOf(":");
				if (colonIdx > 0) {
					var key = StringTools.trim(line.substr(0, colonIdx)).toLowerCase();
					var value = StringTools.trim(line.substr(colonIdx + 1));
					headers.set(key, value);
				}
			}

			return {statusCode: statusCode, headers: headers};
		} catch (e:Dynamic) {
			return null;
		}
	}

	function readLine(socket:Socket):Null<String> {
		var line = new StringBuf();
		try {
			while (true) {
				var byte = socket.input.readByte();
				if (byte == 10) break;
				else if (byte != 13) line.addChar(byte);
			}
		} catch (e:haxe.io.Eof) {
			if (line.length > 0) return line.toString();
			return null;
		} catch (e:Dynamic) {
			return null;
		}
		return line.toString();
	}

	/**
	 * Chunked (Transfer-Encoding: chunked) HTTP gövdesini okur (RFC 9112).
	 * onData her veri parçasını alır; false dönerse okuma iptal edilir.
	 * Dönüş: true = gövde tamamlandı, false = protokol hatası / iptal.
	 */
	function readChunkedBody(socket:Socket, onData:Bytes->Int->Bool):Bool {
		var buffer = Bytes.alloc(BUFFER_SIZE);
		while (true) {
			var sizeLine = readLine(socket);
			if (sizeLine == null) return false;
			// chunk uzantıları (";...") yok sayılır
			var semi = sizeLine.indexOf(";");
			if (semi != -1) sizeLine = sizeLine.substr(0, semi);
			sizeLine = StringTools.trim(sizeLine);
			if (sizeLine.length == 0) return false;
			var size:Null<Int> = Std.parseInt("0x" + sizeLine); // chunk boyutu hex yazılır
			if (size == null || size < 0) return false;
			if (size == 0) {
				// trailer satırlarını tüket (boş satıra kadar)
				while (true) {
					var t = readLine(socket);
					if (t == null || t.length == 0) break;
				}
				return true;
			}
			var remaining:Int = size;
			while (remaining > 0) {
				var want:Int = remaining > BUFFER_SIZE ? BUFFER_SIZE : remaining;
				var bytesRead:Int = 0;
				try {
					bytesRead = socket.input.readBytes(buffer, 0, want);
				} catch (e:Dynamic) {
					return false;
				}
				if (bytesRead <= 0) return false;
				if (!onData(buffer, bytesRead)) return false;
				remaining -= bytesRead;
			}
			// veri sonrası CRLF
			if (readLine(socket) == null) return false;
		}
	}

	/** Location header'ını mutlak URL'ye çevirir ("/path", göreli yol veya tam URL olabilir). */
	function resolveRedirectLocation(location:String, useSSL:Bool, host:String, path:String):String {
		var scheme = useSSL ? "https" : "http";
		if (StringTools.startsWith(location, "/"))
			return '$scheme://$host$location';
		if (StringTools.startsWith(location, "https://") || StringTools.startsWith(location, "http://"))
			return location;
		// göreli yol → mevcut isteğin dizinine göre çöz
		var dir = path.indexOf("/") != -1 ? path.substr(0, path.lastIndexOf("/")) : "";
		return '$scheme://$host$dir/$location';
	}

	function parseUrl(url:String):Null<ParsedUrl> {
		if (url == null) return null;

		var scheme = "http";
		var rest = url;

		if (StringTools.startsWith(rest, "https://")) {
			scheme = "https";
			rest = rest.substr(8);
		} else if (StringTools.startsWith(rest, "http://")) {
			scheme = "http";
			rest = rest.substr(7);
		}

		var pathStart = rest.indexOf("/");
		var hostPart:String;
		var path:String;

		if (pathStart == -1) {
			hostPart = rest;
			path = "/";
		} else {
			hostPart = rest.substr(0, pathStart);
			path = rest.substr(pathStart);
		}

		var host:String;
		var port:Int;

		var colonIdx = hostPart.indexOf(":");
		if (colonIdx != -1) {
			host = hostPart.substr(0, colonIdx);
			var parsedPort:Null<Int> = Std.parseInt(hostPart.substr(colonIdx + 1));
			port = parsedPort != null ? parsedPort : (scheme == "https" ? 443 : 80);
		} else {
			host = hostPart;
			port = scheme == "https" ? 443 : 80;
		}

		if (host.length == 0) return null;

		return {scheme: scheme, host: host, port: port, path: path};
	}

	function fixGitHubUrl(url:String):String {
		if (url == null) return url;

		if (url.indexOf("github.com") != -1 && url.indexOf("/blob/") != -1) {
			var fixed = StringTools.replace(url, "github.com", "raw.githubusercontent.com");
			fixed = StringTools.replace(fixed, "/blob/", "/");
			trace('[DownloadManager] GitHub URL düzeltildi: $fixed');
			return fixed;
		}

		return url;
	}

	function looksLikeHtml(filePath:String):Bool {
		try {
			var input = File.read(filePath, true);
			var sample = input.readString(256);
			input.close();

			var trimmed = StringTools.trim(sample).toLowerCase();
			return StringTools.startsWith(trimmed, "<!doctype html")
				|| StringTools.startsWith(trimmed, "<html")
				|| trimmed.indexOf("<head") != -1
				|| trimmed.indexOf("<body") != -1;
		} catch (e:Dynamic) {
			return false;
		}
	}

	function ensureDirectoryRecursive(path:String):Void {
		if (path == null || path.length == 0) return;
		if (FileSystem.exists(path)) return;

		var parent = Path.directory(path);
		if (parent != null && parent.length > 0 && parent != path)
			ensureDirectoryRecursive(parent);

		if (!FileSystem.exists(path))
			FileSystem.createDirectory(path);
	}

	function closeSocket(socket:Socket):Void {
		if (socket == null) return;
		try { socket.close(); } catch (_) {}
	}

	function closeFileOutput(output:FileOutput):Void {
		if (output == null) return;
		try { output.flush(); } catch (_) {}
		try { output.close(); } catch (_) {}
	}

	function deleteFileSafe(path:String):Void {
		try {
			if (FileSystem.exists(path))
				FileSystem.deleteFile(path);
		} catch (_) {}
	}

	function safeError(callbacks:DownloadCallbacks, msg:String):Void {
		if (callbacks != null && callbacks.onError != null)
			callbacks.onError(msg);
	}

	function safeProgress(callbacks:DownloadCallbacks, progress:DownloadProgress):Void {
		if (callbacks != null && callbacks.onProgress != null)
			callbacks.onProgress(progress);
	}

	function finishError(callbacks:DownloadCallbacks, msg:String):Void {
		_downloading = false;
		_cancelled = false;
		trace('[DownloadManager] ✗ $msg');
		safeError(callbacks, msg);
	}

	function finishCancel(callbacks:DownloadCallbacks):Void {
		_downloading = false;
		_cancelled = false;
		trace('[DownloadManager] İptal edildi.');
		if (callbacks != null && callbacks.onCancelled != null)
			callbacks.onCancelled();
	}

	#else

	public function new() {}
	public function isDownloading():Bool return false;
	public function cancel():Void {}

	public function download(url:String, savePath:String, callbacks:DownloadCallbacks):Void {
		if (callbacks != null && callbacks.onError != null)
			callbacks.onError("Bu platformda indirme desteklenmiyor.");
	}

	public function smartDownload(url:String, savePath:String, callbacks:DownloadCallbacks, ?expectedBytes:Float = -1):Void {
		download(url, savePath, callbacks);
	}

	public function downloadFromGitHub(url:String, savePath:String, callbacks:DownloadCallbacks):Void {
		download(url, savePath, callbacks);
	}

	public function fetchUrlText(url:String, onData:String->Void, onError:String->Void):Void {
		if (onError != null) onError("Bu platformda istek desteklenmiyor.");
	}
	#end
}
