const tbSplit = `
  <div class="toolbar">
    <span class="icon">◧</span><span class="tb-title">φ, θ</span><span class="spacer"></span>
    <span class="icon">⌂</span><span class="icon">◎</span><span class="icon">⤢</span>
    <span class="icon on">▤</span></div>`;

const FRAMES = {
  today: () => `${status()}${canvasSVG()}
    <div class="abs" style="left:18px;top:44px;display:flex;gap:10px">
      <span class="icon dark" style="width:36px;height:36px">⌂</span>
      <span class="icon dark" style="width:36px;height:36px">▭</span></div>
    <div class="abs" style="left:480px;top:40px;background:#2c2c2e;border-radius:8px;padding:4px;
      display:flex;gap:2px;color:#ddd;font-size:13px">
      <span style="padding:5px 10px">ring</span><span style="padding:5px 10px">waves</span>
      <span style="padding:5px 10px;background:#4a90f0;color:#fff;border-radius:5px">φ, θ</span>
      <span style="padding:5px 10px">alpha</span></div>
    <div class="abs" style="right:0;top:400px;width:28px;height:60px;background:#2c2c2e;
      border-radius:10px 0 0 10px;color:#fff;display:grid;place-items:center">‹</div>
    <div class="abs" style="left:0;right:0;top:520px;bottom:0;background:#f4f5f7">
      <div style="background:#2c2c2e;height:32px;display:flex;gap:4px;padding:4px;font-size:12px">
        <span style="color:#fff;padding:4px 8px">Overlays</span>
        <span style="color:#fff;padding:4px 8px;background:#4a90f0;border-radius:4px">Links</span></div>
      <div style="display:flex;gap:20px;padding:6px 12px;font-size:13px;border-bottom:1px solid #ddd">
        <span style="color:#2b6ad6">Links</span><span>Network</span><span>New</span>
        <span class="spacer"></span><span style="border:1px solid #ccc;padding:0 6px">Frame</span></div>
      <div style="padding:8px 30px;font-size:12px;line-height:2.1">
        <div style="background:#e6ecf8;padding:2px 10px"><b>step 1</b></div>
        <div>[− ×50 +] press all 2 links: &nbsp; [− φ· +] [− θ· +] [− r· +]</div>
        <div>● 1 → 2 &nbsp; −2φ −2θ +1r &nbsp; 2.50 0 3</div><div>● 2 → 3 &nbsp; not turned &nbsp; 5 0 3</div>
        <div style="color:#666">step 2 <br>step 3</div></div></div>
    <div class="pin" style="left:30px;top:84px">1</div>
    <div class="pin" style="left:470px;top:30px">2</div>
    <div class="pin" style="left:6px;top:500px">3</div>
    <div class="pin" style="left:380px;top:600px">4</div>
    <div class="pin" style="right:34px;top:420px">5</div>`,

  split: () => `${status()}
    <div class="abs sidebar" style="left:0;top:0;bottom:0;width:280px">${sidebar()}</div>
    <div class="abs" style="left:280px;right:380px;top:0;bottom:0;overflow:hidden">
      ${canvasSVG({ sel: true, viewBox: "60 0 1060 820" })}
      <div class="abs mat" style="left:0;right:0;top:26px">${tbSplit}</div></div>
    <div class="abs insp" style="right:0;top:0;bottom:0;width:380px">${inspectorLinks()}</div>`,

  float: () => `${status()}${canvasSVG({ sel: true })}
    <div class="abs mat float toolbar" style="left:24px;top:40px;border-radius:16px">
      <span class="icon">⌂</span><span class="icon">◧</span></div>
    <div class="abs mat float" style="left:50%;top:40px;transform:translateX(-50%);padding:8px;
      border-radius:16px;display:flex;gap:8px;align-items:center">
      <span class="seg"><span>ring</span><span>waves</span><span class="on">φ, θ</span><span>alpha</span></span>
      <span class="icon on">◎</span><span class="icon">⤢</span></div>
    <div class="abs" style="left:560px;top:106px;width:250px">
      <div style="width:0;height:0;border:10px solid transparent;border-bottom-color:#fff;margin-left:130px"></div>
      <div class="float" style="border-radius:14px;overflow:hidden">${overlaysPopover()}</div></div>
    <div class="abs mat float" style="right:20px;top:110px;bottom:20px;width:360px;overflow:hidden;
      background:rgba(242,242,247,0.9)">${inspectorLinks({ top: 6 })}</div>`,

  sheet: () => `${status()}${canvasSVG({ sel: true, viewBox: "-100 -40 1180 820" })}
    <div class="abs mat float toolbar" style="left:24px;top:40px;border-radius:16px">
      <span class="icon">⌂</span><span class="seg"><span>ring</span><span>waves</span>
      <span class="on">φ, θ</span><span>alpha</span></span><span class="icon">◎</span></div>
    <div class="abs mat float" style="right:24px;bottom:0;width:420px;height:440px;
      border-radius:18px 18px 0 0;background:rgba(242,242,247,0.94);overflow:hidden">
      <div class="grabber"></div>${inspectorLinks({ top: 0 })}</div>
    <div class="abs" style="right:460px;bottom:30px;display:flex;flex-direction:column;gap:6px;
      font-size:12px;color:var(--label2);text-align:right">
      <span>small · 90pt — group title only</span><b style="color:var(--blue)">medium · 440pt ◀</b>
      <span>large · full height</span></div>`,

  touch: () => `${status()}${canvasSVG({ sel: true, ghostEdge: true, viewBox: "60 0 1060 820" })}
    <div class="abs" style="left:640px;top:200px">${nodeMenu()}</div>
    <div class="abs mat float" style="left:40px;bottom:40px;width:420px;padding:14px;
      background:rgba(242,242,247,0.95)">
      <div class="grp-h">Swipe a link row</div>
      <div class="grp" style="margin:0"><div class="swipe">
        <div class="cell" style="flex:1;transform:translateX(-10px)"><span class="dot"></span>
          <b class="mono">1 → 2</b><span class="sub">−2φ −2θ +1r</span></div>
        <div class="act" style="background:#8e8e93">Reset</div>
        <div class="act" style="background:#ff3b30">Delete</div></div></div></div>
    <div class="abs" style="left:1000px;top:440px;font-size:13px;color:#007aff;font-weight:600">
      drag from a port → drop on a node</div>`,

  portrait: () => `${status()}
    <div class="abs" style="left:0;right:0;top:0;height:620px;overflow:hidden">
      ${canvasSVG({ sel: true, viewBox: "200 60 760 600" })}
      <div class="abs mat" style="left:0;right:0;top:26px">${tbSplit}</div></div>
    <div class="abs" style="left:0;right:0;bottom:0;height:560px;background:var(--grouped);
      border-radius:18px 18px 0 0;box-shadow:0 -6px 24px rgba(0,0,0,0.1);overflow:hidden">
      <div class="grabber"></div>${inspectorLinks({ top: 0 })}</div>`,
};

function fitAll() {
  document.querySelectorAll(".fit").forEach(f => {
    const dev = f.firstElementChild;
    const avail = f.parentElement.clientWidth - (f.dataset.side ? 300 : 0);
    const natural = dev.offsetWidth;
    f.style.zoom = Math.min(1, Math.max(0.35, avail / natural));
  });
}

document.querySelectorAll("[data-frame]").forEach(el => {
  el.innerHTML = FRAMES[el.dataset.frame]();
});
window.addEventListener("resize", fitAll);
fitAll();
