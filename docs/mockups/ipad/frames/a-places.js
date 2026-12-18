const toolbarRow = `<div class="toolbar"><span class="icon on">◧</span><span class="tb-title">φ, θ ⌄</span>
  <span class="spacer"></span><span class="icon">⌂</span><span class="icon">◎</span><span class="icon">⤢</span>
  <span class="icon on">▤</span></div>`;

function card(pos, w, h, body) {
  return `<div class="abs mat float" style="${pos};width:${w}px;height:${h}px;overflow:hidden;
    background:rgba(242,242,247,0.96)">${body}</div>`;
}

const treeBody = `<div class="insp-pad"><b style="font-size:20px;display:block;margin:4px 0 8px">Steps</b>
  ${stepTree()}</div>${scrollHint("more steps — scroll ↓")}`;

FRAMES.pCorner = () => `${status()}
  <div class="abs" style="left:0;right:0;top:0;bottom:0;overflow:hidden">
    ${canvasSVG({ sel: true, viewBox: "0 -38 1180 820" })}
    <div class="abs mat" style="left:0;right:0;top:26px">${toolbarRow}</div></div>
  ${card("left:16px;top:92px", 340, 470, treeBody)}
  ${card("right:16px;bottom:16px", 400, 520, inspectorStep({ top: 6 }))}`;
