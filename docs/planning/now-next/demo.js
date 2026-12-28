const live = triangle([[1, 0, 0], [1, 0, 0], [1, 0, 0]]);
let openStep = 0, message = "";

const copyOf = (x) => JSON.parse(JSON.stringify(x));
const pairName = (i) => PAIRS[i].join(" → ");
const signed = (x) => (x > 0 ? "+" : "") + String(x).replace("-", "−");
const why = (x, plays) => {
  const low = x.now.findIndex((v, i) => v[2] + plays * x.changes[i][2] < 0);
  return low < 0 ? "" : `not ${plays > 0 ? "played" : "reset"}: ${pairName(low)}'s r would go below 0`;
};
const separates = (x) => {
  const after = copyOf(x);
  play(after);
  const off = PAIRS.findIndex(([a, b], i) => long(less(plus(after.at[a], arrowOf(after.now[i], NONE)), after.at[b])) > 1e-9);
  return off < 0 ? "" : `not played: ${pairName(off)} would not stay pointing to ${PAIRS[off][1]}`;
};

const cell = (inner, cls = "", at = "") => `<div class="cell ${cls}" ${at}>${inner}</div>`;
const drawDemo = () => {
  document.getElementById("demo-stage").innerHTML = drawTriangle(live, "4, 5, 9", "solid is now, dotted is next");
  document.getElementById("demo-steps").innerHTML = `<div class="card"><b>Steps</b><div class="group">
    ${cell(`<span class="note">played ×${live.played}</span><button class="pill" data-do="reset" ${live.played ? "" : "disabled"}>↺ reset</button>
      <button class="pill lit" data-do="play">▶ play</button>`, "bar")}
    ${PAIRS.map((_, i) => cell(`<span class="dot" style="background:${COL[i]}"></span>step ${i + 1}<span class="pair" style="border-color:${COL[i]}">${pairName(i)}</span>`,
      `pick ${i === openStep ? "sel" : ""}`, `data-open="${i}"`)).join("")}</div></div>`;
  const now = live.now[openStep], next = nextOf(live, openStep);
  document.getElementById("demo-open").innerHTML = `<div class="card"><b>Open step: step ${openStep + 1}, ${pairName(openStep)}</b><div class="group">
    ${[["φ", 0], ["r", 2]].map(([name, k]) => cell(`<b>${name}</b><span class="note">now ${now[k]}, next ${String(next[k]).replace("-", "−")}</span>
      <span class="stp"><button data-k="${k}" data-by="-1" aria-label="${name} down">−</button><em>${signed(live.changes[openStep][k])}</em><button data-k="${k}" data-by="1" aria-label="${name} up">+</button></span>`)).join("")}</div></div>`;
  document.getElementById("demo-message").textContent = message;
};

document.getElementById("demo").addEventListener("click", (e) => {
  const b = e.target.closest("[data-do], [data-k], [data-open]");
  if (!b) return;
  message = "";
  if (b.dataset.do === "play") {
    message = why(live, 1) || separates(live);
    if (!message) play(live);
  }
  if (b.dataset.do === "reset") {
    message = why(live, -live.played);
    if (!message) reset(live);
  }
  if (b.dataset.open) openStep = Number(b.dataset.open);
  if (b.dataset.k) live.changes[openStep][Number(b.dataset.k)] += Number(b.dataset.by);
  drawDemo();
});
drawDemo();
