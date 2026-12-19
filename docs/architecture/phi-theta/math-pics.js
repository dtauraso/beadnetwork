const HEADS = { or: ["#e08a00", 5], bl: ["#007aff", 5], gy: ["#8e8e93", 6], ax: ["#c7c7cc", 6] };

const PICS = {
  problem: ["0 0 900 420", `
  <path class="ax" d="M100,370 H860" marker-end="url(#h-ax)"/><path class="ax" d="M100,370 V40" marker-end="url(#h-ax)"/>
  <text class="s" x="866" y="377">x</text><text class="s" x="92" y="30">y</text>
  <text class="s" x="60" y="398">scene origin</text>
  <path class="vA" d="M100,370 L286,258" marker-end="url(#h-gy)"/>
  <path class="va" d="M314,240 L596,138" marker-end="url(#h-or)"/>
  <circle class="node" cx="300" cy="250" r="16"/><text class="t" x="293" y="258">a</text>
  <circle class="node" cx="620" cy="130" r="16"/><text class="t" x="613" y="138">b</text>
  <text class="t" x="150" y="290" fill="#6e6e73">A</text>
  <text class="t" x="430" y="170" style="fill:#c77700">v</text>
  <text class="s" x="645" y="120">where is b?</text>`],

  side: ["0 0 440 380", `
  <path class="pole" d="M120,320 V50"/><text class="s" x="132" y="64" style="fill:#2f9e44">a's pole</text>
  <path class="va" d="M120,320 L280,186" marker-end="url(#h-or)"/>
  <path class="arc" d="M120,240 A80,80 0 0,1 181.3,268.6"/>
  <text class="t" x="142" y="225">φ</text>
  <text class="t" x="220" y="280" style="fill:#c77700">L</text>
  <circle class="node" cx="120" cy="320" r="16"/><text class="t" x="113" y="328">a</text>`],

  above: ["0 0 440 380", `
  <path class="ax" d="M200,190 H410" marker-end="url(#h-ax)"/><text class="s" x="414" y="197">x</text>
  <path class="ax" d="M200,190 V360" marker-end="url(#h-ax)"/><text class="s" x="210" y="368">z</text>
  <path class="va" d="M200,190 L322,292" marker-end="url(#h-or)"/>
  <path class="arc" d="M270,190 A70,70 0 0,1 253.6,235"/>
  <text class="t" x="280" y="230">θ</text>
  <circle class="node" cx="200" cy="190" r="16"/><text class="t" x="193" y="198">a</text>
  <text class="s" x="60" y="150">pole points at you</text>`],

  before: ["0 0 440 380", `
  <path class="pole" d="M120,330 V50"/><text class="s" x="132" y="64" style="fill:#2f9e44">a's pole = y</text>
  <path class="va" d="M120,330 L280,196" marker-end="url(#h-or)"/>
  <circle class="node" cx="120" cy="330" r="16"/><text class="t" x="113" y="338">a</text>
  <text class="t" x="220" y="290" style="fill:#c77700">v<tspan baseline-shift="sub" font-size="17">a</tspan></text>`],

  after: ["0 0 440 380", `
  <path class="ax" d="M120,330 V50"/><text class="s" x="80" y="40">scene y</text>
  <path class="pole" d="M120,330 L255,96"/><text class="s" x="230" y="80" style="fill:#2f9e44">a's pole</text>
  <path class="arc" d="M120,240 A90,90 0 0,1 165,252"/>
  <text class="t" x="132" y="226">α</text>
  <path class="va" d="M120,330 L326,294" marker-end="url(#h-or)"/>
  <circle class="node" cx="120" cy="330" r="16"/><text class="t" x="113" y="338">a</text>
  <path class="arc" d="M175,234.7 A110,110 0 0,1 228.3,310.9"/>
  <text class="t" x="214" y="262">φ</text>
  <text class="t" x="300" y="284" style="fill:#c77700">v</text>`],

  sum: ["0 0 900 400", `
  <path class="ax" d="M100,360 H860" marker-end="url(#h-ax)"/><path class="ax" d="M100,360 V40" marker-end="url(#h-ax)"/>
  <text class="s" x="866" y="367">x</text><text class="s" x="92" y="30">y</text>
  <text class="s" x="60" y="388">scene origin</text>
  <path class="vA" d="M100,360 L286,248" marker-end="url(#h-gy)"/>
  <path class="va" d="M314,230 L596,128" marker-end="url(#h-or)"/>
  <path class="vB" d="M100,360 L598,132" marker-end="url(#h-bl)"/>
  <circle class="node" cx="300" cy="240" r="16"/><text class="t" x="293" y="248">a</text>
  <circle class="node" cx="620" cy="120" r="16"/><text class="t" x="613" y="128">b</text>
  <text class="t" x="170" y="270" fill="#6e6e73">A</text>
  <text class="t" x="440" y="160" style="fill:#c77700">v</text>
  <text class="t" x="440" y="300" style="fill:#007aff">B = A + v</text>`],

  save: ["0 0 700 380", `
  <path class="ax" d="M100,340 H660" marker-end="url(#h-ax)"/><path class="ax" d="M100,340 V30" marker-end="url(#h-ax)"/>
  <text class="s" x="666" y="347">x</text><text class="s" x="92" y="20">y</text>
  <path class="vB" d="M100,340 L404,131" marker-end="url(#h-bl)"/>
  <path class="arc" d="M100,250 A90,90 0 0,1 174,289"/>
  <text class="t" x="118" y="236">φ<tspan baseline-shift="sub" font-size="17">b</tspan></text>
  <text class="t" x="270" y="270" style="fill:#007aff">|B|</text>
  <circle class="node" cx="420" cy="120" r="16"/><text class="t" x="413" y="128">b</text>`],

  draw: ["0 0 900 400", `
  <path class="ax" d="M60,370 H860" marker-end="url(#h-ax)"/><path class="ax" d="M60,370 V30" marker-end="url(#h-ax)"/>
  <text class="s" x="20" y="394">screen origin</text>
  <circle cx="220" cy="300" r="6" fill="#1c1c1e"/><text class="t" x="196" y="334">C</text>
  <text class="s" x="110" y="270">scene origin</text>
  <path class="vA" d="M220,300 L462,318" marker-end="url(#h-gy)"/>
  <path class="vB" d="M220,300 L638,122" marker-end="url(#h-bl)"/>
  <path class="va" d="M490,306 L644,132" marker-end="url(#h-or)"/>
  <circle class="node" cx="480" cy="320" r="16"/><text class="t" x="473" y="328">a</text>
  <circle class="node" cx="656" cy="114" r="16"/><text class="t" x="649" y="122">b</text>
  <text class="t" x="330" y="345" fill="#6e6e73">A</text>
  <text class="t" x="390" y="190" style="fill:#007aff">B</text>
  <text class="t" x="590" y="250" style="fill:#c77700">v</text>
  <text class="t" x="506" y="345">D<tspan baseline-shift="sub" font-size="17">a</tspan> = C + A</text>
  <text class="t" x="680" y="110">D<tspan baseline-shift="sub" font-size="17">b</tspan> = C + B</text>`],

  next: ["0 0 900 400", `
  <path class="ax" d="M100,360 H860" marker-end="url(#h-ax)"/><path class="ax" d="M100,360 V40" marker-end="url(#h-ax)"/>
  <text class="s" x="60" y="388">scene origin</text>
  <path class="vA" d="M100,360 L246,214" marker-end="url(#h-gy)"/>
  <path class="vB" d="M100,360 L540,159" marker-end="url(#h-bl)"/>
  <path class="pole" d="M560,150 L620,40"/><text class="s" x="630" y="50" style="fill:#2f9e44">b's pole</text>
  <path class="va" d="M278,197 L538,154" marker-end="url(#h-or)"/>
  <path class="va" d="M576,158 L760,250" marker-end="url(#h-or)"/>
  <circle class="node" cx="260" cy="200" r="16"/><text class="t" x="253" y="208">a</text>
  <circle class="node" cx="560" cy="150" r="16"/><text class="t" x="553" y="158">b</text>
  <circle class="node" cx="780" cy="260" r="16"/><text class="t" x="773" y="268">c</text>
  <text class="t" x="140" y="270" fill="#6e6e73">A</text>
  <text class="t" x="340" y="310" style="fill:#007aff">B, the A of b→c</text>
  <text class="t" x="380" y="162" style="fill:#c77700">a→b</text>
  <text class="t" x="680" y="185" style="fill:#c77700">b→c</text>`],
};

function head([name, [fill, size]]) {
  return `<marker id="h-${name}" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="${size}" markerHeight="${size}" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="${fill}"/></marker>`;
}

function drawPics() {
  const defs = Object.entries(HEADS).map(head).join("");
  document.body.insertAdjacentHTML("afterbegin", `<svg width="0" height="0" style="position:absolute"><defs>${defs}</defs></svg>`);
  for (const d of document.querySelectorAll("[data-pic]")) {
    const pic = PICS[d.dataset.pic];
    if (!pic) {
      throw new Error(`math-pics: no picture named ${d.dataset.pic}`);
    }
    d.insertAdjacentHTML("afterbegin", `<svg viewBox="${pic[0]}">${pic[1]}</svg>`);
  }
}

drawPics();
