// Packs src/ into a Roblox place file: node tools/build.mjs [output.rbxlx]
// Only needed to create a fresh place. Day-to-day edits are made in Studio and src/ together.
import { readdirSync, readFileSync, statSync, writeFileSync } from "node:fs";
import { basename, dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const output = process.argv[2] ?? join(root, "Grimwatch.rbxlx");
const services = new Set(["ReplicatedStorage", "ServerScriptService", "StarterPlayer"]);
const special = new Set(["StarterPlayerScripts", "StarterCharacterScripts"]);
let nextId = 0;
let scripts = 0;

const escape = (text) => text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");

function item(className, name, body = "", source) {
  const code =
    source === undefined
      ? ""
      : `<ProtectedString name="Source"><![CDATA[${source.replaceAll("]]>", "]]]]><![CDATA[>")}]]></ProtectedString>`;
  return `<Item class="${className}" referent="RBX${nextId++}"><Properties><string name="Name">${escape(name)}</string>${code}</Properties>${body}</Item>\n`;
}

function convert(path) {
  const name = basename(path);
  if (statSync(path).isDirectory()) {
    const body = readdirSync(path).sort().map((child) => convert(join(path, child))).join("");
    return item(services.has(name) || special.has(name) ? name : "Folder", name, body);
  }
  const match = name.match(/^(.*?)(?:\.(server|client))?\.luau$/);
  if (!match) return "";
  scripts += 1;
  const className = { server: "Script", client: "LocalScript" }[match[2]] ?? "ModuleScript";
  return item(className, match[1], "", readFileSync(path, "utf8").replaceAll("\r\n", "\n"));
}

const source = join(root, "src");
const body = readdirSync(source).sort().map((name) => convert(join(source, name))).join("");
writeFileSync(output, `<roblox version="4">\n${body}</roblox>\n`);
console.log(`Wrote ${output} with ${scripts} scripts`);
