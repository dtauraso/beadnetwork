function toolbarRow(pole) {
  const on = (lit) => `icon${lit ? " on" : ""}`;
  return `<div class="toolbar" style="position:relative"><span class="icon on">◧</span>
  <span class="seg" style="position:absolute;left:50%;transform:translateX(-50%)">${["ring", "waves", "φ, θ", "alpha"].map(t =>
    `<span class="${t === "φ, θ" ? "on" : ""}">${t}</span>`).join("")}</span>
  <span class="spacer"></span><span class="icon">⌂</span><span class="icon">◎</span><span class="icon">⤢</span>
  <span class="${on(pole)}">ⓘ</span><span class="${on(!pole)}">▤</span></div>`;
}

function card(pos, w, h, body) {
  return `<div class="abs mat float" style="${pos};width:${w}px;height:${h}px;overflow:hidden;
    background:rgba(242,242,247,0.96)">${body}</div>`;
}

const treeBody = `<div class="insp-pad"><b style="font-size:20px;display:block;margin:4px 0 8px">Steps</b>
  ${stepTree()}</div>${scrollHint("more steps — scroll ↓")}`;

function diagram(pole) {
  return `${status()}
  <div class="abs" style="left:0;right:0;top:0;bottom:0;overflow:hidden">
    ${canvasSVG({ sel: true, viewBox: "0 -38 1180 820" })}
    <div class="abs mat" style="left:0;right:0;top:26px">${toolbarRow(pole)}</div></div>
  ${card("left:16px;top:92px", 340, 470, treeBody)}`;
}

FRAMES.pCorner = () => `${diagram(false)}
  ${card("right:16px;bottom:16px", 400, 520, inspectorStep({ top: 6 }))}`;

const sphere = `<svg width="280" height="280" viewBox="-150 -150 300 300">
  <circle r="140" fill="#1d2029" stroke="#d58a3c" stroke-width="1.5"/>
  ${[20, 45, 70, 95, 120].map(rx => `<ellipse rx="${rx}" ry="140" fill="none" stroke="#d58a3c" stroke-opacity="0.7"/>`).join("")}
  <line x1="0" y1="-140" x2="0" y2="140" stroke="#d58a3c" stroke-opacity="0.7"/>
  <circle cx="6" cy="-136" r="7" fill="#fff"/></svg>`;

const meter = (f, c) => `<div style="height:6px;border-radius:3px;background:#2c2f38;margin-top:10px">
  <div style="width:${f}%;height:6px;border-radius:3px;background:${c}"></div></div>`;

function poleBox(h, right, body) {
  return `<div style="border:1px solid #2c2f38;border-radius:10px;padding:12px 14px;margin-top:10px">
    <div style="display:flex;font:11px ui-monospace,monospace;color:#9aa0aa;letter-spacing:.06em">
      <span>${h}</span><span class="spacer"></span><span>${right}</span></div>${body}</div>`;
}

const poleBody = `<div style="padding:16px 18px;color:#e8e8ea;font-size:13px">
  <div style="display:flex;align-items:center;font:11px ui-monospace,monospace;color:#9aa0aa;letter-spacing:.06em">
    <span>LAYOUT GEOMETRY · POLE SINGULARITY</span></div>
  <b style="display:block;font-size:19px;margin:8px 0 10px">One coordinate dies at the pole. The other never does.</b>
  <div style="display:flex;gap:8px">
    <span style="border:1px solid #d58a3c;border-radius:8px;padding:6px 10px">● φ about fixed +y</span>
    <span style="border:1px solid #2c2f38;border-radius:8px;padding:6px 10px;color:#9aa0aa">● great-circle bearing</span></div>
  <div style="text-align:center;margin-top:6px">${sphere}</div>
  ${poleBox("NUDGE CROSSES", "CELL",
    `<div style="font-size:30px;color:#d58a3c">1 <span style="font-size:15px;color:#e8e8ea">cells</span></div>${meter(8, "#d58a3c")}`)}
  ${poleBox("ONE Φ-CELL, IN WORLD UNITS", "R·SINΘ·SP",
    `${meter(8, "#d58a3c")}<div style="margin-top:8px;font-family:ui-monospace,monospace">θ 5.0°&nbsp;&nbsp;Δφ 3.3°</div>`)}
  ${poleBox("FIXED WORLD NUDGE Δ", "0.05", meter(25, "#5ec4b0"))}
  <div style="color:#9aa0aa;margin-top:10px">Root cause and status below; the card scrolls.</div></div>`;

FRAMES.pPole = () => `${diagram(true)}
  <div class="abs float" style="right:16px;top:92px;bottom:16px;width:440px;overflow:hidden;
    background:#16181d">${poleBody}</div>`;
