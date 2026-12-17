function popBar(stepsOn) {
  return `<div class="abs mat float" style="left:50%;top:40px;transform:translateX(-50%);padding:8px;
    border-radius:16px;display:flex;gap:8px;align-items:center;z-index:20">
    <span class="icon">⌂</span>
    <span class="seg"><span>ring</span><span>waves</span><span class="on">φ, θ</span><span>alpha</span></span>
    <span class="icon">◎</span><span class="icon">⤢</span>
    <span class="btn ${stepsOn ? "fill" : ""}">Steps</span></div>`;
}

FRAMES.dLand = () => `${status()}${canvasSVG({ sel: true })}${popBar()}
    ${arrowTip(638, 290, "left")}
    <div class="abs" style="left:660px;top:120px;z-index:65">${nodePopover({ w: 360 })}</div>`;

FRAMES.dTouch = () => `${status()}${canvasSVG({ sel: true, ghostEdge: [300, 140] })}${popBar(true)}
    ${arrowTip(836, 96, "up")}
    <div class="abs" style="left:690px;top:118px;z-index:65">${stepsPopover()}</div>
    <div class="abs" style="left:250px;top:450px">${nodeMenu()}</div>
    ${finger(547, 300, 1, "Tap → node popover", "left")}
    ${finger(470, 400, 2, "Hold → menu", "left")}
    ${finger(293, 137, 3, "Drag from port")}
    ${finger(847, 70, 4, "Steps → step list", "left")}
    ${finger(1000, 700, 5, "Two fingers → pan, pinch", "left")}`;

FRAMES.dPort = () => `${status()}${canvasSVG({ sel: true, viewBox: "160 0 800 1180" })}${popBar()}
    ${arrowTip(385, 438, "up")}
    <div class="abs" style="left:200px;top:460px;z-index:65">${nodePopover({ w: 380 })}</div>`;
