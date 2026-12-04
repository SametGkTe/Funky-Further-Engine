package backend;

import objects.Note;

class NoteQueue
{
	public var raw:Array<Note> = [];
	public var head:Int = 0;

	static inline var COMPACT_MIN:Int = 128;
	static inline var COMPACT_RATIO:Int = 2;

	public function new() {}

	public var length(get, never):Int;
	inline function get_length():Int return raw.length - head;

	public inline function isEmpty():Bool return head >= raw.length;

	public inline function first():Note return head < raw.length ? raw[head] : null;

	public inline function at(i:Int):Note
	{
		var idx:Int = head + i;
		return (idx >= 0 && idx < raw.length) ? raw[idx] : null;
	}

	public inline function last():Note
	{
		return raw.length > 0 ? raw[raw.length - 1] : null;
	}

	public inline function push(n:Note):Void
	{
		if (n == null) return;
		raw.push(n);
	}

	public function popFront():Note
	{
		if (head >= raw.length) return null;
		var n:Note = raw[head];
		raw[head] = null;
		head++;
		maybeCompact();
		return n;
	}

	inline function maybeCompact():Void
	{
		if (head >= COMPACT_MIN || (head > 16 && head * COMPACT_RATIO >= raw.length))
			compact();
	}

	public function compact():Void
	{
		if (head <= 0) return;
		var alive:Array<Note> = [];
		alive.resize(raw.length - head);
		var i:Int = head;
		var j:Int = 0;
		while (i < raw.length)
		{
			alive[j] = raw[i];
			i++;
			j++;
		}
		raw = alive;
		head = 0;
	}

	public function toArray():Array<Note>
	{
		compact();
		return raw;
	}

	public function sort(cmp:Note->Note->Int):Void
	{
		compact();
		raw.sort(cmp);
	}

	public function removeNote(n:Note):Bool
	{
		if (n == null) return false;
		var idx:Int = raw.indexOf(n);
		if (idx < head) return false;
		raw.splice(idx, 1);
		return true;
	}

	public function forEachRemaining(fn:Note->Void):Void
	{
		if (fn == null) return;
		var i:Int = head;
		while (i < raw.length)
		{
			var n:Note = raw[i];
			if (n != null) fn(n);
			i++;
		}
	}

	public function clear():Void
	{
		raw = [];
		head = 0;
	}

	public function reset(v:Array<Note>):Void
	{
		raw = (v == null) ? [] : v;
		head = 0;
	}
}
