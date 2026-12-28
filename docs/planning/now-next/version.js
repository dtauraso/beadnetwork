const version = triangle([[1, 0, 0], [2, 0, 0], [2, 0, 0]]);

const undoRound = (x) => {
  const from = (i) => less(x.at[PAIRS[i][1]], arrowOf(x.now[i], NONE));
  x.at[4] = from(0);
  for (let i = PAIRS.length - 1; i >= 0; i -= 1) x.now[i] = less(x.now[i], x.changes[i]);
  x.at[9] = from(2);
  x.at[5] = from(1);
  x.played -= 1;
};

const drawVersion = () => {
  document.getElementById("version-stage").innerHTML = drawTriangle(version, "4, 5, 9", "solid is now, dotted is next, long dashes are 4 → 5 after 9 → 4 is done, rotated once more", true, true);
  document.getElementById("version-steps").innerHTML = `<div class="card"><b>Steps</b><div class="group">
    ${cell(`<span class="note">played ×${version.played}</span><button class="pill" data-do="reset" ${version.played ? "" : "disabled"}>↺ reset</button>
      <button class="pill lit" data-do="play">▶ play</button>`, "bar")}
    ${PAIRS.map((_, i) => cell(`<span class="dot" style="background:${COL[i]}"></span>step ${i + 1}<span class="note">φ ${signed(version.changes[i][0])}</span><span
      class="pair" style="border-color:${COL[i]}">${pairName(i)}</span>`)).join("")}</div></div>`;
};

document.getElementById("version").addEventListener("click", (e) => {
  const b = e.target.closest("[data-do]");
  if (!b) return;
  if (b.dataset.do === "play") play(version);
  while (b.dataset.do === "reset" && version.played > 0) undoRound(version);
  drawVersion();
});
drawVersion();
