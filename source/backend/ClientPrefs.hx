package backend;

import flixel.util.FlxSave;
import flixel.input.keyboard.FlxKey;
import flixel.input.gamepad.FlxGamepadInputID;

import states.TitleState;

// Add a variable here and it will get automatically saved
@:structInit class SaveVariables {

	public var petwatermark:Bool = true;
	public var petloadingscreen:Bool = true;
	public var petwatermarklogo:String = 'Varsayılan';
	public var petloadingscreenimage:String = 'ONLINE';
	public var disableIntroVideo:Bool = false;
	public var menuMusic:String = 'Varsayılan';
	public var serverConnection:Bool = true;
	public var menuStyle:String = 'Orjinal';
	public var mobileControlType:String = "Buttons";
	public var hideServerConnectionWarning:Bool = false;

	
	public var vsliceFreeplayColors:Bool = true;
	public var vsliceResults:Bool = true;
	public var vsliceSpecialCards:Bool = true;
	public var vsliceSmoothBar:Bool = true;
	public var resultsAutoSkip:Int = 0;
	public var vibrationIntensity:Float = 1;
	public var loggingType:String = "None";
	public var vsliceLegacyBar:Bool = false;
	public var vsliceNaughtyness:Bool = #if mobile false #else true #end;
	public var vsliceForceNewTag:Bool = false;
	public var vibrating:Bool = false;
	public var lastFreeplayMod:String = '||bf';
	public var favSongIds:Array<String> = [];
	public var quickFreeplay:Bool = true;
	public var freeplayListing:String = 'original';
	public var freeplayHideOtherMods:Bool = false;
	public var freeplayCollapsedCategories:Array<String> = [];
	
	// Mobile and Mobile Controls Releated
	public var extraButtons:String = "NONE"; // mobile extra button option
	public var hitboxPos:Bool = true; // hitbox extra button position option
	public var dynamicColors:Bool = true; // yes cause its cool -Karim
	public var controlsAlpha:Float = FlxG.onMobile ? 0.6 : 0;
	public var screensaver:Bool = false;
	public var wideScreen:Bool = false;
	public var hitboxType:String = "Gradient";

	public var mobilePadAlpha:Float = #if mobile 0.6 #else 0 #end;
	public var hitboxAlpha:Float = #if mobile 0.7 #else 0 #end;
	public var hitboxMode:String = 'Normal (New)';
	public var extraKeys:Int = 0;
	public var touchScrollSens:Int = 100;
	public var hitboxLocation:String = 'Bottom';
	public var hitboxHint:Bool = false;
	public var showTouches:Bool = false;
	public var ogGameControls:Bool = false;
	public var pinnedNotes:Bool = false;
	public var pinnedHud:Bool = false;
	public var ogAutoPinDone:Bool = false;
	public var devMode:Bool = false;
	public var betaProgram:Bool = false;
	public var freeplayCache:Bool = #if desktop true #else false #end;
	// FURTHER PERF: dizin listesi önbelleği (backend/fs/DirCache). Kapatınca motor
	// her "dosya var mı?" sorusunu doğrudan diske sorar (harici depolamada ÇOK yavaş).
	public var fastFS:Bool = true;
	public var vSliceSpacing:Float = 0.1;
	public var vSliceCustomX:Bool = false;
	public var vSliceCustomZones:Bool = false;
	public var vSliceCustomWidth:Bool = false;
	public var vSliceButtonX:Array<Float> = [0.21875, 0.390625, 0.609375, 0.78125];
	public var vSliceButtonY:Array<Float> = [0.0, 0.0, 0.0, 0.0];
	public var vSliceButtonWidth:Array<Float> = [0.1171875, 0.1171875, 0.1171875, 0.1171875];
	public var vSliceButtonHeight:Array<Float> = [1.0, 1.0, 1.0, 1.0];
	public var mobileExtraKeyReturns:Array<String> = ['SHIFT', 'SPACE', 'Q', 'E'];
	public var volume_master:Float = 1.0;
	public var volume_music:Float  = 0.8;
	public var volume_inst:Float   = 1.0;
	public var volume_voices:Float = 1.0;
	public var volume_hitSfx:Float = 0.85;
	public var volume_ui:Float     = 0.9;
	public var volume_sfx:Float    = 1.0;
	public var volumeMuted:Bool    = false;

	// StartWizard
	public var setupWizardCompleted:Bool = false;
	#if android
	public var storageType:String = "EXTERNAL_PE";
	public var openDataFolder:Bool = false;
	#end
	public var popUpRating:Bool = true;
	public var vsync:Bool = false;
	public var perfProfile:String = 'balanced';
	public var gameOverVibration:Bool = false;
	public var fpsRework:Bool = false;
	public var mania:Int = 4;
	public var maniaLaneMode:String = 'auto'; // 'auto' | 'legacy' | 'sequential' (mania.ManiaLayout)
	
	public var downScroll:Bool = false;
	public var middleScroll:Bool = false;
	public var opponentStrums:Bool = true;
	public var showFPS:Bool = true;
	public var flashing:Bool = true;
	public var autoPause:Bool = true;
	public var antialiasing:Bool = true;
	public var noteSkin:String = 'Default';
	public var splashSkin:String = 'Psych';
	public var splashAlpha:Float = 0.6;
	public var holdSkin:String = 'Vanilla';
	public var holdSplashAlpha:Float = #if mobile 0.45 #else 0.6 #end;
	public var lowQuality:Bool = false;
	public var shaders:Bool = true;
	public var strictLoadingScreen:Bool = true;
	public var cacheOnGPU:Bool = #if !switch false #else true #end; // GPU Caching made by Raltyro
	public var loadThreads:Int = #if mobile 2 #else 4 #end;
	public var framerate:Int = 60;
	public var camZooms:Bool = true;
	public var camMovement:Bool = true;
	public var hideHud:Bool = false;
	public var noteOffset:Int = 0;
	public var arrowRGB:Array<Array<FlxColor>> = [
		[0xFFC24B99, 0xFFFFFFFF, 0xFF3C1F56],
		[0xFF00FFFF, 0xFFFFFFFF, 0xFF1542B7],
		[0xFF12FA05, 0xFFFFFFFF, 0xFF0A4447],
		[0xFFF9393F, 0xFFFFFFFF, 0xFF651038]];
	public var arrowRGBPixel:Array<Array<FlxColor>> = [
		[0xFFE276FF, 0xFFFFF9FF, 0xFF60008D],
		[0xFF3DCAFF, 0xFFF4FFFF, 0xFF003060],
		[0xFF71E300, 0xFFF6FFE6, 0xFF003100],
		[0xFFFF884E, 0xFFFFFAF5, 0xFF6C0000]];

	public var ghostTapping:Bool = true;
	public var timeBarType:String = 'Time Left';
	public var scoreZoom:Bool = true;
	public var noReset:Bool = false;
	public var healthBarAlpha:Float = 1;
	public var hitsoundVolume:Float = 0;
	public var fpsCounter:Bool = true;
	public var fpsCounterOpacity:Int = 30;
	public var pauseMusic:String = 'Tea Time';
	public var checkForUpdates:Bool = true;
	public var comboStacking:Bool = true;
	public var gameplaySettings:Map<String, Dynamic> = [
		'scrollspeed' => 1.0,
		'scrolltype' => 'multiplicative', 
		// anyone reading this, amod is multiplicative speed mod, cmod is constant speed mod, and xmod is bpm based speed mod.
		// an amod example would be chartSpeed * multiplier
		// cmod would just be constantSpeed = chartSpeed
		// and xmod basically works by basing the speed on the bpm.
		// iirc (beatsPerSecond * (conductorToNoteDifference / 1000)) * noteSize (110 or something like that depending on it, prolly just use note.height)
		// bps is calculated by bpm / 60
		// oh yeah and you'd have to actually convert the difference to seconds which I already do, because this is based on beats and stuff. but it should work
		// just fine. but I wont implement it because I don't know how you handle sustains and other stuff like that.
		// oh yeah when you calculate the bps divide it by the songSpeed or rate because it wont scroll correctly when speeds exist.
		'songspeed' => 1.0,
		'healthgain' => 1.0,
		'healthloss' => 1.0,
		'instakill' => false,
		'practice' => false,
		'botplay' => false,
		'opponentplay' => false
	];

	public var comboOffset:Array<Int> = [0, 0, 0, 0];
	public var ratingOffset:Int = 0;
	public var sickWindow:Float = 45.0;
	public var goodWindow:Float = 90.0;
	public var badWindow:Float = 135.0;
	public var safeFrames:Float = 10.0;
	public var guitarHeroSustains:Bool = true;
	public var discordRPC:Bool = true;
	public var loadingScreen:Bool = true;
	public var language:String = 'tr-TR';
}

class ClientPrefs {
	public static var data:SaveVariables = {};
	public static var defaultData:SaveVariables = {};

	//Every key has two binds, add your key bind down here and then add your control on options/ControlsSubState.hx and Controls.hx
	public static var keyBinds:Map<String, Array<FlxKey>> = [
		//Key Bind, Name for ControlsSubState
		'note_up'		=> [W, UP],
		'note_left'		=> [A, LEFT],
		'note_down'		=> [S, DOWN],
		'note_right'	=> [D, RIGHT],
		
		'note_extra1'	=> [Z],
		'note_extra2'	=> [X],
		'note_extra3'	=> [C],
		'note_extra4'	=> [V],
		'note_extra5'	=> [B],

		// Mania: kolon sayısına özel tuşlar (Funkin-Psych-Online varsayılanları)
		'5k_note_1'		=> [D],
		'5k_note_2'		=> [F],
		'5k_note_3'		=> [G, SPACE],
		'5k_note_4'		=> [J],
		'5k_note_5'		=> [K],

		'6k_note_1'		=> [S],
		'6k_note_2'		=> [D],
		'6k_note_3'		=> [F],
		'6k_note_4'		=> [J],
		'6k_note_5'		=> [K],
		'6k_note_6'		=> [L],

		'7k_note_1'		=> [S],
		'7k_note_2'		=> [D],
		'7k_note_3'		=> [F],
		'7k_note_4'		=> [G, SPACE],
		'7k_note_5'		=> [J],
		'7k_note_6'		=> [K],
		'7k_note_7'		=> [L],

		'8k_note_1'		=> [A],
		'8k_note_2'		=> [S],
		'8k_note_3'		=> [D],
		'8k_note_4'		=> [F],
		'8k_note_5'		=> [H],
		'8k_note_6'		=> [J],
		'8k_note_7'		=> [K],
		'8k_note_8'		=> [L],

		'9k_note_1'		=> [A],
		'9k_note_2'		=> [S],
		'9k_note_3'		=> [D],
		'9k_note_4'		=> [F],
		'9k_note_5'		=> [G, SPACE],
		'9k_note_6'		=> [H],
		'9k_note_7'		=> [J],
		'9k_note_8'		=> [K],
		'9k_note_9'		=> [L],
		
		'ui_up'			=> [W, UP],
		'ui_left'		=> [A, LEFT],
		'ui_down'		=> [S, DOWN],
		'ui_right'		=> [D, RIGHT],
		
		'accept'		=> [SPACE, ENTER],
		'back'			=> [BACKSPACE, ESCAPE],
		'pause'			=> [ENTER, ESCAPE],
		'reset'			=> [R],
		
		'volume_mute'	=> [ZERO],
		'volume_up'		=> [NUMPADPLUS, PLUS],
		'volume_down'	=> [NUMPADMINUS, MINUS],
		
		'debug_1'		=> [SEVEN],
		'debug_2'		=> [EIGHT],
		
		'fullscreen'	=> [F11]
	];
	public static var gamepadBinds:Map<String, Array<FlxGamepadInputID>> = [
		'note_up'		=> [DPAD_UP, Y],
		'note_left'		=> [DPAD_LEFT, X],
		'note_down'		=> [DPAD_DOWN, A],
		'note_right'	=> [DPAD_RIGHT, B],

		// Mania gamepad
		'5k_note_1'		=> [DPAD_LEFT, X],
		'5k_note_2'		=> [DPAD_DOWN, A],
		'5k_note_3'		=> [LEFT_SHOULDER, RIGHT_SHOULDER],
		'5k_note_4'		=> [DPAD_UP, Y],
		'5k_note_5'		=> [DPAD_RIGHT, B],

		'6k_note_1'		=> [DPAD_LEFT],
		'6k_note_2'		=> [DPAD_DOWN],
		'6k_note_3'		=> [DPAD_RIGHT],
		'6k_note_4'		=> [X],
		'6k_note_5'		=> [Y],
		'6k_note_6'		=> [B],

		'7k_note_1'		=> [DPAD_LEFT],
		'7k_note_2'		=> [DPAD_DOWN],
		'7k_note_3'		=> [DPAD_RIGHT],
		'7k_note_4'		=> [LEFT_SHOULDER, RIGHT_SHOULDER],
		'7k_note_5'		=> [X],
		'7k_note_6'		=> [Y],
		'7k_note_7'		=> [B],

		'8k_note_1'		=> [DPAD_LEFT],
		'8k_note_2'		=> [DPAD_DOWN],
		'8k_note_3'		=> [DPAD_UP],
		'8k_note_4'		=> [DPAD_RIGHT],
		'8k_note_5'		=> [X],
		'8k_note_6'		=> [A],
		'8k_note_7'		=> [Y],
		'8k_note_8'		=> [B],

		'9k_note_1'		=> [DPAD_LEFT],
		'9k_note_2'		=> [DPAD_DOWN],
		'9k_note_3'		=> [DPAD_UP],
		'9k_note_4'		=> [DPAD_RIGHT],
		'9k_note_5'		=> [LEFT_SHOULDER, RIGHT_SHOULDER],
		'9k_note_6'		=> [X],
		'9k_note_7'		=> [A],
		'9k_note_8'		=> [Y],
		'9k_note_9'		=> [B],

		'ui_up'			=> [DPAD_UP, LEFT_STICK_DIGITAL_UP],
		'ui_left'		=> [DPAD_LEFT, LEFT_STICK_DIGITAL_LEFT],
		'ui_down'		=> [DPAD_DOWN, LEFT_STICK_DIGITAL_DOWN],
		'ui_right'		=> [DPAD_RIGHT, LEFT_STICK_DIGITAL_RIGHT],
		
		'accept'		=> [A, START],
		'back'			=> [B],
		'pause'			=> [START],
		'reset'			=> [BACK]
	];
	public static var mobileBinds:Map<String, Array<MobileInputID>> = [
		'note_up'		=> [NOTE_UP],
		'note_left'		=> [NOTE_LEFT],
		'note_down'		=> [NOTE_DOWN],
		'note_right'	=> [NOTE_RIGHT],
		
		'note_extra1'	=> [NOTE_5],
		'note_extra2'	=> [NOTE_6],
		'note_extra3'	=> [NOTE_7],
		'note_extra4'	=> [NOTE_8],
		'note_extra5'	=> [NOTE_9],

		// Mania mobil (dokunmatik kolonlar NOTE_5..NOTE_9'a kadar)
		'5k_note_1'	=> [NOTE_LEFT], '5k_note_2' => [NOTE_DOWN], '5k_note_3' => [NOTE_UP], '5k_note_4' => [NOTE_RIGHT], '5k_note_5' => [NOTE_5],
		'6k_note_1'	=> [NOTE_LEFT], '6k_note_2' => [NOTE_DOWN], '6k_note_3' => [NOTE_UP], '6k_note_4' => [NOTE_RIGHT], '6k_note_5' => [NOTE_5], '6k_note_6' => [NOTE_6],
		'7k_note_1'	=> [NOTE_LEFT], '7k_note_2' => [NOTE_DOWN], '7k_note_3' => [NOTE_UP], '7k_note_4' => [NOTE_RIGHT], '7k_note_5' => [NOTE_5], '7k_note_6' => [NOTE_6], '7k_note_7' => [NOTE_7],
		'8k_note_1'	=> [NOTE_LEFT], '8k_note_2' => [NOTE_DOWN], '8k_note_3' => [NOTE_UP], '8k_note_4' => [NOTE_RIGHT], '8k_note_5' => [NOTE_5], '8k_note_6' => [NOTE_6], '8k_note_7' => [NOTE_7], '8k_note_8' => [NOTE_8],
		'9k_note_1'	=> [NOTE_LEFT], '9k_note_2' => [NOTE_DOWN], '9k_note_3' => [NOTE_UP], '9k_note_4' => [NOTE_RIGHT], '9k_note_5' => [NOTE_5], '9k_note_6' => [NOTE_6], '9k_note_7' => [NOTE_7], '9k_note_8' => [NOTE_8], '9k_note_9' => [NOTE_9],

		'ui_up'			=> [UP],
		'ui_left'		=> [LEFT],
		'ui_down'		=> [DOWN],
		'ui_right'		=> [RIGHT],

		'accept'		=> [A],
		'back'			=> [B],
		'pause'			=> [#if android NONE #else P #end],
		'reset'			=> [NONE]
	];
	public static var defaultKeys:Map<String, Array<FlxKey>> = null;
	public static var defaultButtons:Map<String, Array<FlxGamepadInputID>> = null;
	public static var defaultMobileBinds:Map<String, Array<MobileInputID>> = null;

	public static function resetKeys(controller:Null<Bool> = null) //Null = both, False = Keyboard, True = Controller
	{
		if(controller != true)
			for (key in keyBinds.keys())
				if(defaultKeys.exists(key))
					keyBinds.set(key, defaultKeys.get(key).copy());

		if(controller != false)
			for (button in gamepadBinds.keys())
				if(defaultButtons.exists(button))
					gamepadBinds.set(button, defaultButtons.get(button).copy());
	}

	public static function clearInvalidKeys(key:String)
	{
		var keyBind:Array<FlxKey> = keyBinds.get(key);
		var gamepadBind:Array<FlxGamepadInputID> = gamepadBinds.get(key);
		var mobileBind:Array<MobileInputID> = mobileBinds.get(key);
		while(keyBind != null && keyBind.contains(NONE)) keyBind.remove(NONE);
		while(gamepadBind != null && gamepadBind.contains(NONE)) gamepadBind.remove(NONE);
		while(mobileBind != null && mobileBind.contains(NONE)) mobileBind.remove(NONE);
	}

	public static function loadDefaultKeys()
	{
		defaultKeys = keyBinds.copy();
		defaultButtons = gamepadBinds.copy();
		defaultMobileBinds = mobileBinds.copy();
	}

	public static function saveSettings() {
		for (key in Reflect.fields(data))
			Reflect.setField(FlxG.save.data, key, Reflect.field(data, key));

		#if ACHIEVEMENTS_ALLOWED Achievements.save(); #end
		FlxG.save.flush();

		//Placing this in a separate save so that it can be manually deleted without removing your Score and stuff
		var save:FlxSave = new FlxSave();
		save.bind('controls_v3', CoolUtil.getSavePath());
		save.data.keyboard = keyBinds;
		save.data.gamepad = gamepadBinds;
		save.data.mobile = mobileBinds;
		save.flush();
		FlxG.log.add("Settings saved!");
	}

	public static function loadPrefs() {
		#if ACHIEVEMENTS_ALLOWED Achievements.load(); #end
		#if sys
		// FURTHER PERF: dosya sistemi önbelleğini tercihe göre başlat.
		try backend.fs.DirCache.enabled = data.fastFS catch (e:Dynamic) {}
		#end

		for (key in Reflect.fields(data))
			if (key != 'gameplaySettings' && Reflect.hasField(FlxG.save.data, key))
				Reflect.setField(data, key, Reflect.field(FlxG.save.data, key));

		#if mobile
		if (data.loadThreads < 2) data.loadThreads = 2;
		if (data.loadThreads > 4) data.loadThreads = 4;
		#end
		
		if(Main.fpsVar != null)
			Main.fpsVar.visible = data.showFPS;

		#if (!html5 && !switch)
		FlxG.autoPause = ClientPrefs.data.autoPause;

		if(FlxG.save.data.framerate == null) {
			final refreshRate:Int = FlxG.stage.application.window.displayMode.refreshRate;
			data.framerate = Std.int(FlxMath.bound(refreshRate, 60, 240));
		}
		#end

		if (data.fpsRework)
			FlxG.stage.window.frameRate = data.framerate;
		else
		{
			if (data.framerate > FlxG.drawFramerate)
			{
				FlxG.updateFramerate = data.framerate;
				FlxG.drawFramerate = data.framerate;
			}
			else
			{
				FlxG.drawFramerate = data.framerate;
				FlxG.updateFramerate = data.framerate;
			}
		}

		if(FlxG.save.data.gameplaySettings != null)
		{
			var savedMap:Map<String, Dynamic> = FlxG.save.data.gameplaySettings;
			for (name => value in savedMap)
				data.gameplaySettings.set(name, value);
		}
		
		// flixel automatically saves your volume!
		if(FlxG.save.data.volume != null)
			FlxG.sound.volume = FlxG.save.data.volume;
		if (FlxG.save.data.mute != null)
			FlxG.sound.muted = FlxG.save.data.mute;

		#if DISCORD_ALLOWED DiscordClient.check(); #end

		// controls on a separate save file
		var save:FlxSave = new FlxSave();
		save.bind('controls_v3', CoolUtil.getSavePath());
		if(save != null)
		{
			if(save.data.keyboard != null)
			{
				var loadedControls:Map<String, Array<FlxKey>> = save.data.keyboard;
				for (control => keys in loadedControls)
					if(keyBinds.exists(control)) keyBinds.set(control, keys);
			}
			if(save.data.gamepad != null)
			{
				var loadedControls:Map<String, Array<FlxGamepadInputID>> = save.data.gamepad;
				for (control => keys in loadedControls)
					if(gamepadBinds.exists(control)) gamepadBinds.set(control, keys);
			}
			if(save.data.mobile != null) {
				var loadedControls:Map<String, Array<MobileInputID>> = save.data.mobile;
				for (control => keys in loadedControls)
					if(mobileBinds.exists(control)) mobileBinds.set(control, keys);
			}
			reloadVolumeKeys();
		}
	}

	inline public static function getGameplaySetting(name:String, defaultValue:Dynamic = null, ?customDefaultValue:Bool = false):Dynamic
	{
		if(!customDefaultValue) defaultValue = defaultData.gameplaySettings.get(name);
		return /*PlayState.isStoryMode ? defaultValue : */ (data.gameplaySettings.exists(name) ? data.gameplaySettings.get(name) : defaultValue);
	}

	public static function reloadVolumeKeys()
	{
		TitleState.muteKeys = keyBinds.get('volume_mute').copy();
		TitleState.volumeDownKeys = keyBinds.get('volume_down').copy();
		TitleState.volumeUpKeys = keyBinds.get('volume_up').copy();
		toggleVolumeKeys(true);
	}
	public static function toggleVolumeKeys(?turnOn:Bool = true)
	{
		final emptyArray = [];
		FlxG.sound.muteKeys = (!Controls.instance.mobileC && turnOn) ? TitleState.muteKeys : emptyArray;
		FlxG.sound.volumeDownKeys = (!Controls.instance.mobileC && turnOn) ? TitleState.volumeDownKeys : emptyArray;
		FlxG.sound.volumeUpKeys = (!Controls.instance.mobileC && turnOn) ? TitleState.volumeUpKeys : emptyArray;
	}
}
