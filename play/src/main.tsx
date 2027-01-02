// A small page that proves the shells. The game takes its place.
import "pixi.js/unsafe-eval";
import { Application, Graphics } from "pixi.js";
import { render } from "preact";
import "./page.css";
import { openShell, type Shell } from "./shell.ts";
import { shellTest } from "./shelltest.ts";

const shell: Shell = await openShell();
const field = new Application();
await field.init({ preference: "webgl", resizeTo: window, background: 0x14707a, antialias: true });
field.canvas.id = "field";
document.body.prepend(field.canvas);
field.stage.addChild(new Graphics().circle(240, 260, 90).fill(0x9ad552).rect(205, 200, 70, 80).fill(0xffe6a0));
render(<main><h1>Novrin Clan Keep {shell.version}</h1><p>{shell.kind}</p></main>, document.getElementById("page")!);

window.selfTest = () => shellTest(shell, [
  ["draws with WebGL", async () => {
    field.render();
    const gl = (field.renderer as unknown as { gl: WebGL2RenderingContext }).gl, p = new Uint8Array(4), scale = field.canvas.width / field.screen.width;
    gl.readPixels(Math.round(240 * scale), field.canvas.height - Math.round(240 * scale), 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, p);
    return p[0]! > 240 && p[1]! > 220 && p[2]! > 140 && p[2]! < 180 || `the pixel is ${p}`;
  }],
]);
