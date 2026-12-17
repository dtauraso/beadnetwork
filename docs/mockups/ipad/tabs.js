const TAB_GROUPS = [
  { label: "Now", tabs: [["index.html", "Today"]] },
  {
    label: "Plans — pick one of four",
    alt: true,
    tabs: [
      ["a-split.html", "A · Sidebar + inspector", "1st"],
      ["b-float.html", "B · Floating panels", "3rd"],
      ["c-sheet.html", "C · Bottom sheet", "2nd"],
      ["d-popover.html", "D · Popovers on the diagram", "4th"],
    ],
  },
];

function renderTabs() {
  const here = location.pathname.split("/").pop() || "index.html";
  const groups = TAB_GROUPS.map(g => {
    const tabs = g.tabs.map(([href, name, rank]) =>
      `<a href="${href}" class="tab ${href === here ? "on" : ""}">${name}${
        rank ? `<span class="trank">${rank}</span>` : ""}</a>`).join(
      g.alt ? `<span class="or">or</span>` : "");
    return `<div class="tgroup ${g.alt ? "alt" : ""}">
      <div class="tlabel">${g.label}</div><div class="trow">${tabs}</div></div>`;
  }).join("");
  document.getElementById("tabs").innerHTML =
    `<div class="tbar"><b class="tbrand">BeadNetwork on iPad</b>${groups}</div>`;
}

renderTabs();
