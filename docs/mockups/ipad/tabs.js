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
  "a-split.html": [["a-split.html", "The plan"], ["a-places.html", "Places: where the steps show"]],
};

function subOf(here) {
  return Object.keys(SUBTABS).find(k => SUBTABS[k].some(([h]) => h === here));
}

function renderTabs() {
  const here = location.pathname.split("/").pop() || "index.html";
  const parent = subOf(here) || here;
  const subs = SUBTABS[parent];
  const subbar = subs ? `<div class="subbar"><span class="tlabel">${parent[0].toUpperCase()} ·</span>${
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
}

renderTabs();
