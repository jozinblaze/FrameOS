-- garages on the server: parking, taking out, the depot, house garages, giving a car away
local fails = 0
local function check(c, m) if c then print('ok   ' .. m) else print('FAIL ' .. m); fails = fails + 1 end end
local handlers, players, spots, tells, roles, events = {}, {}, {}, {}, {}, {}
Config = { places = { motel1 = { name = 'Room 1' } } }
vector3 = function(x, y, z) return setmetatable({ x = x, y = y, z = z }, { __sub = function(a, b) return setmetatable({ x = a.x - b.x, y = a.y - b.y, z = a.z - b.z }, getmetatable(a)) end, __len = function(a) return math.sqrt(a.x ^ 2 + a.y ^ 2 + a.z ^ 2) end }) end
dofile('data/garages.lua')
FrameOS = { onAsk = function(name, fn) handlers[name] = fn end,
    getPlayer = function(s) return players[s] end, idOf = function(s) return players[s] and players[s].license end,
    eachPlayer = function(fn) for s in pairs(players) do fn(s) end end,
    markDirty = function() end, push = function() end, log = function() end, characterName = function(s) return 'P' .. s end,
    placeRoleOf = function(license, id) return roles[license .. id] end,
    takeCash = function(s, n) if players[s].cash >= n then players[s].cash = players[s].cash - n return true end return false end }
function GetPlayerPed(s) return s end
function GetEntityCoords(s) return vector3(spots[s].x, spots[s].y, spots[s].z) end
function TriggerClientEvent(name, s, ...) events[#events + 1] = { name = name, src = s, args = { ... } } end
function AddEventHandler() end
dofile('server/garages.lua')
local function ask(name, s, ...) return handlers[name](s, ...) end
local function newPlayer(s, license, cars)
    players[s] = { license = license, cash = 1000, owned = cars, nextCarId = 10, storage = {} }
    spots[s] = { x = 0, y = 0, z = 0 }
end
newPlayer(1, 'lic1', { { id = 1, model = 'panto', name = 'Panto', plate = 'AAA111' }, { id = 2, model = 'buzzard', name = 'Buzzard', plate = 'BBB222' } })
newPlayer(2, 'lic2', {})
local pill = Config.garages.pillboxgarage
local depot = Config.garages.depotLot
check(pill and pill.kind == 'public' and #pill.spawns == 5, 'the public garage list is loaded from the data file')
check(Config.vehicleCategory(15) == 'air' and Config.vehicleCategory(14) == 'sea' and Config.vehicleCategory(0) == 'car', 'classes map to categories')

spots[1] = { x = 0, y = 0, z = 0 }
check(ask('garageList', 1, 'pillboxgarage').ok == false, 'far from the garage: nothing')
spots[1] = { x = pill.x, y = pill.y, z = pill.z }
local r = ask('garageStore', 1, 'pillboxgarage', 1, 0)
check(r.ok and players[1].owned[1].garage == 'pillboxgarage', 'park a car in a public garage')
check(ask('garageStore', 1, 'pillboxgarage', 1, 0).ok == false, 'it is already parked')
check(ask('garageStore', 1, 'pillboxgarage', 2, 15).ok == false, 'a helicopter does not fit a car garage')
r = ask('garageList', 1, 'pillboxgarage')
check(r.ok and #r.cars == 1 and r.cars[1].plate == 'AAA111' and r.used == 1, 'the garage lists the parked car')
check(ask('garageTake', 2, 'pillboxgarage', 1).ok == false, 'somebody else cannot take it')
r = ask('garageTake', 1, 'pillboxgarage', 1)
check(r.ok and r.car.plate == 'AAA111' and players[1].owned[1].garage == nil, 'take it out again')
-- the limit
Config.garagePublicMax = 1
players[1].owned[3] = { id = 3, model = 'blista', name = 'Blista', plate = 'CCC333' }
check(ask('garageStore', 1, 'pillboxgarage', 1, 0).ok, 'park one')
check(ask('garageStore', 1, 'pillboxgarage', 3, 0).ok == false, 'the limit per garage')
Config.garagePublicMax = 10
-- another garage does not give it back
local other = Config.garages.motelgarage
spots[1] = { x = other.x, y = other.y, z = other.z }
check(ask('garageTake', 1, 'motelgarage', 1).ok == false, 'a car comes out of the garage it was parked in')
-- the depot
spots[1] = { x = depot.x, y = depot.y, z = depot.z }
r = ask('garageList', 1, 'depotLot')
check(r.ok and #r.cars == 2 and r.fee == Config.depotFee, 'the depot lists the cars that are out')
players[1].cash = 10
check(ask('garageTake', 1, 'depotLot', 3).ok == false, 'the depot wants the fee')
players[1].cash = 1000
r = ask('garageTake', 1, 'depotLot', 3)
check(r.ok and players[1].cash == 1000 - Config.depotFee, 'the fee is paid and the car comes out')
check(ask('garageStore', 1, 'depotLot', 3, 0).ok == false, 'a depot does not keep cars')
-- the helicopter only in an air depot
ask('carClass', 1, 2, 15)
check(ask('garageList', 1, 'depotLot').cars[1].plate ~= 'BBB222' and #ask('garageList', 1, 'depotLot').cars == 1, 'the car depot hides the helicopter')
-- a house garage
Config.placeGarages.motel1 = { x = 500, y = 500, z = 10, capacity = 1, spawns = { { x = 501, y = 500, z = 10, h = 0 } } }
spots[1] = { x = 500, y = 500, z = 10 }
check(ask('garageStore', 1, 'place:motel1', 3, 0).ok == false, 'no key, no house garage')
roles['lic1motel1'] = 'owner'
check(ask('garageStore', 1, 'place:motel1', 3, 0).ok, 'the owner parks at the house')
check(ask('garageStore', 1, 'place:motel1', 1, 0).ok == false, 'the house garage capacity')
roles['lic1motel1'] = nil
spots[1] = { x = depot.x, y = depot.y, z = depot.z }
check(#ask('garageList', 1, 'depotLot').cars == 1 and FrameOS.carLocation('lic1', players[1].owned[3]) == nil, 'lose the key: the car counts as out again')
roles['lic1motel1'] = 'owner'
FrameOS.carsLeaveGarage(players[1], 'place:motel1')
check(players[1].owned[3].garage == nil, 'giving the house up frees its cars')
-- /mycar
Config.mycar = false
check(ask('carOut', 1, 1).ok == false, 'with Config.mycar off /mycar is refused')
Config.mycar = true
players[1].owned[1].garage = 'pillboxgarage'
check(ask('carOut', 1, 1).ok and players[1].owned[1].garage == nil, 'with it on /mycar brings a parked car out')
-- giving a car away
players[1].owned[1].garage = 'pillboxgarage'
check(ask('carTransfer', 1, 1).ok == false, 'a parked car cannot be given away')
players[1].owned[1].garage = nil
spots[1] = { x = 0, y = 0, z = 0 }; spots[2] = { x = 100, y = 0, z = 0 }
check(ask('carTransfer', 1, 1).ok == false, 'nobody close, no offer')
spots[2] = { x = 2, y = 0, z = 0 }
players[1].storage['trunk:AAA111'] = { burger = 2 }
r = ask('carTransfer', 1, 1)
check(r.ok and events[#events].name == 'frameos:carOffer' and events[#events].src == 2, 'the person next to you gets the offer')
check(ask('carTransferAccept', 1).ok == false, 'only the receiver can accept')
r = ask('carTransferAccept', 2)
check(r.ok and #players[2].owned == 1 and players[2].owned[1].plate == 'AAA111' and players[2].owned[1].id == 10, 'accepting moves the car')
check(players[2].storage['trunk:AAA111'] and players[2].storage['trunk:AAA111'].burger == 2 and not players[1].storage['trunk:AAA111'], 'the trunk goes with it')
check(#players[1].owned == 2, 'the old owner no longer has it')
check(ask('carTransferAccept', 2).ok == false, 'an offer is used once')
print(fails == 0 and '\nALL PASSED' or ('\n' .. fails .. ' FAILED'))
os.exit(fails == 0 and 0 or 1)
