const SPOKES =[["c", "4"], ["4", "5"], ["c", "5"], ["5", "9"], ["c", "9"], ["9", "4"]], turnOf = () => [2, 0, 0];
const SIX_COL = { c: REST, 4: COL[0], 5: COL[1], 9: COL[2] };
const radial = (() => {
  const { at, now } = triangle([]), c = times(plus(plus(at[4], at[5]), at[9]), 1 / 3), r = long(less(at[4], c));
  return { at: { ...at, c }, now: [[8, 0, r], now[0], [0, 0, r], now[1], [4, 0, r], now[2]], played: 0 };
})();

const placeSix = (x, i) => { x.at[SPOKES[i][1]] = plus(x.at[SPOKES[i][0]], arrowOf(x.now[i], NONE)); };
const stepSix = (x, i) => {
  x.now[i] = plus(x.now[i], turnOf(i));
  placeSix(x, i);
};
const playSix = (x) => {
  SPOKES.forEach((_, i) => stepSix(x, i));
  x.played += 1;
};
const undoSix = (x) => {
  for (let i = SPOKES.length - 1; i >= 0; i -= 1) x.now[i] = less(x.now[i], turnOf(i));
  SPOKES.forEach((_, i) => placeSix(x, i));
  x.played -= 1;
};

const drawSix = (x) => {
  const flat = ([px, py]) => [px * 52, -py * 52], after = copyOf(x);
  const edge = (s, i) => [flat(s.at[SPOKES[i][0]]), flat(plus(s.at[SPOKES[i][0]], arrowOf(s.now[i], NONE)))];
  const now = SPOKES.map((_, i) => edge(x, i)), next = SPOKES.map((_, i) => {
    stepSix(after, i);
    return edge(after, i);
  });
  const spots = [...now, ...next].flat(), side = (k, pick, room) => pick(...spots.map((p) => p[k] + room));
  const left = Math.min(-125, side(0, Math.min, -30)), top = Math.min(-240, side(1, Math.min, -30));
  const size = Math.max(285 - left, 170 - top, side(0, Math.max, 30) - left, side(1, Math.max, 30) - top);
  const all = Object.keys(x.at), draw = (edges, dotted) => edges.map((e, i) => line(...e, SIX_COL[SPOKES[i][0]], dotted, 4)).join("");
  const names = all.map((n) => [n, ...flat(x.at[n])]).map(([n, px, py]) => `<text x="${px}" y="${py + 8}" text-anchor="middle" font-size="24" font-weight="700" fill="#1c1c1e"
    stroke="#fff" stroke-width="5" paint-order="stroke">${n}</text>`).join("");
  return card("c, 4, 5, 9", "solid is now, dotted is next", `${left} ${top} ${size} ${size}`,
    all.map((n) => node(flat(x.at[n]), "", SIX_COL[n])).join("") + draw(now, false) + draw(next, true)
    + next.map((e, i) => node(e[1], SPOKES[i][1], SIX_COL[SPOKES[i][1]], true)).join("") + names);
};

const showSix = () => {
  document.getElementById("radial-stage").innerHTML = drawSix(radial);
  document.getElementById("radial-steps").innerHTML = `<div class="card"><b>Steps</b><div class="group">
    ${cell(`<span class="note">played ×${radial.played}</span><button class="pill" data-do="reset" ${radial.played ? "" : "disabled"}>↺ reset</button>
      <button class="pill lit" data-do="play">▶ play</button>`, "bar")}
    ${SPOKES.map(([a, b], i) => cell(`<span class="dot" style="background:${SIX_COL[a]}"></span>step ${i + 1}<span class="note">φ ${signed(turnOf(i)[0])}</span><span
      class="pair" style="border-color:${SIX_COL[a]}">${a} → ${b}</span>`)).join("")}</div></div>`;
};

document.getElementById("radial").addEventListener("click", (e) => {
  const b = e.target.closest("[data-do]");
  if (!b) return;
  if (b.dataset.do === "play") playSix(radial);
  while (b.dataset.do === "reset" && radial.played > 0) undoSix(radial);
  showSix();
});
showSix();
