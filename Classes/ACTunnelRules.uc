// Lets the southern team use their primary weapons in the northern team's tunnels (bAllowPrimaries). The game stops
// them with the map's tunnel volumes, which also run on each player's own computer, so this actor is sent to every
// player and switches the volumes off (and back on) on the server and on each computer alike.
class ACTunnelRules extends ReplicationInfo;

var repnotify bool bAllowPrimaries;

replication
{
    if (bNetDirty)
        bAllowPrimaries;
}

simulated event PostBeginPlay()
{
    super.PostBeginPlay();
    if (bAllowPrimaries)
        ApplyToVolumes();
}

simulated event ReplicatedEvent(name VarName)
{
    if (VarName == 'bAllowPrimaries')
        ApplyToVolumes();
    else
        super.ReplicatedEvent(VarName);
}

// Server: change the rule for everyone
function SetAllowPrimaries(bool bAllow)
{
    if (bAllow == bAllowPrimaries)
        return;
    bAllowPrimaries = bAllow;
    bForceNetUpdate = true;
    ApplyToVolumes();
}

// With primaries allowed the tunnel volumes stop colliding, so entering one no longer forces a pistol or lowers the
// weapon. Anyone already inside gets their weapon back at once. Turned back on, the volumes collide again and catch
// anyone inside them.
simulated function ApplyToVolumes()
{
    local ROVolumeTunnel Vol;
    local ROPawn P;

    foreach AllActors(class'ROVolumeTunnel', Vol)
    {
        if (Vol.bCollideActors == bAllowPrimaries)
            Vol.SetCollision(!bAllowPrimaries, Vol.bBlockActors);
    }

    if (bAllowPrimaries)
    {
        foreach WorldInfo.AllPawns(class'ROPawn', P)
        {
            if (P.TunnelVolumeCount > 0)
            {
                P.TunnelVolumeCount = 0;
                if (P.VolumeEnterCountSpawnProt == 0)
                    P.UnTunnelWeapons();
            }
        }
    }
}

defaultproperties
{
    RemoteRole=ROLE_SimulatedProxy
    bAlwaysRelevant=true
}
