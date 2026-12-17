const CHIP = "display:inline-flex;align-items:center;height:32px;padding:0 12px;border-radius:999px;" +
  "border:1px solid var(--sep);font-size:13px;white-space:nowrap;flex-shrink:0;";

function chip(text, on, extra = "") {
  const bg = on ? "background:rgba(0,122,255,0.14);color:var(--blue);font-weight:600;" : "background:#fff;";
  return `<span style="${CHIP}${bg}${extra}">${text}</span>`;
}

function timeline() {
  const tops = STEPS.map(([n, name]) => chip(name ? `${n} · ${name}` : `${n}`, n === 1,
    "max-width:190px;overflow:hidden;text-overflow:ellipsis")).join("");
  const inner = [1, 2, 3].map(i => chip(`step ${i}`, i === 1)).join("");
  const row = "display:flex;gap:6px;align-items:center;overflow:hidden";
  return `<div style="padding:10px 16px;display:flex;flex-direction:column;gap:8px">
    <div style="${row}"><span class="icon">⌕</span>${tops}</div>
    <div style="${row}"><span class="sub" style="font-size:13px;white-space:nowrap;width:44px;text-align:center">1 ›</span>${inner}
      ${chip("＋ step", false, "color:var(--blue)")}<span class="spacer"></span>
      <span class="sub" style="font-size:13px">×50</span><span class="btn">▶ play</span></div></div>`;
}

function wideStep() {
  return `<div class="insp-pad" style="padding-top:12px">
    <div style="display:flex;align-items:center;gap:12px;margin-bottom:10px">
      <b style="font-size:17px;white-space:nowrap">${OPEN}</b><span class="spacer"></span>
      <div style="width:300px">${tabsSeg().replace("margin-bottom:14px", "margin:0")}</div>
      <span class="btn">Frame</span></div>
    <div class="botstep">${openStep({ bare: true })}</div></div>`;
}

const TL = 102, WS = 292;
const toolbarRow = `<div class="toolbar"><span class="tb-title">φ, θ</span><span class="spacer"></span>
  <span class="icon">⌂</span><span class="icon">◎</span><span class="icon">⤢</span><span class="icon on">▤</span></div>`;

function place(p) {
  const t = p.top || [], b = p.bottom || [], H = { tl: TL, ws: WS };
  const topH = t.length ? 26 + 50 + t.reduce((s, k) => s + H[k], 0) : 0;
  const botH = b.reduce((s, k) => s + H[k], 0);
  const lw = p.left ? 300 : 0, rw = p.right ? 380 : 0;
  const body = { tl: timeline, ws: wideStep };
  const stack = ks => ks.map((k, i) => `<div style="${i ? "border-top:1px solid var(--sep)" : ""}">${body[k]()}</div>`).join("");
  const w = 1180 - lw - rw, h = 820 - topH - botH;
  const canvasBar = t.length ? "" : `<div class="abs mat" style="left:0;right:0;top:26px">${toolbarRow}</div>`;
  return `${status()}
    ${t.length ? `<div class="abs insp bottom" style="left:0;right:0;top:0;height:${topH}px;border-top:0;border-bottom:1px solid var(--sep)">
      <div style="height:26px"></div>${toolbarRow}<div style="border-top:1px solid var(--sep)">${stack(t)}</div></div>` : ""}
    ${p.left ? `<div class="abs sidebar" style="left:0;top:${topH}px;bottom:${botH}px;width:300px;overflow:hidden">${sidebar()}</div>` : ""}
    ${p.right ? `<div class="abs insp" style="right:0;top:${topH}px;bottom:${botH}px;width:380px">${inspectorStep({})}</div>` : ""}
    <div class="abs" style="left:${lw}px;right:${rw}px;top:${topH}px;bottom:${botH}px;overflow:hidden">
      ${canvasSVG({ sel: true, viewBox: `${590 - w / 2} ${Math.max(0, 330 - h / 2)} ${w} ${h}` })}${canvasBar}</div>
    ${b.length ? `<div class="abs insp bottom" style="left:0;right:0;bottom:0;height:${botH}px">${stack(b)}</div>` : ""}
    ${p.extra || ""}`;
}

const cornerCard = `<div class="abs mat float" style="right:20px;bottom:20px;width:400px;height:330px;overflow:hidden;
  background:rgba(242,242,247,0.95)"><div class="insp-pad">${panelHead("Open step", 6)}${openStep({})}</div>
  ${scrollHint("links below — scroll ↓")}</div>`;

FRAMES.pSides = () => place({ left: true, right: true });
FRAMES.pTopBottom = () => place({ top: ["tl"], bottom: ["ws"] });
FRAMES.pBottom = () => place({ bottom: ["tl", "ws"] });
FRAMES.pTop = () => place({ top: ["tl", "ws"] });
FRAMES.pBottomRight = () => place({ bottom: ["tl"], right: true });
FRAMES.pCorner = () => place({ top: ["tl"], extra: cornerCard });
