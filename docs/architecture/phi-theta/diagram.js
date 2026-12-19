const KINDS = {
  view: ["#e8f1ff", "#007aff"],
  task: ["#fff4e0", "#e08a00"],
  state: ["#eef8ee", "#2f9e44"],
  file: ["#f3eefc", "#7048e8"],
  clock: ["#ffecec", "#e03131"],
  plain: ["#ffffff", "#8e8e93"],
};

function esc(s) {
  return String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;");
}

function group([x, y, w, h]) {
  return `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="14" class="grp"/>`;
}

function glabel([x, y, , , label]) {
  return `<text x="${x + 12}" y="${y + 20}" class="glabel">${esc(label)}</text>`;
}

function box([x, y, w, h, title, sub, kind]) {
  const [fill, stroke] = KINDS[kind || "plain"];
  const lines = (sub || "").split("\n").filter(Boolean);
  const top = y + h / 2 - (lines.length * 18) / 2 + (lines.length ? 1 : 6);
  const subs = lines.map((l, i) =>
    `<text x="${x + w / 2}" y="${top + 19 + i * 18}" class="bsub">${esc(l)}</text>`).join("");
  return `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="10" fill="${fill}" stroke="${stroke}" stroke-width="1.6"/>
    <text x="${x + w / 2}" y="${top}" class="btitle">${esc(title)}</text>${subs}`;
}

function arrow(a) {
  const p = a.p, i = Math.min(a.at || 0, p.length - 2);
  const mx = (p[i][0] + p[i + 1][0]) / 2 + (a.lx || 0), my = (p[i][1] + p[i + 1][1]) / 2 + (a.ly || 0);
  const lab = (a.t || "").split("\n").filter(Boolean).map((l, j) =>
    `<text x="${mx}" y="${my - 5 + j * 14}" class="alabel" style="text-anchor:${a.anchor || "middle"}">${esc(l)}</text>`).join("");
  return `<polyline points="${p.map(q => q.join(",")).join(" ")}" class="${a.dash ? "arr dash" : "arr"}" marker-end="url(#head)"/>${lab}`;
}

function note([x, y, text]) {
  return text.split("\n").map((l, i) => `<text x="${x}" y="${y + i * 15}" class="note">${esc(l)}</text>`).join("");
}

function diagram(id, w, h, spec) {
  const svg = `<svg viewBox="0 0 ${w} ${h}" style="display:block;width:100%;max-width:${Math.round(w * 1.4)}px;height:auto;margin:0 auto" xmlns="http://www.w3.org/2000/svg">
    <defs><marker id="head" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="8" markerHeight="8" orient="auto-start-reverse">
      <path d="M0,0 L10,5 L0,10 z" fill="#3a3a3c"/></marker></defs>
    ${(spec.groups || []).map(group).join("")}
    ${(spec.lines || []).map(([x1, y1, x2, y2]) => `<line x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}" class="life"/>`).join("")}
    ${Object.values(spec.boxes || {}).map(box).join("")}
    ${(spec.arrows || []).map(arrow).join("")}
    ${(spec.groups || []).map(glabel).join("")}
    ${(spec.notes || []).map(note).join("")}
  </svg>`;
  const el = document.getElementById(id);
  el.innerHTML = svg;
  const s = el.querySelector("svg"), b = s.getBBox(), pad = 12;
  const vw = b.width + 2 * pad, vh = b.height + 2 * pad;
  s.setAttribute("viewBox", `${b.x - pad} ${b.y - pad} ${vw} ${vh}`);
  s.style.maxWidth = `${Math.round(vw * 1.6)}px`;
}

function legend(id) {
  const names = { view: "main actor (SwiftUI / RealityKit)", task: "task with its own inbox", state: "value / stream", file: "files on disk", clock: "the display link" };
  document.getElementById(id).innerHTML = Object.entries(names).map(([k, n]) =>
    `<span class="key"><i style="background:${KINDS[k][0]};border-color:${KINDS[k][1]}"></i>${n}</span>`).join("");
}
