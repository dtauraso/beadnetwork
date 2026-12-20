function codeLinks(scope, code) {
  const base = "http://127.0.0.1:47213";
  const ns = "http://www.w3.org/2000/svg";
  fetch(base + "/ping").then((r) => {
    if (!r.ok) return;
    document.querySelectorAll(scope).forEach((el) => {
      const at = code[el.textContent.trim()];
      if (!at || el.querySelector("tspan")) return;
      const [file, find] = at;
      const a = el.namespaceURI === ns ? document.createElementNS(ns, "a") : document.createElement("a");
      a.setAttribute("href", "#");
      a.setAttribute("class", "code");
      a.addEventListener("click", (ev) => {
        ev.preventDefault();
        fetch(`${base}/open?file=${encodeURIComponent(file)}&find=${encodeURIComponent(find || "")}`);
      });
      el.replaceWith(a);
      a.append(el);
    });
  }, () => {});
}
