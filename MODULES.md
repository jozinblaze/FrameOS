# FrameOS modules

What every file owns, what it offers to the others, and what it needs. Keep this current when a
module is added. The point: a module only uses another module through the functions listed here,
never by reaching into its variables. That is what makes it easy to change a module later, or
to split one into its own resource.

## Rules for a new module
1. One file in `modules/` (client) and, if it needs the server, one in `server/`. Add them to `fxmanifest.lua`.
2. Its numbers go in `config.lua`, its lists in `data/`.
3. The server decides, the client shows. Anything that moves money, items or cars is an `onAsk` on the server that re-checks everything.
4. Nothing runs every frame unless something is happening. Sleep (`Wait(250)` or more) when nothing is near. Text in the top right goes through `FrameOS.corner`.
5. Saved data goes through `FrameOS.store` (server) or `FrameOS.save` / `FrameOS.load` (client, local only).
6. Add a line to this file.

## Server

| File | Owns | Offers | Needs |
|---|---|---|---|
| `server/core.lua` | player files in memory, saving, the ask system, rate limits, the log, admin check, reading `local.lua` (your own admin list and import switch) | `FrameOS.getPlayer`, `markDirty`, `idOf`, `eachPlayer`, `onAsk`, `onRespawn`, `log`, `isAdmin` | `store` |
| `server/store.lua` | how data files are read and written | `FrameOS.store.path / read / write / copy / setAside` | nothing |
| `server/needs.lua` | hunger and thirst (`d.needs`) | `FrameOS.needsFull`, `needsEat`, `needsTick`; refills on respawn | `core` |
| `server/places.lua` | motel rooms and houses: one owner each (shared file `world/places.json`), keys, rent from the bank, locking, giving up, the place stashes | asks `placeStatus`, `placeBuy`, `placePay`, `placeLeave`, `placeKey`; `FrameOS.placeAccess`, `canUsePlace(source, d, id, range, allowKey)`, `placeStash(id)`, `placeInfo(source)` | `core`, `economy`, `data/places.lua` |
| `server/instances.lua` | going inside a shell, private instances (routing buckets), the doorbell, the creator bucket | asks `placeEnter`, `placeExit`, `placeRing`, `placeLetIn`, `creatorStart`, `creatorEnd`; `FrameOS.insidePlace(source)` | `places`, `data/shells.lua` |
| `server/clothes.lua` | clothing stores, barbers, wardrobes: where you stand, what may change, the price | asks `buyClothes`, `buyBarber`, `wardrobe` | `core`, `economy` (`takeCash`), `character`, `data/clothes.lua` |
| `server/character.lua` | the saved character (`d.character`: name, sex, look, outfit) and the checks on it | asks `saveCharacter`, `saveClothes` (admin test); `FrameOS.cleanCharacter`, `cleanOutfit`, `characterName(source)` | `core`, `data/character.lua` |
| `server/economy.lua` | cash, bank, the bag (`d.bag`), owned cars (`d.owned`), shop buying, item use, job pay, pickups, import, admin test requests | `FrameOS.addCash`, `takeCash`, `weightOf`, `push`; asks `buyItem buyVehicle sellVehicle useItem pickupCash hospitalBill jobPay jobRep bank import admin` | `core`, `needs` (for food and drink) |
| `server/storage.lua` | trunks, gloveboxes and stashes (`d.storage`) | asks `storageOpen`, `storageMove` | `core`, `economy` (`weightOf`) |
| `server.lua` | saving `/exportpresets` text | nothing | `core` (`isAdmin`) |

## Client

| File | Owns | Offers | Needs |
|---|---|---|---|
| `core.lua` | shared helpers | `notify message save load forget drawText corner help groundZ loadModel placePed addBlip addEntityBlip removeBlips snapshot restore command testCommand onSpawn addExport` | nothing |
| `modules/link.lua` | talking to the server, the copy of your data | `FrameOS.ask`, `request`, `FrameOS.data` | `core` |
| `modules/world.lua`, `ipl.lua` | time, weather, interiors | test commands | `core` |
| `modules/hud.lua` | hiding the default HUD, radar rule, street/time/speed readout | `/hud`, `/radar` | `core` |
| `modules/cash.lua` | the money counter | `FrameOS.getCash`, `formatMoney` | `link`, `core` (`corner`) |
| `modules/outfit.lua` | ped and clothing changes | `FrameOS.wearOutfit`, `readOutfit` | `core` (`loadModel`, `snapshot`) |
| `modules/spots.lua`, `garage.lua`, `pickups.lua`, `safehouses.lua`, `vehicles.lua` | saved spots, spawning cars, cash/health pickups, safehouse resting, your cars | `FrameOS.spawnVehicle` and test commands | `core`, `link` |
| `modules/bank.lua` | bank counters and ATMs menu | the E prompt | `link`, `cash` |
| `modules/inventory.lua` | the bag on screen, using items | `FrameOS.useItem`, `applyItem`, `canGive`, `/inv`, `/use` | `link` |
| `modules/storage.lua` | the trunk, glovebox and stash menu | `FrameOS.openStorage` | `link`, `inventory` |
| `modules/needs.lua` | hunger and thirst effects, the status line, `/eat`, `/drink`, `/needs` | `FrameOS.playUseAnimation` | `link`, `inventory` (`useItem`), `core` (`corner`) |
| `modules/character.lua` | putting your saved character on your ped, the spawn flow (character or creator) | `FrameOS.applyCharacter`, `applyLook`, `applyOutfit`, `readOutfitParts`, `/whoami` | `link`, `outfit` (`setModel`) |
| `modules/menu.lua` | the shared menu: rows, key repeat, camera, controls | `FrameOS.menu` (`choiceRow`, `sliderRow`, `askText`, `camera`, `run`) | `core` (`drawText`) |
| `data/shellcatalog.lua` | door spot of every known shell model (data only) | `Config.shellCatalog` | none |
| `data/garages.lua` | public garages, depots and house garages | `Config.garages`, `Config.placeGarages`, `Config.garageOf`, `Config.depotFee`, `Config.mycar` | `places` |
| `server/garages.lua` | where each owned car is, parking, the depot, giving and transferring cars | asks `garageList`, `garageStore`, `garageTake`, `carOut`, `carClass`, `carTransfer`, `carTransferAccept` | `economy`, `places` |
| `modules/garages.lua` | the garage circles, parking, the menu, the depot, accepting a car (Y), `/garagespot` | `FrameOS.carWhere(car)` | `menu`, `garage`, `places` |
| `data/useanims.lua` | what you hold and how when you eat or drink | `Config.useAnims` | `needs` |
| `modules/walkins.lua` | locking the real doors of walk-in places, the door prompt (E at a real door), the circles inside, the doorbell for walk-ins, the measuring tools | `FrameOS.doorsOpen`; `/zoneadd`, `/walkspot`, `/doorinfo`, `/doorsave` | `link`, `storage`, `clothes` |
| `modules/homeanims.lua` | what your ped does at your own place: wardrobe try-on, stash looking in, rest sitting, the door lock feedback | `FrameOS.homeAnim`, `FrameOS.homeAnimStop`, `FrameOS.homeRest`, `FrameOS.doorFeedback` | `walkins`, `storage`, `clothes`, `safehouses` |
| `data/homeanims.lua` | the door reach, animation and sound, and the home animations | `Config.doorReach`, `Config.doorAnim`, `Config.doorSound`, `Config.homeWardrobe`, `Config.homeStash`, `Config.homeRest` | none |
| `data/walkins.lua` | the zone, spots and real doors of each walk-in place, `Config.inZone` | `Config.walkins`, `Config.walkinOf`, `Config.inZone` | `places` |
| `modules/shells.lua` | building a shell room on your screen, its circles, the doorbell prompt, the shell measuring tools | `FrameOS.enterPlace(id)`, `FrameOS.insideShell`; `/shellview`, `/shellsave`, `/shellleave` | `link`, `storage`, `clothes` |
| `modules/places.lua` | the place circles and their menu (rent, rest, stash, wardrobe, give up) | | `menu`, `safehouses` (`FrameOS.rest`), `storage` (`openStorage`), `clothes` (`openWardrobe`) |
| `modules/clothes.lua` | the clothing store, barber and wardrobe menus and circles | `FrameOS.openSafehouseWardrobe(name)` (bag prices come from `Config.bags`) | `menu`, `character`, `link`, `safehouses` |
| `modules/creator.lua` | the creator menu and camera | `FrameOS.openCreator(editing)`, `/creator` (admin test command) | `menu`, `character`, `link`, `core` |
| `modules/jobs.lua` and `modules/jobs/*.lua` | the job engine and one file per job | `FrameOS.registerJob`, `currentJob`, `jobRank`, `jobPay` | `link`, `cash`, `core` (`corner`) |
| `modules/shop.lua` | item stores and car showrooms | the E prompt | `link`, `inventory`, `garage` |
| `modules/death.lua` | the death screen and respawn | `/respawn` | `link` |
| `modules/basics.lua`, `trunk.lua` | test commands; the old weapon-wheel trunk (switched off) | | `core` |
| `modules/state.lua` | saving and restoring ped, health, weapons, position (local, on your computer) | `FrameOS.saveState` | everything above (loads last) |

## Known tangles (honest list, for when something is split off)
- The bag, the shop, storage and item use all share `d.bag` and the weight rule (`weightOf`). They would move out together or not at all.
- `state.lua` still saves position and health on your own computer (the outfit and ped now come from the server character). Position moves to the server later.
- The starter outfits in `data/character.lua` are a first guess at slot numbers and need checking in game.
- `modules/trunk.lua` is the old weapon-wheel trunk and does nothing while `Config.trunkWeapons = false`. It can be deleted when the new weapon design is settled.
- Job pay amounts come from the client and are only range-checked on the server. A server-side on-duty state is needed to close that fully.
