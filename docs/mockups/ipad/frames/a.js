const tbSplit = `
  <div class="toolbar">
    <span class="icon">◧</span><span class="tb-title">φ, θ</span><span class="spacer"></span>
    <span class="icon">⌂</span><span class="icon">◎</span><span class="icon">⤢</span>
    <span class="icon on">▤</span></div>`;

function splitShell(canvasOpt, inspOpt, extra = "") {
  return `${status()}
    <div class="abs sidebar" style="left:0;top:0;bottom:0;width:280px">${sidebar()}</div>
    <div class="abs" style="left:280px;right:380px;top:0;bottom:0;overflow:hidden">
      ${canvasSVG({ sel: true, viewBox: "60 0 1060 820", ...canvasOpt })}
      <div class="abs mat" style="left:0;right:0;top:26px">${tbSplit}</div></div>
    <div class="abs insp" style="right:0;top:0;bottom:0;width:380px">${inspectorLinks(inspOpt)}</div>
    ${extra}`;
}

FRAMES.aLand = () => splitShell({}, {});

FRAMES.aTouch = () => splitShell({ ghostEdge: [800, 120] }, { title: "Node 2", swipe: true }, `
    <div class="abs" style="left:300px;top:450px">${nodeMenu()}</div>
    ${finger(511, 300, 1, "Tap → inspector shows Node 2")}
    ${finger(445, 400, 2, "Hold → menu", "left")}
    ${finger(743, 116, 3, "Drag from port", "left")}
    ${finger(1000, 462, 4, "Swipe row", "left")}`);

FRAMES.aPort = () => `${status()}
    <div class="abs" style="left:0;right:0;top:0;height:620px;overflow:hidden">
      ${canvasSVG({ sel: true, viewBox: "200 60 760 600" })}
      <div class="abs mat" style="left:0;right:0;top:26px">${tbSplit}</div></div>
    <div class="abs" style="left:0;right:0;bottom:0;height:560px;background:var(--grouped);
      border-radius:18px 18px 0 0;box-shadow:0 -6px 24px rgba(0,0,0,0.1);overflow:hidden">
      <div class="grabber"></div>${inspectorLinks({ top: 0 })}</div>`;

FRAMES.aPortSide = () => `${FRAMES.aPort()}
    <div class="abs" style="inset:0;background:rgba(0,0,0,0.18);z-index:40"></div>
    <div class="abs sidebar float" style="left:0;top:0;bottom:0;width:300px;z-index:45;
      border-radius:0 18px 18px 0">${sidebar()}</div>`;
