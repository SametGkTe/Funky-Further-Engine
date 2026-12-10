package substates;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.tweens.FlxTween;
import flixel.tweens.FlxEase;
import backend.MusicBeatSubstate;
import backend.ui.FeUI;

/**
 * İndirme yöntemi seçimi.
 *
 * Eski hâli: düz siyah kutu + iki renkli dikdörtgen, ikon yok, hiyerarşi yok.
 * Yeni hâli: Arena tarzı kart — üstte kaynak rozeti (GitHub / MediaFire ikonu),
 * altında iki seçenek kartı (ikon + başlık + açıklama + "önerilən" etiketi).
 *
 * Seçenek anlamları değişmedi: "auto" = oyun içinde indir+kur, "manual" = tarayıcı.
 */
class PickDownloadMethodSubState extends MusicBeatSubstate
{
	var packName:String;
	var onPick:String->Void;
	var source:String;
	var selected:Int = 0;

	var overlay:FlxSprite;
	var card:FlxSprite;
	var header:FlxText;
	var packText:FlxText;
	var titleText:FlxText;
	var hintText:FlxText;

	var sourceChip:FlxSprite;
	var sourceText:FlxText;

	var optA:FlxSprite;
	var optB:FlxSprite;
	var optAIcon:FlxSprite;
	var optBIcon:FlxSprite;
	var optATitle:FlxText;
	var optBTitle:FlxText;
	var optASub:FlxText;
	var optBSub:FlxText;
	var badge:FlxSprite;
	var badgeText:FlxText;

	var closed:Bool = false;

	static inline var CARD_W_MAX:Int = 720;
	static inline var CARD_H:Int = 424;
	static inline var PAD:Int = 28;

	public function new(packName:String, onPick:String->Void, ?source:String)
	{
		super();
		this.packName = packName;
		this.onPick = onPick;
		this.source = source == null ? "" : source;
	}

	override function create():Void
	{
		super.create();

		overlay = new FlxSprite(0, 0).makeGraphic(FlxG.width, FlxG.height, 0xFF000000);
		overlay.alpha = 0.72;
		overlay.scrollFactor.set();
		add(overlay);

		var cardW:Int = Std.int(Math.min(CARD_W_MAX, FlxG.width - 80));
		var cardX:Int = Std.int((FlxG.width - cardW) / 2);
		var cardY:Int = Std.int((FlxG.height - CARD_H) / 2);

		card = FeUI.panel(cardX, cardY, cardW, CARD_H, FeUI.PANEL, FeUI.BORDER, 16);
		card.alpha = 0;
		add(card);

		// ── üst satır: eyebrow + kaynak rozeti ──
		header = FeUI.eyebrow(cardX + PAD, cardY + 24, 300, "Modpack kurulumu", FeUI.FAINT);
		header.alpha = 0;
		add(header);

		if (source == "github" || source == "mediafire")
		{
			sourceChip = FeUI.iconChip(source, 26, FeUI.sourceChipColor(source), FeUI.TEXT, 8);
			sourceChip.x = cardX + cardW - PAD - 96;
			sourceChip.y = cardY + 20;
			sourceChip.alpha = 0;
			add(sourceChip);

			sourceText = FeUI.label(sourceChip.x + 34, cardY + 26, 90, FeUI.sourceLabel(source), FeUI.FS_SMALL, FeUI.MUTED);
			sourceText.alpha = 0;
			add(sourceText);
		}

		packText = FeUI.label(cardX + PAD, cardY + 44, cardW - PAD * 2, packName, FeUI.FS_TITLE, FeUI.TEXT);
		packText.alpha = 0;
		add(packText);

		var div:FlxSprite = FeUI.divider(cardX + PAD, cardY + 92, cardW - PAD * 2, FeUI.BORDER_SOFT);
		add(div);

		titleText = FeUI.label(cardX + PAD, cardY + 112, cardW - PAD * 2, "Nasıl indirmek istersin?", FeUI.FS_BODY, FeUI.MUTED);
		titleText.alpha = 0;
		add(titleText);

		// ── iki seçenek kartı ──
		var gap:Int = 16;
		var optW:Int = Std.int((cardW - PAD * 2 - gap) / 2);
		var optH:Int = 168;
		var optY:Int = cardY + 148;

		optA = FeUI.panel(cardX + PAD, optY, optW, optH, FeUI.PANEL_2, FeUI.BORDER_SOFT, 14);
		optA.alpha = 0;
		add(optA);

		optB = FeUI.panel(cardX + PAD + optW + gap, optY, optW, optH, FeUI.PANEL_2, FeUI.BORDER_SOFT, 14);
		optB.alpha = 0;
		add(optB);

		optAIcon = FeUI.iconChip("bolt", 44, FeUI.ACCENT_SOFT, FeUI.ACCENT, 12);
		optAIcon.x = optA.x + 24;
		optAIcon.y = optA.y + 24;
		optAIcon.alpha = 0;
		add(optAIcon);

		optBIcon = FeUI.iconChip("wrench", 44, FeUI.PANEL_3, FeUI.MUTED, 12);
		optBIcon.x = optB.x + 24;
		optBIcon.y = optB.y + 24;
		optBIcon.alpha = 0;
		add(optBIcon);

		optATitle = FeUI.label(optA.x + 24, optA.y + 84, optW - 48, "Otomatik", 20, FeUI.TEXT);
		optATitle.alpha = 0;
		add(optATitle);

		optBTitle = FeUI.label(optB.x + 24, optB.y + 84, optW - 48, "Manuel", 20, FeUI.TEXT);
		optBTitle.alpha = 0;
		add(optBTitle);

		optASub = FeUI.label(optA.x + 24, optA.y + 114, optW - 48, "Oyun içinde indirilir ve kurulur", FeUI.FS_SMALL, FeUI.FAINT);
		optASub.alpha = 0;
		add(optASub);

		optBSub = FeUI.label(optB.x + 24, optB.y + 114, optW - 48, "Tarayıcıda indirme sayfası açılır", FeUI.FS_SMALL, FeUI.FAINT);
		optBSub.alpha = 0;
		add(optBSub);

		// "önerilen" etiketi
		badge = FeUI.panel(optW - 96, 14, 82, 22, FeUI.ACCENT_SOFT, 0, 11);
		badge.x = optA.x + optW - 96;
		badge.y = optA.y + 14;
		badge.alpha = 0;
		add(badge);

		badgeText = FeUI.label(badge.x, badge.y + 5, badge.width, "ÖNERİLEN", 10, FeUI.ACCENT, "center");
		badgeText.alpha = 0;
		add(badgeText);

		hintText = FeUI.label(cardX + PAD, cardY + CARD_H - 40, cardW - PAD * 2,
			"[←/→] Seç    [ENTER] Onayla    [ESC] İptal", FeUI.FS_SMALL, FeUI.FAINT);
		hintText.alpha = 0;
		add(hintText);

		var targets:Array<FlxSprite> = [card, header, packText, titleText, optA, optB, optAIcon, optBIcon,
			optATitle, optBTitle, optASub, optBSub, badge, badgeText, hintText];
		if (sourceChip != null) targets.push(sourceChip);
		if (sourceText != null) targets.push(sourceText);

		for (t in targets)
			FlxTween.tween(t, {alpha: 1}, 0.18, {ease: FlxEase.quadOut});

		updateSelection();
	}

	function updateSelection():Void
	{
		var aSel:Bool = selected == 0;

		FeUI.repaint(optA, aSel ? 0xFF1A1730 : FeUI.PANEL_2, aSel ? FeUI.ACCENT : FeUI.BORDER_SOFT, 14);
		FeUI.repaint(optB, aSel ? FeUI.PANEL_2 : 0xFF1A1730, aSel ? FeUI.BORDER_SOFT : FeUI.ACCENT, 14);

		optATitle.color = aSel ? FeUI.TEXT : FeUI.MUTED;
		optBTitle.color = aSel ? FeUI.MUTED : FeUI.TEXT;
	}

	function confirm():Void
	{
		if (closed) return;
		closed = true;

		FlxG.sound.play(Paths.sound('confirmMenu'));
		var picked:String = selected == 0 ? "auto" : "manual";

		FlxTween.tween(card, {alpha: 0}, 0.12, {
			onComplete: function(_) {
				close();
				if (onPick != null) onPick(picked);
			}
		});
		if (overlay != null) FlxTween.tween(overlay, {alpha: 0}, 0.12);
	}

	function cancelOut():Void
	{
		if (closed) return;
		closed = true;
		FlxG.sound.play(Paths.sound('cancelMenu'));
		close();
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (closed) return;

		if (controls.UI_LEFT_P || controls.UI_RIGHT_P)
		{
			selected = selected == 0 ? 1 : 0;
			updateSelection();
			FlxG.sound.play(Paths.sound('scrollMenu'));
		}

		// fare ile seçim
		var overA:Bool = FlxG.mouse.overlaps(optA);
		var overB:Bool = FlxG.mouse.overlaps(optB);

		if (overA && selected != 0)
		{
			selected = 0;
			updateSelection();
		}
		else if (overB && selected != 1)
		{
			selected = 1;
			updateSelection();
		}

		if (FlxG.mouse.justPressed && (overA || overB))
		{
			confirm();
			return;
		}

		if (controls.ACCEPT)
		{
			confirm();
			return;
		}
		if (controls.BACK)
		{
			cancelOut();
			return;
		}
	}
}
