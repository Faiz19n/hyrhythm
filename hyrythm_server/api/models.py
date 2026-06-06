from mongoengine import Document, StringField, IntField, FloatField, DateTimeField
import datetime

# --- TABEL AKUN PEMAIN DI MONGODB ---
class Player(Document):
    username = StringField(max_length=100, unique=True, required=True)
    password = StringField(max_length=255, required=True)
    scroll_speed = FloatField(default=800.0) 
    partner = StringField(default="Tanuki Chan")
    created_at = DateTimeField(default=datetime.datetime.utcnow)

    meta = {'collection': 'players'}

# --- TABEL SKOR GAME DI MONGODB ---
class ScoreHistory(Document):
    username = StringField(max_length=100, required=True)
    partner = StringField(max_length=50)
    selected_song_title = StringField(max_length=200, required=True)
    selected_difficulty = StringField(max_length=50)
    final_score = IntField(default=0)
    final_accuracy = FloatField(default=0.0)
    max_combo = IntField(default=0)
    perfect_count = IntField(default=0)
    great_count = IntField(default=0)
    good_count = IntField(default=0)
    miss_count = IntField(default=0)
    played_at = DateTimeField(default=datetime.datetime.utcnow)

    meta = {
        'collection': 'score_history'
    }