//=============================================================================
// ACVehicle_M102_Weapon
//=============================================================================
// The M102 howitzer's gun, worked from the gunner's seat (ACVehicle_M102 seat 0). Fires one ACVehicle_M102_Shell along
// the barrel. Reloading takes FireInterval alone, LoadedFireInterval with someone in the loader's seat. The aim key
// zooms the gunner's view.
//=============================================================================
class ACVehicle_M102_Weapon extends ROHelicopterWeapon;

/** Seconds between rounds with a loader in seat 1 */
var() float LoadedFireInterval;

simulated function float GetFireInterval(byte FireModeNum)
{
	if( FireModeNum == DEFAULT_FIREMODE && ACVehicle_M102(MyVehicle) != none && ACVehicle_M102(MyVehicle).HasLoader() )
		return LoadedFireInterval;
	return super.GetFireInterval(FireModeNum);
}

defaultproperties
{
	WeaponContentClass(0)="MutExtras.ACVehicle_M102_Weapon"
	SeatIndex=0
	VehicleClass=class'ACVehicle_M102'
	BarTexture=none

	bIronsightToZoom=true
	ZoomedFOV=25

	// Main fire: one shell
	FiringStatesArray(0)=WeaponFiring
	WeaponFireTypes(0)=EWFT_Projectile
	WeaponProjectiles(0)=class'ACVehicle_M102_Shell'
	FireInterval(0)=6.0
	LoadedFireInterval=3.5
	Spread(0)=0.002
	RoundsPerShot(0)=1
	AmmoDisplayNames(0)="HE"
	FireCameraAnim(0)=none
	// the server fires the shell (from its own gun's elevation and facing), not the gunner's game
	FireModeCanUseClientSideHitDetection(0)=false

	// No second fire mode
	FiringStatesArray(1)=none
	WeaponFireTypes(1)=EWFT_None
	WeaponProjectiles(1)=none
	FireInterval(1)=1.0
	RoundsPerShot(1)=0

	FireTriggerTags=(M102Fire)

	MaxAmmoCount=40

	PenetrationDepth=0
	MaxPenetrationTests=0
	MaxNumPenetrations=0
	SuppressionPower=40.0
}
