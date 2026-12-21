const S2 = STEPS[1];
const P2 = pairsOf(2);
const TURNS = { "1→2": "+2φ", "2→4": "+1θ", "6→7": "+2φ", "2→3": "+1r", "7→8": "+2θ", "3→5": "+3θ" };
const AXES = { "+1r": ["0", "0", "+1"], "+2θ": ["0", "+2", "0"] };
const amt = (p) => `<span class="note sm">${TURNS[p]}</span>`;
const OPEN = "7→8";

const oc = (g, inner) => `<div class="card"><div class="head"><b>Open step</b><span class="pill">Frame</span></div>
  <div class="seg"><span class="on">Links</span><span>Network</span><span>New</span></div>${g}
  <div class="seg"><span>chains</span><span class="on">step</span></div>${inner}</div>`;
const turnOf = (p) => `<div class="turn"><div class="cap"><span></span><span>step 2 turns ${p} by</span><span></span></div>
  ${["φ", "θ", "r"].map((a, i) => `<div class="cell"><b style="width:20px">${a}</b>${stp(AXES[TURNS[p]][i])}</div>`).join("")}</div>`;
const pcard = (extra = "", sw = "") => `<div class="group"><div class="cell step"><b style="color:#1c1c1e">${sw}step 2</b>
  <span>presses its ${P2.length} pairs, each its own turn</span></div>${extra}${turnOf(OPEN)}
  <div class="cell"><b>all its pairs</b><span class="sp"></span><span class="note">mixed</span></div>
  ${["φ", "θ", "r"].map((a) => `<div class="cell">${a} ${stp(a + "·")}</div>`).join("")}<div class="cell">Repeat ${stp("×1")}</div></div>`;

function labelled(g) {
  const labels = P2.map((p) => {
    const [a, b] = ends(p).map((k) => AT[k]);
    return `<text x="${(a[0] + b[0]) / 2}" y="${(a[1] + b[1]) / 2 - 8}" text-anchor="middle" font-size="12" font-weight="600"
      fill="${COL[1]}">${TURNS[p]}</text>`;
  }).join("");
  return g.replace("</svg>", `${labels}</svg>`);
}

const chipCell = `<div class="cell"><span class="chips2">${P2.map((p) => `${chip(p, COL[1])}${amt(p)}`).join(" ")}</span></div>`;
const rowsCell = `<div class="cell"><span class="chev">⌄</span><span>${P2.length} pairs</span></div>${P2.map((p) =>
  `<div class="srow in" style="padding-left:34px">${chip(p, COL[1])}<span class="note sm">pair 2 of chain
  ${chainName(CHAINS.find((c) => c.includes(p)))}</span><span class="sp"></span>${amt(p)}</div>`).join("")}`;
const trailCell = `<div class="cell"><span class="trail">${P2.map((p) => `${p} ${TURNS[p]}`).join(" · ")}</span></div>`;
const ladCell = `<table class="ladder"><tr>${CHAINS.map((c) => `<th>${chainName(c)}</th>`).join("")}</tr>
  <tr>${CHAINS.map((c) => `<td>${c[1] ? chip(c[1], COL[1]) + amt(c[1]) : "<span class=\"note\">—</span>"}</td>`).join("")}</tr></table>`;
const swDot = `<span class="sw" style="background:${COL[1]};margin-right:8px"></span>`;
const grey = () => graph(() => null);
const lit = () => labelled(graph(onlyStep(2)));
const litAll = () => labelled(graph(onlyStep(2), byStep));

const CARDS = {
  vA: ["each chip carries its pair's turn", grey(), pcard(chipCell)],
  vB: ["the count opened: each pair's row ends in its turn", grey(), pcard(rowsCell)],
  vC: ["each pair trails with its turn", grey(), pcard(trailCell)],
  vD: ["step 2's ladder row, each cell with its turn", grey(), pcard(ladCell)],
  vE: ["the card's graph lights step 2's pairs and writes each one's turn on it", lit(), pcard()],
  vF: ["the graph in every step's colour, step 2's turns written on its pairs", labelled(graph(byStep)), pcard("", swDot)],
  cG: ["step 2 full, the others faint, its turns on the graph; chips with turns", litAll(), pcard(chipCell, swDot)],
  cH: ["step 2 full, the others faint, its turns on the graph", litAll(), pcard("", swDot)],
  cI: ["step 2 lit with its turns; its count opened into rows with turns", lit(), pcard(rowsCell)],
  cJ: ["step 2 full, the others faint, its turns on the graph; its ladder row with turns", litAll(), pcard(ladCell, swDot)],
};
Object.entries(CARDS).forEach(([id, [cap, g, inner]]) => document.getElementById(id).insertAdjacentHTML("beforeend",
  state(`${id.slice(1)} · step card, step 2 open, ${OPEN} tapped open: ${cap}`, oc(g, inner))));
