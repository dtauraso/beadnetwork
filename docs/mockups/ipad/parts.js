function status(dark) {
  const c = dark ? "color:#fff" : "";
  return `<div class="status" style="${c}"><span>11:22&nbsp;&nbsp;Thu Dec 17</span>
    <span>◉ ≋ 100%</span></div>`;
}

const SCENES = [
  ["◯", "ring", 4], ["∿", "waves", 6], ["φ", "φ, θ", 3], ["α", "alpha", 5],
];

function sidebar(active = "φ, θ") {
  const rows = SCENES.map(([g, n, c]) =>
    `<div class="sb-row ${n === active ? "on" : ""}"><span class="g">${g}</span>${n}
      <span class="n">${c}</span></div>`).join("");
  return `<div style="height:34px"></div>
    <div class="sb-h">Scenes</div>${rows}
    <div class="sb-sec">Overlays</div>
    <div class="sb-row"><span class="g">◎</span>Bead lines<span class="toggle on" style="transform:scale(.8)"></span></div>
    <div class="sb-row"><span class="g">↗</span>Port arrows<span class="toggle on" style="transform:scale(.8)"></span></div>
    <div class="sb-row"><span class="g">#</span>Node labels<span class="toggle" style="transform:scale(.8)"></span></div>`;
}

function linkRow(pair, turn, frac, vals, sel) {
  return `<div class="cell ${sel ? "sel" : ""}">
    <span class="dot"></span><b class="mono">${pair}</b>
    <span class="sub mono">${turn}</span><span class="spacer"></span>
    ${dialSVG(frac)}<span class="mono" style="width:86px;text-align:right">${vals}</span></div>`;
}

function swipedRow() {
  return `<div class="swipe"><div class="cell sel" style="flex:1;margin-left:-60px">
    <span class="dot"></span><b class="mono">1 → 2</b><span class="sub mono">−2φ −2θ +1r</span></div>
    <div class="act" style="background:#8e8e93">Reset</div>
    <div class="act" style="background:#ff3b30">Delete</div></div>`;
}

function stepCard(opt = {}) {
  const s = "";
  const first = opt.swipe ? swipedRow() : linkRow("1 → 2", "−2φ −2θ +1r", 0.2, "2.50 0 3", true);
  return `<div class="grp">
    <div class="cell" style="justify-content:space-between">
      <b>Step 1</b><span class="sub">press all 2 links</span></div>
    <div class="cell"><span>Repeat</span><span class="spacer"></span>
      <span class="stepper" style="${s}"><i>−</i><b>×50</b><i>+</i></span></div>
    <div class="cell"><span>φ</span><span class="spacer"></span>
      <span class="stepper"><i>−</i><b>φ·</b><i>+</i></span></div>
    <div class="cell"><span>θ</span><span class="spacer"></span>
      <span class="stepper"><i>−</i><b>θ·</b><i>+</i></span></div>
    <div class="cell"><span>r</span><span class="spacer"></span>
      <span class="stepper"><i>−</i><b>r·</b><i>+</i></span></div>
  </div>
  <div class="grp-h" style="display:flex">Links<span class="spacer"></span>φ&nbsp;&nbsp;θ&nbsp;&nbsp;r</div>
  <div class="grp">
    ${first}
    ${linkRow("2 → 3", "not turned", 0.45, "5 0 3")}
  </div>`;
}

function inspectorLinks(opt = {}) {
  const tab = opt.tab || "Links";
  const tabs = ["Links", "Network", "New"].map(t =>
    `<span class="${t === tab ? "on" : ""}">${t}</span>`).join("");
  return `<div class="insp-pad">
    <div style="display:flex;align-items:center;gap:8px;margin:${opt.top ?? 34}px 0 12px">
      <b style="font-size:20px">${opt.title || "Inspector"}</b><span class="spacer"></span>
      <span class="btn">Frame</span></div>
    <div class="seg wide" style="margin-bottom:14px">${tabs}</div>
    <div class="grp">
      <div class="cell"><span style="color:var(--label2)">▾</span><b>rotate 1, rotate2</b>
        <span class="sub">3 steps</span><span class="chev">•••</span></div>
    </div>
    ${stepCard(opt)}
    <div class="grp">
      <div class="cell">Step 2<span class="chev">›</span></div>
      <div class="cell">Step 3<span class="chev">›</span></div>
      <div class="cell" style="color:var(--blue)">＋ Add step</div>
    </div></div>`;
}

function overlaysPopover() {
  const row = (n, on) => `<div class="cell">${n}<span class="toggle ${on ? "on" : ""}"></span></div>`;
  return `<div class="grp" style="margin:0">
    ${row("Bead lines", true)}${row("Port arrows", true)}
    ${row("Node labels", true)}${row("Interior wiring", false)}${row("Lattice", false)}</div>`;
}

function nodeMenu() {
  return `<div class="menu mat float">
    <div class="cell">Inspect<span class="chev">ⓘ</span></div>
    <div class="cell">Connect from here<span class="chev">↗</span></div>
    <div class="cell">Change kind<span class="chev">›</span></div>
    <div class="cell">Duplicate<span class="chev">⧉</span></div>
    <div class="cell danger">Delete<span class="chev" style="color:#ff3b30">⌫</span></div></div>`;
}

function finger(x, y, n, text, side = "right") {
  const tx = side === "right" ? "left:30px" : "right:30px;text-align:right";
  return `<div class="abs" style="left:${x - 18}px;top:${y - 18}px;z-index:70">
    <div class="touch">${n}</div>
    <div class="abs tnote" style="${tx};top:4px">${text}</div></div>`;
}

function arrowTip(x, y, dir = "up") {
  const b = { up: "border-bottom-color", down: "border-top-color", left: "border-right-color" }[dir];
  return `<div class="abs" style="left:${x}px;top:${y}px;width:0;height:0;
    border:11px solid transparent;${b}:#fff;z-index:66"></div>`;
}

function nodePopover(opt = {}) {
  return `<div class="float" style="width:${opt.w || 340}px;border-radius:16px;overflow:hidden;
    background:var(--grouped)"><div class="insp-pad">
    <div style="display:flex;align-items:center;gap:8px;margin:2px 0 10px">
      <span class="pill-label">2</span><b style="font-size:17px">Node 2 · φθ</b>
      <span class="spacer"></span><span class="btn">Frame</span></div>
    ${stepCard(opt)}</div></div>`;
}

function stepsPopover() {
  return `<div class="float" style="width:330px;border-radius:16px;overflow:hidden;background:var(--grouped)">
    <div class="insp-pad"><div class="seg wide" style="margin:2px 0 12px">
      <span class="on">Links</span><span>Network</span><span>New</span></div>
    <div class="grp">
      <div class="cell"><b>rotate 1, rotate2</b><span class="sub">3 steps</span><span class="chev">›</span></div>
      <div class="cell sel">Step 1<span class="sub">2 links · ×50</span><span class="chev">›</span></div>
      <div class="cell">Step 2<span class="chev">›</span></div>
      <div class="cell">Step 3<span class="chev">›</span></div>
      <div class="cell" style="color:var(--blue)">＋ Add step</div></div></div></div>`;
}
