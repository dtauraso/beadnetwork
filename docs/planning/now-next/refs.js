const byRef = { ...triangle([]), ref: { 4: [0, 0], 5: [0, 0], 9: [0, 0] }, turn: { 4: [1, 0], 5: [2, 0], 9: [2, 0] } };
const TURNS = [0, 1, 2, 0];

const stepRef = (x, i) => {
  const [a, b] = PAIRS[i];
  x.ref[a] = plus(x.ref[a], x.turn[a]);
  x.at[b] = plus(x.at[a], arrowOf(x.now[i], x.ref[a]));
};
const playRefs = (x) => {
  TURNS.forEach((i) => stepRef(x, i));
  x.played += 1;
};
const undoRefs = (x) => {
  const from = (i) => less(x.at[PAIRS[i][1]], arrowOf(x.now[i], x.ref[PAIRS[i][0]]));
  x.ref[4] = less(x.ref[4], x.turn[4]);
  x.at[4] = from(0);
  ["9", "5", "4"].forEach((n) => { x.ref[n] = less(x.ref[n], x.turn[n]); });
  x.at[9] = from(2);
  x.at[5] = from(1);
  x.played -= 1;
};

const drawByRef = (x) => {
  const flat = ([px, py]) => [px * 52, -py * 52], after = copyOf(x);
  const edge = (p, i, ref) => [flat(p), flat(plus(p, arrowOf(x.now[i], ref)))], pose = (p, ref) => [flat(p), flat(plus(p, arrowOf([0, 0, 1], ref)))];
  const now = PAIRS.map(([a], i) => edge(x.at[a], i, x.ref[a])), nowRefs = PAIRS.map(([a]) => pose(x.at[a], x.ref[a]));
  const ahead = PAIRS.map(([a], i) => {
    const p = after.at[a];
    stepRef(after, i);
    return { edge: edge(p, i, after.ref[a]), ref: pose(p, after.ref[a]) };
  });
  const more = plus(after.ref[4], after.turn[4]), last = edge(after.at[4], 0, more), lastRef = pose(after.at[4], more);
  const dashes = (e, colour, width) => line(...e, colour, false, width).replace("/>", ` stroke-dasharray="14 7"/>`);
  const spots = [...now, ...nowRefs, ...ahead.flatMap((e) => [e.edge, e.ref]), last, lastRef].flat(), side = (k, pick, room) => pick(...spots.map((p) => p[k] + room));
  const left = Math.min(-125, side(0, Math.min, -30)), top = Math.min(-240, side(1, Math.min, -30));
  const size = Math.max(285 - left, 170 - top, side(0, Math.max, 30) - left, side(1, Math.max, 30) - top);
  const names = PAIRS.map(([a]) => [a, ...flat(x.at[a])]).map(([a, px, py]) => `<text x="${px}" y="${py + 8}" text-anchor="middle" font-size="24" font-weight="700" fill="#1c1c1e"
    stroke="#fff" stroke-width="5" paint-order="stroke">${a}</text>`).join("");
  return card("4, 5, 9", "solid is now, dotted is next, long dashes are 4 → 5 after 9 → 4 is done, rotated once more; yellow is a node's ref", `${left} ${top} ${size} ${size}`,
    dashes(last, COL[0], 4) + PAIRS.map(([a], i) => node(flat(x.at[a]), "", COL[i])).join("") + now.map((e, i) => line(...e, COL[i], false, 4)).join("")
    + ahead.map((e, i) => line(...e.edge, COL[i], true, 4)).join("") + PAIRS.map(([, b], i) => node(flat(after.at[b]), b, COL[(i + 1) % 3], true)).join("")
    + nowRefs.map((e) => line(...e, REF, false, 3)).join("") + ahead.map((e) => line(...e.ref, REF, true, 4)).join("") + dashes(lastRef, REF, 3) + names);
};

const showByRef = () => {
  document.getElementById("refs-stage").innerHTML = drawByRef(byRef);
  document.getElementById("refs-steps").innerHTML = `<div class="card"><b>Steps</b><div class="group">
    ${cell(`<span class="note">played ×${byRef.played}</span><button class="pill" data-do="reset" ${byRef.played ? "" : "disabled"}>↺ reset</button>
      <button class="pill lit" data-do="play">▶ play</button>`, "bar")}
    ${TURNS.map((i, n) => cell(`<span class="dot" style="background:${COL[i]}"></span>step ${n + 1}<span class="note">${PAIRS[i][0]}'s ref.φ ${signed(byRef.turn[PAIRS[i][0]][0])}</span><span
      class="pair" style="border-color:${COL[i]}">${pairName(i)}</span>`)).join("")}</div></div>`;
};

document.getElementById("refs").addEventListener("click", (e) => {
  const b = e.target.closest("[data-do]");
  if (!b) return;
  if (b.dataset.do === "play") playRefs(byRef);
  while (b.dataset.do === "reset" && byRef.played > 0) undoRefs(byRef);
  showByRef();
});
showByRef();
