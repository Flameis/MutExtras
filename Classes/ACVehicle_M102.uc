//=============================================================================
// ACVehicle_M102
//=============================================================================
// The M102 105 mm howitzer, made from the stock M102 model (VH_VN_US_M102Howitzer), rigged and animated in
// MutExtrasVehicles (built by vehicle-builder\vehicles\m102\content.py).
//  - Seat 0, the gunner: lays the gun with the movement keys (W/S raise and lower the barrel, A/D swing the whole gun
//    round on its firing base) and fires ACVehicle_M102_Shell (ACVehicle_M102_Weapon). The mouse only looks round. The HUD shows the
//    elevation and the range it gives on level ground (100 m up to the shell's MaxRange).
//  - Seat 1, the loader: halves the time between rounds.
//  - The barrel starts raised (StartElevation) and stays where it was laid when the crew leaves.
//  - Firing plays the recoil animation, then the breech block drops and closes as the next round goes in.
//  - Bullets do not hurt the gun itself; rounds through the crew's places hit the crew.
// The shell's start and direction come from the gun's laid elevation and facing (not the model's posed muzzle, which a
// dedicated server does not keep up to date).
// Once it has landed and stopped, the gun is emplaced: taken out of physics (fixed in place, PHYS_None) and turned
// directly. Its facing (GunYaw) replicates like its elevation and every machine turns the model smoothly to it. (A
// vehicle's physics state only reaches clients every 0.1 to 1 s, which made a turning gun jerk and drift from where the
// server's gun pointed.) It goes back to physics when destroyed.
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
/** The gun's facing once emplaced (unreal units, a float so small steps add up exactly), set by the server */
var float					GunYaw;
/** The facing the model shows (follows GunYaw smoothly on clients) */
var float					ShownYaw;
/** Out of physics and fixed in place (after it has landed) */
var bool					bEmplaced;
var float					SpawnedAt;
var SkelControlSingleBone	PitchControl;

/** Where the barrel pivots (trunnion) and where the muzzle is from there with the barrel level, in the gun's frame */
var() vector				TrunnionOffset, MuzzleFromTrunnion;

/** Animations: the node in the anim tree that plays them, and their lengths at rate 1 */
var AnimNodeSequence		GunAnim;
var() float					FireAnimLength, ReloadAnimLength;

/** The loader's round: shown between the loader figure's hands, nose towards the breech, while the load animation
 * carries it (attached to the gun and moved each frame, so it never sits in one hand at an odd angle) */
var() StaticMeshComponent	LoaderShell;
var VehicleCrewProxy		LoaderShellOn;
var bool					bLoaderShellAttached;
/** Where the round goes in (the breech face with the barrel level), in the gun's frame */
var() vector				BreechPoint;
/** The load animation, and when in it (fractions of its length) the round is picked up and goes into the breech */
var() name					LoadAnim;
var() float					ShellPickUp, ShellInBreech;

/** Loading: the barrel dips to LoadElevation for the loader to ram the round in level, then goes back to where it was
 * laid (only the model: the aim is unchanged). Fractions of the reload (after the recoil) when the dip is complete and
 * when the ram is over (the breech closes then and the barrel rises). */
var() float					LoadElevation, LoadDipDone, LoadRamDone;
var float					LoadingStarted, LoadingInterval;

/** Firing effects */
var() ParticleSystem		MuzzleBlast;
var() float					MuzzleBlastScale;
var() AkEvent				FireBoom;

replication
{
	if( bNetDirty )
		GunElevation, GunYaw, bEmplaced;
}

simulated function PostBeginPlay()
{
	super.PostBeginPlay();

	if( Role == ROLE_Authority )
		GunElevation = StartElevation;
	ShownElevation = GunElevation;
	SpawnedAt = WorldInfo.TimeSeconds;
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

/** With nobody in the loader's seat, a stand-in in the gunner's uniform does the loading */
simulated function ROPawn CrewFigureLook(int Seat)
{
	local ROPawn Look;

	Look = super.CrewFigureLook(Seat);
	if( Look == none && Seat == 1 )
		Look = super.CrewFigureLook(0);
	return Look;
}

/** The loader figure loads the next round over the reload time, the round in his hand from pick-up to breech */
simulated function PlayLoading(float Interval)
{
	local float Rate, Length;
	local AnimSequence Seq;

	if( CrewFigures[1] == none || CrewFigures[1].bIsMeshHidden )
		return;
	Seq = CrewFigures[1].Mesh.FindAnimSequence(LoadAnim);
	Length = Seq != none ? Seq.SequenceLength : 5.2;
	Rate = Length / FMax(0.5, Interval - 0.2);
	PlayCrewFigureAction(1, LoadAnim, Rate);
	if( LoaderShell != none )
	{
		if( !bLoaderShellAttached )
		{
			Mesh.AttachComponent(LoaderShell, 'Carriage');
			LoaderShell.SetLightEnvironment(LightEnvironment);
			bLoaderShellAttached = true;
		}
		LoaderShellOn = CrewFigures[1];
		LoaderShell.SetHidden(true);
		SetTimer(ShellPickUp * Length / Rate, false, 'ShowLoaderShell');
		SetTimer(ShellInBreech * Length / Rate, false, 'HideLoaderShell');
	}
}

/** The round in the loader's hands is drawn in the same layer as the gun and the crew */
simulated function SetCrewDepth(ESceneDepthPriorityGroup DPG)
{
	super.SetCrewDepth(DPG);
	if( LoaderShell != none )
		LoaderShell.SetDepthPriorityGroup(DPG);
}

simulated function ShowLoaderShell()
{
	if( LoaderShell != none && LoaderShellOn != none && !LoaderShellOn.bIsMeshHidden )
		LoaderShell.SetHidden(false);
}

/** The round sits between the loader's hands, nose towards the breech */
simulated function UpdateLoaderShell()
{
	local vector Mid, Rel;

	if( LoaderShellOn == none || LoaderShellOn.bDeleteMe )
		return;
	Mid = (LoaderShellOn.Mesh.GetBoneLocation('CHR_LArmPalm') + LoaderShellOn.Mesh.GetBoneLocation('CHR_RArmPalm')) * 0.5;
	Rel = (Mid - Location) << Rotation;
	LoaderShell.SetTranslation(Rel);
	LoaderShell.SetRotation(rotator(BreechPoint - Rel));
}

simulated function HideLoaderShell()
{
	if( LoaderShell != none )
		LoaderShell.SetHidden(true);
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
	// vehicles get D as negative strafe (it steers a car right); here it swings the gun right
	TraverseInput = FClamp(-InStrafe, -1.0, 1.0);
	super.SetInputs(0.0, 0.0, 0.0);
}

simulated event Tick(float DeltaTime)
{
	super.Tick(DeltaTime);

	if( Health <= 0 )
		return;
	if( Role == ROLE_Authority )
	{
		if( !bEmplaced && Physics == PHYS_RigidBody && WorldInfo.TimeSeconds - SpawnedAt > 1.5 && VSize(Velocity) < 5.0 )
			Emplace();
		LayGun(DeltaTime);
		ShownElevation = GunElevation;
		ShownYaw = GunYaw;
	}
	else
	{
		// smoothly towards the elevation and facing as they arrive over the network
		ShownElevation += FClamp(GunElevation - ShownElevation, -2.0 * ElevationRate * DeltaTime, 2.0 * ElevationRate * DeltaTime);
		if( bEmplaced )
		{
			if( Abs(NormalizeRotAxis(int(GunYaw - ShownYaw))) > 8192 )
				ShownYaw = GunYaw;
			else
				ShownYaw += FClamp(NormalizeRotAxis(int(GunYaw - ShownYaw)), -2.0 * TraverseRate * DegToUnrRot * DeltaTime, 2.0 * TraverseRate * DegToUnrRot * DeltaTime);
			FaceYaw(ShownYaw);
		}
	}
	ShowElevation(LoadingPose(ShownElevation));
	if( LoaderShell != none && !LoaderShell.HiddenGame )
		UpdateLoaderShell();
}

/** The elevation the model shows during a reload: down to the loading angle and back up in time for the next round */
simulated function float LoadingPose(float Laid)
{
	local float T, Usable, Down, Up, W;

	if( LoadingInterval <= 0.0 )
		return Laid;
	T = WorldInfo.TimeSeconds - LoadingStarted;
	Usable = LoadingInterval - 0.2;
	Down = LoadDipDone * Usable;
	Up = LoadRamDone * Usable;
	if( T <= FireAnimLength || T >= LoadingInterval - 0.1 )
		W = 0.0;
	else if( T < Down )
		W = (T - FireAnimLength) / FMax(0.1, Down - FireAnimLength);
	else if( T < Up )
		W = 1.0;
	else
		W = 1.0 - (T - Up) / FMax(0.1, LoadingInterval - 0.1 - Up);
	W = FClamp(W, 0.0, 1.0);
	W = W * W * (3.0 - 2.0 * W);
	return Laid + (LoadElevation - Laid) * W;
}

/** Landed and stopped: fix it in place and turn it directly from now on */
function Emplace()
{
	GunYaw = Rotation.Yaw;
	ShownYaw = GunYaw;
	bEmplaced = true;
	Velocity = vect(0,0,0);
	SetPhysics(PHYS_None);
}

simulated function FaceYaw(float Yaw)
{
	local rotator R;

	R = Rotation;
	if( R.Yaw == int(Yaw) )
		return;
	R.Yaw = int(Yaw);
	SetRotation(R);
}

/** Swinging past someone pushes them aside (a fixed vehicle moving slowly into a pawn would otherwise crush it) */
event bool EncroachingOn(Actor Other)
{
	local Pawn P;
	local vector Push;

	P = Pawn(Other);
	if( P == none || Vehicle(Other) != none )
		return super.EncroachingOn(Other);
	Push = Normal(P.Location - Location) * 200;
	Push.Z = 100;
	P.AddVelocity(Push, Location, class'DamageType');
	return false;
}

function bool Died(Controller Killer, class<DamageType> DamageType, vector HitLocation)
{
	// a wreck is a physics object again
	if( Physics != PHYS_RigidBody )
		SetPhysics(PHYS_RigidBody);
	bEmplaced = false;
	return super.Died(Killer, DamageType, HitLocation);
}

function LayGun(float DeltaTime)
{
	local rotator R;

	if( Driver == none && !bScriptedInputs )
		return;
	if( ElevateInput != 0.0 )
		GunElevation = FClamp(GunElevation + ElevateInput * ElevationRate * DeltaTime, MinElevation, MaxElevation);
	if( TraverseInput == 0.0 || !bEmplaced )
		return;
	GunYaw += TraverseInput * TraverseRate * DegToUnrRot * DeltaTime;
	R = Rotation;
	R.Yaw = int(GunYaw);
	SetRotation(R);
	// blocked (the trail against a wall): stay where it got to
	if( Rotation.Yaw != R.Yaw )
		GunYaw = Rotation.Yaw;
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
	return class'ACVehicle_M102_Shell'.static.RangeAt(GunElevation, PhysicsVolume.GetGravityZ()) / 50.0;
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
	local ACVehicle_M102_Weapon Gun;
	local string S;
	local float X, Y, XL, YL;

	super.DisplayHud(Hud, Canvas, SeatIndex);

	if( Canvas == none || Driver == none )
		return;
	Gun = ACVehicle_M102_Weapon(Seats[0].Gun);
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
	local string Sign;

	T = Round(V * 10.0);
	if( T < 0 )
	{
		Sign = "-";
		T = -T;
	}
	return Sign$string(T / 10)$"."$string(T - (T / 10) * 10);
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
	LoadingInterval = HasLoader() ? class'ACVehicle_M102_Weapon'.default.LoadedFireInterval : class'ACVehicle_M102_Weapon'.default.FireInterval[0];
	LoadingStarted = WorldInfo.TimeSeconds;
	PlayGunAnim('Fire', 1.0);
	SetTimer(FireAnimLength, false, 'StartReloadAnim');
	PlayLoading(LoadingInterval);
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
	Interval = LoadingInterval > 0.0 ? LoadingInterval : class'ACVehicle_M102_Weapon'.default.FireInterval[0];
	// the breech starts closing (70% of the Reload animation) as the loader finishes ramming the round
	PlayGunAnim('Reload', 0.70 * ReloadAnimLength / FMax(0.3, LoadRamDone * (Interval - 0.2) - FireAnimLength));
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
	OccupantSockets(0)=GunnerBody
	OccupantSockets(1)=LoaderBody
	BodyFriction=-1.0

	MinElevation=-5.0
	MaxElevation=87.13	// 100 m (range = 1000 m * sin(2 x elevation))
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

	// ---- Crew figures: the gunner sits by the sight, the loader stands behind the breech. Each player sees the other's
	// figure, not their own (the gunner's view is from his figure's eyes). Poses from RO2's Panzer IV crew, the loader's
	// stood up.
	CrewSpots(0)=(Anim=Gunner_Close_Idle,Bone=Carriage,Offset=(X=-46,Y=63,Z=0),Yaw=0)
	// the loader stands behind the breech to the right of the bore, turned 40 degrees left, so his ram goes along the bore
	// (placement solved in Blender: his hands meet at the breech at the ram; vehicle-builder\rs2veh\crewanim.py, vehicles\m102\content.py)
	CrewFigureAnimSet=AnimSet'MutExtrasVehicles.M102.M102_Crew'
	CrewSpots(1)=(Anim=M102_Loader_Idle,Bone=Carriage,Offset=(X=-71.6,Y=29,Z=-1),Yaw=-7282)
	LoadAnim=M102_Loader_Load
	BreechPoint=(X=-52,Y=0,Z=57)
	ShellPickUp=0.12
	ShellInBreech=0.82
	LoadElevation=0.0
	LoadDipDone=0.6
	LoadRamDone=0.87
	Begin Object Class=StaticMeshComponent Name=LoaderShellMesh
		StaticMesh=StaticMesh'WP_VN_3rd_Projectile.Mesh.M79_Projectile'
		Scale=2.6
		HiddenGame=true
		CastShadow=false
		CollideActors=false
		BlockActors=false
		BlockRigidBody=false
	End Object
	LoaderShell=LoaderShellMesh

	MuzzleBlast=ParticleSystem'FX_VN_Weapons.MuzzleFlashes.FX_VN_RPG_1stP_3rdP_frontblast'
	MuzzleBlastScale=2.5
	FireBoom=AkEvent'WW_EXP_M18Claymore.Play_EXP_M18Claymore_Explosion'

	// ---- Seats: the gunner (the gun) and the loader. The crew is hidden; each views from a camera socket.
	CrewAnimSet=AnimSet'VH_VN_US_OH6.Anim.CHR_OH6_anims'

	Seats.Empty
	Seats(0)={(	GunClass=class'ACVehicle_M102_Weapon',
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
