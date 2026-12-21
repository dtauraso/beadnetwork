const TURNS = { "1→2": "+2φ", "2→4": "+1θ", "6→7": "+2φ", "2→3": "+1r", "7→8": "+2θ", "3→5": "+3θ" };
const AXES = { "+2φ": ["+2", "0", "0"], "+1θ": ["0", "+1", "0"], "+1r": ["0", "0", "+1"], "+2θ": ["0", "+2", "0"], "+3θ": ["0", "+3", "0"] };
const amt = (p) => `<span class="note">${TURNS[p]}</span>`;
const prRow = (p, open) => `<div class="cell"><span class="chev">${open ? "⌄" : "›"}</span>${chip(p, COL[1])}<span class="sp"></span>${amt(p)}</div>
  ${open ? `<div class="turn"><div class="cap"><span></span><span>step 2 turns ${p} by</span><span></span></div>
  ${["φ", "θ", "r"].map((a, i) => `<div class="cell"><b style="width:20px">${a}</b>${stp(AXES[TURNS[p]][i])}</div>`).join("")}</div>` : ""}`;
const allRow = (v) => `<div class="cell"><b>all its pairs</b><span class="sp"></span><span class="note">${v}</span></div>
  ${["φ", "θ", "r"].map((a) => `<div class="cell">${a} ${stp(a + "·")}</div>`).join("")}`;
const ppCard = (open) => oc(litLabelled(2), `<div class="group"><div class="cell step"><b style="color:#1c1c1e">step 2</b>
  <span>2 pairs, each its own turn</span></div>${allRow("mixed")}<div class="cell">Repeat ${stp("×1")}</div>
  ${pairsOf(2).map((p) => prRow(p, p === open)).join("")}</div>`);

function litLabelled(n) {
  const labels = pairsOf(n).map((p) => {
    const [a, b] = ends(p).map((k) => AT[k]);
    return `<text x="${(a[0] + b[0]) / 2}" y="${(a[1] + b[1]) / 2 - 8}" text-anchor="middle" font-size="12" font-weight="600"
      fill="${COL[n - 1]}">${TURNS[p]}</text>`;
  }).join("");
  return graph(onlyStep(n)).replace("</svg>", `${labels}</svg>`);
}

const perLadder = `<table class="ladder"><tr><th></th>${CHAINS.map((c) => `<th>${chainName(c)}</th>`).join("")}</tr>
  ${STEPS.map((s) => `<tr><th>${label(s)}</th>${CHAINS.map((c) => c[s.n - 1] ? `<td>${chip(c[s.n - 1], COL[s.n - 1])}
  <span class="note sm">${TURNS[c[s.n - 1]]}</span></td>` : "<td><span class=\"note\">—</span></td>").join("")}</tr>`).join("")}</table>`;

put("perpair", state("step 2's card: its pairs listed, each with its own turn; all its pairs reads mixed", ppCard("")) +
  state("7→8 tapped open: step 2 turns it +2θ, and 2→3 keeps +1r", ppCard("7→8")) +
  state("what each step turns each of its pairs by: which pairs is the rule, how much is the step's", `<div class="card">${perLadder}</div>`, "wide2"));
