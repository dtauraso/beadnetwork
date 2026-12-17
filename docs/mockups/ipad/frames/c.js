const sheetBar = `
  <div class="abs mat float toolbar" style="left:24px;top:40px;border-radius:16px">
    <span class="icon">⌂</span><span class="seg"><span>ring</span><span>waves</span>
    <span class="on">φ, θ</span><span>alpha</span></span><span class="icon">◎</span><span class="icon">⤢</span></div>`;

function sheet(style, body) {
  return `<div class="abs mat float" style="${style};border-radius:18px 18px 0 0;
    background:rgba(242,242,247,0.95);overflow:hidden"><div class="grabber"></div>${body}</div>`;
}

const smallSheet = `<div class="insp-pad"><div class="grp" style="margin:0">
  <div class="cell"><span class="pill-label">2</span><b>Node 2</b>
    <span class="sub">step 1 · 2 links · ×50</span><span class="chev">⌃</span></div></div></div>`;

const scrollHint = `
  <div class="abs" style="right:3px;top:44px;width:3px;height:150px;border-radius:2px;background:rgba(60,60,67,0.35)"></div>
  <div class="abs" style="left:0;right:0;bottom:0;height:64px;display:flex;align-items:flex-end;justify-content:center;
    padding-bottom:10px;font-size:13px;font-weight:600;color:var(--label2);
    background:linear-gradient(rgba(242,242,247,0),rgba(242,242,247,1) 60%)">Step 2 · Step 3 · Add step — scroll ↓</div>`;

FRAMES.cLand =() => `${status()}${canvasSVG({ sel: true, viewBox: "-100 -40 1180 820" })}${sheetBar}
    ${sheet("right:24px;bottom:0;width:420px;height:440px", inspectorLinks({ top: 0 }) + scrollHint)}
    <div class="abs mat float" style="right:460px;bottom:30px;display:flex;flex-direction:column;gap:6px;
      font-size:12px;color:var(--label2);text-align:right;padding:10px 12px;border-radius:10px">
      <span>small · 96 pt — node line only</span><b style="color:var(--blue)">medium · 440 pt ◀</b>
      <span>large · full height</span></div>`;

FRAMES.cTouch = () => `${status()}${canvasSVG({ sel: true, ghostEdge: [820, 140], viewBox: "-100 -40 1180 820" })}
    ${sheetBar}${sheet("right:24px;bottom:0;width:420px;height:96px", smallSheet)}
    <div class="abs" style="left:380px;top:500px">${nodeMenu()}</div>
    ${finger(640, 330, 1, "Tap → sheet shows Node 2 at small")}
    ${finger(560, 440, 2, "Hold → menu", "left")}
    ${finger(895, 172, 3, "Drag from port", "left")}
    ${finger(944, 718, 4, "Drag grabber up → medium", "left")}`;