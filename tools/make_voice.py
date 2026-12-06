"""Records every line the game says with a Kokoro voice, into assets/voice/<key>.ogg.

    build/voice-env/bin/python tools/make_voice.py bf_lily        # record missing lines
    build/voice-env/bin/python tools/make_voice.py bf_lily --all  # re-record everything

First list the lines with:  Godot --headless --path . --script res://tools/voice_lines.gd
Changing the voice re-records everything (the voice name is kept in assets/voice/VOICE.txt).
"""
import json, os, subprocess, sys, tempfile, time
import numpy as np, soundfile as sf
from kokoro_onnx import Kokoro

OUT = "assets/voice"
SPEED = 0.92  # a touch slower than normal, for a young listener


def trim(audio, sr, pad=0.05, thresh=0.01):
    loud = np.where(np.abs(audio) > thresh)[0]
    if len(loud) == 0:
        return audio
    a = max(0, loud[0] - int(sr * pad))
    b = min(len(audio), loud[-1] + int(sr * pad))
    return audio[a:b]


def main():
    voice = sys.argv[1]
    redo = "--all" in sys.argv
    lang = "en-gb" if voice.startswith("b") else "en-us"
    os.makedirs(OUT, exist_ok=True)
    marker = os.path.join(OUT, "VOICE.txt")
    old = open(marker).read().strip() if os.path.exists(marker) else None
    if old != voice or redo:
        # New (or unknown) voice: clear old clips first so voices never mix, even if
        # this run is stopped part way.
        for f in os.listdir(OUT):
            if f.endswith(".ogg") or f.endswith(".ogg.import"):
                os.remove(os.path.join(OUT, f))
    open(marker, "w").write(voice + "\n")
    redo = False
    lines = json.load(open("build/voice_lines.json"))
    k = Kokoro("build/kokoro/kokoro-v1.0.onnx", "build/kokoro/voices-v1.0.bin")
    todo = [(key, text) for key, text in lines.items()
            if redo or not os.path.exists(os.path.join(OUT, key + ".ogg"))]
    print(f"{len(todo)} of {len(lines)} lines to record with {voice}")
    start = time.time()
    with tempfile.TemporaryDirectory() as tmp:
        for i, (key, text) in enumerate(todo):
            audio, sr = k.create(text, voice=voice, speed=SPEED, lang=lang)
            wav = os.path.join(tmp, "line.wav")
            sf.write(wav, trim(audio, sr), sr)
            subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", wav, "-ac", "1",
                            "-ar", "22050", "-c:a", "libvorbis", "-q:a", "0",
                            os.path.join(OUT, key + ".ogg")], check=True)
            if i % 100 == 99:
                print(f"  {i + 1}/{len(todo)}  ({time.time() - start:.0f}s)", flush=True)
    # Remove recordings for lines the game no longer says.
    for f in os.listdir(OUT):
        if f.endswith(".ogg") and f[:-4] not in lines:
            os.remove(os.path.join(OUT, f))
            imp = os.path.join(OUT, f + ".import")
            if os.path.exists(imp):
                os.remove(imp)
    print(f"done in {time.time() - start:.0f}s")


main()
