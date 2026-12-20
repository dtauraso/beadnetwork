const LINKS = [["1 → 2", "−1φ −1r", "2.50 0 3"], ["2 → 3", "not turned", "5 0 3"], ["4 → 5", "+1r", "0 0 3"]];

const stp = (v) => `<span class="stp"><i>−</i><em>${v}</em><i>+</i></span>`;
const cell = (inner, cls = "") => `<div class="cell ${cls}">${inner}</div>`;

const cardTop = (tab = "Links") => `<div class="head"><b>Open step</b><span class="pill">Frame</span></div>
<div class="seg">${["Links", "Network", "New"].map((t) => `<span class="${t === tab ? "on" : ""}">${t}</span>`).join("")}</div>`;

const stepGroup = () => `<div class="group">${cell("<span>step 1 · rotate 1, rotate2 / st…</span><span>press all 3 links</span>", "step")}
${cell("Repeat" + stp("×50"))}${cell("φ" + stp("φ·"))}${cell("θ" + stp("θ·"))}${cell("r" + stp("r·"))}</div>`;

function link([name, note, num], opts = {}) {
  const [a, b] = name.split(" → ");
  const end = opts.plus ? ` <span class="plus ${opts.plus === "hot" ? "hot" : ""}">＋</span>` : "";
  const nm = opts.plusFrom ? `${a} → ${b}${end}` : name + end;
  return cell(`<span class="dot"></span><span class="name">${nm}</span><span class="note">${note}</span>
<span class="dial"></span><span class="num">${num}</span>`, opts.cls ?? "");
}

const linksHead = () => `<div class="hd"><span>LINKS</span><span>Φ Θ R</span></div>`;

function draft(from, counts) {
  return cell(`<span class="dot" style="background:var(--or)"></span><span class="name">${from} → <span class="ghost">6</span></span>
<span class="note">new node, placed from ${from}</span>`, "draft")
    + cell("φ" + stp(counts[0]), "draft sub") + cell("θ" + stp(counts[1]), "draft sub") + cell("r" + stp(counts[2]), "draft sub")
    + cell(`<span class="pill">Cancel</span><span class="pill lit">Add 5 → 6</span>`, "draft btns");
}

const card = (body, tab) => `<div class="card">${cardTop(tab)}${body}</div>`;
const state = (cap, html) => `<div class="state"><div class="cap">${cap}</div>${html}</div>`;
const list = (rows) => `${linksHead()}<div class="group">${rows.join("")}</div>`;

const added = ["5 → 6", "new · +1r", "0 0 3"];


const chainHead = (t) => `<div class="chain">${t}</div>`;
const tail = (from) => cell(`<span class="tail">＋ from ${from}</span><span class="note">a new node after ${from}</span>`);

document.getElementById("b").innerHTML = [
  state("1 · the list in chains, each ending in ＋ from its tail",
    card(stepGroup() + `${linksHead()}<div class="group">${chainHead("chain 1 → 2 → 3")}${link(LINKS[0])}${link(LINKS[1])}${tail("3")}
${chainHead("chain 4 → 5")}${link(LINKS[2])}${tail("5")}</div>`)),
  state("2 · ＋ from 5 opens the same draft at the chain's tail",
    card(stepGroup() + `${linksHead()}<div class="group">${chainHead("chain 1 → 2 → 3")}${link(LINKS[0])}${link(LINKS[1])}${tail("3")}
${chainHead("chain 4 → 5")}${link(LINKS[2])}${draft("5", ["0", "0", "+1"])}</div>`)),
  state("3 · Add: the chain reads 4 → 5 → 6",
    card(stepGroup() + `${linksHead()}<div class="group">${chainHead("chain 1 → 2 → 3")}${link(LINKS[0])}${link(LINKS[1])}${tail("3")}
${chainHead("chain 4 → 5 → 6")}${link(LINKS[2])}${link(added, { cls: "new" })}${tail("6")}</div>`)),
].join("");

const V = [["1 → 2", "−1φ −1r", "2.50 0 3"], ["2 → 3", "not turned", "5 0 3"], ["3 → 7", "+1r", "5 0 4"],
  ["2 → 8", "+2θ", "5 2 3"], ["4 → 5", "+1r", "0 0 3"], ["5 → 6", "+1r", "0 0 4"]];
const LIT = ["1 → 2", "2 → 3", "3 → 7"];
const lit = (on, l) => (!on ? "" : LIT.includes(l[0]) ? (l[0] === "3 → 7" ? "new" : "lit") : "dim");

const vRow = (l, on, plus) => link(l, { plus, cls: lit(on, l) });
const chains = (on) => card(stepGroup() + `${linksHead()}<div class="group">
${chainHead("chain 1 → 2 → 3 → 7")}${[V[0], V[1], V[2]].map((l) => vRow(l, on)).join("")}${tail("7")}
${chainHead("branch from 2 · 2 → 8")}<div class="sub">${vRow(V[3], on)}${tail("8")}</div>
${chainHead("chain 4 → 5 → 6")}${[V[4], V[5]].map((l) => vRow(l, on)).join("")}${tail("6")}</div>`);

const V1 = "1 · a longer chain 1 → 2 → 3 → 7, a branch 2 → 8, and 4 → 5 → 6";
const V2 = "2 · tap 3 → 7: it opens, and the links of its chain light";
document.getElementById("bv").innerHTML = [state(V1, chains(false)), state(V2, chains(true))].join("");

const sections = [...document.querySelectorAll("section[data-tab]")];
const ids = ["b", "d", "d2", "e"];
function show() {
  const i = Math.max(0, ids.indexOf(location.hash.slice(1)));
  sections.forEach((s, j) => { s.hidden = j !== i; });
  document.querySelectorAll(".tabs a").forEach((t, j) => t.classList.toggle("on", j === i));
}
document.getElementById("tabs").innerHTML = sections.map((s, j) => `<a href="#${ids[j]}">${s.dataset.tab}</a>`).join("");
addEventListener("hashchange", show);
show();
