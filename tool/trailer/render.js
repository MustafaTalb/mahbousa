// Renders tool/trailer/trailer.html frame by frame and mixes the sound into an MP4.
//
//   node tool/trailer/render.js <audio_dir> <out.mp4>
//
// <audio_dir> holds the game's sounds as they ship (laugh_shaitan.ogg, dice.wav, pin.wav, khashab.wav, bg.ogg and
// the voice clips): the laugh and the real dice sound are made in CI, so take them from the APK's
// assets/flutter_assets/assets/ folder. Needs Playwright's Chromium and ffmpeg.
const { chromium } = require('playwright');
const { execFileSync } = require('child_process');
const fs = require('fs');
const path = require('path');

const FPS = 30, SECONDS = 20;
const [audio, outFile] = process.argv.slice(2);
if (!audio || !outFile) { console.error('usage: node render.js <audio_dir> <out.mp4>'); process.exit(1); }
const frames = fs.mkdtempSync(path.join(require('os').tmpdir(), 'trailer-'));

// [file, start s, volume]
const SOUNDS = [
  ['laugh_shaitan.ogg', 0.5, 1.0],
  ['dice.wav', 6.1, 1.0],
  ['move.wav', 7.4, 0.8],
  ['pin.wav', 7.45, 0.9],
  ['hajji_pinned_2.ogg', 9.75, 1.0],
  ['khashab.wav', 12.0, 0.55],
  ['shaitan_khashab_win_1.ogg', 12.05, 1.0],
  ['shaitan_gloat_2.ogg', 16.7, 1.0],
];

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1920, height: 1080 } });
  await page.goto('file://' + path.resolve(__dirname, 'trailer.html'));
  await page.evaluate(async () => {
    await document.fonts.ready;
    await Promise.all([...document.images].map(i => i.complete ? null : new Promise(r => { i.onload = i.onerror = r; })));
  });
  for (let i = 0; i < FPS * SECONDS; i++) {
    await page.evaluate(t => window.draw(t), i / FPS);
    await page.screenshot({ path: path.join(frames, `f${String(i).padStart(4, '0')}.jpg`), type: 'jpeg', quality: 93 });
    if (i % 60 === 0) console.log('frame', i);
  }
  await browser.close();

  const inputs = ['-framerate', String(FPS), '-i', path.join(frames, 'f%04d.jpg'),
    '-i', path.join(audio, 'bg.ogg')];
  for (const [f] of SOUNDS) inputs.push('-i', path.join(audio, f));
  const parts = [`[1:a]atrim=0:${SECONDS},volume=0.55,afade=t=in:d=1.2,afade=t=out:st=${SECONDS - 1.2}:d=1.2[m]`];
  SOUNDS.forEach(([, at, vol], k) => parts.push(`[${k + 2}:a]adelay=${Math.round(at * 1000)}:all=1,volume=${vol}[s${k}]`));
  parts.push(`[m]${SOUNDS.map((_, k) => `[s${k}]`).join('')}amix=inputs=${SOUNDS.length + 1}:normalize=0:duration=first,` +
    `alimiter=limit=0.9[a]`);
  execFileSync('ffmpeg', ['-y', '-loglevel', 'error', ...inputs, '-filter_complex', parts.join(';'),
    '-map', '0:v', '-map', '[a]', '-c:v', 'libx264', '-preset', 'slow', '-crf', '18', '-pix_fmt', 'yuv420p',
    '-c:a', 'aac', '-b:a', '192k', '-movflags', '+faststart', '-t', String(SECONDS), outFile], { stdio: 'inherit' });
  fs.rmSync(frames, { recursive: true });
  console.log('wrote', outFile);
})();
