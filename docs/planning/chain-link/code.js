const PARTS = [
  ["UI", "links list", "Chrome/Pills/Builder/LinksBoard/Rows.swift", "a flat list of links", "links in chains, a ＋ row at each chain's tail (mockup B)"],
  ["UI", "chain action", "new, beside Rows.swift", "", "＋ from b: adds node c from b, as New does (Dispatch.addLinkNode), and link b→c chained from a→b"],
  ["saved", "a link", "Node/Link/Link.swift", "from, to, counts", "+ chainedFrom: a→b"],
  ["model", "starting pairs", "Scene/Startup/Load.swift, LinksBoard/StepPairs.swift, LinksBoard/PairTasks.swift", "each pair starts alone",
    "after starting, sends a→b .chain(b→c's inbox) for each link chained from it"],
  ["task", "a pair's messages", "Node/Pairs/Run.swift · Pairs.Msg", "amount, setRef, setS, read", "+ from(b₁), + chain(Handle)"],
  ["task", "a pair's runner", "Node/Pairs/Run.swift · Pairs.Runner", "saves its own b", "+ chained: [Handle]; when its b moves, yields .from(b₁) into each"],
  ["task", "a pair", "Node/Pairs/Pair.swift", "a's place set once, at start", "+ from(b₁): a's place = b₁, then polarB() places its b again"],
  ["saved", "saving", "Package.Live", "each pair saves its own b", "no change"],
  ["view", "drawing", "Node/Pairs/Drawn.swift, the view", "draws each pair's part", "no change"],
];

const partsTable = `<table class="grid parts"><tr><th></th><th>part</th><th>where</th><th>today</th><th>proposed</th></tr>${PARTS.map(
  ([k, name, where, was, now]) => `<tr><td class="kind">${k}</td><td><b>${name}</b></td><td class="where">${where}</td><td>${was || "—"}</td><td class="${now === "no change" ? "" : "chg"}">${now}</td></tr>`,
).join("")}</table>`;

const making = flow("making a chain: ＋ from b on a→b's chain", [
  box("links list", ["＋ from b"], "ui"), arrow("chain action"),
  box("Dispatch.addLinkNode", ["node c, placed from b", "link b→c, chainedFrom a→b"]), arrow("reload"),
  box("Load", ["starts a→b, b→c, …"]), arrow(".chain(b→c's inbox)", "new"),
  box("pair a→b", ["chained: b→c"]),
]);

document.getElementById("dp").innerHTML = partsTable;
document.getElementById("dm").innerHTML = making;
