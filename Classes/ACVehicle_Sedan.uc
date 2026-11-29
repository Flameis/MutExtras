//=============================================================================
// ACVehicle_Sedan
//=============================================================================
// A drivable 1950s sedan, made from the Plymouth parts in VH_VN_Plymouth_Sedan (model, collision and wheel/door
// controls in MutExtrasVehicles, built by vehicle-builder\vehicles\sedan\content.py). Four seats; rear-wheel drive.
//=============================================================================
class ACVehicle_Sedan extends ACVehicleWheeled
	placeable;

defaultproperties
{
	Health=400
	EngineHealth=150
	EngineHitName=Engine
	CabinHitNames(0)=Cabin
	CabinHitNames(1)=Body
	CabinHitOccupantScale(0)=1.0
	CabinHitOccupantScale(1)=0.6

	// About 60 km/h flat out, gentle acceleration, held down over bumps
	GroundSpeed=850
	AirSpeed=900
	MaxSpeed=1000
	COMOffset=(X=0.0,Y=0.0,Z=6.0)
	EngineSoundTopSpeed=850.0
	AirborneGravity=1560.0

	// ---- Model
	Begin Object Name=ROSVehicleMesh
		SkeletalMesh=SkeletalMesh'MutExtrasVehicles.Sedan.Plymouth_Sedan'
		PhysicsAsset=PhysicsAsset'MutExtrasVehicles.Sedan.Plymouth_Sedan_Physics'
		AnimTreeTemplate=AnimTree'MutExtrasVehicles.Sedan.Plymouth_Sedan_Tree'
		LightingChannels=(Dynamic=TRUE,Unnamed_1=TRUE,bInitialized=TRUE)
		bUseSingleBodyPhysics=1
	End Object

	Begin Object Name=CollisionCylinder
		CollisionHeight=40.0
		CollisionRadius=140.0
		Translation=(X=0.0,Y=0.0,Z=36.0)
	End Object
	CylinderComponent=CollisionCylinder

	DestroyedSkeletalMesh=SkeletalMesh'MutExtrasVehicles.Sedan.Plymouth_Sedan'
	DestroyedPhysicsAsset=PhysicsAsset'MutExtrasVehicles.Sedan.Plymouth_Sedan_Physics'
	DestroyedMaterial=MaterialInstanceConstant'VH_VN_Plymouth_Sedan.Materials.M_VN_PLYMOUTH_BURNT'
	ExplosionSound=AkEvent'WW_VEH_Shared.Play_VEH_Helicopter_Explode_Close'
	SecondaryExplosion=ParticleSystem'FX_VN_Helicopters.Emitter.FX_VN_HelicopterExplosion'
	ExplosionTemplate=none
	BigExplosionSocket=none
	ExplosionDamageType=class'RODmgType_VehicleExplosion'
	ExplosionDamage=40.0
	ExplosionRadius=300.0
	ExplosionMomentum=40000
	InnerExplosionShakeRadius=300.0
	OuterExplosionShakeRadius=800.0
	TimeTilSecondaryVehicleExplosion=0
	bHasTurretExplosion=false

	// ---- Sound: the game's only ground engine sound, the idling diesel placed on maps as ambience (a loop)
	Begin Object Class=AkComponent Name=SedanEngineSound
		bStopWhenOwnerDestroyed=true
	End Object
	EngineSound=SedanEngineSound
	Components.Add(SedanEngineSound)
	EngineSoundEvent=AkEvent'WW_ENV_Shared.Play_ENV_Diesel_Idle'
	EngineStartOffsetSecs=0.3
	EngineStopOffsetSecs=0.5

	// ---- Seats: driver, front passenger, two in the back. Occupants are hidden; each views from a camera socket.
	CrewAnimSet=AnimSet'VH_VN_US_OH6.Anim.CHR_OH6_anims'

	Seats.Empty
	Seats(0)={(	CameraTag=DriverCam,
				CameraOffset=-420,
				SeatAnimBlendName=None,
				SeatPositions=((bDriverVisible=false,bAllowFocus=false,PositionCameraTag=DriverCam,ViewFOV=0.0,bViewFromCameraTag=true,bDrawOverlays=false,
									PositionIdleAnim=Pilot_Idle,DriverIdleAnim=Pilot_Idle,AlternateIdleAnim=Pilot_Idle,SeatProxyIndex=0,
									PositionFlinchAnims=(Pilot_Flinch),PositionDeathAnims=(Pilot_Death))),
				bSeatVisible=false,
				SeatBone=Chassis,
				DriverDamageMult=0.0,
				InitialPositionIndex=0,
				SeatRotation=(Pitch=0,Yaw=0,Roll=0),
				GunClass=none,
				MuzzleFlashLightClass=(none, none)
				)}
	Seats(1)={(	CameraTag=PassengerCam,
				CameraOffset=-420,
				SeatAnimBlendName=None,
				SeatPositions=((bDriverVisible=false,bAllowFocus=false,PositionCameraTag=PassengerCam,ViewFOV=0.0,bViewFromCameraTag=true,bDrawOverlays=false,
									PositionIdleAnim=Pilot_Idle,DriverIdleAnim=Pilot_Idle,AlternateIdleAnim=Pilot_Idle,SeatProxyIndex=1,
									PositionFlinchAnims=(Pilot_Flinch),PositionDeathAnims=(Pilot_Death))),
				TurretVarPrefix="PassengerOne",
				bSeatVisible=false,
				SeatBone=Chassis,
				DriverDamageMult=0.0,
				InitialPositionIndex=0,
				SeatRotation=(Pitch=0,Yaw=0,Roll=0),
				GunClass=none,
				MuzzleFlashLightClass=(none, none)
				)}
	Seats(2)={(	CameraTag=RearLeftCam,
				CameraOffset=-420,
				SeatAnimBlendName=None,
				SeatPositions=((bDriverVisible=false,bAllowFocus=false,PositionCameraTag=RearLeftCam,ViewFOV=0.0,bViewFromCameraTag=true,bDrawOverlays=false,
									PositionIdleAnim=Pilot_Idle,DriverIdleAnim=Pilot_Idle,AlternateIdleAnim=Pilot_Idle,SeatProxyIndex=2,
									PositionFlinchAnims=(Pilot_Flinch),PositionDeathAnims=(Pilot_Death))),
				TurretVarPrefix="PassengerTwo",
				bSeatVisible=false,
				SeatBone=Chassis,
				DriverDamageMult=0.0,
				InitialPositionIndex=0,
				SeatRotation=(Pitch=0,Yaw=0,Roll=0),
				GunClass=none,
				MuzzleFlashLightClass=(none, none)
				)}
	Seats(3)={(	CameraTag=RearRightCam,
				CameraOffset=-420,
				SeatAnimBlendName=None,
				SeatPositions=((bDriverVisible=false,bAllowFocus=false,PositionCameraTag=RearRightCam,ViewFOV=0.0,bViewFromCameraTag=true,bDrawOverlays=false,
									PositionIdleAnim=Pilot_Idle,DriverIdleAnim=Pilot_Idle,AlternateIdleAnim=Pilot_Idle,SeatProxyIndex=3,
									PositionFlinchAnims=(Pilot_Flinch),PositionDeathAnims=(Pilot_Death))),
				TurretVarPrefix="PassengerThree",
				bSeatVisible=false,
				SeatBone=Chassis,
				DriverDamageMult=0.0,
				InitialPositionIndex=0,
				SeatRotation=(Pitch=0,Yaw=0,Roll=0),
				GunClass=none,
				MuzzleFlashLightClass=(none, none)
				)}

	// ---- Crew figures, seen through the windows by others (your own is hidden: the seat camera is at its head).
	// Poses from RO2's Panzer IV crew: the driver's, and the commander's seated pose for passengers.
	bShowOwnCrewFigure=false
	CrewSpots(0)=(Anim=Driver_close_idle,Bone=Chassis,Offset=(X=-97,Y=37,Z=-8),Yaw=0)
	CrewSpots(1)=(Anim=Com_close_idle,Bone=Chassis,Offset=(X=19,Y=-20,Z=-15),Yaw=0)
	CrewSpots(2)=(Anim=Com_close_idle,Bone=Chassis,Offset=(X=-31,Y=-20,Z=-15),Yaw=0)
	CrewSpots(3)=(Anim=Com_close_idle,Bone=Chassis,Offset=(X=-31,Y=20,Z=-15),Yaw=0)

	SeatProxies.Empty
	SeatProxies(0)={(SeatIndex=0,PositionIndex=0,bExposedToRain=false)}
	SeatProxies(1)={(SeatIndex=1,PositionIndex=0,bExposedToRain=false)}
	SeatProxies(2)={(SeatIndex=2,PositionIndex=0,bExposedToRain=false)}
	SeatProxies(3)={(SeatIndex=3,PositionIndex=0,bExposedToRain=false)}

	// Doors: the model's steering wheel is on the right (+Y), so the driver gets in on the right. Left doors (-Y) swing
	// out with positive yaw; all are hinged at the front.
	Doors(0)=(ControlName=Door_FR,OpenRotation=(Yaw=-11000),SeatIndex=0)
	Doors(1)=(ControlName=Door_FL,OpenRotation=(Yaw=11000),SeatIndex=1)
	Doors(2)=(ControlName=Door_RL,OpenRotation=(Yaw=11000),SeatIndex=2)
	Doors(3)=(ControlName=Door_RR,OpenRotation=(Yaw=-11000),SeatIndex=3)

	EntryPoints.Empty
	EntryPoints(0)=(CollisionRadius=40, CollisionHeight=50, AttachBone=Chassis, LocationOffset=(X=15,Y=75,Z=35), SeatIndex=0)
	EntryPoints(1)=(CollisionRadius=40, CollisionHeight=50, AttachBone=Chassis, LocationOffset=(X=15,Y=-75,Z=35), SeatIndex=1)
	EntryPoints(2)=(CollisionRadius=40, CollisionHeight=50, AttachBone=Chassis, LocationOffset=(X=-40,Y=-75,Z=35), SeatIndex=2)
	EntryPoints(3)=(CollisionRadius=40, CollisionHeight=50, AttachBone=Chassis, LocationOffset=(X=-40,Y=75,Z=35), SeatIndex=3)

	// Places to step out: by each door (right front, left front, left rear, right rear), then behind and in front.
	// Each seat tries its own door first.
	ExitPositions(0)=(X=15,Y=100,Z=50)
	ExitPositions(1)=(X=15,Y=-100,Z=50)
	ExitPositions(2)=(X=-45,Y=-100,Z=50)
	ExitPositions(3)=(X=-45,Y=100,Z=50)
	ExitPositions(4)=(X=-215,Y=0,Z=50)
	ExitPositions(5)=(X=175,Y=0,Z=50)
	SeatExit(1)=1
	SeatExit(2)=2
	SeatExit(3)=3

	MeshAttachments.Empty
	VehicleEffects.Empty

	// ---- Driving: rear-wheel drive, about 60 km/h flat out
	Begin Object Name=SimObject
		WheelSuspensionStiffness=400.0
		WheelSuspensionDamping=12.0
		WheelSuspensionBias=0.0
		TorqueVSpeedCurve=(Points=((InVal=-400.0,OutVal=0.0),(InVal=-200.0,OutVal=35.0),(InVal=0.0,OutVal=55.0),(InVal=650.0,OutVal=45.0),(InVal=800.0,OutVal=8.0),(InVal=860.0,OutVal=0.0)))
		EngineRPMCurve=(Points=((InVal=-400.0,OutVal=2500.0),(InVal=0.0,OutVal=700.0),(InVal=850.0,OutVal=4500.0)))
		MaxSteerAngleCurve=(Points=((InVal=0,OutVal=35),(InVal=400.0,OutVal=22.0),(InVal=850.0,OutVal=12.0)))
		SteerSpeed=120
	End Object

	Begin Object Name=RRWheel
		BoneName="Wheel_RR"
		SkelControlName="Wheel_RR"
		BoneOffset=(X=0.0,Y=0.0,Z=-4.0) // the springs settle 3-4 units under load; this keeps the body at its modelled height
		WheelRadius=17.7
		SuspensionTravel=9
		SteerFactor=0.0
		bPoweredWheel=true
		Side=SIDE_Right
	End Object
	Begin Object Name=LRWheel
		BoneName="Wheel_RL"
		SkelControlName="Wheel_RL"
		BoneOffset=(X=0.0,Y=0.0,Z=-4.0) // the springs settle 3-4 units under load; this keeps the body at its modelled height
		WheelRadius=17.7
		SuspensionTravel=9
		SteerFactor=0.0
		bPoweredWheel=true
		Side=SIDE_Left
	End Object
	Begin Object Name=RFWheel
		BoneName="Wheel_FR"
		SkelControlName="Wheel_FR"
		BoneOffset=(X=0.0,Y=0.0,Z=-4.0) // the springs settle 3-4 units under load; this keeps the body at its modelled height
		WheelRadius=17.7
		SuspensionTravel=9
		SteerFactor=1.0
		bPoweredWheel=false
		Side=SIDE_Right
	End Object
	Begin Object Name=LFWheel
		BoneName="Wheel_FL"
		SkelControlName="Wheel_FL"
		BoneOffset=(X=0.0,Y=0.0,Z=-4.0) // the springs settle 3-4 units under load; this keeps the body at its modelled height
		WheelRadius=17.7
		SuspensionTravel=9
		SteerFactor=1.0
		bPoweredWheel=false
		Side=SIDE_Left
	End Object
}
