// The page's files: one folder, plain names, each written whole. Knows nothing of Electron, so that Node can test it.
"use strict";
const fs = require("node:fs/promises");
const path = require("node:path");

const LIMIT = 20 * 1024 * 1024;
const PLAIN = /^[A-Za-z0-9][A-Za-z0-9._ -]{0,99}$/;
const DEVICE = /^(con|prn|aux|nul|com\d|lpt\d)(\.|$)/i;

function plain(name) {
  if (typeof name !== "string" || !PLAIN.test(name) || /[. ]$/.test(name) || DEVICE.test(name)) throw new Error("Not a plain file name");
  return name;
}

/** Windows refuses for a moment while a virus scanner holds the file. */
async function patiently(work) {
  for (let wait = 20; ; wait *= 2) {
    try { return await work(); } catch (e) {
      if (!["EPERM", "EACCES", "EBUSY"].includes(e.code) || wait > 700) throw e;
      await new Promise(r => setTimeout(r, wait));
    }
  }
}

const replace = (from, to) => patiently(() => fs.rename(from, to));

/** Writes beside the file, forces it to the disk and only then puts it in the place of the old one. */
async function writeWhole(file, text) {
  const bytes = Buffer.from(text, "utf8");
  if (bytes.length > LIMIT) throw new Error("More than 20 MB");
  const fresh = path.join(path.dirname(file), `.new-${path.basename(file)}`);
  try {
    const f = await fs.open(fresh, "w");
    try { await f.writeFile(bytes); await f.sync(); } finally { await f.close(); }
    await replace(fresh, file);
  } catch (e) { await fs.rm(fresh, { force: true }).catch(() => {}); throw e; }
  if (process.platform !== "win32") { const d = await fs.open(path.dirname(file)); try { await d.sync(); } finally { await d.close(); } }
}

/** Null when there is none. Bytes that are no text are an error, never a text with holes. */
const readWhole = file => patiently(() => readOnce(file));
async function readOnce(file) {
  let f;
  try { f = await fs.open(file); } catch (e) { if (e.code === "ENOENT") return null; throw e; }
  try {
    if ((await f.stat()).size > LIMIT) throw new Error("More than 20 MB");
    return new TextDecoder("utf-8", { fatal: true, ignoreBOM: true }).decode(await f.readFile());
  } finally { await f.close(); }
}

/** One after the other, in the order the page asked. */
function openFolder(folder) {
  let before = Promise.resolve();
  const inTurn = work => { const now = before.then(work); before = now.catch(() => {}); return now; };
  const at = name => path.join(folder, plain(name));
  return {
    read: name => inTurn(() => readWhole(at(name))),
    write: (name, text) => inTurn(async () => { const file = at(name); await fs.mkdir(folder, { recursive: true }); await writeWhole(file, text); }),
    list: () => inTurn(async () => {
      const all = await fs.readdir(folder, { withFileTypes: true }).catch(e => { if (e.code === "ENOENT") return []; throw e; });
      return all.filter(e => e.isFile() && PLAIN.test(e.name)).map(e => e.name).sort();
    }),
    setAside: name => inTurn(async () => {
      const file = at(name), { name: stem, ext } = path.parse(name), when = new Date().toISOString().replace(/\D/g, "").slice(0, 17);
      const kept = `${stem.slice(0, 60)}-aside-${when}${ext.slice(0, 20)}`;
      try { await replace(file, path.join(folder, kept)); } catch (e) { if (e.code === "ENOENT") return null; throw e; }
      return kept;
    }),
    /** Only what a test wrote. What the player has is never deleted. */
    remove: name => inTurn(async () => {
      const file = at(name);
      if (!name.startsWith("test-")) throw new Error("Not a file of a test");
      await fs.rm(file, { force: true });
    }),
    /** Everything asked until now is on the disk. */
    settled: () => before,
  };
}

module.exports = { LIMIT, openFolder, plain, readWhole, writeWhole };
