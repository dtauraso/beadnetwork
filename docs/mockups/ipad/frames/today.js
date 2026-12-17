const FRAMES = {};

FRAMES.today = () => `${status()}${canvasSVG()}
    <div class="abs" style="left:18px;top:44px;display:flex;gap:10px">
      <span class="icon dark" style="width:30px;height:30px">⌂</span>
      <span class="icon dark" style="width:30px;height:30px">▭</span></div>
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
    <div class="pin" style="right:34px;top:420px">5</div>`;
