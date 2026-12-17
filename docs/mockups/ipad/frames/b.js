function floatBars() {
  const seg = `<span class="seg"><span>ring</span><span>waves</span><span class="on">φ, θ</span><span>alpha</span></span>`;
  return `<div class="abs mat float toolbar" style="left:24px;top:40px;border-radius:16px">
      <span class="icon">⌂</span><span class="icon">◧</span></div>
    <div class="abs mat float" style="left:50%;transform:translateX(-50%);top:40px;padding:8px;border-radius:16px;
      display:flex;gap:8px;align-items:center">
      ${seg}
      <span class="icon">◎</span><span class="icon">⤢</span><span class="icon on">▤</span></div>`;
}

function floatCard(opt, style) {
  return `<div class="abs mat float" style="${style};overflow:hidden;background:rgba(242,242,247,0.92)">
    ${inspectorLinks({ top: 6, ...opt })}</div>`;
}

FRAMES.bLand = () => `${status()}${canvasSVG({ sel: true })}${floatBars()}
    <div class="abs" style="left:460px;top:106px;width:250px;z-index:30">
      <div style="width:0;height:0;border:10px solid transparent;border-bottom-color:#fff;margin-left:205px"></div>
      <div class="float" style="border-radius:14px;overflow:hidden">${overlaysPopover()}</div></div>
    ${floatCard({}, "right:20px;top:110px;bottom:20px;width:360px")}`;

FRAMES.bTouch = () => `${status()}${canvasSVG({ sel: true, ghostEdge: [700, 120] })}${floatBars()}
    ${floatCard({ title: "Node 2", swipe: true }, "right:20px;top:110px;bottom:20px;width:360px")}
    <div class="abs" style="left:300px;top:450px">${nodeMenu()}</div>
    ${finger(547, 300, 1, "Tap → card opens on Node 2")}
    ${finger(470, 400, 2, "Hold → menu", "left")}
    ${finger(683, 117, 3, "Drag from port", "left")}
    ${finger(980, 462, 4, "Swipe row", "left")}
    ${finger(140, 220, 5, "Tap empty → card closes")}`;