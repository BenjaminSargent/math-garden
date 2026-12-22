"""Records every line the game says, with the ElevenLabs voice Ruby Roo (Australian, the same
Biscuit as in Biscuit's Road Trip), into assets/voice/<key>.ogg.

    build/voice-env/bin/python tools/make_voice.py            # record missing lines
    build/voice-env/bin/python tools/make_voice.py --dry-run  # only count lines and credits

First list the lines with:  Godot --headless --path . --script res://tools/voice_lines.gd

Needs ELEVENLABS_API_KEY: environment, .env here, or ~/spelling-road/.env (never committed).
Costs about half a credit per character, and stops before recording if the month's credits
won't cover it. Changing VOICE, MODEL or SPEED re-records everything; new clips wait in
build/voice_new/ and only replace the old ones once every line is recorded, so a run that
stops part way never mixes voices and can simply be run again.

    --redo KEY ...    record these clips again (first letters of the key are enough)
    --only KEY ...    record just these clips, and leave them in build/voice_new/
    --stage           record, but leave the clips in build/voice_new/
"""
import glob, json, os, re, subprocess, sys, tempfile, time
import urllib.error, urllib.request
from concurrent.futures import ThreadPoolExecutor
import numpy as np, soundfile as sf

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
API = "https://api.elevenlabs.io/v1"
VOICE = "b8gbDO0ybjX1VA89pBdX"  # Ruby Roo
MODEL = "eleven_multilingual_v2"
SPEED = 0.92  # a touch slower than normal, for a young listener
OUT = os.path.join(ROOT, "assets/voice")
NEW = os.path.join(ROOT, "build/voice_new")
MARKER = os.path.join(OUT, "VOICE.txt")
RATE = 24000
LOUDNESS = 0.18  # every clip is brought to this level, so none is quieter than the rest
AT_ONCE = 3  # the plan's limit

ONES = ("zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen "
        "fifteen sixteen seventeen eighteen nineteen").split()
TENS = "_ _ twenty thirty forty fifty sixty seventy eighty ninety".split()


def words(n):
    if n < 20:
        return ONES[n]
    if n < 100:
        return TENS[n // 10] + ("-" + ONES[n % 10] if n % 10 else "")
    return ONES[n // 100] + " hundred" + (" " + words(n % 100) if n % 100 else "")


def spoken(text):
    """What to send for a line: (text, words before it, words after it). The words around it
    aren't recorded; they make a piece of a sentence sound like the middle of one."""
    if text.isdigit():
        return words(int(text)).capitalize(), "", ""
    t = re.sub(r"^[^\w'\"]+|\s*-$", "", text)
    before = "There are twelve" if text[0].islower() or t != text and not text.endswith("-") else ""
    if text[0] == ".":
        before += "."
    after = "seven." if t[-1].isalpha() and (text[0].islower() or " " in t and t.split()[-1].islower()) else ""
    return t, before, after


def api_key():
    k = os.environ.get("ELEVENLABS_API_KEY", "")
    for env in (os.path.join(ROOT, ".env"), os.path.expanduser("~/spelling-road/.env")):
        if not k and os.path.exists(env):
            for line in open(env):
                if line.startswith("ELEVENLABS_API_KEY="):
                    k = line.split("=", 1)[1].strip().strip("\"'")
    if not k:
        sys.exit("No ELEVENLABS_API_KEY in the environment or .env")
    return k


def credits_left(api):
    req = urllib.request.Request(API + "/user/subscription", headers={"xi-api-key": api})
    s = json.load(urllib.request.urlopen(req, timeout=60))
    return s["character_limit"] - s["character_count"]


def trim(audio, sr, pad=0.05, thresh=0.01):
    loud = np.where(np.abs(audio) > thresh)[0]
    if len(loud) == 0:
        return audio
    return audio[max(0, loud[0] - int(sr * pad)):min(len(audio), loud[-1] + int(sr * pad))]


def level(audio):
    """Even out loudness, without clipping."""
    loud = audio[np.abs(audio) > 0.02]
    if len(loud) == 0:
        return audio
    gain = LOUDNESS / np.sqrt(np.mean(loud ** 2))
    return audio * min(gain, 0.97 / np.max(np.abs(audio)))


def speak(line, api, seed):
    """Returns (audio, credits)."""
    text, before, after = spoken(line)
    body = {"text": text, "model_id": MODEL, "seed": seed, "voice_settings": {"speed": SPEED}}
    if before:
        body["previous_text"] = before
    if after:
        body["next_text"] = after
    url = f"{API}/text-to-speech/{VOICE}?output_format=pcm_{RATE}"
    for attempt in range(6):
        req = urllib.request.Request(url, data=json.dumps(body).encode(),
                                     headers={"xi-api-key": api, "Content-Type": "application/json"})
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                pcm = np.frombuffer(r.read(), dtype="<i2").astype(np.float32) / 32768
                return pcm, int(r.headers.get("character-cost", 0))
        except urllib.error.HTTPError as e:
            if e.code not in (429, 500, 502, 503) or attempt == 5:
                raise SystemExit(f"ElevenLabs refused ({e.code}): {e.read()[:300]!r}")
        except (urllib.error.URLError, TimeoutError):
            if attempt == 5:
                raise
        time.sleep(2 ** attempt)


def main():
    args = sys.argv[1:]
    keys = tuple(a for a in args if not a.startswith("-"))
    only = "--only" in args
    redo = keys if "--redo" in args or only else ()
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(NEW, exist_ok=True)
    wanted = json.load(open(os.path.join(ROOT, "build/voice_lines.json")))
    voice = f"{VOICE} {MODEL} {SPEED}"
    changed = not os.path.exists(MARKER) or open(MARKER).read().strip() != voice
    staged = os.path.join(NEW, "VOICE.txt")
    if not os.path.exists(staged) or open(staged).read().strip() != voice:
        for f in glob.glob(os.path.join(NEW, "*.ogg")):
            os.remove(f)
        open(staged, "w").write(voice + "\n")

    def needed(k):
        if redo and k.startswith(redo):
            return True
        return not only and not os.path.exists(os.path.join(NEW, k + ".ogg")) and (
            changed or not os.path.exists(os.path.join(OUT, k + ".ogg")))

    todo = [(k, t) for k, t in wanted.items() if needed(k)]
    api = api_key() if todo else ""
    need = sum(len(spoken(t)[0]) + 1 for _, t in todo) // 2
    left = credits_left(api or api_key())
    print(f"{len(todo)} of {len(wanted)} lines to record: about {need} credits, {left} left this month", flush=True)
    if "--dry-run" in args:
        return
    if need > left:
        sys.exit("Not enough credits, so nothing was recorded.")
    with tempfile.TemporaryDirectory() as tmp:
        def record(item):
            k, text = item
            seed = int(time.time()) % 100000 if redo else int(k[:6], 16)
            audio, cost = speak(text, api, seed)
            wav = os.path.join(tmp, k + ".wav")
            sf.write(wav, level(trim(audio, RATE)), RATE)
            part = os.path.join(tmp, k + ".ogg")
            subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", wav, "-ac", "1", "-ar", "22050",
                            "-c:a", "libvorbis", "-q:a", "2", part], check=True)
            os.replace(part, os.path.join(NEW, k + ".ogg"))
            return cost
        used = 0
        with ThreadPoolExecutor(AT_ONCE) as pool:
            for i, cost in enumerate(pool.map(record, todo), 1):
                used += cost
                if i % 100 == 0:
                    print(f"  {i}/{len(todo)}  {used} credits", flush=True)
        print(f"used {used} credits")
    if only or "--stage" in args:
        print("left in build/voice_new/")
        return
    for f in glob.glob(os.path.join(NEW, "*.ogg")):
        if os.path.basename(f)[:-4] in wanted:
            os.replace(f, os.path.join(OUT, os.path.basename(f)))
        else:
            os.remove(f)
    open(MARKER, "w").write(voice + "\n")
    # Remove recordings for lines the game no longer says.
    for f in os.listdir(OUT):
        if f.endswith(".ogg") and f[:-4] not in wanted:
            os.remove(os.path.join(OUT, f))
            if os.path.exists(os.path.join(OUT, f + ".import")):
                os.remove(os.path.join(OUT, f + ".import"))
    print("done")


if __name__ == "__main__":
    main()
