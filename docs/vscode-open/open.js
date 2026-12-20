function codeLinks(scope, code) {
  const base = "http://127.0.0.1:47213";
  const ns = "http://www.w3.org/2000/svg";
  const root = location.protocol === "file:" ? decodeURIComponent(location.pathname.split("/docs/")[0]) : "";
  const direct = (file, find) => {
    if (root) location.href = `vscode://file${root}/${file}`;
  };
  document.querySelectorAll(scope).forEach((el) => {
    const at = code[el.textContent.trim()];
    if (!at || el.querySelector("tspan")) return;
    const [file, find] = at;
    const a = el.namespaceURI === ns ? document.createElementNS(ns, "a") : document.createElement("a");
    a.setAttribute("href", "#");
    a.setAttribute("class", "code");
    a.addEventListener("click", (ev) => {
      ev.preventDefault();
      fetch(`${base}/open?file=${encodeURIComponent(file)}&find=${encodeURIComponent(find || "")}`)
        .then((r) => { if (!r.ok) direct(file, find); }, () => direct(file, find));
    });
    el.replaceWith(a);
    a.append(el);
  });
}
