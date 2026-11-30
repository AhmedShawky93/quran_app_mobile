import urllib.request
import ssl
import json
import os
import re

ctx = ssl._create_unverified_context()
headers = {'User-Agent': 'Mozilla/5.0'}

base_dir = r"d:\my work\Quraan\quran_app_mobile\assets\data"
os.makedirs(os.path.join(base_dir, "surahs"), exist_ok=True)

def strip_tashkeel(text):
    # Remove Arabic diacritics for simple search text
    tashkeel = re.compile(r'[\u0617-\u061A\u064B-\u0652\u0670\u06D6-\u06DC\u06DF-\u06E8\u06EA-\u06ED]')
    clean = tashkeel.sub('', text)
    clean = clean.replace('ٱ', 'ا').replace('إ', 'ا').replace('أ', 'ا').replace('آ', 'ا')
    return clean.strip()

print("1. Fetching Surahs list...")
surah_meta_url = 'https://raw.githubusercontent.com/semarketir/quranjson/master/source/surah.json'
req = urllib.request.Request(surah_meta_url, headers=headers)
with urllib.request.urlopen(req, context=ctx, timeout=15) as resp:
    surah_meta_raw = json.loads(resp.read().decode('utf-8'))

surahs_clean = []
for idx, s in enumerate(surah_meta_raw, start=1):
    rev_type = "مكية" if s.get("type", "").lower() == "makkiyah" else "مدنية"
    surahs_clean.append({
        "id": idx,
        "nameAr": s.get("titleAr", "").replace('\ufeff', '').strip(),
        "nameEn": s.get("title", "").strip(),
        "revelationType": rev_type,
        "totalVerses": s.get("count", 0)
    })

surahs_file = os.path.join(base_dir, "surahs.json")
with open(surahs_file, 'w', encoding='utf-8') as f:
    json.dump(surahs_clean, f, ensure_ascii=False, indent=2)
print(f"Saved {len(surahs_clean)} surahs to {surahs_file}")

print("2. Downloading verses for all 114 Surahs...")
verse_global_id = 1
for s_id in range(1, 115):
    url = f'https://raw.githubusercontent.com/semarketir/quranjson/master/source/surah/surah_{s_id}.json'
    req = urllib.request.Request(url, headers=headers)
    try:
        with urllib.request.urlopen(req, context=ctx, timeout=15) as resp:
            data = json.loads(resp.read().decode('utf-8'))
            verses_dict = data.get('verse', {})
            surah_verses = []
            
            # Sorted by verse number
            sorted_keys = sorted(verses_dict.keys(), key=lambda k: int(k.split('_')[1]))
            for k in sorted_keys:
                v_num = int(k.split('_')[1])
                text_uthmani = verses_dict[k].replace('\ufeff', '').strip()
                text_simple = strip_tashkeel(text_uthmani)
                surah_verses.append({
                    "id": verse_global_id,
                    "surahId": s_id,
                    "verseNumber": v_num,
                    "textUthmani": text_uthmani,
                    "textSimple": text_simple
                })
                verse_global_id += 1

            s_path = os.path.join(base_dir, "surahs", f"{s_id}.json")
            with open(s_path, 'w', encoding='utf-8') as f:
                json.dump(surah_verses, f, ensure_ascii=False)
            print(f"Surah {s_id:3d}/114 ({surahs_clean[s_id-1]['nameAr']}) downloaded: {len(surah_verses)} verses.")
    except Exception as e:
        print(f"Error on Surah {s_id}: {e}")

print("Finished downloading complete Quran dataset successfully!")
