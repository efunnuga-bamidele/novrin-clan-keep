/** What the page may ask of the app around it: Electron on Windows (`desktop/`), a WebView on Android (`android/`).
 *  Everything goes through one call with a name and a text, so that both shells offer exactly the same. */

export interface Insets { top: number; right: number; bottom: number; left: number }
export interface ImportedFile { name: string; text: string }

/** What the shell tells the page. The page sets the ones it wants to hear. */
export interface ShellEvents {
  /** Android's back button. True: the page has used it. Otherwise the app goes to the background. */
  back?: () => boolean;
  /** The app can no longer be seen. On Android this is the last sure moment to save. */
  paused?: () => void;
  resumed?: () => void;
  /** The window is closing (Windows only). The shell waits at most 2 seconds for the promise. */
  closing?: () => void | Promise<void>;
  /** The app is in front, or no longer. */
  front?: (inFront: boolean) => void;
  insets?: (insets: Insets) => void;
}

export interface Shell {
  readonly kind: "desktop" | "android";
  readonly version: string;
  /** A build or a run for tests. Only then there are `remove` and `window.demo`. */
  readonly isTest: boolean;
  /** What covers the edges of the page (bars, cameras), in points. Also in CSS: `var(--inset-top)` and so on. */
  readonly insets: Insets;
  readonly inFront: boolean;
  readonly on: ShellEvents;
  /** Names are plain: letters, digits, `.`, `-`, `_` and spaces, beginning with a letter or a digit. Null: no such file. */
  read(name: string): Promise<string | null>;
  /** Written whole and forced to the disk; the old file stays until the new one is there. At most 20 MB. */
  write(name: string, text: string): Promise<void>;
  list(): Promise<string[]>;
  /** Keeps a file that cannot be read under another name, which is the answer. Null: no such file. */
  setAside(name: string): Promise<string | null>;
  /** Only names that begin with `test-`. */
  remove(name: string): Promise<void>;
  /** The system's own dialog. False: the user chose none. */
  exportFile(suggestedName: string, text: string): Promise<boolean>;
  importFile(): Promise<ImportedFile | null>;
  /** True: it was in full screen. Always false on Android. */
  leaveFullScreen(): Promise<boolean>;
}

export interface SelfTestResult { ok: boolean; lines: string[] }

/** `call` of a shell and the way back. Both shells put this at `window.novrinShell`. */
interface Bridge { call(id: number, method: string, name: string, text: string): void }

declare global {
  interface Window {
    novrinShell?: Bridge;
    /** The shell answers a call. */
    novrinAnswer?: (id: number, ok: boolean, value: unknown) => void;
    /** The shell tells something. Only `back` answers. */
    novrinEvent?: (event: string, value?: unknown) => boolean;
    /** Runs the page's own test; the shells' tests call it. */
    selfTest?: () => Promise<SelfTestResult>;
    /** For tests: what is wrong with the size of the field, or nothing; and the place of the land in the middle. */
    /** In tests only: shows a made-up village in one of its states. It answers when everything is drawn; then `demoSaid` is there too. */
    demo?: (name: string) => Promise<string>;
    demoSaid?: string | null;
    misfit?: () => string;
    middle?: () => [number, number];
  }
}

interface Info { kind: Shell["kind"]; version: string; insets: Insets; inFront: boolean; isTest: boolean; letters?: number }

export async function openShell(): Promise<Shell> {
  const bridge = window.novrinShell;
  if (!bridge) throw new Error("This page runs only inside the app");
  const waiting = new Map<number, { resolve: (value: any) => void; reject: (error: Error) => void }>();
  let last = 0;
  const ask = <T>(method: string, name = "", text = "") => new Promise<T>((resolve, reject) => {
    const id = ++last;
    waiting.set(id, { resolve, reject });
    bridge.call(id, method, name, text);
  });
  window.novrinAnswer = (id, ok, value) => {
    const w = waiting.get(id);
    waiting.delete(id);
    if (ok) w?.resolve(value); else w?.reject(new Error(String(value)));
  };

  const on: ShellEvents = {};
  let insets: Insets = { top: 0, right: 0, bottom: 0, left: 0 }, inFront = true;
  // Android tells the size of the system's letters. `Shell.tsx` reads it from `1rem`, as on Windows, and makes `--letters` of it.
  const setLetters = (letters: number) => { document.documentElement.style.fontSize = `${16 * letters}px`; };
  const setInsets = (value: Insets) => {
    insets = value;
    for (const side of ["top", "right", "bottom", "left"] as const) document.documentElement.style.setProperty(`--inset-${side}`, `${value[side]}px`);
  };
  // Set before the first question, so that nothing told meanwhile is lost.
  window.novrinEvent = (event, value) => {
    switch (event) {
      case "back": return on.back?.() ?? false;
      case "paused": on.paused?.(); break;
      case "resumed": on.resumed?.(); break;
      case "front": inFront = value as boolean; on.front?.(inFront); break;
      case "insets": setInsets(value as Insets); on.insets?.(insets); break;
      case "letters": setLetters(value as number); break;
      case "closing": void Promise.resolve().then(() => on.closing?.()).catch(() => {}).then(() => ask("closed")); break;
    }
    return false;
  };
  const info = await ask<Info>("info");
  setInsets(info.insets);
  inFront = info.inFront;
  if (info.letters) setLetters(info.letters);

  return {
    kind: info.kind, version: info.version, isTest: info.isTest, on,
    get insets() { return insets; },
    get inFront() { return inFront; },
    read: name => ask("read", name),
    write: (name, text) => ask("write", name, text),
    list: () => ask("list"),
    setAside: name => ask("setAside", name),
    remove: name => ask("remove", name),
    exportFile: (name, text) => ask("export", name, text),
    importFile: () => ask("import"),
    leaveFullScreen: () => ask("leaveFullScreen"),
  };
}
