const S2 = STEPS[1];
const oc = (g, inner) => `<div class="card"><div class="head"><b>Open step</b><span class="pill">Frame</span></div>
  <div class="seg"><span class="on">Links</span><span>Network</span><span>New</span></div>${g}
  <div class="seg"><span>chains</span><span class="on">step</span></div>${inner}</div>`;
const pcard = (head, extra = "", sw = "") => `<div class="group"><div class="cell step"><b style="color:#1c1c1e">${sw}step 2</b>
  <span>${head}</span></div>${extra}<div class="cell">Repeat ${stp("×1")}</div>
  ${["φ", "θ", "r"].map((a) => `<div class="cell">${a} ${stp(a + "·")}</div>`).join("")}</div>`;

const n2 = pairsOf(2).length;
const presses = `presses its ${n2} pairs`;
const chipCell = `<div class="cell"><span class="chips2">${pairsOf(2).map((p) => chip(p, COL[1])).join(" ")}</span></div>`;
const countCell = `<div class="cell"><span class="chev">⌄</span><span>${n2} pairs</span></div>${sub(S2)}`;
const trailCell = `<div class="cell"><span class="trail">${pairsOf(2).join(" · ")}</span></div>`;
const ladCell = `<table class="ladder"><tr>${CHAINS.map((c) => `<th>${chainName(c)}</th>`).join("")}</tr>
  <tr>${CHAINS.map((c) => `<td>${c[1] ? chip(c[1], COL[1]) : "<span class=\"note\">—</span>"}</td>`).join("")}</tr></table>`;
const swDot = `<span class="sw" style="background:${COL[1]};margin-right:8px"></span>`;
const grey = () => graph(() => null);
const lit = () => graph(onlyStep(2));
const litAll = () => graph(onlyStep(2), byStep);

const CARDS = {
  vA: ["the graph as today; the pairs as chips under the card's head", grey(), pcard(presses, chipCell)],
  vB: ["a count, opened: the pairs as rows, each naming its chain", grey(), pcard(presses, countCell)],
  vC: ["the pairs trail on a line under the head", grey(), pcard(presses, trailCell)],
  vD: ["step 2's row of the ladder: its pair in each chain", grey(), pcard(presses, ladCell)],
  vE: ["the card's own graph lights step 2's pairs; the head gives the count", lit(), pcard(presses)],
  vF: ["the graph in every step's colour; the head carries step 2's", graph(byStep), pcard(presses, "", swDot)],
  cG: ["step 2 full, the others faint; its chips under the head", litAll(), pcard(presses, chipCell, swDot)],
  cH: ["step 2 full, the others faint; the head gives the count", litAll(), pcard(presses, "", swDot)],
  cI: ["step 2 lit; its count opened into rows", lit(), pcard(presses, countCell)],
  cJ: ["step 2 full, the others faint; step 2's ladder row", litAll(), pcard(presses, ladCell, swDot)],
};
Object.entries(CARDS).forEach(([id, [cap, g, inner]]) => document.getElementById(id).insertAdjacentHTML("beforeend",
  state(`${id.slice(1)} · step card, step 2 open: ${cap}; φ, θ, r press only its pairs`, oc(g, inner))));
