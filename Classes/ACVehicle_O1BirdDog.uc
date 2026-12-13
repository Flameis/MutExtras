//=============================================================================
// ACVehicle_O1BirdDog
//=============================================================================
// The Cessna O-1 Bird Dog (the commander's recon plane) as a vehicle anyone can fly.
//
// It is built on the helicopter class so that it gets the game's flying controls, their network code, the flight HUD,
// crash damage and bailing out. Everything that makes a helicopter fly is replaced with a fixed-wing flight model:
// a throttle (the collective keys step it up and down and it stays where it is set), a propeller that gives less thrust
// as speed rises, brakes and a steerable tail wheel on the ground, and in the air the surface model (AeroFlightModel):
// each wing panel, tailplane half, the fin and the fuselage's side get lift, drag and a pitching moment from their own
// airflow (ACVehicle_AeroSurfaceModel, adapted from tuokri's AircraftMod), and the stick and rudder move the elevator, ailerons
// and rudder. The older model, which steers the body towards turn rates the controls ask for, is kept
// (bClassicFlightModel, ClassicFlightModel).
//
// Controls (the game's helicopter keys): W/S pitch, A/D roll, Q/E rudder, Space/Left Ctrl throttle up and down,
// mouse pitches and rolls, hold Left Alt to look around. The pilot sees the plane from behind (the model has no
// cockpit).
//
// The model is the recon plane's own (VH_VN_US_Recon): real size, a physics body, a propeller bone with a spin
// animation, a damaged version and the recon engine sound. In the game its nose points along the actor's +X (the model
// file has it the other way round; NoseSign covers both). Everything below works on the plane's own axes (GetPlaneAxes).
//=============================================================================
class ACVehicle_O1BirdDog extends ROVehicleHelicopter
	placeable;

// ---- Model
/** +1 if the nose points along the actor's +X (this model in the game), -1 if along -X */
var float			NoseSign;
/**
 * Wheel centres in the actor's frame (main wheels, then the tail wheel). Written over the wheels' own positions. The
 * main wheels reach 8 units lower than the drawn ones: the physics body has boxes round the landing gear, and the
 * wheels must touch the ground before those do.
 */
var vector			WheelCentres[3];
/** The propeller's spin animation */
var AnimNodeSequence	PropAnim;
/** Propeller animation speed at full RPM */
var float			PropAnimRateAtMax;

// ---- Throttle (0 to 1). Set by the pilot's own game and sent to the server, which passes it on to everyone else.
var float			PlaneThrottle;
var float			LastSentThrottle;
var float			LastThrottleSendTime;
/** How much the throttle changes per second while a throttle key is held */
var() float			ThrottleRate;

// ---- Engine
/** Propeller RPM at idle, as a fraction of MaxRPM */
var() float			IdleRPMPct;
/** How fast the RPM follows the throttle (RPM per second) */
var() float			RPMChangeRate;

// ---- Flight model. Speeds in units per second (50 units = 1 m), accelerations in units per second squared, angles in degrees.
/** Speed at which the wing, at its stall angle, holds the plane up */
var() float			StallSpeed;
/** Wing angle (to the airflow) with no lift, the stall angle, and the stall angle when pushing negative */
var() float			ZeroLiftAngle, StallAngle, NegStallAngle;
/** The wing angle the plane settles at when the pilot lets go */
var() float			TrimAngle;
/** Largest load the wings carry, in g */
var() float			MaxLoadG;
/** Propeller thrust at full RPM standing still, and the speed at which it has fallen to nothing */
var() float			StaticThrust, PropSpeed;
/** Drag: from the airframe (grows with speed squared) and from lift (grows with lift squared) */
var() float			ParasiteDrag, InducedDrag;
/** How fast sideways sliding is cancelled in the air (per second, at stall speed) */
var() float			SideGrip;
/** Braking (with the throttle closed on the ground) and rolling drag */
var() float			BrakeDecel, RollingDrag;
/** Largest turn rates the controls ask for (radians per second) */
var() float			RollRate, PitchRate, YawRate, TaxiYawRate;
/** How quickly the plane reaches the asked-for turn rates (per second, at full control authority) */
var() float			ControlResponse;
/** The nose follows the flight path (pitch and yaw), and the wings slowly level when the pilot leaves roll alone */
var() float			PitchStability, YawStability, RollLevelling;
/** Full stick forward or back moves the wing angle this many degrees from TrimAngle (back: just past the stall) */
var() float			StickAoARange;
/** Hands-off level hold: wing angle degrees added per unit/s of sink (taken off per unit/s of climb) */
var() float			LevelSinkGain;
/** Nose-down pitch rate when stalled (radians per second) */
var() float			StallNoseDrop;

/** Mass of the physics body, read when it is created */
var float			PlaneMass;

// ---- Surface flight model (the default): the forces and turning moments of each wing panel, tailplane half, fin and
// the fuselage's side, from their own airflow (ACVehicle_AeroSurfaceModel). Units are metric here: metres, m/s, newtons, kg.
/** true: the older flight model (set turn rates, see ClassicFlightModel); false: the surface model */
var() bool			bClassicFlightModel;

enum EAeroControl
{
	AC_None,
	AC_Elevator,
	AC_Aileron,
	AC_Rudder
};

struct AeroSurface
{
	/** Quarter-chord point in the plane's frame, in units (X forward, Y right, Z up) */
	var vector Pos;
	/** A fin: its lift is sideways (along the right wing) */
	var bool bVertical;
	/** Area (square metres), chord (metres), aspect ratio */
	var float Area, Chord, AspectRatio;
	/** Angle of the chord to the fuselage (degrees, leading edge up), and the tip-up tilt of a wing panel */
	var float Incidence, Dihedral;
	/** Zero-lift and stall angles (degrees), the control surface's share of the chord, skin friction */
	var float ZeroLiftAoA, StallHigh, StallLow, FlapFraction, SkinFriction;
	/** The pilot's control that moves this surface's flap, and its direction */
	var EAeroControl Control;
	var float ControlSign;
};
var() AeroSurface	Surfaces[8];
/** Air density (kg per cubic metre). Above real air so the plane flies at StallSpeed and the game's slower speeds. */
var() float			AirDensity;
/** Lift slope of a section (per radian) */
var() float			AeroLiftSlope;
/** Mass (kg) and moments of inertia about the forward, right and up axes (kg m^2) the surface model flies with */
var() float			AeroMass;
var() vector		AeroInertia;
/** Drag area of the fuselage, gear and struts (square metres) */
var() float			BodyDragArea;
/** Largest flap deflections (degrees) */
var() float			MaxElevator, MaxAileron, MaxRudder;
/** Hands-off height hold: elevator (radians) per unit/s of climb, how fast the trim follows it, and the trim's limit (degrees) */
var() float			ElevatorHold, ElevatorTrimRate, MaxElevatorTrim;
/** Hands-off wing levelling: aileron (as a share of full) per radian of bank */
var() float			AileronLevelling;
/** Longest step of the rotation sums (seconds); a tick is split into steps no longer than this */
var() float			MaxAeroStep;
/** Elevator trim (radians) the hands-off height hold has set */
var float			ElevatorTrim;
/** Flap angles of the surfaces last tick (radians), for the tests */
var float			LastFlap[8];

// ---- Values of the last flight model tick, for the HUD and the tests
var float			LastAirspeed, LastAoA, LastLiftG, LastThrustAccel;
var bool			bLastStalled, bStalledOnce;
/** Forward acceleration the flight model asked for, and what the plane really did (smoothed), last tick */
var float			LastCmdAccelF, LastMeasAccelF, LastVF;

// ---- Ground: the body slides without friction while the plane is whole (SetSlidingBody)
var PhysicalMaterial	SlidingMaterial;
var bool			bSlidingBody;
/** How fast sideways sliding is stopped on the ground (per second) */
var() float			GroundSideGrip;

// ---- Tests: stick and rudder set by script in place of the pilot's
var bool			bScriptedControls;
var float			ScriptedPitch, ScriptedRoll, ScriptedYaw;

// ---- Chase camera
var() float			ChaseDistance, ChaseHeight, ChaseLag;
var Quat			ChaseQuat;
var bool			bChaseInit;

replication
{
	if( bNetDirty && Role == ROLE_Authority && !IsSeatControllerReplicationViewer(0) )
		PlaneThrottle;
}

// =====================================================================================================================
// Set up
// =====================================================================================================================

simulated function PostBeginPlay()
{
	super.PostBeginPlay();

	PlaneMass = Mesh.GetRootBodyInstance() != none ? Mesh.GetRootBodyInstance().GetBodyMass() : 0.0;
	SetSlidingBody(true);
	SetWheelCentres();
	// The wheels are set up by the engine when the physics body is made; put them where this model's wheels are
	SetTimer(0.05, false, 'SetWheelCentres');

	if( WorldInfo.NetMode != NM_DedicatedServer )
	{
		// No helicopter downwash
		if( RotorWashWind != none )
			DetachComponent(RotorWashWind);
		if( RotorWashWindFluid != none )
		{
			RotorWashWindFluid.Destroy();
			RotorWashWindFluid = none;
		}

		PropAnim = AnimNodeSequence(Mesh.Animations);
		if( PropAnim != none )
			PropAnim.PlayAnim(true, 0.0);
	}

	if( EntryPoints.Length > 0 && EntryPoints[0].EntryActor != none )
		EntryPoints[0].EntryActor.MySeatType = VST_Pilot;

	// A vehicle left asleep stays where it was put, even in the air, until something touches it
	if( Role == ROLE_Authority )
		Mesh.WakeRigidBody();
}

function bool Died(Controller Killer, class<DamageType> DamageType, vector HitLocation)
{
	`log("[MutExtras] Bird Dog destroyed by "$DamageType$" (killer "$Killer$"), speed "$int(VSize(Velocity))$", height "$Altitude);
	return super.Died(Killer, DamageType, HitLocation);
}

simulated function TakeImpactDamage(float ImpactForceMag)
{
	// Settling just after being placed (pushed out of a wall or the ground) is not a crash
	if( WorldInfo.TimeSeconds - CreationTime < 2.0 )
		return;

	if( Role == ROLE_Authority && PlaneMass > 0 )
		`log("[MutExtras] Bird Dog impact: "$int(ImpactForceMag / PlaneMass)$" (accel), speed "$int(VSize(Velocity))$", health "$Health, , 'MutExtrasPlane');
	super.TakeImpactDamage(ImpactForceMag);
}

/**
 * The recon plane's physics body has boxes round its landing gear and at the tail. They touch the ground with the wheels
 * and would hold the plane still, so while it is in one piece the body slides without friction: the wheels carry and
 * steer it on the ground (with GroundSideGrip against sliding sideways). A wreck gets its friction back.
 */
simulated function SetSlidingBody(bool bSliding)
{
	local PhysicalMaterial Template;

	if( bSliding )
	{
		if( SlidingMaterial == none )
		{
			if( Mesh.PhysicsAsset != none && Mesh.PhysicsAsset.BodySetup.Length > 0 && Mesh.PhysicsAsset.BodySetup[0] != none )
				Template = Mesh.PhysicsAsset.BodySetup[0].PhysMaterial;
			if( Template == none )
				Template = DefaultPhysicalMaterial;
			if( Template != none )
				SlidingMaterial = new(self) class'PhysicalMaterial'(Template);
			else
				SlidingMaterial = new(self) class'PhysicalMaterial';
			SlidingMaterial.Friction = 0.0;
		}
		Mesh.SetPhysMaterialOverride(SlidingMaterial);
	}
	else
		Mesh.SetPhysMaterialOverride(none);
	bSlidingBody = bSliding;
}

/** Puts the wheels where the model's landing gear is */
simulated function SetWheelCentres()
{
	local int i;

	for( i = 0; i < Wheels.Length && i < ArrayCount(WheelCentres); i++ )
	{
		if( Wheels[i] != none )
			Wheels[i].WheelPosition = WheelCentres[i];
	}
}

/** The plane's own axes: forward (out of the nose), right (along the right wing) and up */
simulated function GetPlaneAxes(out vector F, out vector R, out vector U)
{
	local vector X, Y, Z;

	GetAxes(Rotation, X, Y, Z);
	F = X * NoseSign;
	R = Y * NoseSign;
	U = Z;
}

/** The plane's rotation with the nose as forward */
simulated function rotator GetPlaneRotation()
{
	local vector F, R, U;

	GetPlaneAxes(F, R, U);
	return OrthoRotation(F, R, U);
}

// =====================================================================================================================
// Who can fly it: anyone on its team (there is no plane pilot role)
// =====================================================================================================================

function bool TryToDriveSeat(Pawn P, optional byte SeatIdx = 255)
{
	if( !CanEnterVehicle(P) || Vehicle(P) != none || bIsDisabled )
		return false;

	if( bTeamLocked && WorldInfo.Game.bTeamGame && !WorldInfo.GRI.OnSameTeam(self, P) )
	{
		VehicleLocked(P);
		return false;
	}

	if( Driver == none && SeatAvailable(0) && DriverEnter(P) )
	{
		SetTexturesToBeResident(true);
		return true;
	}
	return false;
}

function bool DriverEnter(Pawn P)
{
	local ROPlayerReplicationInfo ROPRI;
	local ROTeamInfo ROTI;

	// Skip the helicopter's pilot-role check
	if( !Super(ROVehicle).DriverEnter(P) )
		return false;

	if( !bEngineOn )
		StartUpEngine();
	if( IsTimerActive('ShutDownEngine') )
		ClearTimer('ShutDownEngine');
	// Taking over a plane that is flying: it is at cruise power
	if( !bVehicleOnGround && !bWasChassisTouchingGroundLastTick && VSize(Velocity) > StallSpeed )
	{
		PlaneThrottle = 0.7;
		CurrentRPM = MaxRPM * (IdleRPMPct + (1.0 - IdleRPMPct) * PlaneThrottle);
	}

	ROPRI = ROPlayerReplicationInfo(P.PlayerReplicationInfo);
	if( ROPRI != none && HelicopterArrayIndex != 255 )
	{
		ROPRI.TeamHelicopterArrayIndex = HelicopterArrayIndex;
		ROPRI.TeamHelicopterSeatIndex = 0;
		ROTI = ROTeamInfo(ROGameReplicationInfo(WorldInfo.GRI).Teams[Team]);
		if( ROTI != none )
			ROTI.TeamHelicopterPilotNames[HelicopterArrayIndex] = ROPRI.PlayerName;
	}
	return true;
}

function DriverLeft()
{
	local ROPlayerReplicationInfo ROPRI;
	local ROTeamInfo ROTI;

	if( Driver != none && Driver.Controller != none )
	{
		ROPRI = ROPlayerReplicationInfo(Driver.Controller.PlayerReplicationInfo);
		if( ROPRI != none )
		{
			ROPRI.TeamHelicopterArrayIndex = 255;
			ROPRI.TeamHelicopterSeatIndex = 255;
		}
		ROTI = ROTeamInfo(ROGameReplicationInfo(WorldInfo.GRI).Teams[Team]);
		if( ROTI != none && HelicopterArrayIndex != 255 )
			ROTI.TeamHelicopterPilotNames[HelicopterArrayIndex] = "";
	}

	bCurrentlyZoomed = false;
	Super(ROVehicle).DriverLeft();
}

simulated function DrivingStatusChanged()
{
	super.DrivingStatusChanged();
	bChaseInit = false; // the chase camera starts behind the plane on every entry
}

/** No crew models: the pilot is part of the plane's model */
simulated function SpawnOrReplaceSeatProxy(int SeatIndex, ROPawn ROP, optional bool bInternalVisibility);

// =====================================================================================================================
// Throttle and engine
// =====================================================================================================================

simulated event Tick(float DeltaTime)
{
	UpdateThrottleInput(DeltaTime);
	if( bSlidingBody && Health <= 0 )
		SetSlidingBody(false);
	super.Tick(DeltaTime);
}

/** On the pilot's own game: the collective keys step the throttle up and down */
simulated function UpdateThrottleInput(float DeltaTime)
{
	local PlayerController PC;
	local float In;

	PC = PlayerController(Controller);
	if( PC == none || !PC.IsLocalPlayerController() || PC.PlayerInput == none )
		return;

	In = PC.PlayerInput.aHeloCollective;
	if( In > 0 )
		PlaneThrottle = FMin(1.0, PlaneThrottle + ThrottleRate * DeltaTime);
	else if( In < 0 )
		PlaneThrottle = FMax(0.0, PlaneThrottle - ThrottleRate * DeltaTime);

	if( Role < ROLE_Authority && PlaneThrottle != LastSentThrottle && WorldInfo.TimeSeconds - LastThrottleSendTime > 0.1 )
	{
		ServerSetThrottle(PlaneThrottle);
		LastSentThrottle = PlaneThrottle;
		LastThrottleSendTime = WorldInfo.TimeSeconds;
	}
}

reliable server function ServerSetThrottle(float NewThrottle)
{
	PlaneThrottle = FClamp(NewThrottle, 0.0, 1.0);
}

/** Sets the throttle on the server (tests, bots) */
function SetThrottle(float NewThrottle)
{
	PlaneThrottle = FClamp(NewThrottle, 0.0, 1.0);
}

function StartUpEngine()
{
	if( !bEngineDestroyed )
	{
		bEngineOn = true;
		SetNewTargetRPM(MaxRPM * IdleRPMPct);
	}
}

function ShutDownEngine()
{
	bEngineOn = false;
	PlaneThrottle = 0;
	SetNewTargetRPM(0);
}

/** The RPM follows the throttle; a stopped engine windmills with airspeed */
simulated function CalculateRPM(float DeltaTime)
{
	local float TargetRPM;

	if( bEngineOn && !bEngineDestroyed )
	{
		TargetRPM = MaxRPM * (IdleRPMPct + (1.0 - IdleRPMPct) * PlaneThrottle);
		if( bEngineDamaged )
			TargetRPM *= 0.75;
	}
	else
		TargetRPM = FMin(MaxRPM * 0.3, MaxRPM * 0.3 * LastAirspeed / StallSpeed);

	if( Role == ROLE_Authority )
		DesiredRPM = TargetRPM;

	if( CurrentRPM < TargetRPM )
		CurrentRPM = FMin(TargetRPM, CurrentRPM + RPMChangeRate * DeltaTime);
	else if( CurrentRPM > TargetRPM )
		CurrentRPM = FMax(TargetRPM, CurrentRPM - RPMChangeRate * DeltaTime);
}

simulated function CalculateEngineRPM(float DeltaTime)
{
	EngineN1RPM = CurrentRPM;
	EngineN2RPM = CurrentRPM;
}

simulated function StopEngineSound()
{
	if( EngineSound != none && EngineSound.IsPlaying() )
		EngineSound.PlayEvent(AkEvent'WW_CMD_Recon.Stop_CMD_Recon_Engine_Loop');
	super.StopEngineSound();
}

/** Auto-hover has no meaning for a plane */
simulated function SetAutoHover()
{
	bAutoHover = false;
}

function HandleHoverInputs();

// =====================================================================================================================
// Flight model
// =====================================================================================================================

/**
 * The pilot's stick and rudder. Pitch > 0 is nose down (keys: sets the wing angle; mouse: a pitch rate), Roll < 0 is
 * right wing down, Yaw > 0 is nose right.
 */
simulated function GetPilotInputs(out float Pitch, out float MousePitch, out float Roll, out float Yaw)
{
	MousePitch = 0;
	if( bScriptedControls )
	{
		Pitch = ScriptedPitch;
		Roll = ScriptedRoll;
		Yaw = ScriptedYaw;
		return;
	}

	if( !bDriving )
	{
		Pitch = 0;
		Roll = 0;
		Yaw = 0;
		return;
	}

	// Inverted from the helicopter's: W and mouse up pull the nose up, S and mouse down push it down
	Pitch = -KeyForward;
	if( KeyForward == 0 )
		MousePitch = -FClamp(MouseLookUp / MousePitchDamping, -1.0, 1.0);

	if( KeyStrafe != 0 )
		Roll = -KeyStrafe;
	else
		Roll = -MouseTurn / MouseRollDamping;

	Yaw = KeyTurn;

	Pitch = FClamp(Pitch, -1.0, 1.0);
	Roll = FClamp(Roll, -1.0, 1.0);
	Yaw = FClamp(Yaw, -1.0, 1.0);
}

/** Lift as a fraction of the wing's most, for a wing angle in degrees (negative below ZeroLiftAngle) */
simulated function float LiftFraction(float AoA)
{
	local float Span, CL;

	Span = StallAngle - ZeroLiftAngle;
	if( AoA > StallAngle )
	{
		// Stalled: lift falls away, then fades towards none with the wing side-on to the air
		CL = 1.0 - 0.45 * FClamp((AoA - StallAngle) / 10.0, 0.0, 1.0);
		CL *= FClamp(Cos(AoA * DegToRad) * 1.3, 0.0, 1.0);
	}
	else if( AoA < NegStallAngle )
	{
		CL = (NegStallAngle - ZeroLiftAngle) / Span;
		CL *= 1.0 - 0.45 * FClamp((NegStallAngle - AoA) / 10.0, 0.0, 1.0);
		CL *= FClamp(Cos(AoA * DegToRad) * 1.3, 0.0, 1.0);
	}
	else
		CL = (AoA - ZeroLiftAngle) / Span;

	return CL;
}

simulated function CalculateLiftAndTorque(float DeltaTime)
{
	if( bClassicFlightModel )
		ClassicFlightModel(DeltaTime);
	else
		AeroFlightModel(DeltaTime);
}

/** Propeller thrust (units/s^2 along the nose) for the engine speed and the forward speed */
simulated function float PropThrust(float VF)
{
	// thrust grows with the cube of the engine speed, so the throttle gives a wide spread of speeds
	return StaticThrust * (CurrentRPM / MaxRPM) * Square(CurrentRPM / MaxRPM) * FClamp(1.0 - VF / PropSpeed, 0.0, 1.0);
}

/** On the ground: grip against sliding sideways, brakes with the throttle closed, otherwise a little rolling drag */
simulated function vector GroundAccel(vector F, vector R, float VF, float VR, float DeltaTime)
{
	local vector A;

	A = -R * VR * GroundSideGrip;
	if( PlaneThrottle < 0.02 && Abs(VF) > 1.0 )
		A -= F * (VF > 0 ? 1.0 : -1.0) * FMin(BrakeDecel, Abs(VF) / DeltaTime);
	else if( Abs(VF) > 1.0 )
		A -= F * (VF > 0 ? 1.0 : -1.0) * FMin(RollingDrag, Abs(VF) / DeltaTime);
	return A;
}

/** Pushes the plane with an acceleration (units/s^2) */
simulated function ApplyAccel(vector Accel, bool bOnGround, float ThrustAccel)
{
	// A resting body sleeps, and a sleeping body ignores forces
	if( ThrustAccel > 20.0 && !Mesh.RigidBodyIsAwake() )
		Mesh.WakeRigidBody();
	// On the ground the helicopter's native physics drops the vehicle force (a landed helicopter must not drift), so
	// there the force goes straight to the physics body
	if( bOnGround )
		Mesh.AddForce(Accel * PlaneMass / 50.0);
	else
		AddForce(Accel * PlaneMass / 50.0);
}

/** A surface's chord and lift axes (world), with its incidence and dihedral */
simulated function GetSurfaceAxes(int i, vector F, vector R, vector U, out vector C, out vector N)
{
	local vector N0;
	local float Inc;

	N0 = Surfaces[i].bVertical ? R : U;
	Inc = Surfaces[i].Incidence * DegToRad;
	C = F * Cos(Inc) + N0 * Sin(Inc);
	N = N0 * Cos(Inc) - F * Sin(Inc);
	if( !Surfaces[i].bVertical && Surfaces[i].Dihedral != 0.0 )
	{
		// tip up: the lift leans in towards the fuselage
		N -= R * (Surfaces[i].Pos.Y > 0 ? 1.0 : -1.0) * Tan(Surfaces[i].Dihedral * DegToRad);
		N = Normal(N - C * (N dot C));
	}
}

/**
 * The air's force (newtons) and turning moment (newton metres about the centre of mass) on the whole plane, for the
 * plane's velocity (units/s) and turn rate (radians/s). Flap holds each surface's flap angle (radians).
 */
simulated function AeroForces(vector F, vector R, vector U, vector COM, vector Vel, vector AngVel, out vector Force, out vector Torque, out byte bWingStalled)
{
	local int i;
	local vector C, N, Pos, Arm, SV, LiftDir, DragDir, Coef, SF;
	local float UC, UN, Spd2, Spd, AoA, Q;
	local byte bStall;

	Force = vect(0,0,0);
	Torque = vect(0,0,0);
	bWingStalled = 0;
	for( i = 0; i < ArrayCount(Surfaces); i++ )
	{
		if( Surfaces[i].Area <= 0.0 )
			continue;
		GetSurfaceAxes(i, F, R, U, C, N);
		Pos = Location + F * Surfaces[i].Pos.X + R * Surfaces[i].Pos.Y + U * Surfaces[i].Pos.Z;
		Arm = Pos - COM;
		// The surface's own motion through the air (m/s): the plane's, plus its turning about the centre of mass
		SV = (Vel + (AngVel cross Arm)) * 0.02;
		UC = SV dot C;
		UN = SV dot N;
		Spd2 = UC * UC + UN * UN;
		if( Spd2 < 0.25 )
			continue;
		Spd = Sqrt(Spd2);
		AoA = Atan2(-UN, UC);
		Coef = class'ACVehicle_AeroSurfaceModel'.static.Coefficients(AoA, AeroLiftSlope, Surfaces[i].AspectRatio, Surfaces[i].FlapFraction, LastFlap[i],
			Surfaces[i].ZeroLiftAoA, Surfaces[i].StallHigh, Surfaces[i].StallLow, Surfaces[i].SkinFriction, bStall);
		if( bStall != 0 && !Surfaces[i].bVertical && Surfaces[i].Control != AC_Elevator )
			bWingStalled = 1;

		Q = 0.5 * AirDensity * Spd2 * Surfaces[i].Area;
		LiftDir = (C * -UN + N * UC) / Spd;
		DragDir = -(C * UC + N * UN) / Spd;
		SF = (LiftDir * Coef.X + DragDir * Coef.Y) * Q;
		Force += SF;
		// the force's lever arm, and the surface's own pitching moment (about its span: nose-up is C x N)
		Torque += (Arm * 0.02) cross SF;
		Torque += (C cross N) * (Coef.Z * Q * Surfaces[i].Chord);
	}
}

/** Sets each surface's flap from the pilot's stick and rudder, with the hands-off height hold and wing levelling */
simulated function SetFlaps(float DeltaTime, float Pitch, float MousePitch, float Roll, float Yaw, vector R, bool bOnGround, bool bStalled, float AirSpd)
{
	local int i;
	local float Elev, Ail, Rud, Bank, SpeedOK, Step, HoldUp;
	local bool bAssist;

	bAssist = !bOnGround && !bStalled && AirSpd > 0.8 * StallSpeed;
	Elev = FClamp(Pitch + MousePitch, -1.0, 1.0);
	if( bAssist && Abs(Elev) < 0.05 )
	{
		// Hands off: hold the height, so the throttle sets the speed. (Negative flap is nose up.) Near the stall it
		// stops raising the nose and lets the trim go, so with too little power it glides instead of stalling.
		SpeedOK = FClamp((AirSpd - 1.05 * StallSpeed) / (0.25 * StallSpeed), 0.0, 1.0);
		Step = ElevatorTrimRate * Velocity.Z * DeltaTime;
		if( Step < 0.0 )
			Step *= SpeedOK;
		ElevatorTrim = FClamp(ElevatorTrim + Step, -MaxElevatorTrim * DegToRad, MaxElevatorTrim * DegToRad);
		if( SpeedOK < 1.0 && ElevatorTrim < 0.0 )
			ElevatorTrim *= 1.0 - (1.0 - SpeedOK) * FMin(DeltaTime, 1.0);
		HoldUp = ElevatorHold * Velocity.Z;
		if( HoldUp < 0.0 )
			HoldUp *= SpeedOK;
		Elev = ElevatorTrim + HoldUp;
	}
	else
	{
		if( bOnGround )
			ElevatorTrim = 0.0;
		Elev = ElevatorTrim + Elev * MaxElevator * DegToRad;
	}

	Ail = Roll;
	if( bAssist && Abs(Roll) < 0.05 )
	{
		// Wings slowly level when the pilot leaves roll alone (bank: right wing down is positive)
		Bank = Asin(FClamp(-R.Z, -1.0, 1.0));
		Ail = FClamp(AileronLevelling * Bank, -0.3, 0.3);
	}
	Ail *= MaxAileron * DegToRad;
	Rud = Yaw * MaxRudder * DegToRad;

	for( i = 0; i < ArrayCount(Surfaces); i++ )
	{
		switch( Surfaces[i].Control )
		{
			case AC_Elevator:	LastFlap[i] = Surfaces[i].ControlSign * Elev; break;
			case AC_Aileron:	LastFlap[i] = Surfaces[i].ControlSign * Ail; break;
			case AC_Rudder:		LastFlap[i] = Surfaces[i].ControlSign * Rud; break;
			default:			LastFlap[i] = 0.0;
		}
		LastFlap[i] = FClamp(LastFlap[i], -0.87, 0.87);
	}
}

/**
 * The surface flight model. Each surface's lift, drag and pitching moment come from its own airflow, which includes the
 * plane's turning, so stability, damping, stalls and control response all come out of the sums. The forces push the
 * physics body; the turning moments are turned into rotation here (the physics engine's inertia is not available to
 * script), in short steps so the strong roll damping of the long wing stays steady.
 */
simulated function AeroFlightModel(float DeltaTime)
{
	local vector F, R, U, COM, AngVel, Wb, Force, Torque, AeroSum, Accel, AirVel, AirDir, Ix;
	local float VF, VU, VR, AirSpd, ThrustAccel, Pitch, MousePitch, Roll, Yaw, H, Auth, Taxi, G;
	local int Steps, s;
	local bool bOnGround;
	local byte bStallNow, bStallAny;

	if( DeltaTime <= 0.0 || Mesh == none || Mesh.GetRootBodyInstance() == none || AeroMass <= 0.0 )
		return;

	GetPlaneAxes(F, R, U);
	G = -WorldInfo.WorldGravityZ;
	bOnGround = bVehicleOnGround || bWasChassisTouchingGroundLastTick;
	COM = Mesh.GetRootBodyInstance().GetCenterOfMassPosition();
	AngVel = Mesh.GetRootBodyInstance().GetUnrealWorldAngularVelocity();

	VF = Velocity dot F;
	VU = Velocity dot U;
	VR = Velocity dot R;
	AirVel = VF * F + VU * U;
	AirSpd = VSize(AirVel);
	AirDir = AirSpd > 1.0 ? AirVel / AirSpd : F;

	GetPilotInputs(Pitch, MousePitch, Roll, Yaw);
	InputPitch = Pitch;
	InputRoll = Roll;
	InputYaw = Yaw;
	SetFlaps(DeltaTime, Pitch, MousePitch, Roll, Yaw, R, bOnGround, bLastStalled, AirSpd);

	// ---- Turning: the air's moments over short steps, each with the turn rate the step before left
	Steps = Clamp(int(DeltaTime / MaxAeroStep) + 1, 1, 10);
	H = DeltaTime / Steps;
	Wb.X = AngVel dot F;
	Wb.Y = AngVel dot R;
	Wb.Z = AngVel dot U;
	Ix = AeroInertia;
	for( s = 0; s < Steps; s++ )
	{
		AeroForces(F, R, U, COM, Velocity, F * Wb.X + R * Wb.Y + U * Wb.Z, Force, Torque, bStallNow);
		Wb.X += (Torque dot F) / Ix.X * H;
		Wb.Y += (Torque dot R) / Ix.Y * H;
		Wb.Z += (Torque dot U) / Ix.Z * H;
		AeroSum += Force / Steps;
		if( bStallNow != 0 )
			bStallAny = 1;
	}

	Auth = FClamp(Square(AirSpd) / Square(0.9 * StallSpeed), 0.0, 1.0);
	if( bOnGround )
	{
		// The tail wheel steers with the rudder keys until the rudder has the airflow to do it
		Taxi = Yaw * TaxiYawRate * FClamp(Abs(VF) / 100.0, 0.0, 1.0);
		Wb.Z += (Taxi - Wb.Z) * (1.0 - Exp(-DeltaTime * ControlResponse)) * (1.0 - Auth);
	}
	Mesh.SetRBAngularVelocity(F * Wb.X + R * Wb.Y + U * Wb.Z);

	// ---- Forces (units/s^2): the air's, the fuselage's drag, the propeller, the ground
	ThrustAccel = PropThrust(VF);
	Accel = AeroSum / AeroMass * 50.0;
	Accel -= Velocity * (0.5 * AirDensity * BodyDragArea * VSize(Velocity) * 0.02 / AeroMass);
	Accel += F * ThrustAccel;
	if( bOnGround )
		Accel += GroundAccel(F, R, VF, VR, DeltaTime);

	if( AirSpd > 1.0 || ThrustAccel > 0.0 )
		ApplyAccel(Accel, bOnGround, ThrustAccel);

	LastCmdAccelF = Accel dot F;
	LastMeasAccelF += ((VF - LastVF) / DeltaTime - LastMeasAccelF) * FMin(1.0, DeltaTime * 2.0);
	LastVF = VF;
	LastAirspeed = AirSpd;
	LastAoA = AirSpd > 50.0 ? Atan2(-VU, VF) * RadToDeg : 0.0;
	LastLiftG = (AeroSum dot Normal(AirDir cross R)) / (AeroMass * G * 0.02);
	LastThrustAccel = ThrustAccel;
	bLastStalled = AirSpd > 50.0 && bStallAny != 0;
	if( bLastStalled )
		bStalledOnce = true;
}

/** The older flight model: the controls ask for turn rates and the body is steered towards them */
simulated function ClassicFlightModel(float DeltaTime)
{
	local vector F, R, U, AirVel, AirDir, LiftDir, Accel, AngVel, NewAngVel;
	local float VF, VU, VR, AirSpd2, AirSpd, AoA, Beta, CL, LiftAccel, DragAccel, ThrustAccel, G;
	local float Pitch, MousePitch, Roll, Yaw, P, Q, Rr, PT, QT, RT, Auth, AuthP, AuthR, AuthY, Bank, PathPitchRate;
	local bool bOnGround, bStalled;
	local float TrimAoA;

	if( DeltaTime <= 0.0 || Mesh == none )
		return;

	GetPlaneAxes(F, R, U);
	G = -WorldInfo.WorldGravityZ;
	bOnGround = bVehicleOnGround || bWasChassisTouchingGroundLastTick;

	// Airflow in the plane's symmetry plane (forward and up); sideways motion is handled on its own
	VF = Velocity dot F;
	VU = Velocity dot U;
	VR = Velocity dot R;
	AirVel = VF * F + VU * U;
	AirSpd2 = VSizeSq(AirVel);
	AirSpd = Sqrt(AirSpd2);
	AirDir = AirSpd > 1.0 ? AirVel / AirSpd : F;

	if( AirSpd > 50.0 )
	{
		AoA = Atan2(-VU, VF) * RadToDeg;
		Beta = Atan2(VR, Abs(VF) + 1.0);
	}
	bStalled = AirSpd > 50.0 && (AoA > StallAngle || AoA < NegStallAngle);

	// ---- Forces
	CL = LiftFraction(AoA);
	LiftAccel = FClamp(G * CL * AirSpd2 / (StallSpeed * StallSpeed), -0.5 * MaxLoadG * G, MaxLoadG * G);
	LiftDir = Normal(AirDir cross R);
	DragAccel = (ParasiteDrag + InducedDrag * CL * CL) * AirSpd2;
	// thrust grows with the cube of the engine speed, so the throttle gives a wide spread of speeds
	ThrustAccel = StaticThrust * (CurrentRPM / MaxRPM) * Square(CurrentRPM / MaxRPM) * FClamp(1.0 - VF / PropSpeed, 0.0, 1.0);

	Accel = LiftDir * LiftAccel - AirDir * DragAccel + F * ThrustAccel;
	// Air pushes against sideways sliding
	Accel -= R * VR * SideGrip * FClamp(AirSpd / StallSpeed, 0.0, 1.5);

	if( bOnGround )
	{
		Accel -= R * VR * GroundSideGrip;
		// Throttle closed: brakes. Otherwise a little rolling drag.
		if( PlaneThrottle < 0.02 && Abs(VF) > 1.0 )
			Accel -= F * (VF > 0 ? 1.0 : -1.0) * FMin(BrakeDecel, Abs(VF) / DeltaTime);
		else if( Abs(VF) > 1.0 )
			Accel -= F * (VF > 0 ? 1.0 : -1.0) * FMin(RollingDrag, Abs(VF) / DeltaTime);
	}

	if( AirSpd > 1.0 || ThrustAccel > 0.0 )
	{
		// A resting body sleeps, and a sleeping body ignores forces
		if( ThrustAccel > 20.0 && !Mesh.RigidBodyIsAwake() )
			Mesh.WakeRigidBody();
		// On the ground the helicopter's native physics drops the vehicle force (a landed helicopter must not drift),
		// so there the force goes straight to the physics body
		if( bOnGround )
			Mesh.AddForce(Accel * PlaneMass / 50.0);
		else
			AddForce(Accel * PlaneMass / 50.0);
	}

	LastCmdAccelF = Accel dot F;
	LastMeasAccelF += ((VF - LastVF) / DeltaTime - LastMeasAccelF) * FMin(1.0, DeltaTime * 2.0);
	LastVF = VF;
	LastAirspeed = AirSpd;
	LastAoA = AoA;
	LastLiftG = LiftAccel / G;
	LastThrustAccel = ThrustAccel;
	bLastStalled = bStalled;
	if( bStalled )
		bStalledOnce = true;

	// How fast the flight path is curving up (as a nose-down rate about R, so negative when curving up), from the
	// forces on the plane and gravity
	if( AirSpd > 200.0 )
		PathPitchRate = -((Accel + vect(0,0,-1) * G) dot LiftDir) / AirSpd;

	// ---- Rotation: the controls ask for turn rates, the plane's stability adds to them, and the body is steered
	// towards them as fast as the airflow over the control surfaces allows
	GetPilotInputs(Pitch, MousePitch, Roll, Yaw);
	InputPitch = Pitch;
	InputRoll = Roll;
	InputYaw = Yaw;

	AngVel = Mesh.GetRootBodyInstance() != none ? Mesh.GetRootBodyInstance().GetUnrealWorldAngularVelocity() : AngularVelocity;
	// Turning about +R is nose down, about -F is right wing down, about +U is nose right
	P = AngVel dot F;
	Q = AngVel dot R;
	Rr = AngVel dot U;

	Auth = FClamp(AirSpd2 / Square(0.9 * StallSpeed), 0.0, 1.0);
	PT = Roll * RollRate;
	// The nose follows the flight path and holds the wing angle the stick asks for. Hands off in the air it trims to
	// the wing angle that holds it level at this speed (damping climb and sink), so it holds its height and the
	// throttle sets the speed; otherwise it trims to TrimAngle, moved by the stick.
	if( !bOnGround && !bStalled && Abs(Pitch) < 0.05 && MousePitch == 0.0 && AirSpd > 0.8 * StallSpeed )
		TrimAoA = FClamp(ZeroLiftAngle + (StallAngle - ZeroLiftAngle) * FMin(1.0, Square(StallSpeed) / AirSpd2) - LevelSinkGain * Velocity.Z,
			ZeroLiftAngle, StallAngle - 2.0);
	else
		TrimAoA = TrimAngle - Pitch * StickAoARange;
	QT = PathPitchRate + PitchStability * (AoA - TrimAoA) * DegToRad + MousePitch * PitchRate;
	QT = FClamp(QT, -2.0 * PitchRate, 2.0 * PitchRate);
	RT = Yaw * YawRate + YawStability * Beta;

	// Wings slowly level when the pilot leaves roll alone (bank: right wing down is positive)
	if( Abs(Roll) < 0.05 )
	{
		Bank = Asin(FClamp(-R.Z, -1.0, 1.0));
		PT += RollLevelling * Bank;
	}

	if( bStalled )
	{
		Auth *= 0.35;
		QT += StallNoseDrop;
	}

	AuthP = Auth;
	AuthR = Auth;
	AuthY = Auth;

	if( bOnGround )
	{
		// Leave roll to the wheels; steer with the tail wheel and rudder
		AuthR = 0.0;
		AuthY = 1.0;
		RT = Yaw * (TaxiYawRate * FClamp(Abs(VF) / 100.0, 0.0, 1.0) * (1.0 - Auth) + YawRate * Auth);
		// The tail stays on the ground until the elevator has airspeed, then comes up towards take-off speed
		AuthP = Auth * Auth;
	}

	if( AuthP <= 0.0 && AuthR <= 0.0 && AuthY <= 0.0 )
		return;

	P += (PT - P) * (1.0 - Exp(-DeltaTime * ControlResponse * AuthR));
	Q += (QT - Q) * (1.0 - Exp(-DeltaTime * ControlResponse * AuthP));
	Rr += (RT - Rr) * (1.0 - Exp(-DeltaTime * ControlResponse * AuthY));

	NewAngVel = F * P + R * Q + U * Rr;
	Mesh.SetRBAngularVelocity(NewAngVel);
}

// =====================================================================================================================
// Effects and camera
// =====================================================================================================================

simulated function UpdateHeloEffects()
{
	local float RPMPct;

	RPMPct = CurrentRPM / MaxRPM;

	if( WorldInfo.NetMode != NM_DedicatedServer )
	{
		if( EngineSound != none && EngineSound.IsPlaying() )
			EngineSound.SetRTPCValue('EngineRPMParam', RPMPct);

		if( PropAnim != none )
			PropAnim.Rate = PropAnimRateAtMax * RPMPct;
	}
}

simulated function UpdateRotorWashEffect(float NewRPMPct, float NewCollectivePct, float NewHeightPct, int NewAltitude);
simulated function SetupDamageMaterials();
function CheckRotorCollision(float DeltaTime);
simulated function BreakSkids();
simulated event WheelBrokeOnSide(byte Side, float ImpactForce);
simulated function SetInteriorEngineSound(bool bInternal);

/** A chase camera behind the plane (the model has no cockpit). Hold free-look to look around it. */
simulated function bool CalcCamera(float DeltaTime, out vector out_CamLoc, out rotator out_CamRot, out float out_FOV)
{
	local PlayerController PC;
	local vector F, R, U, Pivot, HitLocation, HitNormal;
	local Quat Target;

	PC = PlayerController(Controller);
	if( PC == none )
		return super.CalcCamera(DeltaTime, out_CamLoc, out_CamRot, out_FOV);

	GetPlaneAxes(F, R, U);
	Target = QuatFromRotator(GetPlaneRotation());
	if( !bChaseInit )
	{
		ChaseQuat = Target;
		bChaseInit = true;
	}
	else
		ChaseQuat = QuatSlerp(ChaseQuat, Target, FMin(1.0, DeltaTime * ChaseLag), true);

	out_CamRot = QuatToRotator(ChaseQuat);
	if( bFreelook || (ROPlayerController(PC) != none && ROPlayerController(PC).bFreeLooking) )
		out_CamRot = QuatToRotator(QuatProduct(ChaseQuat, QuatFromRotator(PC.Rotation)));

	Pivot = Location + U * ChaseHeight;
	out_CamLoc = Pivot - vector(out_CamRot) * ChaseDistance;
	if( Trace(HitLocation, HitNormal, out_CamLoc, Pivot, false, vect(12,12,12)) != none )
		out_CamLoc = HitLocation + HitNormal * 8.0;

	return true;
}

// =====================================================================================================================
// Damage: the model has one physics body, so where a round hits decides the part it damages
// =====================================================================================================================

/** The hit zone for a point on the plane: engine, pilot, wings or fuselage */
simulated function name ZoneForHit(vector HitLocation)
{
	local vector L;

	// Into the model file's frame, where the zones below were measured (nose at -X)
	L = (HitLocation - Location) << Rotation;
	L.X *= -NoseSign;
	L.Y *= -NoseSign;

	if( L.X < -55.0 && Abs(L.Y) < 35.0 )
		return (Abs(L.Y) < 15.0 && L.Z > -30.0 && L.Z < 25.0) ? 'ENGINECORE' : 'ENGINEHOUSING';
	if( Abs(L.X + 3.0) < 22.0 && Abs(L.Y) < 22.0 && L.Z > 22.0 && L.Z < 48.0 )
		return 'PILOTHEAD';
	if( Abs(L.X + 3.0) < 28.0 && Abs(L.Y) < 24.0 && L.Z > -30.0 && L.Z <= 22.0 )
		return 'PILOTBODY';
	if( Abs(L.Y) > 40.0 && L.Z > 35.0 )
		return 'WINGS';
	return 'FUSELAGE';
}

simulated event TakeDamage(int Damage, Controller EventInstigator, vector HitLocation, vector Momentum, class<DamageType> DamageType, optional TraceHitInfo HitInfo, optional Actor DamageCauser)
{
	if( HitInfo.BoneName != '' )
		HitInfo.BoneName = ZoneForHit(HitLocation);

	super.TakeDamage(Damage, EventInstigator, HitLocation, Momentum, DamageType, HitInfo, DamageCauser);
}

defaultproperties
{
	Team=1
	Health=300

	NoseSign=1.0
	// Main wheels (right, left) and the tail wheel, in the actor's frame
	WheelCentres(0)=(X=25.0,Y=55.0,Z=-74.0)
	WheelCentres(1)=(X=25.0,Y=-55.0,Z=-74.0)
	WheelCentres(2)=(X=-273.0,Y=0.0,Z=-6.0)
	PropAnimRateAtMax=6.0

	ThrottleRate=0.5
	IdleRPMPct=0.25
	RPMChangeRate=1800.0
	MaxRPM=2600
	NormalRPM=2600
	MinRPM=300

	// Slower than the real O-1 for play over RS2's maps: stalls near 55 km/h, tops out near 120 km/h in level flight
	// (full throttle: thrust 300 * (1 - v/1996) equals the drag at 1667); the thrust is strong at low speed, so opening the
	// throttle clearly accelerates it
	StallSpeed=764.0
	ZeroLiftAngle=-4.0
	StallAngle=15.0
	NegStallAngle=-14.0
	TrimAngle=2.0
	MaxLoadG=4.5
	StaticThrust=300.0
	PropSpeed=1996.0
	ParasiteDrag=0.0000140
	InducedDrag=0.0000857
	SideGrip=1.2
	GroundSideGrip=6.0
	BrakeDecel=260.0
	RollingDrag=12.0
	RollRate=1.3
	PitchRate=0.8
	YawRate=0.5
	TaxiYawRate=0.9
	ControlResponse=5.0
	PitchStability=3.0
	StickAoARange=14.0
	YawStability=2.0
	RollLevelling=0.25
	StallNoseDrop=0.6
	LevelSinkGain=0.01

	// ---- Surface flight model. Positions measured on the recon plane's model (wing quarter chord 10 units ahead of the
	// origin and 45 up, tailplane 224 behind, fin above it). Areas and inertias are the real O-1's (a Cessna 172's
	// inertias, a near twin); the air is denser than real (3.6 against 1.2) so the plane flies at the game's speeds.
	bClassicFlightModel=false
	AirDensity=3.6
	AeroLiftSlope=6.28
	AeroMass=1000.0
	AeroInertia=(X=1285.0,Y=1825.0,Z=2667.0)
	BodyDragArea=0.2
	MaxElevator=25.0
	MaxAileron=25.0
	MaxRudder=25.0
	ElevatorHold=0.0005
	ElevatorTrimRate=0.0003
	MaxElevatorTrim=12.0
	AileronLevelling=0.5
	MaxAeroStep=0.008
	// Wing: inner panels, then the outer panels with the ailerons
	Surfaces(0)=(Pos=(X=10,Y=92,Z=45),Area=4.05,Chord=1.55,AspectRatio=7.4,Incidence=1.5,Dihedral=3.0,ZeroLiftAoA=-3.0,StallHigh=15.0,StallLow=-14.0,FlapFraction=0.0,SkinFriction=0.01,Control=AC_None)
	Surfaces(1)=(Pos=(X=10,Y=-92,Z=45),Area=4.05,Chord=1.55,AspectRatio=7.4,Incidence=1.5,Dihedral=3.0,ZeroLiftAoA=-3.0,StallHigh=15.0,StallLow=-14.0,FlapFraction=0.0,SkinFriction=0.01,Control=AC_None)
	Surfaces(2)=(Pos=(X=8,Y=215,Z=46),Area=3.4,Chord=1.45,AspectRatio=7.4,Incidence=1.5,Dihedral=3.0,ZeroLiftAoA=-3.0,StallHigh=15.0,StallLow=-14.0,FlapFraction=0.25,SkinFriction=0.01,Control=AC_Aileron,ControlSign=1.0)
	Surfaces(3)=(Pos=(X=8,Y=-215,Z=46),Area=3.4,Chord=1.45,AspectRatio=7.4,Incidence=1.5,Dihedral=3.0,ZeroLiftAoA=-3.0,StallHigh=15.0,StallLow=-14.0,FlapFraction=0.25,SkinFriction=0.01,Control=AC_Aileron,ControlSign=-1.0)
	// Tailplane halves with the elevator
	Surfaces(4)=(Pos=(X=-224,Y=40,Z=19),Area=1.6,Chord=1.2,AspectRatio=3.2,Incidence=-1.0,ZeroLiftAoA=0.0,StallHigh=15.0,StallLow=-15.0,FlapFraction=0.45,SkinFriction=0.01,Control=AC_Elevator,ControlSign=1.0)
	Surfaces(5)=(Pos=(X=-224,Y=-40,Z=19),Area=1.6,Chord=1.2,AspectRatio=3.2,Incidence=-1.0,ZeroLiftAoA=0.0,StallHigh=15.0,StallLow=-15.0,FlapFraction=0.45,SkinFriction=0.01,Control=AC_Elevator,ControlSign=1.0)
	// Fin with the rudder, and the fuselage's side
	Surfaces(6)=(Pos=(X=-228,Y=0,Z=45),bVertical=true,Area=1.5,Chord=1.3,AspectRatio=1.8,ZeroLiftAoA=0.0,StallHigh=16.0,StallLow=-16.0,FlapFraction=0.4,SkinFriction=0.01,Control=AC_Rudder,ControlSign=-1.0)
	Surfaces(7)=(Pos=(X=20,Y=0,Z=5),bVertical=true,Area=2.5,Chord=4.0,AspectRatio=0.4,ZeroLiftAoA=0.0,StallHigh=20.0,StallLow=-20.0,FlapFraction=0.0,SkinFriction=0.0,Control=AC_None)

	MaxSpeed=2600.0 // diving limit (187 km/h)
	// Highest it can climb above the ground (the helicopters' 200 m would stop it climbing from where --fly starts it)
	Ceiling=25000

	ChaseDistance=950.0
	ChaseHeight=220.0
	ChaseLag=6.0

	bCopilotCanFly=false
	bTransportHelicopter=false
	bHasCommanderRadio=false

	// ---- Model: the recon plane's
	Begin Object Class=AnimNodeSequence Name=PropellerAnimNode
		AnimSeqName=propeller_loop
		bLooping=true
		Rate=0.0
	End Object

	Begin Object Name=ROSVehicleMesh
		SkeletalMesh=SkeletalMesh'VH_VN_US_Recon.Mesh.us_aircraft_recon_birdDog'
		PhysicsAsset=PhysicsAsset'VH_VN_US_Recon.Phy.O1BirdDog_Physics'
		AnimSets(0)=AnimSet'VH_VN_US_Recon.Animation.O1BirdDog_anim'
		AnimTreeTemplate=none
		Animations=PropellerAnimNode
		LightingChannels=(Dynamic=TRUE,Unnamed_1=TRUE,bInitialized=TRUE)
		bUseSingleBodyPhysics=1
		ForcedLodModel=1 // always the full-detail model
	End Object

	Begin Object Name=CollisionCylinder
		CollisionHeight=90.0
		CollisionRadius=290.0
		Translation=(X=0.0,Y=0.0,Z=0.0)
	End Object
	CylinderComponent=CollisionCylinder

	DestroyedSkeletalMesh=SkeletalMesh'VH_VN_US_Recon.Mesh.us_aircraft_recon_birdDog_DAM'
	DestroyedPhysicsAsset=PhysicsAsset'VH_VN_US_Recon.Phy.O1BirdDog_Physics'
	DestroyedMaterial=MaterialInstanceConstant'VH_VN_US_Recon.Materials.M_VN_BirdDogUSAF_DAM'
	ExplosionSound=AkEvent'WW_CMD_Recon.Play_CMD_Plane_Crash'
	SecondaryExplosion=ParticleSystem'FX_VN_Helicopters.Emitter.FX_VN_HelicopterExplosion'
	ExplosionTemplate=none
	BigExplosionSocket=none
	ExplosionDamageType=class'RODmgType_VehicleExplosion'
	ExplosionDamage=20.0
	ExplosionRadius=400.0
	ExplosionMomentum=60000
	ExplosionInAirAngVel=1.5
	InnerExplosionShakeRadius=400.0
	OuterExplosionShakeRadius=1000.0
	TimeTilSecondaryVehicleExplosion=0
	bHasTurretExplosion=false

	// ---- Sound: the recon plane's engine
	Begin Object Class=AkComponent Name=PlaneEngineSound
		bStopWhenOwnerDestroyed=true
	End Object
	EngineSound=PlaneEngineSound
	EngineSoundEvent=AkEvent'WW_CMD_Recon.Play_CMD_Recon_Engine_Loop'
	EngineStartOffsetSecs=0.5
	EngineStopOffsetSecs=1.0

	// ---- HUD (the Loach's pictures until the plane has its own)
	HUDBodyTexture=Texture2D'VN_UI_Textures.HUD.Vehicles.ui_hud_helo_oh6_body'
	HUDGearBoxTexture=Texture2D'ui_textures.HUD.Vehicles.ui_hud_tank_transmition_PZ'
	HUDMainRotorTexture=Texture2D'VN_UI_Textures.HUD.Vehicles.ui_hud_helo_oh6_mainrotor'
	HUDTailRotorTexture=Texture2D'VN_UI_Textures.HUD.Vehicles.ui_hud_helo_oh6_tailrotor'
	HUDLeftSkidTexture=Texture2D'VN_UI_Textures.HUD.Vehicles.ui_hud_helo_oh6_leftskid'
	HUDRightSkidTexture=Texture2D'VN_UI_Textures.HUD.Vehicles.ui_hud_helo_oh6_rightskid'
	HUDTailBoomTexture=Texture2D'VN_UI_Textures.HUD.Vehicles.ui_hud_helo_oh6_tailboom'
	RPMGaugeTexture=Texture2D'VN_UI_Textures.HUD.Vehicles.ui_hud_helo_RPM_OH6'
	EngineTextureOffset=(PositionOffset=(X=58,Y=63,Z=0),MySizeX=24,MYSizeY=24)
	TransmissionTextureOffset=(PositionOffset=(X=52,Y=90,Z=0),MySizeX=38,MYSizeY=36)
	MainRotorTextureOffset=(PositionOffset=(X=0,Y=0,Z=0),MySizeX=140,MYSizeY=140)
	TailRotorTextureOffset=(PositionOffset=(X=62,Y=117,Z=0),MySizeX=8,MYSizeY=36)
	LeftSkidTextureOffset=(PositionOffset=(X=52,Y=15,Z=0),MySizeX=20,MYSizeY=72)
	RightSkidTextureOffset=(PositionOffset=(X=68,Y=15,Z=0),MySizeX=20,MYSizeY=72)
	TailBoomTextureOffset=(PositionOffset=(X=0,Y=0,Z=0),MySizeX=140,MYSizeY=140)
	SeatTextureOffsets(0)=(PositionOffSet=(X=0,Y=-22,Z=0),bTurretPosition=0)
	SpeedoMinDegree=5461
	SpeedoMaxDegree=56000
	SpeedoMaxSpeed=2600
	EngineMaxRPM=2600
	RotorRPMGaugeMax=2800

	// ---- Pilot seat. The pilot is part of the model, so the player's soldier is hidden.
	CrewAnimSet=AnimSet'VH_VN_US_OH6.Anim.CHR_OH6_anims'
	PassengerAnimTree=AnimTree'CHR_Playeranimtree_Master.CHR_Tanker_animtree'

	Seats.Empty
	Seats(0)={(	CameraTag=None,
				CameraOffset=-420,
				SeatAnimBlendName=None,
				SeatPositions=((bDriverVisible=true,bAllowFocus=false,PositionCameraTag=none,ViewFOV=0.0,bViewFromCameraTag=false,bDrawOverlays=false,
									PositionIdleAnim=Pilot_Idle,DriverIdleAnim=Pilot_Idle,AlternateIdleAnim=Pilot_Idle,SeatProxyIndex=0,
									PositionFlinchAnims=(Pilot_Flinch),
									PositionDeathAnims=(Pilot_Death))
								),
				bSeatVisible=false,
				SeatBone=us_birddog_recon,
				DriverDamageMult=0.5,
				InitialPositionIndex=0,
				SeatRotation=(Pitch=0,Yaw=0,Roll=0),
				GunClass=none,
				FiringPositionIndex=0,
				MuzzleFlashLightClass=(none, none)
				)}

	SeatProxies.Empty
	SeatProxies(0)={(SeatIndex=0,PositionIndex=0,bExposedToRain=true)}

	EntryPoints.Empty
	EntryPoints(0)=(CollisionRadius=95, CollisionHeight=70, AttachBone=us_birddog_recon, LocationOffset=(X=0,Y=0,Z=-10), SeatIndex=0)

	ExitRadius=200
	ExitOffset=(X=0,Y=0,Z=0)

	RotorMeshAttachments.Empty
	MeshAttachments.Empty
	VehicleEffects.Empty

	// ---- Hit zones (picked by where a round lands, see ZoneForHit)
	VehHitZones.Empty
	VehHitZones(0)=(ZoneName=PILOTBODY,DamageMultiplier=1.0,VehicleHitZoneType=HVHT_CrewBody,CrewSeatIndex=0,SeatProxyIndex=0)
	VehHitZones(1)=(ZoneName=PILOTHEAD,DamageMultiplier=1.0,VehicleHitZoneType=HVHT_CrewHead,CrewSeatIndex=0,SeatProxyIndex=0)
	VehHitZones(2)=(ZoneName=FUSELAGE,DamageMultiplier=1.0,VehicleHitZoneType=HVHT_Airframe)
	VehHitZones(3)=(ZoneName=WINGS,DamageMultiplier=0.6,VehicleHitZoneType=HVHT_Airframe)
	VehHitZones(4)=(ZoneName=ENGINEHOUSING,DamageMultiplier=1.0,VehicleHitZoneType=HVHT_Engine,ZoneHealth=100)
	VehHitZones(5)=(ZoneName=ENGINECORE,DamageMultiplier=1.0,VehicleHitZoneType=HVHT_Engine,ZoneHealth=200,NumPensToCount=2)
	// No crew collision bones on this model
	CrewHitZoneStart=1
	CrewHitZoneEnd=0

	// ---- Landing gear: two main wheels and a tail wheel. Positions are set from WheelCentres.
	// The engine's plain wheel sim: free-rolling wheels with springs, no motor and no brake. (The helicopter's ground sim
	// always brakes its skids.) The flight model does the thrust and braking.
	Components.Remove(SimObject)
	Begin Object Class=SVehicleSimBase Name=PlaneSimObject
		WheelSuspensionStiffness=400.0
		WheelSuspensionDamping=12.0
		WheelSuspensionBias=0.0
		WheelInertia=0.2
	End Object
	SimObj=PlaneSimObject
	Components.Add(PlaneSimObject)

	Begin Object Class=ROVehicleWheel Name=MainWheelRight
		BoneName="us_birddog_recon"
		BoneOffset=(X=25.0,Y=55.0,Z=-74.0)
		WheelRadius=14
		SuspensionTravel=6
		LongSlipFactor=1.0 // rolling is up to the flight model (thrust, brakes, rolling drag)
		LatSlipFactor=2000.0
		Side=SIDE_Right
		bPoweredWheel=false
	End Object

	Begin Object Class=ROVehicleWheel Name=MainWheelLeft
		BoneName="us_birddog_recon"
		BoneOffset=(X=25.0,Y=-55.0,Z=-74.0)
		WheelRadius=14
		SuspensionTravel=6
		LongSlipFactor=1.0 // rolling is up to the flight model (thrust, brakes, rolling drag)
		LatSlipFactor=2000.0
		Side=SIDE_Left
		bPoweredWheel=false
	End Object

	Begin Object Class=ROVehicleWheel Name=TailWheel
		BoneName="us_birddog_recon"
		BoneOffset=(X=-273.0,Y=0.0,Z=-6.0)
		WheelRadius=6
		SuspensionTravel=6
		LongSlipFactor=1.0 // rolling is up to the flight model (thrust, brakes, rolling drag)
		LatSlipFactor=2000.0
		Side=SIDE_Right
	End Object

	Wheels.Empty
	Wheels(0)=MainWheelRight
	Wheels(1)=MainWheelLeft
	Wheels(2)=TailWheel

	LeftSkidBoneNames.Empty
	RightSkidBoneNames.Empty
}
