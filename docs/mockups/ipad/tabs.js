const TAB_GROUPS = [
  { label: "Now", tabs: [["index.html", "Today"]] },
  {
    label: "Plans — pick one of four",
    alt: true,
    tabs: [
      ["a-split.html", "A · Sidebar + inspector"],
      ["b-float.html", "B · Floating panels"],
      ["c-sheet.html", "C · Bottom sheet"],
      ["d-popover.html", "D · Popovers on the diagram"],
    ],
  },
];

function renderTabs() {
  const here = location.pathname.split("/").pop() || "index.html";
  const groups = TAB_GROUPS.map(g => {
    const tabs = g.tabs.map(([href, name]) =>
      `<a href="${href}" class="tab ${href === here ? "on" : ""}">${name}</a>`).join(
      g.alt ? `<span class="or">or</span>` : "");
    return `<div class="tgroup ${g.alt ? "alt" : ""}">
      <div class="tlabel">${g.label}</div><div class="trow">${tabs}</div></div>`;
  }).join("");
  document.getElementById("tabs").innerHTML =
    `<div class="tbar"><b class="tbrand">BeadNetwork on iPad</b>${groups}</div>`;
}

renderTabs();
