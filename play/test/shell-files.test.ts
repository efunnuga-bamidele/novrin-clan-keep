import assert from "node:assert/strict";
import { mkdtempSync, readFileSync, readdirSync, rmSync, writeFileSync } from "node:fs";
import { createRequire } from "node:module";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { Saved } from "../src/core/Saved.ts";
import { afterEach, beforeEach, test } from "node:test";

const require = createRequire(import.meta.url);
const { LIMIT, openFolder } = require("../desktop/src/files.js");

let dir = "";
beforeEach(() => { dir = mkdtempSync(join(tmpdir(), "clankeep-files-")); });
afterEach(() => rmSync(dir, { recursive: true }));

test("a file comes back as written and leaves nothing beside it", async () => {
  const f = openFolder(join(dir, "keep"));
  assert.deepEqual(await f.list(), []);
  await f.write("village.json", "one");
  await f.write("village.json", "Ä 村 🏰");
  assert.equal(await f.read("village.json"), "Ä 村 🏰");
  assert.deepEqual(readdirSync(join(dir, "keep")), ["village.json"]);
  assert.equal(await f.read("other.json"), null);
});

test("the old file stays when the new one cannot be written", async () => {
  const f = openFolder(dir);
  await f.write("village.json", "old");
  await assert.rejects(f.write("village.json", "x".repeat(LIMIT + 1)), /20 MB/);
  assert.equal(await f.read("village.json"), "old");
  assert.deepEqual(readdirSync(dir), ["village.json"]);
});

test("writes asked at once end with the last one", async () => {
  const f = openFolder(dir);
  for (let i = 0; i < 20; i++) void f.write("village.json", `${i}`);
  await f.settled();
  assert.equal(readFileSync(join(dir, "village.json"), "utf8"), "19");
});

test("only plain names", async () => {
  const f = openFolder(dir);
  for (const bad of ["", ".", "..", "../x", "a/b", "a\\b", ".new-x", "c:x", "NUL", "com1.json", "x.", "x ", "a\nb", "ä", "x".repeat(101), 7]) {
    for (const what of ["read", "write", "setAside"]) await assert.rejects(f[what](bad, "x"), /plain/, `${what} ${JSON.stringify(bad)}`);
  }
});

test("a broken file is kept aside, and bytes that are no text are an error", async () => {
  const f = openFolder(dir);
  writeFileSync(join(dir, "village.json"), Buffer.from([0xff, 0xfe, 0x00]));
  await assert.rejects(f.read("village.json"));
  const kept = await f.setAside("village.json");
  assert.match(kept, /^village-aside-\d{17}\.json$/);
  assert.deepEqual(await f.list(), [kept]);
  assert.equal(await f.setAside("village.json"), null);
});

test("only files of tests can be removed", async () => {
  const f = openFolder(dir);
  for (const name of ["village.json", "test-1-village.json", "contest-1.json"]) await f.write(name, "x");
  await f.remove("test-1-village.json");
  await f.remove("test-not-there.json");
  for (const bad of ["village.json", "contest-1.json", "Test-1.json"]) await assert.rejects(f.remove(bad), /test/, bad);
  for (const bad of ["test-/../village.json", "test-\\x", "../test-x", ".new-test-x"]) await assert.rejects(f.remove(bad), /plain/, bad);
  assert.deepEqual(await f.list(), ["contest-1.json", "village.json"]);
});

test("the village for the pictures can be opened", () => {
  const { realm, settings } = Saved.carried(readFileSync(join(import.meta.dirname, "demo/demo/village.json"), "utf8"));
  assert.ok(realm.base.buildings.length > 50 && realm.army.canFight && realm.nextVillage && realm.raid === undefined && settings?.hasSeenLesson);
});

test("the page, the Windows app and its lock file have one version", () => {
  const version = (f: string) => JSON.parse(readFileSync(join(import.meta.dirname, "..", f), "utf8")).version;
  assert.equal(version("desktop/package.json"), version("package.json"));
  assert.equal(version("desktop/package-lock.json"), version("package.json"));
});

test("a file that a virus scanner holds for a moment is read all the same", async () => {
  const fs = require("node:fs/promises"), { open } = fs, f = openFolder(dir);
  await f.write("village.json", "one");
  let tries = 0;
  try {
    for (const code of ["EPERM", "EACCES", "EBUSY"]) {
      tries = 0;
      fs.open = (...a: unknown[]) => ++tries < 3 ? Promise.reject(Object.assign(new Error(code), { code })) : open(...a);
      assert.equal(await f.read("village.json"), "one");
      assert.equal(tries, 3);
    }
    tries = 0;
    fs.open = () => { tries++; return Promise.reject(Object.assign(new Error("EIO"), { code: "EIO" })); };
    await assert.rejects(f.read("village.json"), /EIO/);
    assert.equal(tries, 1);
  } finally { fs.open = open; }
});
