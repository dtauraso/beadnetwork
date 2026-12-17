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
