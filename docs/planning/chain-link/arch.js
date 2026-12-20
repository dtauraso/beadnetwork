const box = (title, lines, cls = "") => `<div class="task ${cls}"><b>${title}</b>${lines.map((l) => `<div>${l}</div>`).join("")}</div>`;
const arrow = (label, cls = "") => `<div class="arr ${cls}"><span>${label}</span></div>`;
const flow = (cap, parts) => `<div class="state wide"><div class="cap">${cap}</div><div class="flow">${parts.join("")}</div></div>`;

const card4 = box("card", ["＋1φ on a→b"], "ui");
const live = (what) => box("Package.Live", [what], "ui");

const today = flow("today · a→b moves b, and b→c is not told", [
  card4, arrow(".amount"),
  box("pair a→b", ["a", "a→b's counts", "b: b₀ → <em>b₁</em>"]), arrow(".at(b, b₁)"), live("b's file: b₁"),
  `<div class="gap"></div>`,
  box("pair b→c", ["b: still b₀", "b→c's counts w", "c: c₀ = b₀ + w"], "stale"),
]);

const next = flow("proposed · a→b moves b, then sends b₁ to every pair that starts at b", [
  card4, arrow(".amount"),
  box("pair a→b", ["a", "a→b's counts", "b: b₀ → <em>b₁</em>"]), arrow(".from(b₁)", "new"),
  box("pair b→c", ["b: b₀ → <em>b₁</em>", "b→c's counts w", "c: c₀ → <em>c₁ = b₁ + w</em>"]), arrow(".from(c₁)", "new"),
  box("pair c→d", ["c: c₀ → <em>c₁</em>", "…"]),
]);

const saves = flow("each pair saves only its own b, as today", [
  box("pair a→b", ["b₁"]), arrow(".at(b, b₁)"), live("b's file"),
  `<div class="gap"></div>`,
  box("pair b→c", ["c₁"]), arrow(".at(c, c₁)"), live("c's file"),
]);

const wire = flow("who b→c is: the model gives each pair the inboxes of the pairs that start at its b", [
  box("Builder.Model", ["starts and stops pairs", "(syncPairs)"], "ui"), arrow(".next([b→c, b→d])"),
  box("pair a→b", ["next: b→c, b→d"]),
]);

const grid = (rows) => `<table class="grid"><tr><th>a→b changes</th><th>before</th><th>today</th><th>proposed</th></tr>${rows
  .map(([n, ...c]) => `<tr><td>${n}</td>${c.map((v) => `<td class="${v.startsWith("!") ? "bad" : ""}">${v.replace("!", "")}</td>`).join("")}</tr>`).join("")}</table>`;
const copies = grid([
  ["b's saved polar", "b₀", "b₁", "b₁"], ["a→b's copy of b", "b₀", "b₁", "b₁"],
  ["b→c's copy of b", "b₀", "!b₀", "b₁"], ["c", "c₀", "!c₀", "c₁ = b₁ + w"],
]);

document.getElementById("d").innerHTML = [today, next].join("");
document.getElementById("dv").innerHTML = [saves, wire].join("");
document.getElementById("dt").innerHTML = `<div class="state">${copies}</div>`;
