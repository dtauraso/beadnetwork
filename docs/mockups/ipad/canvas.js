const C = {
  peach: "#f9dfb5", purple: "#8549d6", gold: "#d4b84a",
  rim: "#1f3a8a", rimIn: "#9aa3c0", glass: "#dcdcdf",
};

function node(cx, cy, r, label) {
  const tag = label
    ? `<rect x="${cx - 14}" y="${cy - r - 34}" width="28" height="24" rx="5" fill="#1c1c1e"/>
       <text x="${cx}" y="${cy - r - 17}" fill="#fff" font-size="14" text-anchor="middle"
         font-family="-apple-system,sans-serif">${label}</text>`
    : "";
  return `
    <circle cx="${cx}" cy="${cy}" r="${r}" fill="${C.glass}" stroke="${C.rim}" stroke-width="14"/>
    <circle cx="${cx}" cy="${cy}" r="${r - 9}" fill="none" stroke="${C.rimIn}" stroke-width="5"/>
    ${tag}`;
}

function arrow(x1, y1, x2, y2, color, w) {
  const a = Math.atan2(y2 - y1, x2 - x1);
  const L = 26, s = 0.45;
  const p1 = [x2 - L * Math.cos(a - s), y2 - L * Math.sin(a - s)];
  const p2 = [x2 - L * Math.cos(a + s), y2 - L * Math.sin(a + s)];
  return `<line x1="${x1}" y1="${y1}" x2="${x2 - 14 * Math.cos(a)}" y2="${y2 - 14 * Math.sin(a)}"
      stroke="${color}" stroke-width="${w}" stroke-linecap="round"/>
    <polygon points="${x2},${y2} ${p1} ${p2}" fill="${color}"/>`;
}

function canvasSVG(opt = {}) {
  const vb = opt.viewBox || "0 0 1180 820";
  const n2 = [560, 330], r = 92;
  const sel = opt.sel
    ? `<circle cx="${n2[0]}" cy="${n2[1]}" r="${r + 22}" fill="none" stroke="#007aff"
         stroke-width="4" stroke-dasharray="10 8"/>`
    : "";
  const [gx, gy] = Array.isArray(opt.ghostEdge) ? opt.ghostEdge : [1010, 470];
  const ghost = opt.ghostEdge
    ? `<path d="M ${n2[0] + 78} ${n2[1] + 43} Q ${(n2[0] + gx) / 2 + 60} ${Math.min(n2[1], gy) - 20} ${gx} ${gy}"
         fill="none" stroke="#007aff" stroke-width="6" stroke-dasharray="2 12" stroke-linecap="round"/>
       <circle cx="${gx}" cy="${gy}" r="10" fill="#007aff"/>`
    : "";
  return `<svg class="cv" viewBox="${vb}" preserveAspectRatio="xMidYMid slice">
    <rect x="-2000" y="-2000" width="5000" height="5000" fill="#fafafa"/>
    <circle cx="760" cy="980" r="840" fill="none" stroke="${C.peach}" stroke-width="16"/>
    <ellipse cx="620" cy="820" rx="980" ry="350" fill="none" stroke="${C.peach}" stroke-width="10"/>
    <line x1="40" y1="520" x2="${n2[0] - 88}" y2="${n2[1] + 22}" stroke="${C.purple}"
      stroke-width="13" stroke-linecap="round"/>
    <line x1="${n2[0] + 4}" y1="${n2[1] + 96}" x2="${n2[0] + 10}" y2="900" stroke="${C.purple}"
      stroke-width="13"/>
    ${arrow(n2[0] + 50, n2[1] - 80, n2[0] + 100, n2[1] - 170, C.gold, 9)}
    ${arrow(n2[0] + 80, n2[1] + 45, n2[0] + 170, n2[1] + 95, C.gold, 9)}
    ${arrow(90, 523, 200, 520, C.gold, 9)}
    ${node(-30, 530, r)}
    ${node(n2[0], n2[1], r, "2")}
    <line x1="${n2[0]}" y1="${n2[1]}" x2="${n2[0] + 46}" y2="${n2[1] - 80}" stroke="#b8a76e" stroke-width="7"/>
    <line x1="${n2[0]}" y1="${n2[1]}" x2="${n2[0] + 78}" y2="${n2[1] + 43}" stroke="#b8a76e" stroke-width="7"/>
    <line x1="${n2[0] + 3}" y1="${n2[1]}" x2="${n2[0] + 4}" y2="${n2[1] + 88}" stroke="#8b71c6" stroke-width="8"/>
    ${arrow(n2[0] - 90, n2[1] + 25, n2[0] - 2, n2[1] + 2, "#8b71c6", 9)}
    ${sel}${ghost}
    <circle cx="495" cy="455" r="14" fill="#f0b26d"/>
    <circle cx="1000" cy="520" r="23" fill="#e9a24e"/>
    <circle cx="452" cy="540" r="18" fill="#6b6b6b"/>
  </svg>`;
}

function dialSVG(turn, color = "#ff9500") {
  const a = turn * Math.PI * 2 - Math.PI / 2;
  const x = 15 + 10 * Math.cos(a), y = 15 + 10 * Math.sin(a);
  return `<svg class="dial" viewBox="0 0 30 30">
    <circle cx="15" cy="15" r="13" fill="#fff" stroke="#d1d1d6" stroke-width="1.5"/>
    <line x1="15" y1="15" x2="${x}" y2="${y}" stroke="#1c1c1e" stroke-width="2.4" stroke-linecap="round"/>
    <path d="M15 2 A13 13 0 0 1 ${15 + 13 * Math.sin(turn * 6.283)} ${15 - 13 * Math.cos(turn * 6.283)}"
      fill="none" stroke="${color}" stroke-width="3"/>
  </svg>`;
}
