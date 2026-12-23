function codeLinks(scope, code) {
  const base = "http://127.0.0.1:47213";
  const ns = "http://www.w3.org/2000/svg";
  const root = location.protocol === "file:" ? decodeURIComponent(location.pathname.split("/docs/")[0]) : "";
  const direct = (file) => {
    if (root) location.href = `vscode://file${root}/${file}`;
  };
  const nameOf = (key) => /^[A-Za-z_]\w*(\.[A-Za-z_]\w*)+(\(\))?$/.test(key) ? key.split(".").pop().replace("()", "") : "";
  const link = (key, make) => {
    const [file, find] = code[key];
    const a = make("a");
    a.setAttribute("href", "#");
    a.setAttribute("class", "code");
    a.addEventListener("click", (ev) => {
      ev.preventDefault();
      const q = `file=${encodeURIComponent(file)}&find=${encodeURIComponent(find || "")}&name=${encodeURIComponent(nameOf(key))}`;
      fetch(`${base}/open?${q}`).then((r) => { if (!r.ok) direct(file); }, () => direct(file));
    });
    return a;
  };
  const esc = (s) => s.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
  const dotted = Object.keys(code).filter((k) => /^[A-Za-z_]\w*\.[A-Za-z_]/.test(k)).sort((a, b) => b.length - a.length);
  const inside = dotted.length ? new RegExp(`(?<![\\w.])(${dotted.map(esc).join("|")})(?!\\w)`, "g") : null;
  document.querySelectorAll(scope).forEach((el) => {
    if (el.querySelector("tspan")) return;
    const svg = el.namespaceURI === ns;
    const make = (tag) => svg ? document.createElementNS(ns, tag) : document.createElement(tag);
    const text = el.textContent.trim();
    if (code[text]) {
      const a = link(text, make);
      el.replaceWith(a);
      a.append(el);
      return;
    }
    if (!svg || !inside) return;
    const full = el.textContent;
    const parts = [];
    let last = 0;
    for (const m of full.matchAll(inside)) {
      parts.push(full.slice(last, m.index), m[0]);
      last = m.index + m[0].length;
    }
    if (!parts.length) return;
    parts.push(full.slice(last));
    el.textContent = "";
    parts.forEach((p, i) => {
      if (i % 2 === 0) {
        if (p) el.append(document.createTextNode(p));
        return;
      }
      const a = link(p, make);
      const t = make("tspan");
      t.textContent = p;
      a.append(t);
      el.append(a);
    });
  });
}
