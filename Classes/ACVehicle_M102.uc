//=============================================================================
// ACVehicle_M102
//=============================================================================
// The M102 105 mm howitzer, made from the stock M102 model (VH_VN_US_M102Howitzer), rigged and animated in
// MutExtrasVehicles (built by Src\VehicleWork\build_howitzer.py).
//  - Seat 0, the gunner: lays the gun with the movement keys (W/S raise and lower the barrel, A/D swing the whole gun
//    round on its firing base) and fires ACHowitzerShell (ACVWeap_M102). The mouse only looks round. The HUD shows the
//    elevation and the range it gives on level ground (100 m up to the shell's MaxRange).
//  - Seat 1, the loader: halves the time between rounds.
//  - The barrel starts raised (StartElevation) and stays where it was laid when the crew leaves.
//  - Firing plays the recoil animation, then the breech block drops and closes as the next round goes in.
//  - Bullets do not hurt the gun itself; rounds through the crew's places hit the crew.
// The shell's start and direction come from the gun's laid elevation and facing (not the model's posed muzzle, which a
// dedicated server does not keep up to date).
//=============================================================================
class ACVehicle_M102 extends ACVehicleWheeled
	placeable;

/** Laying the gun: elevation limits and speed (degrees, degrees a second), swing speed (degrees a second) */
var() float					MinElevation, MaxElevation, ElevationRate, TraverseRate, StartElevation;
/** The barrel's elevation (degrees), set by the server from the gunner's keys */
var float					GunElevation;
/** The elevation the model shows (follows GunElevation smoothly on clients) */
var float					ShownElevation;
/** The gunner's keys this frame: + raises / swings right */
var float					ElevateInput, TraverseInput;
/** The yaw the gun is being swung to (unreal units, kept as a float so small steps add up exactly) */
var float					LaidYaw;
var bool					bSwinging;
var SkelControlSingleBone	PitchControl;

/** Where the barrel pivots (trunnion) and where the muzzle is from there with the barrel level, in the gun's frame */
var() vector				TrunnionOffset, MuzzleFromTrunnion;

/** Animations: the node in the anim tree that plays them, and their lengths at rate 1 */
var AnimNodeSequence		GunAnim;
var() float					FireAnimLength, ReloadAnimLength;

/** Firing effects */
var() ParticleSystem		MuzzleBlast;
var() float					MuzzleBlastScale;
var() AkEvent				FireBoom;

replication
{
	if( bNetDirty )
		GunElevation;
}

simulated function PostBeginPlay()
{
	super.PostBeginPlay();

	if( Role == ROLE_Authority )
		GunElevation = StartElevation;
	ShownElevation = GunElevation;
}

simulated event PostInitAnimTree(SkeletalMeshComponent SkelComp)
{
	super.PostInitAnimTree(SkelComp);

	if( SkelComp != Mesh )
		return;
	GunAnim = AnimNodeSequence(Mesh.FindAnimNode('Anim'));
	PitchControl = SkelControlSingleBone(Mesh.FindSkelControl('GunPitch'));
	ShowElevation(GunElevation);
}

/** Someone is in the loader's seat */
simulated function bool HasLoader()
{
	return Seats.Length > 1 && (GetSeatPRI(1) != none || (Seats[1].SeatPawn != none && Seats[1].SeatPawn.Driver != none));
}

// =====================================================================================================================
// Laying the gun with the keys
// =====================================================================================================================

/** The movement keys lay the gun; it has no drive */
simulated function SetInputs(float InForward, float InStrafe, float InUp)
{
	if( bScriptedInputs )
	{
		InForward = ScriptedForward;
		InStrafe = ScriptedStrafe;
	}
	ElevateInput = FClamp(InForward, -1.0, 1.0);
	TraverseInput = FClamp(InStrafe, -1.0, 1.0);
	super.SetInputs(0.0, 0.0, 0.0);
}

simulated event Tick(float DeltaTime)
{
	super.Tick(DeltaTime);

	if( Health <= 0 )
		return;
	if( Role == ROLE_Authority )
	{
		LayGun(DeltaTime);
		ShownElevation = GunElevation;
	}
	else
	{
		// smoothly towards the elevation as it arrives over the network
		ShownElevation += FClamp(GunElevation - ShownElevation, -2.0 * ElevationRate * DeltaTime, 2.0 * ElevationRate * DeltaTime);
	}
	ShowElevation(ShownElevation);
}

function LayGun(float DeltaTime)
{
	local rotator R;

	if( Driver == none && !bScriptedInputs )
		return;
	if( ElevateInput != 0.0 )
		GunElevation = FClamp(GunElevation + ElevateInput * ElevationRate * DeltaTime, MinElevation, MaxElevation);
	if( TraverseInput == 0.0 )
	{
		bSwinging = false;
		return;
	}
	if( !bSwinging )
		LaidYaw = Rotation.Yaw;
	bSwinging = true;
	LaidYaw += TraverseInput * TraverseRate * DegToUnrRot * DeltaTime;
	R = Rotation;
	R.Yaw = int(LaidYaw);
	Mesh.SetRBRotation(R);
	SetRotation(R);
}

simulated function ShowElevation(float Degrees)
{
	local rotator R;

	if( PitchControl == none )
		return;
	R.Pitch = int(Degrees * DegToUnrRot);
	PitchControl.BoneRotation = R;
	PitchControl.SetSkelControlStrength(1.0, 0.0);
}

/** Where the shell leaves and which way, from the laid elevation and the gun's facing */
simulated function MuzzleLocationAndRotation(out vector L, out rotator R)
{
	local vector M, Dir;
	local float E;

	E = GunElevation * DegToRad;
	M.X = MuzzleFromTrunnion.X * Cos(E) - MuzzleFromTrunnion.Z * Sin(E);
	M.Z = MuzzleFromTrunnion.X * Sin(E) + MuzzleFromTrunnion.Z * Cos(E);
	L = Location + ((TrunnionOffset + M) >> Rotation);
	Dir.X = Cos(E);
	Dir.Z = Sin(E);
	R = rotator(Dir >> Rotation);
}

/** Range on level ground at the current elevation, in metres */
simulated function float RangeMetres()
{
	return class'ACHowitzerShell'.static.RangeAt(GunElevation, PhysicsVolume.GetGravityZ()) / 50.0;
}

// =====================================================================================================================
// Firing
// =====================================================================================================================

simulated function rotator GetWeaponAim(ROVehicleWeapon VWeapon)
{
	local vector L;
	local rotator R;

	if( VWeapon != none && VWeapon.SeatIndex == 0 )
	{
		MuzzleLocationAndRotation(L, R);
		return R;
	}
	return super.GetWeaponAim(VWeapon);
}

simulated function vector GetPhysicalFireStartLoc(ROWeapon ForWeapon)
{
	local vector L;
	local rotator R;

	if( ROVehicleWeapon(ForWeapon) != none && ROVehicleWeapon(ForWeapon).SeatIndex == 0 )
	{
		MuzzleLocationAndRotation(L, R);
		return L;
	}
	return super.GetPhysicalFireStartLoc(ForWeapon);
}

/** The gunner's readout: elevation, the range it gives, shells left */
simulated function DisplayHud(ROHud Hud, Canvas Canvas, optional int SeatIndex)
{
	local ACVWeap_M102 Gun;
	local string S;
	local float X, Y, XL, YL;

	super.DisplayHud(Hud, Canvas, SeatIndex);

	if( Canvas == none || Driver == none )
		return;
	Gun = ACVWeap_M102(Seats[0].Gun);
	S = "Elevation "$FormatTenths(GunElevation)$" deg    Range about "$int(RangeMetres())$" m";
	if( Gun != none )
		S = S$"    Shells "$Gun.AmmoCount;
	Canvas.Font = class'Engine'.static.GetMediumFont();
	Canvas.TextSize(S, XL, YL);
	X = (Canvas.ClipX - XL) * 0.5;
	Y = Canvas.ClipY * 0.80;
	Canvas.SetDrawColor(0, 0, 0, 160);
	Canvas.SetPos(X + 1, Y + 1);
	Canvas.DrawText(S);
	Canvas.SetDrawColor(235, 225, 190, 255);
	Canvas.SetPos(X, Y);
	Canvas.DrawText(S);
	S = "W / S raise and lower     A / D swing the gun     Fire to shoot";
	Canvas.TextSize(S, XL, YL);
	Canvas.SetDrawColor(200, 200, 200, 200);
	Canvas.SetPos((Canvas.ClipX - XL) * 0.5, Y + YL * 1.2);
	Canvas.DrawText(S);
}

static function string FormatTenths(float V)
{
	local int T;

	T = Round(V * 10.0);
	return (T < 0 ? "-" : "")$(Abs(T) / 10)$"."$(Abs(T) % 10);
}

/** The prompt shows the gunner's seat as a gunner's */
simulated function byte EntrySeatType(int SeatIndex)
{
	return SeatIndex == 0 ? 1 : 2;
}

simulated function VehicleWeaponFireEffects(vector HitLocation, int SeatIndex)
{
	local vector L;
	local rotator R;
	local ParticleSystemComponent PSC;

	super.VehicleWeaponFireEffects(HitLocation, SeatIndex);

	if( SeatIndex != 0 )
		return;
	PlayGunAnim('Fire', 1.0);
	SetTimer(FireAnimLength, false, 'StartReloadAnim');
	MuzzleLocationAndRotation(L, R);
	if( MuzzleBlast != none && WorldInfo.MyEmitterPool != none )
	{
		PSC = WorldInfo.MyEmitterPool.SpawnEmitter(MuzzleBlast, L, R);
		if( PSC != none )
			PSC.SetScale(MuzzleBlastScale);
	}
	if( FireBoom != none )
		PlaySoundBase(FireBoom, true);
}

/** The breech opens and closes over the rest of the reload */
simulated function StartReloadAnim()
{
	local float Interval;

	if( Health <= 0 )
		return;
	Interval = HasLoader() ? class'ACVWeap_M102'.default.LoadedFireInterval : class'ACVWeap_M102'.default.FireInterval[0];
	PlayGunAnim('Reload', ReloadAnimLength / FMax(0.5, Interval - FireAnimLength - 0.2));
}

simulated function PlayGunAnim(name Sequence, float Rate)
{
	if( GunAnim == none )
		return;
	GunAnim.SetAnim(Sequence);
	GunAnim.PlayAnim(false, Rate, 0.0);
}

// =====================================================================================================================
// Damage: steel, so only explosives and heavy weapons hurt the gun; the crew's places pass hits to the crew
// =====================================================================================================================

simulated function float SoftSkinScale(class<DamageType> DamageType)
{
	return 0.0;
}

defaultproperties
{
	Health=600
	CabinHitNames(0)=Crew
	CabinHitOccupantScale(0)=1.0
	OccupantHitRadius=24.0
	OccupantHitBelow=96.0
	BodyFriction=-1.0

	MinElevation=-5.0
	MaxElevation=70.0
	ElevationRate=6.0
	TraverseRate=12.0
	StartElevation=58.5
	// from build_howitzer.py: the trunnion, and the muzzle from it with the barrel level
	TrunnionOffset=(X=-49.44,Y=0.0,Z=58.13)
	MuzzleFromTrunnion=(X=185.17,Y=0.0,Z=-2.17)
	FireAnimLength=1.0
	ReloadAnimLength=1.6

	MaxLookYaw=32767
	MaxLookPitchUp=9000
	MaxLookPitchDown=6000

	GroundSpeed=0
	AirSpeed=0
	MaxSpeed=200

	// ---- Model
	Begin Object Name=ROSVehicleMesh
		SkeletalMesh=SkeletalMesh'MutExtrasVehicles.M102.M102_Howitzer'
		PhysicsAsset=PhysicsAsset'MutExtrasVehicles.M102.M102_Howitzer_Physics'
		AnimTreeTemplate=AnimTree'MutExtrasVehicles.M102.M102_Howitzer_Tree'
		AnimSets(0)=AnimSet'MutExtrasVehicles.M102.M102_Howitzer_Anims'
		LightingChannels=(Dynamic=TRUE,Unnamed_1=TRUE,bInitialized=TRUE)
		bUseSingleBodyPhysics=1
		bUpdateSkelWhenNotRendered=true
	End Object

	Begin Object Name=CollisionCylinder
		CollisionHeight=50.0
		CollisionRadius=120.0
		Translation=(X=-30.0,Y=0.0,Z=50.0)
	End Object
	CylinderComponent=CollisionCylinder

	DestroyedSkeletalMesh=SkeletalMesh'MutExtrasVehicles.M102.M102_Howitzer'
	DestroyedPhysicsAsset=PhysicsAsset'MutExtrasVehicles.M102.M102_Howitzer_Physics'
	DestroyedMaterial=MaterialInstanceConstant'MutExtrasVehicles.M102.M102_Burnt'
	ExplosionSound=AkEvent'WW_CMD_Artillery.Play_CMD_Artillery_EXP_Artillery'
	SecondaryExplosion=ParticleSystem'FX_VN_Weapons.Explosions.FX_VN_Mortar'
	ExplosionTemplate=none
	BigExplosionSocket=none
	ExplosionDamageType=class'RODmgType_VehicleExplosion'
	ExplosionDamage=60.0
	ExplosionRadius=350.0
	ExplosionMomentum=40000
	InnerExplosionShakeRadius=300.0
	OuterExplosionShakeRadius=1000.0
	TimeTilSecondaryVehicleExplosion=0
	bHasTurretExplosion=false

	EngineSoundEvent=none

	MuzzleBlast=ParticleSystem'FX_VN_Weapons.MuzzleFlashes.FX_VN_RPG_1stP_3rdP_frontblast'
	MuzzleBlastScale=2.5
	FireBoom=AkEvent'WW_CMD_Artillery.Play_CMD_Artillery_Init_Fire'

	// ---- Seats: the gunner (the gun) and the loader. The crew is hidden; each views from a camera socket.
	CrewAnimSet=AnimSet'VH_VN_US_OH6.Anim.CHR_OH6_anims'

	Seats.Empty
	Seats(0)={(	GunClass=class'ACVWeap_M102',
				GunSocket=(Muzzle),
				GunPivotPoints=(Cradle),
				CameraTag=GunnerCam,
				CameraOffset=-420,
				SeatAnimBlendName=None,
				SeatPositions=((bDriverVisible=false,bAllowFocus=false,PositionCameraTag=GunnerCam,ViewFOV=0.0,bViewFromCameraTag=true,bDrawOverlays=false,
									PositionIdleAnim=Pilot_Idle,DriverIdleAnim=Pilot_Idle,AlternateIdleAnim=Pilot_Idle,SeatProxyIndex=0,
									PositionFlinchAnims=(Pilot_Flinch),PositionDeathAnims=(Pilot_Death))),
				bSeatVisible=false,
				SeatBone=Carriage,
				DriverDamageMult=0.0,
				InitialPositionIndex=0,
				FiringPositionIndex=0,
				SeatRotation=(Pitch=0,Yaw=0,Roll=0),
				MuzzleFlashLightClass=(none, none)
				)}
	Seats(1)={(	CameraTag=LoaderCam,
				CameraOffset=-420,
				SeatAnimBlendName=None,
				SeatPositions=((bDriverVisible=false,bAllowFocus=false,PositionCameraTag=LoaderCam,ViewFOV=0.0,bViewFromCameraTag=true,bDrawOverlays=false,
									PositionIdleAnim=Pilot_Idle,DriverIdleAnim=Pilot_Idle,AlternateIdleAnim=Pilot_Idle,SeatProxyIndex=1,
									PositionFlinchAnims=(Pilot_Flinch),PositionDeathAnims=(Pilot_Death))),
				TurretVarPrefix="PassengerOne",
				bSeatVisible=false,
				SeatBone=Carriage,
				DriverDamageMult=0.0,
				InitialPositionIndex=0,
				SeatRotation=(Pitch=0,Yaw=0,Roll=0),
				GunClass=none,
				MuzzleFlashLightClass=(none, none)
				)}

	SeatProxies.Empty
	SeatProxies(0)={(SeatIndex=0,PositionIndex=0,bExposedToRain=true)}
	SeatProxies(1)={(SeatIndex=1,PositionIndex=0,bExposedToRain=true)}

	EntryPoints.Empty
	EntryPoints(0)=(CollisionRadius=50, CollisionHeight=60, AttachBone=Carriage, LocationOffset=(X=-92,Y=70,Z=50), SeatIndex=0)
	EntryPoints(1)=(CollisionRadius=50, CollisionHeight=60, AttachBone=Carriage, LocationOffset=(X=-100,Y=-70,Z=50), SeatIndex=1)

	// Places to step off: beside the gunner, beside the loader, behind the trail, either side of the barrel (Z is the
	// height the room check is made at). The loader tries the loader's side first.
	ExitPositions(0)=(X=-92,Y=105,Z=60)
	ExitPositions(1)=(X=-100,Y=-105,Z=60)
	ExitPositions(2)=(X=-270,Y=0,Z=60)
	ExitPositions(3)=(X=40,Y=110,Z=60)
	ExitPositions(4)=(X=40,Y=-110,Z=60)
	SeatExit(1)=1

	MeshAttachments.Empty
	VehicleEffects.Empty

	// No wheels for the physics: the gun rests on its carriage and trail
	Wheels.Empty
}
