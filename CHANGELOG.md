# Changelog

Newest first. Every entry is one commit and one git tag.

## 1.18.3 - The shirt that reset, and the new shop screen
- The shirt resetting, found (I think): right after your ped loads (every time the clothing store, barber or wardrobe puts your character back on you) the game can say a clothing slot has 0 drawables for a moment, because it has not loaded them yet. The old code then SKIPPED that slot, so you stood in the default shirt, and a clothing store reads what you look like and saved that, over your real top. It only happened when the timing was unlucky, which is why it was rare and not constant. Now: putting an outfit on waits up to half a second for the number, and if it never comes it puts the saved clothes on anyway. And the clothing store and "save what I am wearing" in the wardrobe no longer read the ped at all: they start from the outfit the server has saved, so a ped that is not finished loading can never be saved over your clothes
- If a top ever resets again, tell me what you did just before (walked into the store, wore a wardrobe slot, died, joined) and whether the clothes looked wrong on screen at that moment
- The item shop is now a screen like the trunk: the shop on the left (name and price), your bag on the right (what you carry and the kg), you in the middle with the amount. Up / Down choose, Left / Right the amount (hold Shift for 10), Enter takes it, Backspace leaves. Under the amount: the price for that many, and "You can pay for up to N" / "Your bag takes up to N" / "Weapons are one at a time", which changes with what you pick and with your cash and your bag. Changing the item starts at 1 again. Shift + Enter is gone, there is nothing to hold
- The server still checks all of it again (amount 1 to 99, price, bag room, you at the shop)
- tests: shop_test.lua (the screen, amounts, price, both limits and what it says, a weapon, leaving) and the outfit race in clothes_test

## 1.18.2 - Door prompt fixes
- Walk-ins: the owner's door prompt (E lock or unlock, G options) did not show when the place's door point sat on the door, which is exactly how Floyd's apartment is set up. The prompt is now there wherever the door point is. Only the bed's own E still wins when you stand on it
- Motel rooms: the prompt showed but E only worked if you pressed it again and again. The loop that checks the doors slept for 100 ms whenever ANY other room was near, even when you stood at yours, so a short press fell between two checks. It now runs every frame while you are at a door point, whatever else is near
- An error in what a key does at a door (lock, go in, options) can no longer end the loop for good: it is caught and printed in the console as "[FrameOS] door prompt error" or "place prompt error". Before, one error would silently kill the prompts until a restart. If lock, unlock, rent or buy still do nothing, send me that line
- tests: the prompt with the door point on the door

## 1.18.1 - No more circles: everything at the door
- A place has no circle any more. It has a door point (where the place sits in data/places.lua, set with /placedoor) that nobody sees. Walk up to it (or to a real door of a walk-in) and one line on screen says what you can do. Config.placeMarkers = true draws the old ring, only for measuring
- Strangers: E opens the menu. A free place shows its price, and Rent it / Buy it opens a confirm page (Confirm or Cancel), nothing is paid before you confirm. Somebody else's place shows whose it is and the doorbell
- You never trip over it at your own door: the owner and key holders do not get the stranger menu. A shell room (motel): E goes in, G is the options menu. A walk-in with real doors: E locks or unlocks the door, G is the options menu (the 1.18.0 prompt, now with G). A walk-in with no real door saved: E is the options menu
- Give it up now has a confirm page too ("Give up <place>?", shows what you get back, Confirm or Cancel)
- /housemenu: opens the options menu from anywhere inside your place (inside its shell, or inside the zone of a walk-in)
- /givekeys <player id> and /takekeys <player id>: give a key to the place you stand in (or at the door of), or take it back. The player must be within 8 m of you to be given one, they are told "<name> gave you a key to <place>". /takekeys works for a key holder who is online. The server checks you own the place and that you are at it (inside, at its door point or at one of its real doors), measured from where it sees you, so a request from inside the house works and a request from far away does not
- The server also lets the give-up from inside the place now (before it needed the circle)
- tests: confirm pages, give up confirm, G at the door, /givekeys and /takekeys by id (far player, bad id, not at the place)
- Not changed: map blips for places stay. The doorbell for strangers is in the stranger menu

## 1.18.0 - Houses: the door prompt and animations at home
- Locking at the door itself. Walk up to one of the real doors of a place (the ones saved in data/walkins.lua under doors) and, if the place is yours or you hold its key, a line shows "Locked. Press E to unlock" (or "Unlocked. Press E to lock"). No circle. It works from inside too. The line and the key only show for the owner and key holders, only on foot, and not when you stand on the door circle or the bed (those have an E of their own)
- Made so it cannot be abused: the server decides. It checks that you own the place or hold the key, and that YOU are standing at one of that place's real doors (or its circle), measured from your real position, never from what the game client says. The prompt asks for a state ("unlocked" or "locked"), not "flip it", so two quick presses or a laggy second press cannot flip it back. Every player gets the new state at once
- A short keycard animation (upper body only, you can keep walking) and a click sound play when you lock or unlock. Both are in data/homeanims.lua (Config.doorAnim, Config.doorSound, false turns either off). Config.doorReach is how close you must be (1.6 m)
- Wardrobe at your own place (aunt, hills, trailer, apartment, motel, safehouses): a random try-on (top, legs, shoes or glasses, from Config.homeWardrobe) plays while the menu is open
- Stash at your own place: a bent-over looking-in animation while the stash is open (Config.homeStash)
- Rest at your own place: you sit on the floor, the game is saved, you stand up (Config.homeRest). Until there are real beds. The public safehouses rest as before
- Nothing moves your ped at the circles: no pulling or snapping existed in the code (a menu only freezes you where you stand), so there was nothing to remove
- The door row in the circle menu stays (rent, keys, lock), as a second way to the same thing
- All animation names are first guesses and unverified in game: a wrong one is skipped, nothing breaks. Swap them in data/homeanims.lua
- The qb-doorlock files were read as inspiration only (prompt at the door, text, animation, sound, locked-by-default); nothing is copied, and its sound files are not used (they carry the GPL licence). The game's own sound is used instead
- tests/homes_test.lua plus new cases in walkins_test and server_test: the prompt at and away from the door, no key, far away refused, wanted state, double press, the animations, rest in order, nothing in a vehicle
- Left for later versions, as agreed: Eclipse (teleport interior), Franklin's house, real beds

## 1.17.4 - Shop amount screen always opens, menu hints only where they work
- Shop: Shift + Enter now ALWAYS opens the "How many?" screen (before, when the most you could take was 1 it silently bought one, which looked like Shift did nothing). The screen now says what limits you: "Most you can pay for: N", "Most your bag takes: N (bag x / y kg)" or "Weapons are one at a time". If a drink or a sandwich says your bag only takes 1, the bag is full of other things, not the shop
- The menu line "A / D turn, E face or full body camera" and turning your ped with A / D now only exist in menus that look at your character (creator, clothing stores, barbers, wardrobes). The garage and door menus no longer show it or turn you
- Not changed, to recheck: the depot did not list a car for you once. It lists cars that are OUT (not parked anywhere) of its own kind (Depot Lot = cars). Test again and tell me exactly how the car got out
- Good to know: both of your instances share one license id, so they share one player file. That is why the two cars swapped and why one instance could take the other's car out of a house garage. Real players each have their own license, so this does not happen for them

## 1.17.3 - One clock and one weather for everybody
- The time and the weather now live on the SERVER (server/world.lua). Before, every game kept its own clock and its own weather, so one player could see a sunset while another had noon. Now the server runs the one clock and the one weather cycle and tells everybody every 5 seconds (and straight away when something changes); a joining player asks for it first. Between those messages each game runs the clock smoothly on its own, so it does not jump
- /settime, /timespeed and /setweather now change it for EVERYBODY (admins, and only with Config.testCommands on)
- The server saves the time and weather in world/clock.json (Config.saveClock) and continues from it after a restart. The time does not run while the server is off
- Weather changes are still instant (no slow blend into the next weather). That can be added later
- tests/world_test.lua: the clock running, everybody told, admin-only changes, a bad hour or weather name refused, freeze with speed 0, the weather cycle, the save

## 1.17.2 - Floyd's apartment, house garages
- New place apartment (Floyd's Apartment, 20000, stash 40 kg) in data/places.lua with its walk-in measured by you (zone, stash, wardrobe, bed and the door). Its door circle is at the real door for now, move it outside with /placedoor apartment
- Your house garages are in data/garages.lua (Config.placeGarages) for apartment, aunt, hills and trailer: the driveway circle, two cars each and three spawn spots (two for the apartment)
- The place names now follow the game's properties: Clinton Residence (aunt), De Santa Residence (hills), Trevor's Trailer (trailer). The ids did not change, so nothing owned is affected
- Placing a label on a house garage now works: label = "Safehouse garage" in Config.placeGarages.<place> shows in the menu instead of the place name plus garage
- Your new food and drink numbers are in data/useanims.lua (whiskey and vodka copy pisswasser for now)
- Still to do from your list: Franklin's house (3671 Whispymound Drive) and the Eclipse apartment (needs the teleport interior)

## 1.17.1 - Amounts in shops, tooltips that match, eating in a car, props
- Item shops: Enter still buys one. Shift + Enter opens "How many?": Left / Right change it (hold Shift for 10), Enter buys, Backspace cancels. The most you can pick is what you can pay for and carry (weapons are always one). The server checks it all again (amount 1 to 99, price times the amount, room in the bag, nothing is charged if the bag cannot take it). Ammo boxes are added once per box
- Tooltips only where the key does something for you. The circle help lines (clothing stores, barbers, wardrobes, place doors, house circles, safehouses) no longer show while you sit in a vehicle or are dead. Inside a shell room the stash, wardrobe and bed circles only draw for the people who can use them: the owner gets all three, a key holder the stash, a guest (let in by the doorbell) only the way out
- Eating and drinking works in a vehicle, with the same upper-body animation (it does not stop you driving)
- Props in your hand while you eat or drink, from the new data/useanims.lua: each food and drink has a prop model, a bone and numbers for how it sits (other items use the default for eating or drinking). The numbers are FIRST GUESSES: /propfit <item> puts the prop in your hand, /propfit <item> x y z rx ry rz re-fits it live, /propfit stop puts it away, and /exportpresets writes the numbers you ended up with to paste back
- tests: the amounts on the server (price, refusals, a bag that cannot carry them), guests and owners in a shell, eating in a car with the prop
- Not code: for the Hills house, stand at the main door and use /placedoor hills (then /exportpresets, paste into data/places.lua). The circle is then at the door, reachable from both sides

## 1.17.0 - Garages, depots, giving and transferring cars
- Public garages from your qb-garages list (data/garages.lua): the car garages, the airport and heli hangars, the boathouses and the big rig parkings. Drive an owned car into a circle and press E and it is parked (the car disappears and is saved there); walk into a circle and press E for the menu of the cars parked there. A car only comes out of the garage it was parked in. A garage only takes what fits it (cars and bikes, air, sea, rig), checked by the vehicle class the game reports. Parking is free and Config.garagePublicMax cars per person per garage. One map icon style per kind, Config.garageBlips = false hides them all
- Depots (Depot Lot, Air Depot, LSYMC Depot, Big Rig Depot): a car that is OUT (left somewhere, lost, blown up) can be bought back for Config.depotFee. A depot never keeps a car. The depots hide what does not fit them
- House garages (Config.placeGarages): the driveway of a place, for the owner and key holders, only their own cars, Config.placeGarages.<place>.capacity cars each. Lose the key (or give the place up) and your car there counts as OUT again, it goes to the depot, nothing is deleted. A house garage with no circle or no spawns is off. Measure one with /garagespot <place> circle (at the driveway), /garagespot <place> spawn (where a car appears, facing the way it should face, as many as you like), /garagespot <place> clear, then /exportpresets and paste the block into data/garages.lua
- The migration from /mycar: /mycars now also says where each car is parked ("parked at Pillbox Garage Parking" or "out"). Config.mycar (data/garages.lua, true now) lets /mycar bring a car out anywhere. Set it to false when you want garages to be the only way: /mycar then says to use a garage or the depot. /car (the free spawn for testing) is untouched
- /givecar <model> <player id> gives the car to somebody else (their id is the number the server shows for them), they get a message. The price at the end is now the third argument and only matters for a model that is not in data/vehicles.lua
- New /transfercar <number> confirm: give one of your cars to the nearest person. They get a message and press Y to accept; the car (and whatever is in its trunk and glovebox) moves to them. The car must be out of the garage, only the receiver can accept, an offer works once
- Under the hood: the server records which garage each car is in (server/garages.lua), the client tells it a car's class after spawning it, a short server-to-player message (frameos:tell), FrameOS.placeRoleOf for the garages
- tests/garage_test.lua and tests/garages_client_test.lua: parking, categories, the limit, depots and the fee, house garages and keys, /mycar on and off, giving and transferring cars, the circles and Y on the client

## 1.16.2 - Hills doors, /zoneinfo
- Hills doors updated to your seven (the two front doors, the garage-to-house door and the four back doors), with the zone ceiling at 82 (the version you pasted still had 76.4, which is below the wardrobe and the bed upstairs, so they could not show). Paste this file's Hills block over yours
- New /zoneinfo <place>: shows your height against the zone's floor and ceiling and tells you if a missing circle is the floor plan or the height
- /exportpresets now counts the stash, wardrobe and bed heights when it works out a zone's floor and ceiling, so a bed upstairs no longer ends up above the ceiling (and the ceiling is the highest point plus 3.5)

## 1.16.1 - Your walk-ins in, doorbell fix, /placedoor
- Your measured walk-ins are in data/walkins.lua: Auntie's house (aunt), the Hills house (hills) and the Sandy trailer (trailer). The Eclipse apartment is not a walk-in (it needs a teleport into its own interior, planned separately)
- Hills: the zone ceiling is raised from 76.4 to 82. The wardrobe and the bed are upstairs (76.75) and the tool had set the ceiling just under them, so they would not have worked
- Fix: the doorbell refused to ring when the door circle was inside the zone (all three placeholder circles are). Ringing works from anywhere at the door now
- New /placedoor <place>: stand outside the front door and save where the door circle (the menu) should be. /exportpresets gives x, y, z, h to put in the place's row in data/places.lua. The circles of aunt, hills and trailer are still the old placeholders, they are inside the houses
- tests: ringing with the circle inside the zone

## 1.16.0 - Walk-in places: real doors, zones, locks
- Walk-in places (Auntie's house, Trevor's trailer, any house MLO): you walk through the real door of the map instead of being moved into a shell. New data/walkins.lua. Each walk-in has a zone (the floor plan seen from above: corners, a floor and a ceiling), the circles inside (stash G, wardrobe H, rest E, owner only for the last two) and its real door objects. A walk-in with no zone is off and the place stays door only like before
- Door locks. The real doors start LOCKED for everybody. The owner or a key holder uses the new Door row in the door menu to unlock or lock them (the server tells every player, a new player gets the state when they join, nothing is saved: after a restart everything is locked). Giving the place up locks it. The doorbell works for walk-ins too: the owner or a key holder standing inside gets a notification and presses Y to open the door for 30 seconds (Config.placeDoorOpenSeconds)
- Being inside the zone counts as being at the place, so the stash, the wardrobe and resting work from anywhere in it (the door menu drops the stash, wardrobe and rest rows for a walk-in, just like for a shell)
- Config.inZone(zone, x, y, z) is a small zone helper (polygon plus floor and ceiling), no PolyZone needed, other features can use it later
- Measuring tools (admin test commands): /zoneadd <place> (a corner where you stand, drawn while you place), /zoneundo, /zoneclear, /walkspot <place> stash|wardrobe|rest, /doorinfo (aim at a door: model and spot, also printed in F8), /doorsave <place> (keeps the door you aim at, a double door is two saves), /doorclear. /exportpresets writes a full block per place to paste into Config.walkins
- tests: zones, locking and unlocking, the stash and resting from inside a zone, the doorbell for walk-ins, doors locking again by themselves, tests/walkins_test.lua for the client (doors start locked, the server opens them, the circles)
- Not in this one: garages (next, 1.16.1). The Auntie and trailer places are still placeholders until you measure them with the tools above

## 1.15.3 - Job spots in the file, shell door menu cleanup
- The courier and pimp spots are now in data/jobs.lua (courier at the docks, pimp at the motel end), so every game and every window sees them, not only the one you placed them in. To move one later: stand there, /setjobspot <job>, /exportpresets, paste the line in data/jobs.lua. The pimp spot stays off the map (criminal job). A spot you placed in game wins over the file, so there is a new /clearjobspot <job> that forgets it and goes back to the file
- With a shell, the place door menu no longer has the stash, the wardrobe or (when the shell has a rest spot) Rest and save. Those are inside now. Key holders just get Go inside. A free place no longer lists a stash either
- New optional shell spot rest (the bed): a circle inside, E to rest and save, owner only (new ask placeRest). Set it with /shellsave rest and paste the line in data/shells.lua. Until you set it, Rest and save stays in the door menu
- Fix: a guest let in through the doorbell still had the door menu open on their screen. It closes as they come in
- The motel room spots are the measured ones (exit, stash, wardrobe and the bed). Rest and save is now inside the room, so it is gone from the door menu. Two windows with rooms next to each other do not see each other (tested in game)
- tests: door menu closes when let in, the rest spot, owner only rest, the shell tests moved before the final summary line (they were not running)

## 1.15.2 - Players can hurt each other
- Fix: players could not damage each other, and guns would not even fire when aimed at another player. That is the game's default (other players count as friends); FrameOS never blocked it. basics.lua now turns on friendly fire (NetworkSetFriendlyFireOption) and the ped's own flag (SetCanAttackFriendly), on spawn and every 5 seconds (the ped changes with character and outfit changes)
- New setting Config.pvp (config.lua, default true). Put Config.pvp = false in local.lua for a co-op style server where nobody can hurt anybody
- This only allows the damage. Who is a cop or a crook, and what happens when you kill someone, comes later with jobs, gangs and heat
- tests/pvp_test.lua: on by default, off with the setting, set again on spawn

## 1.15.1 - /shellview puts you inside the shell
- Fix: /shellview left you standing on top of the shell. It now puts you at the shell's door inside it (your saved exit, else the new data/shellcatalog.lua, else the middle of the model), faces the right way and waits for the floor to load
- New data/shellcatalog.lua: the door spot of 120 shells, read from your qb-interior and k4mb1 files (data only, none of their code). standardmotel_shell is not in those files, so the motel uses the exit you measured
- A shell no longer needs enter: it defaults to exit (single door shells), and exit defaults to the catalog spot for the model. Stash and wardrobe fall back to the door too. The motel room in data/shells.lua is now filled in with your standardmotel_shell numbers and is ON
- tests: enter defaults to exit, exit defaults to the catalog

## 1.15.0 - Shell interiors, doorbell, private creator
- Shell interiors (the engine). A place can use a shell: a prop from a shell resource (your k4mb1 ones) that each game spawns far away from the map. The door is only a prompt: the owner or a key holder presses E at it and picks Go inside. Everybody in a place is in that place's own private instance (a routing bucket: room 5 is built at the same spot for everybody but nobody sees anybody else's, and there are no street peds or cars in it). Inside, circles for leaving (E), the stash (G) and the wardrobe (H). Logging out inside a room saves the door as your position, so you never come back under the map
- The doorbell. At a door that is not yours the menu offers Ring the doorbell. The owner or a key holder who is inside gets a notification and presses Y to let that person in; the guest joins the room, can look around and leave, but cannot use the stash or wardrobe. Nobody inside means nobody answers
- THE MOTEL ROOMS DO NOTHING NEW UNTIL YOU FILL IN THE SHELL. New data/shells.lua: Config.shells.motelroom has model = '' (off) and four spots (enter, exit, stash, wardrobe). Put the k4mb1 model name in and measure the spots with the new admin test tools: /shellview <model>, /shellsave enter|exit|stash|wardrobe, /shellleave, then /exportpresets. Config.shellOrigin is where shells are spawned (change it if you fall through the floor). A shell with no model is off, its places stay door only
- The character creator now runs in a private instance (a bucket of its own with no peds), so nobody sees you while you pick a face. You are put back in the world when you finish or cancel
- Fix: the screen went black for a second when you pressed E to switch the creator camera between face and full body. The creator starts at the motel, where the old public safehouse circle was, and E at that circle was also 'rest' (fade out and in). The public motel safehouse is removed from config.lua (the motel rooms replace it, and the spawn point is separate), and safehouse circles are now ignored while a menu has the screen
- tests: going in and out, bucket numbers, the stash and wardrobe from inside, the doorbell and letting people in, guests, a shell with no model, the creator bucket, the shell on the client

## 1.14.1 - Second test profile
- Testing with two game windows. Both windows have your license, so FrameOS loaded the same player file twice and the last save won (and the second window felt like the same character with different guns). Now a second connection with a license that is already in is refused, because two windows saving to one file can lose or duplicate items
- New setting Config.devSecondProfile (put Config.devSecondProfile = true in local.lua, it needs Config.testCommands on): the second window then gets its own character, bank, bag and places (a save called license#2 in playerdata/), its own position, health and weapons on your computer, and it is an admin too. Start the window you normally play with first. It never copies your old local saves, so no duplicated cash. Leave it off on a live server
- local.lua can now also set devSecondProfile (local.example.lua shows it)
- tests: the duplicate license refused, the second profile, its own file and admin rights, off when testCommands is off

## 1.14.0 - One owner per place, keys
- One owner per place. Who owns which place, the keys and the place stashes now live in one shared file, world/places.json (new world/ folder), so two players can no longer buy the same room or house, and a stash works while its owner is offline. The owner's own save still keeps a copy (what the menu shows), and it is rebuilt from the shared file when the owner joins
- Keys. The owner opens Keys in the place menu and gives a key to the nearest person (within 5 m), or takes one back. A key holder can open the stash; the wardrobe, resting, renting, paying and giving up stay with the owner. At most 5 keys per place (Config.placeKeysMax). A place that belongs to somebody else shows as Locked with the owner's name
- The stash belongs to the place, not to the player who opens it. Stashes from 1.13 are moved into the shared file the first time their owner joins (the place is claimed by that player). If rent is unpaid the place is unusable for key holders too, and nothing in the stash is deleted
- Giving up a place also removes its keys. The place is free for somebody else afterwards
- world/places.json is ignored by git (.gitignore) like the player files; back it up with the rest of the folder. An unreadable file is kept as a .broken copy and the server starts with an empty one
- tests: one owner per place, keys (give, take back, key holder and stash, owner offline), unpaid rent, old saves claimed once, the keys page

## 1.13.1 - Real motel doors, one motel icon
- The real motel doors: rooms 1 to 10 and 21 to 29 (the first floor) with your coordinates and door headings, replacing the three placeholder rooms (ids motel1 to motel10 and motel21 to motel29). Rooms 11 to 20 are upstairs and still to do. Rent is 500 a week each and the stash is 30 kg, change them in data/places.lua
- One map icon for the whole motel instead of one per room: places can share an icon with group = 'motel' (Config.placeGroups in data/places.lua). The icon is green when you have a room there

## 1.13.0 - Places you rent or own
- Places you rent or own. Motel rooms (weekly rent) and houses (bought once) from the new data/places.lua. Walk into the circle and press E: a menu shows the price, and once it is yours it offers Rest and save, Stash, Wardrobe, Rent paid for and Give it up. Map icons are yellow while a place is free and green once it is yours
- THE PLACES ARE PLACEHOLDERS (3 motel rooms next to your motel door, 4 houses and apartments). Replace their coordinates with your real doors and change the prices in data/places.lua. There are no interiors, the door spot is the whole place
- Rent: the first week is paid in cash when you rent. After that it is taken from your bank by itself every Config.placeRentDays (7) real days, also while you are offline. If the bank cannot pay, the place is locked (no stash, no wardrobe, no rest) until you pay at the door; nothing in the stash is lost. You are warned at spawn when rent is due within a day or a place is locked
- Giving up needs an empty stash. A bought place pays back half the price (Config.placeRefund), a rented one nothing. Config.placesMax (4) is the most places one player can have
- The stash is now per place and per owner (new server/places.lua, the stash check in server/storage.lua). The shared safehouse stash (G at the safehouse circle) is gone; the safehouse circle keeps its free rest and wardrobe. Things you put in the old shared stash stay in your save file but can no longer be opened
- The wardrobe works at your places too (server kind 'place'). New FrameOS.openWardrobe(kind, ref) and FrameOS.rest for other modules
- tests: renting, buying, rent taken from the bank, locking after missed rent, paying to unlock, giving up, the limit, other players locked out, the place menu

## 1.12.2 - Looping store animations, barber idle
- Barber idle is now the game's standing impatient scenario (no prop in the hands), with the tattoo shop wait as a backup. Both are listed in data/clothes.lua (Config.clothesAnims barber and barber2), and you can use any scenario or animation from your emote list there
- Clothing store animations now repeat until you change to another slot or leave, instead of playing once. Female characters use the female clothing animations (names ending in F in Config.clothesAnims)

## 1.12.1 - Barber idle
- Barber: the idle animation did not show. It now tries the creator idle first, and if that does not play it uses a standing idle (Config.clothesAnims barber2 and barber2F in data/clothes.lua), and it starts again by itself if it stops while you pick. There is no real chair: the barber spots are only circles on the ground, sitting in a chair needs a chair prop or an MLO and is on the wishlist

## 1.12.0 - Store animations, storage by vehicle
- Clothing stores play a GTA Online style animation when you change a slot (top, undershirt and arms try a shirt on, legs try trousers, shoes try shoes, hat and glasses use the glasses animation). At the barber your character sits in the creator idle while you pick. Everything is in data/clothes.lua (Config.clothesAnimations = false turns it off, Config.clothesAnims and clothesAnimFor choose them). A wrong or missing animation is just skipped
- Storage by vehicle: gloveboxes now depend on the vehicle too. Bikes and bicycles have no trunk and no glovebox (the prompt is not shown and the server refuses it, with 'This vehicle has no trunk' or 'no glovebox'). Config.gloveboxWeights sets glovebox size by category (supercars 3 kg, vans 8 kg, bikes none)
- Work vehicles: new categories Utility (120 kg), Commercial (200 kg) and Industrial (300 kg) in Config.trunkWeights. Use those category names in data/vehicles.lua when trucks are added. Vans stay at 100 kg
- One-off sizes: Config.trunkByModel and Config.gloveboxByModel in data/storage.lua override a single model (example in the comment, 0 means none)
- tests: bike has no trunk or glovebox, a car has a glovebox, model overrides, the animations

## 1.11.1 - More bags
- Config.bags gets the bags 81, 82, 85 and 86 that the 1.11.0 test missed. Their kg and price are guesses, change them and the names in data/storage.lua

## 1.11.0 - Bags that carry more
- Bags that carry more: the bag you wear (clothing slot 5) adds to what you can carry. With no bag the limit is Config.bagWeight (now 20 kg, it was 30). Config.bags in data/storage.lua lists the bags: drawable number, name, extra kg and extra price. The four entries there are PLACEHOLDERS, put your own bag numbers in (/clothinfo shows the number of the bag you wear). Any bag not listed is only for looks
- The server works the limit out from the bag saved on your character (FrameOS.bagLimit in server/economy.lua), so it cannot be faked from the client. It is used for shop purchases and for moving items into your bag from a trunk, glovebox or stash. The limit is sent to the client for the stash screen and the bag readout
- Clothing store: a capacity bag costs its listed price on top of the store price, and the Bag row shows its name, kg and price. Taking the bag off never deletes anything, you just cannot add more until you are under the limit
- tests: bag limit, the bag price and the over-limit case

## 1.10.1 - Clothes keep their arms and top
- Fix: after buying clothes and relogging, your top, undershirt and arms went back to default. Clothes are now put on in a fixed order: top first, then undershirt, then arms, then everything else (the game can reset the arms and undershirt when a top goes on, and the arms were being set before the top). Fixes the same thing for the creator and wardrobes
- tests: creator test checks the order

## 1.10.0 - Clothing stores, barbers, wardrobes
- Clothing stores, barbers and wardrobes. The places come from your old config (data/clothes.lua): 15 clothing stores, 7 barbers and 15 outfit changers, with map icons. Walk into the circle and press E
- Clothing store: your own character on a camera, a row per slot (hat, glasses, ear piece, mask, top, undershirt, arms, legs, shoes, neck, bag, watch, bracelet), each with a variant row. Buy takes one flat price (Config.clothesPrice, 150) and only if something changed. Walking away without buying puts your old clothes back
- Barber: hair style, hair color, highlights, eye color, facial hair, eyebrows, makeup, blush, lipstick and chest hair (Config.barberOverlays). Flat price (Config.barberPrice, 60), no charge if nothing changed. Face shape, parents and skin stay creator only
- Wardrobe: save what you wear into one of 5 slots (Config.wardrobeSlots), wear, rename or delete, always free. At the wardrobe spots and at every safehouse (press H). Saved outfits are in d.wardrobe, sent to the client with the rest of your data
- The server checks everything (new server/clothes.lua): you must really stand at that store, barber or wardrobe, only the allowed slots or overlays are taken from the client (a hat cannot sneak in a hair change), the price is taken before anything is saved, and you need the cash
- New modules/menu.lua: the shared menu (rows, key repeat, camera, controls). The creator now uses it too, nothing changes for you except that holding Shift moves number rows in steps of 10. FrameOS.cleanLook is new in server/character.lua and shared by the creator and the barber
- data/clothes.lua is new (add to your repo), and fxmanifest.lua lists the new files. config.lua is unchanged
- tests: server checks for stores, barbers and wardrobes, new tests/clothes_test.lua that plays the three menus, creator test still passes on the shared menu

## 1.9.2 - Your own settings survive updates
- New local.lua (copy local.example.lua): your own admin ids and the import switch live there, are read by the server after config.lua, and are never part of an update, so copying a new version over your folder can no longer wipe your admin id. Only admins, importEnabled and importCashMax can be set from it
- Fix: after an update replaced config.lua, Config.admins was empty again, so /creator could open but Finish said 'You already have a character'. /creator now tells you up front when you are not an admin
- New /saveclothes (admin test command): saves what you are wearing right now as your character's outfit, checked by the server. It is how starter outfits get tuned until the clothing stores exist. (/cloth on its own is a local test command: your saved character outfit is put back at every spawn, by design)
- tests: local.lua loading (and that it cannot run anything but set those three settings), saveClothes

## 1.9.1 - Every parent face, with names
- The creator now offers every parent face the game has, with names: fathers 0 to 20 plus John, Niko and Claude (42 to 44), mothers 21 to 41 plus Misty (45). The Mother and Father rows show the name and the game's number, for example Sophia (31) and Santiago (16)
- The parent lists live in data/character.lua as { number, name }. The server only accepts numbers from those lists (a father number sent as a mother, or a number that does not exist, becomes the first in the list)
- Characters saved with 1.9.0 stay valid
- CHANGELOG.md repaired: it was missing the entries for 1.6.2 to 1.9.0
- tests: parent checks on the server and a creator test that walks the Mother row to the special mother and back

## 1.9.0 - Freemode character and creator
- Freemode character and creator. On your first join (no character yet) a camera frames your ped and a menu on the left lets you set name, gender, parents and how much you take after each, 20 face sliders, skin overlays, hair and highlights, eyebrows, facial hair, chest hair, eye color, makeup and a starting outfit. Left/Right change values (hold to go faster), A/D turn the ped, E switches between face and full body camera. Nothing is saved until Finish
- The character is saved on the server under d.character (name, sex, look, outfit). server/character.lua checks every number against data/character.lua and keeps only a cleaned copy: a modified client cannot save anything the creator could not make. A player with a character cannot change it; an admin can while Config.testCommands is on (/creator)
- Your saved character is put on you at every spawn (modules/character.lua), before position and weapons are restored. Numbers are checked against what the game really has, so a bad number becomes the biggest real one instead of a missing shirt
- The old local ped and outfit are ignored once a character exists (outfit.lua main outfit and state.lua outfit restore skip). /ped and the other outfit test commands still work for testing
- The HUD text and radar hide while the creator is open (FrameOS.uiHidden)
- New data/character.lua: models, face lists, overlay list, hair and eye ranges, starter outfits. The starter outfit numbers are a first guess, adjust them with /clothinfo and /cloth
- New commands: /creator (admin test command), /whoami. FrameOS.characterName(source) on the server for later modules
- tests: server tests for the character checks, new creator_test.lua that plays the menu with scripted key presses

## 1.8.0 - Store, one corner renderer, module map
- New server/store.lua: the one place saved data files are read and written (FrameOS.store.read / write / copy / setAside). Player saving, daily backups and .broken copies now go through it. File names and folders are unchanged, so nothing is migrated. A database later only has to replace this file
- The top right text (money, job line, hunger and thirst line) is now one renderer, FrameOS.corner in core.lua: three per-frame threads became one, and the lines stack without overlapping
- New MODULES.md: what every server and client file owns, offers and needs, rules for adding a module, and the known tangles
- Loop check: every other per-frame loop is a menu, a short loading wait, or sleeps when nothing is near. Nothing else needed changing
- tests: store tests added to server_test.lua, new corner_test.lua

## 1.7.0 - Hunger and thirst
- Hunger and thirst, kept on the server (d.needs, 0 to 100). The server lowers them once a minute (Config.needs); food and drink items raise them (food = and drink = in data/items.lua)
- Nothing is drawn while you are fine. A small orange line (Hungry, Thirsty, Starving, Dehydrated) shows under the job text when one is low, and you get one notification as you cross the line. /needs shows the numbers
- Health regen follows your needs: normal speed when fed, slower when getting low, none when very low. At 0 you slowly lose health but never below a floor, so it cannot kill you
- Eating and drinking play an upper-body animation (you can still walk). Food or drink is refused, and not used up, if you are not hungry or thirsty
- New commands: /eat and /drink (use the item that fills the most), /needs, /setneeds (admin test command). /use also works for food and drink
- Waking up at the hospital lifts hunger and thirst to at least 50. Modules can now hook into that with FrameOS.onRespawn on the server
- tests/server_test.lua covers needs; tests/client_test.lua checks the regen and starving rules

## 1.6.2 - Safety sweep
- New players start unarmed: Config.loadout is empty. The old kit is now Config.testLoadout, used only by the /guns test command
- Shops, the garage and ped changes can no longer freeze: models load through FrameOS.loadModel with a 5 second limit (a car that would not load used to hang the shop menu with you frozen)
- A player file that fails to write is no longer marked saved; it stays queued and is retried, and the failure is printed
- A player file that parses but is not a table is treated as broken (copied to .broken) instead of crashing the load
- Request timers are cleared when a player leaves (server ids get reused); the hourly job cap is tracked per license so leaving and rejoining cannot reset it
- The client asks the server for its data again if the first hello is lost (up to 5 tries) and says so if it never arrives
- The log file is set aside at 400 KB instead of 2 MB, because the whole file is re-read on every write
- tests/server_test.lua: runs the real server files against a pretend FiveM (saving, bank, ATM limit, job cap, trunks)

## 1.6.1 - Storage fixes from testing
- Shift+Enter in storage now moves as many as fit instead of failing with 'bad request' on a big stack; the server limit per move is 1,000,000
- Glovebox prompt only shows when the car is nearly stopped (no distracting prompt while driving)
- Shorter help line in the storage menu so it no longer cuts off
- Removed the duplicate Config.testCommands line in config.lua

## 1.6.0 - Storage: bag weight, trunks, gloveboxes, stashes
- Storage: one container idea (a list of item -> count kept on the server) used for your bag, car trunks, car gloveboxes and safehouse stashes
- Weight limits (data/storage.lua): bag 30 kg, glovebox 5 kg, trunk by vehicle category, stash 100 kg; shops refuse when your bag is too heavy
- Trunk: stand at the back of a car you own and press E. Glovebox: sit in it and press G. Stash: at a safehouse circle press G
- Two-list menu (You / container): Left and Right switch, Up and Down choose, Enter moves one, Shift+Enter moves all
- Storage is kept by the car's plate in your save file, never filtered or cleared on load, and a car can't be sold until its trunk and glovebox are empty
- New requests storageOpen and storageMove (server/storage.lua) check ownership, place, weight and log every move; /inv shows weight

## 1.5.0 - Banking and ATMs
- Banking: 8 bank counters (blip, E to open) and ATMs found by their prop model anywhere on the map
- Deposit and withdraw with quick amounts, everything possible, or a typed amount
- ATM withdrawals are capped per day (Config.atmDailyLimit, default $5,000); banks have no cap; putting money in is never capped
- The account lives on the server (new 'bank' request): checks cash, balance, bank position and the daily limit, logs everything
- New data/banks.lua for banks, ATM models, limit and amounts; test command /setbank (admin)

## 1.4.1 - Data safety and pimp animations
- Import no longer throws data away: cars are kept even if the model is not in the Vehicles list, and the cash cap is a setting (Config.importCashMax, default 2,000,000)
- Config.importEnabled: turn the import OFF before sharing the server
- Daily backup of every player file in playerdata/backups/
- Admin /givecar <model> [price] to put a car in someone's garage (restore a lost car)
- Added the Ellie to data/vehicles.lua
- Pimp job: girls and customers now play scenario animations while waiting, riding to pickup, collecting and talking (lists in data/jobs.lua, swappable)

## 1.4.0 - Server foundation, stage 2: money and purchases
- Money, the bag, owned cars and job rank now live on the server (server/economy.lua); the client only shows what it is sent (FrameOS.data)
- Buying items and cars, selling a car, using an item, cash pickups, the hospital bill and job pay are all requests the server checks: shop and position, stock, price, cooldowns, payout limits, an hourly job cap
- One-time import of the cash, bag, cars and job rank saved on your own computer (capped, logged, only once)
- givecash, setcash and giveitem go through the server and need admin; Config.admins and /myid
- Cash changes show as +$ or -$ from one place
- Every purchase, payout and refusal is written to logs/frameos.log

## 1.3.0 - Server foundation, stage 1
- Server foundation, stage 1: server/core.lua with saved player data (one readable JSON file per player), a request system (FrameOS.onAsk / FrameOS.ask), rate limits, a log file and an admin check
- Data files (config, items, vehicles, shops, jobs) now load on both the server and the client
- Config.admins and /myid; the preset export checks FrameOS.isAdmin
- Test command /serverstatus shows what the server has saved for you
- Nothing is moved to the server yet: cash, items, cars and jobs still save on your computer until the next stages

## 1.2.2 - Criminal job spots are hidden
- Criminal jobs get no map icon at their clock-in spot (nobody can watch the map for crime); their girl and customer blips are local to your screen while you work

## 1.2.1 - Pimping job fixes
- Pimping peds are local-only (not networked), so players at the same pickup cannot get doubled or desynced peds
- A girl that spawns dead, vanishes, or dies while waiting is replaced quietly and your streak stays
- Rival gang difficulty settings in data/jobs.lua: rivalCount, rivalAccuracy, rivalAttackDistance (accuracy lowered to 25-40)

## 1.2.0 - Pimping job
- Pimping job (modules/jobs/pimp.lua), rewritten from scratch as a job-engine job: girls, customers, payday, problem customers, rival gangs
- All pimping settings, ranks, ped models, names and text live in data/jobs.lua under Jobs.pimp
- Paid per customer with a streak bonus; reputation rank sets how many girls work for you (2 to 5)
- Engine: jobs without every are not paid by the timer, FrameOS.jobRank, rep never below 0
- /setjobspot <job> places a clock-in spot where you stand, saved and included in /exportpresets
- FrameOS.message: text-message style notification with a sender

## 1.1.0 - Job system and the Courier job
- Job engine (modules/jobs.lua): clock in at a spot with E, one job at a time, payouts only while the job is active, idle clock-out, reputation and ranks, on-duty line under the cash counter
- data/jobs.lua: jobs as plain data (label, kind, spot, pay, interval, ranks)
- First job: Courier (drive and keep moving) at Legion Square
- FrameOS.jobPay is the one place job money is given out, ready for server-side pay later
- Commands: /clockout and /jobstats for players, /job <name> for testing

## 1.0.0 - Player and world review pass
- Help prompts draw for one frame only, so they vanish as soon as you leave range (the ghost motel prompt)
- Dying clears your wanted level
- Loading saved state waits for the ground (FrameOS.placePed) so you cannot fall through the map
- Saving keeps your last grounded spot instead of a mid-air one
- HUD refreshes street name and watch twice a second instead of every frame
- Game clock is saved and continues on relog (Config.saveClock)
- Weather cycle from a pool (Config.weatherCycle, weatherPool, weatherEvery)
- Resting at a safehouse saves your state
- Cash pickup comes back after 30 minutes (Config.pickupCashRespawn)

## 0.9.0 - Shops and vehicle ownership review pass
- Shops close when you die and only open while you are on foot
- /sellcar needs confirm on the end
- Owned cars save an id, a plate and two colors and come out with them (older saved cars are given some once)
- Rob's Liquor and Del Vecchio sell a liquor list, Don's a country-store list, 24/7 and LTD keep the full list
- Exotic dealership marked blocked by the MLO; notes added about the spawn and preview spots

## 0.8.0 - Money and items review pass
- Cash is whole dollars only; zero and negative amounts are ignored
- /inv skips items that no longer exist; old saved names are migrated
- Items renamed to GTA ones (Burger Shot, Cluckin Bell, eCola, Sprunk, Pisswasser); Fitbit removed
- Every item has a weight field for the coming storage rework
- Buying a weapon you already carry is blocked
- Hospital bill lowered to $250

## 0.7.0 - Test switch, vehicle-aware blip, trunk parked
- Config.testCommands now covers every cheat, teleport, debug and build command (FrameOS.testCommand)
- Car blip hides while you are inside, named after the model, icon by vehicle type
- Weapon-wheel trunk parked behind Config.trunkWeapons = false
- Tested in game: shops, data files, bag, respawn, watch clock, blips

## 0.6.0 - Typed shops, shop presets, respawn height fix
- Two shop types: items and vehicles, with stock lists
- 36 preset stores from the old qb shop config plus two dealerships
- Respawn ground check fixed (no more rooftop spawns)
- Blips for shops, safehouses, hospitals and your car
- Clock that only shows with a watch, time that moves
- Trunk reworked (third attempt)

## 0.5.0 - Item and vehicle data files, bag
- data/items.lua, data/vehicles.lua, data/shops.lua first pass
- Inventory bag with /inv and /use
- Presets folder and respawn tweaks

## 0.4.0 - Owned cars, showroom shop, death and respawn
- Owned vehicles (mycars, mycar, sellcar)
- Showroom shop you place with /setshop
- Death screen and hospital respawn
- Server-side export of presets

## 0.3.0 - Trunk weapons, IPL loader, saved state
- First weapon-wheel trunk
- IPL loader with removal list
- Saved state: ped, health, armor, weapons and position survive a relog

## 0.2.0 - Cash, pickups, safehouses
- Cash counter and money formatting
- Health, armor and cash pickups you can place
- Safehouses with /home
- HUD: minimap only in vehicles, bars hidden

## 0.1.0 - Core, world, HUD, outfits, spots, garage
- FrameOS core: notifications, saving, command list, spawn hook
- World: clock and weather, HUD readout, outfits and ped swap, saved spots
- Garage-lite car spawning, basic essentials (heal, armor, guns)

