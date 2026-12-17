function popBar(stepsOn) {
  return `<div class="abs mat float" style="left:50%;top:40px;transform:translateX(-50%);padding:8px;
    border-radius:16px;display:flex;gap:8px;align-items:center;z-index:20">
    <span class="icon">⌂</span>
    <span class="seg"><span>ring</span><span>waves</span><span class="on">φ, θ</span><span>alpha</span></span>
    <span class="icon">◎</span><span class="icon">⤢</span>
    <span class="btn ${stepsOn ? "fill" : ""}" style="white-space:nowrap">${OPEN} ⌄</span></div>`;
}

FRAMES.dLand = () => `${status()}${canvasSVG({ sel: true, viewBox: "200 0 1180 820" })}${popBar(true)}
    ${arrowTip(880, 96, "up")}
    <div class="abs" style="left:700px;top:118px;z-index:65">${stepsPopover({ w: 400, h: 670 })}</div>`;

FRAMES.dTouch = () => `${status()}${canvasSVG({ sel: true, ghostEdge: [300, 140] })}${popBar()}
    ${arrowTip(638, 290, "left")}
    <div class="abs" style="left:660px;top:220px;z-index:65">${nodePopover({ w: 360 })}</div>
    <div class="abs" style="left:250px;top:450px">${nodeMenu()}</div>
    ${finger(547, 300, 1, "Tap → node 2's links in the open step", "left")}
    ${finger(470, 400, 2, "Hold → menu", "left")}
    ${finger(293, 137, 3, "Drag from port")}
    ${finger(900, 112, 4, "Open step ⌄ → step tree", "left")}
    ${finger(1000, 700, 5, "Two fingers → move diagram", "left")}`;
