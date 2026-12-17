const COL = {
  tree: { w: 300, icon: "◧", cls: "sidebar", html: () => sidebar() },
  step: { w: 380, icon: "▤", cls: "insp", html: () => inspectorStep({}) },
  both: {
    w: 380, icon: "◧", cls: "sidebar", html: () => `<div style="height:34px"></div>
      <div class="sb-h" style="font-size:22px;padding-top:10px">Steps</div>
      <div class="insp-pad" style="padding-top:0;height:330px;overflow:hidden">${stepTree()}</div>
      <div class="insp-pad" style="border-top:1px solid var(--sep)">
        <b style="font-size:17px;display:block;margin:4px 0 10px">Open step</b>${openStep({})}</div>`,
  },
};

function sideCol(key, side, x) {
  const c = COL[key];
  return `<div class="abs ${c.cls} ${side}" style="${side}:${x}px;top:0;bottom:0;width:${c.w}px;overflow:hidden">${c.html()}</div>`;
}

function bottomStep(left) {
  return `<div class="abs insp bottom" style="left:${left}px;right:0;bottom:0;height:300px">
    <div class="insp-pad" style="padding-top:12px">
      <div style="display:flex;align-items:center;gap:12px;margin-bottom:10px">
        <b style="font-size:17px;white-space:nowrap">${OPEN}</b><span class="spacer"></span>
        <div style="width:300px">${tabsSeg().replace("margin-bottom:14px", "margin:0")}</div>
        <span class="btn">Frame</span></div>
      <div class="botstep">${openStep({ bare: true })}</div></div></div>`;
}

function sidesShell(lay) {
  const L = lay.left || [], R = lay.right || [], bot = lay.bottom ? 300 : 0;
  let x = 0;
  const left = L.map(k => { const h = sideCol(k, "left", x); x += COL[k].w; return h; }).join("");
  const lw = x;
  x = 0;
  const right = R.map(k => { const h = sideCol(k, "right", x); x += COL[k].w; return h; }).join("");
  const rw = x, w = 1180 - lw - rw, h = 820 - bot;
  const icons = ks => ks.map(k => `<span class="icon on">${COL[k].icon}</span>`).join("");
  const stepIcon = lay.bottom ? `<span class="icon on">▤</span>` : "";
  return `${status()}${left}${right}
    <div class="abs" style="left:${lw}px;right:${rw}px;top:0;bottom:${bot}px;overflow:hidden">
      ${canvasSVG({ sel: true, viewBox: `${590 - w / 2} ${Math.min(0, 330 - h / 2)} ${w} ${h}` })}
      <div class="abs mat" style="left:0;right:0;top:26px"><div class="toolbar">${icons(L)}
        <span class="tb-title">φ, θ</span><span class="spacer"></span>
        <span class="icon">⌂</span><span class="icon">◎</span><span class="icon">⤢</span>${stepIcon}${icons(R)}</div></div></div>
    ${lay.bottom ? bottomStep(lw) : ""}`;
}

FRAMES.sStd = () => sidesShell({ left: ["tree"], right: ["step"] });
FRAMES.sSwap = () => sidesShell({ left: ["step"], right: ["tree"] });
FRAMES.sLeft = () => sidesShell({ left: ["tree", "step"] });
FRAMES.sRight = () => sidesShell({ right: ["step", "tree"] });
FRAMES.sStack = () => sidesShell({ left: ["both"] });
FRAMES.sBottom = () => sidesShell({ left: ["tree"], bottom: true });
