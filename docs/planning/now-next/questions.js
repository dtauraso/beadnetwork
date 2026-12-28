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

const apart = (turned) => {
  const a = [70, 330], b = [250, 330], v = vec(turned ? 2 : 1, 3);
  return sketch({ 1: a, 2: add(a, v), 4: b, 5: add(b, v) }, [[a, v, 1], [b, v, 2]], "35 170 360 200");
};
const meet = () => {
  const x = fresh().at, r = 1.5 / Math.sin(Math.PI / 3), a = vec(2, r), b = vec(10, r);
  return sketch({ 4: x[4], 9: x[9], 5: add(x[4], a) }, [[x[4], a, 1], [x[9], b, 2]], "165 55 215 185");
};
const row = (pics) => `<div class="row frames">${pics.map(([c, x]) => `<div class="state"><div class="cap">${c}</div>${x}</div>`).join("")}</div>`;
document.getElementById("independent").innerHTML = row([["Before the play", apart(false)], ["After, in either order", apart(true)]]);
document.getElementById("dependent").innerHTML = row([["Before the play", chain(false)], ["8 → 11 in the earlier step: 12 is placed from 11's new place", chain(true, "new")], ["11 → 12 in the earlier step: 12 is placed from 11's old place", chain(true, "old")]]);

const QUESTIONS = [
  ["1. Can a pair move the node that another pair in the same step starts from?",
    `<b>Independent pairs:</b> settled. They can share a step.<br><b>Dependent pairs that end at the same node:</b> settled by your rule above.<br><b>Dependent pairs
    where one moves the node the other starts from:</b> open. An example is 8 → 11 and 11 → 12, in the pictures above. In your scene, the first inner step of
    steps 2, 3, 4, 9 and 12 has some together.`, [],
    `Yes. A step's pairs run at the same time, so the step does not say which goes first. 11 → 12 may read 11's place before or after 8 → 11 moves it.`,
    `No. They go in different steps, and the order of the steps says which goes first. Those five steps would have to be split.`,
    `Yes. The step does its pairs in the order it lists them. Order then matters inside a step when its pairs are dependent.`],
  ["2. When two pairs that end at the same node are allowed to run, where does the node go?",
    `<b>Independent pairs:</b> settled. Each one places its own end node.<br><b>Dependent pairs that end at the same node:</b> open. Take 4 → 5 with φ +1 and
    9 → 5 with φ −1, which your rule allows. The arrows are mirror images, but with 4 and 9 still and both sides 3, their tips are 2.2 apart. Node 5 can only be at
    one of them. With θ, the tips meet only if the refs' axis runs along the line from 4 to 9. It does not in your step 1.`,
    [["Before the play", twoInto()], ["Sides stay 3: 5 is at one tip", twoInto("9")], ["Both sides become 1.7: the tips meet at 5", meet()]],
    `To the tip of the pair whose last press arrives last.`,
    `To the tip of the pair listed later. The sides change only by their r deltas, so they stay 3 here, and the other arrow misses 5.`,
    `To where the two arrows meet. Play would change both sides to fit, even with no r in the deltas.`],
  ["3. Where does the dotted vector of a dependent pair start?",
    `<b>Independent pairs:</b> settled. The dotted vector starts at the pair's start node, and the end node lands on its tip.<br><b>Dependent pairs:</b> open. In
    the triangle, 4 → 5 is in step 1 and 5 → 9 is in step 2. Step 1 moves 5, and then step 2 places 9 from 5's new place. So 5 → 9's dotted vector cannot both
    start at 5 now and end where 9 lands.`,
    [["Starts where 5 is now: 9 does not land on the tip", tips(false)], ["Starts where 5 will be: 9 lands on the tip", tips(true)]],
    `Nowhere. There are no dotted vectors.`,
    `Where its start node is now, as in the first picture. This is the same rule as for independent pairs, and what you asked for with 4 → 5. It shows the pair's
    own now + delta, but not always where the end node lands.`,
    `Where its start node will be when its step runs, as in the second picture. It shows where 9 lands, but it is not attached to 5.`],
  ["4. What does play do when a delta would take a pair's r below 0?",
    `<b>Independent and dependent pairs:</b> the same question, because each pair has its own r. In your step 1, 6 → 7 has r 0.6 and a delta of r −5.`, [],
    `It refuses each press that would do that, says why, and plays the rest.`,
    `It does not run. No node moves, the count stays the same, and it says which pair is the reason. Reset does the same if taking a delta away would put r below 0.
    Every play that is counted then ran every pair, so reset can undo it.`,
    `It leaves that pair out and plays the rest. Reset would then need to know which pairs were left out of which play, or it would take away a delta that was
    never added.`],
  ["5. Do Repeat and Δt stay?",
    `<b>Independent and dependent pairs:</b> the same question, because these are about the speed of play, not about any pair. Repeat is in Open step, and Δt is in
    Frame.`, [],
    `Yes. Repeat is how many ticks each press lasts, and Δt is how long a tick is.`,
    `No. This play has no ticks, so they would change a number and nothing else.`,
    `Yes. They do nothing for now, and are there if a timed play comes back.`],
  ["6. Does each pair keep its own task in the code?",
    `<b>Independent and dependent pairs:</b> the same question. It is about the code only, and nothing on the screen changes either way.`, [],
    `Yes. − and +, and play, send the pair's task a delta. The task adds it, reads the start node's place, and tells the end node where to go. The tasks run at the
    same time, which is why main does not say which dependent pair in a step goes first.`,
    `No. − and + change only the delta, and play goes through the pairs in one loop, so nothing sends to the tasks.`,
    `Yes. They stay in the code, unused.`],
];

document.getElementById("questions").innerHTML = QUESTIONS.map(([q, why, pics, main, proposed, other]) => `<section class="q"><h3>${q}</h3><p class="lede">${why}</p>
  ${pics.length ? row(pics) : ""}
  <ul><li><b>On main:</b> ${main}</li><li><b>Proposed:</b> ${proposed}</li><li><b>Or:</b> ${other}</li></ul></section>`).join("");
