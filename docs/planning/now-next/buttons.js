const UI_PAIRS = [["4", "5"], ["9", "5"], ["5", "6"]], UI_STEPS = [[0, 1], [2]], UI_COL = [COL[0], COL[0], COL[1]];
const uiName = (i) => UI_PAIRS[i].join(" → ");
const ui = {
  at: { 4: [0, 0, 0], 9: [3, 0, 0] }, ref: { 4: [3, 0], 9: [3, 0], 5: [0, 0], 6: [0, 0] },
  now: [[2, 6, 3], [4, 6, 3], [3, 0, 2]], changes: [[0, -1, 0], [0, -1, 0], [1, 0, 0]], turns: [0, 0, 0], played: 0,
};
let uiOpen = 0, uiMessage = "";

const uiTip = (x, i, by = 0) => plus(x.at[UI_PAIRS[i][0]], arrowOf(plus(x.now[i], times(x.changes[i], by)), x.ref[UI_PAIRS[i][0]]));
const uiPlace = (x) => UI_PAIRS.forEach(([, b], i) => { x.at[b] = uiTip(x, i); });
uiPlace(ui);

const uiLow = (x, i, by) => x.now[i][2] + by * x.changes[i][2] < 0;
const uiRefused = (x, pairs, by, what) => {
  const low = pairs.find((i) => uiLow(x, i, by(i)));
  if (low !== undefined) return `${uiName(low)} not ${what}: its r would go below 0`;
  if (pairs.length < 2) return "";
  const both = `${pairs.map(uiName).join(" and ")} not ${what}: `, b = UI_PAIRS[pairs[0]][1];
  if (pairs.some((i) => by(i) * x.changes[i][2] !== 0)) return `${both}an r would change`;
  return pairs.some((i) => long(less(uiTip(x, i, by(i)), uiTip(x, pairs[0], by(pairs[0])))) > 1e-9) ? `${both}they would not both point to ${b}` : "";
};
const uiTurn = (x, i, by) => { x.now[i] = plus(x.now[i], times(x.changes[i], by)); };

const uiPlay = (x) => {
  const said = UI_STEPS.map((pairs) => {
    const no = uiRefused(x, pairs, () => 1, "played");
    if (no) return no;
    pairs.forEach((i) => {
      uiTurn(x, i, 1);
      x.turns[i] += 1;
      x.at[UI_PAIRS[i][1]] = uiTip(x, i);
    });
    return "";
  });
  x.played += 1;
  return said.filter(Boolean).join(". ");
};
const uiReset = (x) => {
  const by = (i) => -x.turns[i], said = [...UI_STEPS].reverse().map((pairs) => {
    const no = pairs.some((i) => x.turns[i]) ? uiRefused(x, pairs, by, "reset") : "";
    if (no) return no;
    pairs.forEach((i) => {
      uiTurn(x, i, by(i));
      x.turns[i] = 0;
    });
    return "";
  }).filter(Boolean);
  uiPlace(x);
  if (!said.length) x.played = 0;
  return said.join(". ");
};
const uiApply = (x) => UI_STEPS[uiOpen].map((i) => {
  if (uiLow(x, i, 1)) return `${uiName(i)} not applied: its r would go below 0`;
  uiTurn(x, i, 1);
  x.at[UI_PAIRS[i][1]] = uiTip(x, i);
  return "";
}).filter(Boolean).join(". ");

const uiFlat = ([x, y, z]) => {
  const away = z * Math.cos(YAW) - x * Math.sin(YAW);
  return [(x * Math.cos(YAW) + z * Math.sin(YAW)) * 52, -(y * Math.cos(PITCH) - away * Math.sin(PITCH)) * 52];
};
const uiDraw = () => {
  const after = copyOf(ui), dots = [];
  UI_STEPS.forEach((pairs) => {
    pairs.forEach((i) => dots.push([i, uiFlat(after.at[UI_PAIRS[i][0]]), uiFlat(uiTip(after, i, 1))]));
    if (!uiRefused(after, pairs, () => 1, "")) pairs.forEach((i) => {
      uiTurn(after, i, 1);
      after.at[UI_PAIRS[i][1]] = uiTip(after, i);
    });
  });
  const colour = { 4: UI_COL[0], 9: UI_COL[1], 5: UI_COL[2], 6: "#6b6b70" };
  const inner = UI_PAIRS.map(([a], i) => line(uiFlat(ui.at[a]), uiFlat(uiTip(ui, i)), UI_COL[i], false, 4)).join("") + dots.map(([i, p, q]) => line(p, q, UI_COL[i], true, 4)).join("")
    + dots.map(([i, , q]) => node(q, UI_PAIRS[i][1], colour[UI_PAIRS[i][1]], true)).join("") + Object.keys(ui.at).map((n) => node(uiFlat(ui.at[n]), n, colour[n])).join("");
  document.getElementById("ui-stage").innerHTML = card("4, 5, 9, 6", "solid is now, dotted is next", "-190 -290 560 560", inner);
  document.getElementById("ui-steps").innerHTML = `<div class="card"><b>Steps</b><div class="group">
    ${cell(`<span class="note">played ×${ui.played}</span><button class="pill" data-do="reset" ${ui.played ? "" : "disabled"}>↺ reset</button><button class="pill lit" data-do="play">▶ play</button>`, "bar")}
    ${UI_STEPS.map((pairs, s) => cell(`<span class="dot" style="background:${COL[s]}"></span>step ${s + 1}<span style="margin-left:auto"></span>${pairs.map((i) => `<span class="pair" style="margin-left:0;border-color:${COL[s]}">${uiName(i)}</span>`).join("")}`,
      `pick ${s === uiOpen ? "sel" : ""}`, `data-open="${s}"`)).join("")}</div></div>`;
  document.getElementById("ui-open").innerHTML = `<div class="card"><b>Open step</b><div class="group">
    ${cell(`<b style="margin-right:auto">step ${uiOpen + 1}</b><button class="pill lit" data-do="apply">apply</button>`)}
    ${UI_STEPS[uiOpen].map((i) => [["φ", 0], ["θ", 1], ["r", 2]].map(([name, k]) => cell(`${uiName(i)} <b>${name}</b><span class="note">now ${signed(ui.now[i][k]).replace("+", "")}</span>
      <span class="stp"><button data-i="${i}" data-k="${k}" data-by="-1" aria-label="${uiName(i)} ${name} down">−</button><em>${signed(ui.changes[i][k])}</em><button data-i="${i}" data-k="${k}" data-by="1" aria-label="${uiName(i)} ${name} up">+</button></span>`)).join("")).join("")}</div></div>`;
  document.getElementById("ui-message").textContent = uiMessage;
};

document.getElementById("ui").addEventListener("click", (e) => {
  const b = e.target.closest("[data-do], [data-k], [data-open]");
  if (!b) return;
  uiMessage = "";
  if (b.dataset.do) uiMessage = { play: uiPlay, reset: uiReset, apply: uiApply }[b.dataset.do](ui);
  if (b.dataset.open) uiOpen = Number(b.dataset.open);
  if (b.dataset.k) ui.changes[Number(b.dataset.i)][Number(b.dataset.k)] += Number(b.dataset.by);
  uiDraw();
});
uiDraw();

const uiButton = (name, where, rows) => `<div class="card"><b>${name}</b> <span class="note">${where}</span><div class="group" style="margin-top:10px">
  ${rows.map(([k, t]) => `<div class="cell" style="display:block;padding:10px 12px;line-height:1.4"><b>${k}</b><br>${t}</div>`).join("")}</div></div>`;
show("ui-changes", [
  uiButton("− and +", "Open step card", [["On main", "changes the delta, and turns the solid arrow at once"], ["Proposed", "changes only the delta, so only the dotted arrow moves"], ["Incoming edges", "not checked"]]),
  uiButton("apply", "Open step card, new", [["On main", "no button; − and + do this themselves"],
    ["Proposed", "adds the open step's deltas to its pairs, each on its own, the way − and + do on main: the solid arrow turns and its end node moves. It is not a play, so it is not counted and ↺ reset does not undo it"],
    ["Incoming edges", "not checked. With two pairs into 5, the last one places it, and the other arrow can end off 5"]]),
  uiButton("▶ play", "the top step's row", [["On main", "plays the steps on a timer"], ["Proposed", "visits the steps 1 to n, each pair's next becomes its now, and the count goes up by 1"],
    ["Incoming edges", "checked. Pairs that would not all stay pointing to their end node are not played, and a message says why"]]),
  uiButton("↺ reset", "the top step's row, new", [["On main", "no button"], ["Proposed", "visits the steps n to 1 and takes off the deltas play added, and the count goes back to 0"],
    ["Incoming edges", "checked, the same way as play"]]),
]);
