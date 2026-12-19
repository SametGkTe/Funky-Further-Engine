package backend;

#if GAMEPLAY_PROFILER
import haxe.Timer;

/**
 * Low-overhead PlayState.update timing sampler for local profiling builds.
 * Enable with: lime test windows -D GAMEPLAY_PROFILER
 * Samples are aggregated and printed once per report window; never log per frame.
 */
class GameplayProfiler
{
	static inline var REPORT_WINDOW:Float = 5.0;

	static var updateSamples:Array<Float> = [];
	static var elapsedSamples:Array<Float> = [];
	static var phases:Map<String, GameplayPhaseSample> = new Map();
	static var windowStartedAt:Float = 0;
	static var slowFrames:Int = 0;
	static var worstElapsed:Float = 0;

	public static inline function start():Float
	{
		return Timer.stamp();
	}

	public static function reportOnce(name:String, startedAt:Float):Void
	{
		var duration:Float = (Timer.stamp() - startedAt) * 1000;
		trace('[MenuPerf] ' + name + '=' + format(duration) + 'ms');
	}

	public static function record(name:String, startedAt:Float):Void
	{
		var duration:Float = (Timer.stamp() - startedAt) * 1000;
		var sample:GameplayPhaseSample = phases.get(name);
		if (sample == null)
		{
			sample = new GameplayPhaseSample();
			phases.set(name, sample);
		}
		sample.totalMs += duration;
		sample.maxMs = Math.max(sample.maxMs, duration);
		sample.calls++;
	}

	public static function endFrame(startedAt:Float, frameElapsed:Float):Void
	{
		var updateDuration:Float = (Timer.stamp() - startedAt) * 1000;
		var elapsedDuration:Float = Math.max(0, frameElapsed * 1000);
		updateSamples.push(updateDuration);
		elapsedSamples.push(elapsedDuration);

		if (elapsedDuration >= 50) slowFrames++;
		worstElapsed = Math.max(worstElapsed, elapsedDuration);
		if (windowStartedAt == 0) windowStartedAt = Timer.stamp();
		if (Timer.stamp() - windowStartedAt >= REPORT_WINDOW)
			report();
	}

	static function report():Void
	{
		if (updateSamples.length == 0) return;

		var sortedUpdate:Array<Float> = updateSamples.copy();
		sortedUpdate.sort(function(a:Float, b:Float):Int return a < b ? -1 : (a > b ? 1 : 0));
		var sortedElapsed:Array<Float> = elapsedSamples.copy();
		sortedElapsed.sort(function(a:Float, b:Float):Int return a < b ? -1 : (a > b ? 1 : 0));
		var updateP95:Float = percentile(sortedUpdate, 0.95);
		var updateP99:Float = percentile(sortedUpdate, 0.99);
		var elapsedP95:Float = percentile(sortedElapsed, 0.95);
		var elapsedP99:Float = percentile(sortedElapsed, 0.99);
		var windowDuration:Float = Math.max(0.001, Timer.stamp() - windowStartedAt);
		var phaseSummary:Array<String> = [];
		for (name in phases.keys())
		{
			var sample:GameplayPhaseSample = phases.get(name);
			if (sample != null && sample.calls > 0)
				phaseSummary.push(name + " avg=" + format(sample.totalMs / sample.calls) + "ms max=" + format(sample.maxMs) + "ms");
		}

		trace('[GameplayPerf] fps=' + format(updateSamples.length / windowDuration)
			+ ' update-p95=' + format(updateP95) + 'ms update-p99=' + format(updateP99) + 'ms'
			+ ' update-max=' + format(maximum(sortedUpdate)) + 'ms'
			+ ' frame-delta-p95=' + format(elapsedP95) + 'ms frame-delta-p99=' + format(elapsedP99) + 'ms'
			+ ' frame-delta-max=' + format(worstElapsed) + 'ms >=50ms=' + slowFrames
			+ (phaseSummary.length > 0 ? ' | ' + phaseSummary.join(' | ') : ''));

		updateSamples.resize(0);
		elapsedSamples.resize(0);
		phases = new Map();
		windowStartedAt = Timer.stamp();
		slowFrames = 0;
		worstElapsed = 0;
	}

	static inline function maximum(sorted:Array<Float>):Float
	{
		return sorted.length > 0 ? sorted[sorted.length - 1] : 0;
	}

	static function percentile(sorted:Array<Float>, fraction:Float):Float
	{
		if (sorted.length == 0) return 0;
		var index:Int = Std.int(Math.ceil(sorted.length * fraction)) - 1;
		index = Std.int(Math.max(0, Math.min(sorted.length - 1, index)));
		return sorted[index];
	}

	static inline function format(value:Float):String
	{
		return Std.string(Math.round(value * 10) / 10);
	}
}

private class GameplayPhaseSample
{
	public function new() {}

	public var totalMs:Float = 0;
	public var maxMs:Float = 0;
	public var calls:Int = 0;
}
#end
