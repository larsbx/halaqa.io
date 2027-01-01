// Ordered (Bayer 8×8) dithering of a continuous field onto a coarse pixel canvas.

const bayer = n => {
  if (n === 1) return [[0]];
  const half = bayer(n / 2);
  return Array.from({ length: n }, (_, y) => Array.from({ length: n }, (_, x) =>
    4 * half[y % (n / 2)][x % (n / 2)] + [[0, 2], [3, 1]][+(y >= n / 2)][+(x >= n / 2)]));
};
const THRESHOLD = bayer(8).map(row => row.map(v => (v + 0.5) / 64));

const hash = (x, y) => {
  const s = Math.sin(x * 127.1 + y * 311.7) * 43758.5453;
  return s - Math.floor(s);
};
const smooth = t => t * t * (3 - 2 * t);
const mix = (a, b, t) => a + (b - a) * t;
const valueNoise = (x, y) => {
  const [i, j] = [Math.floor(x), Math.floor(y)];
  const [u, v] = [smooth(x - i), smooth(y - j)];
  return mix(mix(hash(i, j), hash(i + 1, j), u), mix(hash(i, j + 1), hash(i + 1, j + 1), u), v);
};
const cloud = (x, y) => [1, 2, 4, 8].reduce((sum, f) => sum + valueNoise(x * f, y * f) / (2 * f), 0);

// paint(canvas, scale, shade): shade(x, y, threshold, w, h) → [r, g, b, a]
const paint = (canvas, scale, shade) => {
  const w = canvas.width = Math.ceil(canvas.clientWidth / scale);
  const h = canvas.height = Math.ceil(canvas.clientHeight / scale);
  if (!w || !h) return;
  const ctx = canvas.getContext('2d');
  const image = ctx.createImageData(w, h);
  for (let y = 0; y < h; y++)
    for (let x = 0; x < w; x++)
      image.data.set(shade(x, y, THRESHOLD[y % 8][x % 8], w, h), 4 * (y * w + x));
  ctx.putImageData(image, 0, 0);
};

const SKY = [[18, 104, 122], [41, 160, 160], [255, 176, 92], [255, 111, 78], [255, 214, 158]];

export const paintSky = canvas => paint(canvas, 3, (x, y, t, w, h) => {
  const density = cloud(x / 150 + 3, y / 80 + 1);
  const depth = y / h;
  const tone = Math.min(SKY.length - 1.001, Math.max(0, (density * 1.7 - 0.45 + depth * 0.45) * (SKY.length - 1)));
  const rgb = SKY[Math.floor(tone) + (tone % 1 > t ? 1 : 0)];
  const fade = 1.45 - depth * 1.35 - density * 0.45;
  return [...rgb, fade > t ? 255 : 0];
});

// Shaded spheres: [cx, cy, r] with cx, cy as fractions of the canvas. r is a fraction of its
// height, or of 0.6 of its width if that is less, so a tall canvas still shows whole spheres.
// `lit` fills the lit side: it hides any pattern behind and stands out in the dark theme.
const INK = [22, 32, 31, 255];
export const paintSpheres = (canvas, lit, spheres) => paint(canvas, 2, (x, y, t, w, h) => {
  const unit = Math.min(h, w * 0.6);
  let cell = [0, 0, 0, 0];
  for (const [cx, cy, r] of spheres) {
    const [dx, dy] = [(x - cx * w) / (r * unit), (y - cy * h) / (r * unit)];
    const d2 = dx * dx + dy * dy;
    if (d2 <= 1) {
      const light = -0.5 * dx - 0.6 * dy + 0.62 * Math.sqrt(1 - d2);
      return 0.78 - light * 0.75 > t ? INK : [...lit, 255];
    }
    if (d2 < 1.7 && hash(x, y) > 0.965 + (d2 - 1) * 0.05) cell = INK;
  }
  return cell;
});

// Paint each [canvas, painter] now, and again whenever its size changes.
export const keepPainted = backdrops => {
  const painters = new Map(backdrops);
  const observer = new ResizeObserver(entries => entries.forEach(({ target }) => painters.get(target)(target)));
  painters.forEach((_, canvas) => observer.observe(canvas));
};
