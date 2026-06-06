extends Node2D

# --- REFERENSI NODE ---
@onready var note_scene = preload("res://scene/note.tscn")
@onready var audio_player = $MusicPlayer
@onready var partner_windows = $PartnerWindows
@onready var sound_effect = $HitSound
@onready var music_player = $MusicPlayer
var music = load(Global.selected_audio_path)

@onready var markers = [
	$Lane/Lane1/MarkerLane1,
	$Lane/Lane2/MarkerLane2,
	$Lane/Lane3/MarkerLane3,
	$Lane/Lane4/MarkerLane4
]

@onready var score_label = $CanvasLayer/ScoreLabel
@onready var judgment_label = $LaneSkin/JudgementLabel
@onready var combo_label = $LaneSkin/ComboLabel
@onready var accuracy_label = $CanvasLayer/AccuracyLabel # PASTIKAN NODE INI SUDAH DIBUAT

# --- VARIABEL SISTEM ---
var unspawned_notes = [] 
var active_notes = [[], [], [], []] 
var dead_notes = [] 

var scroll_speed: float = Global.current_scroll_speed
var spawn_lead_time: float = 1.5 

# --- SISTEM DELAY & STATE GAME ---
var start_delay: float = 3.0 
var current_game_time: float = 0.0 
var is_music_started: bool = false
var is_game_finished: bool = false

# --- TIMING WINDOWS (Ubah jadi var agar bisa dimodifikasi oleh skill) ---
var PERFECT_WINDOW = 0.050 
var GREAT_WINDOW = 0.100  
var GOOD_WINDOW = 0.150   
var MISS_WINDOW = 0.200   

# --- STATISTIK & ANIMASI ---
var score: int = 0
var combo: int = 0
var max_combo: int = 0 
var judgment_tween: Tween
var combo_tween: Tween 

# --- SISTEM SKILL, AKURASI & PENGHITUNG JUDGMENT ---
var perfect_bonus_score: int = 0
var total_notes_processed: int = 0
var total_accuracy_points: float = 0.0

var count_perfect: int = 0
var count_great: int = 0
var count_good: int = 0
var count_miss: int = 0

func _ready():
	judgment_label.text = ""
	score_label.text = "0000000"
	combo_label.text = "" 
	accuracy_label.text = "100.00%" # Akurasi awal
	
	music_player.stream = music
	current_game_time = -start_delay 
	
	judgment_label.pivot_offset = judgment_label.size / 2
	combo_label.pivot_offset = combo_label.size / 2
	
	partner_bonus()
	load_chart(Global.selected_map_path)

func load_chart(path: String):
	if FileAccess.file_exists(path):
		var file = FileAccess.open(path, FileAccess.READ)
		var chart_data = JSON.parse_string(file.get_as_text())
		
		unspawned_notes = chart_data["notes"]
		unspawned_notes.sort_custom(func(a, b): return a["time"] < b["time"])

func get_current_time() -> float:
	if not is_music_started:
		return current_game_time 
	else:
		var time = audio_player.get_playback_position() + AudioServer.get_time_since_last_mix()
		time -= AudioServer.get_output_latency()
		return time

func _process(delta):
	if is_game_finished:
		return
		
	if not is_music_started:
		current_game_time += delta
		if current_game_time >= 0.0:
			is_music_started = true
			audio_player.play()
	else:
		if not audio_player.playing:
			finish_game()
			return
			
	var current_time = get_current_time()
	
	while unspawned_notes.size() > 0 and unspawned_notes[0]["time"] <= current_time + spawn_lead_time:
		spawn_note(unspawned_notes.pop_front())
		
	for lane_idx in range(4):
		var i = 0
		while i < active_notes[lane_idx].size():
			var note = active_notes[lane_idx][i]
			
			if note.type == "hold" and note.is_being_held:
				var tail_time = note.hit_time + note.duration
				if current_time - tail_time > MISS_WINDOW:
					process_judgment("MISS")
					move_to_dead_notes(note, lane_idx)
					continue
			else:
				if current_time - note.hit_time > MISS_WINDOW:
					process_judgment("MISS")
					move_to_dead_notes(note, lane_idx)
					continue
					
			note.update_visuals(current_time, scroll_speed)
			i += 1

	for i in range(dead_notes.size() - 1, -1, -1):
		var dead_note = dead_notes[i]
		dead_note.update_visuals(current_time, scroll_speed)
		
		var end_time = dead_note.hit_time
		if dead_note.type == "hold": 
			end_time += dead_note.duration
			
		if current_time - end_time > 1.0:
			dead_note.queue_free()
			dead_notes.remove_at(i)


func finish_game():
	is_game_finished = true
	
	Global.final_score = score
	Global.perfect_count = count_perfect
	Global.great_count = count_great
	Global.good_count = count_good
	Global.miss_count = count_miss
	Global.max_combo = max_combo
	
	if total_notes_processed > 0:
		Global.final_accuracy = (total_accuracy_points / (total_notes_processed * 100.0)) * 100.0
	else:
		Global.final_accuracy = 0.0
		
	# PASTIKAN PATH INI SESUAI DENGAN LOKASI SCENE RESULT MILIKMU
	get_tree().change_scene_to_file("res://scene/Result.tscn")

func spawn_note(data):
	var new_note = note_scene.instantiate()
	var lane_idx = data["lane"] - 1 
	
	new_note.hit_time = data["time"]
	new_note.type = data["type"]
	if new_note.type == "hold":
		new_note.duration = data["duration"]
		new_note.is_being_held = false 
		
	new_note.target_y = markers[lane_idx].global_position.y
	new_note.global_position.x = markers[lane_idx].global_position.x
	
	active_notes[lane_idx].append(new_note)
	add_child(new_note)

func _unhandled_input(event):
	if is_game_finished: return 
	
	var actions = ["lane_1", "lane_2", "lane_3", "lane_4"]
	for lane_idx in range(4):
		if event.is_action_pressed(actions[lane_idx]):
			handle_press(lane_idx)
		elif event.is_action_released(actions[lane_idx]):
			handle_release(lane_idx)

func handle_press(lane_idx: int):
	if active_notes[lane_idx].is_empty(): return
		
	var target_note = active_notes[lane_idx][0]
	var current_time = get_current_time()
	
	if target_note.type == "hold" and target_note.is_being_held: return

	var error = abs(target_note.hit_time - current_time)
	
	if error <= PERFECT_WINDOW:
		execute_hit(target_note, lane_idx, "PERFECT")
	elif error <= GREAT_WINDOW:
		execute_hit(target_note, lane_idx, "GREAT")
	elif error <= GOOD_WINDOW:
		execute_hit(target_note, lane_idx, "GOOD")
	elif error <= MISS_WINDOW:
		execute_hit(target_note, lane_idx, "MISS")

func handle_release(lane_idx: int):
	if active_notes[lane_idx].is_empty(): return
		
	var target_note = active_notes[lane_idx][0]
	var current_time = get_current_time()
	
	if target_note.type == "hold" and target_note.is_being_held:
		var tail_time = target_note.hit_time + target_note.duration
		var error = abs(tail_time - current_time)
		
		if error <= PERFECT_WINDOW:
			execute_release(target_note, lane_idx, "PERFECT")
		elif error <= GREAT_WINDOW:
			execute_release(target_note, lane_idx, "GREAT")
		elif error <= GOOD_WINDOW:
			execute_release(target_note, lane_idx, "GOOD")
		else:
			execute_release(target_note, lane_idx, "MISS")

func execute_hit(note, lane_idx, judgment):
	if judgment == "MISS":
		process_judgment("MISS")
		move_to_dead_notes(note, lane_idx)
		return
		
	if note.type == "tap":
		process_judgment(judgment)
		remove_note(note, lane_idx)
	elif note.type == "hold":
		note.is_being_held = true
		process_judgment(judgment) 

func execute_release(note, lane_idx, judgment):
	if judgment == "MISS":
		process_judgment("MISS")
		move_to_dead_notes(note, lane_idx)
	else:
		process_judgment(judgment)
		remove_note(note, lane_idx)


func process_judgment(judgment: String):
	judgment_label.text = judgment
	total_notes_processed += 1 
	
	var color = Color.WHITE
	if judgment == "MISS":
		combo = 0
		count_miss += 1
		color = Color(1.0, 0.0, 0.0, 1.0)
		if is_instance_valid(partner_windows): 
			partner_windows.update_animation(judgment) 
	else:
		combo += 1
		combo_label.text = "Combo\n" + str(combo)
		if combo > max_combo:
			max_combo = combo
			
		if judgment == "PERFECT": 
			count_perfect += 1
			score += (300 + perfect_bonus_score)
			total_accuracy_points += 100.0 
			color = Color(1.0, 1.0, 0.0, 1.0) 
			sound_effect.play()
			
		elif judgment == "GREAT": 
			count_great += 1
			score += 100
			total_accuracy_points += 80.0
			color = Color(0.867, 0.231, 0.773, 1.0)
			sound_effect.play()
			
		elif judgment == "GOOD": 
			count_good += 1
			score += 50
			total_accuracy_points += 50.0 
			color = Color(0.0, 1.0, 0.0, 1.0)
			sound_effect.play()
			
		if is_instance_valid(partner_windows): 
			partner_windows.update_animation(judgment) 
			
	score_label.text = "%07d" % score
	

	var current_accuracy = (total_accuracy_points / (total_notes_processed * 100.0)) * 100.0
	accuracy_label.text = "%.2f%%" % current_accuracy
	

	if judgment_tween and judgment_tween.is_valid():
		judgment_tween.kill() 
		
	judgment_tween = get_tree().create_tween()
	judgment_label.modulate = color
	judgment_label.modulate.a = 1.0
	judgment_label.scale = Vector2(0.5, 0.5) 
	judgment_tween.tween_property(judgment_label, "scale", Vector2(1.0, 1.0), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	judgment_tween.tween_interval(0.3)
	judgment_tween.tween_property(judgment_label, "modulate:a", 0.0, 0.2)
	
	if judgment != "MISS":
		if combo_tween and combo_tween.is_valid():
			combo_tween.kill() 
			
		combo_tween = get_tree().create_tween()
		combo_label.modulate.a = 1.0
		combo_label.scale = Vector2(0.8, 0.8) 
		combo_tween.tween_property(combo_label, "scale", Vector2(1.0, 1.0), 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		combo_label.text = ""

func remove_note(note, lane_idx):
	active_notes[lane_idx].erase(note)
	note.queue_free()

func move_to_dead_notes(note, lane_idx):
	active_notes[lane_idx].erase(note)
	dead_notes.append(note)
	note.modulate.a = 0.5

func partner_bonus():
	if Global.partner == "Tanuki Chan":
		perfect_bonus_score = 0
		PERFECT_WINDOW = 0.080 
		GREAT_WINDOW = 0.110  
		MISS_WINDOW = 0.250  
	elif Global.partner == "Gray":
		perfect_bonus_score = 50
		PERFECT_WINDOW = 0.050 
		GREAT_WINDOW = 0.100  
		MISS_WINDOW = 0.200  
