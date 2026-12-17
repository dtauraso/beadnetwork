const STEPS = [
  [1, "rotate 1, rotate2", 3], [2, "rotate 3, rotate 2", 2], [3, "rotate 2, rotate 1", 2],
  [4, "rotate triangle changes triangle shape", 2], [5, "different centers different rotation deltas", 2],
  [6, "rotate theta around phi == 0", 2], [7, "rotate theta around a cone", 2],
  [8, "rotate theta around phi == 10", 2], [9, "1 ccw, 3 cw", 2], [10, "rotate triangle", 1], [11, "", 1],
];
const OPEN = "step 1 · rotate 1, rotate2 / step 1";

function stepLabel(n, name) {
  return name ? `step ${n} · ${name}` : `step ${n}`;
}

function treeRow(label, kids, depth, open, opt = {}) {
  const mark = kids ? (open ? "▾" : "›") : "";
  return `<div class="cell tree ${opt.shown ? "sel" : ""}" style="padding-left:${10 + depth * 22}px">
    <span class="tw">${mark}</span><span class="tl" style="${opt.here ? "font-weight:600" : ""}">${label}</span>
    ${kids ? `<span class="sub">${kids}</span>` : ""}<span class="spacer"></span><span class="chev">•••</span></div>`;
}

function stepTree(opt = {}) {
  const shown = opt.rows ?? STEPS.length;
  const inner = [1, 2, 3].map(i => treeRow(`step ${i}`, 0, 1, false, { shown: i === 1, here: i === 1 })
    + (i === 1 && opt.inline ? `<div class="inline-step">${openStep({ ...opt, bare: true })}</div>` : "")).join("");
  const rows = STEPS.slice(0, shown).map(([n, name, k]) =>
    treeRow(stepLabel(n, name), k, 0, n === 1, { here: n === 1 }) + (n === 1 ? inner : "")).join("");
  const more = shown < STEPS.length ? `<div class="cell sub">${STEPS.length - shown} more steps…</div>` : "";
  return `<div class="cell search">⌕&nbsp; find a step…</div>
    <div class="crumb"><span>showing ${OPEN}</span><span class="spacer"></span><span class="btn">▶ play</span></div>
    <div class="grp">${rows}${more}</div>`;
}

function stepLinks(opt = {}) {
  const first = opt.swipe ? swipedRow() : linkRow("1 → 2", "−2φ −2θ +1r", 0.2, "2.50 0 3", opt.node);
  return `<div class="grp-h" style="display:flex">Links${opt.node ? " · node 2's lit" : ""}<span class="spacer"></span>φ&nbsp;&nbsp;θ&nbsp;&nbsp;r</div>
  <div class="grp">${first}${linkRow("2 → 3", "not turned", 0.45, "5 0 3", opt.node)}</div>`;
}

function openStep(opt = {}) {
  const head = opt.bare ? "" : `<div class="cell head" style="justify-content:space-between;gap:10px">
      <b>${OPEN}</b><span class="sub">press all 2 links</span></div>`;
  const step = (k) => `<div class="cell"><span>${k}</span><span class="spacer"></span>
      <span class="stepper"><i>−</i><b>${k === "Repeat" ? "×50" : k + "·"}</b><i>+</i></span></div>`;
  return `<div class="grp">${head}${["Repeat", "φ", "θ", "r"].map(step).join("")}</div>${stepLinks(opt)}`;
}

function scrollHint(text, bg = "242,242,247") {
  return `<div class="abs" style="right:3px;top:44px;width:3px;height:150px;border-radius:2px;background:rgba(60,60,67,0.35)"></div>
  <div class="abs" style="left:0;right:0;bottom:0;height:64px;display:flex;align-items:flex-end;justify-content:center;
    padding-bottom:10px;font-size:13px;font-weight:600;color:var(--label2);
    background:linear-gradient(rgba(${bg},0),rgba(${bg},1) 60%)">${text}</div>`;
}
