package states;

import flixel.FlxObject;
import flixel.effects.FlxFlicker;
import lime.app.Application;
import states.editors.MasterEditorMenu;
import options.OptionsState;

import backend.update.UpdateChecker;
#if GAMEPLAY_PROFILER
import backend.GameplayProfiler;
#end

enum MainMenuColumn {
	LEFT;
	CENTER;
	RIGHT;
}

class MainMenuState extends MusicBeatState
{
	public static var psychEngineVersion:String = UpdateConfig.CURRENT_ENGINE_VERSION; // This is also used for Discord RPC
	public static var curSelected:Int = 0;
	public static var curColumn:MainMenuColumn = CENTER;
	var allowMouse:Bool = true; //Turn this off to block mouse movement in menus

	var menuItems:FlxTypedGroup<FlxSprite>;
	var leftItem:FlxSprite;
	var rightItem:FlxSprite;

	var optionShit:Array<String> = [
		'library',
		'story_mode',
		'freeplay',
		#if MODS_ALLOWED 'mods', #end
		'gallery',
		'credits'
	];

	var leftOption:String = #if ACHIEVEMENTS_ALLOWED 'achievements' #else null #end;
	var rightOption:String = 'options';

	var magenta:FlxSprite;
	var camFollow:FlxObject;
	var bottomBarHeight:Int = 56;

	#if FURTHER_ONLINE
	#end
	var updateWarningHandled:Bool = false;

	function tryShowUpdateWarning():Void
	{
		if (updateWarningHandled) return;
		if (!backend.update.ReleaseChecker.checked)
		{
			return;
		}

		updateWarningHandled = true;

		if (showOutdatedWarning && ClientPrefs.data.checkForUpdates && backend.update.ReleaseChecker.hasUpdate) {
			persistentUpdate = false;
			showOutdatedWarning = false;
			openSubState(new substates.OutdatedSubState());
		}
	}

	var modpackBadge:FlxSprite;
	var modpackBadgeText:FlxText;
	var modpackBadgeShown:Bool = false;
	var modpackBadgeDone:Bool = false;
	var modpackBadgeTimer:Float = 0;
	var modpackBadgeIdleTimer:Float = 0;
	var modpackBadgeFinalX:Float = 0;
	var modpackBadgeFinalY:Float = 0;

	static var showOutdatedWarning:Bool = true;
	override function create()
	{
		#if GAMEPLAY_PROFILER
		var menuCreateStart:Float = GameplayProfiler.start();
		#end
		super.create();

		#if MODS_ALLOWED
		Mods.pushGlobalMods();
		#end
		Mods.loadTopMod();
		if (FlxG.sound.music == null)
		{
			var menuMusic:String = TitleState.getMenuMusicName();
			if (menuMusic != null)
				FlxG.sound.playMusic(Paths.music(menuMusic), 0);
		}

		#if DISCORD_ALLOWED
		DiscordClient.changePresence("In the Menus", null);
		#end

		persistentUpdate = persistentDraw = true;

		var yScroll:Float = 0.25;
		var bg:FlxSprite = new FlxSprite(-80).loadGraphic(Paths.image('menuBG'));
		bg.antialiasing = ClientPrefs.data.antialiasing;
		bg.scrollFactor.set(0, yScroll);
		bg.setGraphicSize(Std.int(bg.width * 1.175));
		bg.updateHitbox();
		bg.screenCenter();
		add(bg);

		camFollow = new FlxObject(0, 0, 1, 1);
		add(camFollow);

		magenta = new FlxSprite(-80).loadGraphic(Paths.image('menuDesat'));
		magenta.antialiasing = ClientPrefs.data.antialiasing;
		magenta.scrollFactor.set(0, yScroll);
		magenta.setGraphicSize(Std.int(magenta.width * 1.175));
		magenta.updateHitbox();
		magenta.screenCenter();
		magenta.visible = false;
		magenta.color = 0xFFfd719b;
		add(magenta);

		menuItems = new FlxTypedGroup<FlxSprite>();
		add(menuItems);

		// Faz 3: Custom Menus — mevcut butonların ALTINA eklenir (istenen davranış)
		#if GAMEPLAY_PROFILER
		var customMenuScanStart:Float = GameplayProfiler.start();
		#end
		backend.further.CustomMenuManager.rescan();
		#if GAMEPLAY_PROFILER
		GameplayProfiler.reportOnce("MainMenu.customMenuScan", customMenuScanStart);
		#end
		for (m in backend.further.CustomMenuManager.menus)
			optionShit.push('custom_' + m.id);

		// 6+ öğede hepsi ekrana sığsın diye dinamik aralık (eski formülle ~birebir)
		var nItems:Int = optionShit.length;
		var spacing:Float = nItems > 0 ? Math.min(140.0, FlxG.height / nItems) : 140.0;
		var menuTop:Float = (FlxG.height - nItems * spacing) / 2;
		for (num => option in optionShit)
		{
			var y:Float = menuTop + num * spacing;
			var item:FlxSprite = createMenuItem(option, 0, y);
			// The selected atlas frames can be taller than idle frames (up to 200px).
			// Fit each item to its vertical slot so six menu entries don't overlap.
			var maxFrameHeight:Float = getMenuItemMaxFrameHeight(item, 'selected');
			var fitScale:Float = Math.min(1, Math.max(0.1, (spacing - 2) / maxFrameHeight));
			item.scale.set(fitScale, fitScale);
			item.updateHitbox();
			item.screenCenter(X);
		}

		if (leftOption != null)
			leftItem = createMenuItem(leftOption, 60, 490);
		if (rightOption != null)
		{
			rightItem = createMenuItem(rightOption, FlxG.width - 60, 490);
			rightItem.x -= rightItem.width;
		}



		var psychVer:FlxText = new FlxText(12, FlxG.height - 44, 0, "Further Engine v" + psychEngineVersion, 12);
		psychVer.scrollFactor.set();
		psychVer.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		add(psychVer);
		var fnfVer:FlxText = new FlxText(12, FlxG.height - 24, 0, "Friday Night Funkin' v" + Application.current.meta.get('version'), 12);
		fnfVer.scrollFactor.set();
		fnfVer.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		add(fnfVer);
		changeItem();

		#if ACHIEVEMENTS_ALLOWED
		if (!Achievements.isUnlocked('pet')) {
			Achievements.unlock('pet');
		}
		// Unlocks "Freaky on a Friday Night" achievement if it's a Friday and between 18:00 PM and 23:59 PM
		var leDate = Date.now();
		if (leDate.getDay() == 5 && leDate.getHours() >= 18)
			Achievements.unlock('friday_night_play');

		#if MODS_ALLOWED
		Achievements.reloadList();
		#end
		#end
		
		tryShowUpdateWarning();

		FlxG.camera.follow(camFollow, null, 0.15);

		var profileBox = new objects.ProfileBox(FlxG.width - 290, 10);
		profileBox.scrollFactor.set();
		add(profileBox);
		objects.SafeModeBadge.addTo(this);
		

		
		addTouchPad('NONE', 'E');

		// İlk: cache'de zaten pending varsa hemen göster, yoksa delta dahil tam kontrol et
		if (UpdateChecker.instance.hasPendingModpackUpdates)
			setupModpackBadge();
		else
			UpdateChecker.instance.checkAllUpdatesIncludingDelta(function(pending:Bool) {
				if (pending) setupModpackBadge();
			});
		#if GAMEPLAY_PROFILER
		GameplayProfiler.reportOnce("MainMenu.create", menuCreateStart);
		#end
	}

	function setupModpackBadge():Void
	{
		modpackBadgeShown = false;
		modpackBadgeDone = false;
		modpackBadgeTimer = 0;
		modpackBadgeIdleTimer = 0;

		var modsIndex:Int = optionShit.indexOf('mods');
		if (modsIndex < 0 || modsIndex >= menuItems.members.length) return;
		var modsItem:FlxSprite = menuItems.members[modsIndex];
		if (modsItem == null) return;

		if (modpackBadge == null)
		{
			modpackBadge = new FlxSprite();
			try
			{
				// Ünlem görseli: assets/shared/images/mainmenu/modsUpdateBadge.png  — sen koyacaksın, yoksa turuncu fallback
			try { modpackBadge.loadGraphic(Paths.image('mainmenu/modsUpdateBadge')); } catch (_:Dynamic) {
				try { modpackBadge.loadGraphic(Paths.image('other/modsUpdateBadge')); } catch (_:Dynamic) {
					modpackBadge.loadGraphic(Paths.image('other/inter'));
				}
			}
			}
			catch (e:Dynamic)
			{
				modpackBadge.makeGraphic(44, 44, 0xFFF59E0B);
			}
			modpackBadge.scrollFactor.set();
			modpackBadge.antialiasing = ClientPrefs.data.antialiasing;
			add(modpackBadge);
		}

		modpackBadge.setGraphicSize(44, 44);
		modpackBadge.updateHitbox();
		modpackBadge.alpha = 1;

		modpackBadge.x = modsItem.x + modsItem.width / 2 - modpackBadge.width / 2;
		modpackBadge.y = modsItem.y + modsItem.height + 8;
		modpackBadge.visible = false;

		if (modpackBadgeText == null)
		{
			modpackBadgeText = new FlxText(0, 0, 240, "MODPACK GÜNCELLEMESİ VAR", 13);
			modpackBadgeText.setFormat(Paths.font("vcr.ttf"), 13, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			modpackBadgeText.borderSize = 1.5;
			modpackBadgeText.scrollFactor.set();
			add(modpackBadgeText);
		}

		modpackBadgeText.alpha = 1;
		modpackBadgeText.visible = false;
		modpackBadgeText.x = modpackBadge.x + (modpackBadge.width - modpackBadgeText.width) / 2;
		modpackBadgeText.y = modpackBadge.y + modpackBadge.height + 4;
	}

	function showModpackBadge():Void
	{
		if (modpackBadge == null || modpackBadgeShown) return;

		modpackBadgeShown = true;
		modpackBadge.visible = true;
		modpackBadgeText.visible = true;

		modpackBadgeFinalX = modpackBadge.x;
		modpackBadgeFinalY = modpackBadge.y + 18;

		modpackBadge.y = modpackBadgeFinalY + 30;
		FlxTween.tween(modpackBadge, {y: modpackBadgeFinalY}, 0.3, {ease: FlxEase.backOut});

		var swingAmount:Float = 16;
		FlxTween.tween(modpackBadge, {x: modpackBadgeFinalX + swingAmount}, 0.14, {ease: FlxEase.quadInOut, startDelay: 0.35});
		FlxTween.tween(modpackBadge, {x: modpackBadgeFinalX - swingAmount}, 0.14, {ease: FlxEase.quadInOut, startDelay: 0.49});
		FlxTween.tween(modpackBadge, {x: modpackBadgeFinalX + swingAmount * 0.6}, 0.14, {ease: FlxEase.quadInOut, startDelay: 0.63});
		FlxTween.tween(modpackBadge, {x: modpackBadgeFinalX}, 0.14, {ease: FlxEase.quadInOut, startDelay: 0.77});

		modpackBadgeText.x = modpackBadgeFinalX + (modpackBadge.width - modpackBadgeText.width) / 2;
		modpackBadgeText.y = modpackBadgeFinalY + modpackBadge.height + 4;
		FlxTween.tween(modpackBadgeText, {y: modpackBadgeText.y}, 0.4, {ease: FlxEase.backOut, startDelay: 0.91});
	}

	function createMenuItem(name:String, x:Float, y:Float):FlxSprite
	{
		var menuItem:FlxSprite = new FlxSprite(x, y);
		if (StringTools.startsWith(name, 'custom_') && !Paths.fileExists('images/mainmenu/menu_$name.png', openfl.utils.AssetType.IMAGE))
			menuItem.frames = objects.MenuTextFrames.make(name, backend.further.CustomMenuManager.labelFor(name.substr(7)));
		else
			menuItem.frames = Paths.getSparrowAtlas('mainmenu/menu_$name');
		menuItem.animation.addByPrefix('idle', '$name idle', 24, true);
		menuItem.animation.addByPrefix('selected', '$name selected', 24, true);
		menuItem.animation.play('idle');
		menuItem.updateHitbox();
		
		menuItem.antialiasing = ClientPrefs.data.antialiasing;
		menuItem.scrollFactor.set();
		menuItems.add(menuItem);
		return menuItem;
	}

	function getMenuItemMaxFrameHeight(item:FlxSprite, animationName:String):Float
	{
		var maxHeight:Float = item != null ? item.frameHeight : 0;
		if (item == null || item.frames == null) return maxHeight;

		var animation = item.animation.getByName(animationName);
		if (animation == null) return maxHeight;

		for (frameIndex in animation.frames)
		{
			if (frameIndex < 0 || frameIndex >= item.frames.frames.length) continue;
			var frame = item.frames.frames[frameIndex];
			if (frame != null && frame.sourceSize != null)
				maxHeight = Math.max(maxHeight, frame.sourceSize.y);
		}

		return maxHeight > 0 ? maxHeight : 1;
	}

	var selectedSomethin:Bool = false;

	var timeNotMoving:Float = 0;
	override function update(elapsed:Float)
	{
		if (!updateWarningHandled)
			tryShowUpdateWarning();
		if (modpackBadge != null && !modpackBadgeDone)
		{
			if (!modpackBadgeShown)
			{
				modpackBadgeTimer += elapsed;
				if (modpackBadgeTimer >= 0.6)
					showModpackBadge();
			}
			else
			{
				modpackBadgeTimer += elapsed;

				if (modpackBadgeTimer >= 1.0)
				{
					modpackBadgeIdleTimer += elapsed;
					modpackBadge.y = modpackBadgeFinalY + Math.sin(modpackBadgeIdleTimer * 3) * 5;
				}

				// Kalıcı ünlem — 5sn sonra kaybolma kaldırıldı, güncelleme yapılana kadar nabız atar
			}
		}

		if (FlxG.sound.music != null && FlxG.sound.music.volume < 0.8)
			FlxG.sound.music.volume = Math.min(FlxG.sound.music.volume + 0.5 * elapsed, 0.8);

		if (!selectedSomethin)
		{
			if (controls.UI_UP_P)
				changeItem(-1);

			if (controls.UI_DOWN_P)
				changeItem(1);

			var allowMouse:Bool = allowMouse;
			if (allowMouse && ((FlxG.mouse.deltaScreenX != 0 && FlxG.mouse.deltaScreenY != 0) || FlxG.mouse.justPressed)) //FlxG.mouse.deltaScreenX/Y checks is more accurate than FlxG.mouse.justMoved
			{
				allowMouse = false;
				FlxG.mouse.visible = true;
				timeNotMoving = 0;

				var selectedItem:FlxSprite;
				switch(curColumn)
				{
					case CENTER:
						selectedItem = menuItems.members[curSelected];
					case LEFT:
						selectedItem = leftItem;
					case RIGHT:
						selectedItem = rightItem;
				}

				if(leftItem != null && FlxG.mouse.overlaps(leftItem))
				{
					allowMouse = true;
					if(selectedItem != leftItem)
					{
						curColumn = LEFT;
						changeItem();
					}
				}
				else if(rightItem != null && FlxG.mouse.overlaps(rightItem))
				{
					allowMouse = true;
					if(selectedItem != rightItem)
					{
						curColumn = RIGHT;
						changeItem();
					}
				}
				else
				{
					var dist:Float = -1;
					var distItem:Int = -1;
					for (i in 0...optionShit.length)
					{
						var memb:FlxSprite = menuItems.members[i];
						if(FlxG.mouse.overlaps(memb))
						{
							var distance:Float = Math.sqrt(Math.pow(memb.getGraphicMidpoint().x - FlxG.mouse.screenX, 2) + Math.pow(memb.getGraphicMidpoint().y - FlxG.mouse.screenY, 2));
							if (dist < 0 || distance < dist)
							{
								dist = distance;
								distItem = i;
								allowMouse = true;
							}
						}
					}

					if(distItem != -1 && selectedItem != menuItems.members[distItem])
					{
						curColumn = CENTER;
						curSelected = distItem;
						changeItem();
					}
				}
			}
			else
			{
				timeNotMoving += elapsed;
				if(timeNotMoving > 2) FlxG.mouse.visible = false;
			}

			switch(curColumn)
			{
				case CENTER:
					if(controls.UI_LEFT_P && leftOption != null)
					{
						curColumn = LEFT;
						changeItem();
					}
					else if(controls.UI_RIGHT_P && rightOption != null)
					{
						curColumn = RIGHT;
						changeItem();
					}

				case LEFT:
					if(controls.UI_RIGHT_P)
					{
						curColumn = CENTER;
						changeItem();
					}

				case RIGHT:
					if(controls.UI_LEFT_P)
					{
						curColumn = CENTER;
						changeItem();
					}
			}

			if (controls.BACK)
			{
				selectedSomethin = true;
				FlxG.mouse.visible = false;
				FlxG.sound.play(Paths.sound('cancelMenu'));
				MusicBeatState.switchState(new TitleState());
			}

			if (controls.ACCEPT || (FlxG.mouse.overlaps(menuItems, FlxG.camera) && FlxG.mouse.justPressed && allowMouse))
			{
				FlxG.sound.play(Paths.sound('confirmMenu'));
				selectedSomethin = true;
				FlxG.mouse.visible = false;

				if (ClientPrefs.data.flashing)
					FlxFlicker.flicker(magenta, 1.1, 0.15, false);

				var item:FlxSprite;
				var option:String;
				switch(curColumn)
				{
					case CENTER:
						option = optionShit[curSelected];
						item = menuItems.members[curSelected];

					case LEFT:
						option = leftOption;
						item = leftItem;

					case RIGHT:
						option = rightOption;
						item = rightItem;
				}

				FlxFlicker.flicker(item, 1, 0.06, false, false, function(flick:FlxFlicker)
				{
						switch (option)
					{
						case 'library':
							MusicBeatState.switchState(new states.further.FurtherLibraryState());
						case 'story_mode':
							MenuStyleRouter.goToStoryMode();
						case 'freeplay':
							MenuStyleRouter.goToFreeplay();
						#if MODS_ALLOWED
						case 'mods':
							MenuStyleRouter.goToMods();
						#end

						#if ACHIEVEMENTS_ALLOWED
						case 'achievements':
							MusicBeatState.switchState(new AchievementsMenuState());
						#end

						case 'credits':
							MenuStyleRouter.goToCredits();
						case 'options':
							MenuStyleRouter.goToOptions();
							OptionsState.onPlayState = false;
							if (PlayState.SONG != null)
							{
								PlayState.SONG.arrowSkin = null;
								PlayState.SONG.splashSkin = null;
								PlayState.stageUI = 'normal';
							}
						case 'gallery':
							MusicBeatState.switchState(new GalleryState());
						case 'donate':
							CoolUtil.browserLoad('https://ninja-muffin24.itch.io/funkin');
							selectedSomethin = false;
							item.visible = true;
						default:
							if (option != null && StringTools.startsWith(option, 'custom_'))
							{
								if (!backend.further.CustomMenuManager.open(option.substr(7)))
								{
									selectedSomethin = false;
									item.visible = true;
								}
							}
							else
							{
								trace('Menu Item ${option} doesn\'t do anything');
								selectedSomethin = false;
								item.visible = true;
							}
					}
				});
				
				for (memb in menuItems)
				{
					if(memb == item)
						continue;

					FlxTween.tween(memb, {alpha: 0}, 0.4, {ease: FlxEase.quadOut});
				}
			}
			else if (controls.justPressed('debug_1') || touchPad.buttonE.justPressed)
			{
				selectedSomethin = true;
				FlxG.mouse.visible = false;
				MusicBeatState.switchState(new MasterEditorMenu());
			}
		}

		#if FURTHER_ONLINE
		if (!selectedSomethin)
		{
			if (FlxG.keys.justPressed.O)
			{
				selectedSomethin = true;
				FlxG.mouse.visible = false;
				FlxG.sound.play(Paths.sound('confirmMenu'));
				MusicBeatState.switchState(new online.states.OnlineMenuState());
				return;
			}
		}
		#end

		super.update(elapsed);
	}

	function changeItem(change:Int = 0)
	{
		if(change != 0) curColumn = CENTER;
		curSelected = FlxMath.wrap(curSelected + change, 0, optionShit.length - 1);
		FlxG.sound.play(Paths.sound('scrollMenu'));

		for (item in menuItems)
		{
			item.animation.play('idle');
			item.centerOffsets();
		}

		var selectedItem:FlxSprite;
		switch(curColumn)
		{
			case CENTER:
				selectedItem = menuItems.members[curSelected];
			case LEFT:
				selectedItem = leftItem;
			case RIGHT:
				selectedItem = rightItem;
		}
		selectedItem.animation.play('selected');
		selectedItem.centerOffsets();
		camFollow.y = selectedItem.getGraphicMidpoint().y;
	}
}

class MainMenuButton extends FlxSprite
{
	public var listPositionOffset:Float = 0;

	public var action:Dynamic = null;
	public var sortOrder:Float = 0;
	public var transition:Dynamic = {
		instant: false,
		sound: null,
		stopMusic: false
	};

	public var source:String = null;

	public function new(params:Dynamic)
	{
		super();

		if(params.sort != null)
			sortOrder = params.sort;

		if(params.action != null)
			action = params.action;

		if(params.transition != null)
		{
			if(params.transition.instant != null) transition.instant = params.transition.instant;
			if(params.transition.sound != null) transition.sound = params.transition.sound;
			if(params.transition.stopMusic != null) transition.stopMusic = params.transition.stopMusic;
		}

		frames = Paths.getSparrowAtlas(params.graphic);
		animation.addByPrefix("idle", "idle", 24);
		animation.addByPrefix("selected", "selected", 24);
		animation.play("idle");

		antialiasing = ClientPrefs.data.antialiasing;
	}
}
