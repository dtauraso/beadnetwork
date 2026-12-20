const NODES = ["1", "2", "3", "4", "5"];
const LINKS = [["1", "2"], ["2", "3"], ["3", "4"], ["4", "5"]];
const AT = { 1: [40, 110], 2: [110, 60], 3: [190, 95], 4: [260, 45], 5: [330, 90] };

const stp = (v) => `<span class="stp"><i>−</i><em>${v}</em><i>+</i></span>`;
const cell = (inner, cls = "") => `<div class="cell ${cls}">${inner}</div>`;
const group = (rows) => `<div class="group">${rows.join("")}</div>`;
const cardTop = () => `<div class="head"><b>Open step</b><span class="pill">Frame</span></div>
<div class="seg">${["Links", "Network", "New"].map((t) => `<span class="${t === "Network" ? "on" : ""}">${t}</span>`).join("")}</div>`;
const card = (body) => `<div class="card">${cardTop()}${body}</div>`;
const state = (cap, html) => `<div class="state"><div class="cap">${cap}</div>${html}</div>`;

let graphs = 0;
function graph() {
  const h = `h${graphs++}`;
  const lines = LINKS.map(([a, b]) => `<line x1="${AT[a][0]}" y1="${AT[a][1]}" x2="${AT[b][0]}" y2="${AT[b][1]}"
stroke="#007aff" stroke-width="2" marker-end="url(#${h})"/>`).join("");
  const dots = NODES.map((n) => `<circle cx="${AT[n][0]}" cy="${AT[n][1]}" r="13" fill="#fff" stroke="#1c1c1e"/>
<text x="${AT[n][0]}" y="${AT[n][1] + 4}" text-anchor="middle">${n}</text>`).join("");
  return `<svg class="graph" viewBox="0 0 370 150" width="100%"><defs><marker id="${h}"viewBox="0 0 10 10" refX="22" refY="5"
markerWidth="6" markerHeight="6" orient="auto"><path d="M0 0L10 5L0 10z" fill="#007aff"/></marker></defs>${lines}${dots}</svg>`;
}

const refs = () => group(NODES.flatMap((n) => [cell(`node ${n}  ref φ${stp("0")}`), cell(`node ${n}  ref θ${stp(n === "3" ? "1" : "0")}`)]));
const chips = () => group(NODES.map((f) => cell(`<b style="width:44px">${f} →</b><span class="chips">${NODES.filter((t) => t !== f)
  .map((t) => LINKS.some(([a, b]) => a === f && b === t) ? `<span class="chip lit">${t}</span>` : `<span class="chip">＋${t}</span>`).join("")}</span>`)));
const moves = () => group(LINKS.map(([a, b]) => cell(`<b>${a} → ${b}</b><span style="margin-left:auto;color:var(--blue)">move to…</span>`)));
const nums = () => group([`<pre class="nums">node  polar φ θ r  ref φ θ
1  0 0 3  0 0
2  2.50 0 3  0 0
3  5 0 3  0 1
4  7.50 0 3  0 0
5  10 0 3  0 0
pair  φ θ r
1→2  2.50 0 3
2→3  2.50 0 3
3→4  2.50 1 3
4→5  2.50 0 3</pre>`]);

const SECS = [
  ["network", "seen along z", "5 nodes · 4 links", () => `<div class="group">${graph()}</div>`],
  ["nodes", "each node's reference Δφ and Δθ, which turn every link out of it", "5 nodes · node 3 ref θ 1", refs],
  ["links", "each node, then the nodes it feeds · tap one to unlink", "1→2 · 2→3 · 3→4 · 4→5", chips],
  ["move a link", "to any step; it runs while that step or one inside it is open", "4 links, all in step 1", moves],
  ["numbers", "each node's polar and ref, and each pair", "5 nodes · 4 pairs", nums],
];

const flat = ([t, sub, , body]) => `<div class="sec"><div class="hd"><span>${t.toUpperCase()}</span></div>
<div class="subline">${sub}</div>${body()}</div>`;
function fold([t, sub, sum, body], open, opts = {}) {
  const cls = `sh ${open ? "" : "fold"} ${opts.tap ? "tap" : ""}`;
  const head = `<div class="${cls}"><span class="chev">${opts.pin ? "" : open ? "⌄" : "›"}</span><b>${t}</b>
<span class="sum">${open ? "" : sum}</span></div>`;
  return `<div class="sec ${opts.pin ? "pinned" : ""}">${head}${open ? `<div class="subline">${sub}</div>${body()}` : ""}</div>`;
}
const S = Object.fromEntries(SECS.map((s) => [s[0], s]));
const folds = (openSet, tap) => SECS.map((s) => fold(s, openSet.includes(s[0]), { tap: s[0] === tap })).join("");

document.getElementById("today").innerHTML = [
  state("what fits in the panel: the graph and four of ten ref rows",
    card(`<div class="cut">${flat(SECS[0])}${flat([S.nodes[0], S.nodes[1], "", () => group(NODES.slice(0, 2)
      .flatMap((n) => [cell(`node ${n}  ref φ${stp("0")}`), cell(`node ${n}  ref θ${stp("0")}`)]))])}</div>
<div class="below">${flat([S.nodes[0], "…six more ref rows", "", () => ""])}${flat(S.links)}${flat(S["move a link"])}${flat(S.numbers)}</div>`)),
].join("");

document.getElementById("a").innerHTML = [
  state("1 · as the tab opens: the graph and links open, the rest one row each", card(folds(["network", "links"]))),
  state("2 · tap nodes: its ten ref rows open under the graph; links stays open", card(folds(["network", "nodes", "links"], "nodes"))),
  state("3 · fold network and links to work in numbers alone", card(folds(["numbers"], "numbers"))),
].join("");

const one = (open, tap) => fold(S.network, true, { pin: true })
  + SECS.slice(1).map((s) => fold(s, s[0] === open, { tap: s[0] === tap })).join("");
document.getElementById("b").innerHTML = [
  state("1 · links is the open one", card(one("links"))),
  state("2 · tap nodes: nodes opens, links folds", card(one("nodes", "nodes"))),
].join("");

const PARTS = [
  ["view", "NetworkCard.box", "Chrome/Pills/Builder/LinksBoard/Network.swift",
    "a title, a sub line and a CardGroup, always open", "takes a summary and a fold key; the header is a Button that flips it, with a chevron; folded, it shows the summary and no body", "chg"],
  ["state", "Builder.Model", "Chrome/Pills/Builder/Model.swift",
    "tab is the only panel state", "＋ folded: Set&lt;String&gt;, starting as [\"nodes\", \"move a link\", \"numbers\"]; not written to the scene", "chg"],
  ["view", "MoveLinks, ReadoutCard", "LinksBoard/MoveLink.swift, LinksBoard/Readout.swift",
    "call box with a title and sub", "also pass their summary line", "chg"],
  ["tasks", "pair tasks, node tasks, files", "Node/, NodeKinds/, Scene/Startup/", "—", "no change", ""],
];
document.getElementById("parts").innerHTML = `<tr><th>kind</th><th>part</th><th>where</th><th>today</th><th>proposed</th></tr>`
  + PARTS.map(([k, p, w, t, n, c]) => `<tr><td class="kind">${k}</td><td><b>${p}</b></td><td class="where">${w}</td><td>${t}</td><td class="${c}">${n}</td></tr>`).join("");
document.getElementById("sums").innerHTML = `<tr><th>section</th><th>summary when folded</th><th>read from</th></tr>`
  + [["network", "N nodes · M links", "model.nodes, model.links"],
    ["nodes", "N nodes · the ones with a non-zero ref, and that ref", "model.ref(id).ticks"],
    ["links", "the links, as a → b, joined with ·", "model.links"],
    ["move a link", "M links, and the step(s) holding them", "model.holders, stepLabel"],
    ["numbers", "N nodes · M pairs", "model.nodes, model.links"]]
    .map((r) => `<tr>${r.map((x) => `<td>${x}</td>`).join("")}</tr>`).join("");

const sections = [...document.querySelectorAll("section[data-tab]")];
const ids = ["today", "a", "b", "code"];
function show() {
  const i = Math.max(0, ids.indexOf(location.hash.slice(1)));
  sections.forEach((s, j) => { s.hidden = j !== i; });
  document.querySelectorAll(".tabs a").forEach((t, j) => t.classList.toggle("on", j === i));
}
document.getElementById("tabs").innerHTML = sections.map((s, j) => `<a href="#${ids[j]}">${s.dataset.tab}</a>`).join("");
addEventListener("hashchange", show);
show();
