extends Control

@onready var http_leaderboard = $HTTPLeaderboard
@onready var ranking_text = $ColorRect/MarginContainer/Window/RankingText
@onready var close_button = $ColorRect/MarginContainer/Window/BackButton

var song_title_target: String = ""

func init_leaderboard(song_title: String):
	song_title_target = song_title
	ranking_text.text = "[center]Memuat data dari server...[/center]"
	
	var target_url = "http://127.0.0.1:8000/api/get_leaderboard/?song_title=" + song_title.uri_encode()
	http_leaderboard.request(target_url)

func _ready():
	http_leaderboard.request_completed.connect(_on_http_leaderboard_completed)

func _on_close_pressed():
	queue_free()

@warning_ignore("unused_parameter")
func _on_http_leaderboard_completed(result, response_code, headers, body):
	if response_code == 200:
		var response = JSON.parse_string(body.get_string_from_utf8())
		var data = response["leaderboard"]
		
		var teks_tampilan = "[center][b]--- GLOBAL RANK ---[/b][/center]\n"
		teks_tampilan += "[center][color=#ff44e0]" + song_title_target + "[/color][/center]\n\n"
		
		if data.is_empty():
			teks_tampilan += "[center]Belum ada catatan skor untuk lagu ini.[/center]"
		else:
			for difficulty in data.keys():
				teks_tampilan += "[b][" + difficulty + "][/b]\n"
				var rank_number = 1
				for skor in data[difficulty]:
					teks_tampilan += str(rank_number) + ". " + skor["username"] + " - " + str(skor["score"]) + " (" + ("%.2f" % skor["accuracy"]) + "%)\n"
					rank_number += 1
				teks_tampilan += "\n"
				
		ranking_text.text = teks_tampilan
	else:
		ranking_text.text = "[center][color=red]Gagal memuat data dari database.[/color][/center]"
