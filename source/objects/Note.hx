package objects;

import backend.animation.PsychAnimationController;
import backend.NoteTypesConfig;

import shaders.RGBPalette;
import shaders.RGBPalette.RGBShaderReference;
import flixel.util.FlxColor;

import objects.StrumNote;

import flixel.graphics.FlxGraphic;
import flixel.math.FlxRect;

using StringTools;

typedef EventNote = {
	strumTime:Float,
	event:String,
	value1:String,
	value2:String
}

typedef NoteSplashData = {
	disabled:Bool,
	texture:String,
	useGlobalShader:Bool, //breaks r/g/b but makes it copy default colors for your custom note
	useRGBShader:Bool,
	antialiasing:Bool,
	r:FlxColor,
	g:FlxColor,
	b:FlxColor,
	a:Float
}

/**
 * The note object used as a data structure to spawn and manage notes during gameplay.
 * 
 * If you want to make a custom note type, you should search for: "function set_noteType"
**/
class Note extends FlxSprite
{
	//This is needed for the hardcoded note types to appear on the Chart Editor,
	//It's also used for backwards compatibility with 0.1 - 0.3.2 charts.
	public static final defaultNoteTypes:Array<String> = [
		'', //Always leave this one empty pls
		'Alt Animation',
		'Hey!',
		'Hurt Note',
		'GF Sing',
		'No Animation'
	];

	public var extraData:Map<String, Dynamic> = new Map<String, Dynamic>();

	public var strumTime:Float = 0;
	public var noteData:Int = 0;

	public var mustPress:Bool = false;
	public var canBeHit:Bool = false;
	public var tooLate:Bool = false;

	/** Resmî FNF Note API'si (v21c): nota oyuncuya mı ait? V-Slice script'leri
	 *  `event.note.getMustHitNote()` kalıbını çok sık kullanır. */
	public function getMustHitNote():Bool return mustPress;

	/** Resmî FNF Note API'si (v21c): ham yön (0-3). Further'da noteData ile aynı. */
	public function getRawNote():Int return noteData;

	public var wasGoodHit:Bool = false;
	public var missed:Bool = false;

	public var ignoreNote:Bool = false;
	public var hitByOpponent:Bool = false;
	public var noteWasHit:Bool = false;
	public var prevNote:Note;
	public var nextNote:Note;

	public var spawned:Bool = false;

	public var tail:Array<Note> = []; // for sustains
	public var parent:Note;
	public var noteHoldSplash:SustainSplash;
	
	public var blockHit:Bool = false; // only works for player

	public var sustainLength:Float = 0;
	public var isSustainNote:Bool = false;
	public var noteType(default, set):String = null;

	public var eventName:String = '';
	public var eventLength:Int = 0;
	public var eventVal1:String = '';
	public var eventVal2:String = '';

	public var rgbShader:RGBShaderReference;
	public static var globalRgbShaders:Array<RGBPalette> = [];
	public var inEditor:Bool = false;

	public var animSuffix:String = '';
	public var gfNote:Bool = false;
	public var earlyHitMult:Float = 1;
	public var lateHitMult:Float = 1;
	public var lowPriority:Bool = false;

	public static var SUSTAIN_SIZE:Int = 44;
	public static var swagWidth:Float = 160 * 0.7;
	public static var colArray:Array<String> = ['purple', 'blue', 'green', 'red'];

	/** Splash/RGB paletlerindeki temel renk sayısı (purple, blue, green, red). */
	public static inline var COLOR_SLOTS:Int = 4;
	public static var colorNames(default, never):Array<String> = ['purple', 'blue', 'green', 'red'];

	/**
	 * Kolon sayısına göre renk dizisi (Funkin-Psych-Online uyumlu).
	 * `regularOnly=true` iken merkez kolon `'odd'` yerine `'green'` kullanır —
	 * böylece ek nota skin'i (`_ODD`) gerekmez, 4 temel renk yeter.
	 */
	public static function getColArrayFromKeys(keys:Int, ?regularOnly:Bool = true):Array<String>
	{
		var special:String = (regularOnly == false) ? 'odd' : 'green';
		switch (keys)
		{
			case 5: return ['purple', 'blue', special, 'green', 'red'];
			case 6: return ['purple', 'blue', 'red', 'purple', 'green', 'red'];
			case 7: return ['purple', 'blue', 'red', special, 'purple', 'green', 'red'];
			case 8: return ['purple', 'blue', 'green', 'red', 'purple', 'blue', 'green', 'red'];
			case 9: return ['purple', 'blue', 'green', 'red', special, 'purple', 'blue', 'green', 'red'];
			case 2: return ['purple', 'red'];
			case 3: return ['purple', 'green', 'red'];
			default: return ['purple', 'blue', 'green', 'red'];
		}
	}

	/** Renk adı → 0..3 (purple, blue, green, red). Bilinmeyen renkte -1. */
	public static function colToIndex(col:String):Int
		return colorNames.indexOf(col);

	/** Kolon numarası → 4 temel renkten biri (0..3). Renk/RGB tabloları için. */
	public static function colorIndexForColumn(col:Int):Int
	{
		var arr:Array<String> = colArray;
		if (arr == null || arr.length == 0) return Std.int(Math.abs(col) % 4);
		var idx:Int = colToIndex(arr[Std.int(Math.abs(col)) % arr.length]);
		return (idx < 0) ? Std.int(Math.abs(col) % 4) : idx;
	}
	public static var defaultNoteSkin(default, never):String = 'noteSkins/NOTE_assets';

	public var noteSplashData:NoteSplashData = {
		disabled: false,
		texture: null,
		antialiasing: !PlayState.isPixelStage,
		useGlobalShader: false,
		useRGBShader: (PlayState.SONG != null) ? !(PlayState.SONG.disableNoteRGB == true) : true,
		r: -1,
		g: -1,
		b: -1,
		a: ClientPrefs.data.splashAlpha
	};

	public var offsetX:Float = 0;
	public var offsetY:Float = 0;
	public var offsetAngle:Float = 0;
	public var multAlpha:Float = 1;
	public var multSpeed(default, set):Float = 1;

	public var copyX:Bool = true;
	public var copyY:Bool = true;
	public var copyAngle:Bool = true;
	public var copyAlpha:Bool = true;

	public var hitHealth:Float = 0.02;
	public var missHealth:Float = 0.1;
	public var rating:String = 'unknown';
	public var ratingMod:Float = 0; //9 = unknown, 0.25 = shit, 0.5 = bad, 0.75 = good, 1 = sick
	public var ratingDisabled:Bool = false;
	public var hitDiff:Float = 0; // V-Slice: vuruş anındaki zaman farkı (ms) — HitNoteScriptEvent.hitDiff için (v16)

	public var texture(default, set):String = null;

	public var noAnimation:Bool = false;
	public var noMissAnimation:Bool = false;
	public var hitCausesMiss:Bool = false;
	public var distance:Float = 2000; //plan on doing scroll directions soon -bb

	public var hitsoundDisabled:Bool = false;
	public var hitsoundChartEditor:Bool = true;
	/**
	 * Forces the hitsound to be played even if the user's hitsound volume is set to 0
	**/
	public var hitsoundForce:Bool = false;
	public var hitsoundVolume(get, default):Float = 1.0;
	function get_hitsoundVolume():Float {
		if(ClientPrefs.data.hitsoundVolume > 0)
			return ClientPrefs.data.hitsoundVolume;
		return hitsoundForce ? hitsoundVolume : 0.0;
	}
	public var hitsound:String = 'hitsound';

	private function set_multSpeed(value:Float):Float {
		resizeByRatio(value / multSpeed);
		multSpeed = value;
		//trace('fuck cock');
		return value;
	}

	public function resizeByRatio(ratio:Float) //haha funny twitter shit
	{
		if(isSustainNote && animation.curAnim != null && !animation.curAnim.name.endsWith('end'))
		{
			scale.y *= ratio;
			updateHitbox();
		}
	}

	private function set_texture(value:String):String {
		if(texture != value) reloadNote(value);

		texture = value;
		return value;
	}

	public function defaultRGB()
	{
		var colorIdx:Int = colorIndexForColumn(noteData);
		var arr:Array<FlxColor> = (!PlayState.isPixelStage) ? ClientPrefs.data.arrowRGB[colorIdx] : ClientPrefs.data.arrowRGBPixel[colorIdx];
		if (arr == null) arr = ClientPrefs.data.arrowRGB[colorIdx];

		if (arr != null && noteData > -1 && arr.length >= 3)
		{
			rgbShader.r = arr[0];
			rgbShader.g = arr[1];
			rgbShader.b = arr[2];
		}
		else
		{
			rgbShader.r = 0xFFFF0000;
			rgbShader.g = 0xFF00FF00;
			rgbShader.b = 0xFF0000FF;
		}
	}

	private function set_noteType(value:String):String {
		noteSplashData.texture = PlayState.SONG != null ? PlayState.SONG.splashSkin : 'noteSplashes/noteSplashes';
		defaultRGB();

		if(noteData > -1 && noteType != value) {
			switch(value) {
				case 'Hurt Note':
					ignoreNote = mustPress;
					//reloadNote('HURTNOTE_assets');
					//this used to change the note texture to HURTNOTE_assets.png,
					//but i've changed it to something more optimized with the implementation of RGBPalette:

					// note colors
					rgbShader.r = 0xFF101010;
					rgbShader.g = 0xFFFF0000;
					rgbShader.b = 0xFF990022;

					// splash data and colors
					noteSplashData.r = 0xFFFF0000;
					noteSplashData.g = 0xFF101010;
					noteSplashData.texture = 'noteSplashes/noteSplashes-electric';

					// gameplay data
					lowPriority = true;
					missHealth = isSustainNote ? 0.25 : 0.1;
					hitCausesMiss = true;
					hitsound = 'cancelMenu';
					hitsoundChartEditor = false;
				case 'Alt Animation':
					animSuffix = '-alt';
				case 'No Animation':
					noAnimation = true;
					noMissAnimation = true;
				case 'GF Sing':
					gfNote = true;
			}
			if (value != null && value.length > 1) NoteTypesConfig.applyNoteTypeData(this, value);
			if (hitsound != 'hitsound' && hitsoundVolume > 0) Paths.sound(hitsound); //precache new sound for being idiot-proof
			noteType = value;
		}
		return value;
	}

	public function new(strumTime:Float, noteData:Int, ?prevNote:Note, ?sustainNote:Bool = false, ?inEditor:Bool = false, ?createdFrom:Dynamic = null)
	{
		super();

		animation = new PsychAnimationController(this);

		antialiasing = ClientPrefs.data.antialiasing;
		if(createdFrom == null) createdFrom = PlayState.instance;

		if (prevNote == null)
			prevNote = this;

		this.prevNote = prevNote;
		isSustainNote = sustainNote;
		this.inEditor = inEditor;
		this.moves = false;

		x += (ClientPrefs.data.middleScroll ? PlayState.STRUM_X_MIDDLESCROLL : PlayState.STRUM_X) + 50;
		// MAKE SURE ITS DEFINITELY OFF SCREEN?
		y -= 2000;
		this.strumTime = strumTime;
		if(!inEditor) this.strumTime += ClientPrefs.data.noteOffset;

		this.noteData = noteData;

		if(noteData > -1)
		{
			rgbShader = new RGBShaderReference(this, initializeRGBShaderForColumn(noteData));
			if(PlayState.SONG != null && PlayState.SONG.disableNoteRGB) rgbShader.enabled = false;
			texture = '';

			x += swagWidth * (noteData);
			if(!isSustainNote && noteData < colArray.length) { //Doing this 'if' check to fix the warnings on Senpai songs
				var animToPlay:String = '';
				animToPlay = colArray[noteData % colArray.length];
				animation.play(animToPlay + 'Scroll');
			}
		}

		// trace(prevNote);

		if(prevNote != null)
			prevNote.nextNote = this;

		if (isSustainNote && prevNote != null)
		{
			alpha = 0.6;
			multAlpha = 0.6;
			hitsoundDisabled = true;
			if(ClientPrefs.data.downScroll) flipY = true;

			offsetX += width / 2;
			copyAngle = false;

			animation.play(colArray[noteData % colArray.length] + 'holdend');

			updateHitbox();

			offsetX -= width / 2;

			if (PlayState.isPixelStage)
				offsetX += 30;

			if (prevNote.isSustainNote)
			{
				prevNote.animation.play(colArray[prevNote.noteData % colArray.length] + 'hold');

				prevNote.scale.y *= Conductor.stepCrochet / 100 * 1.05;
				if(createdFrom != null && createdFrom.songSpeed != null) prevNote.scale.y *= createdFrom.songSpeed;

				if(PlayState.isPixelStage) {
					prevNote.scale.y *= 1.19;
					prevNote.scale.y *= (6 / height); //Auto adjust note size
				}
				prevNote.updateHitbox();
				// prevNote.setGraphicSize();
			}

			if(PlayState.isPixelStage)
			{
				scale.y *= PlayState.daPixelZoom;
				updateHitbox();
			}
			earlyHitMult = 0;
		}
		else if(!isSustainNote)
		{
			centerOffsets();
			centerOrigin();
		}
		x += offsetX;
	}

	/**
	 * Ortak RGB shader'ı — `colorIdx` **renk paleti indeksidir (0..3)**, kolon numarası değil.
	 * Kolon numarasıyla çalışmak için `initializeRGBShaderForColumn()` kullan.
	 */
	public static function initializeGlobalRGBShader(colorIdx:Int)
	{
		if(globalRgbShaders[colorIdx] == null)
		{
			var newRGB:RGBPalette = new RGBPalette();
			var arr:Array<FlxColor> = (!PlayState.isPixelStage) ? ClientPrefs.data.arrowRGB[colorIdx] : ClientPrefs.data.arrowRGBPixel[colorIdx];
			if (arr == null) arr = ClientPrefs.data.arrowRGB[colorIdx];
			
			if (arr != null && colorIdx > -1 && arr.length >= 3)
			{
				newRGB.r = arr[0];
				newRGB.g = arr[1];
				newRGB.b = arr[2];
			}
			else
			{
				newRGB.r = 0xFFFF0000;
				newRGB.g = 0xFF00FF00;
				newRGB.b = 0xFF0000FF;
			}
			
			globalRgbShaders[colorIdx] = newRGB;
		}
		return globalRgbShaders[colorIdx];
	}

	/** Kolon numarası (0..N-1) → renk indeksi (0..3) üzerinden ortak RGB shader. */
	public static function initializeRGBShaderForColumn(column:Int):RGBPalette
		return initializeGlobalRGBShader(colorIndexForColumn(column));

	var _lastNoteOffX:Float = 0;
	static var _lastValidChecked:String; //optimization
	public var originalHeight:Float = 6;
	public var correctionOffset:Float = 0; //dont mess with this
	public function reloadNote(texture:String = '', postfix:String = '') {
		if(texture == null) texture = '';
		if(postfix == null) postfix = '';

		var skin:String = texture + postfix;
		if(texture.length < 1)
		{
			skin = PlayState.SONG != null ? PlayState.SONG.arrowSkin : null;
			if(!isUsableNoteSkin(skin))
				skin = defaultNoteSkin + postfix;
		}
		else rgbShader.enabled = false;

		var animName:String = null;
		if(animation.curAnim != null) {
			animName = animation.curAnim.name;
		}

		var skinPixel:String = skin;
		var lastScaleY:Float = scale.y;
		var skinPostfix:String = getNoteSkinPostfix();
		var customSkin:String = skin + skinPostfix;
		var path:String = PlayState.isPixelStage ? 'pixelUI/' : '';
		if(customSkin == _lastValidChecked || Paths.fileExists('images/' + path + customSkin + '.png', IMAGE))
			skin = customSkin;
		else
			skinPostfix = '';

		var loaded:Bool = false;
		if(PlayState.isPixelStage)
			loaded = applyPixelNoteSkin(skinPixel, skinPostfix);
		else
			loaded = applyNormalNoteSkin(skin);

		if(loaded)
			_lastValidChecked = customSkin;

		if(isSustainNote) {
			scale.y = lastScaleY;
		}
		updateHitbox();

		if(animName != null)
			animation.play(animName, true);
	}

	function isUsableNoteSkin(skin:String):Bool
	{
		if(skin == null)
			return false;
		var s = skin.trim();
		if(s.length < 1)
			return false;
		var lower = s.toLowerCase();
		return lower != 'null' && lower != 'undefined';
	}

	function tryNoteImage(key:String):FlxGraphic
	{
		if(!isUsableNoteSkin(key))
			return null;
		try
		{
			return Paths.image(key);
		}
		catch (e:Dynamic)
		{
			return null;
		}
	}

	function tryNoteAtlas(key:String):Dynamic
	{
		if(!isUsableNoteSkin(key))
			return null;
		try
		{
			return Paths.getSparrowAtlas(key);
		}
		catch (e:Dynamic)
		{
			return null;
		}
	}

	function applyPixelNoteSkin(baseSkin:String, skinPostfix:String):Bool
	{
		var graphic:FlxGraphic = resolvePixelNoteGraphic(baseSkin, skinPostfix);
		if(graphic == null)
		{
			makeGraphic(16, 16, 0xFFFFFFFF);
			antialiasing = false;
			return false;
		}

		var gw:Int = graphic.width;
		var gh:Int = graphic.height;
		if(gw < 4 || gh < 2)
		{
			makeGraphic(16, 16, 0xFFFFFFFF);
			antialiasing = false;
			return false;
		}

		if(isSustainNote)
		{
			loadGraphic(graphic, true, Math.floor(gw / 4), Math.floor(gh / 2));
			originalHeight = gh / 2;
		}
		else
		{
			loadGraphic(graphic, true, Math.floor(gw / 4), Math.floor(gh / 5));
		}
		setGraphicSize(Std.int(width * PlayState.daPixelZoom));
		loadPixelNoteAnims();
		antialiasing = false;

		if(isSustainNote)
		{
			offsetX += _lastNoteOffX;
			_lastNoteOffX = (width - 7) * (PlayState.daPixelZoom / 2);
			offsetX -= _lastNoteOffX;
		}
		return true;
	}

	function resolvePixelNoteGraphic(baseSkin:String, skinPostfix:String):FlxGraphic
	{
		var names:Array<String> = [];
		if(isUsableNoteSkin(baseSkin))
		{
			names.push(baseSkin);
			if(baseSkin.indexOf('/') == -1)
				names.push('noteSkins/' + baseSkin);
		}
		names.push(defaultNoteSkin);
		names.push('NOTE_assets');
		names.push('noteSkins/NOTE_assets');

		var seen:Map<String, Bool> = new Map();
		var postfix:String = (skinPostfix != null) ? skinPostfix : '';
		for (name in names)
		{
			if(!isUsableNoteSkin(name) || seen.exists(name))
				continue;
			seen.set(name, true);

			var graphic:FlxGraphic = tryNoteImage('pixelUI/' + name + (isSustainNote ? 'ENDS' : '') + postfix);
			if(graphic != null)
				return graphic;
			if(postfix.length > 0)
			{
				graphic = tryNoteImage('pixelUI/' + name + (isSustainNote ? 'ENDS' : ''));
				if(graphic != null)
					return graphic;
			}
		}
		return null;
	}

	function applyNormalNoteSkin(skin:String):Bool
	{
		var atlas = resolveNoteAtlas(skin);
		if(atlas == null)
		{
			makeGraphic(160, 160, 0xFFFFFFFF);
			return false;
		}

		frames = atlas;
		loadNoteAnims();
		if(!isSustainNote)
		{
			centerOffsets();
			centerOrigin();
		}
		return true;
	}

	function resolveNoteAtlas(skin:String):Dynamic
	{
		var names:Array<String> = [];
		if(isUsableNoteSkin(skin))
		{
			names.push(skin);
			if(skin.indexOf('/') == -1)
				names.push('noteSkins/' + skin);
		}
		names.push(defaultNoteSkin);
		names.push('NOTE_assets');
		names.push('noteSkins/NOTE_assets');

		var seen:Map<String, Bool> = new Map();
		for (name in names)
		{
			if(!isUsableNoteSkin(name) || seen.exists(name))
				continue;
			seen.set(name, true);
			var atlas = tryNoteAtlas(name);
			if(atlas != null)
				return atlas;
		}
		return null;
	}

	public static function getNoteSkinPostfix()
	{
		var skin:String = '';
		if(ClientPrefs.data.noteSkin != ClientPrefs.defaultData.noteSkin)
			skin = '-' + ClientPrefs.data.noteSkin.trim().toLowerCase().replace(' ', '_');
		return skin;
	}

	function loadNoteAnims() {
		if (colArray[noteData] == null || frames == null)
			return;

		if (isSustainNote)
		{
			attemptToAddAnimationByPrefix('purpleholdend', 'pruple end hold', 24, true); // this fixes some retarded typo from the original note .FLA
			animation.addByPrefix(colArray[noteData] + 'holdend', colArray[noteData] + ' hold end', 24, true);
			animation.addByPrefix(colArray[noteData] + 'hold', colArray[noteData] + ' hold piece', 24, true);
		}
		else animation.addByPrefix(colArray[noteData] + 'Scroll', colArray[noteData] + '0');

		setGraphicSize(Std.int(width * 0.7));
		updateHitbox();
	}

	function loadPixelNoteAnims() {
		if (colArray[noteData] == null)
			return;

		if(isSustainNote)
		{
			animation.add(colArray[noteData] + 'holdend', [noteData + 4], 24, true);
			animation.add(colArray[noteData] + 'hold', [noteData], 24, true);
		} else animation.add(colArray[noteData] + 'Scroll', [noteData + 4], 24, true);
	}

	function attemptToAddAnimationByPrefix(name:String, prefix:String, framerate:Float = 24, doLoop:Bool = true)
	{
		var animFrames = [];
		@:privateAccess
		animation.findByPrefix(animFrames, prefix); // adds valid frames to animFrames
		if(animFrames.length < 1) return;

		animation.addByPrefix(name, prefix, framerate, doLoop);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		if (mustPress)
		{
			canBeHit = (strumTime > Conductor.songPosition - (Conductor.safeZoneOffset * lateHitMult) &&
						strumTime < Conductor.songPosition + (Conductor.safeZoneOffset * earlyHitMult));

			if (strumTime < Conductor.songPosition - Conductor.safeZoneOffset && !wasGoodHit)
				tooLate = true;
		}
		else
		{
			canBeHit = false;

			#if FURTHER_ONLINE
			if (!online.PlayStateSync.allowOpponentAutoHit())
			{
				// Online: wait for remote noteHit relay (PlayStateSync)
			}
			else
			#end
			if (!wasGoodHit && strumTime <= Conductor.songPosition)
			{
				if(!isSustainNote || (prevNote.wasGoodHit && !ignoreNote))
					wasGoodHit = true;
			}
		}

		if (tooLate && !inEditor)
		{
			if (alpha > 0.3)
				alpha = 0.3;
		}
	}

	override public function destroy()
	{
		super.destroy();
		_lastValidChecked = '';
	}

	public function followStrumNote(myStrum:StrumNote, fakeCrochet:Float, songSpeed:Float = 1)
	{
		var strumX:Float = myStrum.x;
		var strumY:Float = myStrum.y;
		var strumAngle:Float = myStrum.angle;
		var strumAlpha:Float = myStrum.alpha;
		var strumDirection:Float = myStrum.direction;

		distance = (0.45 * (Conductor.songPosition - strumTime) * songSpeed * multSpeed);
		if (!myStrum.downScroll) distance *= -1;

		var angleDir = strumDirection * Math.PI / 180;
		if (copyAngle)
			angle = strumDirection - 90 + strumAngle + offsetAngle;

		if(copyAlpha)
			alpha = strumAlpha * multAlpha;

		if(copyX)
			x = strumX + offsetX + Math.cos(angleDir) * distance;

		if(copyY)
		{
			y = strumY + offsetY + correctionOffset + Math.sin(angleDir) * distance;
			if(myStrum.downScroll && isSustainNote)
			{
				if(PlayState.isPixelStage)
				{
					y -= PlayState.daPixelZoom * 9.5;
				}
				y -= (frameHeight * scale.y) - (Note.swagWidth / 2);
			}
		}
	}

	public function clipToStrumNote(myStrum:StrumNote)
	{
		var center:Float = myStrum.y + offsetY + Note.swagWidth / 2;
		if((mustPress || !ignoreNote) && (wasGoodHit || (prevNote.wasGoodHit && !canBeHit)))
		{
			var swagRect:FlxRect = clipRect;
			if(swagRect == null) swagRect = new FlxRect(0, 0, frameWidth, frameHeight);

			if (myStrum.downScroll)
			{
				if(y - offset.y * scale.y + height >= center)
				{
					swagRect.width = frameWidth;
					swagRect.height = (center - y) / scale.y;
					swagRect.y = frameHeight - swagRect.height;
				}
			}
			else if (y + offset.y * scale.y <= center)
			{
				swagRect.y = (center - y) / scale.y;
				swagRect.width = width / scale.x;
				swagRect.height = (height / scale.y) - swagRect.y;
			}
			clipRect = swagRect;
		}
	}

	@:noCompletion
	override function set_clipRect(rect:FlxRect):FlxRect
	{
		clipRect = rect;

		if (frames != null)
			frame = frames.frames[animation.frameIndex];

		return rect;
	}
}
