// Copies the saved place, adds the bot and the log, and swaps in the scripts from src/.
// The real place is not touched. Usage: node tools/balance/make-test-place.mjs <output.rbxlx> [DaySeconds=40 ...]
import { copyFileSync, readdirSync, readFileSync, statSync, writeFileSync } from "node:fs";
import { basename, dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const root = join(here, "../..");
const output = process.argv[2];
if (!output) throw new Error("Give the path of the test place to write");
const wrap = (code) => `<![CDATA[${code.replaceAll("\r\n", "\n").replaceAll("]]>", "]]]]><![CDATA[>")}]]>`;

const sources = new Map();
(function collect(path) {
  if (statSync(path).isDirectory()) return readdirSync(path).forEach((child) => collect(join(path, child)));
  const match = basename(path).match(/^(.*?)(?:\.(?:server|client))?\.luau$/);
  if (match) sources.set(match[1], readFileSync(path, "utf8"));
})(join(root, "src"));
for (const change of process.argv.slice(3).filter((word) => word.includes("="))) {
  const [name, value] = change.split("=");
  const line = new RegExp(`^Config\\.${name} = [\\d.]+`, "m");
  if (!line.test(sources.get("Config"))) throw new Error(`No number called Config.${name}`);
  sources.set("Config", sources.get("Config").replace(line, `Config.${name} = ${value}`));
}
// A fall is written down but does not end the run, so its whole length can be measured
const lost = "return #State.alivePlayers() == 0";
if (!sources.get("Main").includes(lost)) throw new Error("Main has no everyoneLost check");
sources.set("Main", sources.get("Main").replace(lost, "return false"));

copyFileSync(join(root, "Grimwatch.rbxlx"), output);
let added = 0;
const extra = { Input: ["LocalScript", "TestBot", "Bot.client.luau"], Main: ["Script", "TestLog", "Log.server.luau"] };
// "fights" as an extra word: only repeated fights, see Trial.server.luau
if (process.argv.includes("fights")) extra.State = ["Script", "Trial", "Trial.server.luau"];
const text = readFileSync(output, "utf8").replace(
  /<Item class="(?:Script|LocalScript|ModuleScript)"[^>]*>\s*<Properties>[\s\S]*?<\/Properties>/g,
  (item) => {
    const name = item.match(/<string name="Name">([^<]*)<\/string>/)?.[1];
    if (!sources.has(name)) return item;
    const code = wrap(sources.get(name));
    let next = item.replace(/<ProtectedString name="Source">[\s\S]*?<\/ProtectedString>/, () => `<ProtectedString name="Source">${code}</ProtectedString>`);
    if (extra[name]) {
      const [type, title, file] = extra[name];
      added += 1;
      next = `<Item class="${type}" referent="RBXTEST${title}"><Properties><string name="Name">${title}</string><ProtectedString name="Source">${wrap(readFileSync(join(here, file), "utf8"))}</ProtectedString></Properties></Item>\n${next}`;
    }
    return next;
  },
);
if (added !== Object.keys(extra).length) throw new Error("Could not add the bot and the log");
writeFileSync(output, text);
console.log(`Wrote ${output}`);
