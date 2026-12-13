// 29th Extras Mutator
// Created by T/5 Scovel for the 29th Infantry Division Realism Unit
// ====================================================
// Test Branch Update (November 2022)
// ====================================================
// Code tech: T/5 Scovel
// ====================================================
class MutExtras extends ROMutator
	config(MutExtras_Server);

var RORoleInfoClasses       RORICSouth;
var RORoleInfoClasses       RORICNorth;
var array<ACDummyActor>     DummyActors;
var ACPatchChanger          MyPatchChanger; // Server-side, player-ID-keyed cache for helmet rank/unit patches

var bool                    bisVanilla;
var array<Byte> 		    HitNum;
var array<String> 	        HitVicName;

var config Bool             bAITRoles, bMACVSOGRoles;
var config ENorthernForces  MyNorthForce;
var config ESouthernForces  MySouthForce;
var config bool             bUseDefaultFactions;
var config bool             bSmokeForEveryone;
var config bool             bLightGetGrenade;
var config bool             bAllAITWeapons;
var config bool             bEnableAmbientSoundFix;
var config bool             bAllowIntroVO; // Set true to keep the round-start voice lines (muted by default)
// Wind for smoke: a map without a wind direction gets one (unless bDisableAddedWind), facing WindDirection (0 random,
// 1 to 8 north, north-east, east and round to north-west: the way smoke drifts). bOverrideMapWind turns the map's own
// wind to it too.
var config bool             bDisableAddedWind;
var config byte             WindDirection;
var config bool             bOverrideMapWind;
var config bool             bDisableFreeLook;  // Free look (ACFreeLook) is on unless this is set
var config bool             bEngineerFortifications; // Engineers spawn with a sandbag kit and a barbed wire kit (off by default)
var config int              EngineerSandbagKits, EngineerWireKits; // Pieces in each kit; 0 or missing: 3 sandbag walls, 2 stretches of wire
var config bool             bTunnelPrimaries; // The southern team can use primary weapons in tunnels (off by default)
var ACTunnelRules           TunnelRules;      // applies bTunnelPrimaries on the server and every player's computer
var config bool             bKeepMapSpawnLoadouts; // Let a map's Kismet empty and replace each player's kit on spawn (off by default)
var int                     MapSpawnLoadoutsCut;   // links cut on this map by DisableMapSpawnLoadouts

struct PendingKit
{
    var Pawn P;
    var float At;   // a moment after spawning, once the role's own kit is there
};
var array<PendingKit>       PendingKits;
var array<ACFreeLook>       FreeLooks;         // one per player: its owner's free look, and their head for everyone else

// ====================================================
// Initialization
// ====================================================
simulated function PreBeginPlay()
{
    local Mutator mut;
    `log ("[MutExtras Debug] init");

    // Clean up duplicate MutExtras instances
    for (mut = ROGameInfo(WorldInfo.Game).BaseMutator; mut != none; mut = mut.NextMutator)
    {
        if (mut == ROGameInfo(WorldInfo.Game).BaseMutator && InStr(string(mut.name), "MutExtras",,true) != -1 && mut != self)
        {
            ROGameInfo(WorldInfo.Game).BaseMutator = mut.NextMutator;
            mut.Destroy();
        }
        else if (InStr(string(mut.NextMutator.name), "MutExtras",,true) != -1 && mut.NextMutator != self) 
        {
            mut.NextMutator = mut.NextMutator.NextMutator;
            mut.NextMutator.Destroy();
        }
    }
    
    // Check for other mods (WW2, Winter War, GOM) and set up vanilla replacements if none are present
    if (!IsWW2There() && !IsWWThere() && !IsMutThere("GOM"))
    {
        bisVanilla = true;
        ROGameInfo(WorldInfo.Game).PlayerControllerClass        = class'ACPlayerController';
        ROGameInfo(WorldInfo.Game).PlayerReplicationInfoClass   = class'ACPlayerReplicationInfo';
        ROGameInfo(WorldInfo.Game).PawnHandlerClass             = class'ACPawnHandler';

        ROGameInfo(WorldInfo.Game).SouthRoleContentClasses = RORICSouth;
        ROGameInfo(WorldInfo.Game).NorthRoleContentClasses = RORICNorth;
    }

    ModifyVolumes();
    if (!bKeepMapSpawnLoadouts)
        DisableMapSpawnLoadouts();
    SetUpWind();
    TunnelRules = Spawn(class'ACTunnelRules', self);
    SetTunnelPrimaries(bTunnelPrimaries);

    // Server-side patch cache: values live here, never on the client, keyed by player ID
    MyPatchChanger = Spawn(class'ACPatchChanger', self);

    // Voice lines at the start of the round: the commander speech is muted per player (NotifyLogin) and the queued
    // spawn-in chatter is dropped in Tick.

    super.PreBeginPlay();
}

// The game queues a voice line only 0.05 to 0.25 seconds before it is played, so the queue is checked every frame (a
// check every quarter second let many spawn-in lines through). With nothing queued it costs one check.
event Tick(float DeltaTime)
{
    if (!bAllowIntroVO)
        RemoveSpawnChatter();
    super.Tick(DeltaTime);
}

// Smoke drifts with the wind, and a map without a wind direction gives it none: one is added, facing WindDirection or a
// random way (a different one each time the map loads). With bOverrideMapWind the map's own wind is turned that way too.
function SetUpWind()
{
    local WindDirectionalSource Wind;
    local ACWindSource Added;
    local rotator Direction;
    local bool bMapHasWind;

    foreach AllActors(class'WindDirectionalSource', Wind)
    {
        bMapHasWind = true;
        break;
    }
    if (bMapHasWind ? !bOverrideMapWind : bDisableAddedWind)
        return;

    Direction.Yaw = WindYaw(WindDirection);
    Added = Spawn(class'ACWindSource',,, vect(0, 0, 0), Direction);
    if (Added == None)
        return;
    if (bMapHasWind)
    {
        Added.ReplaceMapWind();
        `log("[MutExtras] Turned the map's wind to face yaw "$Direction.Yaw);
    }
    else
        `log("[MutExtras] The map has no wind direction; added one facing yaw "$Direction.Yaw);
}

// The yaw for a WindDirection choice: north is +X (yaw 0), east +Y; 0 or anything unknown is a random direction
static function int WindYaw(byte Choice)
{
    if (Choice >= 1 && Choice <= 8)
        return (Choice - 1) * 8192;
    return Rand(65536);
}

// Drops queued spawn-in voice lines (SpawnAttacking/Defending/FireFight/Neutral) before they are broadcast
function RemoveSpawnChatter()
{
    local ROGameInfo ROGI;
    local int i, Index;

    ROGI = ROGameInfo(WorldInfo.Game);
    if (ROGI == None || ROGI.DelayedBattleChatterEvents.Length == 0)
        return;

    for (i = ROGI.DelayedBattleChatterEvents.Length - 1; i >= 0; i--)
    {
        Index = ROGI.DelayedBattleChatterEvents[i].VoiceComIndex;
        if ((Index >= 100 && Index <= 105) || (Index >= 222 && Index <= 224) || Index == 281)
            ROGI.DelayedBattleChatterEvents.Remove(i, 1);
    }
}

// ====================================================
// Player Modification
// ====================================================
function ModifyPlayer(Pawn Other)
{
    local ACPlayerReplicationInfo ACPRI;
    ACPRI = ACPlayerReplicationInfo(Other.PlayerReplicationInfo);

    //Make sure the pawns on the server have the rank and unit for the 29th helmet
    // if (ACPRI != None && ACPawn(Other) != None)
    // {
    if (ACPawn(Other) != None && ACPRI != None)
    {
        ACPawn(Other).PlayerRank = ACPRI.PlayerRank;
        ACPawn(Other).PlayerUnit = ACPRI.PlayerUnit;
    }

    // Engineers' fortification kits, a moment after they spawn
    if (bEngineerFortifications && IsEngineer(Other))
        QueueKits(Other);
        
    //     // Force helmet update on the client
    //     ACPawn(Other).SetUnitAndRank();
    // }

    super.ModifyPlayer(Other);
}

// ====================================================
// Engineer fortifications
// ====================================================

static function bool IsEngineer(Pawn P)
{
    local ROPlayerReplicationInfo ROPRI;

    if (P == None)
        return false;
    ROPRI = ROPlayerReplicationInfo(P.PlayerReplicationInfo);
    return ROPRI != None && ROPRI.RoleInfo != None && ROPRI.RoleInfo.RoleType == RORIT_Engineer;
}

function QueueKits(Pawn P)
{
    local PendingKit K;

    K.P = P;
    K.At = WorldInfo.TimeSeconds + 0.5;
    PendingKits.AddItem(K);
    if (!IsTimerActive('GivePendingKits'))
        SetTimer(0.25, true, 'GivePendingKits');
}

function GivePendingKits()
{
    local int i;

    for (i = PendingKits.Length - 1; i >= 0; i--)
    {
        if (PendingKits[i].P == None || PendingKits[i].P.bDeleteMe || PendingKits[i].P.Health <= 0)
            PendingKits.Remove(i, 1);
        else if (WorldInfo.TimeSeconds >= PendingKits[i].At)
        {
            GiveKits(PendingKits[i].P);
            PendingKits.Remove(i, 1);
        }
    }
    if (PendingKits.Length == 0)
        ClearTimer('GivePendingKits');
}

// A sandbag kit and a barbed wire kit, with the server's number of pieces in each
function GiveKits(Pawn P)
{
    local ROInventoryManager ROIM;
    local ACItem_FortificationKit Kit;

    ROIM = ROInventoryManager(P.InvManager);
    if (ROIM == None)
        return;
    Kit = ACItem_FortificationKit(ROIM.LoadAndCreateInventory("MutExtras.ACItem_SandbagKit", true, true));
    if (Kit != None && EngineerSandbagKits > 0)
        Kit.KitsLeft = EngineerSandbagKits;
    Kit = ACItem_FortificationKit(ROIM.LoadAndCreateInventory("MutExtras.ACItem_WireKit", true, true));
    if (Kit != None && EngineerWireKits > 0)
        Kit.KitsLeft = EngineerWireKits;
}

// ====================================================
// Login/Logout Handling
// ====================================================
simulated function NotifyLogin(Controller NewPlayer)
{
    local ACPlayerController ACPC;
    local ACDummyActor DummyActor;

    // Spawn a dummy actor for each player to handle client-side replication
    DummyActor = Spawn(class'ACDummyActor', NewPlayer);
    DummyActors.AddItem(DummyActor);

    // Free look, made for every player whatever the server allows, so the fpbody command always has it to talk to
    if (PlayerController(NewPlayer) != None)
        AddFreeLook(PlayerController(NewPlayer));

    //`log ("[MutExtras LogIn] Spawning "$DummyActor);

    // The player's own game decides whether the map's ambient sound needs starting (see ACDummyActor.CheckAmbientSound)
    if (bEnableAmbientSoundFix && PlayerController(NewPlayer) != None)
        DummyActor.ClientCheckAmbientSound();

    if (!bAllowIntroVO)
        DummyActor.ClientMuteIntroVoice();

    // Team switching any time: ACPlayerController does it in vanilla; another mod's player controller (WW2, Winter War,
    // GOM) keeps the game's wait, which is cleared on the player's game instead
    if (ACPlayerController(NewPlayer) == None && PlayerController(NewPlayer) != None)
        DummyActor.ClientAllowTeamSwitchAnyTime();

    //SetTimer(10, false, 'CheckLoaded');

    `log("bisVanilla "$bisVanilla);
    // If running in vanilla mode, replace standard classes with AC variants
    if (bisVanilla)
    {
        // Handle faction setup if custom factions are enabled
        if (!bUseDefaultFactions)
        {
            DummyActor.FactionSetup(MyNorthForce, MySouthForce, bAITRoles, bMACVSOGRoles);
            DummyActor.ClientFactionSetup(MyNorthForce, MySouthForce, bAITRoles, bMACVSOGRoles);
        }

        ACPC = ACPlayerController(NewPlayer);

        if (ACPC != None)
        {
            ACPC.ReplacePawnHandler();
            ACPC.ClientReplacePawnHandler();
            ACPC.ReplaceRoles(bAITRoles, bMACVSOGRoles);
            ACPC.ClientReplaceRoles(bAITRoles, bMACVSOGRoles);
            // ACPC.VerifyAITRoles(bAITRoles, bMACVSOGRoles);
            // ACPC.ClientVerifyAITRoles(bAITRoles, bMACVSOGRoles);
            ACPC.ReplaceInventoryManager();
            ACPC.ClientReplaceInventoryManager();

            // Apply this player's cached rank/unit patch (server-authoritative, keyed by player ID)
            MyPatchChanger.InitPatches(ACPC);
        }
    }
    else
    {
        // If other mods are present, delegate role replacement to the dummy actor
        DummyActor.ReplaceRoles(IsWW2There(), IsWWThere(), IsMutThere("GOM"));
        DummyActor.ClientReplaceRoles(IsWW2There(), IsWWThere(), IsMutThere("GOM"));
    }

    super.NotifyLogin(NewPlayer);
}

function AddFreeLook(PlayerController PC)
{
    local ACFreeLook Look;

    Look = Spawn(class'ACFreeLook', PC);
    if (Look == None)
        return;
    Look.bAllowed = !bDisableFreeLook;
    Look.OwnerPRI = PC.PlayerReplicationInfo;
    FreeLooks.AddItem(Look);
}

function ACFreeLook FindFreeLook(PlayerController PC)
{
    local ACFreeLook Look;

    foreach FreeLooks(Look)
    {
        if (Look != None && Look.Owner == PC)
            return Look;
    }
    return None;
}

simulated function NotifyLogout(Controller Exiting)
{
    local ACDummyActor DummyActor;
    local ACFreeLook Look;

    Look = FindFreeLook(PlayerController(Exiting));
    if (Look != None)
    {
        FreeLooks.RemoveItem(Look);
        Look.Destroy();
    }

    // Find and destroy the dummy actor associated with the exiting player
    foreach DummyActors(DummyActor)
    {
        if (DummyActor.Owner == Exiting)
        {
            //`log ("[MutExtras LogOut] Destoying "$DummyActor);
            DummyActor.Destroy();
            break;
        }
    }

    super.NotifyLogout(Exiting);
}

// ====================================================
// Startup State
// ====================================================
auto state StartUp
{
    // function timer()
    // {
    //     ModifyVolumes();
    // }

    function timer2()
    {
        SetVicTeam();
    }

    Begin:
    // Schedule object loading and periodic checks
    SetTimer(1, false, 'LoadObjects');
    //SetTimer(10, false, 'CheckLoaded');
    SetTimer(10, true, 'timer2'); // Periodically check vehicle teams
    // SetTimer(1, false, 'timer'); // Periodically modify volumes
}

// ====================================================
// Content Loading
// ====================================================
function LoadObjects()
{
    local ROMapInfo               ROMI;

    ROMI = ROMapInfo(WorldInfo.GetMapInfo());

    //`log ("[MutExtras LoadObjects]");
    // Dynamically load the settings object and add it to shared content references
    ROMI.SharedContentReferences.AddItem(class<Settings>(DynamicLoadObject("MutExtras.MutExtrasSettings", class'Class')));
}

function PrivateMessage(PlayerController receiver, coerce string msg)
{
    // Send a private message to a specific player
    receiver.TeamMessage(None, msg, '');
}

// ====================================================
// Console Commands
// ====================================================
singular function Mutate(string MutateString, PlayerController PC) //no prefixes, also call super function!
{
    local array<string>         Args;
    local string                command;
    local string                PlayerName;

    Args = SplitString(MutateString, " ", true);
    // An empty command (a bare "mutate") has no first word: reading it crashed the server
    if (Args.Length == 0)
    {
        super.Mutate(MutateString, PC);
        return;
    }
    command = Caps(Args[0]);

    PlayerName = PC.PlayerReplicationInfo.PlayerName;

	Switch (Command)
    {
        case "SALUTE":
            // Trigger salute animation logic
            ACPlayerReplicationInfo(PC.PlayerReplicationInfo).bNeedsSalute = true;
            Salute(PC);
            break;

        case "CHANGERANK":
            // Change player rank (server-authoritative, cached per player ID)
            MyPatchChanger.MutChangeRank(PC, Args[1]);
            break;

        case "CHANGEUNIT":
            // Change player unit (server-authoritative, cached per player ID)
            MyPatchChanger.MutChangeUnit(PC, Args[1]);
            break;

        case "RESETMESH":
            // Reset pawn mesh
            ACPawn(PC.Pawn).CreatePawnMesh();
            break;

        case "ADDBOTS":
            // Add bots to the game. 5th arg (optional): overflow - force bots onto Args[2]'s team past
            // MAX_PLAYERS_PER_TEAM (32), ignoring team balance and the server's MaxPlayers cap. For
            // testing the overhead map overflow fix; requires a specific team (Args[2] != -1).
            AddBots(int(Args[1]), int(Args[2]), bool(Args[3]), bool(Args[4]));
            `log ("[MutExtras Debug]Added Bots");
            break;

        case "REMOVEBOTS":
            // Remove all bots
            RemoveBots();
            `log ("[MutExtras Debug]Removed Bots");
            break;

        case "SetSpeed":
            // Set player speed
            SetSpeed(PC, float(Args[1]), Args[2]);
            `log("[MutExtras Debug] SetSpeed");
            if (Args[2] ~= "all")
            {
                WorldInfo.Game.Broadcast(self, "[MutExtras] "$PlayerName$" set everyone's speed to "$Args[1]);
            }
            else
            {
                WorldInfo.Game.Broadcast(self, "[MutExtras] "$PlayerName$" set their speed to "$Args[1]);
            }
            break;

        // The player's own body in first person: always, or only while free looking (kept in their MutExtras_Client.ini)
        case "FPBODY":
            if (FindFreeLook(PC) != None)
                FindFreeLook(PC).ClientSetBodyMode(Args.Length > 1 ? Args[1] : "");
            break;

        // The free look key (none until the player sets one): mutate freelookkey V / none
        case "FREELOOKKEY":
            if (FindFreeLook(PC) != None)
                FindFreeLook(PC).ClientSetLookKey(Args.Length > 1 ? Args[1] : "");
            break;

        case "ALLAMMO":
            // Toggle infinite ammo
            AllAmmo(PC);
            `log("[MutExtras Debug] Infinite Ammo");
            WorldInfo.Game.Broadcast(self, "[MutExtras] "$PlayerName$" toggled AllAmmo");
            break;

        // Primary weapons for the southern team in tunnels (admins): mutate tunnelprimaries [on|off], no word toggles.
        // Kept for later maps too.
        case "TUNNELPRIMARIES":
            if (!IsAdmin(PC))
            {
                PrivateMessage(PC, "[MutExtras] Only admins can change the tunnel weapon rule.");
                break;
            }
            if (Args.Length > 1 && (Args[1] ~= "on" || Args[1] ~= "true" || Args[1] == "1"))
                bTunnelPrimaries = true;
            else if (Args.Length > 1 && (Args[1] ~= "off" || Args[1] ~= "false" || Args[1] == "0"))
                bTunnelPrimaries = false;
            else
                bTunnelPrimaries = !bTunnelPrimaries;
            SetTunnelPrimaries(bTunnelPrimaries);
            SaveConfig();
            WorldInfo.Game.Broadcast(self, "[MutExtras] "$PlayerName$(bTunnelPrimaries
                ? " let the southern team use primary weapons in tunnels."
                : " restored the tunnel rule: the southern team uses pistols in tunnels."));
            break;

        // Every placed ammo crate on the map, standing, empty or destroyed, is removed (admins): mutate clearammocrates
        case "CLEARAMMOCRATES":
        case "CLEARCRATES":
            if (!IsAdmin(PC))
            {
                PrivateMessage(PC, "[MutExtras] Only admins can clear the ammo crates.");
                break;
            }
            WorldInfo.Game.Broadcast(self, "[MutExtras] "$PlayerName$" cleared "$ClearAmmoCrates()$" placed ammo crates.");
            break;

    }
    super.Mutate(MutateString, PC);
}

function Salute(PlayerController PC)
{
    // Play the salute animation on the pawn's arms
	ROPawn(PC.Pawn).ArmsMesh.PlayAnim('29thArms1st', ,false, false);
    //ROPawn(PC.Pawn).MyWeapon.PlayArmAnimation();
}

// ====================================================
// Bot Management
// ====================================================
function AddBots(int Num, optional int NewTeam = -1, optional bool bNoForceAdd, optional bool bOverflow)
{
    local ROGameInfo              ROGI;
	local ROAIController ROBot;
    local ROPlayerReplicationInfo ROPRI;
	local byte ChosenTeam;
	local byte SuggestedTeam;
	// do not add bots during server travel
    ROGI = ROGameInfo(WorldInfo.Game);

	if( ROGI.bLevelChange )
	{
		return;
	}

	// bOverflow: for testing the overhead map overflow fix. Skips the MaxPlayers cap below and, for each
	// bot, forces it onto NewTeam directly (see the SuggestedTeam branch), bypassing team balance entirely
	// so a team can be deliberately stacked past MAX_PLAYERS_PER_TEAM (32).
	while ( Num > 0 && (bOverflow || ROGI.NumBots + ROGI.NumPlayers < ROGI.MaxPlayers) )
	{
		// Create a new Controller for this Bot
	    ROBot = Spawn(ROGI.AIControllerClass);
        ROPRI = ROPlayerReplicationInfo(ROBot.PlayerReplicationInfo);

		// Assign the bot a Player ID
		ROBot.PlayerReplicationInfo.PlayerID = ROGI.CurrentID++;

		// Suggest a team to put the AI on
		if ( bOverflow && NewTeam != -1 )
		{
			SuggestedTeam = NewTeam;
		}
		else if ( ROGI.bBalanceTeams || NewTeam == -1 )
		{
            // Check team balance and role availability
			if ( ROGI.GameReplicationInfo.Teams[`AXIS_TEAM_INDEX].Size - ROGI.GameReplicationInfo.Teams[`ALLIES_TEAM_INDEX].Size <= 0
				&& ROGI.BotCapableNorthernRolesAvailable() )
			{
				SuggestedTeam = `AXIS_TEAM_INDEX;
			}
			else if( ROGI.BotCapableSouthernRolesAvailable() )
			{
				SuggestedTeam = `ALLIES_TEAM_INDEX;
			}
			// If there are no roles available on either team, don't allow this to go any further
			else
			{
				ROBot.Destroy();
				return;
			}
		}
		else if (ROGI.BotCapableNorthernRolesAvailable() || ROGI.BotCapableSouthernRolesAvailable())
		{
			SuggestedTeam = NewTeam;
		}
		else
		{
			ROBot.Destroy();
			return;
		}

		// Put the new Bot on the Team that needs it. bOverflow forces the requested team directly,
		// since PickTeam() would otherwise redirect bots to keep the teams balanced.
		if ( bOverflow && NewTeam != -1 )
		{
			ChosenTeam = SuggestedTeam;
		}
		else
		{
			ChosenTeam = ROGI.PickTeam(SuggestedTeam, ROBot);
		}
		// Set the bot name based on team
		ROGI.ChangeName(ROBot, ROGI.GetDefaultBotName(ROBot, ChosenTeam, ROTeamInfo(ROGI.GameReplicationInfo.Teams[ChosenTeam]).NumBots + 1), false);

		ROGI.JoinTeam(ROBot, ChosenTeam);

		ROBot.SetTeam(ROBot.PlayerReplicationInfo.Team.TeamIndex);

		// Have the bot choose its role
		// No role for this bot: stop. (A 'continue' here never counts the bot, so with bOverflow - which skips the
		// role availability checks above - this looped forever, spawning and destroying bots.)
		if( !ROBot.ChooseRole() )
		{
			ROBot.Destroy();
			return;
		}
        
        // Force rifleman role for specific class indices
        if (ROPRI.ClassIndex == 11 || ROPRI.ClassIndex == 8)
        {
            if (ROBot.PlayerReplicationInfo.Team.TeamIndex == `AXIS_TEAM_INDEX)
            {
                ROPRI.SelectRoleByClass(ROBot, class'RORoleInfoNorthernRifleman');
            }
            else
            {
                ROPRI.SelectRoleByClass(ROBot, class'RORoleInfoSouthernRifleman');
            }   
        }

		ROBot.ChooseSquad();

		if ( ROTeamInfo(ROBot.PlayerReplicationInfo.Team) != none && ROTeamInfo(ROBot.PlayerReplicationInfo.Team).ReinforcementsRemaining > 0 )
		{
			// Spawn a Pawn for the new Bot Controller
			ROGI.RestartPlayer(ROBot);
		}

		if ( ROGI.bInRoundStartScreen )
		{
			ROBot.AISuspended();
		}

		// Note that we've added another Bot
		if( !bNoForceAdd )
		    ROGI.DesiredPlayerCount++;
	    ROGI.NumBots++;
		Num--;
		ROGI.UpdateGameSettingsCounts();
	}
}

function RemoveBots()
{
    local ROAIController ROB;

    // Same as the game's own KillBots: without this the game keeps topping the server up to DesiredPlayerCount
    ROGameInfo(WorldInfo.Game).DesiredPlayerCount = 0;

    // Iterate through all AI controllers and destroy them
    foreach allactors(class'ROAIController', ROB)
    {
        if (ROB.Pawn != None)
        {
            ROB.Pawn.ShutDown();
            ROB.Pawn.Destroy();
        }
        ROB.ShutDown();
        ROB.Destroy();
    }
}

// ====================================================
// Utility Functions
// ====================================================
function SetSpeed(PlayerController PC, float F, string S)
{
    // Apply speed multiplier to all players if S is "all"
    if (S ~= "all")
    {
        ForEach WorldInfo.AllControllers(class'PlayerController', PC)
        {
            if (0.5 <= F && F <= 20)
            {
                PC.Pawn.GroundSpeed =   PC.Pawn.Default.GroundSpeed * F;
	            PC.Pawn.WaterSpeed =    PC.Pawn.Default.WaterSpeed * F;
                PC.Pawn.AirSpeed =      PC.Pawn.Default.AirSpeed * F;
                PC.Pawn.LadderSpeed =   PC.Pawn.Default.LadderSpeed * F;
            }
            else
            {
                // Reset to default if F is out of range
                PC.Pawn.GroundSpeed =   PC.Pawn.Default.GroundSpeed;
	            PC.Pawn.WaterSpeed =    PC.Pawn.Default.WaterSpeed;
                PC.Pawn.AirSpeed =      PC.Pawn.Default.AirSpeed;
                PC.Pawn.LadderSpeed =   PC.Pawn.Default.LadderSpeed;
                // `log("Error");
            }
        }
    }
    // Apply speed multiplier to the specific player
    if (0.1 <= F && F <= 20)
	{
        PC.Pawn.GroundSpeed = PC.Pawn.Default.GroundSpeed * F;
	    PC.Pawn.WaterSpeed = PC.Pawn.Default.WaterSpeed * F;
        PC.Pawn.AirSpeed = PC.Pawn.Default.AirSpeed * F;
        PC.Pawn.LadderSpeed = PC.Pawn.Default.LadderSpeed * F;
    }
    else
    {
        PC.Pawn.GroundSpeed = PC.Pawn.Default.GroundSpeed;
	    PC.Pawn.WaterSpeed = PC.Pawn.Default.WaterSpeed;
        PC.Pawn.AirSpeed = PC.Pawn.Default.AirSpeed;
        PC.Pawn.LadderSpeed = PC.Pawn.Default.LadderSpeed;
        // `log("Error");
    }
}

function AllAmmo(PlayerController PC)
{
    // Enable infinite ammo for the player
	ROInventoryManager(PC.Pawn.InvManager).AllAmmo(true);
	ROInventoryManager(PC.Pawn.InvManager).bInfiniteAmmo = true;
	ROInventoryManager(PC.Pawn.InvManager).DisableClientAmmoTracking();
}

simulated function NameExists(ROVehicleBase VehBase)
{
	local int 				I, MaxHitsForVic;
	local bool 				bNameExists;
	local ROVehicle 		ROV;
    local array<string>     ROVName;

    ROV = ROVehicle(vehbase);
    ROVName = splitstring((string(vehbase.name)), "_", true);

    // Determine max hits based on vehicle name
	for (I = 0; I < ROVName.length ; I++)
	{
        if      (ROVName[I] ~= "T20"     ){MaxHitsForVic = 3; break;}
        else if (ROVName[I] ~= "T26"     ){MaxHitsForVic = 4; break;}
        else if (ROVName[I] ~= "T28"     ){MaxHitsForVic = 5; break;}  
		else if (ROVName[I] ~= "53K"     ){MaxHitsForVic = 1; break;}
        else if (ROVName[I] ~= "HT130"   ){MaxHitsForVic = 4; break;}
        else if (ROVName[I] ~= "Vickers" ){MaxHitsForVic = 4; break;}
        else    {MaxHitsForVic = 3;}
	}

    // Check if vehicle is already in the hit list
	for (I = 0; I < HitVicName.Length; I++)
	{
        //`log ("[MutExtras Debug]Hitvicname = "$HitVicName[I]$" HitNum = "$HitNum[I]);
		if (HitVicName[I] ~= string(vehbase.name))
		{
		    bNameExists = true;
		    HitNum[I] += 1;
            /* PrivateMessage(PlayerController(ROV.Seats[0].StoragePawn.Controller), "You have "$MaxHitsForVic-HitNum[I]$" hits left before your vehicle is blown up!");
            PrivateMessage(PlayerController(ROV.Seats[1].StoragePawn.Controller), "You have "$MaxHitsForVic-HitNum[I]$" hits left before your vehicle is blown up!"); */
            // `log ("[MutExtras Debug] Hitvicname "$HitVicName[I]$" has "$MaxHitsForVic-HitNum[I]$" hits remaining");
    
            // Blow up vehicle if max hits reached
            if (HitNum[I] >= MaxHitsForVic)
		    {
		        ROV.Health = 0;
		        ROV.BlowupVehicle();
                ROV.bDeadVehicle = true;
                `log ("[MutExtras Debug]Blew up the "$vehbase.name$" on hit # "$HitNum[I]);
                HitVicName.removeitem(HitVicName[I]);
                HitNum.removeitem(HitNum[I]);
		    }            
            // else {`log ("[MutExtras Debug] DAMAGE TEST SUCCESFUL ON "$vehbase.name$" Vehicle health = "$vehbase.Health$" Hit #"$HitNum[I]);}
		
        break;
		}
	}

    // Add vehicle to hit list if not found
    if (bNameExists == false)
	{
	    HitVicName.additem(string(vehbase.name));
	    HitNum.additem(byte(1));
        /* PrivateMessage(PlayerController(ROV.Seats[0].StoragePawn.Controller), "You have "$MaxHitsForVic-1$" hits left before your vehicle is blown up!");
        PrivateMessage(PlayerController(ROV.Seats[1].StoragePawn.Controller), "You have "$MaxHitsForVic-1$" hits left before your vehicle is blown up!"); */
        // `log ("[MutExtras Debug] Hitvicname "$HitVicName[I]$" has "$MaxHitsForVic-HitNum[I]$" hits remaining");
	    // `log (vehbase.name$" doesn't exist on the array, adding it");
	}
}

function ModifyVolumes()
{
    local ROVolumeAmmoResupply ROVAR;

    // Set all ammo resupply volumes to neutral team
    foreach AllActors(class'ROVolumeAmmoResupply', ROVAR)
    {
        ROVAR.Team = OWNER_Neutral;
    }
}

// Some maps empty every player's inventory when they spawn and hand out their own kit from Kismet: Player Spawned ->
// Give Inventory with Clear Existing (VNTE-RiceElevator gives both teams a Mosin, one grenade, the tunnel tool and
// binoculars). The game fires Player Spawned after the role's kit is given, so the map's kit replaces every role's. The
// link from the event to such an action is cut, so the roles keep their weapons. A Give Inventory that only adds items
// is left alone.
function DisableMapSpawnLoadouts()
{
    local Sequence GameSeq;
    local array<SequenceObject> Events;
    local int i;

    GameSeq = WorldInfo.GetGameSequence();
    if (GameSeq == None)
        return;

    GameSeq.FindSeqObjectsByClass(class'SeqEvent_PlayerSpawned', true, Events);
    for (i = 0; i < Events.Length; i++)
        MapSpawnLoadoutsCut += CutSpawnLoadouts(SequenceEvent(Events[i]));
}

// Cuts the links from one Player Spawned event to every Give Inventory that clears the player's kit; returns how many
static function int CutSpawnLoadouts(SequenceEvent Ev)
{
    local SeqAct_GiveInventory Give;
    local int j, k, Cut;

    if (Ev == None)
        return 0;
    for (j = 0; j < Ev.OutputLinks.Length; j++)
    {
        for (k = Ev.OutputLinks[j].Links.Length - 1; k >= 0; k--)
        {
            Give = SeqAct_GiveInventory(Ev.OutputLinks[j].Links[k].LinkedOp);
            if (Give != None && Give.bClearExisting)
            {
                `log("[MutExtras] Map spawn loadout off:"@Ev.Name@"->"@Give.Name@"("$Give.InventoryList.Length@"items)");
                Ev.OutputLinks[j].Links.Remove(k, 1);
                Cut++;
            }
        }
    }
    return Cut;
}

// The southern team's primary weapons in tunnels: allowed or not, for everyone, at once
function SetTunnelPrimaries(bool bAllow)
{
    bTunnelPrimaries = bAllow;
    if (TunnelRules != None)
        TunnelRules.SetAllowPrimaries(bAllow);
}

// Removes every placed ammo crate on the map, the game's and MutExtras', standing, empty or destroyed, and the resupply
// area of each. Their placers can place a crate again. Returns how many crates were removed.
function int ClearAmmoCrates()
{
    local ROPlaceableAmmoResupply A;
    local ROPlaceableAmmoResupplyCrate C;
    local int N;

    foreach DynamicActors(class'ROPlaceableAmmoResupplyCrate', C)
    {
        if (C.bDeleteMe)
            continue;
        C.Destroy();
        N++;
    }
    foreach DynamicActors(class'ROPlaceableAmmoResupply', A)
    {
        if (A.bDeleteMe)
            continue;
        // Off the team's list, the placer's count back to none, and the soldiers next to it no longer resupplied
        A.LinkedCrate = None;
        A.Shutdown();
        A.Destroy();
    }
    return N;
}

function bool IsAdmin(PlayerController PC)
{
    return PC != None && (WorldInfo.NetMode == NM_Standalone
        || (PC.PlayerReplicationInfo != None && PC.PlayerReplicationInfo.bAdmin)
        || (WorldInfo.Game.AccessControl != None && WorldInfo.Game.AccessControl.IsAdmin(PC)));
}

function SetVicTeam()
{
    local ROVehicle ROV;

    // Update vehicle team to match the driver's team
    foreach DynamicActors(class'ROVehicle', ROV)
    {
        if (ROV.bDriving == true && ROV.Team != ROV.Driver.GetTeamNum() && !ROV.bDeadVehicle)
        {
            ROV.Team = ROV.Driver.GetTeamNum();
            // `log ("[MutExtras Debug] Set "$ROV$" to team "$ROV.Driver.GetTeamNum());
        }
    }
}

// ====================================================
// Mod Detection
// ====================================================
function bool IsMutThere(string Mutator)
{
	local Mutator mut;

    mut = ROGameInfo(WorldInfo.Game).BaseMutator;

    // Check if a specific mutator is present in the mutator list
    for (mut = ROGameInfo(WorldInfo.Game).BaseMutator; mut != none; mut = mut.NextMutator)
    {
        // `log("[MutExtras] IsMutThere test "$string(mut.name));
        if(InStr(string(mut.name), Mutator,,true) != -1) 
        {
            return true;
        }
    }
    return false;
}

function bool IsWWThere()
{
    local string WWName;
    WWName = class'Engine'.static.GetCurrentWorldInfo().GetMapName(true);
    // Check if the current map is a Winter War map
    if ((InStr(WWName, "WWTE",,true) != -1) || (InStr(WWName, "WWSU",,true) != -1))
    {
        // `log ("[MutExtras Debug] Found WinterWar!");
        return true;
    }
    return false;
}

function bool IsWW2There()
{
    local string WWName;
    WWName = class'Engine'.static.GetCurrentWorldInfo().GetMapName(true);
    // Check if the current map is a WW2 map
    if ((InStr(WWName, "RRTE",,true) != -1) || (InStr(WWName, "RRSU",,true) != -1)
    || (InStr(WWName, "DRTE",,true) != -1) || (InStr(WWName, "DRSU",,true) != -1))
    {
        // `log ("[MutExtras Debug] Found WW2!");
        return true;
    }
    return false;
}

DefaultProperties
{
    RORICSouth=(LevelContentClasses=("MutExtras.ACPawnSouth"))
    RORICNorth=(LevelContentClasses=("MutExtras.ACPawnNorth"))
}