import os
import zipfile
import json

def process_osz_files():
    # 1. Cari semua file .osz di folder tempat script ini berjalan
    osz_files = [f for f in os.listdir('.') if f.endswith('.osz')]
    
    if not osz_files:
        print("❌ Tidak ada file .osz yang ditemukan di folder ini.")
        return

    for osz_file in osz_files:
        print(f"\n📦 Memproses file: {osz_file}")
        
        # Buat folder output khusus untuk lagu ini
        folder_name = osz_file.replace('.osz', '')
        output_dir = os.path.join("output", folder_name)
        os.makedirs(output_dir, exist_ok=True)
        
        # Buka file .osz sebagai .zip
        with zipfile.ZipFile(osz_file, 'r') as zip_ref:
            # Cari semua file .osu di dalam archive
            osu_files = [f for f in zip_ref.namelist() if f.endswith('.osu')]
            
            audio_extracted = set() # Mencegah ekstrak file mp3 yang sama berkali-kali

            for osu_filename in osu_files:
                with zip_ref.open(osu_filename) as f:
                    # Baca isi text dari file .osu
                    content = f.read().decode('utf-8').splitlines()
                    
                # Setup Variabel Sementara
                mode = 0
                keys = 0
                metadata = {"title": "Unknown", "difficulty": "Normal"}
                audio_filename = ""
                notes = []
                current_section = ""

                # 2. Parsing file .osu baris demi baris
                for line in content:
                    line = line.strip()
                    if not line or line.startswith("//"): continue
                    
                    if line.startswith("[") and line.endswith("]"):
                        current_section = line
                        continue
                        
                    if current_section == "[General]":
                        if line.startswith("AudioFilename:"):
                            audio_filename = line.split(":", 1)[1].strip()
                        elif line.startswith("Mode:"):
                            mode = int(line.split(":", 1)[1].strip())
                    
                    elif current_section == "[Metadata]":
                        if line.startswith("Title:"):
                            metadata["title"] = line.split(":", 1)[1].strip()
                        elif line.startswith("Version:"):
                            metadata["difficulty"] = line.split(":", 1)[1].strip()
                            
                    elif current_section == "[Difficulty]":
                        if line.startswith("CircleSize:"):
                            keys = float(line.split(":", 1)[1].strip())
                            
                    elif current_section == "[HitObjects]":
                        # Cekatan Awal: Pastikan ini Mode 3 (Mania) dan 4 Keys
                        if mode != 3 or keys != 4:
                            break # Hentikan membaca file ini, lanjut ke file .osu berikutnya
                            
                        tokens = line.split(",")
                        if len(tokens) >= 5:
                            x = int(tokens[0])
                            time_ms = int(tokens[2])
                            type_flag = int(tokens[3])
                            
                            # Konversi X osu! (0-512) ke Lane Godot (1-4)
                            lane = int(x * 4 / 512) + 1
                            lane = max(1, min(4, lane))
                            
                            time_sec = time_ms / 1000.0 # Konversi milidetik ke detik
                            
                            if type_flag & 128: # Flag 128 = Hold Note di osu!mania
                                end_time_ms = int(tokens[5].split(":")[0])
                                duration = (end_time_ms - time_ms) / 1000.0
                                notes.append({
                                    "time": round(time_sec, 3),
                                    "lane": lane,
                                    "type": "hold",
                                    "duration": round(duration, 3)
                                })
                            else: # Tap Note
                                notes.append({
                                    "time": round(time_sec, 3),
                                    "lane": lane,
                                    "type": "tap"
                                })
                
                # 3. Simpan data jika file tersebut valid (4K Mania)
                if mode == 3 and keys == 4 and notes:
                    notes.sort(key=lambda n: n["time"]) # Urutkan dari waktu awal
                    
                    # Bersihkan nama kesulitan dari karakter aneh agar aman jadi nama file
                    safe_diff_name = "".join([c for c in metadata["difficulty"] if c.isalnum() or c==' ']).rstrip()
                    json_filename = f"map_{safe_diff_name.replace(' ', '_')}.json"
                    json_path = os.path.join(output_dir, json_filename)
                    
                    chart_data = {
                        "song_metadata": metadata,
                        "notes": notes
                    }
                    
                    # Tulis file JSON
                    with open(json_path, 'w', encoding='utf-8') as jf:
                        json.dump(chart_data, jf, indent=4)
                    print(f"  ✅ Map tersimpan: {json_filename} ({len(notes)} note)")

                    # 4. Ekstrak file MP3/OGG (Hanya dilakukan sekali per lagu)
                    if audio_filename and audio_filename not in audio_extracted:
                        try:
                            source_audio = zip_ref.open(audio_filename)
                            target_audio_path = os.path.join(output_dir, audio_filename)
                            with open(target_audio_path, "wb") as taf:
                                taf.write(source_audio.read())
                            audio_extracted.add(audio_filename)
                            print(f"  🎵 Audio diekstrak: {audio_filename}")
                        except KeyError:
                            print(f"  ⚠️ Audio '{audio_filename}' tidak ditemukan di archive.")

if __name__ == "__main__":
    print("Mencari file .osz di folder saat ini...")
    process_osz_files()
    print("\n🎉 Proses Selesai! Silakan cek folder 'output'.")