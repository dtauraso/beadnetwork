function treeRows() {
  const inner = [1, 2, 3].map(i => treeRow(`step ${i}`, 0, 1, false, { shown: i === 1, here: i === 1 }));
  return STEPS.flatMap(([n, name, k]) =>
    [treeRow(stepLabel(n, name), k, 0, n === 1, { here: n === 1 }), ...(n === 1 ? inner : [])]);
}

function treeHead() {
  return `<div style="display:flex;gap:14px;align-items:center">
    <div class="cell search" style="flex:0 0 280px">⌕&nbsp; find a step…</div>
    <div class="crumb" style="flex:1;margin:0"><span>showing ${OPEN}</span><span class="spacer"></span>
      <span class="btn">▶ play</span></div></div>`;
}

function treeCols(n) {
  const rows = treeRows(), size = Math.ceil(rows.length / n);
  const cols = Array.from({ length: n }, (_, i) => rows.slice(i * size, (i + 1) * size));
  return `<div class="insp-pad">${treeHead()}
    <div style="display:grid;grid-template-columns:repeat(${n},minmax(0,1fr));gap:10px;margin-top:10px;align-items:start">
    ${cols.map(c => `<div class="grp" style="margin:0">${c.join("")}</div>`).join("")}</div></div>`;
}

function stepWide() {
  return `<div class="insp-pad">
    <div style="display:flex;align-items:center;gap:12px;margin-bottom:10px">
      <b style="font-size:17px;white-space:nowrap">${OPEN}</b>
      <span style="font-size:13px;color:var(--label2);white-space:nowrap">press all 2 links</span>
      <span class="spacer"></span><div style="width:280px">${tabsSeg().replace("margin-bottom:14px", "margin:0")}</div>
      <span class="btn">Frame</span></div>
    <div class="botstep">${openStep({ bare: true })}</div></div>`;
}

function dock() {
  return `<div style="display:flex;height:100%">
    <div style="width:360px;flex-shrink:0;border-right:1px solid var(--sep);position:relative;overflow:hidden">
      <div class="insp-pad">${stepTree()}</div>${scrollHint("more steps — scroll ↓")}</div>
    <div style="flex:1;min-width:0">${stepWide()}</div></div>`;
}

const toolbarRow = `<div class="toolbar"><span class="icon on">◧</span><span class="tb-title">φ, θ ⌄</span>
  <span class="spacer"></span><span class="icon">⌂</span><span class="icon">◎</span><span class="icon">⤢</span>
  <span class="icon on">▤</span></div>`;

function place(p) {
  const t = p.top || [], b = p.bottom || [];
  const topH = t.length ? 76 + t.reduce((s, [h]) => s + h, 0) : 0;
  const botH = b.reduce((s, [h]) => s + h, 0), rw = p.right ? 380 : 0;
  const stack = bands => bands.map(([h, html], i) =>
    `<div style="height:${h}px;overflow:hidden;${i ? "border-top:1px solid var(--sep)" : ""}">${html}</div>`).join("");
  const w = 1180 - rw, h = 820 - topH - botH, y = 330 - h / 2 - (t.length ? 0 : 38);
  return `${status()}
    ${t.length ? `<div class="abs insp bottom" style="left:0;right:0;top:0;height:${topH}px;border-top:0;border-bottom:1px solid var(--sep)">
      <div style="height:26px"></div>${toolbarRow}<div style="border-top:1px solid var(--sep)">${stack(t)}</div></div>` : ""}
    ${p.right ? `<div class="abs insp" style="right:0;top:${topH}px;bottom:0;width:380px">${inspectorStep({})}</div>` : ""}
    <div class="abs" style="left:0;right:${rw}px;top:${topH}px;bottom:${botH}px;overflow:hidden">
      ${canvasSVG({ sel: true, viewBox: `${590 - w / 2} ${y} ${w} ${h}` })}
      ${t.length ? "" : `<div class="abs mat" style="left:0;right:0;top:26px">${toolbarRow}</div>`}</div>
    ${b.length ? `<div class="abs insp bottom" style="left:0;right:${rw}px;bottom:0;height:${botH}px">${stack(b)}</div>` : ""}
    ${p.extra || ""}`;
}

const treeBody = `<div class="insp-pad"><b style="font-size:20px;display:block;margin:4px 0 8px">Steps</b>
  ${stepTree()}</div>${scrollHint("more steps — scroll ↓")}`;
const stepBody = h => inspectorStep({ top: 6 }) + (h < 520 ? scrollHint("links below — scroll ↓") : "");

function card(pos, w, h, body) {
  return `<div class="abs mat float" style="${pos};width:${w}px;height:${h}px;overflow:hidden;
    background:rgba(242,242,247,0.96)">${body}</div>`;
}

const TOP = "top:92px", BOT = "bottom:16px", L = "left:16px", R = "right:16px";
const CORNERS = {
  pCorner: card(`${L};${TOP}`, 340, 470, treeBody) + card(`${R};${BOT}`, 400, 520, stepBody(520)),
  pCornerBL: card(`${L};${BOT}`, 340, 470, treeBody) + card(`${R};${TOP}`, 400, 520, stepBody(520)),
  pCornerRight: card(`${R};${TOP}`, 400, 400, stepBody(400)) + card(`${R};${BOT}`, 400, 300, treeBody),
  pCornerLeft: card(`${L};${TOP}`, 400, 400, stepBody(400)) + card(`${L};${BOT}`, 400, 300, treeBody),
  pCornerOne: card(`${R};${BOT}`, 760, 520, `<div style="display:flex;height:100%">
    <div style="width:340px;flex-shrink:0;position:relative;border-right:1px solid var(--sep)">${treeBody}</div>
    <div style="flex:1;min-width:0">${stepBody(520)}</div></div>`),
};

FRAMES.pBottom = () => place({ bottom: [[380, dock()]] });
FRAMES.pTop = () => place({ top: [[380, dock()]] });
FRAMES.pTopBottom = () => place({ top: [[228, treeCols(4)]], bottom: [[292, stepWide()]] });
FRAMES.pBottomRight = () => place({ bottom: [[276, treeCols(3)]], right: true });
Object.entries(CORNERS).forEach(([k, extra]) => { FRAMES[k] = () => place({ extra }); });
