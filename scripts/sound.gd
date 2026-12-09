extends Node

const RATE := 22050
const FEATURE_CUES = {
	"fire_cast": [180.0, 0.22],
	"fire_hit": [125.0, 0.18],
	"frost_cast": [690.0, 0.28],
	"freeze_hit": [940.0, 0.20],
	"freeze_end": [540.0, 0.24],
	"lightning_warning": [380.0, 0.34],
	"lightning_strike": [140.0, 0.28],
	"animal_appear": [420.0, 0.18],
	"animal_warning_growl": [82.0, 0.24],
	"animal_charge": [112.0, 0.25],
	"animal_hit": [73.0, 0.15],
	"animal_leave": [248.0, 0.18],
}
const FEATURE_VOLUME_DB := -22.0
const THEMES = [
	[220.0, 261.63, 293.66, 329.63, 392.0, 329.63, 293.66, 261.63],
	[196.0, 233.08, 261.63, 293.66, 349.23, 293.66, 261.63, 233.08],
	[164.81, 196.0, 220.0, 246.94, 293.66, 246.94, 196.0, 220.0],
	[246.94, 293.66, 329.63, 369.99, 440.0, 369.99, 329.63, 293.66],
	[146.83, 174.61, 196.0, 220.0, 261.63, 220.0, 174.61, 196.0],
]
var region := 0
var phase := 1
var intense := false
var scene := "title"
var beat := 0
var clock := 0.05
var samples: Dictionary = {}
var notes: Dictionary = {}
var voices: Array[AudioStreamPlayer] = []
var music: Array[AudioStreamPlayer] = []
var cursor := 0
var music_cursor := 0

func _ready() -> void:
	for name_id in ["Music", "SFX", "Voice"]:
		if AudioServer.get_bus_index(name_id) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, name_id)
	for i in range(10):
		voices.append(channel("SFX"))
	for i in range(7):
		music.append(channel("Music"))
	var base := {"menu": [630.0, 0.09], "swing": [335.0, 0.13], "combo": [262.0, 0.36], "level": [620.0, 0.64], "hit": [145.0, 0.17], "heavy": [83.0, 0.30], "block": [837.0, 0.19], "parry": [1110.0, 0.35], "gong": [165.0, 0.55], "dodge": [510.0, 0.16], "knockout": [63.0, 0.39], "special": [265.0, 0.31], "victory": [502.0, 0.67], "defeat": [118.0, 0.57], "drum": [89.0, 0.24], "fight": [410.0, 0.27]}
	for id: String in base:
		samples[id] = synth(base[id][0], base[id][1], id)
	for id: String in FEATURE_CUES:
		samples[id] = synth(FEATURE_CUES[id][0], FEATURE_CUES[id][1], id)
	var voice_path := "res://assets/fight.wav"
	if ResourceLoader.exists(voice_path):
		samples["fight"] = load(voice_path)

func channel(bus_name: String) -> AudioStreamPlayer:
	var channel_node := AudioStreamPlayer.new()
	channel_node.bus = bus_name
	add_child(channel_node)
	return channel_node

func synth(frequency: float, seconds: float, kind: String) -> AudioStreamWAV:
	var data := PackedByteArray()
	var count := int(RATE * seconds)
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / RATE
		var angle := t * TAU * frequency
		var noise := 2 * fposmod(sin(float(i) * 12.9898) * 43758.5453, 1.0) - 1.0
		var envelope := minf(1, t * 240) * pow(1 - t / seconds, 2.4)
		var shape := sin(angle) + sin(angle * 2.01) * 0.31
		match kind:
			"hit", "heavy", "knockout", "drum", "animal_hit":
				shape = sin(22 * TAU * t + frequency * TAU * (1 - exp(-13 * t)) / 13) + noise * 0.28
			"block", "parry", "gong", "combo", "level":
				shape = sin(angle) * 0.58 + sin(angle * 2.71) * 0.4 + sin(angle * 4.08) * 0.29
			"dodge", "menu", "swing":
				shape = 0.54 * shape + noise * 0.45
			"special":
				shape = sin(angle + 12 * t * angle) * 0.58 + noise * 0.2
			"fire_cast", "fire_hit":
				shape = sin(angle * (1.0 + t * 3.0)) * 0.4 + noise * 0.55 * (0.7 + sin(angle * 0.23) * 0.3)
			"frost_cast", "freeze_hit", "freeze_end":
				var sweep := 1.0 - t * 1.8 if kind == "freeze_end" else 1.0 + t
				shape = sin(angle * sweep) * 0.52 + sin(angle * 2.73) * 0.28 + sin(angle * 4.13) * 0.17
			"lightning_warning":
				shape = sin(angle * (1.0 + 3.0 * t)) * (0.5 + sin(TAU * 16.0 * t) * 0.3)
			"lightning_strike":
				shape = sin(angle * (1.0 - t * 2.0)) * 0.42 + noise * (0.42 + sin(TAU * 41.0 * t) * 0.15)
			"animal_appear", "animal_leave":
				var sweep := 1.0 + t * 2.0 if kind == "animal_appear" else 1.0 - t * 2.0
				shape = sin(angle * sweep) * 0.5 + noise * 0.2
			"animal_warning_growl", "animal_charge":
				var pulse := 18.0 if kind == "animal_warning_growl" else 9.0
				shape = (sin(angle + sin(angle * 0.51)) * 0.58 + noise * 0.3) * (0.7 + sin(TAU * pulse * t) * 0.3)
			"note":
				shape = sin(angle) + sin(angle * 2) * 0.25 + sin(angle * 3.03) * 0.12
		data.encode_s16(i * 2, int(clampf(shape * envelope * 0.42, -1, 1) * 32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream

func effect(kind: String) -> void:
	if DisplayServer.get_name() == "headless" or not samples.has(kind):
		return
	var voice := voices[cursor]
	cursor = (cursor + 1) % voices.size()
	voice.bus = "Voice" if kind == "fight" else "SFX"
	voice.volume_db = effect_volume_db(kind)
	voice.pitch_scale = randf_range(0.95, 1.05) if kind in ["hit", "heavy", "block"] else 1
	voice.stream = samples[kind]
	voice.play()

func effect_volume_db(kind: String) -> float:
	if FEATURE_CUES.has(kind):
		return FEATURE_VOLUME_DB
	return -9.0 if kind != "fight" else -14.0

func play_music(sample: AudioStream, volume: float) -> void:
	var channel_node := music[music_cursor]
	music_cursor = (music_cursor + 1) % music.size()
	channel_node.stream = sample
	channel_node.volume_db = volume
	channel_node.play()

func _process(dt: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	clock -= dt
	if clock > 0:
		return
	var fighting := scene == "fight"
	clock = (0.28 if region == 2 else 0.38 if region == 4 else 0.46) if fighting else 0.66
	var theme: Array = THEMES[region if fighting else 0]
	var frequency: float = theme[(beat + (phase - 1 if fighting else 0) * 2) % theme.size()]
	if not notes.has(frequency):
		notes[frequency] = synth(frequency, 0.92, "note")
	if beat % 4 != 3 or fighting:
		play_music(notes[frequency], -17 if fighting else -19)
	if fighting and (beat % 4 == 0 or (intense and beat % 2 == 0) or phase == 3):
		play_music(samples.drum, -15 if intense else -21)
	beat += 1

func stop_all() -> void:
	set_process(false)
	for player in voices + music:
		player.stop()
		player.stream = null
