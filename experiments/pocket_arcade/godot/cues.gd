extends RefCounted
## Short, original one-shot effects. Build once per cue and reuse the PCM stream.

const RATE := 24000
const LENGTH := {
	"score": 0.095, "feature": 0.225, "bumper": 0.14,
	"ring_a": 0.32, "enemy": 0.245, "tear": 0.265
}

static func build(cue: String) -> AudioStreamWAV:
	var duration: float = LENGTH.get(cue, LENGTH.score)
	var frames := roundi(RATE * duration)
	var pcm := PackedByteArray()
	pcm.resize(frames * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = cue.hash()
	var low := 0.0
	var last := 0.0
	var phase := 0.0
	var fibers := 0.0
	for i in frames:
		var t := float(i) / RATE
		var u := t / duration
		var noise := rng.randf_range(-1.0, 1.0)
		low += 0.21 * (noise - low)
		var rustle := (noise - last) * 0.5
		last = noise
		var sample := 0.0
		match cue:
			"feature":
				# Foil catches the light in a quick, rising sweep.
				phase += TAU * (680.0 + 3000.0 * u * u) / RATE
				sample = (0.32 * sin(phase) + 0.16 * sin(phase * 1.73) + 0.4 * rustle) * sin(PI * sqrt(u))
			"bumper":
				phase += TAU * (145.0 + 380.0 * exp(-140.0 * t)) / RATE
				sample = 0.82 * sin(phase) * exp(-31.0 * t) + 0.52 * noise * exp(-165.0 * t)
			"ring_a":
				# Inharmonic overtones of a single coin hitting a metal rail.
				sample = 0.46 * sin(TAU * 1690.0 * t) * exp(-14.0 * t)
				sample += 0.26 * sin(TAU * 3932.0 * t) * exp(-24.0 * t) + 0.52 * rustle * exp(-220.0 * t)
			"enemy":
				phase += TAU * (52.0 + 175.0 * exp(-32.0 * t)) / RATE
				sample = (0.66 * sin(phase) + 0.72 * low) * exp(-17.0 * t)
				sample += 0.48 * noise * exp(-43.0 * t)
			"tear":
				# Irregular catches as the split moves through the crimp.
				fibers *= 0.981
				if rng.randf() < (0.004 + u * 0.006):
					fibers = rng.randf_range(0.45, 1.0)
				sample = (0.76 * noise + 0.49 * low) * (0.24 + fibers) * (1.0 - u * u)
			_:
				# The edge of the card lands first, then the flat stock.
				sample = 0.9 * rustle * exp(-89.0 * t)
				if t > 0.012:
					var hit := t - 0.012
					sample += (0.66 * low + 0.46 * sin(TAU * 338.0 * hit)) * exp(-63.0 * hit)
		var fade := minf(1.0, minf(t * 2200.0, (duration - t) * 180.0))
		pcm.encode_s16(i * 2, roundi(30000.0 * clampf(sample, -1.0, 1.0) * fade))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = pcm
	return stream
