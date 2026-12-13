//=============================================================================
// ACVehicle_M102_Shell
//=============================================================================
// A 105 mm high-explosive shell from the M102 howitzer (ACVehicle_M102). It flies a ballistic arc with no air drag and
// bursts on impact with the effects and damage of a commander's artillery round. It arms 5 m from the muzzle.
// Its muzzle speed is set from the map's gravity so that 45 degrees reaches MaxRange on level ground; then
// range = MaxRange * sin(2 * elevation) (100 m at about 3 degrees).
//=============================================================================
class ACVehicle_M102_Shell extends M79GrenadeProjectile;

/** Range at 45 degrees on level ground (unreal units: 50 = 1 m) */
var() float MaxRange;

/** Muzzle speed for MaxRange under this gravity (GravityZ is negative) */
static function float MuzzleSpeed(float GravityZ)
{
	return Sqrt(default.MaxRange * Abs(GravityZ));
}

/** Range on level ground at an elevation in degrees */
static function float RangeAt(float ElevationDegrees, float GravityZ)
{
	return FMax(0.0, default.MaxRange * Sin(2.0 * ElevationDegrees * DegToRad));
}

function Init(vector Direction, optional vector InitialVelocity = vect(0,0,0))
{
	Speed = MuzzleSpeed(PhysicsVolume.GetGravityZ());
	MaxSpeed = Speed;
	super.Init(Direction, InitialVelocity);
}

defaultproperties
{
	MaxRange=50000.0		// 1000 m
	Speed=5100				// set in Init from gravity (about 102 m/s at normal gravity)
	MaxSpeed=5100
	BallisticCoefficient=100000.0	// no air drag to speak of, so the range sums hold
	LifeSpan=60.0

	ArmingDistanceSq=62500.0	// 5 m
	bBounce=false
	Bounces=0

	MyDamageType=class'RODmgTypeArtillery'
	MyExpImpactDamageType=class'RODmgTypeArtillery'
	ImpactDamage=500
	Damage=500
	DamageRadius=1000
	RadialDamageFalloffExponent=1.5
	MomentumTransfer=10000

	ProjExplosionTemplate=ParticleSystem'FX_VN_Weapons.Explosions.FX_VN_Massive2'
	WaterExplosionTemplate=ParticleSystem'FX_VN_Impacts.Water.FX_VN_Satchel_Water'
	ExplosionSound=AkEvent'WW_CMD_Artillery.Play_CMD_Artillery_EXP_Artillery'
	ExplosionDecal=MaterialInstanceConstant'FX_VN_Impacts.Material.M_GrenadeMark_INST'
	DecalHeight=1000
	DecalWidth=1000
	MaxExplosionLightDistance=2500.0
	MaxEffectDistance=500000.0

	ShakeScale=3.0
	SuppressBlurScalar=2.1
	SuppressAnimationScalar=0.7
	ExplodeExposureScale=0.35
	SuppressionTypeStunning=SET_ArtilleryStunning
	SuppressionTypeNonStunning=SET_ArtilleryNonStunning

	bAlwaysRelevant=true
	NetCullDistanceSquared=+1000000000.0

	Begin Object Name=ProjectileMesh
		Scale=3.0
		MaxDrawDistance=20000
	End Object
}
