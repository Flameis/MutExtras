class MutExtrasSettings extends MutatorSettings
	config(MutExtras_Server);

/**
 * @brief Initializes the settings screen for this mutator
 */
function InitMutSettings()
{
	//Bool
	if (self.myMut == None){self.SetIntPropertyByName(name(Repl("bUseDefaultFactions", ".", "_")), int(class'MutExtras'.default.bUseDefaultFactions));}
	else{self.SetIntPropertyByName(name(Repl("bUseDefaultFactions", ".", "_")), int(MutExtras(self.myMut).bUseDefaultFactions));};

	//Enum
	if (self.myMut == None){self.SetIntPropertyByName(name(Repl("MySouthForce", ".", "_")), int(class'MutExtras'.default.MySouthForce));}
	else{self.SetIntPropertyByName(name(Repl("MySouthForce", ".", "_")), int(MutExtras(self.myMut).MySouthForce));};

	if (self.myMut == None){self.SetIntPropertyByName(name(Repl("MyNorthForce", ".", "_")), int(class'MutExtras'.default.MyNorthForce));}
	else{self.SetIntPropertyByName(name(Repl("MyNorthForce", ".", "_")), int(MutExtras(self.myMut).MyNorthForce));};

	//Bool
	if (self.myMut == None){self.SetIntPropertyByName(name(Repl("bAITRoles", ".", "_")), int(class'MutExtras'.default.bAITRoles));}
	else{self.SetIntPropertyByName(name(Repl("bAITRoles", ".", "_")), int(MutExtras(self.myMut).bAITRoles));};

	// if (self.myMut == None){self.SetIntPropertyByName(name(Repl("bSmokeForEveryone", ".", "_")), int(class'MutExtras'.default.bSmokeForEveryone));}
	// else{self.SetIntPropertyByName(name(Repl("bSmokeForEveryone", ".", "_")), int(MutExtras(self.myMut).bSmokeForEveryone));};

	// if (self.myMut == None){self.SetIntPropertyByName(name(Repl("bLightGetGrenade", ".", "_")), int(class'MutExtras'.default.bLightGetGrenade));}
	// else{self.SetIntPropertyByName(name(Repl("bLightGetGrenade", ".", "_")), int(MutExtras(self.myMut).bLightGetGrenade));};

	// if (self.myMut == None){self.SetIntPropertyByName(name(Repl("bAllAITWeapons", ".", "_")), int(class'MutExtras'.default.bAllAITWeapons));}
	// else{self.SetIntPropertyByName(name(Repl("bAllAITWeapons", ".", "_")), int(MutExtras(self.myMut).bAllAITWeapons));};

	if (self.myMut == None){self.SetIntPropertyByName(name(Repl("bEnableAmbientSoundFix", ".", "_")), int(class'MutExtras'.default.bEnableAmbientSoundFix));}
	else{self.SetIntPropertyByName(name(Repl("bEnableAmbientSoundFix", ".", "_")), int(MutExtras(self.myMut).bEnableAmbientSoundFix));};

	if (self.myMut == None){self.SetIntPropertyByName(name(Repl("bMACVSOGRoles", ".", "_")), int(class'MutExtras'.default.bMACVSOGRoles));}
	else{self.SetIntPropertyByName(name(Repl("bMACVSOGRoles", ".", "_")), int(MutExtras(self.myMut).bMACVSOGRoles));};

	if (self.myMut == None){self.SetIntPropertyByName(name(Repl("bAllowIntroVO", ".", "_")), int(class'MutExtras'.default.bAllowIntroVO));}
	else{self.SetIntPropertyByName(name(Repl("bAllowIntroVO", ".", "_")), int(MutExtras(self.myMut).bAllowIntroVO));};

	// Wind: bDisableAddedWind is shown the other way round, as "add wind" On / Off
	if (self.myMut == None){self.SetIntPropertyByName('bDisableAddedWind', int(!class'MutExtras'.default.bDisableAddedWind));}
	else{self.SetIntPropertyByName('bDisableAddedWind', int(!MutExtras(self.myMut).bDisableAddedWind));};

	if (self.myMut == None){self.SetIntPropertyByName('WindDirection', Min(class'MutExtras'.default.WindDirection, 8));}
	else{self.SetIntPropertyByName('WindDirection', Min(MutExtras(self.myMut).WindDirection, 8));};

	if (self.myMut == None){self.SetIntPropertyByName('bOverrideMapWind', int(class'MutExtras'.default.bOverrideMapWind));}
	else{self.SetIntPropertyByName('bOverrideMapWind', int(MutExtras(self.myMut).bOverrideMapWind));};

	// Free look: bDisableFreeLook is shown the other way round, as "free look" On / Off
	if (self.myMut == None){self.SetIntPropertyByName('bDisableFreeLook', int(!class'MutExtras'.default.bDisableFreeLook));}
	else{self.SetIntPropertyByName('bDisableFreeLook', int(!MutExtras(self.myMut).bDisableFreeLook));};

	// Engineer fortifications
	if (self.myMut == None){self.SetIntPropertyByName('bEngineerFortifications', int(class'MutExtras'.default.bEngineerFortifications));}
	else{self.SetIntPropertyByName('bEngineerFortifications', int(MutExtras(self.myMut).bEngineerFortifications));};
	if (self.myMut == None){self.SetIntPropertyByName('EngineerSandbagKits', class'MutExtras'.default.EngineerSandbagKits);}
	else{self.SetIntPropertyByName('EngineerSandbagKits', MutExtras(self.myMut).EngineerSandbagKits);};
	if (self.myMut == None){self.SetIntPropertyByName('EngineerWireKits', class'MutExtras'.default.EngineerWireKits);}
	else{self.SetIntPropertyByName('EngineerWireKits', MutExtras(self.myMut).EngineerWireKits);};

	// Primary weapons in tunnels for the southern team
	if (self.myMut == None){self.SetIntPropertyByName('bTunnelPrimaries', int(class'MutExtras'.default.bTunnelPrimaries));}
	else{self.SetIntPropertyByName('bTunnelPrimaries', int(MutExtras(self.myMut).bTunnelPrimaries));};

	// Maps that replace every player's kit on spawn
	if (self.myMut == None){self.SetIntPropertyByName('bKeepMapSpawnLoadouts', int(class'MutExtras'.default.bKeepMapSpawnLoadouts));}
	else{self.SetIntPropertyByName('bKeepMapSpawnLoadouts', int(MutExtras(self.myMut).bKeepMapSpawnLoadouts));};

}

/**
 * @brief Saves the settings for this mutator
 */
function SaveMutSettings()
{
	local ENorthernForces MyNorthForce;
	local ESouthernForces MySouthForce;

	//Bool
	if (self.myMut == None) {self.GetIntPropertyByName(name(Repl("bUseDefaultFactions", ".", "_")), tempValue); class'MutExtras'.default.bUseDefaultFactions = (self.tempValue != 0);}
	else {self.GetIntPropertyByName(name(Repl("bUseDefaultFactions", ".", "_")), tempValue); MutExtras(self.myMut).bUseDefaultFactions  = (self.tempValue != 0);}

	//Enum
	if (self.myMut == None) {self.GetIntPropertyByName(name(Repl("MyNorthForce", ".", "_")), tempValue);
		if (self.tempValue == 0)
			MyNorthForce = NFOR_NVA;
		else
			MyNorthForce = NFOR_NLF;
		class'MutExtras'.default.MyNorthForce = MyNorthForce;}
	else {self.GetIntPropertyByName(name(Repl("MyNorthForce", ".", "_")), tempValue);
		if (self.tempValue == 0)
			MyNorthForce = NFOR_NVA;
		else
			MyNorthForce = NFOR_NLF;
		MutExtras(myMut).MyNorthForce = MyNorthForce;}

	if (self.myMut == None) {self.GetIntPropertyByName(name(Repl("MySouthForce", ".", "_")), tempValue);
		if (self.tempValue < 4)
			MySouthForce = ESouthernForces(tempValue);
		else
			MySouthForce = SFOR_USarmy;
		class'MutExtras'.default.MySouthForce = MySouthForce;}
	else {self.GetIntPropertyByName(name(Repl("MySouthForce", ".", "_")), tempValue); 
		if (self.tempValue < 4)
			MySouthForce = ESouthernForces(tempValue);
		else
			MySouthForce = SFOR_USarmy;
		MutExtras(myMut).MySouthForce = MySouthForce;}

	//Bool
	if (self.myMut == None) {self.GetIntPropertyByName(name(Repl("bAITRoles", ".", "_")), tempValue); class'MutExtras'.default.bAITRoles = (self.tempValue != 0);}
	else {self.GetIntPropertyByName(name(Repl("bAITRoles", ".", "_")), tempValue); MutExtras(self.myMut).bAITRoles  = (self.tempValue != 0);}

	// if (self.myMut == None) {self.GetIntPropertyByName(name(Repl("bSmokeForEveryone", ".", "_")), tempValue); class'MutExtras'.default.bSmokeForEveryone = (self.tempValue != 0);}
	// else {self.GetIntPropertyByName(name(Repl("bSmokeForEveryone", ".", "_")), tempValue); MutExtras(self.myMut).bSmokeForEveryone  = (self.tempValue != 0);}

	// if (self.myMut == None) {self.GetIntPropertyByName(name(Repl("bLightGetGrenade", ".", "_")), tempValue); class'MutExtras'.default.bLightGetGrenade = (self.tempValue != 0);}
	// else {self.GetIntPropertyByName(name(Repl("bLightGetGrenade", ".", "_")), tempValue); MutExtras(self.myMut).bLightGetGrenade  = (self.tempValue != 0);}

	// if (self.myMut == None) {self.GetIntPropertyByName(name(Repl("bAllAITWeapons", ".", "_")), tempValue); class'MutExtras'.default.bAllAITWeapons = (self.tempValue != 0);}
	// else {self.GetIntPropertyByName(name(Repl("bAllAITWeapons", ".", "_")), tempValue); MutExtras(self.myMut).bAllAITWeapons  = (self.tempValue != 0);}

	if (self.myMut == None) {self.GetIntPropertyByName(name(Repl("bEnableAmbientSoundFix", ".", "_")), tempValue); class'MutExtras'.default.bEnableAmbientSoundFix = (self.tempValue != 0);}
	else {self.GetIntPropertyByName(name(Repl("bEnableAmbientSoundFix", ".", "_")), tempValue); MutExtras(self.myMut).bEnableAmbientSoundFix  = (self.tempValue != 0);}

	if (self.myMut == None) {self.GetIntPropertyByName(name(Repl("bMACVSOGRoles", ".", "_")), tempValue); class'MutExtras'.default.bMACVSOGRoles = (self.tempValue != 0);}
	else {self.GetIntPropertyByName(name(Repl("bMACVSOGRoles", ".", "_")), tempValue); MutExtras(self.myMut).bMACVSOGRoles  = (self.tempValue != 0);}

	if (self.myMut == None) {self.GetIntPropertyByName(name(Repl("bAllowIntroVO", ".", "_")), tempValue); class'MutExtras'.default.bAllowIntroVO = (self.tempValue != 0);}
	else {self.GetIntPropertyByName(name(Repl("bAllowIntroVO", ".", "_")), tempValue); MutExtras(self.myMut).bAllowIntroVO  = (self.tempValue != 0);}

	self.GetIntPropertyByName('bDisableAddedWind', tempValue);
	if (self.myMut == None) {class'MutExtras'.default.bDisableAddedWind = (self.tempValue == 0);}
	else {MutExtras(self.myMut).bDisableAddedWind = (self.tempValue == 0);}

	self.GetIntPropertyByName('WindDirection', tempValue);
	if (self.myMut == None) {class'MutExtras'.default.WindDirection = Clamp(self.tempValue, 0, 8);}
	else {MutExtras(self.myMut).WindDirection = Clamp(self.tempValue, 0, 8);}

	self.GetIntPropertyByName('bOverrideMapWind', tempValue);
	if (self.myMut == None) {class'MutExtras'.default.bOverrideMapWind = (self.tempValue != 0);}
	else {MutExtras(self.myMut).bOverrideMapWind = (self.tempValue != 0);}

	self.GetIntPropertyByName('bDisableFreeLook', tempValue);
	if (self.myMut == None) {class'MutExtras'.default.bDisableFreeLook = (self.tempValue == 0);}
	else {MutExtras(self.myMut).bDisableFreeLook = (self.tempValue == 0);}

	self.GetIntPropertyByName('bEngineerFortifications', tempValue);
	if (self.myMut == None) {class'MutExtras'.default.bEngineerFortifications = (self.tempValue != 0);}
	else {MutExtras(self.myMut).bEngineerFortifications = (self.tempValue != 0);}
	self.GetIntPropertyByName('EngineerSandbagKits', tempValue);
	if (self.myMut == None) {class'MutExtras'.default.EngineerSandbagKits = Clamp(self.tempValue, 0, 20);}
	else {MutExtras(self.myMut).EngineerSandbagKits = Clamp(self.tempValue, 0, 20);}
	self.GetIntPropertyByName('EngineerWireKits', tempValue);
	if (self.myMut == None) {class'MutExtras'.default.EngineerWireKits = Clamp(self.tempValue, 0, 20);}
	else {MutExtras(self.myMut).EngineerWireKits = Clamp(self.tempValue, 0, 20);}

	// Applied at once on the running server
	self.GetIntPropertyByName('bTunnelPrimaries', tempValue);
	if (self.myMut == None) {class'MutExtras'.default.bTunnelPrimaries = (self.tempValue != 0);}
	else {MutExtras(self.myMut).SetTunnelPrimaries(self.tempValue != 0);}

	// From the next map: the map's spawn kit actions are cut when the map loads
	self.GetIntPropertyByName('bKeepMapSpawnLoadouts', tempValue);
	if (self.myMut == None) {class'MutExtras'.default.bKeepMapSpawnLoadouts = (self.tempValue != 0);}
	else {MutExtras(self.myMut).bKeepMapSpawnLoadouts = (self.tempValue != 0);}

	if (self.myMut != None)
		self.myMut.SaveConfig();
	else
		class'MutExtras'.static.StaticSaveConfig();
}

// The WebAdmin page: one tab per group, a plain label for each setting, and every on/off setting as On / Off
// buttons (a value mapping of 0 and 1). Settings with a few fixed values get them as choices; four or more show
// as a drop-down list. The group names, labels and choice names are localized, so they are in the .int file
// (Localization\INT, section [<this class>]), in the same order as below.
defaultproperties
{
    // Tab ids are numbers: the game's WebAdmin checks a named tab against the admin's rights with a broken address on
    // the Mutators page, so with multi-admin logins (the 29th's servers) every named tab was hidden. The titles come
    // from the .int file.
    SettingsGroups.Add((GroupID="0",pMin=1000,pMax=1010,lMin=0,lMax=0))
    SettingsGroups.Add((GroupID="1",pMin=1010,pMax=1020,lMin=0,lMax=0))
    SettingsGroups.Add((GroupID="2",pMin=1020,pMax=1030,lMin=0,lMax=0))
    SettingsGroups.Add((GroupID="3",pMin=1030,pMax=1040,lMin=0,lMax=0))
    SettingsGroups.Add((GroupID="4",pMin=1040,pMax=1050,lMin=0,lMax=0))
    SettingsGroups.Add((GroupID="5",pMin=1050,pMax=1060,lMin=0,lMax=0))
    SettingsGroups.Add((GroupID="6",pMin=1060,pMax=1070,lMin=0,lMax=0))
    SettingsGroups.Add((GroupID="7",pMin=1070,pMax=1080,lMin=0,lMax=0))

    // Roles
    Properties.Add((PropertyId=1000,Data=(Type=SDT_Int32,Value1=0)))
    PropertyMappings.Add((Id=1000,Name="bAITRoles",MappingType=PVMT_IdMapped,ValueMappings=((Id=0),(Id=1))))
    Properties.Add((PropertyId=1001,Data=(Type=SDT_Int32,Value1=0)))
    PropertyMappings.Add((Id=1001,Name="bMACVSOGRoles",MappingType=PVMT_IdMapped,ValueMappings=((Id=0),(Id=1))))

    // Factions
    Properties.Add((PropertyId=1010,Data=(Type=SDT_Int32,Value1=0)))
    PropertyMappings.Add((Id=1010,Name="bUseDefaultFactions",MappingType=PVMT_IdMapped,ValueMappings=((Id=0),(Id=1))))
    Properties.Add((PropertyId=1011,Data=(Type=SDT_Int32,Value1=0)))
    PropertyMappings.Add((Id=1011,Name="MyNorthForce",MappingType=PVMT_IdMapped,ValueMappings=((Id=0),(Id=1))))
    Properties.Add((PropertyId=1012,Data=(Type=SDT_Int32,Value1=0)))
    PropertyMappings.Add((Id=1012,Name="MySouthForce",MappingType=PVMT_IdMapped,ValueMappings=((Id=0),(Id=1),(Id=2),(Id=3))))

    // Sound and fixes
    Properties.Add((PropertyId=1020,Data=(Type=SDT_Int32,Value1=0)))
    PropertyMappings.Add((Id=1020,Name="bAllowIntroVO",MappingType=PVMT_IdMapped,ValueMappings=((Id=0),(Id=1))))
    Properties.Add((PropertyId=1021,Data=(Type=SDT_Int32,Value1=0)))
    PropertyMappings.Add((Id=1021,Name="bEnableAmbientSoundFix",MappingType=PVMT_IdMapped,ValueMappings=((Id=0),(Id=1))))

    // Wind for smoke (from the next map)
    Properties.Add((PropertyId=1030,Data=(Type=SDT_Int32,Value1=1)))
    PropertyMappings.Add((Id=1030,Name="bDisableAddedWind",MappingType=PVMT_IdMapped,ValueMappings=((Id=0),(Id=1))))
    Properties.Add((PropertyId=1031,Data=(Type=SDT_Int32,Value1=0)))
    PropertyMappings.Add((Id=1031,Name="WindDirection",MappingType=PVMT_IdMapped,ValueMappings=((Id=0),(Id=1),(Id=2),(Id=3),(Id=4),(Id=5),(Id=6),(Id=7),(Id=8))))
    Properties.Add((PropertyId=1032,Data=(Type=SDT_Int32,Value1=0)))
    PropertyMappings.Add((Id=1032,Name="bOverrideMapWind",MappingType=PVMT_IdMapped,ValueMappings=((Id=0),(Id=1))))

    // Free look (players who join after the change get it)
    Properties.Add((PropertyId=1040,Data=(Type=SDT_Int32,Value1=1)))
    PropertyMappings.Add((Id=1040,Name="bDisableFreeLook",MappingType=PVMT_IdMapped,ValueMappings=((Id=0),(Id=1))))

    // Engineer fortifications
    Properties.Add((PropertyId=1050,Data=(Type=SDT_Int32,Value1=0)))
    PropertyMappings.Add((Id=1050,Name="bEngineerFortifications",MappingType=PVMT_IdMapped,ValueMappings=((Id=0),(Id=1))))
    Properties.Add((PropertyId=1051,Data=(Type=SDT_Int32,Value1=0)))
    PropertyMappings.Add((Id=1051,Name="EngineerSandbagKits"))
    Properties.Add((PropertyId=1052,Data=(Type=SDT_Int32,Value1=0)))
    PropertyMappings.Add((Id=1052,Name="EngineerWireKits"))

    // Tunnels (applied at once)
    Properties.Add((PropertyId=1060,Data=(Type=SDT_Int32,Value1=0)))
    PropertyMappings.Add((Id=1060,Name="bTunnelPrimaries",MappingType=PVMT_IdMapped,ValueMappings=((Id=0),(Id=1))))

    // Maps (from the next map)
    Properties.Add((PropertyId=1070,Data=(Type=SDT_Int32,Value1=0)))
    PropertyMappings.Add((Id=1070,Name="bKeepMapSpawnLoadouts",MappingType=PVMT_IdMapped,ValueMappings=((Id=0),(Id=1))))
}
