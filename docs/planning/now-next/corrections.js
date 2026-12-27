const pic = (s, o = {}) => {
  const dots = o.dots || [0, 1, 2], colour = (id) => COL[LINKS.findIndex(([a]) => a === id) + 1];
  const nodes = Object.entries(s.at).map(([id, p]) => `<circle cx="${p[0]}" cy="${p[1]}" r="${R}" fill="#e3e7ea" fill-opacity=".85" stroke="${colour(id)}" stroke-width="4"/>`).join("");
  const now = LINKS.map(([a], i) => arrow(s.at[a], vec(...s.now[i]), COL[i + 1], false, 4)).join("");
  const next = dots.map((i) => arrow(s.at[LINKS[i][0]], vec(...nextOf(s, i)), COL[i + 1], true, 5)).join("");
  const ids = Object.entries(s.at).map(([id, p]) => `<text x="${p[0]}" y="${p[1] + 5}" text-anchor="middle" font-size="16" font-weight="700" stroke="#fff" stroke-width="4" paint-order="stroke">${id}</text>`).join("");
  return `<svg class="stage" viewBox="${o.box || "120 15 290 330"}" role="img" aria-label="nodes 4, 5 and 9 with their vectors">${nodes}${now}${next}${ids}</svg>`;
};

const played = (n) => {
  const x = fresh();
  for (let k = 0; k < n; k += 1) play(x);
  return x;
};
const undone = played(2);
reset(undone);

const card = (title, rows) => `<div class="card"><div class="head" style="margin-bottom:12px"><b>${title}</b></div><div class="group">${rows.join("")}</div></div>`;
const step = (l, v) => cell(`${l}<span class="stp"><button disabled style="opacity:1">−</button><em>${v}</em><button disabled style="opacity:1">+</button></span>`);
const plays = (n) => cell(`<span class="note">played ×${n}</span><span class="pill">↺ reset</span><span class="pill lit">▶ play</span>`, "bar");

const FIXES = [
  ["1. A next vector starts at its own pair's start node", "The delta on 4 → 5 is for 4 → 5, so its dotted vector starts at 4, where its solid one starts.",
    [["4 → 5's dotted vector starts at 4", pic(fresh(), { dots: [0] })]]],
  ["2. Each vector has its own colour", "Solid, dotted and the outline of the node it starts from are all that vector's colour.",
    [["4 → 5 blue, 5 → 9 orange, 9 → 4 green", pic(fresh())]]],
  ["3. − and + move only the dotted vector", "The dotted vector shows what the delta would do. The solid vector and the nodes stay still until play. Here + is pressed once on 4 → 5's φ.",
    [["Only 4 → 5's dotted vector turns", pic(fresh(), { dots: [0] })]]],
  ["4. Play visits every step, then tells the screen", "Play does now = now + delta for step 1, then 2, up to n. It waits for nothing in between. The screen changes once, after n.",
    [["Before play", pic(fresh())], ["After step n: the only change on the screen", pic(played(1))]]],
  ["5. The next dotted vectors show after every play", "Once a next has become the now, the dotted vector shows the new now + delta, for the next round.",
    [["After play ×1, the dotted vectors show round 2", pic(played(1))], ["After play ×2, they show round 3", pic(played(2))]]],
  ["6. How the nodes rotate does not change", "This plan is only about now, next, play and reset. The nodes move as they do on main, one pair at a time. With no r in the deltas, every side stays 3 long.",
    [["Every side is 3 and every arrow ends on its node", pic(played(1), { dots: [] })]]],
  ["7. Reset is play in reverse", "Reset visits n down to 1 and does now = now − delta. It does that as many times as play was pressed, then tells the screen once.",
    [["Before reset: played ×2", pic(played(2))], ["After reset: ×0, and everything is back where it began", pic(undone)]]],
  ["8. One count, and no locks", "The only number kept is how many times play was pressed. A delta can always be changed. Reset takes off whatever the delta is.",
    [["One count on the top step, and the delta stays open", card("Steps", [plays(2), step("φ", "+1")])]]],
  ["9. Everything else stays as it is on main", "Repeat stays in Open step, and Δt stays in Frame. Both set the speed of main's timed play, so with this play they have nothing to do.",
    [["Open step", card("Open step", [step("φ", "φ·"), step("θ", "θ·"), step("r", "r·"), step("Repeat", "×1")])], ["Frame", card("Frame", [step("Δt", "16")])]]],
];

document.getElementById("fixes").innerHTML = FIXES.map(([h, why, pics]) => `<section class="fix"><h2>${h}</h2><p class="lede">${why}</p><div class="sides">${pics.map(([cap, body]) =>
  `<div class="state"><div class="cap">${cap}</div>${body}</div>`).join("")}</div></section>`).join("");

const all = fresh();
const showAll = () => {
  document.getElementById("allstage").innerHTML = pic(all, { box: "0 0 420 420", dots: LINKS.map((_, i) => i).filter((i) => all.d[i][0]) });
  document.getElementById("allside").innerHTML = card("Steps", [
    cell(`<span class="note">played ×${all.played}</span><button class="pill" data-fix="reset" ${all.played ? "" : "disabled"}>↺ reset</button><button class="pill lit" data-fix="play">▶ play</button>`, "bar"),
    ...LINKS.map((_, i) => cell(`<span class="pair" style="border-color:${COL[i + 1]}">${name(i)}</span> &nbsp;φ<span class="stp"><button data-fix="${i}" data-by="-1" aria-label="${name(i)} φ minus">−</button><em>${signed(all.d[i][0])}</em><button data-fix="${i}" data-by="1" aria-label="${name(i)} φ plus">+</button></span>`)),
  ]);
};
document.addEventListener("click", (e) => {
  const b = e.target.closest("[data-fix]");
  if (!b) return;
  if (b.dataset.fix === "play") play(all);
  else if (b.dataset.fix === "reset") reset(all);
  else all.d[Number(b.dataset.fix)][0] += Number(b.dataset.by);
  showAll();
});
showAll();

const tab = (which) => {
  for (const id of ["plan", "corrections"]) {
    document.getElementById("tab-" + id).hidden = id !== which;
    document.querySelector(`[data-tab="${id}"]`).classList.toggle("lit", id === which);
    document.querySelector(`[data-tab="${id}"]`).setAttribute("aria-selected", String(id === which));
  }
};
document.querySelectorAll("[data-tab]").forEach((b) => b.addEventListener("click", () => tab(b.dataset.tab)));
tab(location.hash === "#plan" ? "plan" : "corrections");
