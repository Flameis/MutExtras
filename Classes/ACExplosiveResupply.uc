// Resupplying at a placed ammo crate (ACUSPlaceableAmmoResupply, ACVCPlaceableAmmoResupply).
// The game's crate (ROPlaceableAmmoResupply.ResupplyTimer) works like the map's resupply areas: one magazine a second,
// each magazine slot waiting a minute after it was filled (ROWeapon.GaveSingleMagAmmoActual). A soldier gets every
// magazine back within seconds, and again as soon as he has fired them, so the crate has no real wait. Here a crate
// fills a soldier up at once and then gives him nothing for CRATE_WAIT seconds:
// - every magazine he is missing (the weapon's own minute per magazine is not used at crates: the crate's wait is it),
// - rounds for grenade launchers (the M79, a rifle's grenades such as the MAS-49's) and rocket launchers (the RPG),
//   unless they were filled in the last minute. A rifle grenade weapon still gets its rifle magazines while its
//   grenades wait.
// - grenades, satchels and the like (and the game's bonus pistol and grenades, or a squad leader's equipment) once a
//   minute,
// - bandages and carried ammo.
// The wait shows on the HUD as the game's own resupply cooldown icon (the one the map's resupply areas show after
// grenades), set through the soldier's last resupply time (ShowWait). The waits are the server's, one per soldier, so
// walking to another crate doesn't skip them.
class ACExplosiveResupply extends Info
    dependson(ROVolumeAmmoResupply);

const CRATE_WAIT = 30.0;          // seconds after a resupply at a crate before crates give that soldier anything again
const EXPLOSIVE_COOLDOWN = 60.0;  // seconds after grenade or rocket launcher rounds were filled before more are given
const EQUIPMENT_COOLDOWN = 60.0;  // seconds after grenades, satchels and the like were given before more are given
const MAX_FILLS = 64;             // a stop for filling one weapon, a magazine at a time

// What a crate spends from its stock (the game's prices, ROPlaceableAmmoResupply)
const MAG_PRICE = 5;
const EQUIPMENT_PRICE = 5;
const BANDAGE_PRICE = 1;
const CARRIED_AMMO_PRICE = 1;

struct CrateWait
{
    var ROPawn P;
    var float Until;            // nothing from crates before this time
    var float ExplosiveUntil;   // no explosive rounds before this time
    var float EquipmentUntil;   // no grenades, satchels and the like before this time
};
var array<CrateWait> Waits; // one list for the whole server (one of these actors, made by the first crate)

// The server's one, made when there is none yet
static function ACExplosiveResupply Get(Actor From)
{
    local ACExplosiveResupply R;

    foreach From.DynamicActors(class'ACExplosiveResupply', R)
        return R;
    return From.Spawn(class'ACExplosiveResupply');
}

// Whether a weapon fires explosive rounds: grenade launchers and rocket launchers
static function bool IsExplosiveLauncher(ROWeapon W)
{
    return W != None && IsExplosiveClass(W.Class);
}

static function bool IsExplosiveClass(class<ROWeapon> C)
{
    return C != None && (C.default.WeaponClassType == ROWCT_Explosive || C.default.WeaponClassType == ROWCT_ATRocket
        || ClassIsChildOf(C, class'RORocketWeapon'));
}

// This soldier's place in the waits (made when missing); soldiers who are gone are dropped
function int WaitIndex(ROPawn ROP)
{
    local int i;

    for (i = Waits.Length - 1; i >= 0; i--)
    {
        if (Waits[i].P == None || Waits[i].P.bDeleteMe)
            Waits.Remove(i, 1);
    }
    for (i = 0; i < Waits.Length; i++)
    {
        if (Waits[i].P == ROP)
            return i;
    }
    Waits.Add(1);
    Waits[i].P = ROP;
    return i;
}

// Seconds this soldier still waits before crates give him anything (0 when none)
function float WaitLeft(ROPawn ROP)
{
    local int i;

    for (i = 0; i < Waits.Length; i++)
    {
        if (Waits[i].P == ROP)
            return FMax(0, Waits[i].Until - ROP.WorldInfo.TimeSeconds);
    }
    return 0;
}

// Seconds this soldier still waits for explosive rounds (0 when none)
function float ExplosiveWaitLeft(ROPawn ROP)
{
    local int i;

    for (i = 0; i < Waits.Length; i++)
    {
        if (Waits[i].P == ROP)
            return FMax(0, Waits[i].ExplosiveUntil - ROP.WorldInfo.TimeSeconds);
    }
    return 0;
}

// Seconds the game's resupply cooldown icon counts down from (ROHUDWidgetProgressBar: the map's resupply areas' wait,
// halved for the northern team while its enhanced logistics run)
static function float IconTime(ROPawn P)
{
    local ROTeamInfo TI;

    if (P.GetTeamNum() == `AXIS_TEAM_INDEX && P.WorldInfo.GRI != None)
    {
        TI = ROTeamInfo(P.WorldInfo.GRI.Teams[`AXIS_TEAM_INDEX]);
        if (TI != None && TI.bEnhancedLogisticsActive)
            return class'ROVolumeAmmoResupply'.default.UpdateTime * 0.5;
    }
    return class'ROVolumeAmmoResupply'.default.UpdateTime;
}

// The game's resupply cooldown icon showing Seconds left: it counts the time since the last resupply against IconTime,
// so the last resupply is put that much earlier. Run on the server and on the soldier's own game.
static function ShowWait(ROPawn P, float Seconds)
{
    if (P != None)
        P.LastResupplyTime = P.WorldInfo.TimeSeconds - FMax(0, IconTime(P) - Seconds);
}

// The same on the soldier's own game, through his MutExtras helper (bots have none)
function SendWait(ROPawn ROP, float Seconds)
{
    local ACDummyActor D;

    ShowWait(ROP, Seconds);
    if (ROP.Controller == None || PlayerController(ROP.Controller) == None)
        return;
    foreach DynamicActors(class'ACDummyActor', D)
    {
        if (D.Owner == ROP.Controller)
        {
            D.ClientCrateWait(ROP, Seconds);
            return;
        }
    }
}

// Forgets a weapon's own wait per magazine (each filled magazine slot waits a minute in the game), so the crate's wait
// is the only one at crates. Primary: the weapon's main ammo; Secondary: its other ammo (a rifle's grenades).
static function ClearMagWaits(ROWeapon W, bool bPrimary, bool bSecondary)
{
    local int i;

    if (bPrimary)
    {
        for (i = 0; i < W.PrimaryAmmoResupplyTimePerMag.Length; i++)
            W.PrimaryAmmoResupplyTimePerMag[i] = 0;
    }
    if (bSecondary)
    {
        for (i = 0; i < W.SecondaryAmmoResupplyTimePerMag.Length; i++)
            W.SecondaryAmmoResupplyTimePerMag[i] = 0;
    }
}

// One magazine of a rifle's own ammo, never its grenades
static function bool GiveRifleMagOnly(ROWeapon W)
{
    local bool bGave;

    if (!W.bUseAltFireMode)
        return W.GaveSingleMagAmmoActual();
    W.SwapAmmoTypes(false, true);
    bGave = W.GaveSingleMagAmmoActual();
    W.SwapAmmoTypes(true, true);
    return bGave;
}

// Whether the crate still has stock (no crate: always)
static function bool HasStock(ROPlaceableAmmoResupply Crate)
{
    return Crate == None || Crate.RemainingResupplyPoints > 0;
}

// Takes Price from the crate's stock; every 10 points used by someone else score its placer, as in the game
function Spend(ROPlaceableAmmoResupply Crate, ROPawn ROP, int Price)
{
    if (Crate == None)
        return;
    Crate.RemainingResupplyPoints -= Price;
    if (ROP.Controller == Crate.PlacerROPC)
        return;
    Crate.PointAccum += Price;
    if (Crate.PointAccum >= 10)
    {
        if (ROGameInfo(WorldInfo.Game) != None && Crate.PlacerROPC != None)
            ROGameInfo(WorldInfo.Game).ScoreAmmoCrateResupply(Crate.PlacerROPC);
        Crate.PointAccum = 0;
    }
}

// Fills one weapon a magazine at a time until it is full or the crate runs out; returns the magazines given.
// Mode 0: every ammo the weapon has; 1: a rifle grenade weapon's rifle magazines only.
function int FillWeapon(ROPlaceableAmmoResupply Crate, ROPawn ROP, ROWeapon W, byte Mode)
{
    local int n, Given;
    local bool bGave;

    for (n = 0; n < MAX_FILLS && HasStock(Crate); n++)
    {
        if (Mode == 1)
            bGave = GiveRifleMagOnly(W);
        else
            bGave = W.GiveInitialAmmo(true);
        if (!bGave)
            break;
        Given++;
        Spend(Crate, ROP, MAG_PRICE);
    }
    return Given;
}

// Resupplies a soldier at a crate (None: no stock to take from) unless he is waiting. Everything he is missing is given
// at once (see the top of this class), then the wait starts. Returns whether anything was given.
function bool ResupplyAtCrate(ROPlaceableAmmoResupply Crate, ROPawn ROP)
{
    local ROPlayerController ROPC;
    local ROPlayerReplicationInfo ROPRI;
    local ROGameReplicationInfo ROGRI;
    local Inventory Inv, NewInv;
    local ROWeapon W;
    local bool bGave, bEquipment, bGaveEquipment, bExplosiveOK, bExplosiveGiven;
    local int i, j, NumOtherItems, OtherItemStart, RoleItemsIdx, WI, Primary, Mags;
    local int Indexes[`MAX_RESUPPLY_INFOS];
    local byte Count;
    local float Now;

    if (ROP == None || ROP.Health <= 0 || ROP.InvManager == None || !HasStock(Crate))
        return false;
    ROPRI = ROPlayerReplicationInfo(ROP.PlayerReplicationInfo);
    ROGRI = ROGameReplicationInfo(WorldInfo.GRI);
    ROPC = ROPlayerController(ROP.Controller);
    if (ROPRI == None || ROGRI == None)
        return false;

    Now = WorldInfo.TimeSeconds;
    WI = WaitIndex(ROP);
    if (Now < Waits[WI].Until)
        return false;
    bEquipment = Now >= Waits[WI].EquipmentUntil;
    bExplosiveOK = Now >= Waits[WI].ExplosiveUntil;
    RoleItemsIdx = ROGRI.RoleInfoItemsIdx;
    for (i = 0; i < `MAX_RESUPPLY_INFOS; i++)
        Indexes[i] = -1;

    // A squad leader's equipment, or the game's crate bonus for everyone else (a pistol when he has none, and grenades),
    // once a minute. The game's crate charges nothing for these.
    if (bEquipment)
    {
        if (ROPRI.RoleIndex == `ROLE_INDEX_SQUADLEADER)
        {
            if (ROPRI.RoleInfo != None && ROPRI.RoleInfo.GiveNewSLEquipment(ROP))
                bGaveEquipment = true;
        }
        else if (Crate != None)
        {
            Crate.GiveBonusItems(ROP, 0);
            if (Crate.GiveBonusItems(ROP, 1))
            {
                bGaveEquipment = true;
                if (ROPC != None)
                    ROPC.ReceiveLocalizedMessage(class'ROLocalMessageResupply', 3);
            }
        }
    }

    // Weapons: every magazine missing; explosive rounds only when they are not waiting
    for (Inv = ROP.InvManager.InventoryChain; Inv != None && HasStock(Crate); Inv = Inv.Inventory)
    {
        W = ROWeapon(Inv);
        if (W == None || W.IsGrenade() || W.IsA('ROOneShotWeapon'))
            continue;

        Mags = 0;
        if (IsExplosiveLauncher(W))
        {
            if (!bExplosiveOK)
                continue;
            ClearMagWaits(W, true, true);
            Mags = FillWeapon(Crate, ROP, W, 0);
            bExplosiveGiven = bExplosiveGiven || Mags > 0;
        }
        else if (W.IsA('RORifleGrenadeWeapon'))
        {
            ClearMagWaits(W, true, false);
            Mags = FillWeapon(Crate, ROP, W, 1);
            if (bExplosiveOK)
            {
                // The rifle is full now, so what more it takes is grenades
                ClearMagWaits(W, false, true);
                i = FillWeapon(Crate, ROP, W, 0);
                Mags += i;
                bExplosiveGiven = bExplosiveGiven || i > 0;
            }
        }
        else
        {
            ClearMagWaits(W, true, true);
            Mags = FillWeapon(Crate, ROP, W, 0);
        }

        if (Mags > 0)
        {
            bGave = true;
            if (ROPC != None)
                ROPC.ClientReceiveResupplyInfoSingleViaWeapon(W, W.InvIndex, true);
        }
    }
    if (bExplosiveGiven)
        Waits[WI].ExplosiveUntil = Now + EXPLOSIVE_COOLDOWN;

    // Grenades, satchels and the like from his role, once a minute (as the game's resupply areas)
    if (bEquipment && HasStock(Crate) && ROPRI.RoleInfo != None && ROPRI.RoleInfo.ActiveWeaponLoadout.PrimaryWeaponIndex != 255)
    {
        Primary = ROPRI.RoleInfo.ActiveWeaponLoadout.PrimaryWeaponIndex;
        NumOtherItems = ROPRI.RoleInfo.Items[RoleItemsIdx].NumOtherItemsForPrimary[Primary];
        if (NumOtherItems != 255)
        {
            OtherItemStart = ROPRI.RoleInfo.Items[RoleItemsIdx].OtherItemsStartIndexForPrimary[Primary];
            for (i = OtherItemStart; i < ROPRI.RoleInfo.Items[RoleItemsIdx].OtherItems.Length && (NumOtherItems == 0 || j < NumOtherItems); i++)
            {
                j++;
                if (i < ROPRI.RoleInfo.GetOtherItemsStart(ROPRI.ClassRank))
                    continue;
                if (ROPRI.RoleInfo.Items[RoleItemsIdx].OtherItems[i].default.WeaponClassType == ROWCT_Melee)
                    continue;
                if (ROPRI.RoleInfo.Items[RoleItemsIdx].OtherItems[i].default.WeaponClassType == ROWCT_ATRocket)
                    continue;
                if (ROInventoryManager(ROP.InvManager).RS2FindInventoryType(ROPRI.RoleInfo.Items[RoleItemsIdx].OtherItems[i]))
                    continue;
                NewInv = ROP.LoadAndCreateInventory(ROPRI.RoleInfo.Items[RoleItemsIdx].OtherItems[i].default.WeaponContentClass[0], true);
                if (NewInv != None)
                {
                    bGaveEquipment = true;
                    bGave = true;
                    if (Count < `MAX_RESUPPLY_INFOS)
                        Indexes[Count++] = NewInv.InvIndex;
                }
            }
            if (Count > 0)
                Spend(Crate, ROP, EQUIPMENT_PRICE);
        }
    }
    if (bGaveEquipment)
        Waits[WI].EquipmentUntil = Now + EQUIPMENT_COOLDOWN;

    if (HasStock(Crate) && ROP.NumBandages != ROP.default.NumBandages)
    {
        ROP.NumBandages = ROP.default.NumBandages;
        bGave = true;
        Spend(Crate, ROP, BANDAGE_PRICE);
        if (Count < `MAX_RESUPPLY_INFOS)
            Indexes[Count++] = `ROII_Bandage;
    }

    if (HasStock(Crate) && ROP.bUsedCarriedMGAmmo)
    {
        ROP.bUsedCarriedMGAmmo = false;
        bGave = true;
        Spend(Crate, ROP, CARRIED_AMMO_PRICE);
        if (Count < `MAX_RESUPPLY_INFOS)
            Indexes[Count++] = `ROII_CarriedAmmo;
    }

    if (Count > 0 && ROPC != None)
    {
        if (Count > 1)
            ROPC.ClientReceiveResupplyInfo(Indexes);
        else
            ROPC.ClientReceiveResupplyInfoSingle(Indexes[0]);
    }

    // The wait starts once he was given ammo, grenades, bandages or carried ammo (the bonus items alone don't start it)
    if (bGave)
    {
        Waits[WI].Until = Now + CRATE_WAIT;
        SendWait(ROP, CRATE_WAIT);
    }
    return bGave || bGaveEquipment;
}

// ROPlaceableAmmoResupply.ResupplyTimer, with ResupplyAtCrate above. Run once a second by the crate.
function CrateTimer(ROPlaceableAmmoResupply Crate)
{
    local Pawn Recvr;
    local ROPawn ROP;

    if (Crate.Role < ROLE_Authority || Crate.RemainingResupplyPoints <= 0)
        return;

    foreach Crate.TouchingActors(class'Pawn', Recvr)
    {
        ROP = ROPawn(Recvr);
        if (ROP == None || ROP.Health <= 0 || ROP.Controller == None)
            continue;
        ROP.bCurrentResupplyActive = false;
        if (ROP.GetTeamNum() != Crate.Team)
            continue;
        ROP.bTouchingResupply = true;

        if (ResupplyAtCrate(Crate, ROP))
        {
            // Active this second; from the next one the game's cooldown icon shows the wait
            ROP.bCurrentResupplyActive = true;
            ROP.ClientResupplied(true);
        }
    }

    if (Crate.RemainingResupplyPoints <= 0)
        Crate.CrateDestroyed();
}

defaultproperties
{
}
