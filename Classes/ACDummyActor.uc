class ACDummyActor extends Actor;

// The map's ambient sound, on the player's own game (see CheckAmbientSound)
const AMBIENT_CHECK_DELAY = 5.0;   // after joining: the map's own start at load has run by then
const AMBIENT_LATE_START = 90.0;   // a client-side start that hasn't run yet (one that waits for the round's music) gets this long first
const AMBIENT_WATCH_STEP = 1.0;    // how often the client-side events are looked at
const AMBIENT_SETTLE = 2.0;        // after one fires again: time for its chain, delays included, to start the sound
const AMBIENT_RESTART_GAP = 0.25;  // between stopping the sound and starting it again (one input per activation)
const AMB_LEAVE = 0;               // AmbientDecision: left to the map
const AMB_START = 1;               // started once now
const AMB_LATE = 2;                // started once after AMBIENT_LATE_START unless the map starts it first

var bool bAmbientChecked;          // the decision was made
var bool bAmbientTriggered;        // MutExtras started the ambient sound (at most once)
var bool bAmbientStarted;          // it is known to have started on this game, by the map or by MutExtras
var bool bAmbientMapStops;         // the map's client-side Kismet also stops it, so it is left to the map
var int AmbientRestarts;           // times a repeated start was put right
var SequenceOp AmbientNode;        // the AkStartAmbientSound node used to start and stop it
var array<SequenceEvent> AmbientEvents;  // the client-side events that lead to a node's start inputs
var array<float> AmbientEventTimes;      // each one's activation time when last looked at

const TEAM_SWAP_WATCH_STEP = 0.25; // how often the game's wait before switching teams again is cleared (WW2, Winter War, GOM)

simulated function PostBeginPlay()
{
    super.PostBeginPlay();
    
    // Set up a timer to periodically check and fix the pilot flag for tanker roles
    SetTimer(2.0, true, 'FixTankerPilotFlag');
}

simulated function FactionSetup(ENorthernForces MyNorthForce, ESouthernForces MySouthForce, bool bAITRoles, optional bool bMACVSOGRoles)
{
    local ROMapInfo ROMI;

    ROMI = ROMapInfo(WorldInfo.GetMapInfo());

    if (ROMI == None)
        return;

    `log("[MutExtras Debug] ACDummyActor Setting up factions: North="$MyNorthForce$" South="$MySouthForce);

    ROMI.NorthernForce = ENorthernForces(min(1, MyNorthForce));
    ROMI.SouthernForce = ESouthernForces(min(3, MySouthForce));

    // MACVSOG roles are a flavor of AIT-style role replacement (handled afterward by
    // ACPlayerController.ReplaceRoles); skip the generic gametype role init here too,
    // same as when bAITRoles is set, so it isn't immediately clobbered/redundant.
    if (!bAITRoles && !bMACVSOGRoles)
    {
        ROMI.bInitializedRoles = false;
        ROMI.InitRolesForGametype(WorldInfo.GetGameClass(), 64, false);
    }
}

reliable client function ClientFactionSetup(ENorthernForces MyNorthForce, ESouthernForces MySouthForce, bool bAITRoles, optional bool bMACVSOGRoles)
{
    FactionSetup(MyNorthForce, MySouthForce, bAITRoles, bMACVSOGRoles);
}

// ====================================================
// The map's ambient sound (client side)
// ====================================================
// A map starts its ambient sound (every AkAmbientSound in it) with the "Start All" input of an AkStartAmbientSound Kismet
// node. Fired from a client-side event, that runs on each player's own game; fired from any other event it runs on the
// server only, and players never hear it. A second "Start All" on a player's game plays the sounds again over the first.
// The server can't judge this (a dedicated server's copy of the Kismet is not the players'), so each player's game
// decides from its own copy, AMBIENT_CHECK_DELAY after joining:
//  - no client-side event leads to a node: the map never starts it here, so it is started once;
//  - one leads to it and has fired, or the node has run: the map started it, so it is left alone;
//  - one leads to it but hasn't fired yet (a late joiner on a map that starts it when the round's music stops): the map
//    gets AMBIENT_LATE_START to start it, then it is started once;
//  - such an event firing again after the sound started (a "music stopped" event fires every round) would play it twice,
//    so once its chain has run the sound is stopped and started again, one input at a time, and plays once.
// A map whose own client-side Kismet stops the sound as well is left to itself after the first decision.
reliable client function ClientCheckAmbientSound()
{
    SetTimer(AMBIENT_CHECK_DELAY, false, 'CheckAmbientSound');
}

simulated function CheckAmbientSound()
{
    local Sequence GameSeq;
    local array<SequenceObject> Nodes, All;
    local array<SequenceEvent> StopEvents;
    local SequenceOp Node;
    local bool bNodeRan;
    local string Seen;
    local int i;

    // Only on the game of the player this belongs to (a listen server holds everyone's copy)
    if (bAmbientChecked || WorldInfo.NetMode == NM_DedicatedServer || PlayerController(Owner) == None
        || !PlayerController(Owner).IsLocalPlayerController())
        return;
    bAmbientChecked = true;

    GameSeq = WorldInfo.GetGameSequence();
    if (GameSeq == None)
        return;
    GameSeq.FindSeqObjectsByClass(class'SeqAct_AkStartAmbientSound', true, Nodes);
    if (Nodes.Length == 0)
    {
        `log("[MutExtras] Ambient sound: the map has no AkStartAmbientSound node");
        return;
    }
    GameSeq.FindSeqObjectsByClass(class'SequenceObject', true, All);

    for (i = 0; i < Nodes.Length; i++)
    {
        Node = SequenceOp(Nodes[i]);
        if (Node == None)
            continue;
        if (AmbientNode == None)
            AmbientNode = Node;
        if (Node.ActivateCount > 0)
            bNodeRan = true;
        CollectClientEvents(Node, All, true, AmbientEvents);
        CollectClientEvents(Node, All, false, StopEvents);
    }
    if (AmbientNode == None)
        return;
    bAmbientMapStops = StopEvents.Length > 0;

    AmbientEventTimes.Length = AmbientEvents.Length;
    for (i = 0; i < AmbientEvents.Length; i++)
    {
        AmbientEventTimes[i] = AmbientEvents[i].ActivationTime;
        if (AmbientEvents[i].ActivationTime > 0 || AmbientEvents[i].TriggerCount > 0)
            bAmbientStarted = true;
    }
    if (bNodeRan)
        bAmbientStarted = true;

    Seen = Nodes.Length$" node(s), run "$AmbientNode.ActivateCount$" time(s) here; client-side starts: "$AmbientEventList();
    if (bAmbientMapStops)
        Seen $= "; the map also stops it";
    `log("[MutExtras] Ambient sound: "$Seen);

    switch (AmbientDecision(bAmbientStarted, AmbientEvents.Length, bAmbientMapStops))
    {
        case AMB_START:
            StartAmbientOnce("the map only starts it on the server");
            break;
        case AMB_LATE:
            SetTimer(AMBIENT_LATE_START, false, 'LateStartAmbientSound');
            break;
        default:
            `log("[MutExtras] Ambient sound: "$(bAmbientStarted ? "started by the map on this game" : "the map starts and stops it on this game")$", left alone");
    }
    if (AmbientWatched(AmbientEvents.Length, bAmbientMapStops))
        SetTimer(AMBIENT_WATCH_STEP, true, 'WatchAmbientSound');
}

// What to do with the map's ambient sound on this game, from what its Kismet showed: AMB_LEAVE when it has started already,
// or the map's client-side Kismet starts and stops it itself; AMB_START (once, now) when the map never starts it here (no
// client-side event leads to a start input); AMB_LATE when a client-side start hasn't run yet: it gets AMBIENT_LATE_START.
static function int AmbientDecision(bool bStarted, int ClientStarts, bool bMapStops)
{
    if (bStarted)
        return AMB_LEAVE;
    if (ClientStarts == 0)
        return AMB_START;
    if (bMapStops)
        return AMB_LEAVE;
    return AMB_LATE;
}

// Whether a repeated start by the map is put right: only where the map starts it client-side and never stops it there
static function bool AmbientWatched(int ClientStarts, bool bMapStops)
{
    return ClientStarts > 0 && !bMapStops;
}

// The client-side events whose links lead to Node's start inputs ("Start All", "Start Target(s)"), or with bStart false
// its stop inputs, through any number of other ops
simulated function CollectClientEvents(SequenceOp Node, array<SequenceObject> All, bool bStart, out array<SequenceEvent> Found)
{
    local array<SequenceOp> Queue;
    local SequenceOp Op, Feeder;
    local SequenceEvent Evt;
    local int Head, i, j, k, Idx;
    local bool bLeads;

    Queue.AddItem(Node);
    for (Head = 0; Head < Queue.Length; Head++)
    {
        Op = Queue[Head];
        for (i = 0; i < All.Length; i++)
        {
            Feeder = SequenceOp(All[i]);
            if (Feeder == None || Queue.Find(Feeder) != INDEX_NONE)
                continue;
            bLeads = false;
            for (j = 0; j < Feeder.OutputLinks.Length && !bLeads; j++)
            {
                for (k = 0; k < Feeder.OutputLinks[j].Links.Length && !bLeads; k++)
                {
                    if (Feeder.OutputLinks[j].Links[k].LinkedOp != Op)
                        continue;
                    Idx = Feeder.OutputLinks[j].Links[k].InputLinkIdx;
                    // Into the node itself only the inputs asked for count; further back, any input does
                    bLeads = Op != Node || ((Idx == 0 || Idx == 2) == bStart);
                }
            }
            if (!bLeads)
                continue;
            Queue.AddItem(Feeder);
            Evt = SequenceEvent(Feeder);
            if (Evt != None && Evt.bClientSideOnly && Found.Find(Evt) == INDEX_NONE)
                Found.AddItem(Evt);
        }
    }
}

simulated function string AmbientEventList()
{
    local string S;
    local int i;

    if (AmbientEvents.Length == 0)
        return "none";
    for (i = 0; i < AmbientEvents.Length; i++)
        S $= (i > 0 ? ", " : "")$AmbientEvents[i].Class.Name$" (fired "$AmbientEvents[i].TriggerCount$")";
    return S;
}

simulated function StartAmbientOnce(string Why)
{
    if (bAmbientStarted || AmbientNode == None)
        return;
    AmbientNode.ForceActivateInput(0); // "Start All"
    bAmbientTriggered = true;
    bAmbientStarted = true;
    `log("[MutExtras] Ambient sound: started once here ("$Why$")");
}

simulated function LateStartAmbientSound()
{
    StartAmbientOnce("the map's client-side start had not run after "$int(AMBIENT_LATE_START)$" seconds");
}

// A client-side start firing again after the sound started: once its chain has run, stop and start the sound so it plays once
simulated function WatchAmbientSound()
{
    local string Again;
    local int i;

    for (i = 0; i < AmbientEvents.Length; i++)
    {
        if (AmbientEvents[i] == None || AmbientEvents[i].ActivationTime == AmbientEventTimes[i])
            continue;
        AmbientEventTimes[i] = AmbientEvents[i].ActivationTime;
        if (AmbientEventTimes[i] <= 0)
            continue; // reset
        if (bAmbientStarted)
            Again = string(AmbientEvents[i].Class.Name);
        bAmbientStarted = true;
    }
    if (Again == "")
        return;
    `log("[MutExtras] Ambient sound: the map started it again ("$Again$"), restarting it so it plays once");
    SetTimer(AMBIENT_SETTLE, false, 'StopAmbientAgain');
}

simulated function StopAmbientAgain()
{
    if (AmbientNode == None)
        return;
    AmbientNode.ForceActivateInput(1); // "Stop All"
    SetTimer(AMBIENT_RESTART_GAP, false, 'StartAmbientAgain');
}

simulated function StartAmbientAgain()
{
    if (AmbientNode == None)
        return;
    AmbientNode.ForceActivateInput(0); // "Start All"
    AmbientRestarts++;
}

// ====================================================
// Team switching any time (client side)
// ====================================================
// After a team change the game makes the player wait 60 seconds before the next one. That wait lives on the player's own
// game (ROPlayerController.TeamSwapDisabledTime, set by ChangedTeams and checked by the team select screen). In vanilla
// ACPlayerController switches it off; where another mod's player controller runs (WW2, Winter War, GOM) it is cleared here.
reliable client function ClientAllowTeamSwitchAnyTime()
{
    SetTimer(TEAM_SWAP_WATCH_STEP, true, 'ClearTeamSwapWait');
}

simulated function ClearTeamSwapWait()
{
    local ROPlayerController PC;

    PC = ROPlayerController(Owner);
    if (PC == None || (PC.TeamSwapDisabledTime <= 0 && !PC.IsTimerActive('DisabledTeamSwapTimerDelegate')))
        return;
    PC.ClearTimer('DisabledTeamSwapTimerDelegate');
    PC.TeamSwapDisabledTime = 0;
    PC.ReEnableTeamSelectButtons();
}

// The wait after a resupply at a placed ammo crate, shown by the game's own resupply cooldown icon. The icon reads the
// last resupply time on the player's own game, which the server's copy doesn't reach (see ACExplosiveResupply.ShowWait).
reliable client function ClientCrateWait(ROPawn P, float Seconds)
{
    if (P == None && PlayerController(Owner) != None)
        P = ROPawn(PlayerController(Owner).Pawn);
    if (Role < ROLE_Authority)
        class'ACExplosiveResupply'.static.ShowWait(P, Seconds);
}

// The intro/commander speech is played locally by ROPlayerController.CheckCommanderSpeech, so it has to be stopped on the client
reliable client function ClientMuteIntroVoice()
{
    SetTimer(0.2, true, 'MuteIntroVoice');
}

simulated function MuteIntroVoice()
{
    local PlayerController PC;

    PC = PlayerController(Owner);
    if (PC != None && PC.IsTimerActive('CheckCommanderSpeech'))
        PC.ClearTimer('CheckCommanderSpeech');
}

simulated function ReplaceRoles(bool WW2, bool WW, bool GOM)
{
    local ROMapInfo ROMI;
    local RORoleCount SRC, NRC;
    local array<RORoleCount> RORCAN, RORCAS;
	local int 					I;
    local bool          bFoundNTank, bFoundSTank, bFoundPilot;

    ROMI = ROMapInfo(WorldInfo.GetMapInfo());

    RORCAN = ROMI.NorthernRoles;
    RORCAS = ROMI.SouthernRoles;

    ROMI.NorthernRoles.Length = 0;
    ROMI.SouthernRoles.Length = 0;
    ROMI.NorthernRoles.Length = RORCAN.Length;
    ROMI.SouthernRoles.Length = RORCAS.Length;

    ROMI.NorthernRoles = RORCAN;
    ROMI.SouthernRoles = RORCAS;

    for (I=0; I < ROMI.SouthernRoles.length; I++)
    {
		if (instr(ROMI.SouthernRoles[I].RoleInfoClass.Name, "Pilot",, true) != -1)
        {
            bFoundPilot = true;
            // `log ("[MutExtras Debug] bFoundPilot");
			break;
        }
    }

    if (bFoundPilot)
    {
        SRC.RoleInfoClass = class'ACRoleInfoPilotSouth';
        ROMI.SouthernRoles.additem(SRC);

        SRC.RoleInfoClass = class'ACRoleInfoTransportPilotSouth';
        ROMI.SouthernRoles.additem(SRC);
    }

    if (WW2 == true)
    {
        for (I=0; I < ROMI.NorthernRoles.length; I++)
        {
            if (instr(ROMI.NorthernRoles[I].RoleInfoClass.Name, "Tank",, true) != -1)
            {
                bFoundNTank = true;
                `log ("[MutExtras Debug] Found NTank");
                break;
            }
        }
        for (I=0; I < ROMI.SouthernRoles.length; I++)
        {
            if (instr(ROMI.SouthernRoles[I].RoleInfoClass.Name, "Tank",, true) != -1)
            {
                bFoundSTank = true;
                `log ("[MutExtras Debug] Found STank");
                break;
            }
        }

        if (!bFoundNTank)
        {
            NRC.RoleInfoClass = GetWW2AxisTankerClass();
            if (NRC.RoleInfoClass != none)
            {
                NRC.Count = 255;
                ROMI.NorthernRoles.additem(NRC);
                `log ("[MutExtras] Added Axis tanker (Northern): "$NRC.RoleInfoClass);
            }
        }
        if (!bFoundSTank)
        {
            SRC.RoleInfoClass = GetWW2AlliedTankerClass();
            if (SRC.RoleInfoClass != none)
            {
                SRC.Count = 255;
                ROMI.SouthernRoles.additem(SRC);
                `log ("[MutExtras] Added Allied tanker (Southern): "$SRC.RoleInfoClass);
            }
        }
    }
    else if (WW == true)
    {
        for (I=0; I < ROMI.NorthernRoles.length; I++)
        {
            if (instr(ROMI.NorthernRoles[I].RoleInfoClass.Name, "Tank",, true) != -1)
            {
                bFoundNTank = true;
                `log ("[MutExtras Debug] Found NTank");
                break;
            }
        }
        for (I=0; I < ROMI.SouthernRoles.length; I++)
        {
            if (instr(ROMI.SouthernRoles[I].RoleInfoClass.Name, "Tank",, true) != -1)
            {
                bFoundSTank = true;
                `log ("[MutExtras Debug] Found STank");
                break;
            }
        }

        if (!bFoundNTank)
        {
            NRC.RoleInfoClass = GetWWAxisTankerClass();
            if (NRC.RoleInfoClass != none)
            {
                NRC.Count = 255;
                ROMI.NorthernRoles.additem(NRC);
                `log ("[MutExtras] Added Finnish tanker (Northern): "$NRC.RoleInfoClass);
            }
        }
        if (!bFoundSTank)
        {
            SRC.RoleInfoClass = GetWWAlliedTankerClass();
            if (SRC.RoleInfoClass != none)
            {
                SRC.Count = 255;
                ROMI.SouthernRoles.additem(SRC);
                `log ("[MutExtras] Added Soviet tanker (Southern): "$SRC.RoleInfoClass);
            }
        }
    }
    else if (GOM == true)
    {
        NRC.RoleInfoClass = class'ACRoleInfoTankCrewNorth';
        SRC.RoleInfoClass = class'ACRoleInfoTankCrewSouth';
        NRC.Count = 255;
        SRC.Count = 255;

		ROMI.NorthernRoles.AddItem(NRC);
        ROMI.SouthernRoles.AddItem(SRC);
    }

    //Infinite roles
    for (i = 0; i < ROMI.SouthernRoles.length; i++)
    {
        ROMI.SouthernRoles[i].Count = 255;
    }    
    for (i = 0; i < ROMI.NorthernRoles.length; i++)
    {
        ROMI.NorthernRoles[i].Count = 255;
    }
}

// Helper function to get the Finnish tanker class for Winter War
function class<RORoleInfo> GetWWAxisTankerClass()
{
    local class<RORoleInfo> TankerClass;
    
    // Winter War Axis is always Finnish
    TankerClass = class<RORoleInfo>(DynamicLoadObject("WinterWar.WWRoleInfoAxisTankCrew", class'Class', true));
    
    if (TankerClass == none)
    {
        `log ("[MutExtras] Warning: Could not load Winter War Finnish tanker class");
    }
    else
    {
        `log ("[MutExtras] Loaded Winter War Finnish tanker class");
    }
    
    return TankerClass;
}

// Helper function to get the Soviet tanker class for Winter War
function class<RORoleInfo> GetWWAlliedTankerClass()
{
    local class<RORoleInfo> TankerClass;
    
    // Winter War Allies is always Soviet
    TankerClass = class<RORoleInfo>(DynamicLoadObject("WinterWar.WWRoleInfoAlliesTankCrew", class'Class', true));
    
    if (TankerClass == none)
    {
        `log ("[MutExtras] Warning: Could not load Winter War Soviet tanker class");
    }
    else
    {
        `log ("[MutExtras] Loaded Winter War Soviet tanker class");
    }
    
    return TankerClass;
}

reliable client function ClientReplaceRoles(bool WW2, bool WW, bool GOM)
{
    ReplaceRoles(WW2, WW, GOM);
}

// Check and fix bIsPilot flag for dynamically added tanker roles
// Figure out a better way to do this later
simulated function FixTankerPilotFlag()
{
    local ROPlayerController ROPC;
    local RORoleInfo CurrentRole;
    local string RoleClassName;
    
    ROPC = ROPlayerController(Owner);
    
    if (ROPC != none && ROPC.PlayerReplicationInfo != none)
    {
        CurrentRole = ROPC.GetRoleInfo();
        
        if (CurrentRole != none && CurrentRole.bIsPilot)
        {
            RoleClassName = string(CurrentRole.Class.Name);
            
            // Check if this is one of the dynamically added tanker roles
            if (InStr(RoleClassName, "WW2RoleInfo", , true) != -1 && InStr(RoleClassName, "Tanker", , true) != -1)
            {
                CurrentRole.bIsPilot = false;
                `log ("[MutExtras] Fixed bIsPilot for WW2 tanker role: "$RoleClassName);
            }
            else if (InStr(RoleClassName, "WWRoleInfo", , true) != -1 && InStr(RoleClassName, "TankCrew", , true) != -1)
            {
                CurrentRole.bIsPilot = false;
                `log ("[MutExtras] Fixed bIsPilot for Winter War tanker role: "$RoleClassName);
            }
            else if (InStr(RoleClassName, "ACRoleInfoTankCrew", , true) != -1)
            {
                CurrentRole.bIsPilot = false;
                `log ("[MutExtras] Fixed bIsPilot for GOM tanker role: "$RoleClassName);
            }
        }
    }
}

// Helper function to get the appropriate Axis tanker class based on the faction
function class<RORoleInfo> GetWW2AxisTankerClass()
{
    local int AxisFaction;
    local string TankerClassName;
    local class<RORoleInfo> TankerClass;
    
    // Get the Axis faction index from WW2MapInfo
    // We need to get the AxisForces enum value through dynamic property lookup
    AxisFaction = GetWW2AxisFaction();
    
    // Map faction index to tanker class name based on EAxisFactions enum:
    // 0 = Wehrmacht, 1 = Wehrmacht_Winter, 2 = DAK, 3 = FMJ, 4 = Italy
    // 5 = Italy_Black, 6 = IJA, 7 = SNLF, 8 = SS
    switch (AxisFaction)
    {
        case 0: // Wehrmacht
        case 1: // Wehrmacht Winter
            TankerClassName = "WW2.WW2RoleInfoAxis_WH_Tanker";
            break;
        case 2: // DAK (Afrika Korps)
            TankerClassName = "WW2.WW2RoleInfoAxis_WH_Tanker"; // DAK uses Wehrmacht tanker
            break;
        case 3: // FMJ (Fallschirmjäger)
            TankerClassName = "WW2.WW2RoleInfoAxis_WH_Tanker"; // FJ uses Wehrmacht tanker
            break;
        case 4: // Italy
        case 5: // Italy Black
            TankerClassName = "WW2.WW2RoleInfoAxis_WH_Tanker"; // Italy uses Wehrmacht tanker (if Italy-specific doesn't exist)
            break;
        case 6: // IJA (Imperial Japanese Army)
        case 7: // SNLF (Special Naval Landing Forces)
            TankerClassName = "WW2.WW2RoleInfoAxis_IJA_Tanker";
            break;
        case 8: // SS
            TankerClassName = "WW2.WW2RoleInfoAxis_WH_Tanker"; // SS uses Wehrmacht tanker
            break;
        default:
            TankerClassName = "WW2.WW2RoleInfoAxis_WH_Tanker"; // Default to Wehrmacht
            break;
    }
    
    // Dynamically load the class
    TankerClass = class<RORoleInfo>(DynamicLoadObject(TankerClassName, class'Class', true));
    
    if (TankerClass == none)
    {
        `log ("[MutExtras] Warning: Could not load Axis tanker class: "$TankerClassName);
    }
    
    return TankerClass;
}

// Helper function to get the appropriate Allied tanker class based on the faction
function class<RORoleInfo> GetWW2AlliedTankerClass()
{
    local int AlliedFaction;
    local string TankerClassName;
    local class<RORoleInfo> TankerClass;
    
    // Get the Allied faction index from WW2MapInfo
    AlliedFaction = GetWW2AlliedFaction();
    
    // Map faction index to tanker class name based on EAlliedFactions enum:
    // 0 = US_Airborne, 1 = US_Army, 2 = Commonwealth, 3 = Commonwealth_Africa
    // 4 = Commonwealth_SF, 5 = US_Marines, 6 = SovietUnion, 7 = SovietUnion_Winter
    // 8 = NRA, 9 = NRAB, 10 = Italy, 11 = AUS, 12 = France
    switch (AlliedFaction)
    {
        case 0: // US Airborne
        case 1: // US Army
            TankerClassName = "WW2.WW2RoleInfoAllies_USA_Tanker";
            break;
        case 2: // Commonwealth
        case 3: // Commonwealth Africa
        case 4: // Commonwealth SF
            TankerClassName = "WW2.WW2RoleInfoAllies_CW_Tanker";
            break;
        case 5: // US Marines
            TankerClassName = "WW2.WW2RoleInfoAllies_USMC_Tanker";
            break;
        case 6: // Soviet Union
        case 7: // Soviet Union Winter
            TankerClassName = "WW2.WW2RoleInfoAllies_Sov_Tanker";
            break;
        case 8: // NRA
        case 9: // NRAB
            TankerClassName = "WW2.WW2RoleInfoAllies_USA_Tanker"; // Chinese use USA tanker as fallback
            break;
        case 10: // Italy (Allied)
            TankerClassName = "WW2.WW2RoleInfoAllies_CW_Tanker"; // Italy uses Commonwealth as fallback
            break;
        case 11: // AUS
            TankerClassName = "WW2.WW2RoleInfoAllies_CW_Tanker"; // Australia uses Commonwealth
            break;
        case 12: // France
            TankerClassName = "WW2.WW2RoleInfoAllies_USA_Tanker"; // France uses USA as fallback
            break;
        default:
            TankerClassName = "WW2.WW2RoleInfoAllies_USA_Tanker"; // Default to USA
            break;
    }
    
    // Dynamically load the class
    TankerClass = class<RORoleInfo>(DynamicLoadObject(TankerClassName, class'Class', true));
    
    if (TankerClass == none)
    {
        `log ("[MutExtras] Warning: Could not load Allied tanker class: "$TankerClassName);
    }
    
    return TankerClass;
}

// Get Axis faction from WW2MapInfo by inspecting existing roles
function int GetWW2AxisFaction()
{
    local ROMapInfo ROMI;
    local int i;
    local string RoleName;
    
    ROMI = ROMapInfo(WorldInfo.GetMapInfo());
    
    // Inspect Northern (Axis) roles to determine faction
    for (i = 0; i < ROMI.NorthernRoles.Length; i++)
    {
        if (ROMI.NorthernRoles[i].RoleInfoClass != none)
        {
            RoleName = string(ROMI.NorthernRoles[i].RoleInfoClass.Name);
            
            // Check for faction-specific role identifiers
            if (InStr(RoleName, "IJA", , true) != -1 || InStr(RoleName, "Japanese", , true) != -1)
            {
                `log ("[MutExtras] Detected Axis faction: IJA (6)");
                return 6; // IJA
            }
            else if (InStr(RoleName, "SNLF", , true) != -1)
            {
                `log ("[MutExtras] Detected Axis faction: SNLF (7)");
                return 7; // SNLF
            }
            else if (InStr(RoleName, "DAK", , true) != -1 || InStr(RoleName, "Afrika", , true) != -1)
            {
                `log ("[MutExtras] Detected Axis faction: DAK (2)");
                return 2; // DAK
            }
            else if (InStr(RoleName, "ITA", , true) != -1 || InStr(RoleName, "Italian", , true) != -1)
            {
                `log ("[MutExtras] Detected Axis faction: Italy (4)");
                return 4; // Italy
            }
            else if (InStr(RoleName, "SS", , true) != -1)
            {
                `log ("[MutExtras] Detected Axis faction: SS (8)");
                return 8; // SS
            }
            else if (InStr(RoleName, "FMJ", , true) != -1 || InStr(RoleName, "Fallschirm", , true) != -1)
            {
                `log ("[MutExtras] Detected Axis faction: FMJ (3)");
                return 3; // FMJ
            }
        }
    }
    
    // Default to Wehrmacht
    `log ("[MutExtras] Detected Axis faction: Wehrmacht (0) [default]");
    return 0; // Wehrmacht
}

// Get Allied faction from WW2MapInfo by inspecting existing roles
function int GetWW2AlliedFaction()
{
    local ROMapInfo ROMI;
    local int i;
    local string RoleName;
    
    ROMI = ROMapInfo(WorldInfo.GetMapInfo());
    
    // Inspect Southern (Allied) roles to determine faction
    for (i = 0; i < ROMI.SouthernRoles.Length; i++)
    {
        if (ROMI.SouthernRoles[i].RoleInfoClass != none)
        {
            RoleName = string(ROMI.SouthernRoles[i].RoleInfoClass.Name);
            
            // Check for faction-specific role identifiers
            if (InStr(RoleName, "Sov", , true) != -1 || InStr(RoleName, "Soviet", , true) != -1 || InStr(RoleName, "Russian", , true) != -1)
            {
                `log ("[MutExtras] Detected Allied faction: Soviet (6)");
                return 6; // Soviet Union
            }
            else if (InStr(RoleName, "USMC", , true) != -1 || InStr(RoleName, "Marine", , true) != -1)
            {
                `log ("[MutExtras] Detected Allied faction: USMC (5)");
                return 5; // US Marines
            }
            else if (InStr(RoleName, "CW", , true) != -1 || InStr(RoleName, "Commonwealth", , true) != -1 || InStr(RoleName, "British", , true) != -1)
            {
                `log ("[MutExtras] Detected Allied faction: Commonwealth (2)");
                return 2; // Commonwealth
            }
            else if (InStr(RoleName, "AUS", , true) != -1 || InStr(RoleName, "Australian", , true) != -1)
            {
                `log ("[MutExtras] Detected Allied faction: Australia (11)");
                return 11; // AUS
            }
            else if (InStr(RoleName, "NRA", , true) != -1 || InStr(RoleName, "Chinese", , true) != -1)
            {
                `log ("[MutExtras] Detected Allied faction: NRA (8)");
                return 8; // NRA
            }
        }
    }
    
    // Default to USA
    `log ("[MutExtras] Detected Allied faction: USA (1) [default]");
    return 1; // US Army
}