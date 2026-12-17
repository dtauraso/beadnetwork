function tbSplit(side, insp) {
  const crumb = insp ? "" :
    `<span class="sub" style="font-size:13px;white-space:nowrap">${OPEN} · ×50</span>
     <span class="btn" style="height:30px;margin-left:8px">▶</span>`;
  return `<div class="toolbar">
    <span class="icon ${side ? "on" : ""}">◧</span><span class="tb-title">φ, θ</span>${crumb}
    <span class="spacer"></span>
    <span class="icon">⌂</span><span class="icon">◎</span><span class="icon">⤢</span>
    <span class="icon ${insp ? "on" : ""}">▤</span></div>`;
}

function splitShell(canvasOpt, inspOpt, extra = "", cols = { side: true, insp: true }) {
  const sw = cols.side ? 300 : 0, iw = cols.insp ? 380 : 0, w = 1180 - sw - iw;
  const viewBox = `${590 - w / 2} 0 ${w} 820`;
  return `${status()}
    ${cols.side ? `<div class="abs sidebar" style="left:0;top:0;bottom:0;width:300px;overflow:hidden">${sidebar()}</div>` : ""}
    <div class="abs" style="left:${sw}px;right:${iw}px;top:0;bottom:0;overflow:hidden">
      ${canvasSVG({ sel: true, viewBox, ...canvasOpt })}
      <div class="abs mat" style="left:0;right:0;top:26px">${tbSplit(cols.side, cols.insp)}</div></div>
    ${cols.insp ? `<div class="abs insp" style="right:0;top:0;bottom:0;width:380px">${inspectorStep(inspOpt)}</div>` : ""}
    ${extra}`;
}

FRAMES.aLand = () => splitShell({}, {});
FRAMES.aNoSide = () => splitShell({}, {}, "", { side: false, insp: true });
FRAMES.aNoInsp = () => splitShell({}, {}, "", { side: true, insp: false });
FRAMES.aNone = () => splitShell({}, {}, "", { side: false, insp: false });

FRAMES.aTouch = () => splitShell({ ghostEdge: [800, 120] }, { node: true, swipe: true }, `
    <div class="abs" style="left:320px;top:450px">${nodeMenu()}</div>
    ${finger(531, 300, 1, "Tap → node 2's links lit")}
    ${finger(465, 400, 2, "Hold → menu", "left")}
    ${finger(763, 116, 3, "Drag from port", "left")}
    ${finger(930, 425, 4, "Swipe row", "left")}
    ${finger(150, 376, 5, "Tap a step → it opens")}`);
