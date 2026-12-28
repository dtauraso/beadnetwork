const shared = (x, y) => box(x, y, 130, 64, ["shared task", "4 → 5, 9 → 5"], COL[0]);

const touch = (title, text, five, four, nine, inner = "") => pic(title, text, four + nine + box(250, 90, 130, 56, ["node 5's task", five], INK) + inner);
const taskOf4 = box(20, 30, 130, 56, ["4 → 5's task"], COL[0]), taskOf9 = box(20, 150, 130, 56, ["9 → 5's task"], COL[1]);
const from4 = (colour) => go([152, 62], [247, 108], colour), from9 = (colour) => go([152, 174], [247, 130], colour);
show("d-touch", [
  touch("1. One task touches 5", "the touch carries 4 → 5's φ, θ, r and Δ; 5 has two incoming pairs, so it waits", "waits, 1 of 2", taskOf4, taskOf9, from4(COL[0]) + say(205, 70, "touched", COL[0], "start")),
  touch("2. The other task touches 5", "with 9 → 5's φ, θ, r and Δ; either one can be first", "has 2 of 2", taskOf4, taskOf9, from4(COL[0]) + from9(COL[1]) + say(205, 70, "touched", COL[0], "start") + say(205, 178, "touched", COL[1], "start")),
  touch("3. 5 picks one to remove", "it can be either one; here it is 9 → 5's, and 5 gives its φ, θ, r and Δ to the one left", "picks", taskOf4, ended(20, 150, 130, 56, "9 → 5's task", "removed"), go([247, 108], [152, 62], COL[1])
    + say(205, 70, "9 → 5: φ, θ, r, Δ", COL[1], "start") + go([247, 130], [152, 174], RED) + say(205, 178, "remove", RED, "start")),
  touch("4. The one left does both", "it asks 4 and 9 where they are, runs the test and sends 5 one new place", "moves once", shared(20, 26), "", from4(COL[0]) + say(205, 70, "new place", COL[0], "start")),
]);

show("d-tasks", [
  main("each pair in use has a task that adds the delta; each node in use has a task that holds its place", box(20, 30, 130, 56, ["4 → 5's task"], COL[0]) + box(20, 150, 130, 56, ["9 → 5's task"], COL[1])
    + box(250, 90, 130, 56, ["node 5's task"]) + go([152, 62], [247, 108]) + go([152, 174], [247, 130]), "Builder/LinksBoard/PairTasks.swift"),
  next("the same, but pairs that end at the same node share one task; the node's task waits for them and removes the other", shared(20, 26) + ended(20, 150, 130, 56, "9 → 5's task", "removed")
    + box(250, 30, 130, 56, ["node 5's task"]) + go([152, 58], [247, 58])),
]);

show("d-find", [
  main("a pair with no task gets a new one the next time it is used", box(20, 90, 130, 56, ["9 → 5 is used"], COL[1]) + box(250, 90, 130, 56, ["a new task"], COL[1]) + go([152, 118], [247, 118]), "Builder/LinksBoard/PairTasks.swift, livePair"),
  next("both lead to the shared task, so a removed one is not started again", box(20, 30, 130, 56, ["4 → 5 is used"], COL[0]) + box(20, 150, 130, 56, ["9 → 5 is used"], COL[1]) + shared(250, 86)
    + go([152, 62], [247, 106]) + go([152, 174], [247, 130])),
]);

show("d-messages", [
  main("a delta, for its one pair; it sends back that pair's φ, θ, r", say(40, 105, "Δ") + go([15, 118], [132, 118], COL[0]) + box(135, 90, 130, 56, ["4 → 5's task"], COL[0]) + go([267, 118], [385, 118], COL[0]) + say(325, 105, "φ, θ, r"), "Node/Pairs/Run.swift, Msg and Counts"),
  next("each delta says which pair it is for; it sends back φ, θ, r for every pair it has", [[96, 0, "4 → 5"], [140, 1, "9 → 5"]].map(([y, i, n]) => go([15, y], [132, y], COL[i]) + go([267, y], [385, y], COL[i])
    + say(66, i ? y + 24 : y - 14, `${n}: Δ`, COL[i]) + say(332, i ? y + 24 : y - 14, `${n}: φ, θ, r`, COL[i], "middle", 14)).join("") + shared(135, 86)),
]);

show("d-cancel", [
  main("stopping a pair's task also takes its arrow off the screen, because the pair is being deleted", line(FOUR, FIVE, COL[0], false, 4) + faint(line(NINE, FIVE, COL[1], true, 4)) + trio(COL[0], GREY)
    + ended(284, 60, 110, 52, "9 → 5's task", "stopped"), "Builder/LinksBoard/PairTasks.swift, stopPair"),
  next("node 5's task removes 9 → 5's task; only the task stops, and the pair and its arrow stay", both() + trio() + box(6, 60, 110, 52, ["shared task"], COL[0])
    + ended(284, 60, 110, 52, "9 → 5's task", "removed") + `<path d="M200 44 V20 H339 V40" fill="none" stroke="${RED}" stroke-width="2"/>` + go([339, 38], [339, 57], RED)),
]);

const SIX = [200, 200], more = line(SIX, FIVE, COL[2], false, 4) + node(SIX, "6", COL[2]);
show("d-add", [
  main("the other pairs into 5 are not told", both() + more + trio() + say(200, 230, "6 → 5 is added", COL[2]) + say(100, 110, "not told", GREY, "end") + say(300, 110, "not told", GREY, "start")),
  next("the shared task takes the new pair and keeps the rest", box(20, 92, 130, 56, ["6 → 5 is added"], COL[2]) + go([152, 120], [227, 120], COL[2]) + box(230, 66, 150, 108, ["shared task", "4 → 5", "9 → 5", "6 → 5"], COL[0]), "Proposed, adding"),
  next("the shared task lets the deleted pair go and keeps the rest", box(20, 76, 150, 88, ["shared task", "4 → 5", "6 → 5"], COL[0]) + go([172, 120], [247, 120], RED) + ended(250, 92, 130, 56, "9 → 5", "deleted"), "Proposed, deleting"),
]);
