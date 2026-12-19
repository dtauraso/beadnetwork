const HEADS = { or: ["#e08a00", 5], bl: ["#007aff", 5], gy: ["#8e8e93", 6], ax: ["#c7c7cc", 6] };

const O = [0, 0, 0], X = [1, 0, 0], Y = [0, 1, 0];
const PHI = deg(62), THETA = deg(34), ALPHA = deg(18), LEN = 2;
const VA = S(LEN, PHI, THETA);
const V = tilt(VA, ALPHA);
const LINK = S(LEN, deg(40), deg(80));
const POLE = tilt([0, 2.3, 0], ALPHA);
const A = [0.35, 1.5, 0.6];
const B = add(A, V);
const GREY = 'fill="#6e6e73"', ORANGE = 'style="fill:#c77700"', BLUE = 'style="fill:#007aff"', GREEN = 'style="fill:#2f9e44"';
const BOLD = ' font-weight="700"';
const sub_ = (s) => `<tspan baseline-shift="sub" font-size="17">${s}</tspan>`;

function aToB(s) {
  return s
    .line(O, A, "vA", "gy", [0, 18])
    .line(A, B, "va", "or", [18, 18])
    .node(A, "a")
    .node(B, "b")
    .text(mid(O, A), "A", "t", 12, 6, GREY + BOLD)
    .text(mid(A, B), "v", "t", -4, -14, ORANGE + BOLD);
}

const PICS = {
  problem: () => {
    const a = [0.35, 1.5, 0.6], b = [1.75, 1.75, 1.3];
    return scene()
      .axes(O, 2)
      .line(O, a, "vA", "gy", [0, 18])
      .line(a, b, "va", "or", [18, 18])
      .node(a, "a")
      .node(b, "b")
      .text(mid(O, a), "A", "t", 12, 6, GREY + BOLD)
      .text(mid(a, b), "v", "t", -4, -14, ORANGE + BOLD)
      .text(O, "O", "t", -30, 8)
      .text(b, "where is b?", "s", 26, 6)
      .svg(540, 400);
  },

  link: () => {
    const w = LINK;
    return scene()
      .axes(O, 2, [`x${sub_("a")}`, null, `z${sub_("a")}`])
      .line(O, [0, 2.3, 0], "pole")
      .text([0, 2.3, 0], `y${sub_("a")}, a's pole`, "s", 10, 0, GREEN)
      .line(O, w, "va", "or", [18, 0])
      .line(w, flat(w), "vA")
      .line(O, flat(w), "vA")
      .arc(O, Y, w, 1.1, "φ")
      .arc(O, X, flat(w), 0.5, "θ")
      .text(mid(O, w), "L", "t", -26, -4, ORANGE)
      .text(w, "v", "t", 8, -12, ORANGE + BOLD)
      .node(O, "a")
      .svg(420, 360);
  },

  before: () =>
    scene()
      .axes(O, 2, [`x${sub_("a")}`, null, `z${sub_("a")}`])
      .line(O, [0, 2.3, 0], "pole")
      .text([0, 2.3, 0], `y${sub_("a")}, a's pole`, "s", 10, 0, GREEN)
      .line(O, LINK, "va", "or", [18, 0])
      .text(LINK, `v${sub_("a")}`, "t", 6, -14, ORANGE + BOLD)
      .node(O, "a")
      .svg(280, 380),

  after: () =>
    scene()
      .axes(O, 2, ["x", "y", "z"])
      .line(O, POLE, "pole")
      .text(POLE, `y${sub_("a")}, a's pole`, "s", 10, 0, GREEN)
      .arc(O, Y, POLE, 1.2, "α")
      .line(O, tilt(LINK, ALPHA), "va", "or", [18, 0])
      .arc(O, POLE, tilt(LINK, ALPHA), 0.8, "φ")
      .text(tilt(LINK, ALPHA), "v", "t", 8, -12, ORANGE + BOLD)
      .node(O, "a")
      .svg(280, 380),

  sum: () =>
    aToB(scene().axes(O, 2))
      .line(O, B, "vB", "bl", [0, 18])
      .text(B, "B = A + v", "t", -10, 62, BLUE + BOLD)
      .text(O, "O", "t", -30, 8)
      .svg(540, 400),

  save: () =>
    scene()
      .axes(O, 2)
      .line(O, B, "vB", "bl", [0, 18])
      .line(B, flat(B), "vA")
      .line(O, flat(B), "vA")
      .arc(O, Y, B, 0.75).text(arcPoints(O, Y, B, 0.75)[0], `φ${sub_("b")}`, "t", -44, 30)
      .arc(O, X, flat(B), 1.7, `θ${sub_("b")}`)
      .text(mid(O, B), "|B|", "t", -20, -16, BLUE)
      .node(B, "b")
      .svg(420, 360),

  draw: () =>
    aToB(scene().axes(O, 2))
      .line(O, B, "vB", "bl", [0, 18])
      .text(mid(O, B), "B", "t", -30, -16, BLUE + BOLD)
      .dot([-1.5, 0.2, -0.6])
      .text([-1.5, 0.2, -0.6], "screen origin", "s", -50, -16)
      .line([-1.5, 0.2, -0.6], O, "vA", "gy", [6, 6])
      .dot(O)
      .text(O, `<tspan font-weight="700">C</tspan>, where O is drawn`, "t", -150, 40)
      .text(A, `D${sub_("a")} = C + A`, "t", -150, -14, BOLD)
      .text(B, `D${sub_("b")} = C + B`, "t", 26, 6, BOLD)
      .svg(540, 400),

  next: () => {
    const ab = deg(-25);
    const bPole = add(B, tilt([0, 1.2, 0], ab));
    const c = add(B, tilt(S(1.3, deg(60), deg(10)), ab));
    return aToB(scene().axes(O, 2))
      .line(O, B, "vB", "bl", [0, 18])
      .text(mid(O, B), `<tspan font-weight="700">B</tspan>, the <tspan font-weight="700">A</tspan> of b→c`, "t", 30, 64, BLUE)
      .line(B, bPole, "pole")
      .text(bPole, `y${sub_("b")}, b's pole`, "s", -120, 0, GREEN)
      .line(B, c, "va", "or", [18, 18])
      .text(mid(B, c), "b→c", "t", 16, 14, ORANGE)
      .node(c, "c")
      .text(O, "O", "t", -30, 8)
      .svg(540, 400);
  },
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
    d.insertAdjacentHTML("afterbegin", pic());
  }
}

drawPics();
