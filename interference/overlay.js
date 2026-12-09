
function drawR1(k, phi) {
  drawR(sources[0], k, 0, 'rgba(60,200,255,0.9)');
  return drawR(sources[1], k, phi, 'rgba(255,90,200,0.9)');
}

function arrow(p, q, color, gap) {
  const dx = q.x - p.x, dy = q.y - p.y, len = Math.hypot(dx, dy);
  if (len < 1) return;
  const ux = dx / len, uy = dy / len;
  const tx = q.x - ux * gap, ty = q.y - uy * gap;
  octx.save();
  octx.strokeStyle = color; octx.fillStyle = color; octx.lineWidth = 1.5;
  octx.beginPath(); octx.moveTo(p.x, p.y); octx.lineTo(tx - ux * 6, ty - uy * 6); octx.stroke();
  octx.beginPath();
  octx.moveTo(tx, ty);
  octx.lineTo(tx - ux * 10 - uy * 4.5, ty - uy * 10 + ux * 4.5);
  octx.lineTo(tx - ux * 10 + uy * 4.5, ty - uy * 10 - ux * 4.5);
  octx.closePath(); octx.fill();
  octx.restore();
}

function drawR(b, k, phi, glow) {
  const TAU = 2 * Math.PI;
  const inner = (((t - phi) % TAU) + TAU) % TAU / k;
  const r = inner + 15 * TAU / k;
  if (r > t / k) return;   // the 16th circle has not been emitted yet
  const ang = -Math.PI / 4;
  const ex = b.x + r * Math.cos(ang), ey = b.y + r * Math.sin(ang);
  octx.save();
  octx.beginPath(); octx.arc(b.x, b.y, r, 0, TAU);
  octx.strokeStyle = '#fff'; octx.lineWidth = 2.5;
  octx.shadowColor = glow; octx.shadowBlur = 8;
  octx.stroke();
  octx.shadowBlur = 0;
  arrow(b, { x: ex, y: ey }, '#fff', 0);
  const label = 'r';
  octx.font = '600 13px system-ui';
  const off = -14;
  const mx = (b.x + ex) / 2 + off * Math.sin(ang), my = (b.y + ey) / 2 - off * Math.cos(ang);
  octx.textAlign = 'center'; octx.textBaseline = 'middle';
  const w = octx.measureText(label).width;
  octx.fillStyle = 'rgba(13,17,23,0.8)'; octx.fillRect(mx - w / 2 - 4, my - 9, w + 8, 18);
  octx.fillStyle = '#fff'; octx.fillText(label, mx, my);
  octx.restore();
  return { x: ex, y: ey };
}

function drawScreen(k, phi, a1) {
  const sw = screen.clientWidth, sh = screen.clientHeight, y = H - 1;
  sctx.fillStyle = '#0d1117'; sctx.fillRect(0, 0, sw, sh);
  sctx.strokeStyle = '#21262d'; sctx.lineWidth = 1;
  for (let g = 1; g < 4; g++) { sctx.beginPath(); sctx.moveTo(0, sh * g / 4); sctx.lineTo(sw, sh * g / 4); sctx.stroke(); }
  const norm = (1 + a1) || 1;
  const pts = [];
  for (let px = 0; px <= sw; px += 0.5) {
    const x = px / sw * W;
    const r0 = Math.hypot(x - sources[0].x, y - sources[0].y);
    const r1 = Math.hypot(x - sources[1].x, y - sources[1].y);
    const I = (1 + a1 * a1 + 2 * a1 * Math.cos(k * (r1 - r0) + phi)) / (norm * norm);
    pts.push([px, sh - 6 - I * (sh - 12)]);
  }
  const grad = sctx.createLinearGradient(0, 0, 0, sh);
  grad.addColorStop(0, 'rgba(252,186,40,0.35)'); grad.addColorStop(1, 'rgba(252,186,40,0)');
  sctx.beginPath(); sctx.moveTo(0, sh);
  pts.forEach(([x, yy]) => sctx.lineTo(x, yy));
  sctx.lineTo(sw, sh); sctx.closePath(); sctx.fillStyle = grad; sctx.fill();
  sctx.beginPath();
  pts.forEach(([x, yy], i) => i ? sctx.lineTo(x, yy) : sctx.moveTo(x, yy));
  sctx.strokeStyle = '#fcba28'; sctx.lineWidth = 1.5; sctx.lineJoin = 'round'; sctx.stroke();
}
