class_name SoundSynth
extends Node

## In-memory procedural cartoon SFX synthesizer (16-bit PCM, 22050 Hz AudioStreamWAV)
## with a 12-voice AudioStreamPlayer pool, pitch variation, mute control, and
## headless-safe iOS haptics.

const SAMPLE_RATE: int = 22050
const POOL_SIZE: int = 12

var _muted: bool = false
var _clips: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player_idx: int = 0
var _initialized: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_initialized()


func _ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true
	_rng.randomize()

	for i: int in range(POOL_SIZE):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "SfxVoice%d" % i
		player.bus = "Master"
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(player)
		_players.append(player)

	_build_all_clips()


func set_muted(value: bool) -> void:
	_muted = value
	if _muted:
		for player: AudioStreamPlayer in _players:
			if player.playing:
				player.stop()


func is_muted() -> bool:
	return _muted


func haptic_light() -> void:
	if DisplayServer.get_name() == "headless":
		return
	Input.vibrate_handheld(18)


func haptic_heavy() -> void:
	if DisplayServer.get_name() == "headless":
		return
	Input.vibrate_handheld(45)


func play_card_select() -> void:
	_play_clip("card_select", -6.0, 0.96, 1.06)


func play_card_deploy(card_id: String) -> void:
	match card_id:
		"giant":
			_play_clip("deploy_heavy", -3.0, 0.95, 1.05)
		"imp_swarm", "archers":
			_play_clip("deploy_swarm", -4.5, 0.95, 1.08)
		"fireball":
			_play_clip("fireball_launch", -3.5, 0.96, 1.04)
		_:
			_play_clip("deploy_troop", -4.0, 0.94, 1.06)


func play_elixir_ready() -> void:
	_play_clip("elixir_ready", -9.0, 0.98, 1.03)


func play_hit_melee() -> void:
	_play_clip("hit_melee", -7.5, 0.88, 1.14)


func play_arrow_shoot() -> void:
	_play_clip("arrow_shoot", -8.5, 0.92, 1.10)


func play_bomb_explode() -> void:
	_play_clip("bomb_explode", -4.0, 0.92, 1.08)


func play_fireball_launch() -> void:
	_play_clip("fireball_launch", -3.5, 0.96, 1.04)


func play_fireball_impact() -> void:
	_play_clip("fireball_impact", -1.5, 0.95, 1.05)


func play_tower_destroy() -> void:
	_play_clip("tower_destroy", -1.0, 0.97, 1.03)


func play_king_wake() -> void:
	_play_clip("king_wake", -2.5, 0.98, 1.02)


func play_double_elixir() -> void:
	_play_clip("double_elixir", -2.5, 1.0, 1.0)


func play_victory() -> void:
	_play_clip("victory", -2.0, 1.0, 1.0)


func play_defeat() -> void:
	_play_clip("defeat", -3.0, 1.0, 1.0)


func play_ui_click() -> void:
	_play_clip("ui_click", -7.0, 0.96, 1.05)


func play_invalid() -> void:
	_play_clip("invalid", -5.5, 0.97, 1.03)


func _exit_tree() -> void:
	for player: AudioStreamPlayer in _players:
		if is_instance_valid(player):
			if player.playing:
				player.stop()
			player.stream = null


func _play_clip(clip_name: String, volume_db: float, pitch_min: float, pitch_max: float) -> void:
	if _muted:
		return
	if not is_inside_tree():
		return
	_ensure_initialized()
	if not _clips.has(clip_name) or _players.is_empty():
		return
	# Headless dummy audio server does not drain AudioStreamPlaybackWAV before exit.
	if DisplayServer.get_name() == "headless":
		return

	var player: AudioStreamPlayer = _acquire_player()
	player.stream = _clips[clip_name]
	player.volume_db = volume_db
	player.pitch_scale = _rng.randf_range(pitch_min, pitch_max) if pitch_min < pitch_max else pitch_min
	player.play()


func _acquire_player() -> AudioStreamPlayer:
	for i: int in range(_players.size()):
		var idx: int = (_next_player_idx + i) % _players.size()
		if not _players[idx].playing:
			_next_player_idx = (idx + 1) % _players.size()
			return _players[idx]
	var fallback: AudioStreamPlayer = _players[_next_player_idx]
	_next_player_idx = (_next_player_idx + 1) % _players.size()
	return fallback


func _build_all_clips() -> void:
	_clips["card_select"] = _synth_card_select()
	_clips["deploy_troop"] = _synth_deploy_troop()
	_clips["deploy_heavy"] = _synth_deploy_heavy()
	_clips["deploy_swarm"] = _synth_deploy_swarm()
	_clips["elixir_ready"] = _synth_elixir_ready()
	_clips["hit_melee"] = _synth_hit_melee()
	_clips["arrow_shoot"] = _synth_arrow_shoot()
	_clips["bomb_explode"] = _synth_bomb_explode()
	_clips["fireball_launch"] = _synth_fireball_launch()
	_clips["fireball_impact"] = _synth_fireball_impact()
	_clips["tower_destroy"] = _synth_tower_destroy()
	_clips["king_wake"] = _synth_king_wake()
	_clips["double_elixir"] = _synth_double_elixir()
	_clips["victory"] = _synth_victory()
	_clips["defeat"] = _synth_defeat()
	_clips["ui_click"] = _synth_ui_click()
	_clips["invalid"] = _synth_invalid()


func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var count: int = samples.size()
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)

	var fade_len: int = mini(66, count / 4)
	for i: int in range(count):
		var s: float = samples[i]
		if i < fade_len:
			s *= float(i) / float(maxi(1, fade_len))
		elif i >= count - fade_len:
			s *= float(count - 1 - i) / float(maxi(1, fade_len))
		# Soft-clip with tanh to avoid harsh digital distortion.
		s = tanh(s)
		var pcm: int = clampi(int(roundf(s * 32000.0)), -32767, 32767)
		data[i * 2] = pcm & 0xFF
		data[i * 2 + 1] = (pcm >> 8) & 0xFF

	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav


func _noise(seed_idx: int) -> float:
	var n: int = (seed_idx * 1103515245 + 12345) & 0x7FFFFFFF
	return (float(n) / 1073741824.0) - 1.0


func _synth_card_select() -> AudioStreamWAV:
	var dur: float = 0.08
	var n: int = int(dur * SAMPLE_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var p: float = t / dur
		var freq: float = lerpf(540.0, 960.0, p)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = exp(-p * 5.0)
		buf[i] = (sin(phase) * 0.65 + sin(phase * 2.0) * 0.25) * env * 0.75
	return _make_wav(buf)


func _synth_deploy_troop() -> AudioStreamWAV:
	var dur: float = 0.16
	var n: int = int(dur * SAMPLE_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var ph_low: float = 0.0
	var ph_hi: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var p: float = t / dur
		var f_low: float = lerpf(210.0, 95.0, minf(1.0, p * 2.2))
		var f_hi: float = lerpf(420.0, 740.0, p)
		ph_low += TAU * f_low / float(SAMPLE_RATE)
		ph_hi += TAU * f_hi / float(SAMPLE_RATE)
		var env_low: float = exp(-p * 7.0)
		var env_hi: float = exp(-maxf(0.0, p - 0.15) * 6.5) * smoothstep(0.0, 0.2, p)
		buf[i] = (sin(ph_low) * env_low * 0.75 + sin(ph_hi) * env_hi * 0.45) * 0.85
	return _make_wav(buf)


func _synth_deploy_heavy() -> AudioStreamWAV:
	var dur: float = 0.24
	var n: int = int(dur * SAMPLE_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var ph: float = 0.0
	var ph2: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var p: float = t / dur
		var f: float = lerpf(150.0, 58.0, minf(1.0, p * 1.8))
		ph += TAU * f / float(SAMPLE_RATE)
		ph2 += TAU * (f * 1.5) / float(SAMPLE_RATE)
		var env: float = exp(-p * 4.5)
		var grit: float = _noise(i + 71) * exp(-p * 14.0) * 0.25
		buf[i] = (sin(ph) * 0.8 + sin(ph2) * 0.35 + grit) * env * 0.95
	return _make_wav(buf)


func _synth_deploy_swarm() -> AudioStreamWAV:
	var dur: float = 0.18
	var n: int = int(dur * SAMPLE_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var pops: Array[float] = [0.0, 0.05, 0.10]
	var freqs: Array[float] = [520.0, 660.0, 820.0]
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var s: float = 0.0
		for k: int in range(3):
			var dt: float = t - pops[k]
			if dt >= 0.0 and dt < 0.065:
				var q: float = dt / 0.065
				var f: float = freqs[k] * (1.0 + q * 0.35)
				s += sin(TAU * f * dt) * exp(-q * 6.0) * 0.5
		buf[i] = s * 0.9
	return _make_wav(buf)


func _synth_elixir_ready() -> AudioStreamWAV:
	var dur: float = 0.16
	var n: int = int(dur * SAMPLE_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var p: float = t / dur
		var env: float = exp(-p * 6.5)
		var s: float = sin(TAU * 1046.5 * t) * 0.5 + sin(TAU * 1568.0 * t) * 0.32
		buf[i] = s * env * 0.7
	return _make_wav(buf)


func _synth_hit_melee() -> AudioStreamWAV:
	var dur: float = 0.095
	var n: int = int(dur * SAMPLE_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var ph: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var p: float = t / dur
		var f: float = lerpf(260.0, 105.0, p)
		ph += TAU * f / float(SAMPLE_RATE)
		var tone: float = sin(ph) * exp(-p * 8.0) * 0.65
		var slap: float = _noise(i + 303) * exp(-p * 16.0) * 0.45
		buf[i] = (tone + slap) * 0.9
	return _make_wav(buf)


func _synth_arrow_shoot() -> AudioStreamWAV:
	var dur: float = 0.11
	var n: int = int(dur * SAMPLE_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var ph: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var p: float = t / dur
		var f: float = lerpf(1350.0, 520.0, p)
		ph += TAU * f / float(SAMPLE_RATE)
		var twang: float = sin(ph) * exp(-p * 7.5) * 0.55
		var air: float = _noise(i + 911) * exp(-p * 10.0) * 0.32
		buf[i] = (twang + air) * 0.8
	return _make_wav(buf)


func _synth_bomb_explode() -> AudioStreamWAV:
	var dur: float = 0.28
	var n: int = int(dur * SAMPLE_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var ph: float = 0.0
	var lp: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var p: float = t / dur
		var f: float = lerpf(145.0, 42.0, p)
		ph += TAU * f / float(SAMPLE_RATE)
		lp = lerpf(lp, _noise(i + 517), 0.22)
		var boom: float = sin(ph) * exp(-p * 5.0) * 0.85
		var crackle: float = lp * exp(-p * 4.5) * 0.75
		buf[i] = (boom + crackle) * 0.95
	return _make_wav(buf)


func _synth_fireball_launch() -> AudioStreamWAV:
	var dur: float = 0.30
	var n: int = int(dur * SAMPLE_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var ph: float = 0.0
	var lp: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var p: float = t / dur
		var f: float = lerpf(280.0, 620.0, sin(p * PI))
		ph += TAU * f / float(SAMPLE_RATE)
		lp = lerpf(lp, _noise(i + 1237), 0.16 + 0.18 * sin(p * PI))
		var env: float = sin(p * PI)
		buf[i] = (lp * 0.8 + sin(ph) * 0.35) * env * 0.9
	return _make_wav(buf)


func _synth_fireball_impact() -> AudioStreamWAV:
	var dur: float = 0.42
	var n: int = int(dur * SAMPLE_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var ph: float = 0.0
	var lp: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var p: float = t / dur
		var f: float = lerpf(160.0, 34.0, pow(p, 0.7))
		ph += TAU * f / float(SAMPLE_RATE)
		lp = lerpf(lp, _noise(i + 4099), 0.18)
		var sub: float = sin(ph) * exp(-p * 3.8) * 1.0
		var roar: float = lp * exp(-p * 3.2) * 0.95
		var snap: float = _noise(i + 77) * exp(-p * 24.0) * 0.5
		buf[i] = (sub + roar + snap) * 0.95
	return _make_wav(buf)


func _synth_tower_destroy() -> AudioStreamWAV:
	var dur: float = 0.55
	var n: int = int(dur * SAMPLE_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var ph: float = 0.0
	var lp: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var p: float = t / dur
		var f: float = lerpf(125.0, 32.0, p)
		ph += TAU * f / float(SAMPLE_RATE)
		lp = lerpf(lp, _noise(i + 8191), 0.15)
		var rumble: float = (sin(ph) * 0.75 + lp * 0.85) * exp(-p * 3.0)
		var ding: float = 0.0
		if t > 0.16:
			var dt: float = t - 0.16
			ding = (sin(TAU * 880.0 * dt) * 0.45 + sin(TAU * 1318.5 * dt) * 0.30) * exp(-dt * 7.0)
		buf[i] = (rumble + ding) * 0.95
	return _make_wav(buf)


func _synth_king_wake() -> AudioStreamWAV:
	var dur: float = 0.36
	var n: int = int(dur * SAMPLE_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var ph: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var p: float = t / dur
		var f: float = 293.66 if t < 0.13 else 440.0
		ph += TAU * f / float(SAMPLE_RATE)
		var env: float = exp(-maxf(0.0, p - 0.35) * 4.2)
		var brass: float = sin(ph) * 0.6 + sin(ph * 2.0) * 0.3 + sin(ph * 3.0) * 0.15
		buf[i] = brass * env * 0.85
	return _make_wav(buf)


func _synth_double_elixir() -> AudioStreamWAV:
	var dur: float = 0.48
	var n: int = int(dur * SAMPLE_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var notes: Array[float] = [523.25, 659.25, 783.99, 1046.5]
	var note_len: float = 0.11
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var idx: int = mini(int(t / note_len), notes.size() - 1)
		var local_t: float = t - float(idx) * note_len
		var f: float = notes[idx]
		var env: float = exp(-local_t * (5.0 if idx < 3 else 3.5))
		var s: float = sin(TAU * f * t) * 0.6 + sin(TAU * f * 2.0 * t) * 0.25
		buf[i] = s * env * 0.85
	return _make_wav(buf)


func _synth_victory() -> AudioStreamWAV:
	var dur: float = 0.72
	var n: int = int(dur * SAMPLE_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var starts: Array[float] = [0.0, 0.13, 0.26, 0.39]
	var freqs: Array[float] = [523.25, 659.25, 783.99, 1046.5]
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var s: float = 0.0
		for k: int in range(4):
			var dt: float = t - starts[k]
			if dt >= 0.0:
				var decay: float = 6.5 if k < 3 else 3.0
				var env: float = exp(-dt * decay)
				var f: float = freqs[k]
				s += (sin(TAU * f * dt) * 0.55 + sin(TAU * f * 2.0 * dt) * 0.22 + sin(TAU * f * 0.5 * dt) * 0.18) * env
		buf[i] = s * 0.75
	return _make_wav(buf)


func _synth_defeat() -> AudioStreamWAV:
	var dur: float = 0.42
	var n: int = int(dur * SAMPLE_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var ph: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var p: float = t / dur
		var f: float = 349.23
		if p > 0.62:
			f = lerpf(261.63, 220.0, (p - 0.62) / 0.38)
		elif p > 0.30:
			f = 311.13
		ph += TAU * f / float(SAMPLE_RATE)
		var env: float = exp(-p * 2.8)
		var tone: float = sin(ph) * 0.65 + sin(ph * 2.0) * 0.25
		buf[i] = tone * env * 0.8
	return _make_wav(buf)


func _synth_ui_click() -> AudioStreamWAV:
	var dur: float = 0.055
	var n: int = int(dur * SAMPLE_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var ph: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var p: float = t / dur
		var f: float = lerpf(720.0, 1120.0, p)
		ph += TAU * f / float(SAMPLE_RATE)
		buf[i] = sin(ph) * exp(-p * 9.0) * 0.7
	return _make_wav(buf)


func _synth_invalid() -> AudioStreamWAV:
	var dur: float = 0.16
	var n: int = int(dur * SAMPLE_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	for i: int in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var pulse: float = 1.0 if (t < 0.065 or (t >= 0.09 and t < 0.155)) else 0.0
		var f: float = 190.0 if t < 0.08 else 155.0
		var s: float = (sin(TAU * f * t) * 0.6 + sin(TAU * f * 2.0 * t) * 0.28) * pulse
		buf[i] = s * 0.75
	return _make_wav(buf)
