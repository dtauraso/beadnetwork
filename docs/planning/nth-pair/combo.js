const colOf = (s) => COL[s.n - 1];
const nestOpen = (s) => s.d === 1 && s.n === 2;
const flatOpen = (s) => s.n === 2 && !s.d;
const nestCap2 = (v) => `${v} · nested: step 3's inner steps are a level of their own; inner step 2 is open`;
const lightCard = (n, rows, rowFor, faint) => `<div class="card"><b class="ttl">Steps</b>${graph(onlyStep(n), faint)}
  <div class="group" style="margin-top:10px">${rows.map(rowFor).join("")}</div></div>`;

const swatch2 = (s) => (s.kids ? "⌄" : `<span class="sw" style="background:${colOf(s)}"></span>`);
const gCard = (rows, open, n) => lightCard(n, rows, (s) => srow(s, { lit: open(s), chev: swatch2(s),
  below: `<div class="under">${chipsOf(s)}</div>` }), byStep);
put("cG", state("G · step 2 open: drawn full on the graph; every step's pairs as chips under its name", gCard(STEPS, flatOpen, 2)) +
  state(nestCap2("G"), gCard(NEST, nestOpen, 2)));

const count2 = (s) => (s.kids ? "" : `<span class="note sm">${pairsOf(s.n).length}</span>`);
const hCard = (rows, open, n) => lightCard(n, rows, (s) => srow(s, { lit: open(s), chev: swatch2(s), inline: count2(s) }), byStep);
put("cH", state("H · every step's pairs faint in its colour; the open step's drawn full", hCard(STEPS, flatOpen, 2)) +
  state(nestCap2("H"), hCard(NEST, nestOpen, 2)));

const iCard = (rows, open, n, opened) => lightCard(n, rows, (s) => bRow(s, opened(s), open(s)));
put("cI", state("I · step 2 open: the graph lights it; rows are a count", iCard(STEPS, flatOpen, 2, () => false)) +
  state("I · step 2's chevron opened: its pairs as rows", iCard(STEPS, flatOpen, 2, flatOpen)) +
  state(nestCap2("I"), iCard(NEST, nestOpen, 2, () => false)));

const jCard = (rows, open, n) => `<div class="card"><b class="ttl">Steps</b>${graph(onlyStep(n), byStep)}
  <table class="ladder" style="margin-top:10px"><tr><th></th>${CHAINS.map((c) => `<th>${chainName(c)}</th>`).join("")}<th></th></tr>
  ${rows.map((s) => ladRow(s, open(s))).join("")}</table></div>`;
put("cJ", state("J · step 2 open: the graph says where, the ladder names every step's pairs", jCard(STEPS, flatOpen, 2), "wide2") +
  state("J · step 1 open", jCard(STEPS, (s) => s.n === 1, 1), "wide2") + state(nestCap2("J"), jCard(NEST, nestOpen, 2), "wide2"));
