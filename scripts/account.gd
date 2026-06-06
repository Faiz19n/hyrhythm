extends Control

@onready var http_history = $HTTPHistory
@onready var http_delete = $HTTPDelete
@onready var history_text = $ColorRect/MarginContainer/Window/HistoryText
@onready var close_button = $ColorRect/MarginContainer/Window/BackButton
@onready var logout_button = $ColorRect/MarginContainer/Window/LogOutButton
@onready var delete_button = $ColorRect/MarginContainer/Window/DeleteButton

@onready var delete_confirmation = $DeleteConfirmation

func _ready():
	history_text.bbcode_enabled = true
	history_text.text = "[center]Memuat riwayat bermain...[/center]"
	
	close_button.pressed.connect(_on_close_pressed)
	logout_button.pressed.connect(_on_logout_pressed)
	delete_button.pressed.connect(_on_delete_pressed)
	
	http_history.request_completed.connect(_on_http_history_completed)
	http_delete.request_completed.connect(_on_http_delete_completed)
	
	var target_url = "http://127.0.0.1:8000/api/get_history/?username=" + Global.current_username.uri_encode()
	http_history.request(target_url)

@warning_ignore("unused_parameter")
func _on_http_history_completed(result, response_code, headers, body):
	if response_code == 200:
		var response = JSON.parse_string(body.get_string_from_utf8())
		var history_data = response["history"]
		
		var teks = "[center][b]--- RECENT PLAYS ---[/b][/center]\n"
		teks += "[center][color=#ff44e0]" + Global.current_username + "[/color][/center]\n\n"
		
		if history_data.is_empty():
			teks += "[center]Belum ada riwayat permainan. Ayo mainkan lagunya![/center]"
		else:
			for h in history_data:
				teks += "[color=#aaaaaa]" + h["date"] + "[/color] | [b]" + h["song"] + "[/b] [" + h["difficulty"] + "]\n"
				teks += "Score: " + str(h["score"]) + " | Acc: " + str(h["accuracy"]) + "%\n\n"
		
		history_text.text = teks
	else:
		history_text.text = "[center][color=red]Gagal terhubung ke database server.[/color][/center]"

func _on_close_pressed():
	queue_free()

func _on_logout_pressed():
	Global.current_username = ""
	Global.is_logged_in = false
	Global.partner = "None"
	get_tree().change_scene_to_file("res://scene/auth_page.tscn")

func _on_delete_pressed():

	delete_confirmation.dialog_text = "Tindakan ini tidak bisa dibatalkan!\nApakah kamu yakin ingin menghapus akun '" + Global.current_username + "' secara permanen?"
	delete_confirmation.popup_centered()

func _on_delete_confirmed():
	history_text.text = "[center][color=red]Memproses penghapusan akun...[/color][/center]"
	
	var data_kirim = {"username": Global.current_username}
	var json_data = JSON.stringify(data_kirim)
	var headers = ["Content-Type: application/json"]
	
	http_delete.request("http://127.0.0.1:8000/api/delete_account/", headers, HTTPClient.METHOD_POST, json_data)

@warning_ignore("unused_parameter")
func _on_http_delete_completed(result, response_code, headers, body):
	if response_code == 200:
		_on_logout_pressed()
	else:
		history_text.text = "[center][color=red]Gagal menghapus akun. Coba lagi.[/color][/center]"
