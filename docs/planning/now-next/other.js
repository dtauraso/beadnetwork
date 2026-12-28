const toOther = { ...triangle([]), ref: { 4: [0, 0], 5: [0, 0], 9: [0, 0] } }, TO_OTHER = [2, 0];

const turnAll = (x, change) => PAIRS.forEach(([a]) => { x.ref[a] = change(x.ref[a], TO_OTHER); });
const playToOther = (x) => {
  const now = { ...x.at };
  turnAll(x, plus);
  PAIRS.forEach(([a, b], i) => { x.at[b] = plus(now[a], arrowOf(x.now[i], x.ref[a])); });
  turnAll(x, plus);
  x.played += 1;
};
const undoToOther = (x) => {
  const now = { ...x.at };
  turnAll(x, less);
  PAIRS.forEach(([a, b], i) => { x.at[a] = less(now[b], arrowOf(x.now[i], x.ref[a])); });
  turnAll(x, less);
  x.played -= 1;
};

const drawToOther = (x) => {
  const flat = ([px, py]) => [px * 52, -py * 52], after = copyOf(x);
  playToOther(after);
  const tip = (s, i) => plus(s.at[PAIRS[i][0]], arrowOf(s.now[i], s.ref[PAIRS[i][0]])), pose = (p, ref) => [flat(p), flat(plus(p, arrowOf([0, 0, 1], ref)))];
  const now = PAIRS.map(([a], i) => [flat(x.at[a]), flat(tip(x, i))]);
  const nowRefs = PAIRS.map(([a]) => pose(x.at[a], x.ref[a])), nextRefs = PAIRS.map(([a]) => pose(after.at[a], after.ref[a]));
  const mid = times(PAIRS.reduce((p, [a]) => plus(p, x.at[a]), [0, 0, 0]), 1 / 3);
  const changes = PAIRS.map(([a], i) => {
    const to = PAIRS.findIndex(([b]) => long(less(after.at[b], x.at[a])) < 0.01), [px, py] = flat(x.at[a]), high = x.at[a][1] > mid[1];
    return `<text x="${px + (high ? 58 : 0)}" y="${py + (high ? -8 : 46)}" text-anchor="middle" font-size="24" font-weight="700" fill="${COL[i]}"
      stroke="#fff" stroke-width="5" paint-order="stroke">${a} → <tspan fill="${COL[to]}">${PAIRS[to][0]}</tspan></text>`;
  }).join("");
  const spots = [...now, ...nowRefs, ...nextRefs].flat(), side = (k, pick, room) => pick(...spots.map((p) => p[k] + room));
  const left = Math.min(-125, side(0, Math.min, -30)), top = Math.min(-240, side(1, Math.min, -30));
  const size = Math.max(285 - left, 170 - top, side(0, Math.max, 30) - left, side(1, Math.max, 30) - top);
  const names = PAIRS.map(([a]) => [a, ...flat(x.at[a])]).map(([a, px, py]) => `<text x="${px}" y="${py + 8}" text-anchor="middle" font-size="24" font-weight="700" fill="#1c1c1e"
    stroke="#fff" stroke-width="5" paint-order="stroke">${a}</text>`).join("");
  return card("4, 5, 9", "solid is now; 5 → 4 means 5 is there now and 4 is there next; yellow is a node's ref, dotted is next", `${left} ${top} ${size} ${size}`,
    PAIRS.map(([a], i) => node(flat(x.at[a]), "", COL[i])).join("") + now.map((e, i) => line(...e, COL[i], false, 4)).join("")
    + nowRefs.map((e) => line(...e, REF, false, 3)).join("") + nextRefs.map((e) => line(...e, REF, true, 4)).join("") + names + changes);
};

const showToOther = () => {
  document.getElementById("other-stage").innerHTML = drawToOther(toOther);
  document.getElementById("other-steps").innerHTML = `<div class="card"><b>Steps</b><div class="group">
    ${cell(`<span class="note">played ×${toOther.played}</span><button class="pill" data-do="reset" ${toOther.played ? "" : "disabled"}>↺ reset</button>
      <button class="pill lit" data-do="play">▶ play</button>`, "bar")}
    ${PAIRS.map(([a], i) => cell(`<span class="dot" style="background:${COL[i]}"></span>step ${i + 1}<span class="note">${a}'s ref.φ +2, then +2</span><span
      class="pair" style="border-color:${COL[i]}">${pairName(i)}</span>`)).join("")}</div></div>`;
};

document.getElementById("other").addEventListener("click", (e) => {
  const b = e.target.closest("[data-do]");
  if (!b) return;
  if (b.dataset.do === "play") playToOther(toOther);
  while (b.dataset.do === "reset" && toOther.played > 0) undoToOther(toOther);
  showToOther();
});
showToOther();
