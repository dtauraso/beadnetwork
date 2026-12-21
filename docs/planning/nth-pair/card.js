const S2 = STEPS[1];
const P2 = pairsOf(2);
const TURNS = { "1→2": "+2φ", "2→4": "+1θ", "6→7": "+2φ", "2→3": "+1r", "7→8": "+2θ", "3→5": "+3θ" };
const AXES = { "+1r": ["0", "0", "+1"], "+2θ": ["0", "+2", "0"], "+1θ": ["0", "+1", "0"] };
const OPEN = "7→8";

const oc = (g, inner) => `<div class="card"><div class="head"><b>Open step</b><span class="pill">Frame</span></div>
  <div class="seg"><span class="on">Links</span><span>Network</span><span>New</span></div>${g}
  <div class="seg"><span>chains</span><span class="on">step</span></div>${inner}</div>`;
const val = (v) => (v === "0" ? `<span class="z">0</span>` : `<b style="color:${COL[1]}">${v}</b>`);
const ppRow = (p, name) => `<tr class="${p === OPEN ? "on" : ""}"><td><span class="chev">${p === OPEN ? "⌄" : "›"}</span>${name(p)}</td>
  ${AXES[TURNS[p]].map((v) => `<td>${val(v)}</td>`).join("")}</tr>${p === OPEN ? `<tr class="opened"><td colspan="4">
  <div class="cap">${p} turns by, each press</div>${["φ", "θ", "r"].map((a, i) =>
  `<div class="cell"><b style="width:20px">${a}</b><span class="sp"></span>${stp(AXES[TURNS[p]][i])}</div>`).join("")}</td></tr>` : ""}`;
const ppTable = (name) => `<table class="pp"><tr><th>each pair · tap to set</th><th>φ</th><th>θ</th><th>r</th></tr>
  ${P2.map((p) => ppRow(p, name)).join("")}</table>`;
const pcard = (name, sw = "", extra = "") => `<div class="group"><div class="cell step"><b style="color:#1c1c1e">${sw}step 2</b>
  <span>turns each of its ${P2.length} pairs its own way</span></div>${extra}${ppTable(name)}
  <div class="cell"><b>all its pairs</b><span class="note sm">sets every pair at once</span><span class="sp"></span><span class="note">mixed</span></div>
  ${["φ", "θ", "r"].map((a) => `<div class="cell">${a} ${stp(a + "·")}</div>`).join("")}<div class="cell">Repeat ${stp("×1")}</div></div>`;

function labelled(g) {
  const labels = P2.map((p) => {
    const [a, b] = ends(p).map((k) => AT[k]);
    return `<text x="${(a[0] + b[0]) / 2}" y="${(a[1] + b[1]) / 2 - 8}" text-anchor="middle" font-size="12" font-weight="600"
      fill="${COL[1]}">${TURNS[p]}</text>`;
  }).join("");
  return g.replace("</svg>", `${labels}</svg>`);
}

const chainOf = (p) => chainName(CHAINS.find((c) => c.includes(p)));
const asChip = (p) => chip(p, COL[1]);
const asRow = (p) => `${chip(p, COL[1])}<div class="note sm">pair 2 of ${chainOf(p)}</div>`;
const asText = (p) => p;
const asCol = (p) => `${chip(p, COL[1])}<div class="note sm">column ${chainOf(p)}</div>`;
const asLit = (p) => `<b style="color:${COL[1]}">${p}</b>`;
const countHead = `<div class="cell"><span class="chev">⌄</span><span>${P2.length} pairs</span></div>`;
const swDot = `<span class="sw" style="background:${COL[1]};margin-right:8px"></span>`;
const grey = () => graph(() => null);
const lit = () => labelled(graph(onlyStep(2)));
const litAll = () => labelled(graph(onlyStep(2), byStep));

const CARDS = {
  vA: ["each pair a chip", grey(), pcard(asChip)],
  vB: ["the count opened; each pair names its chain", grey(), pcard(asRow, "", countHead)],
  vC: ["each pair as plain text", grey(), pcard(asText)],
  vD: ["each pair under its chain, as in the ladder", grey(), pcard(asCol)],
  vE: ["the graph lights step 2's pairs with their turns", lit(), pcard(asLit)],
  vF: ["the graph in every step's colour, step 2's turns on it", labelled(graph(byStep)), pcard(asLit, swDot)],
  cG: ["step 2 full, the others faint, turns on the graph; pairs as chips", litAll(), pcard(asChip, swDot)],
  cH: ["step 2 full, the others faint, turns on the graph", litAll(), pcard(asLit, swDot)],
  cI: ["step 2 lit with its turns; the count opened", lit(), pcard(asRow, "", countHead)],
  cJ: ["step 2 full, the others faint, turns on the graph; pairs under their chains", litAll(), pcard(asCol, swDot)],
};
Object.entries(CARDS).forEach(([id, [cap, g, inner]]) => document.getElementById(id).insertAdjacentHTML("beforeend",
  state(`${id.slice(1)} · step card, step 2 open, ${OPEN} tapped open: ${cap}`, oc(g, inner))));
