const grid = (rows) => `<table class="grid"><tr><th>a→b changes</th><th>before</th><th>today</th><th>proposed</th></tr>${rows
  .map(([n, ...c]) => `<tr><td>${n}</td>${c.map((v) => `<td class="${v.startsWith("!") ? "bad" : ""}">${v.replace("!", "")}</td>`).join("")}</tr>`).join("")}</table>`;
const copies = grid([
  ["b's saved polar", "b₀", "b₁", "b₁"], ["a→b's copy of b", "b₀", "b₁", "b₁"],
  ["b→c's copy of b", "b₀", "!b₀", "b₁"], ["c", "c₀", "!c₀", "c₁ = b₁ + w"],
]);

document.getElementById("dt").innerHTML = `<div class="state">${copies}</div>`;
