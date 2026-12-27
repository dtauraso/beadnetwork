const sketch = (at, lines, box, ghosts = []) => `<svg class="stage" viewBox="${box}" role="img" aria-label="nodes ${Object.keys(at).join(", ")}">
  ${ghosts.map(([p, t]) => `<circle cx="${p[0]}" cy="${p[1]}" r="${R}" fill="none" stroke="#8e8e93" stroke-width="2.5" stroke-dasharray="5 5"/><text x="${p[0]}" y="${p[1] + 34}" text-anchor="middle" font-size="12" fill="#6b6b70">${t}</text>`).join("")}
  ${Object.values(at).map((p) => `<circle cx="${p[0]}" cy="${p[1]}" r="${R}" fill="#e3e7ea" stroke="#6b6b70" stroke-width="3"/>`).join("")}
  ${lines.map(([p, v, k, dotted]) => arrow(p, v, COL[k], dotted, dotted ? 5 : 4)).join("")}
  ${Object.entries(at).map(([id, p]) => `<text x="${p[0]}" y="${p[1] + 5}" text-anchor="middle" font-size="16" font-weight="700" stroke="#fff" stroke-width="4" paint-order="stroke">${id}</text>`).join("")}</svg>`;

const chain = (turned, from) => {
  const e = [80, 330], old = add(e, vec(1, 3)), el = turned ? add(e, vec(2, 3)) : old, v = vec(turned ? 4 : 3, 3);
  return sketch({ 8: e, 11: el, 12: add(from === "old" ? old : el, v) }, [[e, vec(turned ? 2 : 1, 3), 1], [el, v, 2]], "45 170 310 200");
};
const twoInto = (last) => {
  const x = fresh().at, a = vec(last ? 2 : 1, 3), b = vec(last ? 10 : 11, 3);
  return sketch({ 4: x[4], 9: x[9], 5: last === "9" ? add(x[9], b) : add(x[4], a) }, [[x[4], a, 1], [x[9], b, 2]], "165 55 215 185");
};
const tips = (moved) => {
  const x = fresh(), after = fresh();
  play(after);
  const lines = LINKS.map(([a], i) => [x.at[a], vec(...x.now[i]), i + 1]);
  return sketch(x.at, [...lines, [x.at[4], vec(...nextOf(x, 0)), 1, true], [moved ? after.at[5] : x.at[5], vec(...nextOf(x, 1)), 2, true]],
    "165 55 230 285", [[after.at[9], "9 lands here"]]);
};

const QUESTIONS = [
  ["1. Should the app follow this rule: order matters between steps, but not inside one?",
    `<b>Same step:</b> every pair starts from where the nodes were before the step, so the order of its pairs does not matter.
    <b>Different steps:</b> a later step starts from where the earlier one left the nodes, so the order of the steps does matter. The pictures use
    8 → 11 and 11 → 12 with φ +1 on both. In the same step, 11 → 12 starts from 11's old place, so its arrow, drawn from 11's new place, goes past 12.`,
    [["Before the play", chain(false)], ["Same step, in either order", chain(true, "old")], ["Different steps: 8 → 11, then 11 → 12", chain(true, "new")]],
    `It keeps the rule between steps, but not always inside one. A step's pairs run at the same time, and 11 → 12 may ask where 11 is before or after
    8 → 11 moves it. So the same play can give the second picture one time and the third the next.`,
    `It keeps the rule between steps, but not inside one. It goes through a step's pairs in the order they are listed, and each one sees what the pairs
    before it moved. So the result depends on that order.`,
    ["Follow the rule: in each step, read where every start node is first, then move the end nodes.", "Leave it as it is, so the listed order matters."],
    `Follow the rule. It changes nothing in a step with one pair, such as each step of the 4, 5, 9 triangle.`],
  ["2. When two pairs in the same step end at the same node, which one places it?",
    `In different steps, the later step places it. In the same step, the rule in question 1 does not say, because a node can only be in one place.
    In your step 1 / step 1, 4 → 5 and 9 → 5 both end at 5. Once their deltas turn them to different places, one of
    the two arrows cannot end at 5. The pictures use φ +1 and φ −1.`,
    [["Before the play", twoInto()], ["4 → 5 places it: 9 → 5's arrow misses", twoInto("4")], ["9 → 5 places it: 4 → 5's arrow misses", twoInto("9")]],
    `The pair whose last press arrives last. 4 → 5 has 25 presses to send and 9 → 5 has 1, so 4 → 5 places it.`,
    `The pair listed later, so 9 → 5 places it. This is why 4, 5 and 9 land somewhere else than on main in your step 1.`,
    ["A step may not have two pairs that end at the same node. They go in different steps, and the later step places it.", "The pair listed later places it, so the order inside a step matters in this one case."],
    `Different steps. Then order never matters inside a step. In your step 1 / step 1, 4 → 5 or 9 → 5 would have to move to another step.`],
  ["3. Should a dotted vector's tip be where its end node lands?",
    `You said 4 → 5's next starts at 4, and that the dotted vectors show where the nodes will be. For the first pair both are true. For 5 → 9 they
    are not: its dotted vector starts where 5 is now, but step 1 moves 5 before step 2 places 9.`,
    [["Starts at 5: 9 does not land on the tip", tips(false)], ["Starts where 5 will be: 9 lands on the tip", tips(true)]],
    `It has no dotted vectors.`,
    `Each dotted vector starts where its start node is now, as in the first picture. It shows the right turn and length, but only 5 lands on its tip.`,
    ["Start at the node's place now. The dotted vector shows the pair's own delta.", "Start where the node will be by then. The tip shows where the end node lands, but the dotted vector is not attached to its start node."],
    `Start at the node's place now, because you asked for that when I had drawn 4 → 5's from 5.`],
  ["4. Do Repeat and Δt stay?",
    `Repeat, in Open step, set how many ticks each press lasted. Δt, in Frame, set how long a tick was. Both only made the timed play slower or faster.`,
    [], `They set the speed of play.`, `They are both still there. Pressing them changes the number and nothing else.`,
    ["Take them out.", "Keep them, in case a timed play comes back."],
    `Take them out. A button that does nothing looks broken.`],
  ["5. Does main's pair task stay in the code?",
    `On main, each pair has its own task. − and + and the timed play send it a delta. It adds the delta, asks its start node where it is, and tells its end
    node where to go. This play does the same sums in one loop.`,
    [], `Every move of a node goes through it.`, `The code is there, but nothing sends to it.`,
    ["Take it out.", "Leave it there, unused."],
    `Take it out once you are happy with play. Until then it is there to compare with.`],
];

document.getElementById("questions").innerHTML = QUESTIONS.map(([q, why, pics, main, app, choices, mine]) => `<section class="q"><h3>${q}</h3><p class="lede">${why}</p>
  ${pics.length ? `<div class="row frames">${pics.map(([c, x]) => `<div class="state"><div class="cap">${c}</div>${x}</div>`).join("")}</div>` : ""}
  <ul><li><b>On main:</b> ${main}</li><li><b>In the app now:</b> ${app}</li><li><b>Choices:</b><ol type="a">${choices.map((c) => `<li>${c}</li>`).join("")}</ol></li><li><b>I suggest:</b> ${mine}</li></ul></section>`).join("");
