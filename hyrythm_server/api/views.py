from rest_framework.decorators import api_view
from rest_framework.response import Response
from django.contrib.auth.hashers import make_password, check_password
from .models import ScoreHistory, Player
from django.shortcuts import render, redirect
from django.contrib.auth.hashers import check_password

# 1. Pintu Masuk untuk REGISTER
@api_view(['POST'])
def register_player(request):
    data = request.data
    username = data.get('username')
    password = data.get('password')
    
    # Cek apakah username sudah ada di MongoDB
    if Player.objects(username=username).first():
        return Response({"error": "Username sudah terpakai!"}, status=400)
        
    # Enkripsi password agar aman, lalu simpan ke MongoDB
    hashed_password = make_password(password)
    new_player = Player(username=username, password=hashed_password)
    new_player.save()
    
    return Response({"message": "Daftar berhasil!"}, status=201)

# 2. Pintu Masuk untuk LOGIN
# Update fungsi login_player
@api_view(['POST'])
def login_player(request):
    data = request.data
    username = data.get('username')
    password = data.get('password')
    player = Player.objects(username=username).first()
    
    
    if player and check_password(password, player.password):
        return Response({
            "message": "Login berhasil!", 
            "username": player.username,
            "scroll_speed": player.scroll_speed,
            "partner": player.partner
        }, status=200)
    else:
        return Response({"error": "Username atau Password salah!"}, status=400)

# Tambahkan fungsi baru untuk update settings
@api_view(['POST'])
def update_settings(request):
    data = request.data
    username = data.get('username')
    new_speed = data.get('scroll_speed')
    
    player = Player.objects(username=username).first()
    if player:
        # Update speed jika dikirim
        if 'scroll_speed' in data:
            player.scroll_speed = data['scroll_speed']
        # Update partner jika dikirim
        if 'partner' in data:
            player.partner = data['partner']
            
        player.save()
        return Response({"message": "Settings updated!"}, status=200)
    return Response({"error": "User not found"}, status=404)

# 3. Pintu Masuk untuk MENYIMPAN SKOR
@api_view(['POST'])
def save_score(request):
    data = request.data
    try:
        score = ScoreHistory(
            username=data['username'],
            partner=data.get('partner', ''),
            selected_song_title=data['selected_song_title'],
            selected_difficulty=data['selected_difficulty'],
            final_score=data['final_score'],
            final_accuracy=data['final_accuracy'],
            max_combo=data['max_combo'],
            perfect_count=data['perfect_count'],
            great_count=data['great_count'],
            good_count=data['good_count'],
            miss_count=data['miss_count']
        )
        score.save()
        return Response({"message": "Score berhasil disimpan ke database!"}, status=200)
    except Exception as e:
        return Response({"error": str(e)}, status=400)
    
# ==========================================
# WEB VIEWS (HALAMAN HTML)
# ==========================================

# 1. Halaman Utama
def web_index(request):
    return render(request, 'index.html')

def web_menu(request):
    if 'username' not in request.session:
        return redirect('web_login')
    return render(request, 'menu.html', {'username': request.session['username']})

# --- 1. UBAH FUNGSI LOGIN ---
def web_login(request):
    if request.method == 'POST':
        u = request.POST.get('username')
        p = request.POST.get('password')
        player = Player.objects(username=u).first()
        
        if player and check_password(p, player.password):
            request.session['username'] = player.username
            return redirect('web_menu') # <-- SEKARANG MENGARAH KE MENU!
        else:
            return render(request, 'login.html', {'error': 'Username/Password salah!'})
            
    return render(request, 'login.html')

# Tambahkan fungsi ini di api/views.py
def web_register(request):
    if request.method == 'POST':
        u = request.POST.get('username')
        p = request.POST.get('password')
        
        # Cek apakah username sudah ada
        if Player.objects(username=u).first():
            return render(request, 'register.html', {'error': 'Username sudah terpakai!'})
            
        # Simpan user baru
        hashed_password = make_password(p)
        new_player = Player(username=u, password=hashed_password)
        new_player.save()
        
        return redirect('web_login') # Setelah daftar, lempar ke login
        
    return render(request, 'register.html')


def web_leaderboard(request):
    selected_song = request.GET.get('song') # Mengecek apakah URL memiliki ?song=...
    
    if selected_song:
        # JIKA ADA JUDUL LAGU YANG DIPILIH: Panggil leaderboard_detail.html
        all_scores = ScoreHistory.objects(selected_song_title=selected_song).order_by('-final_score')
        
        grouped_scores = {}
        for score in all_scores:
            diff = score.selected_difficulty
            if diff not in grouped_scores:
                grouped_scores[diff] = []
            
            if not any(s.username == score.username for s in grouped_scores[diff]):
                if len(grouped_scores[diff]) < 10: 
                    grouped_scores[diff].append(score)
        
        return render(request, 'leaderboard_detail.html', {
            'song_title': selected_song,
            'grouped_scores': grouped_scores
        })
        
    else:
        unique_songs = ScoreHistory.objects.distinct('selected_song_title')
        
        return render(request, 'leaderboard_search.html', {'songs': unique_songs})
    
# 4. Halaman Ranking Album (Dinamis)
def web_album(request, album_name):
    # Mengambil Top 10 Skor untuk lagu/album tertentu dari MongoDB
    top_scores = ScoreHistory.objects(selected_song_title=album_name).order_by('-final_score').limit(10)
    return render(request, 'album.html', {'scores': top_scores, 'album_name': album_name})

# 5. Halaman Pengaturan Akun
def web_settings(request):
    # Cek apakah pemain sudah login
    if 'username' not in request.session:
        return redirect('web_login')
        
    player = Player.objects(username=request.session['username']).first()
    
    if request.method == 'POST':
        action = request.POST.get('action')
        
        # Jika tombol Save ditekan
        if action == 'update':
            player.scroll_speed = float(request.POST.get('scroll_speed', 800))
            player.partner = request.POST.get('partner', 'None')
            player.save()
            
        # Jika tombol Hapus Akun ditekan
        elif action == 'delete':
            player.delete() # Hapus dari MongoDB
            del request.session['username'] # Hapus sesi login
            return redirect('web_index')
            
    return render(request, 'settings.html', {'player': player})

# 6. Fungsi Logout
def web_logout(request):
    if 'username' in request.session:
        del request.session['username']
    return redirect('web_index')



# 7. Fungsi mengambil data untuk halaman rangking album dan leaderboard
@api_view(['GET'])
def api_get_leaderboard(request):
    song_title = request.GET.get('song_title')
    if not song_title:
        return Response({"error": "Judul lagu tidak dikirim"}, status=400)
    
    # Ambil semua skor untuk lagu ini dari yang tertinggi
    all_scores = ScoreHistory.objects(selected_song_title=song_title).order_by('-final_score')
    
    grouped_scores = {}
    for score in all_scores:
        diff = score.selected_difficulty
        if diff not in grouped_scores:
            grouped_scores[diff] = []
        
        # Pastikan 1 pemain hanya muncul 1 kali per kesulitan (High Score)
        if not any(s['username'] == score.username for s in grouped_scores[diff]):
            if len(grouped_scores[diff]) < 10: # Ambil Top 10 saja
                grouped_scores[diff].append({
                    "username": score.username,
                    "score": score.final_score,
                    "accuracy": score.final_accuracy
                })
                
    return Response({"leaderboard": grouped_scores}, status=200)

@api_view(['GET'])
def api_get_history(request):
    username = request.GET.get('username')
    if not username:
        return Response({"error": "Username tidak dikirim"}, status=400)
        
    # Ambil 10 riwayat bermain terakhir
    history = ScoreHistory.objects(username=username).order_by('-played_at').limit(10)
    
    history_data = []
    for h in history:
        history_data.append({
            "song": h.selected_song_title,
            "difficulty": h.selected_difficulty,
            "score": h.final_score,
            "accuracy": h.final_accuracy,
            "date": h.played_at.strftime("%Y-%m-%d %H:%M") # Format waktu
        })
        
    return Response({"history": history_data}, status=200)

@api_view(['POST'])
def api_delete_account(request):
    username = request.data.get('username')
    
    player = Player.objects(username=username).first()
    if player:
        player.delete()
        # Opsional: Jika ingin riwayat skornya ikut terhapus, aktifkan baris di bawah
        ScoreHistory.objects(username=username).delete()
        return Response({"message": "Akun berhasil dihapus"}, status=200)
        
    return Response({"error": "Akun tidak ditemukan"}, status=404)