const sections = [...document.querySelectorAll("section[data-tab]")], links = [...document.querySelectorAll(".tabs a")];

const topics = new Map(sections.map((section) => {
  const parts = [];
  [...section.children].forEach((x) => {
    if (/^H[23]$/.test(x.tagName)) parts.push({ name: x.dataset.name || x.textContent, body: document.createElement("div"), size: 0 });
    const part = parts[parts.length - 1];
    part.body.append(x);
    part.size += 1;
  });
  const shown = parts.filter((p) => p.size > 1), picks = document.createElement("nav");
  picks.className = "picks";
  shown.forEach((p, i) => {
    p.link = document.createElement("a");
    p.link.href = `#${section.dataset.tab}/${i + 1}`;
    p.link.textContent = p.name;
    picks.append(p.link);
  });
  section.replaceChildren(picks, ...shown.map((p) => p.body));
  return [section, shown];
}));

function openTab() {
  const [name, n] = location.hash.slice(1).split("/"), section = sections.find((x) => x.dataset.tab === name) || sections[0];
  sections.forEach((x) => { x.hidden = x !== section; });
  links.forEach((a) => a.classList.toggle("on", a.hash === "#" + section.dataset.tab));
  const parts = topics.get(section), open = parts[Number(n) - 1] || parts[0];
  parts.forEach((p) => {
    p.body.hidden = p !== open;
    p.link.classList.toggle("on", p === open);
  });
  scrollTo(0, 0);
}

addEventListener("hashchange", openTab);
openTab();
