# place.py out.wav total_s  "src.wav start end at tempo" ...  -> one 24k mono track with pieces placed at clip times
import sys, subprocess, numpy as np
out, total = sys.argv[1], float(sys.argv[2])
sr = 24000
buf = np.zeros(int(total * sr) + sr, np.float32)
for spec in sys.argv[3:]:
    src, a, b, at, tempo = spec.split()
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-ss", a, "-to", b, "-i", src, "-af",
                          f"atempo={tempo},afade=t=in:d=0.02,areverse,afade=t=in:d=0.04,areverse",
                          "-ar", str(sr), "-ac", "1", "-f", "f32le", "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32); i = int(float(at) * sr)
    buf[i:i + len(x)] += x[:len(buf) - i]
    print(f"{src} {a}-{b} at {at}: ends {float(at) + len(x) / sr:.2f}")
buf = buf[:int(total * sr)]
subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(sr), "-ac", "1", "-i", "-", out],
               input=buf.tobytes(), check=True)
