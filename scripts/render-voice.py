#!/usr/bin/env python3
"""Pre-render the Ukrainian warm-up phrases with a neural voice.

macOS has only the robotic compact Lesya for Ukrainian, so the built-in exercise names
and warm-up phrases ship as short clips in Resources/Voice/uk. Custom exercises are
still read by the system voice.

Needs Piper (pip install piper-tts==1.8.0) and the uk_UA-ukrainian_tts-medium voice
from https://huggingface.co/rhasspy/piper-voices (CC0). Run it with that Python:

    python -I scripts/render-voice.py <uk_UA-ukrainian_tts-medium.onnx> Resources/Voice/uk [--all]

Only missing clips are rendered, so existing ones stay byte for byte; --all redoes every
clip (after changing a text, delete its clip or pass --all).

Keys are exercise IDs from Model/Exercise.swift, the phrases WarmUpSession says and the
pet's chat lines from Model/PetChat.swift (emoji left out).
Stress marks (U+0301 after the vowel) keep the pronunciation right; SpeakerTests checks
that each text still matches the app's Ukrainian name.
"""
import json
import subprocess
import sys
import tempfile
import unicodedata
import wave
from pathlib import Path

from piper import PiperVoice, SynthesisConfig

SPEAKER = "mykyta"
LENGTH_SCALE = 0.85

A = "́"

CLIPS = {
    "reach": f"Тя{A}гнися до не{A}ба",
    "march": f"Ма{A}рш на мі{A}сці",
    "neck": f"Півко{A}ла ши{A}єю",
    "shoulders": f"Ко{A}ла плечи{A}ма",
    "arms": f"Ко{A}ла рука{A}ми",
    "chest": f"Розкри{A}й гру{A}ди",
    "twist": f"Скру{A}чування ко{A}рпусу",
    "sidebend": f"На{A}хили в сто{A}рони",
    "hips": f"Ко{A}ла стегна{A}ми",
    "calves": f"Підйо{A}ми на носки{A}",
    "squats": f"Присіда{A}ння до стільця{A}",
    "hamstrings": f"На{A}хил уни{A}з",
    "wrists": f"Розтя{A}жка зап'я{A}стків",
    "shake": f"Струси{A} напру{A}гу",
    "chintuck": f"Втя{A}гування підборі{A}ддя",
    "blades": f"Зве{A}дення лопа{A}ток",
    "backbend": f"Про{A}гин стоячи{A}",
    "ankles": f"Ко{A}ла стопа{A}ми",
    "deskpushups": f"Віджима{A}ння від сто{A}лу",
    "eyes": f"Пере{A}рва для оче{A}й",
    "breathe": f"Глибо{A}ке ди{A}хання",
    "rest": f"Відпочи{A}нок",
    "getReady": f"Приготу{A}йся",
    "greatJob": f"Чудо{A}ва робо{A}та!",
    "niceWork": f"Молоде{A}ць!",
    "preview": f"Час розім'я{A}тися. Ко{A}ла плечи{A}ма. Чудо{A}ва робо{A}та!",
    # The pet's chatter (Model/PetChat.swift).
    "chat-morning-1": f"До{A}брого ра{A}нку! Хай день бу{A}де до{A}брим.",
    "chat-morning-2": f"До{A}брого ра{A}нку! Спе{A}ршу ка{A}ва, а по{A}тім підко{A}римо світ.",
    "chat-morning-3": f"Приві{A}т-приві{A}т! Я вже на те{A}бе чека{A}ю.",
    "chat-morning-4": f"До{A}брого ра{A}нку! Потягни{A}ся, як кіт, перш ніж сіда{A}ти.",
    "chat-day-1": f"Приві{A}т! Як до{A}бре, що ти тут.",
    "chat-day-2": f"До{A}брого дня! Зробі{A}мо ре{A}шту дня кла{A}сною.",
    "chat-evening-1": f"До{A}брий ве{A}чір! Ті{A}льки не заси{A}джуйся допізна{A}, до{A}бре?",
    "chat-evening-2": f"До{A}брий ве{A}чір! Вмика{A}ю за{A}тишний режи{A}м.",
    "chat-back-1": f"З пове{A}рненням! Твій стіле{A}ць під на{A}глядом.",
    "chat-back-2": f"Ось і ти! Без те{A}бе було{A} ну{A}дно.",
    "chat-back-3": f"Уже{A} тут? Кла{A}сна пере{A}рва!",
    "chat-back-4": f"З пове{A}рненням! Продо{A}вжуємо?",
    "chat-lunch-1": f"Час обі{A}дати! Смачно{A}го.",
    "chat-lunch-2": f"Відійди{A} від екра{A}на й з'їж щось смачне{A}ньке.",
    "chat-lunch-3": f"Обі{A}дня пере{A}рва! На{A}віть улю{A}бленцям потрі{A}бні смако{A}лики.",
    "chat-bye-1": f"На сього{A}дні все! До за{A}втра.",
    "chat-bye-2": f"Робо{A}чий день скінчи{A}вся. Час відпочива{A}ти!",
    "chat-bye-3": f"Відклади{A} спра{A}ви й займи{A}ся чи{A}мось приє{A}мним.",
    "chat-bye-4": f"Сього{A}дні була{A} кла{A}сна робо{A}та. Бува{A}й!",
    "chat-weekend-1": f"Га{A}рних вихідни{A}х!",
    "chat-weekend-2": f"Режи{A}м вихідни{A}х уві{A}мкнено. До зу{A}стрічі!",
    "chat-joke-1": f"Ціка{A}вий факт: стіле{A}ць сумува{A}тиме за тобо{A}ю ме{A}нше, ніж здає{A}ться.",
    "chat-joke-2": f"Мо{A}же, ковто{A}к води{A}? Мені{A} не мо{A}жна, я з пі{A}кселів.",
    "chat-joke-3": f"Пле{A}чі бі{A}ля вух? Опусти{A} їх. О, так кра{A}ще.",
    "chat-joke-4": f"Клі{A}пни! О{A}чі попроси{A}ли тобі{A} це переда{A}ти.",
    "chat-joke-5": f"По{A}ки ти друку{A}єш, я роблю{A} присіда{A}ння. Ми чудо{A}ва кома{A}нда.",
    "chat-joke-6": f"Глибо{A}кий вдих… і ви{A}дих. Безкошто{A}вне оно{A}влення встано{A}влено.",
    "chat-joke-7": f"Переві{A}рка поста{A}ви! Ме{A}нше круаса{A}на, бі{A}льше баге{A}та.",
    "chat-joke-8": f"Якщо{A} що, я тут, розтя{A}гуюсь. Як завжди{A}.",
    "chat-joke-9": f"Дзвони{A}в твій спи{A}сок справ. Ка{A}же: спе{A}ршу пере{A}рва.",
    "chat-joke-10": f"Мале{A}ньке нага{A}дування: у те{A}бе все вихо{A}дить. От і все.",
    "chat-joke-11": f"Глянь у вікно{A}. Світ до{A}сі на мі{A}сці.",
    "chat-joke-12": f"Ла{A}пки в ме{A}не мале{A}нькі, а мрі{A}ї про прогу{A}лянку вели{A}кі.",
    "chat-joke-13": f"Поворуши{A} па{A}льцями ніг. Ніхто{A} не дізна{A}ється.",
}


def main():
    model, out = sys.argv[1], Path(sys.argv[2])
    redo = "--all" in sys.argv[3:]
    out.mkdir(parents=True, exist_ok=True)
    voice = PiperVoice.load(model)
    config = SynthesisConfig(speaker_id=voice.config.speaker_id_map[SPEAKER], length_scale=LENGTH_SCALE)
    rendered = 0
    with tempfile.TemporaryDirectory() as tmp:
        for key, text in CLIPS.items():
            if not redo and (out / f"{key}.m4a").exists():
                continue
            # Piper has no phoneme for an ellipsis; a comma keeps the pause.
            spoken = text.replace("…", ",")
            spoken = spoken if spoken.endswith(("!", ".", "?")) else spoken + "."
            wav_path = Path(tmp) / f"{key}.wav"
            with wave.open(str(wav_path), "wb") as wav:
                voice.synthesize_wav(unicodedata.normalize("NFD", spoken.lower()), wav, syn_config=config)
            subprocess.run(["afconvert", "-f", "m4af", "-d", "aac", "-b", "48000", str(wav_path), str(out / f"{key}.m4a")],
                           check=True)
            rendered += 1
    manifest = {
        "voice": f"uk_UA-ukrainian_tts-medium/{SPEAKER}",
        "source": "https://huggingface.co/rhasspy/piper-voices/tree/main/uk/uk_UA/ukrainian_tts/medium",
        "license": "CC0 (voice model card)",
        "engine": "piper-tts 1.8.0",
        "lengthScale": LENGTH_SCALE,
        "clips": CLIPS,
    }
    (out / "clips.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"{rendered} rendered, {len(CLIPS)} clips in {out}")


if __name__ == "__main__":
    main()
