# MutExtras

MutExtras adds the **29th's custom roles, weapons and equipment** to the game, lets you **change which factions fight each other**, and puts **rank and unit patches on helmets**. It also carries a handful of small fixes (sounds, HUD, ammo areas). The spectator view, map drawing and the map fixes for big teams are in MutCMenu.

## Contents

1. What it adds
2. Roles and loadouts
3. Weapons and equipment
4. Factions
5. Helmet patches
6. Fixes and small improvements
7. Free look
8. Commands
9. Settings
10. Works with other mods
11. Engineer fortifications
12. The Bird Dog plane
13. The Plymouth sedan
14. The M102 howitzer
15. Tanks
16. The M35A2 truck
17. The Land Rover
18. The M113A1 ACAV

---

## 1. What it adds

| Feature | In short |
| :--- | :--- |
| AIT roles | Roles that match the 29th's internal structure |
| MACV-SOG roles | Special operations roles with captured weapons |
| Custom weapons and kit | Extra ammo, extra grenades and mines, special variants |
| Faction switching | Put any Southern force against any Northern force |
| Helmet patches | Rank and unit patches that everyone can see |
| Salute and lineup role | A salute animation and a role for formations |
| Quality-of-life fixes | Sound, HUD, map icon and vehicle fixes |
| Free look | Hold a key to look around without moving your aim, like Arma or Squad, with your own body visible below you |
| Bird Dog plane | The O-1 Bird Dog spotter plane as an aircraft anyone can fly, with a plane's handling |
| Plymouth sedan | A 1950s civilian car anyone can drive, with room for four (in development) |
| M102 howitzer | A 105 mm field gun for a gunner and a loader that fires high-explosive shells (in development) |
| Tanks | The M48A3 Patton for the South and the T-54 for the North, each for a crew of four (in development) |
| M35A2 truck | The 2 1/2-ton army truck as a transport: a driver, a passenger and twelve soldiers on the benches in the back (in development) |
| Land Rover | The Australian Army's Land Rover with an M60 on a post: a driver, a gunner and three passengers (in development) |
| M113A1 ACAV | The armoured cavalry M113 with a .50 cal and two M60s behind shields: a driver, three gunners and four passengers (in development) |

## 2. Roles and loadouts

- **AIT roles** (`bAITRoles`): replaces the normal role list with roles matching the 29th's internal structure. Roles exist for each force: PAVN, NLF, US Army, USMC, Australia and ARVN. Each force gets Rifleman, Light, Machine Gunner, Combat Engineer, Sniper, Support/Radioman and Commander roles, plus a tank crew role.
- **MACV-SOG roles** (`bMACVSOGRoles`): a special operations set for the Southern team (Rifleman, Light, Machine Gunner, Combat Engineer, Sniper, Support) with captured and specialised weapons, such as a suppressed XM21 and the MACV-SOG XM177E1 with 7 magazines. Turning this on also turns the AIT roles on.
- **Both can be on together.** The roles appear in the role selection screen.
- **Unlimited slots:** every role has no limit, except the commander (9).
- **Tank crew roles:** a tank crew role is added for both teams.
- **Pilot roles:** the pilot and transport pilot roles are added for the Southern team on maps that have pilots.
- **Lineup role:** a role for formations. It carries an M1 Garand and a "holster" item that plays a salute and a standing-at-attention pose. The pose stops when you move, crouch, go prone or change weapon, and it never cuts off the game's own moves (stance changes, bayonet stabs).
- **Light ARVN** carries the game's own 30-round XM177E1 with 4 magazines. The 7-magazine XM177E1 is for the MACV-SOG roles only.
- **Role loadout list:** every role's weapon options are listed in `old docs/roleinfo_loadouts.csv`.
- **Two primaries:** a role whose secondary weapon is really a primary weapon (for example the Australian Combat Engineer's setup) can carry two primaries.
- **More placeable equipment:** the carry limit for placeable items is raised to 6.

## 3. Weapons and equipment

- **Ammo crates:** Radioman/Support roles can place a **resupply crate** (a US crate for the South, a VC crate for the North). You can place one at a time, at least 30 meters from any other crate, and nearby teammates are resupplied from it. A crate fills a soldier up at once (every missing magazine, bandages and carried ammo), then gives him nothing for **30 seconds**. The wait shows on the HUD as the game's own resupply cooldown icon. Explosives wait longer: rounds for grenade launchers (the M79, the MAS-49's rifle grenades) and rocket launchers (the RPG) come back once a minute, and so do grenades, satchels and the like. A rifle grenade weapon still gets its rifle magazines while its grenades wait. The waits go with the soldier, so walking to another crate doesn't skip them. A crate holds enough for 10 magazines (a round of grenades counts as one magazine; bandages and carried ammo cost less), then it is empty. Admins can remove every placed crate on the map, standing, empty or destroyed, with `mutate clearammocrates`; their placers can then place a new one. **Any explosive can destroy a crate:** grenades, rockets, satchels, mines, artillery, tank shells and other mods' explosives all damage it from any side or angle, and one going off within about 2 meters destroys it. Napalm destroys it at once. Bullets, fire and gas don't hurt it.
- **Bigger loads:** four claymores, four tripwire traps, four fougasse mines, three molotovs, four smoke grenades for the MACV-SOG roles, an M60 with extra magazines, and 200-round MG34 and RPD belts.
- **Special M79:** a grenade launcher variant whose alternate fire shoots a white phosphorus grenade.
- **RPG-7 against vehicles:** the RPG rocket is changed so a tank is **destroyed after a few hits** (a light tank 3, a T-26 4, a T-28 5, a 53-K 1, and so on). The ACAV, helicopters and skis are not affected.
- **Satchel charge:** a heavier satchel (500 damage, large radius, 7 second fuse).
- **Other weapons:** MACV-SOG variants of the AK, M1A1, M2 Carbine, M3A1, M40, M60, RPD and XM21, Type 56 AK variants, and a few experimental weapons (CIWS, RPPG).
- **Helicopters:** the Cobra, Loach, Huey and Bushranger used by the Builder menu are the 29th's versions. They work with the pilot roles, and the Loach's enemy spotting works with them.
- **Capture the Flag flags** are now part of MutCMenu (see its README), because they depend on its `bLoadWW2` and `bLoadWW` settings and its admin list.

## 4. Factions

By default the map decides who fights whom. Turn **`bUseDefaultFactions` off** to pick the forces yourself:

| Setting | Choices |
| :--- | :--- |
| `MyNorthForce` | PAVN (0) or NLF (1) |
| `MySouthForce` | USA (0), USMC (1), Australia (2) or ARVN (3) |

Examples: ARVN against NLF, or USMC against PAVN. The choice is sent to every player as they join.

## 5. Helmet patches

Players can wear a **rank patch** and a **unit patch** on their helmet, and everyone sees them.

- A player sets their own with `mutate changerank <rank>` (for example `cpl`) and `mutate changeunit <unit>` (for example `DP2S4`).
- Admins can set another player's patches from the CMenu **Manage Players** menu.
- The server saves each player's patches against their Steam ID and puts them back every time they join. The patches are never stored on the player's own computer.
- *(In development)* New squad patches for 29th ID units.

## 6. Fixes and small improvements

- **Round-start voice lines muted:** the commander speech and the spawn-in chatter at the start of a round are muted. Set `bAllowIntroVO` to keep them. The game queues these lines only a split second before they play, so they are checked for every frame (a slower check let some through).
- **Ambient sound fix** (`bEnableAmbientSoundFix`): the map's background sound (wind, birds, crickets, streams) plays once for every player. Each player's game looks at how the map starts it. A map that only starts it on the server would leave players in silence, so it is started for them, once. A map that starts it on each player's game is left to do so. A map that starts it again later (some start it each time the round's music ends) would play it twice, so it is restarted then and plays once. A player who joins mid-round on a map that waits for the round's music gets it after 90 seconds.
- **Resupply HUD:** the "resupplied" icon clears from the weapon display after resupplying a machine gun.
- **Ammo areas for both teams:** ammo resupply areas work for either team.
- **Vehicles follow their driver:** a vehicle takes the team of whoever drives it, so either team can use it.
- **Team switching any time:** players are not made to wait before switching teams, on WW2, Winter War and GOM maps too.
- **Wind for smoke:** smoke drifts on the wind, and a map without a wind direction gives it none. MutExtras gives such a map a wind direction, facing a random way each time the map loads, or the way picked with `WindDirection`. With `bOverrideMapWind` the map's own wind is turned that way too (it keeps its strength). Turn the added wind off with `bDisableAddedWind`. Changes take effect from the next map. (How the smoke looks can only be checked by playing.)
- **Primary weapons in tunnels** (`bTunnelPrimaries`, off by default): the game makes southern players switch to a pistol, or lower their weapon, inside the northern team's tunnels. With this on, they keep using their primary weapons there. Admins can switch it with `mutate tunnelprimaries` or on the **Tunnels** settings tab; it applies at once, also to anyone already in a tunnel.
- **Maps keep the roles' weapons** (`bKeepMapSpawnLoadouts` keeps the map's way, off by default): a few maps take away every player's weapons as they spawn and hand out their own. Rice Elevator gives both teams a Mosin, one grenade, the tunnel tool and binoculars, whatever role they picked, the AIT roles included. MutExtras stops this when the map loads, so each role spawns with its own weapons. A map that only adds an item on spawn is left alone. Changes take effect from the next map.
- **Bot commands:** `addbots` adds bots even when a team has no free roles, and `removebots` removes them.

## 7. Free look

Hold your free look key and the mouse turns your head instead of your aim, like in Arma or Squad. Your weapon stays pointed where it was, and a shot still goes there. Let go and the view springs back to your aim with a little bounce, like the helicopter pilot's free look.

**Setting it up:** no key is bound to free look until you choose one, so it never clashes with your other keys. Type `mutate freelookkey V` in the console to use V (any key name works); `mutate freelookkey none` unbinds it again. The key is saved in your own `MutExtras_Client.ini` (`FreeLookKey` under `[MutExtras.ACFreeLookInput]`) and nothing is written to the game's input settings. The key is used for free look only, whatever else it is bound to.

| What | How it works |
| :--- | :--- |
| Hold or toggle | Hold the key to look around (the default). Set `bFreeLookToggle=True` in `MutExtras_Client.ini` to switch it on and off with a press instead |
| How far | 100 degrees left and right, 70 degrees down and 60 degrees up from your aim. You can push about 10 degrees past an edge; it eases back to the edge, like the pilot's free look |
| Turning speed | The same as turning your aim, with your own mouse sensitivity and invert setting |
| When it doesn't work | Aiming down the sights, with a bipod deployed, in a vehicle or on a turret, with the overhead map open, when dead or spectating. If you aim down the sights while free looking, the view springs back |
| Your body | While you free look, your soldier's own body shows below you, so you don't see floating arms. It is moved every frame so its head sits just behind and below your eyes, standing, crouching or prone (the game's third person model doesn't line up with the first person view on its own, which put the camera inside the chest and pack). Use `mutate fpbody always` to see it all the time in first person, like the WW2 mod does, or `mutate fpbody freelook` to see it only while free looking (the default). `mutate fpbody` on its own switches between the two. Your choice is saved in your own `MutExtras_Client.ini` |
| What others see | Other players see your soldier's head turn the way you are looking, a few times a second. Only the head turns; your chest and weapon stay where you aim |
| Server | Admins can turn free look off for everyone with **Players can free look** (`bDisableFreeLook`) |

- **Works with the other mods:** nothing in the game is replaced. On a WW2 soldier the WW2 mod's own first person body is used instead of this one.
- **Only the view turns:** the server never sees your free look, only how far your head is turned for others to see. Where you aim and shoot is exactly as without it.

## 8. Commands

Type these in the console as `mutate <command>`.

| Command | What it does |
| :--- | :--- |
| `mutate changerank <rank>` | Changes your helmet rank patch (for example `cpl`) |
| `mutate changeunit <unit>` | Changes your helmet unit patch (for example `DP2S4`) |
| `mutate salute` (or `*Salute*` in chat) | Plays the salute animation |
| `mutate addbots <count> <team> <true/false>` | Adds bots: how many, which team (0 or 1) and whether they spawn straight away. `mutate addbots 4` just raises the bot count |
| `mutate removebots` | Removes all bots |
| `mutate setspeed <speed> [all]` | Changes movement speed for you, or for everyone with `all` (for example `mutate setspeed 1.5 all`) |
| `mutate allammo` | Toggles infinite ammo for you |
| `mutate resetmesh` | Resets your character model if it looks wrong |
| `mutate freelookkey <key>` / `none` | Sets the key that free looks (none until you set one), or unbinds it (see Free look) |
| `mutate tunnelprimaries [on\|off]` | Admins: lets the southern team use primary weapons in tunnels (`on`), or restores the game's rule (`off`). On its own it switches between the two. Applies at once and is kept for later maps |
| `mutate clearammocrates` | Admins: removes every placed ammo crate on the map, standing, empty or destroyed. Everyone is told how many went |
| `mutate fpbody always` / `freelook` | Shows your own body in first person all the time, or only while free looking (see Free look). On its own it switches between the two |

Testing console commands (type them directly, no `mutate`): `mcamera <1st, 3rd, free, fixed>`, `mfly`, `mwalk` and `mghost`.

## 9. Settings

Set in WebAdmin under **Mutators > MutExtras Settings**, or in `MutExtras_Server.ini`. The page has a tab for each group of settings. Each setting has a plain label, on/off settings are **On** and **Off** buttons, and settings with a few fixed values (such as the number of Canberra planes) offer just those. The labels and button names come from the mod's text file in `Localization\INT` (`MutExtras.int`), which a server needs next to the mod; without it the page shows the setting names below and the buttons have no text. The tabs are **Roles**, **Factions** (the two forces are choices: PAVN or NLF, and a drop-down of US Army, USMC, Australian Army and ARVN) **Sound and fixes**, **Wind**, **Free look**, **Engineer fortifications**, **Tunnels** and **Maps**.

| Setting | What it does |
| :--- | :--- |
| `bAITRoles` | Use the 29th's AIT roles |
| `bMACVSOGRoles` | Use the MACV-SOG roles (also turns on the AIT roles) |
| `bUseDefaultFactions` | On: the map picks the forces. Off: you pick them below |
| `MyNorthForce` | The Northern force: PAVN (0) or NLF (1) |
| `MySouthForce` | The Southern force: USA (0), USMC (1), Australia (2) or ARVN (3) |
| `bEnableAmbientSoundFix` | Fix the ambient sound for late joiners |
| `bAllowIntroVO` | Keep the round-start voice lines (muted when off) |
| `bDisableAddedWind` | Don't give maps without wind a wind direction (shown on the page as "Give maps with no wind a wind direction", On by default) |
| `WindDirection` | Which way the wind blows smoke: 0 random each map (the default), 1 north, 2 north-east, 3 east, 4 south-east, 5 south, 6 south-west, 7 west, 8 north-west |
| `bOverrideMapWind` | Also turn the map's own wind to that direction (or a random one) |
| `bEngineerFortifications` | Engineers spawn with a sandbag kit and a barbed wire kit (off by default). See section 11 |
| `EngineerSandbagKits`, `EngineerWireKits` | Pieces in each kit (up to 20). 0 means the default: 3 sandbag walls, 2 stretches of wire |
| `bTunnelPrimaries` | The southern team can use primary weapons in tunnels (off by default). Applies at once |
| `bKeepMapSpawnLoadouts` | Let a map replace every player's weapons when they spawn, as Rice Elevator does with Mosins (off by default, so roles keep their weapons). From the next map |
| `bDisableFreeLook` | Turn free look off for every player (shown on the page as "Players can free look", On by default). Players who join after the change get it |

## 10. Works with other mods

- On a normal map, MutExtras replaces the roles and pawns as described above. It does not replace the HUD, so other mods can.
- With **WW2 (Black Orchestra)**, **Winter War** or **GOM (Gameplay Overhaul Mutator)** loaded, MutExtras only adds tank crew roles (Wehrmacht, Commonwealth, Soviet, US and IJA tankers for WW2; Finnish and Soviet for Winter War; the 29th's crews for GOM) and fixes the tank crews' pilot flag.

## 11. Engineer fortifications

With **Engineers spawn with a sandbag kit and a barbed wire kit** on (`bEngineerFortifications`, off by default), every combat engineer spawns with two extra items:

| Kit | What it places |
| :--- | :--- |
| **Sandbag Kit** | 3 sandbag walls (about 2.4 m long and 1.2 m high) |
| **Barbed Wire Kit** | 2 stretches of barbed wire fence (about 2.5 m each) |

Select a kit like any item: a see-through preview shows where the piece will go, green where it fits and red where it doesn't (too steep, no room, nothing to stand on). Click to place it. The piece goes across your view, centred where you aim, with the ammo crate's placing animation. You are told how many are left, and the kit is gone after its last piece.

- **Solid:** soldiers can't walk through a piece, and bullets don't go through it.
- **Destroyed by explosives only:** grenades, satchels, C4, rockets, tank shells, artillery and mines wear it down. A sandbag wall takes about one satchel, wire much less. Bullets do nothing to it.
- **Never on a soldier:** a piece that would trap someone isn't placed, and you keep it.
- **Every round starts clean:** pieces are removed when a new round starts.
- The number of pieces in each kit can be set (`EngineerSandbagKits`, `EngineerWireKits`).


---

*Part of the 29th Infantry Division Mutator Suite*

## 12. The Bird Dog plane

The O-1 Bird Dog, the little spotter plane the commander's recon call-in flies over the map, as a plane you can fly. It is the call-in plane's own model, always drawn at full detail, with its engine sound. It flies like a plane, not a helicopter: it needs speed to stay up, the wings stall if you pull too hard or fly too slowly, and it turns by banking. Each part of the plane (the two halves of each wing, the tailplane, the fin and the side of the fuselage) gets its own lift and drag from the air flowing over it, and the stick and rudder move the elevator, ailerons and rudder. So it flies steady by itself, settles back after a bump, and stalls the way a real plane does. The flight model is adapted from tuokri's AircraftMod (MIT licence).

**Getting one.** Place it from CMenu's **Builder > Vehicles** list (**MutExtras O-1 Bird Dog (plane)**), or with `mutate spawnplane` (see CMenu's README). Most maps have no runway, so `mutate spawnplane --fly` puts you in one already flying, 300 m up. The Builder's rules decide who may place one.

**Who can fly it.** Anyone: there is no plane pilot role. Walk up to the cockpit and use it like any vehicle. There is one seat. The pilot is part of the model, so you watch the plane from behind (it has no cockpit to look out of).

**Controls.** It uses the game's helicopter keys, so whatever you have bound for flying helicopters flies the plane.

| Key (default) | What it does |
| :--- | :--- |
| W / S | Nose up / nose down (pitch is inverted from the helicopters'). The keys move the elevator; holding full up long enough stalls the wing |
| Mouse down and up | Nose up and down while you move the mouse (also inverted) |
| A / D, or mouse left and right | Roll left and right. Let go and the wings slowly come level |
| Q / E | Rudder: nose left and right. On the ground it steers with the tail wheel |
| Space / Left Ctrl | Throttle up and down. It stays where you leave it |
| Left Alt (held) | Look around the plane |

The game's invert-pitch option for aircraft works for the plane too.

**Flying it.**
- **Taking off:** open the throttle (hold Space). It rolls on its two main wheels and tail wheel; steer with Q and E. The tail lifts by itself as it gathers speed. Pull the nose up gently at about 60 km/h and it flies.
- **In the air:** hands off, it trims itself to hold its height, so the throttle sets the speed: about 100 km/h at 70%, about 120 km/h flat out. With too little power to hold its height it glides down rather than slowing into a stall. Diving takes it up to about 185 km/h. It stalls below about 55 km/h. It climbs no higher than 500 m above the ground.
- **Turning:** roll into a bank and pull back a little. The rudder alone turns it slowly.
- **Stalling:** fly too slowly or pull too hard and the wing stops lifting: the nose drops, often with one wing, and the controls go soft until it picks up speed again. To recover, let go of the stick and open the throttle; it noses down, gathers speed and levels out, losing about 20 m.
- **Landing and stopping:** come in slowly with the nose a little up. On the ground, close the throttle fully (hold Left Ctrl) and the brakes stop it.
- **Getting in while it flies** (as `--fly` does) finds it at cruise power. The engine stops when nobody is flying it on the ground. A plane left without a pilot in the air glides down.

**Damage.** Where a round hits decides what it damages: the engine (in the nose: it loses power and can stop), the pilot (in the cockpit), the wings or the fuselage. Hitting the ground or a wall too hard damages it and can destroy it. A destroyed plane turns into the burnt wreck of the call-in plane.

**On the map and HUD.** It shows on the map and HUD as one of the team's aircraft. The HUD's damage picture is the Loach's until the plane has one of its own.

## 13. The Plymouth sedan

*In development.*

The 1950s Plymouth sedan that stands as scenery on many maps, as a car you can drive. It is built from the scenery car's own parts, in blue paint. Its doors open as people get in and out, its wheels turn, steer and ride on springs, and it burns out to the rusted, burnt version of the car when destroyed.

**Getting one.** Place it from CMenu's **Builder > Vehicles** list (**MutExtras Plymouth sedan (car)**). The Builder's rules decide who may place one.

**Who can use it.** Anyone. The first person to get into an empty car makes it their team's car until it is empty again; only that team can get in (and sees the prompt to get in) while someone is inside. There are four seats: the driver, the front passenger and two in the back. Use the car next to a door to take that door's seat. You look out from your seat; move the mouse to look around. Others see everyone in the car through the windows, each in their own uniform (you don't see your own body).

**Driving.** The normal vehicle keys.

| Key (default) | What it does |
| :--- | :--- |
| W | Accelerate |
| S | Brake, then reverse |
| A / D | Steer left and right |
| Mouse | Look around from your seat |

It is rear-wheel drive, picks up speed gently and tops out at about 60 km/h. It is held down hard whenever a wheel leaves the ground, so bumps don't throw it into the air.

**Damage.** Unlike military vehicles, rifles, machine guns and grenades damage it (as much as they damage a helicopter). Rounds through the windows or doors can hit whoever sits there. Enough hits to the engine, under the bonnet, stop it: the car still steers and rolls but will not drive. Enough damage destroys it.

## 14. The M102 howitzer

*In development.*

The M102 105 mm howitzer that stands as scenery on many maps, as a gun a crew can fire. It is built from the scenery gun's own model. The barrel elevates, recoils and runs back out when it fires, and the breech block drops and closes as the next round goes in. The barrel starts raised at 58.5 degrees, as on the scenery model's raised version. A destroyed gun turns burnt and black.

**Getting one.** Place it from CMenu's **Builder > Vehicles** list (**MutExtras M102 howitzer (artillery)**). The Builder's rules decide who may place one.

**The crew.** Two seats: the gunner (right of the breech) and the loader (left). Walk up to either side and use the gun to take that seat. Anyone can man it; the first person on an empty gun makes it their team's gun until it is empty again. The gunner sees from where he sits, by the sight; the loader from the left rear. Move the mouse to look around. Leaving puts you beside your own side of the gun.

**The crew at work.** Everyone sees the crew in their own uniforms (you don't see your own figure): the gunner sitting by the sight, the loader standing behind the breech, to the right of the barrel. Each time the gun fires, the barrel dips level, the loader picks up the next round, carries it to the breech and rams it home along the barrel, the breech closes, and the barrel goes back up to where it was laid, all within the reload time. The aim is not affected. With nobody in the loader's seat a stand-in crewman, dressed like the gunner, does the loading.

**Laying and firing.** The gunner lays the gun with the movement keys; the mouse only looks around, so you never have to look up into the sky to aim.

| Key (default) | What it does |
| :--- | :--- |
| W / S | Raise and lower the barrel (6 degrees a second) |
| A / D | Swing the whole gun left and right (12 degrees a second, all the way round if needed). Once it has landed the gun stands fixed on its firing base; swinging it pushes aside anyone in the way |
| Left click | Fire |
| Aim key (right click) | Zoom in |
| Mouse | Look around (does not move the gun) |

- The gunner's screen shows the barrel's elevation, the range it gives on level ground, and the shells left.
- The barrel goes from 5 degrees below level to 87 degrees above. It starts raised at 58.5 degrees and stays where it was laid when the crew leaves.
- Range: 1000 m at 45 degrees, the longest it reaches. Lower the barrel for shorter (about 100 m at 3 degrees) or raise it for shorter on a steep fall (100 m with the barrel all the way up). The readout assumes level ground; aiming uphill falls short, downhill goes long.
- Shells leave from the end of the barrel, fly a true arc with no air drag, and burst on impact like a commander's artillery round. A shell arms 5 m from the muzzle; one that hits something closer is a dud.
- 40 shells. A round takes 6 seconds to load with only a gunner, 3.5 seconds with someone in the loader's seat.

**Damage.** Rifles and machine guns do not hurt the gun itself, but rounds through the crew's places hit the crew. Explosives, artillery and other heavy weapons damage it, and enough damage destroys it.

## 15. Tanks

*In development.*

Two crewed tanks: the American M48A3 Patton and the Soviet-built T-54. The M48A3 is built from its US Army manuals; the T-54 from the game's own T-54 scenery model, with an interior, crew and moving parts added. Both have four crew stations with interiors you see from inside, hatches that open, turrets that turn and guns that elevate and recoil, and tracks that run on their wheels. Empty seats show a crewman in his own army's uniform. A destroyed tank turns into a burnt wreck with its gun lowered. The engine, track and gun sounds are the game's WW2 tank sounds.

**Not shipped yet.** While it is in development its classes are in a separate local package, MutExtrasDev, which MutExtras doesn't ship, and it isn't in CMenu's **Builder > Vehicles** list. On a test machine with MutExtrasDev, the list's **Custom** entry places one by class name (`MutExtrasDev.ACVehicle_M48_Tank` or `MutExtrasDev.ACVehicle_T54_Tank`). The Builder's rules decide who may place one.

**Who can use it.** The M48A3 is the South's and the T-54 the North's, and only that team can get in, as with the game's own tanks.

| Seat | M48A3 Patton | T-54 |
| :--- | :--- | :--- |
| Driver | Drives, through his periscope or head out of his hatch | The same |
| Gunner | The 90 mm gun and the coaxial machine gun | The 100 mm gun and the coaxial machine gun |
| Commander | Looks out from his cupola, closed or head out, and fires the .50 cal on the cupola | Looks out from his cupola, closed or head out; no gun of his own |
| Loader | Loads the gun | Loads the gun; head out of his hatch he fires the 12.7 mm DShK on its ring |

**Driving.** The normal vehicle keys; both reach about 48 km/h on level ground.

**The main gun.** Armour-piercing and high-explosive rounds. The M48A3 carries 31 of each and reloads in 7.5 seconds; the T-54 17 of each and reloads in 8.5 seconds. The gunner's sight shows the tank's own graticule. On the T-54 the lean keys step the range setting in 200 m steps: the graticule moves down for the set range, so laying the aiming mark on the target again raises the gun by the right amount.

**Damage.** The armour is laid out plate by plate, so where a round strikes and at what angle decides whether it goes through. Hits can knock out the engine, the tracks, the turret drive, the gun and the crew, and a hit in the ammunition or fuel can destroy the tank.

## 16. The M35A2 truck

*In development.*

The M35A2 2 1/2-ton cargo truck, the "deuce and a half" that stands as scenery on many maps, as a transport you can drive. It is built from the scenery truck's own model and paint, with an open cab and the troop seats folded down along both sides of the bed. Its doors open as people get in and out, the tailgate drops while soldiers climb in or out over the back, the steering wheel turns with the front wheels, and all six wheels turn, steer (the front pair) and ride on springs. The cab has the truck's instrument panel, gear levers and pedals. A destroyed truck turns burnt and rusted.

**Not shipped yet.** While it is in development its classes are in a separate local package, MutExtrasDev, which MutExtras doesn't ship, and it isn't in CMenu's **Builder > Vehicles** list. On a test machine with MutExtrasDev, the list's **Custom** entry places one by class name (`MutExtrasDev.ACVehicle_M35_Truck`). The Builder's rules decide who may place one.

**Who can use it.** Anyone. The first person to get into an empty truck makes it their team's truck until it is empty again; only that team can get in while someone is inside. There are fourteen seats:

| Seat | Where you get in |
| :--- | :--- |
| Driver | The left cab door |
| Passenger | The right cab door |
| Twelve soldiers on the benches, six a side, facing in | Over the tailgate, or at either side of the bed; you take the first free bench seat |

You look out from your seat; move the mouse to look around. Others see everyone aboard in their own uniforms: the driver with his hands on the wheel, the passenger and the soldiers sitting. You don't see your own body. Leaving puts the driver and passenger beside their doors and the soldiers behind the truck.

**Driving.** The normal vehicle keys.

| Key (default) | What it does |
| :--- | :--- |
| W | Accelerate |
| S | Brake, then reverse |
| A / D | Steer left and right |
| Mouse | Look around from your seat |

All six wheels drive. It is a heavy truck: it takes about 15 seconds to reach 40 km/h (25 mph) and holds about 90 km/h (55 mph) on level ground, close to the 56 mph in its Army manual. At a crawl it turns on a radius of about 11 m, as the manual gives. The brakes stop it from 40 km/h in about 2 seconds.

**Damage.** Rifles, machine guns and grenades damage it, as with the sedan. Rounds through the cab or the bed can hit whoever sits there. Enough hits to the engine, under the bonnet, stop it: the truck still steers and rolls but will not drive. Enough damage destroys it.

## 17. The Land Rover

*In development.*

The Australian Army's short-wheelbase Land Rover Series 2A as it served in Vietnam: open, windscreen up, right-hand drive, with an M60 machine gun on a post in the back. It is built from the game's own Land Rover scenery model and textures. Its doors open as people get in and out, its wheels turn, steer and ride on springs, and the steering wheel turns with the front wheels.

**Not shipped yet.** While it is in development its classes are in a separate local package, MutExtrasDev, which MutExtras doesn't ship, and it isn't in CMenu's **Builder > Vehicles** list. On a test machine with MutExtrasDev, the list's **Custom** entry places one by class name (`MutExtrasDev.ACVehicle_Landrover_Vehicle`). The Builder's rules decide who may place one.

**Who can use it.** Anyone. The first person to get into an empty Land Rover makes it their team's until it is empty again. Use it next to a seat's door or side to take that seat.

| Seat | What it does |
| :--- | :--- |
| Driver (front right) | Drives |
| Front passenger (front left) | Rides |
| Gunner (standing in the back) | Fires the M60 on its post, all the way round; 600 rounds in belts of 100 |
| Two rear seats (on the side benches) | Ride, facing in |

You look out from your seat and move the mouse to look around; seated, you see your own body and hands, and the gunner looks along his gun. Others see everyone aboard in their own uniform.

**Driving.** The normal vehicle keys (W, S to brake and reverse, A and D to steer). All four wheels drive. It picks up speed slowly, as the real one did: about 48 km/h after 7 seconds. It turns in a circle about 13 m across. The brakes stop it from 48 km/h in about 10 m, as a 1961 road test measured. It is held down hard whenever a wheel leaves the ground.

**Damage.** Like the sedan, rifles, machine guns and grenades damage it (as much as they damage a helicopter). Rounds through the seats' places hit whoever sits there, the standing gunner included. Enough hits under the bonnet stop the engine: it still steers and rolls but will not drive. Enough damage destroys it, leaving a burnt wreck.

## 18. The M113A1 ACAV

*In development.*

The M113A1 armoured personnel carrier as US armoured cavalry fought it in Vietnam: the ACAV kit, with a shielded .50 cal on the commander's cupola and an M60 behind a shield on each side of the open cargo hatch. It is built on the game's own M113 models, with its guns, shields, hatches, interior and wreck, and its own tracks, running gear and seats. The cargo hatch stands open on the rear deck, as ACAV crews fought from it. The driver's hatch opens when he puts his head out.

**Not shipped yet.** While it is in development its classes are in a separate local package, MutExtrasDev, which MutExtras doesn't ship, and it isn't in CMenu's **Builder > Vehicles** list. On a test machine with MutExtrasDev, the list's **Custom** entry places one by class name (`MutExtrasDev.ACVehicle_M113_APC`). The Builder's rules decide who may place one.

**Who can use it.** The South's, and only the South can get in, as with the game's own M113.

| Seat | What it does |
| :--- | :--- |
| Driver | Drives, looking out through his periscope, or with his head out of his hatch |
| Commander | Fires the .50 cal on the cupola, all the way round, 58 degrees up and 21 down; or ducks into the hull |
| Left and right M60 gunners | Each fires an M60 behind its shield, 70 degrees either side of straight out, 45 degrees up and 15 down |
| Four passengers | Ride on the benches in the back, facing in |

Each gun fires from belts of 100 rounds. Others see everyone aboard in their own uniform, the gunners with their hands on their guns.

**Driving.** The normal vehicle keys (W, S to brake and reverse, A and D to steer). It picks up speed as the real one did: about 32 km/h after 10 seconds.

**Damage.** Aluminium armour, plate by plate, with hit zones for the engine, tracks, fuel and every crewman. An RPG-7 through the side over the engine takes three quarters of its strength. Enough damage destroys it, leaving the game's burnt M113 wreck.
