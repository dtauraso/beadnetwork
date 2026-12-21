const chipsOf = (s) => pairsOf(s.n).map((p) => chip(p, COL[s.n - 1])).join("") || none(s.n);

put("vA", state("A · every step, its pairs under its name", list((s) =>
  srow(s, { below: `<div class="under">${chipsOf(s)}</div>` }))) +
  state("A · with step 3 open", list((s) =>
  srow(s, { lit: s.n === 3, below: `<div class="under">${chipsOf(s)}</div>` }), 3)));

const count = (s) => `<span class="note sm">${pairsOf(s.n).length} pair${pairsOf(s.n).length === 1 ? "" : "s"}</span>`;
const sub = (s) => pairsOf(s.n).map((p) => `<div class="srow in"><span class="chev"></span>${chip(p, COL[s.n - 1])}
  <span class="note sm">pair ${s.n} of chain ${chainName(CHAINS.find((c) => c.includes(p)))}</span></div>`).join("");
put("vB", state("B · a count; nothing else until opened", list((s) => srow(s, { chev: "›", inline: count(s) }))) +
  state("B · step 1 opened by its chevron", list((s) => s.n === 1 ?
    srow(s, { chev: "⌄", inline: count(s), below: sub(s) }) : srow(s, { chev: "›", inline: count(s) }))));

const trail = (s) => `<span class="trail">${pairsOf(s.n).join(" · ") || "—"}</span>`;
put("vC", state("C · the pairs trail the name, on the same line", list((s) => srow(s, { inline: trail(s) }))) +
  state("C · eighteen nodes: the line is cut and ends in …", list((s) =>
  srow(s, { inline: `<span class="trail">${s.n === 1 ? "1→2 · 2→4 · 6→7 · 11→12 · 14→16 · 9→10" : pairsOf(s.n).join(" · ") || "—"}</span>` }))));

const ladRow = (s, lit) => `<tr class="${lit ? "lit" : ""}"><th>${label(s)}</th>${CHAINS.map((c) =>
  `<td>${c[s.n - 1] ? chip(c[s.n - 1], COL[s.n - 1]) : "<span class=\"note\">—</span>"}</td>`).join("")}<td class="ic">⋯</td></tr>`;
const ladList = (lit) => `<div class="card"><b class="ttl">Steps</b><div class="find">⌕ find a step…</div>
  <table class="ladder"><tr><th></th>${CHAINS.map((c) => `<th>${chainName(c)}</th>`).join("")}<th></th></tr>
  ${STEPS.map((s) => ladRow(s, s.n === lit)).join("")}</table></div>`;
put("vD", state("D · the step list is a ladder: a row per step, a column per chain", ladList(0), "wide2") +
  state("D · step 2 open", ladList(2), "wide2"));

const lightList = (n) => `<div class="card"><b class="ttl">Steps</b>${graph(onlyStep(n))}<div class="group" style="margin-top:10px">
  ${STEPS.map((s) => srow(s, { lit: s.n === n, inline: count(s) })).join("")}</div></div>`;
put("vE", state("E · a graph over the list lights the open step's pairs: step 1", lightList(1)) +
  state("E · step 2", lightList(2)) + state("E · step 4 lights nothing", lightList(4)));

const swatch = (s) => `<span class="sw" style="background:${COL[s.n - 1]}"></span>`;
put("vF", state("F · every pair in its step's colour; a row carries its colour", `<div class="card"><b class="ttl">Steps</b>
  ${graph(byStep)}<div class="group" style="margin-top:10px">${STEPS.map((s) => srow(s, { chev: swatch(s), inline: count(s) })).join("")}</div></div>`));
