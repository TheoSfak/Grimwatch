// Plays whole runs with numbers only, so that a change of balance can be tried in seconds.
// The speeds in measured.json come from the bot in the real game (Bot.client.luau).
// Usage: node tools/balance/simulate.mjs [players=1] [runs=300] [show=1] [until=100] [RaidPerPlayer=4] [Beacon.Levels.4.Fed=1500] [cost.Chest2.IronBar=4]
// A run has no last night, so it is played until night "until". House loot comes from Houses.luau
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const speed = JSON.parse(readFileSync(join(here, "measured.json"), "utf8"));

// Config.luau is plain tables, so a few replacements make JavaScript of it. Lists stay 1-based, as in Luau
function readTables(file, isTable) {
  const text = readFileSync(join(here, "../../src", file), "utf8").replace(/--.*$/gm, "");
  const Config = {};
  const tokens = text.match(/"[^"]*"|[A-Za-z_][\w.]*|-?\d+(?:\.\d+)?|[{}[\]=,()]/g);
  let at = 0;
  const next = () => tokens[at++];
  function value() {
    const token = next();
    if (token === "{") {
      const table = {};
      let index = 1;
      while (tokens[at] !== "}") {
        if (tokens[at] === "[") {
          next();
          const key = value();
          at += 2;
          table[key] = value();
        } else if (tokens[at + 1] === "=") {
          const key = next();
          next();
          table[key] = value();
        } else table[index++] = value();
        if (tokens[at] === ",") next();
      }
      next();
      return table;
    }
    if (token.startsWith("Color3")) {
      while (next() !== ")");
      return null;
    }
    if (token[0] === '"') return token.slice(1, -1);
    if (token === "true" || token === "false") return token === "true";
    return Number(token);
  }
  while (at < tokens.length) {
    const token = next();
    if (isTable.test(token) && tokens[at] === "=") {
      next();
      Config[token.replace(/^Config\./, "")] = value();
    }
  }
  return Config;
}

const Config = readTables("ReplicatedStorage/Config.luau", /^Config\./);
const { COMMON, CHEST } = readTables("ServerScriptService/Game/Houses.luau", /^(COMMON|CHEST)$/);
const options = { players: 1, runs: 300, show: 0, until: 100 };
for (const word of process.argv.slice(2)) {
  const [name, text] = word.split("=");
  if (name in options) options[name] = Number(text);
  else if (name.startsWith("cost.")) {
    const [, id, item] = name.split(".");
    const recipe = Object.values(Config.Recipes).find((one) => one.Id === id);
    (item === "Level" ? recipe : recipe.Cost)[item] = Number(text);
  } else {
    const path = name.split(".");
    const last = path.pop();
    const table = path.reduce((found, key) => found?.[key], Config);
    if (table?.[last] === undefined) throw new Error(`No number called ${name}`);
    table[last] = Number(text);
  }
}
const recipes = Object.fromEntries(Object.values(Config.Recipes).map((recipe) => [recipe.Id, recipe]));
const levels = Config.Beacon.Levels;
const extra = options.players - 1;
const teamNeed = Math.min(1 + Config.Beacon.TeamNeed * extra, Config.Beacon.TeamNeedMax);

let seed = 1;
const random = () => ((seed = (seed * 48271) % 2147483647) / 2147483647);
const around = (spread) => Math.exp((random() + random() + random() - 1.5) * 1.15 * spread);

// The same order as the bot
const WISHES = [
  ["Fire", 2], ["Table", 2], ["Sword"], ["BedStraw"], ["Chest1"], ["Satchel2"], ["BedWood"], ["Axe2"], ["Legs1"], ["Head1"], ["Feet1"], ["Hands1"], ["Table", 3],
  ["Fire", 3], ["BedGood"], ["Satchel3"], ["FarmPlot", 2], ["CookPot"],
  ["Pickaxe"], ["Head2"], ["Fire", 4], ["Hands2"], ["Feet2"], ["Table", 4], ["Chest2"], ["Legs2"], ["Sword2"], ["BedRoyal"],
  ["Mine", 1], ["Fire", 5], ["Table", 5], ["Chest3"], ["Legs3"], ["Head3"], ["Fire", 6], ["Hands3"], ["Feet3"], ["Mine", 2], ["Sword3"],
];

// Where things are: { from, to, amount } rings, as in Resources.luau
const ring = (from, to, amount) => ({ from, to, amount, left: amount });
function world() {
  // Trees stand in rings (Config.Trees), cut here into narrow ones
  const trees = [];
  for (const wood of Object.values(Config.Trees)) {
    for (let from = wood[1]; from < wood[2]; from += 25) {
      const to = Math.min(from + 25, wood[2]);
      trees.push(ring(from, to, wood[3] * (to ** 2 - from ** 2) / (wood[2] ** 2 - wood[1] ** 2)));
    }
  }
  const rocks = (kind) => Object.values(Config.Rocks).filter((rock) => rock[1] === kind).map((rock) => ring(rock[2], rock[3], rock[4]));
  return {
    Log: trees,
    Iron: rocks("Iron"),
    Coal: rocks("Coal"),
    Copper: rocks("Copper"),
    Gold: rocks("Gold"),
    Chest: [ring(105, 115, 2), ring(270, 335, 2), ring(435, 450, 3), ring(570, 585, 6)],
    House: Object.values(Config.Houses).flatMap((info) => Array.from({ length: info[3] }, () => ({ from: info[1], to: info[2], tier: info[4], left: 1, searched: 0 }))),
  };
}

function play() {
  const land = world();
  const run = { night: 0, time: 0, fed: 0, fire: 1, table: 1, cycle: 0, strikes: 0, stock: { Log: 0, Coal: 0, Iron: 0, Copper: 0, Gold: 0, IronBar: 0, CopperBar: 0, GoldBar: 0, Pelt: 0, Sigil: 0 } };
  const built = {}, when = {}, raids = [], perDawn = [];
  const team = Array.from({ length: options.players }, () => ({ own: {}, health: 100, bandages: 1, cap: Config.SatchelTiers[1] }));
  const home = new Set();
  let logs = Config.LogsPerTree, campsBack = 0, idle = 0, damageTaken = 1, lost = null, meals = 0;

  const note = (name) => (when[name] ??= { time: run.time / 60, night: run.night });
  const light = () => levels[run.fire].SafeRadius;
  const done = (player, [id, amount = 1]) =>
    id === "Fire" ? run.fire >= amount : id === "Table" ? run.table >= amount : recipes[id].Kind === "Gear" ? player.own[id] : (built[id] ?? 0) >= amount;
  const wishOf = (player) => WISHES.find((wish) => !done(player, wish)) ?? ["Fire", 7];
  const priceOf = ([id, amount]) => (id === "Fire" ? {} : id === "Table" ? Config.TableUpgrades[amount] : recipes[id].Cost);
  // Bars that are missing count as the ore and coal that go into them
  const costOf = (wish) => {
    const raw = { ...priceOf(wish) };
    for (const ore of ["Iron", "Copper", "Gold"]) {
      const open = Math.max((raw[`${ore}Bar`] ?? 0) - run.stock[`${ore}Bar`], 0);
      delete raw[`${ore}Bar`];
      if (open > 0) (raw[ore] = (raw[ore] ?? 0) + open * Config.Smithy.Ore), (raw.Coal = (raw.Coal ?? 0) + open * Config.Smithy.Coal);
    }
    return raw;
  };
  const weapon = (player) => (player.own.Sword3 ? Config.Weapons.Sword3 : player.own.Sword2 ? Config.Weapons.Sword2 : player.own.Sword ? Config.Weapons.Sword : Config.Weapons.Axe);
  const SLOTS = Object.values(Config.Armour.Slots);
  const kindOf = (player, slot) => [3, 2, 1].find((kind) => player.own[slot + kind]) ?? 0;
  const armour = (player) => damageTaken * (1 - SLOTS.reduce((sum, slot) => sum + (Config.Armour.Guard[slot][kindOf(player, slot)] ?? 0), 0));
  const gloves = (player) => Config.Armour.Swing[kindOf(player, "Hands")] ?? 1;
  const setOf = (player) => Math.min(...SLOTS.map((slot) => kindOf(player, slot)));
  const tier = () => Math.floor(run.night / Config.Harder.Every);
  function noteSets() {
    for (const kind of [1, 2, 3]) if (team.every((player) => setOf(player) >= kind)) note(["LEATHER SET", "IRON SET", "SUNGUARD SET"][kind - 1]);
  }

  function feed(fuel) {
    run.fed += fuel / teamNeed;
    while (levels[run.fire + 1] && run.fed >= levels[run.fire + 1].Fed) {
      run.fire += 1;
      note(`Fire ${run.fire}`);
      if (run.fire === 2) logs += 1; // Heavy Cleave
      if (run.fire === 3) damageTaken = 0.75; // Iron Blood
    }
  }

  // Pays for every wish that the stockpile can pay now
  function craft(player) {
    let seconds = 0;
    for (;;) {
      const wish = wishOf(player);
      const cost = costOf(wish);
      if ((recipes[wish[0]]?.Level ?? 0) > run.table) throw new Error(wish[0] + " comes before its table level");
      if (wish[0] === "Fire" || Object.entries(cost).some(([item, amount]) => run.stock[item] < amount)) return seconds;
      // Melts what is missing, with somebody at the bellows and the hammer
      const price = priceOf(wish);
      for (const ore of ["Iron", "Copper", "Gold"]) {
        const bar = `${ore}Bar`;
        const open = Math.max((price[bar] ?? 0) - run.stock[bar], 0);
        if (open === 0) continue;
        run.stock[ore] -= open * Config.Smithy.Ore;
        run.stock.Coal -= open * Config.Smithy.Coal;
        run.strikes += open;
        const free = Math.floor(run.strikes / Config.Smithy.Strikes);
        run.strikes -= free * Config.Smithy.Strikes;
        run.stock[bar] += open + free;
        seconds += speed.craftSeconds + open * speed.barSeconds;
      }
      for (const [item, amount] of Object.entries(price)) run.stock[item] -= amount;
      seconds += speed.craftSeconds;
      const [id, amount] = wish;
      if (id === "Table") run.table = amount;
      else if (recipes[id].Kind === "Gear") {
        player.own[id] = true;
        if (id === "Satchel2") player.cap = Config.SatchelTiers[2];
        if (id === "Satchel3") player.cap = Config.SatchelTiers[3];
      } else built[id] = (built[id] ?? 0) + 1;
      noteSets();
      if (recipes[id]?.Kind === "Gear" ? team.every((friend) => friend.own[id]) : true) note(id === "Table" ? `Table ${amount}` : `${id}${amount > 1 ? ` ${amount}` : ""}`);
    }
  }

  // The nearest ring inside reach that still has this. Returns the distance from home
  function find(kind, reach) {
    for (const place of land[kind]) {
      if (place.left >= 1 && place.from < reach - 4) return place;
    }
    return null;
  }

  // Health lost and seconds. Every enemy strikes for as long as it lives, as the bot's fights showed
  function fight(player, kind, amount, tough = 1) {
    const stats = Config.Enemies[kind];
    const arms = weapon(player);
    const each = Math.ceil((stats.Health * tough * (1 + Config.Harder.Health * tier())) / (arms.Enemy * gloves(player))) * arms.Cooldown * speed.swingShare;
    const strikes = ((amount * (amount + 1)) / 2) * ((each + 1) / stats.Cooldown) * speed.hitShare; // 1 second from one to the next
    return { hurt: strikes * stats.Damage * (1 + Config.Harder.Damage * tier()) * armour(player) * around(0.6), seconds: amount * (each + 1) };
  }

  function suffer(player, hurt, what, warned) {
    player.health -= hurt;
    while (player.health < 45 && player.bandages >= 1) {
      player.bandages -= 1;
      player.health += Config.Heal.Bandage.Health;
    }
    if (player.health <= 0) {
      if (!warned) lost ??= { what, night: run.night };
      player.health = 40;
      return true;
    }
    return false;
  }

  // One way out and home again. Returns the seconds it took
  function trip(player, seconds, night) {
    const reach = night ? light() : levels[run.fire].WorldRadius;
    const wish = wishOf(player);
    const cost = costOf(wish);
    const axe = player.own.Axe2 ? Config.Weapons.Axe2 : Config.Weapons.Axe;
    const pick = player.own.Pickaxe ? 1 : 0;
    const hits = (needed) => Math.ceil(needed / axe.Tree) * axe.Cooldown * speed.swingShare;
    const bag = { Log: 0, Coal: 0, Iron: 0, Copper: 0, Gold: 0, Pelt: 0, Sigil: 0 };
    let used = 0, space = player.cap, far = 0;
    const goTo = (distance) => {
      const added = (Math.max(distance - far, 0) * 2) / speed.walk;
      far = Math.max(far, distance);
      return added;
    };
    const late = () => used > seconds - 6;
    const missing = (item) => (cost[item] ?? 0) - run.stock[item] - bag[item];

    if (!night && meals < options.players * 3) {
      const pack = fight(player, "Wolf", 1, 1);
      used += goTo(Math.max(90, light() + 20)) + pack.seconds + speed.wolfSeconds;
      suffer(player, pack.hurt, "Wolf");
      meals += 1;
      bag.Pelt += 1;
      space -= 2;
    }
    // Goblins and orcs cross the way now and then
    for (const [kind, amount, chance] of [["Goblin", 3, run.night >= Config.Goblins.From ? speed.goblinChance : 0], ["Orc", 1, run.night >= Config.Orcs.From ? speed.orcChance : 0]]) {
      if (night || random() > chance) continue;
      const pack = fight(player, kind, amount);
      used += pack.seconds;
      suffer(player, pack.hurt, kind);
      if (kind === "Orc") (bag.Iron += 2), (bag.Copper += 2), (bag.Pelt += 1), (bag.Sigil += random() < 0.3 ? 1 : 0), (space -= 5);
      else (bag.Iron += 0.3), (bag.Coal += 0.6), (space -= 1);
    }
    // An old house on the way: everything in it, while it fits
    const house = !night && space > 3 && player.health > 60 && land.House.find((one) => one.left > 0 && one.from < reach - 4);
    if (house && used < seconds - 40) {
      house.left = 0;
      house.searched = run.night;
      used += goTo(house.from) + speed.houseSeconds;
      const list = COMMON[house.tier];
      const total = Object.values(list).reduce((sum, weight) => sum + weight, 0);
      const get = (item, amount) => {
        if (item === "Bandage" || item === "Medkit") player.bandages = Math.min(player.bandages + amount, 4); // more takes too much room
        else if (item in bag) (bag[item] += amount), (space -= amount);
      };
      for (let roll = 0; roll < 6; roll++) {
        let point = random() * total;
        for (const [item, weight] of Object.entries(list)) if ((point -= weight) <= 0) { get(item, 1); break; }
      }
      for (const [item, amount] of Object.entries(CHEST[house.tier])) get(item, amount);
      const [chance, kind] = Object.values(Config.Armour.Found[house.tier]);
      const slot = SLOTS[Math.floor(random() * SLOTS.length)];
      if (random() < chance) {
        for (let lower = kind; lower > 0; lower--) player.own[slot + lower] = true;
        noteSets();
      }
    }
    if (!night && missing("Sigil") > 0 && run.fire >= 4 && run.night >= campsBack && player.health > 70) {
      const guards = Config.GuardsPerCamp + extra;
      const battle = fight(player, "Oathbroken", guards / options.players, 1);
      used += goTo(445) + battle.seconds;
      suffer(player, battle.hurt, "guards");
      const share = guards / options.players;
      bag.Sigil += share, bag.Iron += share * 2, bag.Coal += share;
      space -= share * 4;
      run.camps = (run.camps ?? 0) + 1 / options.players;
      if (run.camps >= 2) (run.camps = 0), (campsBack = run.night + Config.GuardsReturn + 1);
    }
    while (!night && missing("Pelt") > 0 && space > 1 && !late() && player.health > 50) {
      const pack = fight(player, "Wolf", 1, 1);
      used += goTo(Math.max(90, light() + 20)) + pack.seconds + speed.wolfSeconds;
      suffer(player, pack.hurt, "Wolf");
      bag.Pelt += 1, space -= 1;
    }
    for (const item of ["Gold", "Copper", "Iron", "Coal", "Log"]) {
      const fuel = (item === "Coal" || item === "Log") && wish[0] === "Fire";
      while (space > 0 && !late() && (missing(item) > 0 || fuel || item === "Log")) {
        const chest = item === "Iron" && !night && find("Chest", reach);
        const place = chest || find(item, reach);
        if (!place) break;
        if (item === "Coal" && fuel && place.from > (find("Log", reach)?.from ?? 0) + 60) break;
        used += goTo(place.from + (place.to - place.from) * 0.4);
        place.left -= 1;
        if (chest) {
          used += speed.rockSeconds;
          bag.Iron += 3, bag.Coal += 1.5, space -= 4.5;
          player.bandages = Math.min(player.bandages + 0.5, 4);
        } else if (item === "Log") {
          used += speed.treeSeconds + hits(Config.TreeHits);
          bag.Log += Math.min(logs, space), space -= logs;
        } else {
          used += speed.rockSeconds + hits(3) / (1 + pick);
          const amount = Config.PerRock[item] + pick;
          bag[item] += Math.min(amount, space), space -= amount;
        }
      }
    }
    if (far === 0) return seconds; // nothing to do in reach

    used += speed.homeSeconds;
    // What the table needs is stored, the rest of the wood and coal burns
    for (const item of ["Log", "Coal"]) {
      if ((cost[item] ?? 0) > run.stock[item]) run.stock[item] += bag[item];
      else feed(bag[item] * Config.Fuel[item]);
    }
    for (const item of ["Iron", "Copper", "Gold", "Pelt", "Sigil"]) run.stock[item] += bag[item];
    if (player.bandages < 3 && run.stock.Pelt > (cost.Pelt ?? 0)) (run.stock.Pelt -= 1), (player.bandages += 1);
    return used + craft(player);
  }

  const READY = [
    (player) => player.own.Sword,
    (player) => player.own.Chest1 && player.own.Legs1,
    (player) => player.own.Chest2 && player.own.Sword2,
    (player) => player.own.Chest2 && player.own.Sword2,
  ];
  function rescue(seconds) {
    for (let index = 1; index <= 4; index++) {
      const info = Config.Children[index];
      if (home.has(index) || run.fire < info.Level || !team.every((player) => READY[index - 1](player) && player.health > 75)) continue;
      const far = (info.Radius[1] + info.Radius[2]) / 2;
      const keepers = info.Keepers + Config.KeepersPerFriend * extra;
      let longest = 0;
      for (const player of team) {
        const battle = fight(player, info.Keeper, keepers / options.players, 1);
        longest = Math.max(longest, battle.seconds);
        suffer(player, battle.hurt, info.Keeper);
      }
      home.add(index);
      note(`Child ${index}`);
      return far / speed.walk + longest + 8 + far / (Config.CarrySpeed - 2);
    }
    return 0;
  }

  while (run.night < options.until && run.cycle < 90) {
    run.cycle += 1;
    meals = 0;
    const day = Config.DaySeconds - 15; // home before dark, then the bell
    const away = rescue(day);
    let busiest = away;
    for (const player of team) {
      let clock = away;
      while (clock < day - 12) {
        const took = trip(player, day - clock, false);
        clock += took;
        player.health = Math.min(player.health + took * Config.Player.RegenPerSecond, 100);
      }
      busiest = Math.max(busiest, clock);
    }
    run.time += day;
    const number = run.night + 1;
    const nights = 1 + Object.keys(Config.Beds).filter((key) => built[Config.Beds[key]]).length + home.size + 1; // the last 1 is the bell
    const passed = Math.min(number - 1 + nights, options.until);
    const raid = Math.floor(passed / Config.RaidEvery);
    let nightWork = Config.NightSeconds;
    if (raid > Math.floor((number - 1) / Config.RaidEvery)) {
      // As in Enemies.spawnRaid: too many become fewer but tougher, and an orc takes the place of two
      const fury = 1 + Config.RaidDamageGrowth * (raid - 1);
      const wanted = Math.ceil(-0.01 + options.players * Config.RaidPerPlayer * (1 + Config.RaidGrowth * (raid - 1)));
      const most = Math.min(wanted, Config.RaidMost);
      const tough = (1 + Config.RaidHealthGrowth * (raid - 1)) * (wanted / most);
      const orcs = Math.min(Math.floor(raid / Config.RaidOrcs) + (raid >= 2 ? 1 : 0), Math.floor(most / 3));
      const amount = most - orcs;
      let hurt = 0, falls = 0;
      for (const player of team) {
        const battle = fight(player, "Oathbroken", (amount - orcs) / options.players, tough);
        const brutes = fight(player, "Orc", orcs / options.players, tough);
        // The orcs strike all the time while the others are fought
        const orc = Config.Enemies.Orc;
        battle.hurt += brutes.hurt + (orcs / options.players) * (battle.seconds / orc.Cooldown) * speed.hitShare * orc.Damage * (1 + Config.Harder.Damage * tier()) * armour(player);
        battle.hurt *= fury;
        battle.seconds += brutes.seconds;
        hurt += battle.hurt / options.players;
        falls += suffer(player, battle.hurt, `raid ${raid}`, options.players > 1) ? 1 : 0;
        nightWork = Math.min(nightWork, 65 - battle.seconds);
      }
      if (falls === options.players) lost ??= { what: `raid ${raid}`, night: run.night };
      raids[raid] = { amount, hurt, falls, kind: Math.min(...team.map(setOf)), time: run.time / 60, night: run.night };
      run.stock.Iron += amount * 2, run.stock.Sigil += amount / 2, feed(amount * Config.Fuel.Coal);
    }
    for (const player of team) {
      let clock = 0;
      while (light() > 66 && clock < nightWork - 12) clock += trip(player, nightWork - clock, true);
      idle += Math.max(nightWork - clock, 0) / options.players;
      player.health = Math.min(player.health + Config.NightSeconds * Config.Player.RegenPerSecond, 100);
    }
    run.time += Config.NightSeconds;
    run.night = passed;
    perDawn.push(nights);
    for (const place of land.House) if (place.left === 0 && run.night >= place.searched + Config.HouseRefill) place.left = 1;
    for (const places of [land.Log, land.Iron, land.Coal, land.Copper, land.Gold]) for (const place of places) place.left += (place.amount - place.left) * 0.4;
    if (home.has(2)) feed(5 * Config.Fuel.Log);
    if (home.has(4)) (run.stock.Iron += 2), (run.stock.Coal += 2);
    for (const item of ["Iron", "Copper", "Coal"]) run.stock[item] += (built.Mine ?? 0) * Config.MineYield[item];
    for (const player of team) if (setOf(player) >= 3) player.health = 100;
    if (options.show) console.log(`${(run.time / 60).toFixed(0)} min, night ${run.night} (+${nights}), fire ${run.fire} (${run.fed.toFixed(0)}), table ${run.table}, stock ${Object.entries(run.stock).map(([item, amount]) => item + amount.toFixed(0)).join(" ")}, hp ${team.map((player) => player.health.toFixed(0)).join(" ")}, wish ${wishOf(team[0]).join(" ")}`);
  }
  return { when, raids, lost, minutes: run.time / 60, cycles: run.cycle, idle: idle / (run.cycle * Config.NightSeconds), stock: run.stock };
}

const results = Array.from({ length: options.show ? 1 : options.runs }, play);
const spread = (numbers) => {
  const sorted = [...numbers].sort((a, b) => a - b);
  const pick = (share) => sorted[Math.min(Math.floor(sorted.length * share), sorted.length - 1)];
  return `${pick(0.5).toFixed(0).padStart(4)} (${pick(0.1).toFixed(0)} to ${pick(0.9).toFixed(0)})`;
};
const mean = (numbers) => numbers.reduce((sum, number) => sum + number, 0) / numbers.length;
console.log(`${options.players} player(s), ${results.length} runs. Middle value (10% to 90%)`);
console.log(`minutes to night ${options.until}: ${spread(results.map((run) => run.minutes))}, days played ${spread(results.map((run) => run.cycles))}, night time with nothing to do ${(mean(results.map((run) => run.idle)) * 100).toFixed(0)}%`);
console.log(`runs without a lost fight: ${((results.filter((run) => !run.lost).length / results.length) * 100).toFixed(0)}%`);
const causes = {};
for (const { lost } of results) if (lost) causes[lost.what] = (causes[lost.what] ?? 0) + 1;
console.log("first lost fight:", Object.entries(causes).sort((a, b) => b[1] - a[1]).map(([what, times]) => `${what} ${((times / results.length) * 100).toFixed(0)}%`).join(", ") || "none");
const goals = [...new Set(results.flatMap((run) => Object.keys(run.when)))].map((name) => {
  const reached = results.filter((run) => run.when[name]);
  return { name, share: reached.length / results.length, minutes: reached.map((run) => run.when[name].time), nights: reached.map((run) => run.when[name].night) };
});
goals.sort((a, b) => mean(a.minutes) - mean(b.minutes));
console.log("goal          runs   minute              night");
for (const goal of goals) console.log(`${goal.name.padEnd(12)} ${(goal.share * 100).toFixed(0).padStart(4)}%  ${spread(goal.minutes).padEnd(18)}  ${spread(goal.nights)}`);
for (let raid = 1; raid <= 8; raid++) {
  const seen = results.map((run) => run.raids[raid]).filter(Boolean);
  const worn = [0, 1, 2, 3].map((kind) => Math.round((seen.filter((one) => one.kind >= kind).length / seen.length) * 100));
  if (seen.length) console.log(`raid ${raid} at minute ${mean(seen.map((one) => one.time)).toFixed(0)}, sets worn by all: leather ${worn[1]}% iron ${worn[2]}% sunguard ${worn[3]}%: ${seen[0].amount} raiders, health lost each ${spread(seen.map((one) => one.hurt))}, someone falls ${((seen.filter((one) => one.falls).length / seen.length) * 100).toFixed(0)}%`);
}
console.log(`left in the stockpile: ${Object.keys(results[0].stock).map((item) => `${item} ${mean(results.map((run) => run.stock[item])).toFixed(0)}`).join(", ")}`);
