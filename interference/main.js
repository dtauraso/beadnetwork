let W, H, dpr, sources, mode = 'ring', t = 0, paused = false, drag = null, last = performance.now();

function resize() {
  dpr = window.devicePixelRatio || 1;
  const r = field.parentElement.getBoundingClientRect();
  W = r.width; H = r.height;
  for (const c of [field, overlay]) { c.width = Math.round(W * dpr); c.height = Math.round(H * dpr); }
  gl.viewport(0, 0, field.width, field.height);
  octx.setTransform(dpr, 0, 0, dpr, 0, 0);
  screen.width = Math.round(screen.clientWidth * dpr);
  screen.height = Math.round(screen.clientHeight * dpr);
  sctx.setTransform(dpr, 0, 0, dpr, 0, 0);
  if (!sources) sources = [{ x: W * 0.5 - 60, y: H * 0.6 }, { x: W * 0.5 + 60, y: H * 0.6 }];
}
window.addEventListener('resize', resize);
resize();

function params() {
  const lam = +$('lam').value;
  const phi = +$('phi').value * Math.PI / 180;
  const rat = +$('rat').value / 100;
  $('vLam').textContent = $('lam').value;
  $('vPhi').textContent = $('phi').value;
  $('vRat').textContent = rat.toFixed(2);
  $('vSpd').textContent = $('spd').value;
  return { k: 2 * Math.PI / lam, phi, rat };
}

function draw(now) {
  const dt = Math.min(0.05, (now - last) / 1000); last = now;
  const { k, phi, rat } = params();
  if (!paused) t += dt * +$('spd').value * 0.625 * k;

  gl.uniform2f(U.uRes, field.width, field.height);
  gl.uniform1f(U.uDpr, dpr);
  gl.uniform2f(U.uS0, sources[0].x, sources[0].y);
  gl.uniform2f(U.uS1, sources[1].x, sources[1].y);
  gl.uniform1f(U.uK, k);
  gl.uniform1f(U.uPhi, phi);
  gl.uniform1f(U.uT, t);
  gl.uniform1f(U.uA1, rat);
  gl.uniform1f(U.uMode, { amp: 0, int: 1, ring: 2 }[mode]);
  gl.drawArrays(gl.TRIANGLES, 0, 3);

  octx.clearRect(0, 0, W, H);
  arrow(sources[0], sources[1], '#fff', 8);
  sources.forEach((s, i) => {
    const g = octx.createRadialGradient(s.x, s.y, 0, s.x, s.y, 16);
    g.addColorStop(0, 'rgba(255,255,255,0.55)'); g.addColorStop(1, 'rgba(255,255,255,0)');
    octx.fillStyle = g; octx.beginPath(); octx.arc(s.x, s.y, 16, 0, 2 * Math.PI); octx.fill();
    octx.beginPath(); octx.arc(s.x, s.y, 5, 0, 2 * Math.PI);
    octx.fillStyle = '#fff'; octx.fill();
    octx.lineWidth = 1.5; octx.strokeStyle = '#0d1117'; octx.stroke();
    octx.fillStyle = 'rgba(255,255,255,0.85)'; octx.font = '600 12px system-ui';
    octx.fillText(i ? 'B' : 'A', s.x + 9, s.y - 9);
  });

  const bR = drawR1(k, phi);
  if (bR) arrow(sources[0], bR, '#ffd866', 0);
  drawScreen(k, phi, rat);
  requestAnimationFrame(draw);
}

function pos(e) {
  const r = overlay.getBoundingClientRect();
  return { x: e.clientX - r.left, y: e.clientY - r.top };
}
function hit(p) {
  let best = null, bd = 20;
  sources.forEach((s, i) => { const d = Math.hypot(s.x - p.x, s.y - p.y); if (d < bd) { bd = d; best = i; } });
  return best;
}
overlay.addEventListener('pointerdown', e => {
  drag = hit(pos(e));
  if (drag !== null) overlay.setPointerCapture(e.pointerId);
});
overlay.addEventListener('pointermove', e => {
  const p = pos(e);
  if (drag === null) {
    overlay.style.cursor = hit(p) !== null ? 'grab' : 'crosshair';
    return;
  }
  overlay.style.cursor = 'grabbing';
  sources[drag].x = Math.max(0, Math.min(W, p.x));
  sources[drag].y = Math.max(0, Math.min(H, p.y));
});
overlay.addEventListener('pointerup', () => { if (drag !== null) t = 0; drag = null; });

const MODES = { ring: 'mRing', amp: 'mAmp', int: 'mInt' };
for (const [m, id] of Object.entries(MODES)) $(id).onclick = () => {
  mode = m;
  for (const other of Object.values(MODES)) $(other).classList.toggle('on', other === id);
};
function togglePause() { paused = !paused; $('pause').textContent = paused ? '▶' : '❚❚'; }
$('pause').onclick = togglePause;
window.addEventListener('keydown', e => {
  if (e.code !== 'Space' || e.target.tagName === 'INPUT') return;
  e.preventDefault(); togglePause(); $('pause').blur();
});
$('restart').onclick = () => { t = 0; };

requestAnimationFrame(draw);
