extends Control

const ranking_scene = preload("res://scene/ranking.tscn")
const account_scene = preload("res://scene/account.tscn")
# --- REFERENSI NODE UTAMA ---
@onready var item_list = $Window/ItemList
@onready var details_panel = $Window/DetailsPanel # <-- Pakai panel yang baru

# --- REFERENSI UI DI DALAM DETAILS PANEL ---
@onready var cover_image = $Window/DetailsPanel/CoverImage
@onready var partner_image = $Window/DetailsPanel/PartnerImage
@onready var title_label = $Window/DetailsPanel/TitleLabel
@onready var diff_option = $Window/DetailsPanel/DifficultyOption
@onready var partner_option = $Window/DetailsPanel/PartnerOption
@onready var speed_slider = $Window/DetailsPanel/SpeedSlider
@onready var speed_value_label = $Window/DetailsPanel/SpeedValueLabel
@onready var play_button = $Window/DetailsPanel/PlayButton
@onready var back_button = $Window/DetailsPanel/BackButton
@onready var account_button = $Window/SidePanel/AccountButton
@onready var side_panel = $Window/SidePanel
@onready var partner_detail = $Window/DetailsPanel/PartnerDetailLabel
@onready var http_settings = $HTTPRequestSettings
var partner: String 

var song_data = []

func _ready():
	side_panel.show()
	item_list.show()
	details_panel.hide()
	
	partner_option.add_item("Tanuki Chan",1)
	partner_option.add_item("Gray",2)
	_on_partner_option_item_selected(0)
	
	item_list.item_selected.connect(_on_item_list_selected)
	back_button.pressed.connect(_on_back_button_pressed)
	play_button.pressed.connect(_on_play_button_pressed)
	speed_slider.value_changed.connect(_on_speed_slider_changed)
	speed_slider.value = Global.current_scroll_speed
	speed_value_label.text = "Scroll Speed: " + str(speed_slider.value)
	
	load_songs("res://charts/")

func load_songs(path: String):
	var dir = DirAccess.open(path)
	if dir:
		dir.list_dir_begin()
		var folder_name = dir.get_next()
		while folder_name != "":
			if dir.current_is_dir() and not folder_name.begins_with("."):
				var full_folder_path = path + folder_name + "/"
				var song_info = parse_song_folder(folder_name, full_folder_path)
				
				if song_info["difficulties"].size() > 0:
					song_data.append(song_info)
					item_list.add_item(folder_name + ".mp3") # Masukkan judul ke ItemList
					
			folder_name = dir.get_next()

func parse_song_folder(folder_name: String, folder_path: String) -> Dictionary:
	var info = {
		"title": folder_name,
		"path": folder_path,
		"difficulties": [],
		"cover_path": ""
	}
	
	var dir = DirAccess.open(folder_path)
	if dir:
		dir.list_dir_begin()
		var file_name = dir.get_next()
		while file_name != "":
			if not dir.current_is_dir():
				# Deteksi file JSON untuk kesulitan
				if file_name.begins_with("map_") and file_name.ends_with(".json"):
					var diff_name = file_name.replace("map_", "").replace(".json", "")
					info["difficulties"].append(diff_name)
				
				# Deteksi gambar cover
				elif file_name.ends_with(".jpeg") or file_name.ends_with(".jpg") or file_name.ends_with(".png"):
					info["cover_path"] = folder_path + file_name
					
			file_name = dir.get_next()
	return info


func _on_item_list_selected(index: int):
	var song = song_data[index]
	
	# Set Judul
	title_label.text = song["title"]
	Global.selected_song_title = song["title"]
	print(Global.selected_song_title)
	# Set Cover Image
	if song["cover_path"] != "":
		var img = Image.load_from_file(song["cover_path"])
		if img:
			cover_image.texture = ImageTexture.create_from_image(img)
	else:
		cover_image.texture = null
		
	diff_option.clear()
	for diff in song["difficulties"]:
		diff_option.add_item(diff)
		
	item_list.hide()
	details_panel.show()
	side_panel.hide()

func _on_back_button_pressed():
	details_panel.hide()
	item_list.show()
	side_panel.show()
	item_list.deselect_all() 

func _on_speed_slider_changed(value):
	Global.current_scroll_speed = value
	speed_value_label.text = "Scroll Speed: " + str(value)
	
	_save_settings_to_server(value)

func _save_settings_to_server(new_speed):
	if not Global.is_logged_in: return
	
	var data = {"username": Global.current_username, "scroll_speed": new_speed}
	var json_data = JSON.stringify(data)
	var headers = ["Content-Type: application/json"]
	
	http_settings.request("http://127.0.0.1:8000/api/update_settings/", headers, HTTPClient.METHOD_POST, json_data)
	
func _on_play_button_pressed():
	var current_song = null
	for song in song_data:
		if song["title"] == title_label.text:
			current_song = song
			break
			
	if current_song == null: return
	
	var selected_diff = diff_option.get_item_text(diff_option.selected)
	var selected_partner = partner_option.get_item_text(partner_option.selected)
	
	var map_path = current_song["path"] + "map_" + selected_diff + ".json"
	var audio_path = current_song["path"] + "audio.mp3"
	
	# === KIRIM DATA KE GLOBAL ===
	Global.selected_map_path = map_path
	Global.selected_audio_path = audio_path
	Global.current_scroll_speed = speed_slider.value
	Global.partner = selected_partner
	Global.selected_cover_path = current_song["cover_path"] 
	Global.selected_song_title = current_song["title"]
	Global.selected_difficulty = selected_diff
	
	get_tree().change_scene_to_file("res://scene/game.tscn")

func _on_partner_option_item_selected(index: int) -> void:
	var current_id = partner_option.get_item_id(index)
	match current_id:
		1:
			partner_image.texture = load("res://assets/partner/tanukichan_portrait.png")
			partner_detail.text = "Give your more Perfect accuracy"
			Global.partner = "Tanuki Chan"
		2:
			partner_image.texture = load("res://assets/partner/gray_portrait.png")
			partner_detail.text = "Give your extra Perfect judgment point"
			Global.partner = "Gray Chan"
	
	print("Partner yang dipilih:" + Global.partner)
	_save_partner_to_server()

func _save_partner_to_server():
	if not Global.is_logged_in: return
	
	var data = {
		"username": Global.current_username, 
		"partner": Global.partner
	}
	var json_data = JSON.stringify(data)
	var headers = ["Content-Type: application/json"]
	
	http_settings.request("http://127.0.0.1:8000/api/update_settings/", headers, HTTPClient.METHOD_POST, json_data)

func _on_ranking_button_pressed():
	if Global.selected_song_title == "":
		print("Pilih lagu terlebih dahulu!")
		return
	var ranking_popup = ranking_scene.instantiate()
	add_child(ranking_popup)
	ranking_popup.init_leaderboard(Global.selected_song_title)

func _on_account_button_pressed():
	var account_popup = account_scene.instantiate()
	add_child(account_popup)
