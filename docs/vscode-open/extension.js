const fs = require("fs");
const http = require("http");
const path = require("path");
const vscode = require("vscode");

const PORT = 47213;
const LOCAL = /^(null|https?:\/\/(127\.0\.0\.1|localhost)(:\d+)?)$/;

function spotOf(abs, needle, name) {
  const lines = fs.readFileSync(abs, "utf8").split("\n");
  const i = needle ? lines.findIndex((l) => l.includes(needle)) : -1;
  if (i < 0) return { line: 0, from: 0, to: 0 };
  const at = lines[i].indexOf(needle);
  const n = name ? lines[i].indexOf(name, at) : -1;
  return n < 0 ? { line: i, from: at, to: at + needle.length } : { line: i, from: n, to: n + name.length };
}

function activate(context) {
  const folder = vscode.workspace.workspaceFolders?.[0];
  if (!folder || folder.uri.scheme !== "file") return;
  const root = folder.uri.fsPath;
  if (!fs.existsSync(path.join(root, "docs", "vscode-open", "extension.js"))) return;
  const log = vscode.window.createOutputChannel("docs open");
  const server = http.createServer((req, res) => {
    const origin = req.headers.origin ?? "null";
    log.appendLine(`${req.method} ${req.url} from ${origin}`);
    if (!LOCAL.test(origin)) {
      log.appendLine(`refused origin ${origin}`);
      res.writeHead(403).end();
      return;
    }
    res.setHeader("Access-Control-Allow-Origin", origin);
    const url = new URL(req.url ?? "/", "http://localhost");
    if (url.pathname === "/ping") {
      res.writeHead(200).end("ok");
      return;
    }
    const rel = url.searchParams.get("file") ?? "";
    const abs = path.resolve(root, rel);
    const known = url.pathname === "/open" || url.pathname === "/browse";
    if (!known || !abs.startsWith(root + path.sep) || !fs.existsSync(abs)) {
      log.appendLine(`refused ${req.url}`);
      res.writeHead(404).end();
      return;
    }
    res.writeHead(200).end("ok");
    if (url.pathname === "/browse") {
      log.appendLine(`browse ${rel}`);
      vscode.commands.executeCommand("workbench.action.browser.open", vscode.Uri.file(abs).toString()).then(
        () => {},
        (e) => log.appendLine(`failed ${e}`),
      );
      return;
    }
    const s = spotOf(abs, url.searchParams.get("find") ?? "", url.searchParams.get("name") ?? "");
    log.appendLine(`open ${rel}:${s.line + 1}:${s.from + 1}`);
    const at = new vscode.Range(s.line, s.from, s.line, s.to);
    vscode.window.showTextDocument(vscode.Uri.file(abs), { preview: false, selection: at }).then(
      (ed) => ed.revealRange(at, vscode.TextEditorRevealType.InCenter),
      (e) => log.appendLine(`failed ${e}`),
    );
  });
  server.on("error", (e) => log.appendLine(`listen failed: ${e.message}`));
  server.listen(PORT, "127.0.0.1", () => log.appendLine(`listening on ${PORT}`));
  context.subscriptions.push(log, { dispose: () => server.close() });
}

module.exports = { activate, deactivate() {} };
