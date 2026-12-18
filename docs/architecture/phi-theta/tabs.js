const TABS = [
  ["index.html", "Overview"],
  ["load.html", "Loading"],
  ["tasks.html", "Tasks and inboxes"],
  ["edit.html", "An edit, end to end"],
  ["play.html", "Play and time"],
  ["files.html", "Files"],
  ["chrome.html", "Screen"],
  ["pairs.html", "Proposal: a, b, a→b in pairs"],
];

function renderTabs() {
  const here = location.pathname.split("/").pop() || "index.html";
  const tabs = TABS.map(([h, n]) => `<a href="${h}" class="tab ${h === here ? "on" : ""}">${n}</a>`).join("");
  document.getElementById("tabs").innerHTML =
    `<div class="tbar"><b class="tbrand">How the φ, θ tab works today</b><div class="trow">${tabs}</div></div>`;
}

renderTabs();
