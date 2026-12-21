const AT = { 1: [34, 46], 2: [130, 86], 3: [226, 50], 5: [318, 96], 4: [196, 156], 6: [34, 226], 7: [160, 226], 8: [290, 226] };
const CHAINS = [["1→2", "2→3", "3→5"], ["2→4"], ["6→7", "7→8"]];
const PAIRS = CHAINS.flat();
const STEPS = [{ n: 1, name: "" }, { n: 2, name: "" }, { n: 3, name: "lift" }, { n: 4, name: "" }];
const COL = ["#007aff", "#e08a1e", "#34c759", "#af52de"];
const GREY = "#8e8e93";
const ends = (p) => p.split("→");
const pairsOf = (n) => CHAINS.map((c) => c[n - 1]).filter(Boolean);
const stepOf = (p) => CHAINS.find((c) => c.includes(p)).indexOf(p) + 1;
const chainName = (c) => [ends(c[0])[0], ...c.map((p) => ends(p)[1])].join("→");
const label = (s) => `step ${s.n}${s.name ? " · " + s.name : ""}`;
const put = (id, html) => (document.getElementById(id).innerHTML = html);
const state = (cap, inner, cls = "") => `<div class="state ${cls}"><p class="cap">${cap}</p>${inner}</div>`;

let G = 0;
function graph(colour) {
  const g = ++G;
  const marks = [...COL, GREY].map((c, i) => `<marker id="g${g}m${i}" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="5"
    markerHeight="5" orient="auto"><path d="M0,0L10,5L0,10z" fill="${c}"/></marker>`).join("");
  const arrows = PAIRS.map((p) => {
    const c = colour(p), [a, b] = ends(p).map((n) => AT[n]);
    const dx = b[0] - a[0], dy = b[1] - a[1], k = 15 / Math.hypot(dx, dy), i = c ? COL.indexOf(c) : 4;
    return `<line x1="${a[0] + dx * k}" y1="${a[1] + dy * k}" x2="${b[0] - dx * k}" y2="${b[1] - dy * k}"
      stroke="${c || GREY}" stroke-width="${c ? 3 : 1.4}" marker-end="url(#g${g}m${i})"/>`;
  }).join("");
  const lit = new Set(PAIRS.filter(colour).flatMap(ends));
  const nodes = Object.entries(AT).map(([n, [x, y]]) => `<circle cx="${x}" cy="${y}" r="12" fill="#fff"
    stroke="${lit.has(n) ? "#1c1c1e" : "#c7c7cc"}" stroke-width="1.6"/><text x="${x}" y="${y + 4.5}" text-anchor="middle"
    font-size="13" font-weight="600">${n}</text>`).join("");
  return `<div class="graph"><svg viewBox="0 0 352 252"><defs>${marks}</defs>${arrows}${nodes}</svg></div>`;
}
const byStep = (p) => COL[stepOf(p) - 1];
const onlyStep = (n) => (p) => (stepOf(p) === n ? COL[n - 1] : null);

const chip = (p, c) => `<span class="pc" style="border-color:${c}"><i style="background:${c}"></i>${p.replace("→", " → ")}</span>`;
const none = (n) => `<span class="note">no pair: no chain has a pair ${n}</span>`;

function list(rowFor, title = "Steps") {
  return `<div class="card"><b class="ttl">${title}</b><div class="find">⌕ find a step…</div>
    <div class="crumb">showing scene · the top level, 4 steps</div><div class="group">${STEPS.map(rowFor).join("")}</div></div>`;
}
const srow = (s, { lit = false, inline = "", below = "", chev = "" } = {}) =>
  `<div class="srow ${lit ? "lit" : ""}"><span class="chev">${chev}</span><span class="lbl">${label(s)}</span>${inline}<span class="sp"></span>
  <span class="ic">☷</span><span class="ic">⋯</span></div>${below}`;

put("today", state("the step list today: a row names its step and nothing else", list((s) => srow(s))) +
  state("each step's card presses every pair", `<div class="card"><b class="ttl">Open step · step 2</b>
    <div class="group">${PAIRS.map((p) => `<div class="cell">${chip(p, GREY)}<span class="note" style="margin-left:auto">this step turns it</span></div>`).join("")}</div></div>`) +
  state("the graph", graph(() => null)));

const ladder = `<table class="ladder"><tr><th></th>${CHAINS.map((c) => `<th>chain ${chainName(c)}</th>`).join("")}</tr>
  ${STEPS.map((s) => `<tr><th style="color:${COL[s.n - 1]}">${label(s)}</th>${CHAINS.map((c) => `<td>${c[s.n - 1] ? chip(c[s.n - 1], COL[s.n - 1]) : "<span class=\"note\">—</span>"}</td>`).join("")}</tr>`).join("")}</table>`;
put("rule", state("each pair in the colour of the step that controls it", graph(byStep)) +
  state("step n · pair n of every chain", `<div class="card">${ladder}</div>`, "wide2"));

put("nest", state("step 3 holds inner steps 3/1 and 3/2: a level of their own", list((s) => s.n === 3 ?
  srow(s, { chev: "⌄", inline: `<span class="note sm">2</span>` }) +
  [1, 2].map((k) => `<div class="srow in"><span class="lbl">step 3/${k}</span><span class="sp"></span><span class="ic">⋯</span></div>
    <div class="under" style="padding-left:58px">${pairsOf(k).map((p) => chip(p, COL[k - 1])).join("")}</div>`).join("")
  : srow(s, { below: `<div class="under">${pairsOf(s.n).map((p) => chip(p, COL[s.n - 1])).join("") || none(s.n)}</div>` }))));
