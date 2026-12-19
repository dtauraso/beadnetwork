const TABS = [
  ["index.html", "Overview"],
  ["load.html", "Loading"],
  ["tasks.html", "Tasks and inboxes"],
  ["edit.html", "An edit, end to end"],
  ["math.html", "From a's polar to b's: one link, step by step"],
  ["play.html", "Play and time"],
  ["files.html", "Files"],
  ["chrome.html", "Screen"],
];

function renderTabs() {
  const here = location.pathname.split("/").pop() || "index.html";
  const tabs = TABS.map(([h, n]) => `<a href="${h}" class="tab ${h === here ? "on" : ""}">${n}</a>`).join("");
  document.getElementById("tabs").innerHTML =
    `<div class="tbar"><b class="tbrand">How the φ, θ tab works today</b><div class="trow">${tabs}</div>${stepTabs()}</div>`;
}

function stepTabs() {
  const main = document.querySelector("main[data-steps]");
  if (!main) return "";
  const parts = [{ name: "Start", nodes: [] }];
  for (const n of [...main.children].filter((n) => n.tagName !== "H1")) {
    if (n.tagName === "H2") parts.push({ name: n.textContent.split(" · ")[0].trim(), nodes: [] });
    parts[parts.length - 1].nodes.push(n);
  }
  parts.forEach((p, i) => { const s = document.createElement("section"); s.dataset.step = i; p.nodes.forEach((n) => s.append(n)); main.append(s); });
  addEventListener("hashchange", showStep);
  queueMicrotask(showStep);
  return `<div class="trow sub">${parts.map((p, i) => `<a href="#s${i}" class="tab">${p.name}</a>`).join("")}</div>`;
}

function showStep() {
  const m = location.hash.match(/^#s(\d+)$/), on = m && document.querySelector(`main > [data-step="${m[1]}"]`) ? m[1] : "0";
  document.querySelectorAll("main[data-steps] > section").forEach((s) => (s.hidden = s.dataset.step !== on));
  document.querySelectorAll(".trow.sub .tab").forEach((a) => a.classList.toggle("on", a.hash === `#s${on}`));
  scrollTo(0, 0);
}

renderTabs();
