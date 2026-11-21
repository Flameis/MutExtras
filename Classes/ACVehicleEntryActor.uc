//=============================================================================
// ACVehicleEntryActor
//=============================================================================
// The spot by a seat of an ACVehicleWheeled vehicle that a player uses to get in. The stock one only shows the "get
// in" prompt to the vehicle's own team; these vehicles belong to no team while empty, so this one shows it to anyone
// then, and to the occupants' team once someone is in (the same rule as getting in).
//=============================================================================
class ACVehicleEntryActor extends ROVehicleEntryActor;

/** 0 driver or pilot, 1 gunner, 2 passenger: the icon in the prompt */
simulated function SetSeatType(byte T)
{
	if( T == 0 )
		MySeatType = VST_Pilot;
	else if( T == 1 )
		MySeatType = VST_Gunner;
	else
		MySeatType = VST_Passenger;
}

simulated function PlayerLookingAtMe(ROPlayerController PlayerController)
{
	local ACVehicleWheeled V;
	local ROPawn P;

	V = ACVehicleWheeled(Owner);
	P = ROPawn(PlayerController.Pawn);
	if( V == none || V.bDeadVehicle || !V.bInfantryCanUse || !V.UsableByTeam(PlayerController.GetTeamNum())
		|| VSizeSq(V.Velocity) >= class'ROVehicle'.const.MAX_SPEED_FOR_ENTRY_SQ || P == none || P.bIsProning || P.IsProneTransitioning() )
		return;

	PlayerController.bInVehicleRange = true;
	PlayerController.InVehicleSeatRange = MySeatType;
	if( SeatIndex == 255 )
		PlayerController.bTargetVehicleFull = !V.HasEmptySeat();
	else
		PlayerController.bTargetVehicleFull = V.SeatbDriving(SeatIndex,, true);
}

defaultproperties
{
}
