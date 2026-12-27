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
  ["1. Does the order of the pairs inside one step matter?",
    `The pictures use 8 → 11 and 11 → 12, with φ +1 on both.`,
    [["Before the play", chain(false)], ["Same step, in either order: 12 is placed from 11's old place", chain(true, "old")], ["Different steps, 8 → 11 first: 12 is placed from 11's new place", chain(true, "new")]],
    `It is left to chance. A step's pairs run at the same time, so 11 → 12 may ask where 11 is before or after 8 → 11 moves it. The same play can give
    the second picture one time and the third the next.`,
    `No. Each step first reads where all its start nodes are, then moves its end nodes. The same step always gives the second picture. To make 12 follow
    11, put 11 → 12 in a later step.`,
    `Yes: do the pairs in the order the step lists them, each one seeing what the ones before it moved.`],
  ["2. Can two pairs in the same step end at the same node?",
    `A node can only be in one place. In your step 1 / step 1, 4 → 5 and 9 → 5 both end at 5. If their deltas turn them to different places, only one
    of the arrows can end at 5. The pictures use φ +1 and φ −1.`,
    [["Before the play", twoInto()], ["4 → 5 places it: 9 → 5's arrow misses", twoInto("4")], ["9 → 5 places it: 4 → 5's arrow misses", twoInto("9")]],
    `Yes. The pair whose last press arrives last places the node. In your step 1 / step 1 that is 4 → 5, because its delta is φ +25 and so it sends more
    presses than 9 → 5.`,
    `No. They go in different steps, and the later step places the node. In your step 1, 4 → 5 or 9 → 5 would have to move to another step.`,
    `Yes, and the pair listed later places the node. Then the order inside a step matters in this one case.`],
  ["3. Does a dotted vector end where its end node will land?",
    `5 → 9 is in step 2. Step 1 moves 5 before step 2 places 9, so 9 is placed from 5's new place.`,
    [["Dotted 5 → 9 starts at 5: 9 lands somewhere else", tips(false)], ["Dotted 5 → 9 starts where 5 will be: 9 lands on its tip", tips(true)]],
    `There are no dotted vectors. A press turns the solid vector and moves its end node together.`,
    `Not always. It starts at its own pair's start node, as you asked for 4 → 5, so it shows that pair's own now + delta, as in the first picture. The end
    node lands on its tip only if no earlier step moves the start node.`,
    `Yes: it starts where its start node will be by then, as in the second picture. Then it is not attached to its start node.`],
  ["4. What does play do when a delta would take a length below 0?",
    `In your step 1, 6 → 7 has r 0.6 and a delta of r −5.`, [],
    `It refuses that press, says why, and goes on with the rest.`,
    `Nothing moves, the count stays the same, and it says which pair is the reason. Every play that is counted then ran every step, so reset can undo it.`,
    `Skip that pair and play the rest, as on main. Reset would then have to know which pairs were skipped, or it would take away a delta that was never added.`],
  ["5. Do Repeat and Δt stay?",
    `Repeat is in Open step. Δt is in Frame.`, [],
    `They set the speed of play: Repeat is how many ticks each press lasts, and Δt is how long a tick is.`,
    `They go. This play has no ticks, so they would change a number and nothing else.`,
    `They stay, in case a timed play comes back.`],
  ["6. Does each pair keep its own task?",
    `This is about the code only. Nothing on the screen changes either way.`, [],
    `Yes. − and + and play send a pair's task its delta. The task adds it, asks the start node where it is, and tells the end node where to go.`,
    `No. − and + change only the delta, and play moves the nodes in one loop, so nothing would send to the tasks. They go.`,
    `The tasks stay in the code, unused.`],
];

document.getElementById("questions").innerHTML = QUESTIONS.map(([q, why, pics, main, proposed, other]) => `<section class="q"><h3>${q}</h3><p class="lede">${why}</p>
  ${pics.length ? `<div class="row frames">${pics.map(([c, x]) => `<div class="state"><div class="cap">${c}</div>${x}</div>`).join("")}</div>` : ""}
  <ul><li><b>On main:</b> ${main}</li><li><b>Proposed:</b> ${proposed}</li><li><b>Or:</b> ${other}</li></ul></section>`).join("");
