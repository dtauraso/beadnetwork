const sections = [...document.querySelectorAll("section[data-tab]")], links = [...document.querySelectorAll(".tabs a")];

function openTab() {
  const name = (sections.find((x) => "#" + x.dataset.tab === location.hash) || sections[0]).dataset.tab;
  sections.forEach((x) => { x.hidden = x.dataset.tab !== name; });
  links.forEach((a) => a.classList.toggle("on", a.hash === "#" + name));
  scrollTo(0, 0);
}

addEventListener("hashchange", openTab);
openTab();
