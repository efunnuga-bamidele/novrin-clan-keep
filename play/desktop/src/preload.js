// What the page sees of the app: one call. Answers and events come back as on Android, see play/src/shell.ts.
"use strict";
const { contextBridge, ipcRenderer } = require("electron");

contextBridge.exposeInMainWorld("novrinShell", {
  call: (id, method, name, text) => { ipcRenderer.send("call", Number(id), String(method), String(name), String(text)); },
});
