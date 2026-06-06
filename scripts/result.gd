extends Control
@warning_ignore("unused_parameter")
# Referensi label data
@onready var score_label = $Window/DetailsPanel/ScoreLabel
@onready var accuracy_label = $Window/DetailsPanel/AccuracyLabel
@onready var title_label = $Window/DetailsPanel/TitleLabel
@onready var combo_label = $Window/DetailsPanel/ComboLabel
# Referensi di dalam SidePanel/VBoxContainer (sesuaikan dengan screenshot-mu)
@onready var perfect_label = $Window/SidePanel/VBoxContainer/MarginContainer/PerfectLabel
@onready var great_label = $Window/SidePanel/VBoxContainer/MarginContainer2/GreatLabel
@onready var good_label = $Window/SidePanel/VBoxContainer/MarginContainer3/GoodLabel
@onready var miss_label = $Window/SidePanel/VBoxContainer/MarginContainer4/MissLabel

# Referensi tombol
@onready var back_button = $Window/DetailsPanel/BackButton
@onready var replay_button = $Window/DetailsPanel/ReplayButton
@onready var cover_image = $Window/DetailsPanel/CoverImage

@onready var http_save_score = $HTTPRequestSaveScore

func _ready():
	if Global.selected_cover_path != "":
		var img = Image.load_from_file(Global.selected_cover_path)
		if img:
			cover_image.texture = ImageTexture.create_from_image(img)
	else:
		
		cover_image.texture = null
	

	perfect_label.text = "Perfect : " + str(Global.perfect_count)
	great_label.text = "Great : " + str(Global.great_count)
	good_label.text = "Good : " + str(Global.good_count)
	miss_label.text = "Miss : " + str(Global.miss_count)
	title_label.text = Global.selected_song_title
	combo_label.text = "MAX Combo : " + str(Global.max_combo)

	accuracy_label.text = "%.2f%%" % Global.final_accuracy
	
	score_label.text = "Score : " + str(Global.final_score)
	
	back_button.pressed.connect(_on_back_pressed)
	replay_button.pressed.connect(_on_replay_pressed)
	
	http_save_score.request_completed.connect(_on_save_score_completed)
	
	
	_send_score_to_server()

# --- FUNGSI MENGIRIM SKOR ---
func _send_score_to_server():
	if not Global.is_logged_in or Global.current_username == "":
		print("Pemain belum login, skor tidak disimpan ke server.")
		return
		
	print("Sedang mengirim skor ke server...")
	
	var data = {
		"username": Global.current_username, 
		"partner": Global.partner,
		"selected_song_title": Global.selected_song_title,
		"selected_difficulty": Global.selected_difficulty,
		"final_score": Global.final_score,
		"final_accuracy": Global.final_accuracy,
		"max_combo": Global.max_combo,
		"perfect_count": Global.perfect_count,
		"great_count": Global.great_count,
		"good_count": Global.good_count,
		"miss_count": Global.miss_count
	}
	
	var json_data = JSON.stringify(data)
	var headers = ["Content-Type: application/json"]
	http_save_score.request("http://127.0.0.1:8000/api/save_score/", headers, HTTPClient.METHOD_POST, json_data)


@warning_ignore("unused_parameter")
func _on_save_score_completed(result, response_code, headers, body):
	if response_code == 200:
		print("Sukses! Skor berhasil masuk ke Database MongoDB.")
	else:
		print("Gagal mengirim skor. Kode Error: ", response_code)
func _on_back_pressed():
	get_tree().change_scene_to_file("res://scene/music_select.tscn")

func _on_replay_pressed():
	get_tree().change_scene_to_file("res://scene/game.tscn")
