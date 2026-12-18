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

const amber = "#d47a2c";

const sphere = `<svg width="250" height="250" viewBox="-150 -150 300 300">
  <defs><radialGradient id="ball" cx="35%" cy="30%"><stop offset="0" stop-color="#fff"/>
    <stop offset="1" stop-color="#dcdce2"/></radialGradient></defs>
  <circle r="140" fill="url(#ball)" stroke="rgba(60,60,67,0.25)"/>
  ${[20, 45, 70, 95, 120].map(rx => `<ellipse rx="${rx}" ry="140" fill="none" stroke="#e0a46a"/>`).join("")}
  <line x1="0" y1="-140" x2="0" y2="140" stroke="${amber}" stroke-width="2.4"/>
  <circle cx="6" cy="-136" r="7" fill="#1c1c1e" stroke="#fff" stroke-width="2"/></svg>`;

const meter = (f, c) => `<div style="height:8px;border-radius:4px;background:rgba(118,118,128,0.16);margin-top:10px">
  <div style="width:${f}%;height:8px;border-radius:4px;background:${c}"></div></div>`;

function poleGroup(h, right, body) {
  return `<div class="grp-h" style="display:flex">${h}<span class="spacer"></span>${right}</div>
    <div class="grp" style="padding:12px 14px">${body}</div>`;
}

const switchOn = `<span style="width:51px;height:31px;border-radius:16px;background:var(--blue);position:relative;flex:none">
  <span style="position:absolute;right:2px;top:2px;width:27px;height:27px;border-radius:50%;background:#fff;
    box-shadow:0 1px 3px rgba(0,0,0,0.2)"></span></span>`;

const poleBody = `<div class="insp-pad" style="padding-top:6px">
  <div style="display:flex;align-items:center;margin:4px 0 2px"><b style="font-size:20px">Pole explainer</b>
    <span class="spacer"></span><span class="btn">Done</span></div>
  <div style="color:var(--label2);font-size:15px;margin-bottom:12px">One coordinate dies at the pole. The other never does.</div>
  <div class="seg wide" style="margin-bottom:14px"><span class="on">φ about fixed +y</span><span>great-circle bearing</span></div>
  <div class="grp" style="text-align:center;padding:8px 0 4px">${sphere}
    <div style="font-size:13px;color:var(--label2);padding-bottom:6px">drag the node · orbit the empty space</div></div>
  ${poleGroup("Nudge crosses", "cell",
    `<div style="font-size:34px;font-weight:700;color:${amber}">1 <span style="font-size:16px;font-weight:400;color:var(--label2)">cells</span></div>${meter(8, amber)}`)}
  ${poleGroup("One φ-cell, in world units", "r·sinθ·sp",
    `${meter(8, amber)}<div class="mono" style="margin-top:8px;font-size:15px">θ <b>5.0°</b>&nbsp;&nbsp;Δφ <b>3.3°</b></div>`)}
  <div class="grp-h" style="display:flex">Fixed world nudge δ<span class="spacer"></span>0.05</div>
  <div class="grp"><div class="cell">${meter(25, "var(--blue)").replace("margin-top:10px", "flex:1")}</div>
    <div class="cell"><span>show input jitter</span><span class="spacer"></span>${switchOn}</div></div>
  <div style="color:var(--label2);font-size:13px;margin-top:4px">Status and root cause below; the card scrolls.</div>
</div>`;

FRAMES.pPole = () => `${diagram(true)}
  ${card("right:16px;top:92px;bottom:16px", 440, "auto", poleBody).replace("height:autopx;", "")}`;
