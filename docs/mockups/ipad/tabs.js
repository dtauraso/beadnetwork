const TAB_GROUPS = [
  { label: "Now", tabs: [["index.html", "Today"]] },
  {
    label: "The plan",
    tabs: [
      ["a-split.html", "A · Sidebar + inspector"],
    ],
  },
];

const SUBTABS = {
  "a-split.html": [
    ["a-split.html", "Sides (the plan)"],
    ["a-places.html#bottom", "Both bottom"],
    ["a-places.html#top", "Both top"],
    ["a-places.html#top-bottom", "Tree top, step bottom"],
    ["a-places.html#bottom-right", "Tree bottom, step right"],
    ["a-places.html#corner", "Corner cards", "Corner cards · where the two cards go", [
      ["a-places.html#corner", "Tree top left, step bottom right"],
      ["a-places.html#corner-bl", "Tree bottom left, step top right"],
      ["a-places.html#corner-right", "Both on the right"],
      ["a-places.html#corner-left", "Both on the left"],
      ["a-places.html#corner-one", "One card, both inside"],
    ]],
  ],
};

function herePage() {
  const file = location.pathname.split("/").pop() || "index.html";
  const subs = Object.values(SUBTABS).find(s => s.some(([h]) => h.split("#")[0] === file));
  if (!subs) return { file, here: file, sub: file };
  const exact = file + location.hash;
  const owner = subs.find(([h, , , kids]) => h === exact || (kids || []).some(([k]) => k === exact));
  const here = owner ? exact : subs.find(([h]) => h.startsWith(file))[0];
  return { file, here, sub: owner ? owner[0] : here };
}

function tabRow(label, list, on) {
  return `<div class="subbar"><span class="tlabel" style="flex-basis:100%">${label}</span>${
    list.map(([h, n]) => `<a href="${h}" class="tab ${h === on ? "on" : ""}">${n}</a>`).join("")}</div>`;
}

function renderTabs() {
  const { file, here, sub } = herePage();
  const parent = Object.keys(SUBTABS).find(k => SUBTABS[k].some(([h]) => h.split("#")[0] === file)) || file;
  const subs = SUBTABS[parent];
  const kidsOf = subs && subs.find(([h]) => h === sub);
  const subbar = subs ? tabRow(`${parent[0].toUpperCase()} · where the steps show`, subs, sub) +
    (kidsOf && kidsOf[3] ? tabRow(kidsOf[2], kidsOf[3], here) : "") : "";
  const groups = TAB_GROUPS.map(g => {
    const tabs = g.tabs.map(([href, name]) =>
      `<a href="${href}" class="tab ${href === parent ? "on" : ""}">${name}</a>`).join("");
    return `<div class="tgroup">
      <div class="tlabel">${g.label}</div><div class="trow">${tabs}</div></div>`;
  }).join("");
  document.getElementById("tabs").innerHTML =
    `<div class="tbar"><b class="tbrand">BeadNetwork on iPad</b>${groups}</div>${subbar}`;
  const variant = here.split("#")[1];
  document.querySelectorAll(".shot[data-variant]").forEach(s => {
    s.style.display = s.dataset.variant === variant ? "" : "none";
  });
  window.dispatchEvent(new Event("resize"));
}

renderTabs();
window.addEventListener("hashchange", renderTabs);
