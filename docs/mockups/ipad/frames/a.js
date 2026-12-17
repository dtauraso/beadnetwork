const tbSplit = `
  <div class="toolbar">
    <span class="icon">◧</span><span class="tb-title">φ, θ</span><span class="spacer"></span>
    <span class="icon">⌂</span><span class="icon">◎</span><span class="icon">⤢</span>
    <span class="icon on">▤</span></div>`;

function splitShell(canvasOpt, inspOpt, extra = "") {
  return `${status()}
    <div class="abs sidebar" style="left:0;top:0;bottom:0;width:300px;overflow:hidden">${sidebar()}</div>
    <div class="abs" style="left:300px;right:380px;top:0;bottom:0;overflow:hidden">
      ${canvasSVG({ sel: true, viewBox: "60 0 1060 820", ...canvasOpt })}
      <div class="abs mat" style="left:0;right:0;top:26px">${tbSplit}</div></div>
    <div class="abs insp" style="right:0;top:0;bottom:0;width:380px">${inspectorStep(inspOpt)}</div>
    ${extra}`;
}

FRAMES.aLand = () => splitShell({}, {});

FRAMES.aTouch = () => splitShell({ ghostEdge: [800, 120] }, { node: true, swipe: true }, `
    <div class="abs" style="left:320px;top:450px">${nodeMenu()}</div>
    ${finger(531, 300, 1, "Tap → node 2's links lit")}
    ${finger(465, 400, 2, "Hold → menu", "left")}
    ${finger(763, 116, 3, "Drag from port", "left")}
    ${finger(930, 425, 4, "Swipe row", "left")}
    ${finger(150, 376, 5, "Tap a step → it opens")}`);
