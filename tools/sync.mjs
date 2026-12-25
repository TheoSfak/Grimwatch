// Copies the scripts in src/ into the saved place, leaving the map and settings alone.
// Save and close the place in Studio first, then: node tools/sync.mjs
import { readdirSync, readFileSync, statSync, writeFileSync } from "node:fs";
import { basename, dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const place = join(root, "Grimwatch.rbxlx");
const sources = new Map();

(function collect(path) {
  if (statSync(path).isDirectory()) return readdirSync(path).forEach((child) => collect(join(path, child)));
  const match = basename(path).match(/^(.*?)(?:\.(?:server|client))?\.luau$/);
  if (!match) return;
  if (sources.has(match[1])) throw new Error(`Two scripts are named ${match[1]}`);
  sources.set(match[1], readFileSync(path, "utf8").replaceAll("\r\n", "\n"));
})(join(root, "src"));

const done = new Set();
let changed = 0;
const text = readFileSync(place, "utf8").replace(
  /<Item class="(?:Script|LocalScript|ModuleScript)"[^>]*>\s*<Properties>[\s\S]*?<\/Properties>/g,
  (item) => {
    const name = item.match(/<string name="Name">([^<]*)<\/string>/)?.[1];
    if (!sources.has(name)) return item;
    done.add(name);
    const code = sources.get(name).replaceAll("]]>", "]]]]><![CDATA[>");
    const next = item.replace(
      /<ProtectedString name="Source">[\s\S]*?<\/ProtectedString>/,
      () => `<ProtectedString name="Source"><![CDATA[${code}]]></ProtectedString>`,
    );
    if (next !== item) changed += 1;
    return next;
  },
);
const missing = [...sources.keys()].filter((name) => !done.has(name));
if (missing.length) throw new Error(`Not in the place yet: ${missing.join(", ")}`);
writeFileSync(place, text);
console.log(`Checked ${done.size} scripts, updated ${changed}`);
