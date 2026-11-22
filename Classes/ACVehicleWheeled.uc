//=============================================================================
// ACVehicleWheeled
//=============================================================================
// Base for MutExtras' wheeled vehicles (cars and the like), built on the game's unused wheeled vehicle class and its
// car physics (ROVehicleSimCar).
//  - Anyone on the vehicle's team can drive or ride; there is no crew role.
//  - Occupants sit hidden inside the model. Each seat views from a camera socket on the model, with free look.
//  - Doors (SkelControlSingleBone controls in the anim tree) swing open when someone gets in or out of their seat.
//  - Soft skin: bullets and grenades damage it as they do helicopters (ground vehicles normally ignore them). Rounds
//    through the cabin or doors near a seat hit whoever sits there. Hits to the named engine box stop the engine.
// Subclasses give the model, wheels, seats, doors and tuning (see ACVehicle_Sedan).
//=============================================================================
class ACVehicleWheeled extends ROVehicleWheeled
	abstract;

/** A door: its control in the anim tree, how far it opens and the seat it serves */
struct ACDoor
{
	var name		ControlName;
	var rotator		OpenRotation;
	var byte		SeatIndex;
};
var() array<ACDoor>			Doors;
var() float					DoorSwingTime;		// seconds to swing fully open or shut
var() float					DoorHoldTime;		// seconds a door stays open
var array<SkelControlSingleBone> DoorControls;
var array<float>			DoorOpenedAt;		// when each door was last opened (client)
var byte					SeatWasOccupied[8];	// last seen occupancy per seat (client), to spot getting in and out

/** First-person look limits round the seat's camera socket (unreal rotation units) */
var() int					MaxLookYaw, MaxLookPitchUp, MaxLookPitchDown;

/** Damage */
var() float					SoftSkinScaleDefault;	// damage scale for damage types that are not RO damage types
var() name					EngineHitName;			// named box on the physics asset that is the engine
var() int					EngineHealth;			// engine hit points
var int						EngineDamage;
var repnotify bool			bEngineDead;
var() name					CabinHitNames[2];		// named boxes whose hits can reach the occupants
var() float					CabinHitOccupantScale[2];
var() float					OccupantHitRadius;		// how close (sideways) to a seat's camera a hit must be to reach its occupant
var() float					OccupantHitBelow;		// how far below the seat camera a hit still reaches its occupant
var() name					OccupantSockets[8];		// per seat, where the occupant's head is when that is not the seat camera

/** Friction of the body's collision while the vehicle is in one piece (below 0: the physics material's own). A low
 * value lets a car that scrapes a bump slide off it on its wheels instead of beaching. */
var() float					BodyFriction;
var PhysicalMaterial		BodyMaterial;

/** Leaving: the ExitPositions entry each seat tries first (the rest follow in order). Fixed exit positions are used
 * because the game's automatic search starts at the origin, which sits near the ground, and often finds nothing. */
var() byte					SeatExit[8];

/** Crew figures: per seat, the pose (an animation in CrewFigureAnimSet; none for no figure), the bone it sits on and
 * where: the animation's origin in the bone's frame, as measured in Blender with the PSK/PSA add-on. In the game a
 * figure stands 45 units lower than its attachment point and is turned a quarter turn clockwise against Blender
 * (measured with THSuiteHowitzer), so SpawnCrewFigure adds CrewFigureLift and CrewFigureTurn. */
struct ACCrewSpot
{
	var name		Anim;
	var name		Bone;
	var vector		Offset;
	var int			Yaw;
};
var() ACCrewSpot			CrewSpots[8];
var() AnimSet				CrewFigureAnimSet;
/** Show this machine's own player's figure too (where the seat camera is clear of the figure's head) */
var() bool					bShowOwnCrewFigure;
var() float					CrewFigureLift;
var() int					CrewFigureTurn;
var VehicleCrewProxy		CrewFigures[8];
var ROPawn					CrewFigureOf[8];
var int						CrewActionSeat;
var float					NextCrewUpdate;

/** Tests drive with these instead of the player's input */
var bool					bScriptedInputs;
var float					ScriptedForward, ScriptedStrafe;

/** Engine sound pitch follows speed (EngineRPMParam 0..1 up to this speed) */
var() float					EngineSoundTopSpeed;

/** Extra downward pull (uu/s^2, on top of gravity's 520) while any wheel is off the ground, so a bump doesn't throw
 * the vehicle into the air. Nothing extra while all wheels touch, so it rests on its springs as modelled. */
var() float					AirborneGravity;

/** Seats beyond the driver: replicated per-seat state the seat code looks up by TurretVarPrefix */
var repnotify byte			PassengerOneCurrentPositionIndex;
var repnotify bool			bDrivingPassengerOne;
var repnotify byte			PassengerTwoCurrentPositionIndex;
var repnotify bool			bDrivingPassengerTwo;
var repnotify byte			PassengerThreeCurrentPositionIndex;
var repnotify bool			bDrivingPassengerThree;
var repnotify byte			PassengerFourCurrentPositionIndex;
var repnotify bool			bDrivingPassengerFour;

replication
{
	if( bNetDirty )
		PassengerOneCurrentPositionIndex, PassengerTwoCurrentPositionIndex, PassengerThreeCurrentPositionIndex,
		PassengerFourCurrentPositionIndex, bDrivingPassengerOne, bDrivingPassengerTwo, bDrivingPassengerThree,
		bDrivingPassengerFour, bEngineDead;
}

// =====================================================================================================================
// Set up
// =====================================================================================================================

simulated function PostBeginPlay()
{
	super.PostBeginPlay();

	ReplaceEntryActors();
	SetBodyFriction();

	// A spawned vehicle sleeps where it is put until something touches it
	if( Role == ROLE_Authority )
		Mesh.WakeRigidBody();
}

/** Swaps the stock entry spots (which show the "get in" prompt to the vehicle's team only) for ACVehicleEntryActor */
simulated function ReplaceEntryActors()
{
	local int i;
	local ACVehicleEntryActor EA;

	for( i = 0; i < EntryPoints.Length; i++ )
	{
		if( EntryPoints[i].EntryActor != none )
		{
			EntryPoints[i].EntryActor.SetBase(none);
			EntryPoints[i].EntryActor.Destroy();
			EntryPoints[i].EntryActor = none;
		}
		EA = Spawn(class'ACVehicleEntryActor', self,, Location, Rotation,, true);
		if( EA == none )
			continue;
		EA.SetCollisionSize(EntryPoints[i].CollisionRadius, EntryPoints[i].CollisionHeight);
		EA.SetBase(self,, Mesh, EntryPoints[i].AttachBone);
		EA.SetRelativeLocation(EntryPoints[i].LocationOffset);
		EA.SeatIndex = EntryPoints[i].SeatIndex;
		EA.SetSeatType(EntrySeatType(EntryPoints[i].SeatIndex));
		EntryPoints[i].EntryActor = EA;
	}
}

/** The prompt icon for a seat: 0 driver, 1 gunner, 2 passenger */
simulated function byte EntrySeatType(int SeatIndex)
{
	return SeatIndex == 0 ? 0 : 2;
}

/** Who may get in (as this machine sees it): anyone while it is empty, then the occupants' team */
simulated function bool UsableByTeam(byte T)
{
	local int i;

	for( i = 0; i < Seats.Length; i++ )
		if( SeatbDriving(i,, true) )
			return Team == T;
	return true;
}

/** Gives the body BodyFriction (a copy of its physics material with that friction) */
simulated function SetBodyFriction()
{
	local PhysicalMaterial Template;

	if( BodyFriction < 0.0 )
		return;
	if( Mesh.PhysicsAsset != none && Mesh.PhysicsAsset.BodySetup.Length > 0 && Mesh.PhysicsAsset.BodySetup[0] != none )
		Template = Mesh.PhysicsAsset.BodySetup[0].PhysMaterial;
	if( Template == none )
		Template = DefaultPhysicalMaterial;
	if( Template != none )
		BodyMaterial = new(self) class'PhysicalMaterial'(Template);
	else
		BodyMaterial = new(self) class'PhysicalMaterial';
	BodyMaterial.Friction = BodyFriction;
	Mesh.SetPhysMaterialOverride(BodyMaterial);
}

function bool Died(Controller Killer, class<DamageType> DamageType, vector HitLocation)
{
	// A wreck gets its full friction back
	if( BodyMaterial != none )
		Mesh.SetPhysMaterialOverride(none);
	return super.Died(Killer, DamageType, HitLocation);
}

simulated event PostInitAnimTree(SkeletalMeshComponent SkelComp)
{
	local int i;

	super.PostInitAnimTree(SkelComp);

	if( SkelComp != Mesh )
		return;
	DoorControls.Length = Doors.Length;
	DoorOpenedAt.Length = Doors.Length;
	for( i = 0; i < Doors.Length; i++ )
	{
		DoorControls[i] = SkelControlSingleBone(Mesh.FindSkelControl(Doors[i].ControlName));
		DoorOpenedAt[i] = -100.0;
	}
}

// =====================================================================================================================
// Who can use it: anyone on its team
// =====================================================================================================================

function bool DriverEnter(Pawn P)
{
	TakeTeamOf(P);
	if( !super.DriverEnter(P) )
		return false;
	if( bEngineDead )
		StopEngineSound();
	return true;
}

function bool PassengerEnter(Pawn P, int SeatIndex)
{
	TakeTeamOf(P);
	return super.PassengerEnter(P, SeatIndex);
}

/** An empty vehicle belongs to the team of whoever gets in first (the game only seats a vehicle's own team) */
function TakeTeamOf(Pawn P)
{
	local int i;

	if( P == none || P.GetTeamNum() > 1 )
		return;
	for( i = 0; i < Seats.Length; i++ )
		if( Seats[i].SeatPawn != none && Seats[i].SeatPawn.Driver != none )
			return;
	Team = P.GetTeamNum();
}

/** Puts a leaving occupant at their own seat's exit first */
function bool PlaceExitingDriver(optional Pawn ExitingDriver)
{
	local int Seat, First;
	local vector Swap;
	local bool bPlaced;

	if( ExitingDriver == none )
		ExitingDriver = Driver;
	for( Seat = Seats.Length - 1; Seat > 0; Seat-- )
		if( Seats[Seat].SeatPawn != none && Seats[Seat].SeatPawn.Driver == ExitingDriver )
			break;
	First = 0;
	if( Seat >= 0 && Seat < ArrayCount(SeatExit) )
		First = SeatExit[Seat];
	if( First <= 0 || First >= ExitPositions.Length )
		return super.PlaceExitingDriver(ExitingDriver);

	Swap = ExitPositions[0];
	ExitPositions[0] = ExitPositions[First];
	ExitPositions[First] = Swap;
	bPlaced = super.PlaceExitingDriver(ExitingDriver);
	ExitPositions[First] = ExitPositions[0];
	ExitPositions[0] = Swap;
	return bPlaced;
}

/** No crew models: occupants are hidden inside */
simulated function SpawnOrReplaceSeatProxy(int SeatIndex, ROPawn ROP, optional bool bInternalVisibility);

// =====================================================================================================================
// Driving
// =====================================================================================================================

simulated function SetInputs(float InForward, float InStrafe, float InUp)
{
	if( bScriptedInputs )
	{
		InForward = ScriptedForward;
		InStrafe = ScriptedStrafe;
		InUp = 0.0;
	}
	// A dead engine gives no drive; the car still steers and rolls
	if( bEngineDead )
		InForward = 0.0;
	super.SetInputs(InForward, InStrafe, InUp);
}

simulated event Tick(float DeltaTime)
{
	super.Tick(DeltaTime);

	if( AirborneGravity > 0.0 && Health > 0 && Physics == PHYS_RigidBody && !AllWheelsOnGround() )
		PullDown(AirborneGravity);
	if( WorldInfo.NetMode != NM_DedicatedServer && WorldInfo.TimeSeconds >= NextCrewUpdate )
	{
		NextCrewUpdate = WorldInfo.TimeSeconds + 0.25;
		UpdateCrewFigures();
	}

	if( WorldInfo.NetMode != NM_DedicatedServer )
	{
		UpdateDoors();
		if( EngineSound != none && EngineSound.IsPlaying() )
			EngineSound.SetRTPCValue('EngineRPMParam', FClamp(0.25 + 0.75 * VSize(Velocity) / EngineSoundTopSpeed, 0.0, 1.0));
	}
}

/** Every wheel touches the ground (a vehicle without wheels counts as on the ground) */
simulated function bool AllWheelsOnGround()
{
	local int i;

	for( i = 0; i < Wheels.Length; i++ )
		if( !Wheels[i].bWheelOnGround )
			return false;
	return true;
}

/** Adds a downward acceleration (uu/s^2) for this frame */
simulated function PullDown(float Accel)
{
	local RB_BodyInstance Body;

	Body = Mesh.GetRootBodyInstance();
	if( Body != none )
		Mesh.AddForce(vect(0,0,-1) * Body.GetBodyMass() * Accel / 50.0);
}

// =====================================================================================================================
// Crew figures: each occupied seat shows a figure in its occupant's uniform, playing a crew pose (not on servers)
// =====================================================================================================================

/** The pawn whose uniform a seat's figure wears (none: no figure) */
simulated function ROPawn CrewFigureLook(int Seat)
{
	return ROPawn(SeatOccupant(Seat));
}

/** Who sits in a seat, as any machine sees it */
simulated function Pawn SeatOccupant(int Seat)
{
	local ROWeaponPawn WP;

	if( Seat == 0 )
		return Driver;
	foreach DynamicActors(class'ROWeaponPawn', WP)
		if( WP.MyVehicle == self && WP.MySeatIndex == Seat )
			return WP.Driver;
	return none;
}

/** This machine's player sits in the seat */
simulated function bool IsLocalSeat(int Seat)
{
	local PlayerController PC;

	PC = GetALocalPlayerController();
	if( PC == none || PC.Pawn == none )
		return false;
	if( Seat == 0 )
		return PC.Pawn == self;
	return ROWeaponPawn(PC.Pawn) != none && ROWeaponPawn(PC.Pawn).MyVehicle == self && ROWeaponPawn(PC.Pawn).MySeatIndex == Seat;
}

simulated function UpdateCrewFigures()
{
	local int i;
	local ROPawn Look;

	for( i = 0; i < ArrayCount(CrewSpots) && i < Seats.Length; i++ )
	{
		if( CrewSpots[i].Anim == '' )
			continue;
		Look = (Health > 0) ? CrewFigureLook(i) : none;
		if( Look != none && IsLocalSeat(i) && !bShowOwnCrewFigure )
			Look = none;
		if( Look == none )
		{
			if( CrewFigures[i] != none && !CrewFigures[i].bIsMeshHidden )
				CrewFigures[i].HideMesh(true);
			CrewFigureOf[i] = none;
			continue;
		}
		if( CrewFigures[i] == none )
			CrewFigures[i] = SpawnCrewFigure(i);
		if( CrewFigures[i] == none )
			continue;
		if( CrewFigureOf[i] != Look )
		{
			CrewFigureOf[i] = Look;
			CrewFigures[i].ReplaceProxyMeshWithPawn(Look);
			CrewFigures[i].Mesh.AnimSets[0] = CrewFigureAnimSet;
			CrewFigures[i].SetVisibilityToExterior();
			// after that, which puts the figure in the world layer
			SetFigureDepth(CrewFigures[i], Mesh.DepthPriorityGroup);
			CrewFigures[i].HideMesh(false);
			CrewFigures[i].PlayFullBodyAnimation(CrewSpots[i].Anim, 0.0, true);
		}
		else if( CrewFigures[i].bIsMeshHidden )
			CrewFigures[i].HideMesh(false);
	}
}

// While a player on this machine sits in the vehicle the game draws it in the foreground layer, over the world. The crew
// figures go with it, or the vehicle is drawn over them wherever they are.
simulated function SetVehicleDepthToForeground()
{
	super.SetVehicleDepthToForeground();
	SetCrewDepth(SDPG_Foreground);
}

simulated function SetVehicleDepthToWorld()
{
	super.SetVehicleDepthToWorld();
	SetCrewDepth(SDPG_World);
}

simulated function SetCrewDepth(ESceneDepthPriorityGroup DPG)
{
	local int i;

	for( i = 0; i < ArrayCount(CrewFigures); i++ )
		SetFigureDepth(CrewFigures[i], DPG);
}

simulated function SetFigureDepth(VehicleCrewProxy F, ESceneDepthPriorityGroup DPG)
{
	local PrimitiveComponent C;

	if( F == none )
		return;
	foreach F.AllOwnedComponents(class'PrimitiveComponent', C)
		C.SetDepthPriorityGroup(DPG);
}

simulated function VehicleCrewProxy SpawnCrewFigure(int Seat)
{
	local VehicleCrewProxy F;
	local rotator R;

	F = Spawn(class'VehicleCrewProxy', self);
	if( F == none )
		return none;
	F.MyVehicle = self;
	F.SeatProxyIndex = Min(Seat, SeatProxies.Length - 1);
	F.Mesh.SetShadowParent(Mesh);
	F.SetLightEnvironment(LightEnvironment);
	F.SetCollision(false, false);
	F.bCollideWorld = false;
	F.SetBase(none);
	F.SetHardAttach(true);
	F.SetLocation(Location);
	F.SetPhysics(PHYS_None);
	F.SetBase(self,, Mesh, CrewSpots[Seat].Bone);
	F.SetRelativeLocation(CrewSpots[Seat].Offset + vect(0,0,1) * CrewFigureLift);
	R.Yaw = CrewSpots[Seat].Yaw + CrewFigureTurn;
	F.SetRelativeRotation(R);
	return F;
}

/** Plays a one-off animation on a seat's figure at a rate, then goes back to its pose */
simulated function PlayCrewFigureAction(int Seat, name Anim, float Rate)
{
	local VehicleCrewProxy F;
	local float Length;

	if( Seat < 0 || Seat >= ArrayCount(CrewFigures) )
		return;
	F = CrewFigures[Seat];
	if( F == none || F.bIsMeshHidden || F.FullBodySequencePlayerNode == none || F.FullBodyBlendNode == none )
		return;
	F.FullBodyBlendNode.SetBlendTarget(1.0, 0.15);
	F.FullBodySequencePlayerNode.SetAnim(Anim);
	F.FullBodySequencePlayerNode.PlayAnim(false, Rate, 0.0);
	Length = F.FullBodySequencePlayerNode.AnimSeq != none ? F.FullBodySequencePlayerNode.AnimSeq.SequenceLength : 1.0;
	CrewActionSeat = Seat;
	// back to the pose a moment before the action ends (its end would blend the figure out of the full-body animation)
	SetTimer(FMax(0.1, Length / FMax(Rate, 0.01) - 0.15), false, 'EndCrewFigureAction');
}

simulated function EndCrewFigureAction()
{
	if( CrewActionSeat >= 0 && CrewFigures[CrewActionSeat] != none && !CrewFigures[CrewActionSeat].bIsMeshHidden )
		CrewFigures[CrewActionSeat].PlayFullBodyAnimation(CrewSpots[CrewActionSeat].Anim, 0.15, true);
}

simulated event Destroyed()
{
	local int i;

	for( i = 0; i < ArrayCount(CrewFigures); i++ )
		if( CrewFigures[i] != none )
			CrewFigures[i].Destroy();
	super.Destroyed();
}

// =====================================================================================================================
// Doors: open briefly when someone gets in or out of the seat they serve
// =====================================================================================================================

simulated function UpdateDoors()
{
	local int i, Seat;
	local byte Occupied;
	local float Age, Open;

	for( Seat = 0; Seat < Seats.Length && Seat < ArrayCount(SeatWasOccupied); Seat++ )
	{
		Occupied = (GetSeatPRI(Seat) != none || (Seat == 0 && Driver != none)) ? 1 : 0;
		if( Occupied != SeatWasOccupied[Seat] )
		{
			SeatWasOccupied[Seat] = Occupied;
			for( i = 0; i < Doors.Length; i++ )
				if( Doors[i].SeatIndex == Seat && WorldInfo.TimeSeconds - DoorOpenedAt[i] > DoorSwingTime * 2 + DoorHoldTime )
					DoorOpenedAt[i] = WorldInfo.TimeSeconds;
		}
	}

	for( i = 0; i < DoorControls.Length; i++ )
	{
		if( DoorControls[i] == none )
			continue;
		Age = WorldInfo.TimeSeconds - DoorOpenedAt[i];
		if( Age < DoorSwingTime )
			Open = Age / DoorSwingTime;
		else if( Age < DoorSwingTime + DoorHoldTime )
			Open = 1.0;
		else if( Age < DoorSwingTime * 2 + DoorHoldTime )
			Open = 1.0 - (Age - DoorSwingTime - DoorHoldTime) / DoorSwingTime;
		else
			Open = 0.0;
		DoorControls[i].BoneRotation = Doors[i].OpenRotation * Open;
		DoorControls[i].SetSkelControlStrength(Open > 0.0 ? 1.0 : 0.0, 0.0);
	}
}

/** Opens door i now (tests and scripts) */
simulated function OpenDoor(int i)
{
	if( i >= 0 && i < DoorOpenedAt.Length )
		DoorOpenedAt[i] = WorldInfo.TimeSeconds;
}

// =====================================================================================================================
// View: the driver looks round freely from the seat camera (the other seats do this through ROWeaponPawn)
// =====================================================================================================================

simulated function ProcessViewRotation(float DeltaTime, out rotator out_ViewRotation, out rotator out_DeltaRot)
{
	if( PlayerController(Controller) != none && PlayerController(Controller).IsLookInputIgnored() )
		return;

	out_ViewRotation = Normalize(out_ViewRotation + out_DeltaRot);
	out_DeltaRot = rot(0,0,0);
	out_ViewRotation.Yaw = Clamp(out_ViewRotation.Yaw, -MaxLookYaw, MaxLookYaw);
	out_ViewRotation.Pitch = Clamp(out_ViewRotation.Pitch, -MaxLookPitchDown, MaxLookPitchUp);
	out_ViewRotation.Roll = 0;
}

// =====================================================================================================================
// Damage
// =====================================================================================================================

/** How much of a damage type's damage a soft-skinned vehicle takes: what a helicopter takes */
simulated function float SoftSkinScale(class<DamageType> DamageType)
{
	if( class<RODamageType>(DamageType) != none )
		return class<RODamageType>(DamageType).default.AirVehicleDamageScaling;
	return SoftSkinScaleDefault;
}

simulated event TakeDamage(int Damage, Controller EventInstigator, vector HitLocation, vector Momentum, class<DamageType> DamageType, optional TraceHitInfo HitInfo, optional Actor DamageCauser)
{
	local int Extra, i;
	local float Scale, Normal;

	if( Role == ROLE_Authority && Health > 0 && DamageType != none )
	{
		// The normal vehicle path applies the damage type's ground vehicle scale (none for bullets); add the rest
		Normal = DamageType.static.VehicleDamageScalingFor(self);
		Scale = SoftSkinScale(DamageType);
		if( Scale > Normal )
			Extra = Round(Damage * (Scale - Normal));

		if( HitInfo.BoneName == EngineHitName && EngineHitName != '' && !bEngineDead )
		{
			EngineDamage += Round(Damage * FMax(Scale, Normal));
			if( EngineDamage >= EngineHealth )
				KillEngine();
		}

		for( i = 0; i < ArrayCount(CabinHitNames); i++ )
			if( HitInfo.BoneName == CabinHitNames[i] && CabinHitNames[i] != '' )
				HitOccupantNear(HitLocation, Round(Damage * CabinHitOccupantScale[i]), EventInstigator, Momentum, DamageType, DamageCauser);
	}

	super.TakeDamage(Damage, EventInstigator, HitLocation, Momentum, DamageType, HitInfo, DamageCauser);

	if( Extra > 0 && Role == ROLE_Authority && Health > 0 && !bDeleteMe )
	{
		Health -= Extra;
		if( Health <= 0 )
			Died(EventInstigator, DamageType, HitLocation);
	}
}

/** A round through the cabin reaches whoever sits where it went through */
function HitOccupantNear(vector HitLocation, int Damage, Controller EventInstigator, vector Momentum, class<DamageType> DamageType, Actor DamageCauser)
{
	local int i;
	local vector SeatLoc, D;
	local rotator SeatRot;
	local Pawn Occupant;
	local TraceHitInfo NoHitInfo;
	local float SavedMult;

	if( Damage <= 0 )
		return;
	for( i = 0; i < Seats.Length; i++ )
	{
		Occupant = (Seats[i].SeatPawn != none) ? Seats[i].SeatPawn.Driver : none;
		if( Occupant == none || Occupant.Health <= 0 )
			continue;
		if( !Mesh.GetSocketWorldLocationAndRotation((i < ArrayCount(OccupantSockets) && OccupantSockets[i] != '') ? OccupantSockets[i] : Seats[i].CameraTag, SeatLoc, SeatRot) )
			continue;
		D = (HitLocation - SeatLoc) << Rotation;
		if( Abs(D.X) <= OccupantHitRadius && Abs(D.Y) <= OccupantHitRadius && D.Z <= 15.0 && D.Z >= -OccupantHitBelow )
		{
			// The seat scales any damage to its occupant by its DriverDamageMult (0 here, so the vehicle's own damage
			// does not reach them); a round that went through their place hits them in full
			SavedMult = Seats[i].SeatPawn.DriverDamageMult;
			Seats[i].SeatPawn.DriverDamageMult = 1.0;
			Occupant.TakeDamage(Damage, EventInstigator, HitLocation, Momentum, DamageType, NoHitInfo, DamageCauser);
			if( Seats[i].SeatPawn != none )
				Seats[i].SeatPawn.DriverDamageMult = SavedMult;
			return;
		}
	}
}

function KillEngine()
{
	bEngineDead = true;
	EngineDamage = EngineHealth;
	StopEngineSound();
}

simulated event ReplicatedEvent(name VarName)
{
	if( VarName == 'bEngineDead' )
	{
		if( bEngineDead )
			StopEngineSound();
	}
	else
		super.ReplicatedEvent(VarName);
}

simulated function StartEngineSound()
{
	if( !bEngineDead )
		super.StartEngineSound();
}

defaultproperties
{
	Team=1
	bTeamLocked=false
	bOpenVehicle=true
	bInfantryCanUse=true
	CrewActionSeat=-1
	CrewFigureLift=45.0
	CrewFigureTurn=16384
	CrewFigureAnimSet=AnimSet'CHR_Playeranim_Master.Anim.CHR_Panzer4G_Anim_Master'
	Health=400

	DoorSwingTime=0.35
	DoorHoldTime=0.8

	MaxLookYaw=24000
	MaxLookPitchUp=9000
	MaxLookPitchDown=9000

	SoftSkinScaleDefault=1.0
	BodyFriction=0.2
	EngineHealth=150
	OccupantHitRadius=28.0
	OccupantHitBelow=45.0
	EngineSoundTopSpeed=1400.0
}
