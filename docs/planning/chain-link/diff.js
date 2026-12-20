const DK = { view: ["#e8f1ff", "#007aff"], task: ["#fff4e0", "#e08a00"], add: ["#e9f8ec", "#2f9e44"] };
const ADD = "#2f9e44";
const dEsc = (s) => String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;");
const dLine = (x, y, l, anchor, size) => {
  const add = l.startsWith("+");
  return `<text x="${x}" y="${y}" style="font-size:${size}px;text-anchor:${anchor};fill:${add ? ADD : "#3a3a3c"};font-weight:${add ? 700 : 400}">${dEsc(l)}</text>`;
};

function dBox([x, y, w, h, title, sub, kind]) {
  const [fill, stroke] = DK[kind];
  const lines = sub.split("\n");
  const top = y + (h - 36 - 30 * lines.length) / 2;
  const t = `<text x="${x + w / 2}" y="${top + 28}" style="font-size:28px;font-weight:700;text-anchor:middle;fill:${kind === "add" ? ADD : "#1c1c1e"}">${dEsc(title)}</text>`;
  return `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="12" fill="${fill}" stroke="${stroke}" stroke-width="${kind === "add" ? 3.5 : 2.2}"/>${t}${lines
    .map((l, i) => dLine(x + w / 2, top + 36 + 26 + i * 30, l, "middle", 22)).join("")}`;
}

function dArrow({ p, t, lx = 14, ly = 0, add }) {
  const [[x1, y1], [x2, y2]] = p;
  const lab = t.split("\n").map((l, j) => dLine((x1 + x2) / 2 + lx, (y1 + y2) / 2 + ly + j * 28, add && !l.startsWith("+") ? "+ " + l : l, "start", 22)).join("");
  return `<line x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}" stroke="${add ? ADD : "#3a3a3c"}" stroke-width="${add ? 3.5 : 2}" marker-end="url(#${add ? "dh-add" : "dh"})"/>${lab}`;
}

function dDiagram(id, boxes, arrows) {
  const head = (n, c) => `<marker id="${n}" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse"><path d="M0,0 L10,5 L0,10 z" fill="${c}"/></marker>`;
  const el = document.getElementById(id);
  el.innerHTML = `<svg xmlns="http://www.w3.org/2000/svg" style="display:block;width:100%;height:auto;font-family:-apple-system,system-ui,sans-serif">
<defs>${head("dh", "#3a3a3c")}${head("dh-add", ADD)}</defs>${boxes.map(dBox).join("")}${arrows.map(dArrow).join("")}</svg>`;
  const s = el.querySelector("svg"), b = s.getBBox(), pad = 14;
  s.setAttribute("viewBox", `${b.x - pad} ${b.y - pad} ${b.width + 2 * pad} ${b.height + 2 * pad}`);
  s.style.maxWidth = `${Math.round((b.width + 2 * pad) * 0.8)}px`;
}

dDiagram("ddiff", [
  [0, 0, 980, 140, "Builder.Model", "main actor · keeps each pair's newest drawing\n+ chain action: adds node c and link b→c, chained from a→b", "view"],
  [1080, 16, 280, 108, "SceneView", "draws the parts", "view"],
  [0, 520, 430, 200, "pair a→b", "a: polar · ref\na→b: Δφ Δθ r s\nb: polar\n+ chained: b→c's inbox", "task"],
  [560, 520, 420, 200, "pair b→c", "b: polar · ref\nb→c: Δφ Δθ r s\nc: polar\n+ on .from: b = b₁, c placed again", "task"],
  [0, 900, 980, 108, "Package.Live", "edits · unbounded", "view"],
], [
  { p: [[60, 140], [60, 520]], t: "inbox\n.amount\n.setRef\n.setS\n.read\n+ .chain(b→c)", ly: -80 },
  { p: [[320, 520], [320, 140]], t: "out\nPairs.Part", ly: -20 },
  { p: [[620, 140], [620, 520]], t: "inbox\n.amount …", ly: -20 },
  { p: [[880, 520], [880, 140]], t: "out\nPairs.Part", ly: -20 },
  { p: [[980, 70], [1080, 70]], t: "parts", lx: -30, ly: -14 },
  { p: [[430, 620], [560, 620]], t: ".from(b₁)", lx: -60, ly: -16, add: true },
  { p: [[215, 720], [215, 900]], t: "saves\n.pair\n.at\n.ref", ly: -40 },
  { p: [[770, 720], [770, 900]], t: "saves\n.pair\n.at\n.ref\n+ .pair holds chainedFrom", ly: -40 },
]);
