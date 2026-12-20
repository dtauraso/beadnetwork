const HEADS = { or: ["#e08a00", 5], bl: ["#007aff", 5], gy: ["#8e8e93", 6], ax: ["#c7c7cc", 6] };
const ORG = [0, 0, 0];
const GRY = 'fill="#6e6e73"', ORNG = 'style="fill:#c77700"', BLD = ' font-weight="700"';
const sb = (s) => `<tspan baseline-shift="sub" font-size="17">${s}</tspan>`;

const PA = [0.3, 1.2, 0.5];
const LV0 = S(1.6, deg(70), deg(40)), LV1 = S(1.6, deg(35), deg(70));
const W = S(1.4, deg(60), deg(-20)), U = S(1.3, deg(80), deg(30));
const B0 = add(PA, LV0), C0 = add(B0, W), D0 = add(C0, U);
const B1 = add(PA, LV1), C1 = add(B1, W), D1 = add(C1, U), C2 = add(B0, S(1.4, deg(30), deg(-50))), D2 = add(C2, U);

const base = () => scene({ az: -35, el: 20 }).axes(ORG, 1.6).line(ORG, PA, "vA", "gy", [0, 18]).node(PA, "a").text(ORG, "O", "t", -30, 8);
const arrow3 = (s, p, q, name, dx = 10, dy = -10) => s.line(p, q, "va", "or", [18, 18]).text(mid(p, q), name, "t", dx, dy, ORNG + BLD);
const was = (s, p, q) => s.line(p, q, "vA", "", [18, 18]);

const CHAIN_PICS = {
  before: () => {
    const s = base();
    arrow3(s, PA, B0, "v"); arrow3(s, B0, C0, "w", 22, 10); arrow3(s, C0, D0, "u", -6, -18);
    return s.node(B0, "b").node(C0, "c").node(D0, "d").svg(520, 380);
  },
  today: () => {
    const s = base();
    was(s, PA, B0); arrow3(s, PA, B1, `v${sb("1")}`, -30, -6); arrow3(s, B0, C0, "w", 22, 10); arrow3(s, C0, D0, "u", -6, -18);
    return s.node(B0, "b", "ghost").node(B1, "b").node(C0, "c").node(D0, "d")
      .text(B0, "b as b→c holds it", "s", 10, 52, GRY).svg(520, 380);
  },
  proposed: () => {
    const s = base();
    was(s, PA, B0); was(s, B0, C0); was(s, C0, D0);
    arrow3(s, PA, B1, `v${sb("1")}`, -30, -6); arrow3(s, B1, C1, "w", 22, 10); arrow3(s, C1, D1, "u", -6, -18);
    return s.node(B0, "b", "ghost").node(C0, "c", "ghost").node(D0, "d", "ghost")
      .node(B1, "b").node(C1, "c").node(D1, "d").svg(520, 380);
  },
  middle: () => {
    const s = base();
    was(s, B0, C0); was(s, C0, D0);
    arrow3(s, PA, B0, "v"); arrow3(s, B0, C2, `w${sb("1")}`, -34, -4); arrow3(s, C2, D2, "u", -6, -18);
    return s.node(B0, "b").node(C0, "c", "ghost").node(D0, "d", "ghost")
      .node(C2, "c").node(D2, "d").svg(520, 380);
  },
};

function markerOf([name, [fill, size]]) {
  return `<marker id="h-${name}" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="${size}" markerHeight="${size}" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="${fill}"/></marker>`;
}

document.body.insertAdjacentHTML("afterbegin", `<svg width="0" height="0" style="position:absolute"><defs>${Object.entries(HEADS).map(markerOf).join("")}</defs></svg>`);
for (const d of document.querySelectorAll("[data-pic]")) {
  const pic = CHAIN_PICS[d.dataset.pic];
  if (!pic) {
    throw new Error(`chain-pics: no picture named ${d.dataset.pic}`);
  }
  d.insertAdjacentHTML("afterbegin", pic());
}
