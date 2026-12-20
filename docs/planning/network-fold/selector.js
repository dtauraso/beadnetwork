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
const S = Object.fromEntries(SECS.map((s) => [s[0], s]));
const PICKS = [["nodes", "nodes"], ["links", "links"], ["move", "move a link"], ["numbers", "numbers"]];
const picker = (on, tap) => `<div class="seg sel">${PICKS.map(([l, k]) =>
  `<span class="${k === on ? "on" : ""} ${k === tap ? "tap" : ""}">${l}</span>`).join("")}</div>`;
const pinned = () => `<div class="sec pinned"><div class="subline">network · seen along z</div><div class="group">${graph()}</div></div>`;
const selected = (on, tap) => {
  const [, sub, , body] = S[on];
  return `${pinned()}${picker(on, tap)}<div class="subline">${sub}</div>${body()}`;
};

document.getElementById("today").innerHTML = [
  state("what fits in the panel: the graph and four of ten ref rows",
    card(`<div class="cut">${flat(SECS[0])}${flat([S.nodes[0], S.nodes[1], "", () => group(NODES.slice(0, 2)
      .flatMap((n) => [cell(`node ${n}  ref φ${stp("0")}`), cell(`node ${n}  ref θ${stp("0")}`)]))])}</div>
<div class="below">${flat([S.nodes[0], "…six more ref rows", "", () => ""])}${flat(S.links)}${flat(S["move a link"])}${flat(S.numbers)}</div>`)),
].join("");

document.getElementById("sel").innerHTML = [
  state("1 · as the tab opens: the graph, then links", card(selected("links"))),
  state("2 · pick nodes: the ten ref rows replace the chips; the graph stays", card(selected("nodes", "nodes"))),
  state("3 · pick move: one row per link", card(selected("move a link", "move a link"))),
  state("4 · pick numbers: the readout", card(selected("numbers", "numbers"))),
].join("");

const PARTS = [
  ["view", "NetworkCard", "Chrome/Pills/Builder/LinksBoard/Network.swift",
    "draws network, nodes, links and MoveLinks one under another", "draws the graph, then a segmented Picker bound to model.netPick, then only the picked section", "chg"],
  ["view", "LinksPanel", "Chrome/Pills/Builder/LinksPanel.swift",
    "the Network tab draws NetworkCard then ReadoutCard", "draws NetworkCard only; ReadoutCard is drawn by it when numbers is picked", "chg"],
  ["state", "Builder.Model", "Chrome/Pills/Builder/Model.swift",
    "tab is the only panel state", "＋ netPick, beside tab, starting at links; not written to the scene", "chg"],
  ["view", "MoveLinks, ReadoutCard", "LinksBoard/MoveLink.swift, LinksBoard/Readout.swift", "—", "no change", ""],
  ["tasks", "pair tasks, node tasks, files", "Node/, NodeKinds/, Scene/Startup/", "—", "no change", ""],
];
document.getElementById("parts").innerHTML = `<tr><th>kind</th><th>part</th><th>where</th><th>today</th><th>proposed</th></tr>`
  + PARTS.map(([k, p, w, t, n, c]) => `<tr><td class="kind">${k}</td><td><b>${p}</b></td><td class="where">${w}</td><td>${t}</td><td class="${c}">${n}</td></tr>`).join("");

const sections = [...document.querySelectorAll("section[data-tab]")];
const ids = ["today", "selector", "code"];
function show() {
  const i = Math.max(0, ids.indexOf(location.hash.slice(1)));
  sections.forEach((s, j) => { s.hidden = j !== i; });
  document.querySelectorAll(".tabs a").forEach((t, j) => t.classList.toggle("on", j === i));
}
document.getElementById("tabs").innerHTML = sections.map((s, j) => `<a href="#${ids[j]}">${s.dataset.tab}</a>`).join("");
addEventListener("hashchange", show);
show();
