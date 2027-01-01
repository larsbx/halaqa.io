// The research pages: the shared shell, and the same dithered backdrops as the home page.
import { keepPainted, paintSky, paintSpheres } from './dither.js';
import './shell.js';

document.title = `${document.querySelector('h1').textContent} · Halaqa`;
keepPainted([
  [document.getElementById('sky'), paintSky],
  [document.getElementById('spheres'), canvas => paintSpheres(canvas, [255, 111, 78], [[0.98, 0.2, 0.42], [0.03, 1.02, 0.5], [0.72, 1.15, 0.36]])],
]);
