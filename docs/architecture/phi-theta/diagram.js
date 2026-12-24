const KINDS = {
  view: ["#e8f1ff", "#007aff"],
  task: ["#fff4e0", "#e08a00"],
  state: ["#eef8ee", "#2f9e44"],
  file: ["#f3eefc", "#7048e8"],
  clock: ["#ffecec", "#e03131"],
  plain: ["#ffffff", "#8e8e93"],
};

const TITLE = 36, LINE = 32, LABEL = 26;
let Z = 1;

function esc(s) {
  return String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;");
}

function bh(sub) {
  return 40 + TITLE + LINE * (sub || "").split("\n").filter(Boolean).length;
}

function group([x, y, w, h]) {
  return `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="14" class="grp"/>`;
}

function glabel([x, y, , , label]) {
  return `<text x="${x + 16}" y="${y + 30 * Z}" class="glabel">${esc(label)}</text>`;
}

function box([x, y, w, h, title, sub, kind, head]) {
  const [fill, stroke] = KINDS[kind || "plain"];
  const lines = (sub || "").split("\n").filter(Boolean);
  const top = y + ((head || h) - (TITLE + LINE * lines.length) * Z) / 2;
  const subs = lines.map((l, i) =>
    `<text x="${x + w / 2}" y="${top + (TITLE + 25 + i * LINE) * Z}" class="bsub">${esc(l)}</text>`).join("");
  return `<g data-w="${w}"><rect x="${x}" y="${y}" width="${w}" height="${h}" rx="12" fill="${fill}" stroke="${stroke}" stroke-width="2.2"/>
    <text x="${x + w / 2}" y="${top + 28 * Z}" class="btitle">${esc(title)}</text>${subs}</g>`;
}

function section([x, y, w, h, title, rows], i) {
  const names = rows.map((row, r) => row.map((n, c) =>
    `<text x="${x + w * (2 * c + 1) / (2 * row.length)}" y="${y + (66 + r * 30) * Z}" class="sname">${esc(n)}</text>`).join("")).join("");
  return `<line x1="${x}" y1="${y}" x2="${x + w}" y2="${y}" class="divide"/>
    ${i ? `<line x1="${x}" y1="${y}" x2="${x}" y2="${y + h}" class="divide"/>` : ""}
    <text x="${x + w / 2}" y="${y + 32 * Z}" class="stitle">${esc(title)}</text>${names}`;
}

function arrow(a) {
  const p = a.p, i = Math.min(a.at || 0, p.length - 2);
  const mx = (p[i][0] + p[i + 1][0]) / 2 + (a.lx || 0), my = (p[i][1] + p[i + 1][1]) / 2 + (a.ly || 0);
  const lab = (a.t || "").split("\n").filter(Boolean).map((l, j) =>
    `<text x="${mx}" y="${my - 6 + j * LABEL * Z}" class="alabel" style="text-anchor:${a.anchor || "middle"}">${esc(l)}</text>`).join("");
  return `<polyline points="${p.map(q => q.join(",")).join(" ")}" class="${a.dash ? "arr dash" : "arr"}" marker-end="url(#head)"/>${lab}`;
}

function note([x, y, text]) {
  return text.split("\n").map((l, i) => `<text x="${x}" y="${y + i * LABEL * Z}" class="note">${esc(l)}</text>`).join("");
}

function diagram(id, spec) {
  Z = spec.text || 1;
  const svg = `<svg style="--z:${Z};display:block;width:100%;height:auto;margin:0 auto" xmlns="http://www.w3.org/2000/svg">
    <defs><marker id="head" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse">
      <path d="M0,0 L10,5 L0,10 z" fill="#3a3a3c"/></marker></defs>
    ${(spec.groups || []).map(group).join("")}
    ${(spec.lines || []).map(([x1, y1, x2, y2]) => `<line x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}" class="life"/>`).join("")}
    ${Object.values(spec.boxes || {}).map(box).join("")}
    ${(spec.sections || []).map(section).join("")}
    ${(spec.arrows || []).map(arrow).join("")}
    ${(spec.groups || []).map(glabel).join("")}
    ${(spec.notes || []).map(note).join("")}
  </svg>`;
  const el = document.getElementById(id);
  el.innerHTML = svg;
  const s = el.querySelector("svg");
  s.querySelectorAll("g[data-w]").forEach(g => g.querySelectorAll("text").forEach(t => {
    if (t.getComputedTextLength() > g.dataset.w - 20) t.classList.add("over");
  }));
  const b = s.getBBox(), pad = 14;
  const vw = b.width + 2 * pad, vh = b.height + 2 * pad;
  s.setAttribute("viewBox", `${b.x - pad} ${b.y - pad} ${vw} ${vh}`);
  s.style.maxWidth = `${Math.round(vw)}px`;
  if (spec.minWidth) s.style.minWidth = `${spec.minWidth}px`;
  s.dataset.over = s.querySelectorAll(".over").length;
}

function column(x, w, rows, y0, gap) {
  const boxes = {}, arrows = [], ys = [];
  let y = y0;
  rows.forEach(([t, s, k], i) => {
    const h = bh(s);
    boxes["r" + i] = [x, y, w, h, t, s, k];
    ys.push([y, h]);
    if (i > 0) arrows.push({ p: [[x + w / 2, y - gap], [x + w / 2, y]] });
    y += h + gap;
  });
  return { boxes, arrows, ys };
}

function legend(id) {
  const names = { view: "main actor (SwiftUI / RealityKit)", task: "task with its own inbox", state: "value / stream", file: "files on disk", clock: "the display link" };
  document.getElementById(id).innerHTML = Object.entries(names).map(([k, n]) =>
    `<span class="key"><i style="background:${KINDS[k][0]};border-color:${KINDS[k][1]}"></i>${n}</span>`).join("");
}
