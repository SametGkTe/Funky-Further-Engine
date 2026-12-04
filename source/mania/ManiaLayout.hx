package mania;

/**
 * ManiaLayout — mania şerit düzeni ve tuş türetme kuralları (tek doğruluk kaynağı).
 *
 * `Snirozu/Funkin-Psych-Online` forkunun mania mantığı esas alınmıştır:
 *   - sıralı düzen: `kolon = şerit % N`, `taraf = şerit / N` (0 = oyuncu, 1 = rakip),
 *   - her iki taraf N kolon (rakip dahil),
 *   - tuş listesi kolon sayısından türetilir.
 *
 * Further'ın eski (CNE uyumlu) düzeni `LEGACY` olarak korunur:
 *   0-3 oyuncu, 4-7 rakip, 8+ oyuncu ekstra tuşları.
 *
 * Bu dosya Flixel'e bağımlı değildir; davranışı tek yerden test edilebilir.
 */
enum abstract ManiaLaneMode(String) from String to String {
	var AUTO = 'auto';
	var LEGACY = 'legacy';
	var SEQUENTIAL = 'sequential';
}

typedef ManiaLaneInfo = {
	var column:Int;
	var isPlayer:Bool;
}

class ManiaLayout
{
	public static inline var MIN_COLUMNS:Int = 4;
	public static inline var MAX_COLUMNS:Int = 9;
	/** note_extra1..note_extra5 (ClientPrefs.keyBinds) */
	public static inline var EXTRA_KEYS:Int = 5;

	/** Şerit düzeni metnini normalize eder ('Klasik', 'SEQUENTIAL', null ...). */
	public static function normalize(value:String):ManiaLaneMode
	{
		if (value == null) return AUTO;
		return switch (value.toLowerCase().split(' ').join(''))
		{
			case 'legacy' | 'classic' | 'klasik': LEGACY;
			case 'sequential' | 'sirali' | 'ordered': SEQUENTIAL;
			default: AUTO;
		}
	}

	/** Chart'ın kullandığı en yüksek ham şerit numarası (şerit yoksa -1). */
	public static function maxChartLane(song:Dynamic):Int
	{
		if (song == null) return -1;
		var sections:Array<Dynamic> = song.notes;
		if (sections == null) return -1;

		var maxLane:Int = -1;
		for (section in sections)
		{
			if (section == null) continue;
			var sectionNotes:Array<Dynamic> = section.sectionNotes;
			if (sectionNotes == null) continue;
			for (note in sectionNotes)
			{
				if (note == null || note.length < 2) continue;
				var lane:Int = Std.int(note[1]);
				if (lane > maxLane) maxLane = lane;
			}
		}
		return maxLane;
	}

	/**
	 * Kolon sayısı — Funkin-Psych-Online `Song.updateManiaKeys` ile birebir aynı:
	 *
	 *  1. `keyCount` varsa doğrudan kolon sayısıdır (fork editörünün yazdığı alan).
	 *  2. `mania` varsa:
	 *     - chart psych_v1 formatındaysa (veya splashSkin/cutsceneType varsa) `mania + 1`
	 *       (bu formatlarda `mania` 0-indekslidir: 0 = 4K),
	 *     - değilse eski kodlama tablosu (0→4, 4→5, 1|5|6→6, 2|7→7, 3|8→9).
	 *  3. Hiçbiri yoksa oyuncu ayarı (`ClientPrefs.data.mania`).
	 */
	public static function resolveColumns(song:Dynamic, prefMania:Int):Int
	{
		var cols:Int = 4;
		if (prefMania >= MIN_COLUMNS + 1) cols = prefMania;

		if (song != null)
		{
			var songMania:Null<Int> = (song.mania != null) ? Std.int(song.mania) : null;
			var songKeyCount:Null<Int> = (song.keyCount != null) ? Std.int(song.keyCount) : null;
			var format:Null<String> = song.format;

			var keys:Null<Int> = null;
			if (songMania != null)
			{
				var zeroIndexed:Bool = (format != null && format.startsWith('psych_v1'))
					|| song.splashSkin != null || song.cutsceneType != null;
				if (zeroIndexed)
					keys = songMania + 1;
				else
				{
					switch (songMania)
					{
						case 0: keys = 4;
						case 4: keys = 5;
						case 1, 5, 6: keys = 6;
						case 2, 7: keys = 7;
						case 3, 8: keys = 9;
						default: keys = songMania;
					}
				}
			}
			if (keys == null && songKeyCount != null) keys = songKeyCount;
			if (keys != null) cols = keys;
		}
		return Std.int(Math.max(MIN_COLUMNS, Math.min(MAX_COLUMNS, cols)));
	}

	/**
	 * Chart mania bilgisi taşıyor mu? (`keyCount` veya 4'ten büyük `mania`)
	 * Taşımıyorsa düz 4K chart'tır: Further'ın normalize düzeni geçerlidir
	 * (oyuncu 0-3, rakip 4-7) ve sıralı okuma yanlış sonuç verir.
	 */
	public static function isManiaNative(song:Dynamic):Bool
		return resolveColumns(song, MIN_COLUMNS) > MIN_COLUMNS;

	/**
	 * Şerit düzeni seçimi: şarkı bildirimi > oyuncu ayarı > otomatik tespit.
	 *
	 * Otomatik tespit: sıralı düzen 2N şeridin tamamını (0..2N-1) kullanır ve boşluksuzdur.
	 * Eski FE/CNE mania chart'ları ekstra tuşları 8+ şeridine koyar, bu yüzden en yüksek
	 * şeritleri 2N-1'e ulaşmaz. 8 ve üstü şerit varsa klasik (legacy) düzen seçilir.
	 */
	public static function resolveMode(song:Dynamic, columns:Int, prefMode:String):ManiaLaneMode
	{
		if (columns <= MIN_COLUMNS) return LEGACY; // 4K'da iki düzen de aynı sonucu verir

		if (song != null)
		{
			var songMode:Null<String> = song.maniaLaneMode;
			if (songMode != null)
			{
				var resolved:ManiaLaneMode = normalize(songMode);
				if (resolved != AUTO) return resolved;
			}
		}

		var pref:ManiaLaneMode = normalize(prefMode);
		if (pref != AUTO) return pref;

		var maxLane:Int = maxChartLane(song);

		// Sıralı düzen 2N şeridin tamamını kullanır: 0..N-1 oyuncu, N..2N-1 rakip
		if (maxLane >= (2 * columns) - 1) return SEQUENTIAL;

		// Otomatik mod HER ZAMAN sıralıdır (fork davranışı). Eski Further/CNE chart'ları
		// ekstra tuşları 8+ şeridine koyar; bunlar `isLegacyEncoded()` ile tespit edilip
		// PlayState içinde sıralı koordinatlara ÇEVRİLİR (mod değiştirilmez).
		return SEQUENTIAL;
	}

	/**
	 * Rakip tarafının kolon sayısı. Mania'da iki taraf da tam genişliği paylaşır ve
	 * aynı kolon konumlarına hizalanır (fork `generateStaticArrows` davranışı) —
	 * böylece rakip notaları oyuncunun kolonlarıyla karışmaz, kendi kolonunda durur.
	 */
	public static function opponentColumnsFor(mode:ManiaLaneMode, columns:Int):Int
	{
		if (columns <= MIN_COLUMNS) return MIN_COLUMNS;
		return columns;
	}

	/**
	 * Chart eski Further/CNE kodlamasında mı? (oyuncu 0-3, rakip 4-7, ekstra tuşlar 8+)
	 * 8+ şerit varsa ve şeritler sıralı aralığı (0..2N-1) doldurmuyorsa true.
	 */
	public static function isLegacyEncoded(song:Dynamic, columns:Int):Bool
	{
		if (song == null || columns <= MIN_COLUMNS) return false;
		var maxLane:Int = maxChartLane(song);
		return maxLane >= 8 && maxLane < (2 * columns) - 1;
	}

	/** Ham chart şeridi → {kolon, oyuncu mu}. Oynanamayan şeritlerde null. */
	public static function mapLane(mode:ManiaLaneMode, columns:Int, opponentColumns:Int, rawLane:Int):Null<ManiaLaneInfo>
	{
		if (rawLane < 0) return null;

		if (columns <= MIN_COLUMNS)
		{
			// 4K: 0-3 oyuncu, 4-7 rakip, 8+ mania şeridi (oynanamaz)
			if (rawLane > 7) return null;
			return {column: rawLane % 4, isPlayer: rawLane < 4};
		}

		if (mode == SEQUENTIAL)
		{
			var side:Int = Std.int(rawLane / columns);
			var column:Int = rawLane % columns;
			if (side == 0) return {column: column, isPlayer: true};   // 0 .. N-1 oyuncu
			if (side == 1) return {column: column, isPlayer: false};  // N .. 2N-1 rakip
			return null;
		}

		// LEGACY (Further/CNE düzeni)
		if (rawLane < 4) return {column: rawLane, isPlayer: true};
		if (rawLane < 8) return {column: rawLane - 4, isPlayer: false};
		var extraColumn:Int = 4 + (rawLane - 8);
		if (extraColumn < columns) return {column: extraColumn, isPlayer: true};
		return null;
	}

	/**
	 * Kolon sayısına göre klavye/gamepad kontrol adları.
	 * 4K: note_left/down/up/right — üstü: note_extra1..5 (mevcut kullanıcı bindları korunur).
	 */
	public static function keysFor(columns:Int):Array<String>
	{
		// Fork uyumu: 4K'da klasik isimler, 5K+ için kolon sayısına özel adlar
		// ('5k_note_1' ... '9k_note_9'). Bindlar ClientPrefs.keyBinds içinde tanımlı.
		if (columns <= MIN_COLUMNS) return ['note_left', 'note_down', 'note_up', 'note_right'];

		var keys:Array<String> = [];
		for (i in 0...columns)
			keys.push('${columns}k_note_${i + 1}');
		return keys;
	}

	/** Dokunmatik kolonlar için tuş kodu → kolon (NOTE_5..NOTE_9 → 4..8). */
	public static function columnForTouchCode(code:Int, columns:Int):Int
	{
		var column:Int = code;
		if (code >= 44 && code <= 48) column = code - 40; // NOTE_5..NOTE_9
		if (column < 0 || column >= columns) return -1;
		return column;
	}
}
