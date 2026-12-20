const DK = { view: ["#e8f1ff", "#007aff"], task: ["#fff4e0", "#e08a00"], add: ["#e9f8ec", "#2f9e44"], file: ["#f3eefc", "#7048e8"] };
const ADD = "#2f9e44";
const dEsc = (s) => String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;");
const dLine = (x, y, l, anchor, size, green) => {
  const add = green || l.startsWith("+"), bad = l.startsWith("!");
  const fill = bad ? "#e03131" : add ? ADD : "#3a3a3c";
  return `<text x="${x}" y="${y}" style="font-size:${size}px;text-anchor:${anchor};fill:${fill};font-weight:${add || bad ? 700 : 400}">${dEsc(bad ? l.slice(1) : l)}</text>`;
};

function dBox([x, y, w, h, title, sub, kind]) {
  const [fill, stroke] = DK[kind];
  const lines = sub.split("\n");
  const top = y + (h - 36 - 34 * lines.length) / 2;
  const t = `<text x="${x + w / 2}" y="${top + 28}" style="font-size:32px;font-weight:700;text-anchor:middle;fill:${kind === "add" ? ADD : "#1c1c1e"}">${dEsc(title)}</text>`;
  return `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="12" fill="${fill}" stroke="${stroke}" stroke-width="${kind === "add" ? 3.5 : 2.2}"/>${t}${lines
    .map((l, i) => dLine(x + w / 2, top + 36 + 30 + i * 34, l, "middle", 26)).join("")}`;
}

function dArrow({ p, t, lx = 14, ly = 0, add, at = 0 }, id) {
  const [[x1, y1], [x2, y2]] = [p[at], p[at + 1]];
  const lab = t.split("\n").map((l, j) => dLine((x1 + x2) / 2 + lx, (y1 + y2) / 2 + ly + j * 32, add && j === 0 && !l.startsWith("+") ? "+ " + l : l, "start", 26, add)).join("");
  return `<polyline points="${p.map((q) => q.join(",")).join(" ")}" fill="none" stroke="${add ? ADD : "#3a3a3c"}" stroke-width="${add ? 3.5 : 2}" marker-end="url(#${id}-${add ? "dh-add" : "dh"})"/>${lab}`;
}

function dDiagram(id, boxes, arrows, heads = []) {
  const head = (n, c) => `<marker id="${n}" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse"><path d="M0,0 L10,5 L0,10 z" fill="${c}"/></marker>`;
  const el = document.getElementById(id);
  el.innerHTML = `<svg xmlns="http://www.w3.org/2000/svg" style="display:block;width:100%;height:auto;font-family:-apple-system,system-ui,sans-serif">
<defs>${head(id + "-dh", "#3a3a3c")}${head(id + "-dh-add", ADD)}</defs>${boxes.map(dBox).join("")}${arrows.map((a) => dArrow(a, id)).join("")}${heads.map(([x, y, t]) => `<text x="${x}" y="${y}" style="font-size:30px;font-weight:700;fill:#8e8e93">${dEsc(t)}</text>`).join("")}</svg>`;
  const s = el.querySelector("svg"), pad = 14;
  const fit = () => {
    const b = s.getBBox();
    if (b.width === 0 || s.hasAttribute("viewBox")) {
      return;
    }
    s.setAttribute("viewBox", `${b.x - pad} ${b.y - pad} ${b.width + 2 * pad} ${b.height + 2 * pad}`);
    s.style.maxWidth = `${Math.round(b.width + 2 * pad)}px`;
  };
  fit();
  addEventListener("hashchange", fit);
}

dDiagram("ddiff", [
  [0, 0, 1000, 150, "Builder.Model", "main actor · keeps each pair's newest drawing\n+ chain action: adds node c and link b→c, chained from a→b", "view"],
  [600, 290, 300, 108, "SceneView", "draws the parts", "view"],
  [0, 520, 760, 270, "pair a→b", "a: polar · ref\na→b: Δφ Δθ r s\nb: polar\n+ chained: the inboxes of pairs chained from it\n+ on .from(p): a = p, b placed again", "task"],
  [0, 980, 1000, 108, "Package.Live", "edits · unbounded", "view"],
], [
  { p: [[60, 150], [60, 520]], t: "inbox\n.amount\n.setRef\n.setS\n.read\n+ .chain(inbox)", ly: -80 },
  { p: [[380, 520], [380, 150]], t: "out\nPairs.Part", ly: -20 },
  { p: [[750, 150], [750, 290]], t: "parts\nPairs.Part\nper pair", ly: -36 },
  { p: [[760, 600], [900, 600], [900, 720], [760, 720]], t: ".from(b₁)\ninto the next\npair's inbox", at: 1, ly: -30, add: true },
  { p: [[380, 790], [380, 980]], t: "saves\n.pair\n.at\n.ref\n+ .pair holds chainedFrom", ly: -60 },
]);

