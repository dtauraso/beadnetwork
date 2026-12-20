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

const BIG = {
  NODES: ["1", "2", "3", "4", "5", "6", "7", "8", "9"],
  LINKS: [["1", "2"], ["2", "3"], ["3", "4"], ["4", "5"], ["5", "6"], ["6", "7"], ["7", "8"], ["8", "9"]],
  AT: { 1: [25, 115], 2: [65, 50], 3: [105, 110], 4: [145, 45], 5: [185, 105], 6: [225, 40], 7: [265, 100], 8: [305, 45], 9: [345, 110] },
};
const SMALL = { NODES, LINKS, AT };

let graphs = 0;
function graph(lit = {}, { NODES, LINKS, AT } = SMALL) {
  const h = `h${graphs++}`;
  const on = (a, b) => (lit.links ?? []).includes(`${a}→${b}`);
  const lines = LINKS.map(([a, b]) => `<line x1="${AT[a][0]}" y1="${AT[a][1]}" x2="${AT[b][0]}" y2="${AT[b][1]}"
stroke="${on(a, b) ? "#e08a1e" : "#007aff"}" stroke-width="${on(a, b) ? 4 : 2}" marker-end="url(#${h})"/>`).join("");
  const dots = NODES.map((n) => {
    const hot = (lit.nodes ?? []).includes(n);
    return `<circle cx="${AT[n][0]}" cy="${AT[n][1]}" r="13" fill="${hot ? "#e08a1e" : "#fff"}" stroke="#1c1c1e"/>
<text x="${AT[n][0]}" y="${AT[n][1] + 4}" text-anchor="middle" fill="${hot ? "#fff" : "#000"}">${n}</text>`;
  }).join("");
  return `<svg class="graph" viewBox="0 0 370 150" width="100%"><defs><marker id="${h}" viewBox="0 0 10 10" refX="22" refY="5"
markerUnits="userSpaceOnUse" markerWidth="12" markerHeight="12" orient="auto"><path d="M0 0L10 5L0 10z" fill="#007aff"/></marker></defs>${lines}${dots}</svg>`;
}

const REF = { 3: ["0", "1"] };
const refRows = (n) => [cell(`node ${n}  ref φ${stp((REF[n] ?? ["0"])[0])}`), cell(`node ${n}  ref θ${stp((REF[n] ?? ["0", "0"])[1])}`)];
const chipRow = (f) => cell(`<b style="width:44px">${f} →</b><span class="chips">${NODES.filter((t) => t !== f)
  .map((t) => LINKS.some(([a, b]) => a === f && b === t) ? `<span class="chip lit">${t}</span>` : `<span class="chip">＋${t}</span>`).join("")}</span>`);
const moveRow = (a, b) => cell(`<b>${a} → ${b}</b><span class="note">in step 1</span><span style="margin-left:auto;color:var(--blue)">move to…</span>`);
const NODE_NUMS = `node  polar φ θ r  ref φ θ
1  0 0 3  0 0
2  2.50 0 3  0 0
3  5 0 3  0 1
4  7.50 0 3  0 0
5  10 0 3  0 0`;
const PAIR_NUMS = `pair  φ θ r
1→2  2.50 0 3
2→3  2.50 0 3
3→4  2.50 1 3
4→5  2.50 0 3`;
const pre = (t) => group([`<pre class="nums">${t}</pre>`]);
const refs = () => group(NODES.flatMap(refRows));
const chips = () => group(NODES.map(chipRow));
const moves = () => group(LINKS.map(([a, b]) => moveRow(a, b)));
const nums = () => pre(`${NODE_NUMS}\n${PAIR_NUMS}`);

const LNAMES = LINKS.map(([a, b]) => `${a}→${b}`);
const ITEMS = {
  "nodes": [NODES, (n) => group(refRows(n)), (n) => ({ nodes: [n] })],
  "links": [NODES, (f) => group([chipRow(f)]), (f) => ({ nodes: [f], links: LNAMES.filter((l) => l.startsWith(f + "→")) })],
  "move a link": [LNAMES, (l) => group([moveRow(...l.split("→"))]), (l) => ({ links: [l], nodes: l.split("→") })],
  "numbers": [["nodes", "pairs"], (k) => pre(k === "nodes" ? NODE_NUMS : PAIR_NUMS), () => ({})],
};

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
const pinned = (lit) => `<div class="sec pinned"><div class="subline">network · seen along z</div><div class="group">${graph(lit)}</div></div>`;
const items = (list, on, tap) => `<div class="seg items">${list.map((x) =>
  `<span class="${x === on ? "on" : ""} ${x === tap ? "tap" : ""}">${x}</span>`).join("")}</div>`;
const FITS = 6;
function dropdown(list, pick, open, q = "") {
  const shown = list.filter((x) => x.includes(q));
  const search = `<div class="dds"><span class="mag">⌕</span>${q ? `<b>${q}</b><span class="caret"></span>` : `<span class="caret"></span><span class="ph">Search</span>`}
<span class="cnt">${q ? `${shown.length} of ${list.length}` : ""}</span></div>`;
  const rows = shown.map((x) => `<div class="${x === pick ? "hot" : ""}">${x === pick ? "✓ " : ""}${x}</div>`).join("");
  return `<div class="dd"><span class="ddb ${open ? "tap" : ""}">${pick}<i>⌄</i></span>
<span class="note">${list.length} items</span>${open ? `<div class="ddm">${search}${rows}</div>` : ""}</div>`;
}
const HUGE_N = Array.from({ length: 14 }, (_, i) => String(i + 1));
const HUGE = {
  NODES: HUGE_N,
  LINKS: HUGE_N.slice(1).map((n, i) => [HUGE_N[i], n]),
  AT: Object.fromEntries(HUGE_N.map((n, i) => {
    const top = i < 7, k = top ? i : 13 - i;
    return [n, [30 + k * 51, (top ? 22 : 92) + (k % 2) * 30]];
  })),
};
const big = (sec, pick, open, q, sc = BIG) => {
  const nodes = sec === "nodes";
  const list = nodes ? sc.NODES : sc.LINKS.map(([a, b]) => `${a}→${b}`);
  const lit = nodes ? { nodes: [pick] } : { links: [pick], nodes: pick.split("→") };
  const body = nodes ? group(refRows(pick)) : group([moveRow(...pick.split("→"))]);
  const room = open ? Math.min(310, Math.max(0, list.filter((x) => x.includes(q ?? "")).length * 37 - 95)) : 0;
  return `<div class="sec pinned"><div class="subline">network · seen along z</div><div class="group">${graph(lit, sc)}</div></div>
${picker(sec)}${dropdown(list, pick, open, q)}<div class="subline">${S[sec][1]}</div>${body}<div style="height:${room}px"></div>`;
};
const selected = (on, item, tap) => {
  const [list, body, lit] = ITEMS[on];
  const pick = item ?? list[0];
  return `${pinned(lit(pick))}${picker(on, tap === on ? on : "")}${items(list, pick, tap === pick ? pick : "")}
<div class="subline">${S[on][1]}</div>${body(pick)}`;
};

document.getElementById("today").innerHTML = [
  state("what fits in the panel: the graph and four of ten ref rows",
    card(`<div class="cut">${flat(SECS[0])}${flat([S.nodes[0], S.nodes[1], "", () => group(NODES.slice(0, 2)
      .flatMap((n) => [cell(`node ${n}  ref φ${stp("0")}`), cell(`node ${n}  ref θ${stp("0")}`)]))])}</div>
<div class="below">${flat([S.nodes[0], "…six more ref rows", "", () => ""])}${flat(S.links)}${flat(S["move a link"])}${flat(S.numbers)}</div>`)),
].join("");

document.getElementById("sel").innerHTML = [
  state("1 · as the tab opens: links, from node 1; 1 and 1→2 lit in the graph", card(selected("links"))),
  state("2 · pick 3 in the item selector: only 3's chips; 3 and 3→4 lit", card(selected("links", "3", "3"))),
  state("3 · pick nodes, then 3: only node 3's two ref steppers", card(selected("nodes", "3", "nodes"))),
  state("4 · pick move, then 2→3: only that link's row; 2→3 lit", card(selected("move a link", "2→3", "2→3"))),
  state("5 · pick numbers, then pairs: only the pair lines", card(selected("numbers", "pairs", "pairs"))),
].join("");

document.getElementById("dd").innerHTML = [
  state(`1 · nine nodes, more than ${FITS}: the item selector is a dropdown showing the pick`, card(big("nodes", "1", false))),
  state("2 · tap it: the list opens with the search field on top, empty and focused", card(big("nodes", "1", true))),
  state("3 · type 7: only node 7 is left, 1 of 9", card(big("nodes", "1", true, "7"))),
  state("4 · pick 7: the list closes and the search clears; node 7's steppers show and 7 is lit", card(big("nodes", "7", false))),
  state("5 · in move, open it and type 7: only 6→7 and 7→8 are left", card(big("move a link", "1→2", true, "7"))),
  state("6 · pick 7→8: the list closes and the search clears; 7→8 is lit", card(big("move a link", "7→8", false))),
].join("");

document.getElementById("dd14").innerHTML = [
  state("1 · fourteen nodes: the open list is long, so it scrolls under the search field", card(big("nodes", "1", true, "", HUGE))),
  state("2 · type 1: 1, 10, 11, 12, 13 and 14 are left, 6 of 14", card(big("nodes", "1", true, "1", HUGE))),
  state("3 · type 12: only node 12 is left, 1 of 14", card(big("nodes", "1", true, "12", HUGE))),
  state("4 · pick 12: the list closes and the search clears; node 12's steppers show and 12 is lit", card(big("nodes", "12", false, "", HUGE))),
  state("5 · in move, type 1: every link with a 1 in either end, 6 of 13", card(big("move a link", "1→2", true, "1", HUGE))),
  state("6 · keep typing, 13: only 12→13 and 13→14, 2 of 13", card(big("move a link", "1→2", true, "13", HUGE))),
].join("");

const PARTS = [
  ["view", "NetworkCard", "Chrome/Pills/Builder/LinksBoard/Network.swift",
    "draws network, nodes, links and MoveLinks one under another", "draws the graph, a segmented Picker bound to model.netPick, a second Picker over that section's items (.segmented up to six items; past six a button opening a popover with a focused search TextField over the items whose name contains it, since a .menu Picker cannot hold a search field), then only the picked item's rows; NetGraph lights the picked node or link", "chg"],
  ["view", "LinksPanel", "Chrome/Pills/Builder/LinksPanel.swift",
    "the Network tab draws NetworkCard then ReadoutCard", "draws NetworkCard only; ReadoutCard is drawn by it when numbers is picked", "chg"],
  ["state", "Builder.Model", "Chrome/Pills/Builder/Model.swift",
    "tab is the only panel state", "＋ netPick, beside tab, starting at links; ＋ netItem: [String: String], the picked item per section, falling back to the first when it is gone (a node or link removed); neither written to the scene", "chg"],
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
