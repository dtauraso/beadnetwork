const L = [
  { n: "1→2", f: "1", t: "2", sum: "+1φ +1θ +1r", nums: "3.50 1 3", d: ["+1", "+1", "+1"] },
  { n: "2→3", f: "2", t: "3", sum: "+1r", nums: "5 0 4", d: ["0", "0", "+1"] },
  { n: "2→4", f: "2", t: "4", sum: "+1r", nums: "0 0 2", d: ["0", "0", "+1"] },
];
const CHAINS = [["1→2", "2→3"], ["2→4"]];
const AT = { 1: [40, 40], 2: [150, 70], 3: [270, 40], 4: [240, 120] };
const by = (n) => L.find((l) => l.n === n);

const seg = (xs, on) => `<div class="seg">${xs.map((x) => `<span class="${x === on ? "on" : ""}">${x}</span>`).join("")}</div>`;
const card = (inner) => `<div class="card"><div class="head"><b>Open step</b><span class="pill">Frame</span></div>
  ${seg(["Links", "Network", "New"], "Links")}${inner}</div>`;
const stp = (v) => `<span class="stp"><i>−</i><em>${v}</em><i>+</i></span>`;

const stepCard = () => `<div class="group">
  <div class="cell step"><b style="color:#1c1c1e">step 1 · rotate 1</b><span>press all ${L.length} links</span></div>
  <div class="cell">Repeat ${stp("×50")}</div>
  ${["φ", "θ", "r"].map((a) => `<div class="cell">${a} ${stp(a + "·")}</div>`).join("")}</div>`;

const row = (l, lit) => `<div class="cell ${lit ? "lit" : ""}"><span class="dot"></span><span class="name">${l.f} → ${l.t}</span>
  <span class="note">${l.sum}</span><span class="dial"></span><span class="num">${l.nums}</span></div>`;

const turn = (l) => `<div class="turn"><div class="cap"><span></span><span>this step turns</span><span>one press</span></div>
  ${["φ", "θ", "r"].map((a, i) => `<div class="cell"><b style="width:20px">${a}</b>${stp(l.d[i])}${stp("1")}</div>`).join("")}</div>`;

const tail = (to) => `<div class="cell"><span class="tail name" style="font-size:16px">＋ from ${to}</span>
  <span class="note">a new or existing node after ${to}</span></div>`;

const chainTitle = (c) => `<div class="chain">chain ${[by(c[0]).f, ...c.map((n) => by(n).t)].join(" → ")}</div>`;

const allLinks = (open) => `<div class="hd"><span>LINKS</span><span>φ θ r</span></div><div class="group">
  ${CHAINS.map((c) => chainTitle(c) + c.map((n) => row(by(n)) + (open.includes(n) ? turn(by(n)) : "")).join("") + tail(by(c.at(-1)).t)).join("")}</div>`;

function graph(litN, litL) {
  const arrows = L.map((l) => {
    const [a, b] = [AT[l.f], AT[l.t]], on = litL.includes(l.n);
    const dx = b[0] - a[0], dy = b[1] - a[1], k = 16 / Math.hypot(dx, dy);
    return `<line x1="${a[0] + dx * k}" y1="${a[1] + dy * k}" x2="${b[0] - dx * k}" y2="${b[1] - dy * k}"
      stroke="${on ? "#e08a1e" : "#8e8e93"}" stroke-width="${on ? 3 : 1.5}" marker-end="url(#${on ? "ho" : "hg"})"/>`;
  }).join("");
  const nodes = Object.entries(AT).map(([id, [x, y]]) => {
    const on = litN.includes(id);
    return `<circle cx="${x}" cy="${y}" r="14" fill="${on ? "#fff3e3" : "#fff"}" stroke="${on ? "#e08a1e" : "#007aff"}" stroke-width="2"/>
      <text x="${x}" y="${y + 5}" text-anchor="middle" font-size="14" font-weight="600">${id}</text>`;
  }).join("");
  return `<div class="graph"><svg viewBox="0 0 310 160"><defs>
    <marker id="hg" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto"><path d="M0,0L10,5L0,10z" fill="#8e8e93"/></marker>
    <marker id="ho" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="6" markerHeight="6" orient="auto"><path d="M0,0L10,5L0,10z" fill="#e08a1e"/></marker>
    </defs>${arrows}${nodes}</svg></div>`;
}

const head = (sec, item, count, sub, litN, litL) => graph(litN, litL) + seg(["chains", "step"], sec) +
  (item ? `<div class="pick"><span class="pill">${item} ⌄</span><span class="note">${count} items</span></div>` : "") +
  `<div class="subnote">${sub}</div>`;

const SUB = {
  chains: "one chain: its pairs in order · tap a pair to open or close it",
  step: "this step: press every link at once, and how many times",
};

const chainPane = (c, open) => `<div class="hd"><span>LINKS</span><span>φ θ r</span></div><div class="group">${chainTitle(c)}
  ${c.map((n) => row(by(n), true) + (open.includes(n) ? turn(by(n)) : "")).join("")}${tail(by(c.at(-1)).t)}</div>`;

const state = (cap, html) => `<div class="state"><div class="cap">${cap}</div>${html}</div>`;
const put = (id, html) => { const e = document.getElementById(id); if (e) e.innerHTML = html; };

put("today", state("Today · 1→2 open: the step card, then every link", card(stepCard() + allLinks(["1→2"]) +
  `<div class="cut">the panel ends here; the rest is reached by scrolling</div>`)) +
  state("Today · 1→2 and 2→3 open", card(stepCard() + allLinks(["1→2", "2→3"]))));

const chainName = (c) => [by(c[0]).f, ...c.map((n) => by(n).t)].join("→");
put("fold",
  state("chain 1→2→3 picked (opens here), all closed", card(head("chains", chainName(CHAINS[0]), 2, SUB.chains, ["1", "2", "3"], CHAINS[0]) + chainPane(CHAINS[0], []))) +
  state("chain 1→2→3 · 2→3 tapped open", card(head("chains", chainName(CHAINS[0]), 2, SUB.chains, ["1", "2", "3"], CHAINS[0]) + chainPane(CHAINS[0], ["2→3"]))) +
  state("chain 2→4 picked · 2→4 open", card(head("chains", chainName(CHAINS[1]), 2, SUB.chains, ["2", "4"], CHAINS[1]) + chainPane(CHAINS[1], ["2→4"]))) +
  state("step · no item to pick", card(head("step", null, 0, SUB.step, [], []) + stepCard())));

const SP = { 1: [70, 150], 2: [190, 190], 3: [330, 110], 4: [290, 260] };
function stage(litN, litL) {
  const hd = (id, c) => `<marker id="${id}" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="5" markerHeight="5" orient="auto"><path d="M0,0L10,5L0,10z" fill="${c}"/></marker>`;
  const arrows = L.map((l) => {
    const [a, b] = [SP[l.f], SP[l.t]], on = litL.includes(l.n);
    return `<line x1="${a[0]}" y1="${a[1]}" x2="${b[0]}" y2="${b[1]}" stroke="${on ? "#e08a1e" : "#8b5cf6"}"
      stroke-width="${on ? 5 : 3}" marker-end="url(#${on ? "so" : "sp"})"/>`;
  }).join("");
  const nodes = Object.entries(SP).map(([id, [x, y]]) => {
    const on = litN.includes(id);
    return (on ? `<circle cx="${x}" cy="${y}" r="34" fill="none" stroke="#e08a1e" stroke-width="5"/>` : "") +
      `<circle cx="${x}" cy="${y}" r="26" fill="#d8dbe0" stroke="#1e3a8a" stroke-width="3"/>
      <line x1="${x}" y1="${y}" x2="${x + 40}" y2="${y}" stroke="#d4a017" stroke-width="2"/>
      <line x1="${x}" y1="${y}" x2="${x}" y2="${y - 36}" stroke="#d4a017" stroke-width="2"/>
      <rect x="${x - 11}" y="${y - 50}" width="22" height="18" rx="4" fill="${on ? "#e08a1e" : "#1c1c1e"}"/>
      <text x="${x}" y="${y - 37}" text-anchor="middle" font-size="12" fill="#fff" font-weight="600">${id}</text>`;
  }).join("");
  return `<div class="stage"><svg viewBox="0 0 400 320"><defs>${hd("sp", "#8b5cf6")}${hd("so", "#e08a1e")}</defs>${arrows}${nodes}</svg></div>`;
}
put("stage",
  state("chain 1→2→3 picked", stage(["1", "2", "3"], CHAINS[0])) +
  state("chain 2→4 picked", stage(["2", "4"], CHAINS[1])) +
  state("step · nothing lit", stage([], [])));

const dd = (typed, items, pick, total) => `<div class="dd"><div class="find">${typed ? `<b>${typed}</b><span>${items.length} of ${total}</span>` : "🔍 Search"}</div>
  ${items.map((x) => `<div class="it ${x === pick ? "on" : ""}">${x === pick ? "✓ " : "&nbsp;&nbsp;&nbsp;"}${x}</div>`).join("")}</div>`;
put("dd",
  state("the list open, nothing typed", dd("", ["1→2→3", "2→4"], "1→2→3", 2)) +
  state("4 typed: only 2→4 is left", dd("4", ["2→4"], "1→2→3", 2)) +
  state("eighteen nodes · 16 typed", dd("16", ["11→12→16→18", "14→16"], "11→12→16→18", 7)));
