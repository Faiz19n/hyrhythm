extends Control
@warning_ignore("unused_parameter")

@onready var login_window = $LoginWindow
@onready var signup_window = $SignUpWindow

# --- INPUT & TOMBOL LOGIN ---
@onready var login_user_input = $LoginWindow/VBoxContainer/MarginContainer/Username
@onready var login_pass_input = $LoginWindow/VBoxContainer/MarginContainer5/Password
@onready var btn_login = $LoginWindow/VBoxContainer/MarginContainer6/LoginButton
@onready var btn_to_signup = $LoginWindow/VBoxContainer/MarginContainer7/ToSignUpButton

# --- SIGN UP ---
@onready var signup_user_input = $SignUpWindow/VBoxContainer/MarginContainer/Username
@onready var signup_pass_input = $SignUpWindow/VBoxContainer/MarginContainer5/Password
@onready var signup_repass_input = $SignUpWindow/VBoxContainer/MarginContainer9/ReenterPassword
@onready var btn_signup = $SignUpWindow/VBoxContainer/MarginContainer6/SignUpButton # Di node-mu namanya LoginButton
@onready var btn_to_login = $SignUpWindow/VBoxContainer/MarginContainer7/ToLoginButton

# --- HTTP REQUEST ---
@onready var http_login = $HTTPRequestLogin
@onready var http_register = $HTTPRequestRegister

func _ready():
	# Kondisi awal: Tampilkan Login, sembunyikan Sign Up
	login_window.show()
	signup_window.hide()
	
	# Hubungkan tombol perpindahan UI
	btn_to_signup.pressed.connect(_show_signup)
	btn_to_login.pressed.connect(_show_login)
	
	# Hubungkan tombol aksi
	btn_login.pressed.connect(_on_login_pressed)
	btn_signup.pressed.connect(_on_signup_pressed)
	
	# Hubungkan respon dari server
	http_login.request_completed.connect(_on_login_completed)
	http_register.request_completed.connect(_on_register_completed)


func _show_signup():
	login_window.hide()
	signup_window.show()

func _show_login():
	signup_window.hide()
	login_window.show()

func _on_login_pressed():
	var username = login_user_input.text
	var password = login_pass_input.text
	
	if username == "" or password == "":
		print("Username dan Password harus diisi!")
		return
		

	var data = {"username": username, "password": password}
	var json_data = JSON.stringify(data)
	var headers = ["Content-Type: application/json"]
	
	print("Mencoba Login...")
	http_login.request("http://127.0.0.1:8000/api/login/", headers, HTTPClient.METHOD_POST, json_data)

func _on_signup_pressed():
	var username = signup_user_input.text
	var password = signup_pass_input.text
	var repassword = signup_repass_input.text
	
	if username == "" or password == "":
		print("Data tidak boleh kosong!")
		return
	if password != repassword:
		print("Password tidak cocok!")
		return
		
	var data = {"username": username, "password": password}
	var json_data = JSON.stringify(data)
	var headers = ["Content-Type: application/json"]
	
	print("Mencoba Mendaftar...")
	http_register.request("http://127.0.0.1:8000/api/register/", headers, HTTPClient.METHOD_POST, json_data)


@warning_ignore("unused_parameter")
func _on_login_completed(result, response_code, headers, body):
	if response_code == 200:
		var response = JSON.parse_string(body.get_string_from_utf8())
		print("Login Berhasil!")
		
		Global.current_username = response["username"]
		Global.is_logged_in = true
		
		if response.has("scroll_speed"):
			Global.current_scroll_speed = response["scroll_speed"]
			print("Scroll speed dimuat: ", Global.current_scroll_speed)
			
		if response.has("partner"):
			Global.partner = response["partner"]
			print("Partner saat ini: ", Global.partner)
		get_tree().change_scene_to_file("res://scene/music_select.tscn")


func _on_register_completed(result, response_code, headers, body):
	if response_code == 201 or response_code == 200:
		print("Daftar Berhasil! Silakan Login.")
		_show_login() # Kembalikan ke layar login
	else:
		print("Gagal Mendaftar! Username mungkin sudah terpakai.")
