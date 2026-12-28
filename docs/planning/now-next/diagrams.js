const GREY = "#6b6b70", INK = "#1c1c1e", RED = "#c0271b", REF = "#c9a400", LIT = "#e08a1e", REST = "#9c5cff";
const at = ([x, y], phi, r) => [x + r * Math.sin(phi * TICK), y - r * Math.cos(phi * TICK)];
const say = (x, y, t, colour = INK, side = "middle", size = 15) => `<text x="${x}" y="${y}" text-anchor="${side}" font-size="${size}" font-weight="600" fill="${colour}">${t}</text>`;
const faint = (inner) => `<g opacity=".25">${inner}</g>`;
const go = (p, q, colour = GREY) => line(p, q, colour, false, 2);
const box = (x, y, w, h, words, colour = GREY) => `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="10" fill="#f2f2f7" stroke="${colour}" stroke-width="2"/>`
  + words.map((t, i) => say(x + w / 2, y + h / 2 + 5 + (i - (words.length - 1) / 2) * 19, t)).join("");
const ended = (x, y, w, h, name, how) => `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="10" fill="#fff" stroke="${RED}" stroke-width="2" stroke-dasharray="5 4"/>`
  + say(x + w / 2, y + h / 2 - 4, name, GREY) + say(x + w / 2, y + h / 2 + 15, how, RED);
const pic = (title, text, inner, file = "") => card(title, text + (file && `<span class="file">${file}</span>`), "0 0 400 240", inner);
const main = (text, inner, file) => pic("On main", text, inner, file);
const next = (text, inner, title = "Proposed") => pic(title, text, inner);
const FOUR = [70, 195], NINE = [330, 195], FIVE = [200, 60];
const both = (four = COL[0], nine = COL[1]) => line(FOUR, FIVE, four, false, 4) + line(NINE, FIVE, nine, false, 4);
const trio = (four = COL[0], nine = COL[1]) => node(FOUR, "4", four) + node(NINE, "9", nine) + node(FIVE, "5", GREY);

show("d-holds", [
  pic("A node", "φ, θ, r from the scene's centre, and ref.φ, ref.θ", go([70, 200], [230, 100]) + line([230, 100], [230, 28], REF, false, 3) + `<circle cx="70" cy="200" r="6" fill="${INK}"/>`
    + node([230, 100], "4", COL[0]) + say(70, 228, "scene's centre", GREY) + say(165, 170, "φ, θ, r", INK, "start") + say(245, 50, "ref.φ, ref.θ", REF, "start"), "Node/Places/Place.swift"),
  pic("A node's links", "the pairs that end at it (into) and the pairs that start at it (out), in the scene's file only", line([60, 60], [200, 120], COL[0], false, 4) + line([60, 190], [200, 120], COL[1], false, 4)
    + line([200, 120], [340, 120], COL[2], false, 4) + node([60, 60], "4", COL[0]) + node([60, 190], "9", COL[1]) + node([200, 120], "5", COL[2]) + node([340, 120], "6", GREY)
    + say(125, 64, "into") + say(125, 196, "into") + say(268, 106, "out"), "Scene/Records/Line.swift"),
  pic("A pair", "φ, θ, r from its start node", line([90, 180], [290, 70], COL[0], false, 4) + node([90, 180], "4", COL[0]) + node([290, 70], "5", GREY) + say(205, 155, "φ, θ, r", INK, "start"), "Node/Link/Link.swift"),
  pic("A step", "the pairs it turns, and Δφ, Δθ, Δr for each one", box(60, 40, 280, 160, []) + say(200, 70, "step 1") + box(80, 88, 240, 40, ["4 → 5: Δφ, Δθ, Δr"], COL[0])
    + box(80, 142, 240, 40, ["9 → 5: Δφ, Δθ, Δr"], COL[1]), "Scene/Records/Fields.swift, Builder/StepAmounts.swift"),
]);

const S4 = [110, 190], OLD = at(S4, 1, 140), NEW = at(S4, 2.5, 140), plusKey = box(20, 20, 116, 34, ["+ pressed"], COL[0]);
show("d-press", [
  main("changes the delta, and also turns the pair and moves its end node at once", plusKey + faint(line(S4, OLD, COL[0], false, 4) + node(OLD, "5", GREY)) + line(S4, NEW, COL[0], false, 4)
    + node(S4, "4", COL[0]) + node(NEW, "5", GREY), "Builder/AmountEdits.swift, press"),
  next("changes only the delta, so only the dotted arrow moves; apply, a new button, then turns the solid one", plusKey + line(S4, OLD, COL[0], false, 4) + line(S4, NEW, COL[0], true, 4) + node(NEW, "5", GREY, true) +node(S4, "4", COL[0]) + node(OLD, "5", GREY)),
]);

const C4 = [60, 190], C5 = at(C4, 1, 130), C9 = at(C5, 4, 150), N5 = at(C4, 2, 130), N9 = at(N5, 3, 150);
const chain = (dots, one = COL[0], two = COL[1], five = two) => line(C4, C5, one, false, 4) + line(C5, C9, two, false, 4)
  + (dots ? line(C4, N5, one, true, 4) + line(N5, N9, two, true, 4) + node(N5, "5", five, true) + node(N9, "9", GREY, true) : "")
  + node(C4, "4", one) + node(C5, "5", five) + node(C9, "9", GREY);
show("d-next", [
  main("none; a pair has one solid arrow", chain(false), "Scene/SceneEntities.swift, turned"),
  next("one for each pair: φ + Δφ, θ + Δθ, r + Δr, from where its start node will be when its step runs; drawn again after every play", chain(true)).replace("<div>", `<div class="long">`).replace("0 0 400 240", "-108 0 600 240"),
]);

const steps = (names, y, more = "") => names.map((n, i) => box(14 + i * 128, y, 92, 44, [n]) + (i ? go([14 + i * 128 - 34, y + 22], [14 + i * 128 - 3, y + 22]) : "") + more).join("");
show("d-play", [
  main("the steps at the open step's level, 1 to n, one press at a time on a timer; the screen shows each press", steps(["press", "press", "press"], 50) + [60, 188, 316].map((x) => go([x, 96], [x, 146]) + box(x - 46, 148, 92, 44, ["screen"], COL[0])).join("")
    + say(124, 40, "timer", GREY) + say(252, 40, "timer", GREY), "Builder/FolderPlay.swift"),
  next("on the top step's row; visits every step in it, 1 to n; each pair's φ, θ, r become its next, and its end node goes to the arrow's end; no timer, so Repeat and Δt have nothing to set; an r that would go below 0 is refused for that pair only, as on main; then the screen updates once",
    steps(["step 1", "step 2", "step n"], 50) + go([316, 96], [316, 146]) + box(236, 148, 150, 44, ["screen, once"], COL[0])),
]);
show("d-reset", [
  next("one count for the top step: how many times it was played, saved with the scene", steps(["▶ play", "▶ play", "×2"], 98), "Count"),
  next("visits every step, n to 1, and takes its delta off, as many times as it was played; then the nodes go back, the count is 0, and the screen updates once",
    steps(["step n", "step 2", "step 1"], 50) + `<path d="M316 48 V22 H60 V40" fill="none" stroke="${GREY}" stroke-width="2" stroke-dasharray="5 5"/>` + go([60, 26], [60, 47]) + say(188, 17, "×2, the count", GREY)
    + go([316, 96], [316, 146]) + box(226, 148, 160, 60, ["nodes back, ×0", "screen, once"], COL[0]), "↺ Reset"),
]);

show("d-colours", [
  main("the open step's arrows and node outlines are orange; other arrows are purple", chain(false, LIT, REST, LIT) + say(82, 125, "open step", LIT, "end"), "Vectors/Drawn/PairLines.swift"),
  next("a pair's solid arrow, dotted arrow and start node's outline are its step's colour, the one already used in the Steps card; a pair in several steps uses the open step, or another at its level when the open one does not have it<span class=file>Builder/StepStore/Places.swift, stepPaint</span>", chain(true) + say(82, 125, "step 1", COL[0], "end")
    + say(205, 105, "step 2", COL[1], "start")),
]);
const TURNED = at([130, 180], 1, 75);
show("d-turn", [pic("On main and proposed: the same", "its φ, θ, r, turned by its start node's refs", line([130, 180], TURNED, REF, false, 3) + line([130, 180], at([130, 180], 2.5, 160), COL[0], false, 4)
  + node([130, 180], "4", COL[0]) + node(at([130, 180], 2.5, 160), "5", GREY) + say(TURNED[0] - 10, TURNED[1] - 8, "ref of 4", REF) + say(225, 180, "φ, θ, r from the ref", INK, "start"), "Node/Link/Turn.swift, Node/Pairs/Drawn.swift, end")]);

const OFF = [120, 70], ON = [250, 60];
show("d-pairs", [
  main("each sends the node to its own end, and the last one to arrive places it; the other arrow can be left off the node", line(FOUR, OFF, COL[0], false, 4) + line(NINE, ON, COL[1], false, 4) + node(FOUR, "4", COL[0]) + node(NINE, "9", COL[1])
    + node(ON, "5", GREY) + say(120, 50, "off 5", RED), "Node/Places/Place.swift, toward"),
  next("in a play or a reset, both stay pointing to it; apply works as on main", both() + trio()),
  next("the pairs into 5 are not played, and a message says why; the other pairs are", both() + line(FOUR, OFF, COL[0], true, 4) + line(NINE, [290, 80], COL[1], true, 4) + node(OFF, "5", GREY, true) + node([290, 80], "5", GREY, true) +trio() + say(200, 228, "not played: 4 → 5 would not stay pointing to 5", RED, "middle", 14), "Proposed, when they would not"),
]);
