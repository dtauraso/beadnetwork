const NODES = ["1", "2", "3", "4"];
const SPOT = { 1: [70, 30], 2: [190, 55], 3: [190, 150], 4: [70, 130] };
const COLOURS = ["#007aff", "#e08a1e", "#2f9e44", "#7048e8"];
const el = (id) => document.getElementById(id);
const colour = (n) => COLOURS[(n - 1) % COLOURS.length];

let links, open, start, said;
const reset = () => {
  links = [{ a: "1", b: "2", up: null }, { a: "2", b: "3", up: "1→2" }];
  open = 2;
  start = "1";
  said = "";
};

const nameOf = (l) => `${l.a}→${l.b}`;
const find = (name) => links.find((l) => nameOf(l) === name);
const place = (l) => (l.up ? place(find(l.up)) + 1 : 1);
const pairsAt = (n) => links.filter((l) => place(l) === n);
const steps = () => Math.max(3, ...links.map(place));
const before = (l) => (l.up ? [l.up, ...before(find(l.up))] : []);

function link(a, b, up) {
  const was = find(`${a}→${b}`);
  if (was) {
    was.up = up;
  } else {
    links.push({ a, b, up });
  }
  const n = place(find(`${a}→${b}`));
  said = `${a} → ${b} ${was ? "is now" : "added,"} pair ${n} of ${up ? "its chain" : "a new chain"}, so step ${n} turns it. No node moved.`;
}

function unlink(name) {
  links = links.filter((l) => nameOf(l) !== name);
  const kids = links.filter((l) => l.up === name);
  kids.forEach((l) => { l.up = null; });
  said = `${name.replace("→", " → ")} unlinked.` + (kids.length ? " What came after it now starts its own chain." : "");
}

const pair = (l) => `<span class="pair" style="--c:${colour(place(l))}"><span class="dot s"></span>${l.a} → ${l.b}</span>`;

function chips(a, up) {
  const past = up ? [up, ...before(find(up))] : [];
  return NODES.filter((b) => b !== a && !past.includes(`${a}→${b}`)).map((b) => {
    const l = find(`${a}→${b}`);
    const on = l && l.up === up;
    if (l && !on && !up) {
      return "";
    }
    return `<button class="chip ${on ? "lit" : ""}" data-a="${a}" data-b="${b}" data-up="${up ?? ""}">${on ? "" : "＋"}${b}</button>`;
  }).join("");
}

function graph() {
  const lines = links.map((l) => {
    const [x1, y1] = SPOT[l.a], [x2, y2] = SPOT[l.b];
    const d = Math.hypot(x2 - x1, y2 - y1), ux = (x2 - x1) / d, uy = (y2 - y1) / d;
    const o = find(`${l.b}→${l.a}`) ? 4 : 0, c = colour(place(l));
    const p = [x1 + ux * 14 - uy * o, y1 + uy * 14 + ux * o], q = [x2 - ux * 15 - uy * o, y2 - uy * 15 + ux * o];
    const head = [[-7, 4], [-7, -4]].map(([k, s]) => `${q[0] + ux * k - uy * s},${q[1] + uy * k + ux * s}`);
    return `<line x1="${p[0]}" y1="${p[1]}" x2="${q[0]}" y2="${q[1]}" stroke="${c}" stroke-width="3"/><polygon points="${q.join(",")} ${head.join(" ")}" fill="${c}"/>`;
  });
  const dots = NODES.map((id) => `<circle cx="${SPOT[id][0]}" cy="${SPOT[id][1]}" r="13" fill="#fff" stroke="#1c1c1e"/><text x="${SPOT[id][0]}" y="${SPOT[id][1] + 4.5}" text-anchor="middle" font-size="13" font-weight="600">${id}</text>`);
  return `<div class="graph"><svg viewBox="0 0 260 180">${lines.join("")}${dots.join("")}</svg></div>`;
}

function stepsCard() {
  const rows = Array.from({ length: steps() }, (_, i) => i + 1).map((n) => {
    const ps = pairsAt(n);
    return `<div class="srow ${n === open ? "open" : ""}"><div class="what"><div class="t"><span class="dot s" style="--c:${colour(n)}"></span>step ${n}</div>
<div class="chips">${ps.length ? ps.map(pair).join("") : `<span class="note">no pair: no chain has a pair ${n}</span>`}</div></div>
<button class="add" data-open="${n}" aria-label="add to step ${n}">＋</button><span class="more">⋯</span></div>`;
  });
  return `<h4>Steps</h4>${graph()}<div class="group">${rows.join("")}</div>`;
}

function popover() {
  const blocks = pairsAt(open).map((l) => `<div class="block">${pair(l)}<div class="group">
<div class="cell moved"><span class="from">${l.b} →</span><span class="chips">${chips(l.b, nameOf(l))}</span></div>
<div class="cell"><span class="tail">＋ from ${l.b}</span><span class="note">a new node after ${l.b}</span></div></div></div>`);
  if (open === 1) {
    const from = NODES.map((id) => `<button class="chip ${id === start ? "lit" : ""}" data-start="${id}">${id}</button>`).join("");
    blocks.push(`<div class="block"><div class="bar">new chain</div><div class="group">
<div class="cell moved"><span class="from">from</span><span class="chips">${from}</span></div>
<div class="cell moved"><span class="from">${start} →</span><span class="chips">${chips(start, null) || `<span class="note">every node is linked from ${start}</span>`}</span></div></div></div>`);
  }
  return blocks.join("") || `<span class="note">no pair: no chain has a pair ${open}</span>`;
}

const network = () => `<div class="head"><b>Open step</b><span class="pill">Frame</span></div>
<div class="seg"><span>Links</span><span class="on">Network</span><span>New</span></div>${graph()}
<div class="seg small"><span class="on">nodes</span><span>move</span><span>numbers</span></div>
<div class="group"><div class="cell">node 1 ref φ<span class="stp"><i>−</i><em>0</em><i>+</i></span></div>
<div class="cell">node 1 ref θ<span class="stp"><i>−</i><em>0</em><i>+</i></span></div></div>`;

function draw() {
  el("steps").innerHTML = stepsCard();
  el("popcap").textContent = `Step ${open}'s ＋ (shaded rows are what moved from the Network card)`;
  el("pop").innerHTML = popover();
  el("net").innerHTML = network();
  el("said").textContent = said;
}

document.addEventListener("click", (e) => {
  const t = e.target.closest("button, #reset");
  if (!t) {
    return;
  }
  e.preventDefault();
  const { a, b, up } = t.dataset;
  if (t.id === "reset") {
    reset();
  } else if (t.dataset.open) {
    open = Number(t.dataset.open);
  } else if (t.dataset.start) {
    start = t.dataset.start;
  } else if (t.classList.contains("lit")) {
    unlink(`${a}→${b}`);
  } else {
    link(a, b, up || null);
  }
  draw();
});

reset();
draw();
