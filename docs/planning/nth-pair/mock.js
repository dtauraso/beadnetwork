const AT = { 1: [34, 46], 2: [130, 86], 3: [226, 50], 5: [318, 96], 4: [196, 156], 6: [34, 226], 7: [160, 226], 8: [290, 226] };
const CHAINS = [["1→2", "2→3", "3→5"], ["1→2", "2→4"], ["6→7", "7→8"]];
const PAIRS = [...new Set(CHAINS.flat())];
const STEPS = [{ n: 1, name: "" }, { n: 2, name: "" }, { n: 3, name: "lift" }, { n: 4, name: "" }];
const COL = ["#007aff", "#e08a1e", "#34c759", "#af52de"];
const GREY = "#8e8e93";
const ends = (p) => p.split("→");
const pairsOf = (n) => [...new Set(CHAINS.map((c) => c[n - 1]).filter(Boolean))];
const stepOf = (p) => CHAINS.find((c) => c.includes(p)).indexOf(p) + 1;
const chainName = (c) => [ends(c[0])[0], ...c.map((p) => ends(p)[1])].join("→");
const label = (s) => `step ${s.n}${s.name ? " · " + s.name : ""}`;
const NEST = [STEPS[0], STEPS[1], { ...STEPS[2], kids: 2 }, { n: 1, d: 1 }, { n: 2, d: 1 }, STEPS[3]];
const INNER = "step 3 · lift / step 2";
const put = (id, html) => (document.getElementById(id).innerHTML = html);
const state = (cap, inner, cls = "") => `<div class="state ${cls}"><p class="cap">${cap}</p>${inner}</div>`;

let G = 0;
function graph(colour, faint = () => null) {
  const g = ++G;
  const marks = [...COL, GREY].map((c, i) => `<marker id="g${g}m${i}" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="5"
    markerHeight="5" orient="auto"><path d="M0,0L10,5L0,10z" fill="${c}"/></marker>`).join("");
  const arrows = PAIRS.map((p) => {
    const c = colour(p), f = !c && faint(p), [a, b] = ends(p).map((n) => AT[n]);
    const dx = b[0] - a[0], dy = b[1] - a[1], k = 15 / Math.hypot(dx, dy), i = c ? COL.indexOf(c) : f ? COL.indexOf(f) : 4;
    return `<line x1="${a[0] + dx * k}" y1="${a[1] + dy * k}" x2="${b[0] - dx * k}" y2="${b[1] - dy * k}"
      stroke="${c || f || GREY}" stroke-opacity="${f ? 0.35 : 1}" stroke-width="${c ? 3 : 1.4}" marker-end="url(#g${g}m${i})"/>`;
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

function list(rowFor, open = 2, rows = STEPS) {
  return `<div class="card"><b class="ttl">Steps</b><div class="find">⌕ find a step…</div>
    <div class="crumb2"><span>showing ${typeof open === "number" ? "step " + open : open}</span><span class="pill">▶ play</span></div>
    <div class="group">${rows.map(rowFor).join("")}</div></div>`;
}
const indent = (s) => `style="padding-left:${8 + (s.d || 0) * 24}px"`;
const srow = (s, { lit = s.n === 2 && !s.d, inline = "", below = "", chev = s.kids ? "⌄" : "" } = {}) =>
  `<div class="srow ${lit ? "lit" : ""}" ${indent(s)}><span class="chev">${chev}</span><span class="lbl">${label(s)}</span>
  ${s.kids ? `<span class="note sm">${s.kids}</span>` : ""}${inline}<span class="sp"></span>
  <span class="ic">☷</span><span class="ic">⋯</span></div>${below.replace('class="under"', `class="under" style="padding-left:${32 + (s.d || 0) * 24}px"`)}`;
const pairsAt = (s) => (s.kids ? [] : pairsOf(s.n));
const parentNote = (s) => `<span class="note">holds no pair: its ${s.kids} inner steps do</span>`;

const stp = (v) => `<span class="stp"><i>−</i><em>${v}</em><i>+</i></span>`;
const ocard = (seg, inner) => `<div class="card"><div class="head"><b>Open step</b><span class="pill">Frame</span></div>
  <div class="seg"><span class="on">Links</span><span>Network</span><span>New</span></div>${graph(() => null)}
  <div class="seg">${["chains", "step"].map((x) => `<span class="${x === seg ? "on" : ""}">${x}</span>`).join("")}</div>${inner}</div>`;
const stepCard = `<div class="group"><div class="cell step"><b style="color:#1c1c1e">step 2</b><span>press all ${PAIRS.length} links</span></div>
  <div class="cell">Repeat ${stp("×1")}</div>${["φ", "θ", "r"].map((a) => `<div class="cell">${a} ${stp(a + "·")}</div>`).join("")}</div>`;
const prow = (p, sum, nums) => `<div class="cell"><span class="dot"></span><span class="name">${p.replace("→", " → ")}</span>
  <span class="note">${sum}</span><span class="dial"></span><span class="num">${nums}</span></div>`;
const turn = (d) => `<div class="turn"><div class="cap"><span></span><span>this step turns</span><span>one press</span></div>
  ${["φ", "θ", "r"].map((a, i) => `<div class="cell"><b style="width:20px">${a}</b>${stp(d[i])}${stp("1")}</div>`).join("")}</div>`;
const chainCard = `<div class="pick"><span class="pill">1→2→3→5 ⌄</span><span class="note">3 items</span></div>
  <div class="hd"><span>LINKS</span><span>φ θ r</span></div><div class="group"><div class="chain">chain 1 → 2 → 3 → 5</div>
  ${prow("1→2", "+1r", "0 0 3")}${prow("2→3", "+1r", "0 0 4")}${turn(["0", "0", "+1"])}${prow("3→5", "+1r", "0 0 2")}
  <div class="cell"><span class="tail name" style="font-size:16px">＋ from 5</span></div></div>`;
const HOLDS = { 1: { "1→2": "+2φ", "2→3": "+2φ", "6→7": "+1θ" }, 2: Object.fromEntries(PAIRS.map((p) => [p, "+1r"])),
  3: { "3→5": "+3θ", "7→8": "+3θ" }, 4: {} };
const holds = `<table class="ladder"><tr><th></th>${PAIRS.map((p) => `<th>${p}</th>`).join("")}</tr>
  ${STEPS.map((s) => `<tr><th>${label(s)}</th>${PAIRS.map((p) => `<td>${HOLDS[s.n][p] || "<span class=\"note\">—</span>"}</td>`).join("")}</tr>`).join("")}</table>`;
put("today", state("the step list: a row is a step's number and name, and says nothing about pairs", list((s) => srow(s))) +
  state("Open step → Links → step: φ, θ, r press every link of the scene", ocard("step", stepCard)) +
  state("Open step → Links → chains: 2→3 tapped open shows what step 2 turns it by", ocard("chains", chainCard)));
put("holds", state("what each step holds: any step, any pair; — moves nothing", `<div class="card">${holds}</div>`, "wide3"));

const ladder = `<table class="ladder"><tr><th></th>${CHAINS.map((c) => `<th>chain ${chainName(c)}</th>`).join("")}</tr>
  ${STEPS.map((s) => `<tr><th style="color:${COL[s.n - 1]}">${label(s)}</th>${CHAINS.map((c) => `<td>${c[s.n - 1] ? chip(c[s.n - 1], COL[s.n - 1]) : "<span class=\"note\">—</span>"}</td>`).join("")}</tr>`).join("")}</table>`;
put("rule", state("each pair in the colour of the step that controls it", graph(byStep)) +
  state("step n · pair n of every chain", `<div class="card">${ladder}</div>`, "wide2"));

put("nest", state("step 3 holds inner steps 3/1 and 3/2, drawn as today: step 1 and step 2 under it", list((s) =>
  srow(s, { lit: s.d === 1 && s.n === 2, below: `<div class="under">${s.kids ? parentNote(s) :
    pairsOf(s.n).map((p) => chip(p, COL[s.n - 1])).join("") || none(s.n)}</div>` }), INNER, NEST)));
