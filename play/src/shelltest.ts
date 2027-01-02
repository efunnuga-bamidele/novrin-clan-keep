import type { SelfTestResult, Shell } from "./shell.ts";

/** True: passed, and `fine` is a number worth reading. A text says what was wrong. 30 seconds, unless it says more. */
export type Check = [name: string, run: () => Promise<true | string | { fine: string }>, seconds?: number];

/** What every build must be able to do with its shell, and the page's own checks after it. */
export async function shellTest(shell: Shell, more: Check[] = []): Promise<SelfTestResult> {
  const fails = (p: Promise<unknown>) => p.then(() => "it was allowed", () => true as const);
  const name = "test-self.json";
  const checks: Check[] = [
    ["writes and reads", async () => {
      const text = JSON.stringify({ village: "Ä 村 🏰", at: Date.now() });
      await shell.write(name, "old");
      await shell.write(name, text);
      return await shell.read(name) === text || "another text came back";
    }],
    ["writes and reads 5 MB", async () => {
      const text = "0123456789".repeat(524288);
      await shell.write(name, text);
      return await shell.read(name) === text || "another text came back";
    }],
    ["lists", async () => (await shell.list()).includes(name) || "the file is missing"],
    ["a missing file is null", async () => await shell.read("not-there.json") === null || "something came back"],
    ["sets a file aside", async () => {
      await shell.write(name, "broken");
      const kept = await shell.setAside(name);
      if (!kept || kept === name) return `the new name is ${kept}`;
      return await shell.read(name) === null && await shell.read(kept) === "broken" || "the file is not where it should be";
    }],
    ["refuses names that are not plain", async () => {
      for (const bad of ["", "../x", "a/b", "a\\b", ".hidden", "c:x", "nul", "x.", "a\nb"]) if (await fails(shell.write(bad, "x")) !== true) return `${JSON.stringify(bad)} was allowed`;
      return true;
    }],
    ["refuses more than 20 MB", () => fails(shell.write(name, "x".repeat(20 * 1024 * 1024 + 1)))],
    ["blocks the internet", () => fails(fetch("https://example.com/", { mode: "no-cors" }))],
    ["blocks code made from text", async () => { try { new Function("return 1")(); return "it ran"; } catch { return true; } }],
    ["reads its own files", async () => (await fetch("/index.html")).ok || "no answer"],
    ["a worker runs, without the internet", () => new Promise(resolve => {
      const w = new Worker("/workers/echo.js", { type: "module" });
      w.onmessage = e => { w.terminate(); resolve(e.data.echo === 7 && e.data.outside === "blocked" || JSON.stringify(e.data)); };
      w.onerror = e => resolve(`it did not start ${e.message ?? ""}`);
      w.postMessage(7);
    })],
    ["knows the version", async () => /^\d+\.\d+\.\d+$/.test(shell.version) || shell.version],
    ["removes only files of tests", async () => {
      await shell.write(name, "x");
      await shell.remove(name);
      if (await shell.read(name) !== null) return "it is still there";
      for (const bad of ["village.json", "self-test.json", "../test-x"]) if (await fails(shell.remove(bad)) !== true) return `${bad} was allowed`;
      return true;
    }],
    ...more,
    ["no file of a test is left", async () => {
      const ours = async () => (await shell.list()).filter(n => n.startsWith("test-"));
      for (const n of await ours()) await shell.remove(n);
      return (await ours()).length === 0 || `${await ours()}`;
    }],
  ];
  const lines: string[] = [];
  let ok = true;
  for (const [what, run, seconds = 30] of checks) {
    const result = await Promise.race([run(), new Promise<string>(r => setTimeout(r, seconds * 1000, `no answer in ${seconds} s`))]).catch(e => String(e));
    if (typeof result === "string") ok = false;
    lines.push(typeof result !== "string" ? `ok    ${what}${result === true ? "" : `: ${result.fine}`}` : `FAIL  ${what}: ${result}`);
  }
  return { ok, lines };
}
