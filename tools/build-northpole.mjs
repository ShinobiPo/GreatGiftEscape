import fs from "node:fs";
import path from "node:path";

const originZ = -394;
const palette = {
  snow: "d9e6ef", route: "a8bdcb", wood: "825d53", red: "944c54",
  green: "547567", blue: "4f6c83", steel: "52606c", gold: "d7ad67",
};
const parts = [];
const markers = [];
let group = "Ground";

function block(name, x, y, z, w, h, d, color, pitch = 0, solid = true) {
  parts.push({ group, name, x, y, z, w, h, d, color: palette[color], pitch, solid });
}

function marker(folder, name, x, y, z, attributes = {}) {
  markers.push({ folder, name, local: [x, y, z], world: [x, y, z + originZ], attributes });
}

function wall(x, z, span, vertical, bottom, height, gap, color, window = false) {
  const segment = (offset, length, y, h, name) => {
    if (length <= 0 || h <= 0) return;
    block(name, x + (vertical ? 0 : offset), y + h / 2, z + (vertical ? offset : 0),
      vertical ? 1 : length, h, vertical ? length : 1, color);
  };
  const side = (span - gap) / 2;
  const sill = window ? 3 : 0;
  const opening = window ? 5 : 10;
  segment(-(gap + side) / 2, side, bottom, height, "Wall");
  segment((gap + side) / 2, side, bottom, height, "Wall");
  segment(0, gap, bottom, sill, "Sill");
  segment(0, gap, bottom + sill + opening, height - sill - opening, "Lintel");
}

function ramp(name, x, y, z, width, rise, direction) {
  const run = rise * 1.6;
  const pitch = Math.atan(rise / run) * direction;
  const thickness = 0.6;
  block(name, x, y + rise / 2 - Math.cos(pitch) * thickness / 2,
    z - Math.sin(pitch) * thickness / 2, width, thickness, Math.hypot(run, rise), "steel", pitch);
}

function cover(x, z, w, d, color = "wood", y = 0) {
  block("Cover", x, y + 1.5, z, w, 3, d, color);
}

function building(name, x, z, w, d, color, upper) {
  group = name;
  const height = upper ? 28 : 14;
  for (const sign of [-1, 1]) {
    wall(x, z + sign * d / 2, w, false, 0, 13, 10, color);
    wall(x + sign * w / 2, z, d, true, 0, 13, 10, color);
    if (upper) {
      wall(x, z + sign * d / 2, w, false, 13, 14, 10, color, true);
      wall(x + sign * w / 2, z, d, true, 13, 14, 10, color, true);
    }
  }
  block("Roof", x, height - 0.5, z, w + 1, 1, d + 1, "snow");
  if (!upper) {
    cover(x - 8, z - 7, 6, 3);
    return;
  }
  // Both trips up use a straight ramp and a wide landing. The central well separates sightlines.
  const rampRun = 14 * 1.6;
  const rear = z - d / 2;
  const landingDepth = 9;
  const edge = rear + landingDepth;
  block("Gallery", x, 13.5, rear + landingDepth / 2, w - 1, 1, landingDepth, "steel");
  const wing = 8;
  for (const sign of [-1, 1]) {
    const stairX = x + sign * (w / 2 - wing - 4.5);
    const wingX = x + sign * (w / 2 - wing / 2 - 0.5);
    const length = d - landingDepth - 0.5;
    ramp("Stair ramp", stairX, 0, edge + rampRun / 2, 8, 14, 1);
    block("Side catwalk", wingX, 13.5, edge + length / 2, wing, 1, length, "steel");
    cover(x + sign * (w / 2 - wing - 1), z + d / 2 - 7, 4, 5);
    block("Catwalk rail", x + sign * (w / 2 - wing - 0.5), 15.25,
      edge + rampRun + (length - rampRun) / 2, 0.5, 2.5, length - rampRun, "steel");
  }
  cover(x, rear + 5, Math.min(w / 3, 15), 2, "steel", 14);
  const centerSpan = w - 2 * (wing + 9);
  block("Gallery rail", x, 15.25, edge - 0.3, centerSpan, 2.5, 0.5, "steel");
}

block("Snowfield", 0, -1, 0, 616, 2, 484, "snow");
for (const x of [-307, 307]) block("Boundary", x, 10, 0, 2, 20, 484, "blue");
block("North boundary", 0, 10, -241, 616, 20, 2, "blue");
for (const sign of [-1, 1]) {
  block("South boundary", sign * 163, 10, 241, 290, 20, 2, "blue");
}
for (const x of [-247, 247]) block("Outer lane", x, 0.02, 0, 13, 0.04, 450, "route", 0, false);
for (const z of [-191, 191, -109, 69]) block("Cross street", 0, 0.03, z, 510, 0.06, 13, "route", 0, false);
for (const x of [-94, 94]) block("Mid lane", x, 0.03, 0, 14, 0.06, 389, "route", 0, false);

building("Workshop", 0, -12, 136, 92, "red", true);
for (const z of [-33, -23, -13]) cover(0, z, 7, 9, "steel");
for (const x of [-20, 20]) for (const z of [-26, 8]) cover(x, z, 8, 4, "gold");
building("Warehouse", -148, 117, 110, 74, "blue", true);
// Parallel cargo aisles: shelf rows with gaps, tall enough to block sight, low pallets for cover.
for (const x of [-168, -148, -128]) for (const z of [106, 130]) block("Shelf", x, 4, z, 4, 8, 14, "wood");
for (const x of [-158, -138]) cover(x, 116, 5, 5, "gold");
block("Loading dock", -148, 0.5, 159, 40, 1, 9, "steel");
ramp("Dock apron", -148, 0, 164.3, 18, 1, 1);

for (const [side, x, z, cottageX, cottageZ, color] of [
  ["West", -160, -62, -199, 27, "green"], ["East", 157, -51, 202, 41, "wood"],
]) {
  building(side + " Lodge", x, z, 64, 48, color, true);
  block("Ground partition", x, 6, z - 8, 1, 12, 10, color);
  cover(x, z + 10, 8, 3, "wood");
  building(side + " Cottage", cottageX, cottageZ, 44, 36, color, false);
  for (const sign of [-1, 1]) cover(cottageX + sign * 18, cottageZ + 26, 12, 2, color);
  // A third, two-story chalet makes each residential side a cluster with backyards between homes.
  const chaletX = side === "West" ? -140 : 150;
  building(side + " Chalet", chaletX, 14, 44, 40, color, true);
  for (const sign of [-1, 1]) cover(chaletX + sign * 12, 42, 10, 2, "wood");
}

group = "Rail Yard";
for (const z of [-169, -145]) {
  for (const offset of [-2, 2]) block("Rail", 18, 0.11, z + offset, 224, 0.22, 0.35, "steel");
}
for (const [x, z] of [[-62, -169], [-8, -145], [59, -169], [100, -145]]) {
  block("Rail car", x, 4, z, 30, 8, 10, "red");
}
for (const x of [-106, -81]) block("Silo proxy", x, 11, -132, 13, 22, 13, "blue");
block("Rail platform", 133, 2, -154, 18, 4, 48, "steel");
ramp("North platform ramp", 133, 0, -181.2, 10, 4, -1);
ramp("South platform ramp", 133, 0, -126.8, 10, 4, 1);
cover(137, -153, 3, 14, "blue", 4);

group = "Watchtower";
block("Observation deck", 158, 11.5, 126, 30, 1, 30, "wood");
for (const x of [144, 172]) for (const z of [112, 140]) block("Post", x, 6, z, 2, 12, 2, "wood");
ramp("North stair", 163, 0, 101.4, 8, 12, -1);
ramp("South stair", 153, 0, 150.6, 8, 12, 1);
block("West sight screen", 143, 15.5, 126, 1, 7, 30, "blue");
block("East railing", 173, 13.25, 126, 1, 2.5, 30, "wood");
cover(160, 126, 6, 4, "steel", 12);

group = "Outer and mid cover";
for (const [x, z] of [
  [-268,-192],[-208,-193],[-147,-187],[-42,-209],[23,-197],[88,-205],[157,-203],[221,-204],[272,-182],
  [-272,-155],[-276,-84],[-269,-24],[-262,30],[-266,91],[-258,149],[-261,206],
  [269,-110],[267,-55],[275,2],[267,59],[274,121],[264,182],
  [-206,191],[-151,201],[-92,180],[-58,212],[69,194],[120,209],[184,195],[225,213],
  [-101,-83],[-112,-41],[-92,20],[-108,61],[-69,88],[-44,124],[53,114],[106,64],[110,21],
  [91,-43],[77,-89],[-48,-92],[26,-78],[-207,62],[206,75],[218,100],
]) cover(x, z, 11, 5, "blue");
for (const [x, z] of [[-285,-55],[-280,110],[-283,164],[281,88],[275,151],[277,-139],[-216,-169]]) {
  block("Snowbank", x, 1, z, 14, 2, 10, "snow");
}

for (const [x, z] of [
  [-294,-194],[-282,-127],[-292,-79],[-249,-68],[-288,-9],[-295,40],
  [-287,132],[-293,190],[292,-178],[286,-84],[290,25],[288,181],[259,221],
]) {
  block("Pine trunk proxy", x, 3, z, 2.5, 6, 2.5, "wood");
  block("Pine canopy proxy", x, 8, z, 8, 6, 8, "green", 0, false);
}
for (const [x, z] of [[-238,122],[-70,165],[96,89],[213,-17]]) {
  block("Packed snow rise", x, 1, z, 16, 2, 14, "snow");
  ramp("Snow approach south", x, 0, z + 8.6, 12, 2, 1);
  ramp("Snow approach north", x, 0, z - 8.6, 12, 2, -1);
}
// Cover clusters fill the open snowfields between POIs (review: no large empty fields). Containers
// are 8 tall and break sightlines; crate stacks give chest cover; groves screen the outer ring.
group = "Cover clusters";
const clusterStart = parts.length;
function container(x, z, alongX = true, stacked = false) {
  block("Container", x, 4, z, alongX ? 16 : 8, 8, alongX ? 8 : 16, "red");
  if (stacked) block("Container", x, 12, z, alongX ? 16 : 8, 8, alongX ? 8 : 16, "green");
}
function crates(x, z) {
  block("Crate stack", x, 2.5, z, 6, 5, 6, "wood");
  block("Crate", x + 5, 1.5, z + 3, 4, 3, 4, "wood");
}
function grove(x, z) {
  for (const [dx, dz] of [[0, 0], [7, 4], [-5, 6]]) {
    block("Pine trunk proxy", x + dx, 3, z + dz, 2.5, 6, 2.5, "wood");
    block("Pine canopy proxy", x + dx, 8, z + dz, 8, 6, 8, "green", 0, false);
  }
}
if (!process.env.NO_CLUSTERS) {
  container(-60, -82); container(62, -80); crates(-30, -96); crates(30, -97);
  crates(-80, -30); crates(80, 20);
  container(-42, 50); container(44, 52);
  container(-62, 108, false); crates(-60, 140); container(72, 142, false); crates(100, 172);
  grove(-30, 200); grove(110, 110);
  container(-128, 66); container(128, 92, false); crates(232, 92);
  container(-180, -140, true, true); crates(-212, -128);
  container(236, -100, false); crates(160, -122);
  // South courtyard: market containers and pallets keep the pad approach lanes (x 22) clear.
  container(-14, 100); crates(40, 108); crates(-30, 138); container(64, 92, false);
  container(215, 150, false); crates(200, 168);
  container(-222, -26, false); container(232, -30, false);
}
const clusterParts = parts.slice(clusterStart).filter(p => p.solid);

group = "Extractions";
const pads = [["SouthCourtyard",22,164],["NortheastRail",192,-151],["WestForest",-236,-102]];
for (const [name, x, z] of pads) {
  block(name + " inlay", x, 0.08, z, 24, 0.08, 24, "gold", 0, false);
  marker("ExtractionSpawns", name, x, 3, z, { Radius: 8, Planned: true });
  for (const [dx, dz] of [[-18, 13], [18, -13], [19, 14]]) cover(x + dx, z + dz, 8, 3, "steel");
}

group = "Deployment cover";
const deployments = [
  [-268,-208],[-185,-206],[-98,-208],[0,-218],[96,-219],[200,-216],[270,-217],
  [-276,-35],[-269,58],[-273,153],[-212,213],[-116,218],
  [116,217],[231,207],[271,139],[271,49],[276,-55],[275,-142],
];
for (const [index, [x, z]] of deployments.entries()) {
  marker("DeploySpawns", "D" + String(index + 1).padStart(2, "0"), x, 3, z);
  const sign = x < 0 ? 1 : -1;
  block("Spawn screen", x + sign * 5, 3.5, z, 1.5, 7, 9, "blue");
  cover(x - sign * 1, z + 6, 7, 2, "steel");
}

for (const [district, x, y, z, tier, kind] of [
  ["Workshop",-12,3,4,"rare","Gift"],["Workshop",26,17,-54,"rare","Weapon"],
  ["Workshop",36,3,-20,"uncommon","CraftingMaterial"],["Warehouse",-158,3,142,"uncommon","Gift"],
  ["Warehouse",-166,17,85,"rare","Gift"],["Warehouse",-126,3,116,"uncommon","CraftingMaterial"],
  ["West Lodge",-164,3,-65,"common","Cookie"],["West Lodge",-150,17,-82,"uncommon","Milk"],
  ["East Lodge",152,3,-55,"common","Gift"],["East Lodge",172,17,-71,"rare","Weapon"],
  ["West Cottage",-195,3,28,"common","CraftingMaterial"],["East Cottage",205,3,42,"common","Cookie"],
  ["Rail Yard",133,7,-148,"rare","Gift"],["Rail Yard",47,3,-139,"uncommon","CraftingMaterial"],
  ["Watchtower",150,15,128,"uncommon","Milk"],["South Courtyard",8,3,143,"common","Cookie"],
  // Layout v2: more gift spots so a 3–6 player expedition has loot in every district.
  ["Workshop",-40,3,10,"rare","Gift"],["Workshop",40,3,-40,"rare","Gift"],
  ["Warehouse",-180,3,140,"uncommon","Gift"],["Warehouse",-115,3,95,"uncommon","Gift"],
  ["West Chalet",-150,3,25,"common","Gift"],["East Chalet",160,3,25,"common","Gift"],
  ["West Cottage",-208,3,38,"common","Gift"],["East Cottage",210,3,30,"common","Gift"],
  ["Rail Yard",-30,3,-157,"uncommon","Gift"],["Rail Yard",80,3,-157,"rare","Gift"],
  ["Watchtower",158,3,126,"uncommon","Gift"],["South Courtyard",-14,3,112,"common","Gift"],
  ["South Courtyard",50,3,128,"common","Gift"],
]) {
  marker("LootSpawns", kind + String(markers.length + 1), x, y, z,
    { LootTier: tier, District: district, PickupKind: kind });
  if (kind === "Gift") {
    marker("DepotGiftCandidates", "Gift" + String(markers.length + 1), x, y, z,
      { LootTier: tier, District: district });
  }
}
for (const [name, x, z, tier] of [
  ["WorkshopWest",-44,-14,"High"],["WorkshopEast",44,-14,"High"],["WorkshopNorth",0,-61,"High"],
  ["WarehouseDock",-148,163,"Normal"],["RailWest",-129,-157,"Elite"],["RailEast",116,-155,"Elite"],
]) marker("PvESpawns", name, x, 3, z, { EncounterTier: tier });
for (const [name, x, z] of [
  ["WorkshopAlarm",0,-4],["GoldenGift",31,-30],["RailYardRaid",118,-165],["Blizzard",0,-201],
]) marker("DynamicEventSpawns", name, x, 3, z, { EventId: name, Enabled: false });

const out = process.argv[2] ?? "build/northpole";
fs.mkdirSync(out, { recursive: true });
fs.writeFileSync(path.join(out, "markers.json"), JSON.stringify({ originZ, markers }, null, 2));

const xyz = (x, y, z) => [x, y, z].join(",");
const luau = value => typeof value === "object"
  ? "{" + Object.entries(value).map(([key, item]) => Array.isArray(value)
    ? luau(item) : "[" + JSON.stringify(key) + "]=" + luau(item)).join(",") + "}"
  : JSON.stringify(value);
const installer = `
assert(game:GetService("RunService"):IsStudio() and not game:GetService("RunService"):IsRunning(), "Use Studio Edit mode")
assert(game.PlaceId == 0 and workspace:GetAttribute("GGE_DevPlace") == true, "Use a local GGE dev copy")
assert(not workspace:FindFirstChild("NorthpoleDepot"), "Depot already installed")
local originZ = ${originZ}
local village = workspace:WaitForChild("Village", 2)
local wall = village and village:FindFirstChild("NorthWall")
local cap = village and village:FindFirstChild("NorthWall_IceCap")
assert(wall and cap and wall:IsA("BasePart") and cap:IsA("BasePart"), "Legacy north seam missing")
assert(workspace:FindFirstChild("LobbySpawn") and workspace:FindFirstChild("PresentSpawns"), "GGE contract missing")
local specs = ${luau(parts)}
local markers = ${luau(markers)}
for _, m in markers do
    local existing = workspace:FindFirstChild(m.folder)
    assert(not existing, "Existing marker folder: " .. m.folder)
end
local root = Instance.new("Model")
root.Name = "NorthpoleDepot"
local groups = {}
local function make(spec)
    local p = Instance.new("Part")
    p.Name = spec.name
    p.Anchored = true
    p.CanCollide = spec.solid
    p.CanQuery = spec.solid
    p.CanTouch = false
    p.Size = Vector3.new(spec.w, spec.h, spec.d)
    p.CFrame = CFrame.new(spec.x, spec.y, spec.z + originZ) * CFrame.Angles(spec.pitch, 0, 0)
    p.Color = Color3.fromHex(spec.color)
    return p
end
for _, spec in specs do
    if not groups[spec.group] then
        local model = Instance.new("Model")
        model.Name = spec.group
        model.Parent = root
        groups[spec.group] = model
    end
    make(spec).Parent = groups[spec.group]
end
local folders = {}
for _, m in markers do
    if not folders[m.folder] then
        local folder = Instance.new("Folder")
        folder.Name = m.folder
        folders[m.folder] = folder
    end
    local p = Instance.new("Part")
    p.Name = m.name
    p.Anchored = true
    p.CanCollide = false
    p.CanQuery = false
    p.CanTouch = false
    p.Transparency = 1
    p.Size = Vector3.one
    p.Position = Vector3.new(table.unpack(m.world))
    for key, value in m.attributes do
        p:SetAttribute(key, value)
    end
    p.Parent = folders[m.folder]
end
local seam = Instance.new("Model")
seam.Name = "LegacyPreviewConnection"
seam.Parent = root
for _, part in {wall, cap} do
    for _, sign in {-1, 1} do
        local side = part:Clone()
        side.Size = Vector3.new((part.Size.X - 36) / 2, part.Size.Y, part.Size.Z)
        side.Position = part.Position + Vector3.new(sign * (part.Size.X + 36) / 4, 0, 0)
        side.Parent = seam
    end
end
make({name="Link floor", x=0, y=-1, z=245, w=36, h=2, d=8, color="a8bdcb", pitch=0, solid=true}).Parent = seam
wall:Destroy()
cap:Destroy()
root.Parent = workspace
for _, folder in folders do
    folder.Parent = workspace
end
return {parts=#specs, markers=#markers}
`;
fs.writeFileSync(path.join(out, "install.luau"), installer);

let nextReferent = 0;
function xmlPart(p, type = "Part") {
  const { x, y, z, pitch, solid } = p;
  const c = Math.cos(pitch);
  const s = Math.sin(pitch);
  const rgb = (0xff000000 + Number.parseInt(p.color, 16)) >>> 0;
  return `<Item class="${type}" referent="RBX${nextReferent++}"><Properties><string name="Name">${p.name}</string>
<bool name="Anchored">true</bool><bool name="CanCollide">${solid}</bool><bool name="CanTouch">${type === "SpawnLocation"}</bool>
<bool name="CanQuery">${solid}</bool><Color3uint8 name="Color3uint8">${rgb}</Color3uint8>
<Vector3 name="size"><X>${p.w}</X><Y>${p.h}</Y><Z>${p.d}</Z></Vector3>
<CoordinateFrame name="CFrame"><X>${x}</X><Y>${y}</Y><Z>${z}</Z><R00>1</R00><R01>0</R01><R02>0</R02>
<R10>0</R10><R11>${c}</R11><R12>${-s}</R12><R20>0</R20><R21>${s}</R21><R22>${c}</R22></CoordinateFrame>
</Properties></Item>`;
}
const grouped = Map.groupBy(parts, part => part.group);
const models = [...grouped].map(([name, list]) =>
  `<Item class="Model" referent="RBX${nextReferent++}"><Properties><string name="Name">${name}</string></Properties>${list.map(p => xmlPart(p)).join("")}</Item>`);
const spawn = { name: "Traversal Spawn", x: 0, y: 0.5, z: 226, w: 6, h: 1, d: 6, pitch: 0, solid: true, color: palette.gold };
const plug = { name: "South boundary", x: 0, y: 10, z: 241, w: 36, h: 20, d: 2, pitch: 0, solid: true, color: palette.blue };
const preview = `<roblox version="4"><External>null</External><External>nil</External>
<Item class="Workspace" referent="RBX${nextReferent++}"><Properties><string name="Name">Workspace</string><bool name="StreamingEnabled">true</bool></Properties>
${xmlPart(spawn, "SpawnLocation")}${xmlPart(plug)}${models.join("")}</Item></roblox>`;
fs.writeFileSync(path.join(out, "Northpole_Depot_Traversal.rbxlx"), preview);

const distance = (a, b) => Math.hypot(a[0] - b[0], a[2] - b[2]);
const deploy = markers.filter(m => m.folder === "DeploySpawns");
const extracted = markers.filter(m => m.folder === "ExtractionSpawns");
const minPair = Math.min(...deploy.flatMap((a, i) => deploy.slice(i + 1).map(b => distance(a.world, b.world))));
const minExtraction = Math.min(...deploy.flatMap(a =>
  [...extracted.map(m => m.world), [-18, 3, -13], [18, 3, 53]].map(b => distance(a.world, b))));
if (parts.length > 600 || deploy.length < 12 || minPair < 40 || minExtraction < 40) {
  throw new Error("Part budget or spawn separation contract failed");
}



function contains(part, x, y, z, margin = 0) {
  const c = Math.cos(part.pitch);
  const s = Math.sin(part.pitch);
  const dy = y - part.y;
  const dz = z - part.z;
  return Math.abs(x - part.x) < part.w / 2 + margin
    && Math.abs(dy * c + dz * s) < part.h / 2 + margin
    && Math.abs(-dy * s + dz * c) < part.d / 2 + margin;
}

const solids = parts.filter(p => p.solid);
const obstructed = (x, y, z, margin) => solids.some(p => contains(p, x, y, z, margin));
const checks = [];
for (const m of markers.filter(m => ["DeploySpawns", "LootSpawns", "PvESpawns"].includes(m.folder))) {
  const [x, y, z] = m.local;
  const blocked = obstructed(x, y, z, 0.9);
  const supported = Array.from({ length: 12 }, (_, i) => y - 0.25 * (i + 1))
    .some(sample => obstructed(x, sample - 0.01, z, 0));
  checks.push({ name: m.name, blocked, supported });
}
const skyFailures = deploy.filter(({ local: [x, y, z] }) =>
  Array.from({ length: 45 }, (_, i) => y + i).some(h => obstructed(x, h, z, 1)));
const padFailures = [];
for (const [name, x, z] of pads) {
  for (let offsetX = -8; offsetX <= 8; offsetX++) {
    for (let offsetZ = -8; offsetZ <= 8; offsetZ++) {
      if (Math.hypot(offsetX, offsetZ) <= 8
        && [1, 3, 6].some(y => obstructed(x + offsetX, y, z + offsetZ, 0))) {
        padFailures.push(name + " ground");
      }
    }
  }
  // Approximate the SleighFX centerline with a conservative swept radius for the reindeer.
  for (let i = 0; i <= 80; i++) {
    const t = i / 80;
    const centers = [
      [x - 70 * (1 - t), 13 + 30 * (1 - t), z + 28 * (1 - t)],
      [x + 80 * t * t / Math.sqrt(1.16), 13 + 35 * t, z - 32 * t * t / Math.sqrt(1.16)],
    ];
    for (const [cx, cy, cz] of centers) {
      for (const along of [-12, -8, -4, 0, 4]) {
        if (obstructed(cx - along / Math.sqrt(1.16), cy, cz + along * 0.4 / Math.sqrt(1.16), 3.5)) {
          padFailures.push(name + " air");
        }
      }
    }
  }
}
const routes = [
  ["Workshop north", 0, -64, 0, -40], ["Workshop south", 0, 45, 0, 17],
  ["Workshop west", -74, -12, -46, -12], ["Workshop east", 74, -12, 46, -12],
  ["Warehouse west", -210, 117, -189, 117], ["Warehouse east", -87, 117, -108, 117],
  ["Warehouse north", -148, 72, -148, 96],
  ["West Lodge north", -160, -94, -160, -78], ["West Lodge south", -160, -29, -160, -49],
  ["East Lodge north", 157, -86, 157, -68], ["East Lodge south", 157, -18, 157, -36],
  ["West Cottage south", -199, 53, -199, 33], ["West Cottage east", -170, 27, -191, 27],
  ["East Cottage south", 202, 66, 202, 50], ["East Cottage west", 171, 41, 192, 41],
  ["South pad west", -8, 164, 22, 164], ["South pad north", 22, 132, 22, 164],
  ["Rail pad east", 220, -151, 192, -151], ["Rail pad south", 192, -119, 192, -151],
  ["Forest pad west", -261, -102, -236, -102], ["Forest pad south", -236, -77, -236, -102],
];
const blockedRoutes = routes.filter(([, x0, z0, x1, z1]) =>
  Array.from({ length: 29 }, (_, i) => i / 28).some(t =>
    [1.6, 3.25, 5.5].some(y => obstructed(x0 + t * (x1 - x0), y, z0 + t * (z1 - z0), 1.4))))
  .map(([name]) => name);
const stairs = solids.filter(p => p.pitch !== 0);
const blockedStairs = stairs.filter(p => {
  const c = Math.cos(p.pitch);
  const s = Math.sin(p.pitch);
  return Array.from({ length: 21 }, (_, i) => (i / 20 - 0.5) * p.d).some(t => {
    const y = p.y + c * p.h / 2 - t * s;
    const z = p.z + s * p.h / 2 + t * c;
    return obstructed(p.x, y + 4, z, 1.4);
  });
}).map(p => p.group + ":" + p.name);
// Clusters must not intersect any other solid (axis-aligned footprints; clusters are unpitched).
const overlap = (a, b) => Math.abs(a.x - b.x) < (a.w + b.w) / 2 && Math.abs(a.y - b.y) < (a.h + b.h) / 2
  && Math.abs(a.z - b.z) < (a.d + b.d) / 2;
const clusterOverlaps = clusterParts.filter(c => solids.some(p => p !== c && p.group !== "Ground"
  && !(p.group === "Cover clusters" && Math.abs(p.x - c.x) < 0.01 && Math.abs(p.z - c.z) < 0.01)
  && overlap(c, p))).map(c => c.name + "@" + c.x + "," + c.z);
// Largest empty circle in the dense core (distance to the nearest solid footprint taller than 1.5).
const blockers = solids.filter(p => p.group !== "Ground" && p.h > 1.5 && p.pitch === 0);
let maxOpen = { radius: 0, x: 0, z: 0 };
for (let x = -240; x <= 240; x += 4) for (let z = -180; z <= 180; z += 4) {
  let nearest = Infinity;
  for (const p of blockers) {
    const dx = Math.max(Math.abs(x - p.x) - p.w / 2, 0);
    const dz = Math.max(Math.abs(z - p.z) - p.d / 2, 0);
    nearest = Math.min(nearest, Math.hypot(dx, dz));
  }
  if (nearest > maxOpen.radius) maxOpen = { radius: Math.round(nearest * 10) / 10, x, z };
}
const evidence = {
  partCount: parts.length, anchorCount: parts.length, solidCount: solids.length,
  markerCount: markers.length, deployments: deploy.length, minPair, minExtraction,
  approachesChecked: routes.length, stairRunsChecked: stairs.length, blockedRoutes, blockedStairs,
  markersChecked: checks.length,
  markerFailures: checks.filter(c => c.blocked || !c.supported),
  skyFailures: skyFailures.map(m => m.name),
  padFailures: [...new Set(padFailures)],
  clusterOverlaps,
  maxOpenRadius: maxOpen,
};
fs.writeFileSync(path.join(out, "geometry-checks.json"), JSON.stringify(evidence, null, 2));
console.log(JSON.stringify(evidence));
if (clusterOverlaps.length || evidence.markerFailures.length || evidence.skyFailures.length || evidence.padFailures.length || blockedRoutes.length || blockedStairs.length) {
  process.exitCode = 1;
}
