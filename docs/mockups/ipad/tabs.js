const TAB_GROUPS = [
  { label: "Now", tabs: [["index.html", "Today"]] },
  {
    label: "Plans — pick one of four",
    alt: true,
    tabs: [
      ["a-split.html", "A · Sidebar + inspector", "1st"],
      ["b-float.html", "B · Floating panels", "2nd"],
      ["c-sheet.html", "C · Bottom sheet", "3rd"],
      ["d-popover.html", "D · Popovers on the diagram", "4th"],
    ],
  },
];

const SUBTABS = {
  "a-split.html": [
    ["a-split.html", "Sides (the plan)"],
    ["a-places.html#top-bottom", "Timeline top, step bottom"],
    ["a-places.html#bottom", "Both bottom"],
    ["a-places.html#top", "Both top"],
    ["a-places.html#bottom-right", "Timeline bottom, step right"],
    ["a-places.html#corner", "Timeline top, step in a corner"],
  ],
};

function herePage() {
  const file = location.pathname.split("/").pop() || "index.html";
  const subs = Object.values(SUBTABS).find(s => s.some(([h]) => h.split("#")[0] === file));
  if (!subs) return { file, here: file };
  const exact = file + location.hash;
  const here = subs.some(([h]) => h === exact) ? exact : subs.find(([h]) => h.startsWith(file))[0];
  return { file, here };
}

function renderTabs() {
  const { file, here } = herePage();
  const parent = Object.keys(SUBTABS).find(k => SUBTABS[k].some(([h]) => h.split("#")[0] === file)) || file;
  const subs = SUBTABS[parent];
  const subbar = subs ? `<div class="subbar"><span class="tlabel">${parent[0].toUpperCase()} · where the steps show:</span>${
    subs.map(([h, n]) => `<a href="${h}" class="tab ${h === here ? "on" : ""}">${n}</a>`).join("")}</div>` : "";
  const groups = TAB_GROUPS.map(g => {
    const tabs = g.tabs.map(([href, name, rank]) =>
      `<a href="${href}" class="tab ${href === parent ? "on" : ""}">${name}${
        rank ? `<span class="trank">${rank}</span>` : ""}</a>`).join(
      g.alt ? `<span class="or">or</span>` : "");
    return `<div class="tgroup ${g.alt ? "alt" : ""}">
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
