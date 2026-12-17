function status(dark) {
  const c = dark ? "color:#fff" : "";
  return `<div class="status" style="${c}"><span>11:22&nbsp;&nbsp;Thu Dec 17</span>
    <span>◉ ≋ 100%</span></div>`;
}


function sidebar(active = "φ, θ") {
  return `<div style="height:34px"></div>
    <div class="sb-row" style="margin-top:6px"><span class="g">φ</span><b>${active}</b>
      <span class="n">scene ⌄</span></div>
    <div class="sb-h" style="font-size:22px;padding-top:10px">Steps</div>
    <div class="insp-pad" style="padding-top:0">${stepTree()}</div>`;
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

function tabsSeg(tab = "Links") {
  return `<div class="seg wide" style="margin-bottom:14px">${["Links", "Network", "New"].map(t =>
    `<span class="${t === tab ? "on" : ""}">${t}</span>`).join("")}</div>`;
}

function panelHead(title, top) {
  return `<div style="display:flex;align-items:center;gap:8px;margin:${top ?? 34}px 0 12px">
      <b style="font-size:20px">${title}</b><span class="spacer"></span><span class="btn">Frame</span></div>`;
}

function inspectorStep(opt = {}) {
  return `<div class="insp-pad">${panelHead("Open step", opt.top)}${tabsSeg()}${openStep(opt)}</div>`;
}

function stepsPanel(opt = {}) {
  return `<div class="insp-pad">${panelHead(opt.title || "Steps", opt.top)}${tabsSeg()}${stepTree(opt)}</div>`;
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
      <span class="pill-label">2</span><b style="font-size:17px">Node 2 in ${OPEN.split(" · ")[0]}</b></div>
    ${stepLinks({ node: true })}</div></div>`;
}

function stepsPopover(opt = {}) {
  return `<div class="float" style="width:${opt.w || 380}px;height:${opt.h || 640}px;position:relative;
    border-radius:16px;overflow:hidden;background:var(--grouped)">
    <div class="insp-pad">${tabsSeg()}${stepTree({ inline: true })}</div>
    ${scrollHint("steps 5 – 11 below — scroll ↓")}</div>`;
}
