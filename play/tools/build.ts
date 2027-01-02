// Makes dist/web, the page that both shells carry: node tools/build.ts
// `src/main.tsx` becomes main.js (and main.css), every `src/**/<name>.worker.ts` becomes /workers/<name>.js, `assets` is copied.
import { build } from "esbuild";
import { cpSync, existsSync, globSync, mkdirSync, rmSync, writeFileSync } from "node:fs";
import { basename, join } from "node:path";

const root = join(import.meta.dirname, ".."), out = join(root, "dist/web");

/** Only the app's own files; `data:` and `blob:` are pictures and sounds that the page made itself. The shells send the same
 *  line with every file, since a worker obeys the line that came with its own file. */
export const policy = [
  "default-src 'none'", "script-src 'self'", "worker-src 'self'", "style-src 'self'", "connect-src 'self'", "font-src 'self'",
  "img-src 'self' data: blob:", "media-src 'self' blob:", "base-uri 'none'", "form-action 'none'", "frame-src 'none'", "object-src 'none'",
].join("; ");

rmSync(out, { recursive: true, force: true });
mkdirSync(out, { recursive: true });
const workers = globSync("src/**/*.worker.ts", { cwd: root });
await build({
  absWorkingDir: root,
  entryPoints: [{ in: "src/main.tsx", out: "main" }, ...workers.map(w => ({ in: w, out: `workers/${basename(w, ".worker.ts")}` }))],
  outdir: out, bundle: true, splitting: true, format: "esm", platform: "browser", target: "chrome111", minify: true, legalComments: "linked",
  jsx: "automatic", jsxImportSource: "preact", external: ["/assets/*"], logLevel: "warning",
});
if (existsSync(join(root, "assets"))) cpSync(join(root, "assets"), join(out, "assets"), { recursive: true, filter: f => !basename(f).startsWith(".") });
writeFileSync(join(out, "policy.txt"), policy);
writeFileSync(join(out, "index.html"), `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta http-equiv="Content-Security-Policy" content="${policy}">
<meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, viewport-fit=cover">
<title>Novrin Clan Keep</title>
${existsSync(join(out, "main.css")) ? '<link rel="stylesheet" href="/main.css">\n' : ""}<script type="module" src="/main.js"></script>
</head>
<body><div id="page"></div></body>
</html>
`);
console.log("dist/web/index.html");
