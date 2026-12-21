const chipsOf = (s) => (s.kids ? parentNote(s) : pairsOf(s.n).map((p) => chip(p, COL[s.n - 1])).join("") || none(s.n));
const isOpen = (s) => s.d === 1 && s.n === 2;
const nestCap = (v) => `${v} · nested: step 3 holds two inner steps, its own level; its inner step 2 is open`;

put("vA", state("A · every step, its pairs under its name", list((s) =>
  srow(s, { below: `<div class="under">${chipsOf(s)}</div>` }))) +
  state(nestCap("A"), list((s) => srow(s, { lit: isOpen(s), below: `<div class="under">${chipsOf(s)}</div>` }), INNER, NEST)));

const count = (s) => (s.kids ? "" : `<span class="note sm">${pairsOf(s.n).length} pair${pairsOf(s.n).length === 1 ? "" : "s"}</span>`);
const sub = (s) => pairsOf(s.n).map((p) => `<div class="srow in" style="padding-left:${34 + (s.d || 0) * 24}px">${chip(p, COL[s.n - 1])}
  <span class="note sm">pair ${s.n} of chain ${chainName(CHAINS.find((c) => c.includes(p)))}</span></div>`).join("");
const bRow = (s, open, lit) => srow(s, { lit, chev: s.kids ? "⌄" : open ? "⌄" : "›", inline: count(s), below: open ? sub(s) : "" });
put("vB", state("B · a count; nothing else until opened", list((s) => bRow(s, false))) +
  state("B · step 1 opened by its chevron", list((s) => bRow(s, s.n === 1))) +
  state(nestCap("B") + "; a parent's chevron still folds its inner steps, an inner step's chevron opens its pairs",
    list((s) => bRow(s, isOpen(s), isOpen(s)), INNER, NEST)));

const trail = (s) => `<span class="trail">${s.kids ? "inner steps" : pairsOf(s.n).join(" · ") || "—"}</span>`;
put("vC", state("C · the pairs trail the name, on the same line", list((s) => srow(s, { inline: trail(s) }))) +
  state("C · eighteen nodes: the line is cut and ends in …", list((s) =>
  srow(s, { inline: `<span class="trail">${s.n === 1 ? "1→2 · 2→4 · 6→7 · 11→12 · 14→16 · 9→10" : pairsOf(s.n).join(" · ") || "—"}</span>` }))) +
  state(nestCap("C"), list((s) => srow(s, { lit: isOpen(s), inline: trail(s) }), INNER, NEST)));

const ladRow = (s, lit) => `<tr class="${lit ? "lit" : ""}"><th style="padding-left:${8 + (s.d || 0) * 24}px">${s.kids ? "⌄ " : ""}${label(s)}</th>
  ${s.kids ? `<td colspan="${CHAINS.length}"><span class="note">holds no pair: its ${s.kids} inner steps do</span></td>` :
  CHAINS.map((c) => `<td>${c[s.n - 1] ? chip(c[s.n - 1], COL[s.n - 1]) : "<span class=\"note\">—</span>"}</td>`).join("")}<td class="ic">⋯</td></tr>`;
const ladList = (rows, lit) => `<div class="card"><b class="ttl">Steps</b><div class="find">⌕ find a step…</div>
  <table class="ladder"><tr><th></th>${CHAINS.map((c) => `<th>${chainName(c)}</th>`).join("")}<th></th></tr>
  ${rows.map((s) => ladRow(s, lit(s))).join("")}</table></div>`;
put("vD", state("D · the step list is a ladder: a row per step, a column per chain", ladList(STEPS, () => false), "wide2") +
  state("D · step 2 open", ladList(STEPS, (s) => s.n === 2), "wide2") +
  state(nestCap("D"), ladList(NEST, isOpen), "wide2"));

const lightList = (n, rows = STEPS, lit = (s) => s.n === n && !s.d) => `<div class="card"><b class="ttl">Steps</b>${graph(onlyStep(n))}
  <div class="group" style="margin-top:10px">${rows.map((s) => srow(s, { lit: lit(s), inline: count(s) })).join("")}</div></div>`;
put("vE", state("E · a graph over the list lights the open step's pairs: step 1", lightList(1)) +
  state("E · step 2", lightList(2)) + state("E · step 4 lights nothing", lightList(4)) +
  state(nestCap("E") + ", so pair 2 of every chain is lit", lightList(2, NEST, isOpen)));

const swatch = (s) => (s.kids ? "⌄" : `<span class="sw" style="background:${COL[s.n - 1]}"></span>`);
const fCard = (rows) => `<div class="card"><b class="ttl">Steps</b>${graph(byStep)}<div class="group" style="margin-top:10px">
  ${rows.map((s) => srow(s, { lit: false, chev: swatch(s), inline: count(s) })).join("")}</div></div>`;
put("vF", state("F · every pair in its step's colour; a row carries its colour", fCard(STEPS)) +
  state("F · nested: the colour is the place n, so step 3's inner step 1 is blue like step 1", fCard(NEST)));
