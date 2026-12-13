//=============================================================================
// ACVehicle_AeroSurfaceModel
//=============================================================================
// Lift, drag and pitching moment coefficients of one flying surface (a wing panel, a tailplane half, a fin) at any
// angle to the airflow: a lift slope corrected for the surface's aspect ratio, drag from skin friction and from the
// lift itself, a stall that blends into flat-plate behaviour past the stall angle, and control surfaces (aileron,
// elevator, rudder) that shift the lift curve and the stall angles.
//
// Adapted from Tuomo Kriikkula's UnrealScript port (AircraftMod, AeroSurfaceComponent) of Ivan Pensionerov's Unity
// Aircraft-Physics project. Changed from that port: the Unity Lerp clamps its alpha and UnrealScript's does not, so the
// alphas are clamped here (the port's flap effectiveness ran past its end points); the pitching moment axis is the
// surface's span axis in the caller (the port used the chord axis, which turned it into a rolling moment); below the
// stall the drag is skin friction plus induced drag (see LowAoACoefficients).
//
// ---- Licences of the adapted code
//
// AircraftMod: MIT License, Copyright (c) 2026 Tuomo Kriikkula
// Aircraft-Physics: MIT License, Copyright (c) 2020 Ivan Pensionerov
//
// Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated
// documentation files (the "Software"), to deal in the Software without restriction, including without limitation the
// rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to
// permit persons to whom the Software is furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in all copies or substantial portions of the
// Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE
// WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR
// COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR
// OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
//=============================================================================
class ACVehicle_AeroSurfaceModel extends Object
	abstract;

const HALF_PI = 1.57079632679;

/**
 * The coefficients for an angle of attack (radians): X lift, Y drag, Z pitching moment (about the surface's quarter
 * chord; negative is nose down). FlapAngle is the control surface's deflection in radians (positive adds lift).
 * Angles in the parameters are in degrees. bStalled is set when the angle is outside the (flap-shifted) stall angles.
 */
static function vector Coefficients(float AoA, float LiftSlope, float AspectRatio, float FlapFraction, float FlapAngle,
	float ZeroLiftAoADeg, float StallHighDeg, float StallLowDeg, float SkinFriction, out byte bStalled)
{
	local float CLS, Theta, FlapEff, DeltaLift, Z0, ZL, SH, SL, ClMaxHigh, ClMaxLow, LocalSH, LocalSL;

	CLS = LiftSlope * AspectRatio / (AspectRatio + 2.0 * (AspectRatio + 4.0) / (AspectRatio + 2.0));

	// The flap moves the zero-lift angle and the stall angles
	Theta = Acos(2.0 * FlapFraction - 1.0);
	FlapEff = 1.0 - (Theta - Sin(Theta)) / Pi;
	DeltaLift = CLS * FlapEff * FlapEffectivenessCorrection(FlapAngle) * FlapAngle;

	Z0 = ZeroLiftAoADeg * DegToRad;
	ZL = Z0 - DeltaLift / CLS;
	SH = StallHighDeg * DegToRad;
	SL = StallLowDeg * DegToRad;
	ClMaxHigh = CLS * (SH - Z0) + DeltaLift * LiftCoefficientMaxFraction(FlapFraction);
	ClMaxLow = CLS * (SL - Z0) + DeltaLift * LiftCoefficientMaxFraction(FlapFraction);
	LocalSH = ZL + ClMaxHigh / CLS;
	LocalSL = ZL + ClMaxLow / CLS;

	bStalled = (AoA >= LocalSH || AoA <= LocalSL) ? 1 : 0;
	return BlendedCoefficients(AoA, CLS, AspectRatio, FlapAngle, ZL, LocalSH, LocalSL, SkinFriction);
}

/** Below the stall the low-angle curve, well past it the stalled curve, and a straight blend in between */
static function vector BlendedCoefficients(float AoA, float CLS, float AspectRatio, float FlapAngle, float ZL, float SH, float SL, float SkinFriction)
{
	local float PadHigh, PadLow, PSH, PSL, T;
	local vector Low, Stall;

	PadHigh = DegToRad * Lerp(15.0, 5.0, FClamp((RadToDeg * FlapAngle + 50.0) / 100.0, 0.0, 1.0));
	PadLow = DegToRad * Lerp(15.0, 5.0, FClamp((-RadToDeg * FlapAngle + 50.0) / 100.0, 0.0, 1.0));
	PSH = SH + PadHigh;
	PSL = SL - PadLow;

	if( AoA < SH && AoA > SL )
		return LowAoACoefficients(AoA, CLS, AspectRatio, ZL, SkinFriction);
	if( AoA > PSH || AoA < PSL )
		return StallCoefficients(AoA, CLS, AspectRatio, FlapAngle, ZL, SH, SL, SkinFriction);

	if( AoA > SH )
	{
		Low = LowAoACoefficients(SH, CLS, AspectRatio, ZL, SkinFriction);
		Stall = StallCoefficients(PSH, CLS, AspectRatio, FlapAngle, ZL, SH, SL, SkinFriction);
		T = (AoA - SH) / (PSH - SH);
	}
	else
	{
		Low = LowAoACoefficients(SL, CLS, AspectRatio, ZL, SkinFriction);
		Stall = StallCoefficients(PSL, CLS, AspectRatio, FlapAngle, ZL, SH, SL, SkinFriction);
		T = (AoA - SL) / (PSL - SL);
	}
	return Low + (Stall - Low) * FClamp(T, 0.0, 1.0);
}

static function vector LowAoACoefficients(float AoA, float CLS, float AspectRatio, float ZL, float SkinFriction)
{
	local float CL, Induced, Eff, Tang, Norm;
	local vector C;

	CL = CLS * (AoA - ZL);
	Induced = CL / (Pi * AspectRatio);
	Eff = AoA - ZL - Induced;
	Tang = SkinFriction * Cos(Eff);
	Norm = (CL + Sin(Eff) * Tang) / Cos(Eff);

	C.X = CL;
	// Skin friction plus induced drag (the lift tilted back by the induced angle). The source projects the normal force
	// through the effective angle here, which gives about three times the induced drag of a wing like the Bird Dog's.
	C.Y = SkinFriction + CL * Induced;
	C.Z = -Norm * TorqueCoefficientProportion(Eff);
	return C;
}

static function vector StallCoefficients(float AoA, float CLS, float AspectRatio, float FlapAngle, float ZL, float SH, float SL, float SkinFriction)
{
	local float CLLow, Induced, T, Eff, Norm, Tang;
	local vector C;

	if( AoA > SH )
		CLLow = CLS * (SH - ZL);
	else
		CLLow = CLS * (SL - ZL);
	Induced = CLLow / (Pi * AspectRatio);

	// The induced angle fades out towards a surface side-on to the air
	if( AoA > SH )
		T = (HALF_PI - FClamp(AoA, -HALF_PI, HALF_PI)) / (HALF_PI - SH);
	else
		T = (-HALF_PI - FClamp(AoA, -HALF_PI, HALF_PI)) / (-HALF_PI - SL);
	Induced *= FClamp(T, 0.0, 1.0);
	Eff = AoA - ZL - Induced;

	Norm = FrictionAt90Degrees(FlapAngle) * Sin(Eff) * (1.0 / (0.56 + 0.44 * Abs(Sin(Eff))) - 0.41 * (1.0 - Exp(-17.0 / AspectRatio)));
	Tang = 0.5 * SkinFriction * Cos(Eff);

	C.X = Norm * Cos(Eff) - Tang * Sin(Eff);
	C.Y = Norm * Sin(Eff) + Tang * Cos(Eff);
	C.Z = -Norm * TorqueCoefficientProportion(Eff);
	return C;
}

static function float FlapEffectivenessCorrection(float FlapAngle)
{
	return Lerp(0.8, 0.4, FClamp((Abs(FlapAngle) * RadToDeg - 10.0) / 50.0, 0.0, 1.0));
}

static function float LiftCoefficientMaxFraction(float FlapFraction)
{
	return FClamp(1.0 - 0.5 * (FlapFraction - 0.1) / 0.3, 0.0, 1.0);
}

static function float TorqueCoefficientProportion(float EffAngle)
{
	return 0.25 - 0.175 * (1.0 - 2.0 * Abs(EffAngle) / Pi);
}

static function float FrictionAt90Degrees(float FlapAngle)
{
	return 1.98 - 0.0426 * FlapAngle * FlapAngle + 0.21 * FlapAngle;
}
