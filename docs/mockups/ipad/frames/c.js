const sheetBar = `
  <div class="abs mat float toolbar" style="left:24px;top:40px;border-radius:16px">
    <span class="icon">⌂</span><span class="seg"><span>ring</span><span>waves</span>
    <span class="on">φ, θ</span><span>alpha</span></span><span class="icon">◎</span><span class="icon">⤢</span></div>`;

function sheet(style, body) {
  return `<div class="abs mat float" style="${style};border-radius:18px 18px 0 0;
    background:rgba(242,242,247,0.95);overflow:hidden"><div class="grabber"></div>${body}</div>`;
}

const smallSheet = `<div class="insp-pad"><div class="grp" style="margin:0">
  <div class="cell"><span class="sub" style="color:var(--label)">${OPEN}</span>
    <span class="spacer"></span><span class="sub">×50</span><span class="btn">▶</span></div></div></div>`;

const backHead = (left, title) => `<div style="display:flex;align-items:center;gap:8px;margin:0 0 12px">
    <span style="color:var(--blue)">${left}</span><b style="font-size:17px">${title}</b>
    <span class="spacer"></span><span class="btn">Frame</span></div>`;

const cMedium = "right:24px;bottom:0;width:420px;height:440px";
const cView = "-100 -40 1180 820";

FRAMES.cLand = () => `${status()}${canvasSVG({ sel: true, viewBox: cView })}${sheetBar}
    ${sheet(cMedium, `<div class="insp-pad">${backHead("‹ Steps", "Open step")}${openStep()}</div>`
      + scrollHint("links below — scroll ↓"))}
    <div class="abs mat float" style="right:460px;bottom:30px;display:flex;flex-direction:column;gap:6px;
      font-size:12px;color:var(--label2);text-align:right;padding:10px 12px;border-radius:10px">
      <span>small · 96 pt — open step's line</span><b style="color:var(--blue)">medium · 440 pt ◀</b>
      <span>large · full height</span></div>`;

FRAMES.cTree = () => `${status()}${canvasSVG({ sel: true, viewBox: cView })}${sheetBar}
    ${sheet(cMedium, `<div class="insp-pad">${backHead("", "Steps")}${tabsSeg()}${stepTree()}</div>`
      + scrollHint("steps 3 – 11 below — scroll ↓"))}`;

FRAMES.cTouch = () => `${status()}${canvasSVG({ sel: true, ghostEdge: [820, 140], viewBox: cView })}
    ${sheetBar}${sheet("right:24px;bottom:0;width:420px;height:96px", smallSheet)}
    <div class="abs" style="left:380px;top:500px">${nodeMenu()}</div>
    ${finger(640, 330, 1, "Tap → node 2 selected")}
    ${finger(560, 440, 2, "Hold → menu", "left")}
    ${finger(895, 172, 3, "Drag from port", "left")}
    ${finger(944, 718, 4, "Drag grabber up → medium", "left")}`;
