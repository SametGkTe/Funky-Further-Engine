package backend.ui;

import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import openfl.display.BitmapData;
import openfl.display.Shape;
import openfl.geom.Matrix;

/**
 * Arena.ai tarzı arayüz kiti.
 *
 * Neden var: mağaza ekranlarındaki kutular `makeGraphic + alpha` ile yapıldığı
 * için kenarlar tırtıklı, hiyerarşi yok ve her ekran farklı görünüyordu.
 * Burada tek yerde tanımlı:
 *   - yuvarlatılmış panel (1px kenarlıkla, keskin),
 *   - tipografi ölçeği,
 *   - GitHub / MediaFire / aksiyon ikonları (harici dosya gerektirmez).
 *
 * İkonlar `Shape` ile çiziliyor: hiçbir PNG gerekmiyor, her boyutta keskin.
 */
class FeUI
{
	// ── palet (koyu, nötr, tek vurgu rengi) ──
	public static inline var BG:Int = 0xFF08080B;
	public static inline var BG_SOFT:Int = 0xFF0D0D11;
	public static inline var PANEL:Int = 0xFF101014;
	public static inline var PANEL_2:Int = 0xFF16161C;
	public static inline var PANEL_3:Int = 0xFF1D1D25;
	public static inline var BORDER:Int = 0xFF26262E;
	public static inline var BORDER_SOFT:Int = 0xFF1B1B22;
	public static inline var TEXT:Int = 0xFFF2F2F7;
	public static inline var MUTED:Int = 0xFF9A9AA8;
	public static inline var FAINT:Int = 0xFF5F5F6D;
	public static inline var ACCENT:Int = 0xFF7C5CFF;
	public static inline var ACCENT_SOFT:Int = 0xFF2A2350;
	public static inline var OK:Int = 0xFF22D3A6;
	public static inline var OK_SOFT:Int = 0xFF10352D;
	public static inline var WARN:Int = 0xFFF5A524;
	public static inline var DANGER:Int = 0xFFEF4444;
	public static inline var DANGER_SOFT:Int = 0xFF3A1D22;

	// ── tipografi ──
	public static inline var FS_EYEBROW:Int = 11;
	public static inline var FS_SMALL:Int = 12;
	public static inline var FS_BODY:Int = 14;
	public static inline var FS_TITLE:Int = 22;
	public static inline var FS_BIG:Int = 34;
	public static inline var FS_HUGE:Int = 46;

	/**
	 * Yuvarlatılmış panel: önce kenarlık rengiyle dolu yuvarlak köşeli dikdörtgen,
	 * içine 1px içeri kaydırılmış dolgu. Böylece kenar tam 1px ve keskin kalır.
	 */
	public static function panel(x:Float, y:Float, w:Float, h:Float, fill:Int, ?border:Int = 0, ?radius:Int = 12):FlxSprite
	{
		var bmd:BitmapData = panelBitmap(w, h, fill, border, radius);
		var spr:FlxSprite = new FlxSprite(x, y);
		spr.pixels = bmd;
		spr.antialiasing = true;
		spr.scrollFactor.set();
		return spr;
	}

	public static function panelBitmap(w:Float, h:Float, fill:Int, ?border:Int = 0, ?radius:Int = 12):BitmapData
	{
		var wi:Int = Std.int(Math.max(1, w));
		var hi:Int = Std.int(Math.max(1, h));
		var bmd:BitmapData = new BitmapData(wi, hi, true, 0x00000000);
		var sh:Shape = new Shape();

		var hasBorder:Bool = border != 0;
		if (hasBorder)
		{
			sh.graphics.beginFill(border, 1);
			if (radius > 0) sh.graphics.drawRoundRect(0, 0, wi, hi, radius * 2, radius * 2);
			else sh.graphics.drawRect(0, 0, wi, hi);
			sh.graphics.endFill();
		}

		var inset:Int = hasBorder ? 1 : 0;
		var r2:Int = radius > 1 ? (radius - 1) * 2 : 0;
		sh.graphics.beginFill(fill, 1);
		if (r2 > 0) sh.graphics.drawRoundRect(inset, inset, wi - inset * 2, hi - inset * 2, r2, r2);
		else sh.graphics.drawRect(inset, inset, wi - inset * 2, hi - inset * 2);
		sh.graphics.endFill();

		bmd.draw(sh);
		return bmd;
	}

	/** Panelin dolgusunu/kenarını yeniden çizer (hover/aktif durumları için). */
	public static function repaint(spr:FlxSprite, fill:Int, ?border:Int = 0, ?radius:Int = 12):Void
	{
		if (spr == null)
			return;
		spr.pixels = panelBitmap(spr.width, spr.height, fill, border, radius);
	}

	public static function label(x:Float, y:Float, w:Float, text:String, size:Int, ?color:Int = 0xFFF2F2F7, ?align:String = "left"):FlxText
	{
		var t:FlxText = new FlxText(x, y, w, text, size);
		var a:FlxTextAlign = LEFT;
		if (align == "center") a = CENTER;
		else if (align == "right") a = RIGHT;
		t.setFormat(Paths.font('vcr.ttf'), size, color, a);
		t.antialiasing = true;
		t.scrollFactor.set();
		return t;
	}

	/** Bölüm başlığı: küçük, aralıklı, soluk üst yazı. */
	public static function eyebrow(x:Float, y:Float, w:Float, text:String, ?color:Int = 0xFF5F5F6D, ?align:String = "left"):FlxText
	{
		return label(x, y, w, text.toUpperCase(), FS_EYEBROW, color, align);
	}

	public static function divider(x:Float, y:Float, w:Float, ?color:Int = 0xFF1B1B22):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).makeGraphic(Std.int(Math.max(1, w)), 1, color);
		spr.scrollFactor.set();
		return spr;
	}

	// ── ikonlar (vektör, harici dosya yok) ──

	/**
	 * kind: "github" | "mediafire" | "bolt" | "wrench" | "check" | "download" | "alert"
	 * @param bg  ikonun içinde "oyulacak" renk (göz/flame içi). Panel rengi verilmeli.
	 */
	public static function icon(kind:String, size:Int, ?color:Int = 0xFFF2F2F7, ?bg:Int = 0xFF16161C):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(0, 0);
		spr.pixels = iconBitmap(kind, size, color, bg);
		spr.antialiasing = true;
		spr.scrollFactor.set();
		return spr;
	}

	/** İkonu BitmapData olarak üretir (sprite oluşturmadan). */
	public static function iconBitmap(kind:String, size:Int, ?color:Int = 0xFFF2F2F7, ?bg:Int = 0xFF16161C):BitmapData
	{
		var s:Float = size;
		var bmd:BitmapData = new BitmapData(size, size, true, 0x00000000);
		var sh:Shape = new Shape();
		var g = sh.graphics;

		switch (kind)
		{
			case "github":
				// kafa (daire) + iki kulak + gövde = octocat silueti yaklaşımı
				g.beginFill(color);
				g.drawCircle(s * 0.5, s * 0.46, s * 0.27);
				// kulaklar
				g.moveTo(s * 0.30, s * 0.28);
				g.lineTo(s * 0.24, s * 0.10);
				g.lineTo(s * 0.44, s * 0.22);
				g.lineTo(s * 0.30, s * 0.28);
				g.moveTo(s * 0.70, s * 0.28);
				g.lineTo(s * 0.76, s * 0.10);
				g.lineTo(s * 0.56, s * 0.22);
				g.lineTo(s * 0.70, s * 0.28);
				// gövde (kuyruk)
				g.moveTo(s * 0.24, s * 0.62);
				g.lineTo(s * 0.42, s * 0.58);
				g.lineTo(s * 0.58, s * 0.58);
				g.lineTo(s * 0.76, s * 0.62);
				g.lineTo(s * 0.72, s * 0.82);
				g.lineTo(s * 0.50, s * 0.92);
				g.lineTo(s * 0.28, s * 0.82);
				g.lineTo(s * 0.24, s * 0.62);
				g.endFill();
				// gözler (oyulur)
				g.beginFill(bg);
				g.drawRect(s * 0.38, s * 0.44, s * 0.07, s * 0.07);
				g.drawRect(s * 0.55, s * 0.44, s * 0.07, s * 0.07);
				g.endFill();

			case "mediafire":
				// alev: iki tepe + yuvarlak gövde, içi oyulur
				g.beginFill(color);
				g.moveTo(s * 0.50, s * 0.08);
				g.curveTo(s * 0.78, s * 0.34, s * 0.74, s * 0.55);
				g.curveTo(s * 0.90, s * 0.72, s * 0.70, s * 0.88);
				g.lineTo(s * 0.30, s * 0.88);
				g.curveTo(s * 0.10, s * 0.72, s * 0.26, s * 0.55);
				g.curveTo(s * 0.32, s * 0.36, s * 0.50, s * 0.08);
				g.endFill();
				// iç alev (oyulur)
				g.beginFill(bg);
				g.moveTo(s * 0.50, s * 0.36);
				g.curveTo(s * 0.64, s * 0.56, s * 0.58, s * 0.70);
				g.lineTo(s * 0.42, s * 0.70);
				g.curveTo(s * 0.36, s * 0.56, s * 0.50, s * 0.36);
				g.endFill();

			case "bolt":
				g.beginFill(color);
				g.moveTo(s * 0.58, s * 0.06);
				g.lineTo(s * 0.24, s * 0.56);
				g.lineTo(s * 0.46, s * 0.56);
				g.lineTo(s * 0.38, s * 0.94);
				g.lineTo(s * 0.76, s * 0.42);
				g.lineTo(s * 0.52, s * 0.42);
				g.lineTo(s * 0.58, s * 0.06);
				g.endFill();

			case "wrench":
				g.beginFill(color);
				g.drawCircle(s * 0.66, s * 0.32, s * 0.18);
				g.moveTo(s * 0.26, s * 0.72);
				g.lineTo(s * 0.56, s * 0.42);
				g.lineTo(s * 0.66, s * 0.52);
				g.lineTo(s * 0.36, s * 0.82);
				g.lineTo(s * 0.20, s * 0.88);
				g.lineTo(s * 0.18, s * 0.70);
				g.lineTo(s * 0.26, s * 0.72);
				g.endFill();
				g.beginFill(bg);
				g.drawCircle(s * 0.68, s * 0.30, s * 0.08);
				g.endFill();

			case "check":
				g.beginFill(color);
				g.moveTo(s * 0.20, s * 0.52);
				g.lineTo(s * 0.40, s * 0.72);
				g.lineTo(s * 0.82, s * 0.24);
				g.lineTo(s * 0.72, s * 0.16);
				g.lineTo(s * 0.40, s * 0.54);
				g.lineTo(s * 0.30, s * 0.44);
				g.endFill();

			case "download":
				g.beginFill(color);
				g.drawRect(s * 0.44, s * 0.10, s * 0.12, s * 0.42);
				g.moveTo(s * 0.24, s * 0.40);
				g.lineTo(s * 0.50, s * 0.68);
				g.lineTo(s * 0.76, s * 0.40);
				g.lineTo(s * 0.64, s * 0.32);
				g.lineTo(s * 0.50, s * 0.48);
				g.lineTo(s * 0.36, s * 0.32);
				g.endFill();
				g.drawRect(s * 0.22, s * 0.78, s * 0.56, s * 0.12);
				g.endFill();

			case "alert":
				g.beginFill(color);
				g.drawRect(s * 0.44, s * 0.14, s * 0.12, s * 0.44);
				g.drawRect(s * 0.44, s * 0.68, s * 0.12, s * 0.12);
				g.endFill();

			default:
				g.beginFill(color);
				g.drawRect(s * 0.15, s * 0.15, s * 0.70, s * 0.70);
				g.endFill();
		}

		bmd.draw(sh);
		return bmd;
	}

	/** Çip + ikon birleşik bitmap (rozet olarak kullanılır). */
	public static function iconChipBitmap(kind:String, size:Int, chipColor:Int, ?iconColor:Int = 0xFFF2F2F7, ?radius:Int = 10):BitmapData
	{
		var bmd:BitmapData = panelBitmap(size, size, chipColor, 0, radius);
		var inner:Int = Std.int(size * 0.58);
		var ic:BitmapData = iconBitmap(kind, inner, iconColor, chipColor);
		var m:Matrix = new Matrix();
		m.tx = (size - inner) / 2;
		m.ty = (size - inner) / 2;
		bmd.draw(ic, m);
		ic.dispose();
		return bmd;
	}

	/** İkonu yuvarlak/karesel bir "çip" içine oturtur (GitHub/MediaFire rozetleri). */
	public static function iconChip(kind:String, size:Int, chipColor:Int, ?iconColor:Int = 0xFFF2F2F7, ?radius:Int = 10):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(0, 0);
		spr.pixels = iconChipBitmap(kind, size, chipColor, iconColor, radius);
		spr.antialiasing = true;
		spr.scrollFactor.set();
		return spr;
	}

	/** 0..1 arası ince ilerleme çubuğu dolgusu. */
	public static function barFill(w:Float, h:Float, color:Int, ?radius:Int = 6):FlxSprite
	{
		var wi:Int = Std.int(Math.max(1, w));
		var spr:FlxSprite = panel(0, 0, wi, h, color, 0, radius);
		return spr;
	}

	public static function fmtMB(mb:Float):String
	{
		if (mb >= 100) return '${Math.round(mb)}';
		if (mb >= 10) return '${Math.round(mb * 10) / 10}';
		return '${Math.round(mb * 100) / 100}';
	}

	public static function fmtSpeed(bytesPerSec:Float):String
	{
		if (bytesPerSec <= 0) return '';
		if (bytesPerSec >= 1024 * 1024) return '${fmtMB(bytesPerSec / (1024 * 1024))} MB/s';
		return '${Math.round(bytesPerSec / 1024)} KB/s';
	}

	public static function fmtSeconds(sec:Float):String
	{
		if (sec <= 0 || sec > 360000) return '';
		var s:Int = Math.round(sec);
		if (s < 60) return '${s} sn';
		var m:Int = Std.int(s / 60);
		var r:Int = s % 60;
		if (m < 60) return '${m} dk ${r} sn';
		return '${Std.int(m / 60)} sa ${m % 60} dk';
	}

	/** "github.com/..." / "mediafire.com/..." → "github" | "mediafire" | "" */
	public static function sourceOf(url:String):String
	{
		if (url == null) return "";
		var u:String = url.toLowerCase();
		if (u.indexOf("github") != -1) return "github";
		if (u.indexOf("mediafire") != -1) return "mediafire";
		return "";
	}

	public static function sourceLabel(kind:String):String
	{
		return switch (kind)
		{
			case "github": "GitHub";
			case "mediafire": "MediaFire";
			default: "Bağlantı";
		}
	}

	public static function sourceChipColor(kind:String):Int
	{
		return switch (kind)
		{
			case "github": 0xFF1F2430;
			case "mediafire": 0xFF12233A;
			default: 0xFF1B1B22;
		}
	}
}
