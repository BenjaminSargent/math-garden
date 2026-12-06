"""Records the same lines in several Kokoro voices so a grown-up can pick one."""
import sys, numpy as np, soundfile as sf
from kokoro_onnx import Kokoro

k = Kokoro("build/kokoro/kokoro-v1.0.onnx", "build/kokoro/voices-v1.0.bin")
lines = ["3 rows of 4. What is 3 times 4?", "Let's count together! 4... 8... 12!",
         "Blooming brilliant! 3 times 4 equals 12!"]
for voice in sys.argv[1:]:
    parts = []
    for line in lines:
        audio, sr = k.create(line, voice=voice, speed=0.92, lang="en-gb" if voice.startswith("b") else "en-us")
        parts += [audio, np.zeros(int(sr * 0.5), dtype=audio.dtype)]
    sf.write(f"voice-samples/{voice}.wav", np.concatenate(parts), sr)
    print("made", voice)
