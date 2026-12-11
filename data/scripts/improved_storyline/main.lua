-- Special settings for ISL

-- верси€
EXECUTE_SCRIPT "data\\scripts\\improved_storyline\\version.lua"

-- локализаци€
EXECUTE_SCRIPT "data\\scripts\\improved_storyline\\localization.lua"

-- activating bonus ending if avaliable
EXECUTE_SCRIPT "data\\scripts\\improved_storyline\\bonus.lua"

-- выставление правильных биндов в каждой катсцене
function CorrectSkippingMode()
	IMPULSES = GET_GLOBAL_OBJECT "IMPULSES"

	if GetComputerName() == "PAVLIKRPG" then
		IMPULSES:BindKey1( "GS_CINEMATIC", "KEY_SPACE", "IM_CINEMATIC_SKIP_MSG" )
	else
		IMPULSES:BindKey1( "GS_CINEMATIC", "KEY_SPACE", "IM_CINEMATIC_SKIP" )
	end

	return true
end

-- безопасное удаление объекта, который может уже не существовать
function SafeRemove(object)
	if not object then return end
	object:Remove()
	object = nil
end

-- переопределЄнна€ логика стандартных функций

-- shortcut: creates Game Object and all it's children, returns it's handler (ID)
local function _CreateNewObject( prototypeName, objName, parentId, belong )
	local prototypeId = g_ObjCont:GetPrototypeId( prototypeName )

	return g_ObjCont:CreateNewObject( prototypeId, objName, parentId, belong )
end

-- переопределение логики стандартной функции
function CreateNewDummyObject(modelName, objName, parentId, belong, pos, rot, skin, scale)
	local prototypeName 	=  	"someDummyObject"
	local dObj		=	_CreateNewObject( prototypeName, objName, parentId, belong )
	local obj		=	GetEntityByID (dObj)

	if skin == nil then skin = 0 end
	if scale == nil then scale = "1" end

	obj:SetModelName( modelName )
	obj:SetRotation ( rot )
	obj:SetPosition ( pos )
	obj:SetSkin ( skin )
	obj:SetProperty("NodeScale", scale)

	return obj
end

-- special function for creating humans
function CreateHuman(PrototypeName, Belong, Pos, HumanName, PathName, HumanSkin)
	local nameHuman = "Human"..tostring(random(9999))
	if HumanName then
		nameHuman = HumanName
	end

   	local bel = 1100
	if belong then
		bel = belong
	end

	local id = CreateNewObject{
		prototypeName = PrototypeName,
		objName = nameHuman,
		belong = bel
	}

	local human = GetEntityByID( id )
	if not human then
		println( "Error: human ".. PrototypeName .. " is not created" )
		return nil
	end

	Pos.y = g_ObjCont:GetHeight( Pos.x, Pos.z )

	human:SetPosition( Pos )

	if PathName then
		if not human:AddWalkPathByName( PathName  ) then
			println( "Error: path ".. PathName .." for human ".. nameHuman .. " is not added" )
			return nil
		end
	
		if not human:SetWalkPathByName( PathName  ) then
			println( "Error: path ".. PathName .." for human ".. nameHuman .. " is not set" )
			return nil
		end
	end

	local skin = 0
	if HumanSkin then
		skin = HumanSkin
	end

	human:SetSkin(skin)

	return human
end

-- отладочные команды
function mir(md)
	if md == nil then
		md = 0
	end

	if md == 1 then
		SaveAllToleranceStatus(RS_ALLY)
	elseif md ~= 1 then
		RestoreAllToleranceStatus()
	end
end

function yaohuel ()
	if testcheat()~=1 then return end
	GetPlayerVehicle():AddItemsToRepository("add_damage_guns_and_grouping_angle_guns", 2)
	GetPlayerVehicle():AddItemsToRepository("firing_rate_guns_and_add_damage_guns", 2)
	GetPlayerVehicle():AddItemsToRepository("add_stability_and_speed2", 4)
	GetPlayerVehicle():AddItemsToRepository("additional_durability3", 4)
	GetPlayerVehicle():AddItemsToRepository("someTurboAccelerationPusher", 1)
end

-- r1m1, показ текста рассказчика в начале игры
function r1m1_ShowNarratorText()
	if ISL_TYPE == "SD" then
		AddCinematicMessage( 77771, 0.1)
	elseif ISL_TYPE == "HD" then
		AddCinematicMessage( 77772, 0.1)
	end
end

-- r1m1, начальные титры
function r1m1_ShowTitlesOnGameStart(title, delay)
	local titles = {10, 11, 12, 13}

	if ISL_TYPE == "HD" then
		titles = {5990, 5991, 5992, 5993}
	end

	AddCinematicMessage(titles[title], delay)

	titles = nil
end

-- r1m1, по€вление первого врага
function r1m1_FirstEnemyStart()
	if ISL_TYPE == "SD" then
		Fly("cam01", CINEMATIC_NO_AIM, 0, 5, 1, 1 )
	elseif ISL_TYPE == "HD" then
		local FVehicle = CreateVehicleEx("Sml101","FirstB_0",CVector(2888.161, 346.333, 2342.007), 1002)
		local FVehicleID = FVehicle:GetId()

		Fly("cam01_hd", CINEMATIC_AIM_TO_ID, FVehicleID, 5, 1, 1 )
	end

	StartCinematic()
end

function r1m1_FirstEnemySpawn()
	local FVehicle = true
	local sml_velocity = 25
	
	if ISL_TYPE == "SD" then
		FVehicle = CreateVehicleEx("Sml101","FirstB_0",CVector(2888.161, 346.333, 2342.007), 1002)
	elseif ISL_TYPE == "HD" then
		FVehicle = GetEntityByName("FirstB_0")
		sml_velocity = 29
	end

	if FVehicle then
		FVehicle:SetRandomSkin()
		FVehicle:SetRotation(Quaternion(0.021, 0.472, 0.040, 0.880))
		FVehicle:SetThrottle( 1 )
		FVehicle:SetCustomLinearVelocity( sml_velocity )
		FVehicle:SetExternalPathByName("fun1_5road")
		FVehicle:setGodMode(1)
	end
end

-- r1m1, титры отличной концовки
function r1m1_ShowGoodEndingTitles()
	AddCinematicMessage( 5981, 0)
	if ISL_TYPE == "SD" then
		AddCinematicMessage( 5980, 0.1)
		AddCinematicMessage( 5998, 0.1)
		AddCinematicMessage( 5978, 0.1)
		AddCinematicMessage( 5979, 0.1)
	elseif ISL_TYPE == "HD" then
		AddCinematicMessage( 5996, 0.1)
		AddCinematicMessage( 5997, 0.1)
		AddCinematicMessage( 5994, 0.1)
		AddCinematicMessage( 5995, 0.1)
	end
end

-- r1m2, перебивка "Ќа следующий день"
function r1m2_ShowNextDayMessage()
	if ISL_TYPE == "SD" then
		AddCinematicMessage(88060, 1)
	elseif ISL_TYPE == "HD" then
		AddCinematicMessage(88063, 1)
	end
end

-- r1m2, перебивка "—пуст€ час"
function r1m2_ShowNextHourMessage()
	if ISL_TYPE == "SD" then
		AddCinematicMessage(88062, 1)
	elseif ISL_TYPE == "HD" then
		AddCinematicMessage(88064, 1)
	end
end

-- r1m2, титры плохой концовки
function r1m2_ShowBadEndingTitles()
	AddCinematicMessage( 5968, 0)
	if ISL_TYPE == "SD" then
		AddCinematicMessage( 5967, 0.1)
		AddCinematicMessage( 59689, 0.1)
		AddCinematicMessage( 5965, 0.1)
		AddCinematicMessage( 5966, 0.1)
	elseif ISL_TYPE == "HD" then
		AddCinematicMessage( 5977, 0.1)
		AddCinematicMessage( 5978, 0.1)
		AddCinematicMessage( 5975, 0.1)
		AddCinematicMessage( 5976, 0.1)
	end
end

-- r1m2, титры нормальной концовки
function r1m2_ShowNormalEndingTitles()
	AddCinematicMessage( 5968, 0)
	if ISL_TYPE == "SD" then
		AddCinematicMessage( 5973, 0.1)
		AddCinematicMessage( 5974, 0.1)
		AddCinematicMessage( 5971, 0.1)
		AddCinematicMessage( 5972, 0.1)
	elseif ISL_TYPE == "HD" then
		AddCinematicMessage( 5981, 0.1)
		AddCinematicMessage( 5982, 0.1)
		AddCinematicMessage( 5979, 0.1)
		AddCinematicMessage( 5980, 0.1)
	end
end

-- r1m4, титры истинной концовки
function r1m4_ShowTrueEndingTitles()
	AddCinematicMessage( 5971, 0)
	if ISL_TYPE == "SD" then
		AddCinematicMessage( 5970, 0.1)
		AddCinematicMessage( 5973, 0.1)
		AddCinematicMessage( 5968, 0.1)
		AddCinematicMessage( 5969, 0.1)
	elseif ISL_TYPE == "HD" then
		AddCinematicMessage( 5976, 0.1)
		AddCinematicMessage( 5977, 0.1)
		AddCinematicMessage( 5974, 0.1)
		AddCinematicMessage( 5975, 0.1)
	end
end

-- r1m5, перебивка "Ќекоторое врем€ спуст€"
function r1m5_ShowFewMomentsLaterMessage()
	if ISL_TYPE == "SD" then
		AddCinematicMessage( 3, 1 )
	elseif ISL_TYPE == "HD" then
		AddCinematicMessage( 27, 1 )
	end
end

-- r1m6, перебивка "—пуст€ несколько часов"
function r1m6_ShowFewHoursLaterMessage()
	if ISL_TYPE == "SD" then
		AddCinematicMessage( 27, 1 )
	elseif ISL_TYPE == "HD" then
		AddCinematicMessage( 117, 1 )
	end
end

-- r1m8, титры бонусной концовки
function r1m8_ShowBonusEndingTitles()
	AddCinematicMessage( 5971, 0)
	if ISL_TYPE == "SD" then
		AddCinematicMessage( 5886, 0.1)
		AddCinematicMessage( 5970, 0.1)
		AddCinematicMessage( 5974, 0.1)
		AddCinematicMessage( 5968, 0.1)
		AddCinematicMessage( 5969, 0.1)
		AddCinematicMessage( 5972, 0)
		AddCinematicMessage( 5973, 0)
	elseif ISL_TYPE == "HD" then
		AddCinematicMessage( 5975, 0.1)
		AddCinematicMessage( 5978, 0.1)
		AddCinematicMessage( 5979, 0.1)
		AddCinematicMessage( 5976, 0.1)
		AddCinematicMessage( 5977, 0.1)
		AddCinematicMessage( 5972, 0)
		AddCinematicMessage( 5980, 0)
	end
end

-- cheats.lua overrides
function giveguns (silent)
    if silent == nil then
        if testcheat()~=1 then return end
    end

	local veh=GetPlayerVehicle()
	local parts={"CABIN_","BASKET_","CHASSIS_"}
	local slots={"SMALL_","BIG_","GIANT_","SIDE_"}
	local guns={"GUN","GUN_0","GUN_1","GUN_2"}
	local smallgun={"hornet01","specter01","pkt01","kord01","maxim01","storm01","fagot01"}
	local biggun={"rapier01","vector01","vulcan01","flag01","kpvt01","rainmetal01","elephant01","odin01","bumblebee01","omega01","hurricane01"}
	local giantgun={"cyclops01","octopus01","rocketLauncher","big_swingfire01"}
	local sidegun={"hailSideGun","marsSideGun","zeusSideGun","hunterSideGun"}
	local i,j,k=1,1,1

	while parts[i] do
		while slots[j] do
			while guns[k] do
				local gun=1
				local slot=parts[i]..slots[j]..guns[k]
				if j==1 then
					gun=smallgun[random(7)]
				elseif j==2 then
					gun=biggun[random(11)]
				elseif j==3 then
					gun=giantgun[random(4)]
				elseif j==4 then
					gun=sidegun[random(4)]
				end

				if veh:CanPartBeAttached(slot) then
					veh:SetNewPart(slot,gun)
				end
				k=k+1
			end
			k=1
			j=j+1
		end
		j=1
		i=i+1
	end
end


function testcheat()
    if	GetComputerName() == "PAVLIKRPG" then
		anticheat = 1
		return 1
	end

	if anticheat==0 then
		local ChUsed = GetVar("CheatsUsedOnCurLoc").AsInt
		if ChUsed~=-1 then
			ChUsed = ChUsed + 1
			SetVar("CheatsUsedOnCurLoc", ChUsed)
		else
			SetVar("CheatsUsedOnCurLoc", 1)
		end

		LOG("---------------------- CHEAT WAS USED --------- ANTICHEAT -----------------")
  		AddFadingMsgId( "fm_cheat_is_allowed" )
    	AddImportantFadingMsgId( "fm_cheat_is_allowed" )
		return 1
 	end
end


-- debug.lua overrides
function p()
    local pos, rot, lookAt = GetCameraPos()
    pos = string.gsub(tostring(pos), "%,", "")
    rot = string.gsub(tostring(rot), "%,", "")
    LOG('<Point  coord="' .. strsub( pos, 2, strlen(pos) - 1 ) .. '" rotation="'.. strsub( rot, 2, strlen(rot) - 1 ) .. '"/>')
end

function plp()
    LOG("SetPosition(CVector"..tostring(GetPlayerVehicle():GetPosition())..")")
    LOG('SetRotation(Quaternion'..tostring(GetPlayerVehicle():GetRotation(Quaternion()))..')')
end

function ValidateGameVersion()
	GAME_VERSION = GetVar("ISLVersion").AsString
	if GAME_VERSION ~= ISL_VERSION then

		if GetComputerName() == "PAVLIKRPG" then

			LOG("Current build "..GAME_VERSION.." is not supported in "..ISL_VERSION)

			AddImportantFadingMsgByStrIdFormatted("fm_wrong_game_version", GAME_VERSION)

			AddFadingMsgByStrIdFormatted("fm_wrong_game_version", GAME_VERSION)

			SpawnMessageBox("9999")
		else
			LOG("Current build "..GAME_VERSION.." is not supported in "..ISL_VERSION)

			SpawnMessageBox("9999")

			ShowDeathMenu()

			InvalidFunctionName() -- валим триггер, иначе интерфейс может сломатьс€
		end
	else
		-- AddFadingMsg("Game version validated.")
		return GAME_VERSION
	end
end

function AddPlayerVehicle(modelname, PositionOnGround)
	-- добавл€ет игроку машину (если только у него ее нет)
	-- можно использовать, когда убъют или типа того.
	-- modelname - модель машины, которую надо. ѕо умолчанию даетс€ ”рал
    if not modelname then
		modelname="Ural01"
	end
	if PositionOnGround == nil then
		PositionOnGround = true
	end

	if GetPlayerVehicle() then
		pl_coord = GetPlayerVehicle():GetPosition()
		pl_rotate = GetPlayerVehicle():GetRotation()
		local teamID = CreateNewObject{
				prototypeName = "team",
				objName = "TempTeam",
				belong = "1100"
			}
	  	local team=GetEntityByID(teamID)
		if team then team:AddChild(GetPlayerVehicle()) end
		team:Remove()
	end
	local id = CreateNewObject{
		prototypeName = modelname,
	-- by Anton: name is set automatically in code --	objName = "PlayerVehicle"..tostring(random(9999)),
		objName = "",
		belong = 1100
	}
	local vehicle = GetEntityByID(id)
	local pl=g_Player
	if vehicle and pl then
	    -- println("Car name: "..vehicle:GetName())
		local hover = 1.5 * vehicle:GetSize().y
    	local pos, yaw, pitch, roll, lookAt = GetCameraPos()
		-- println(pos)
		vehicle:SetPosition(pos)
		pl:AddChild(vehicle)
    end
	if PositionOnGround ~= false then
		if GetPlayerVehicle() and pl_coord and pl_rotate then
			GetPlayerVehicle():SetGamePositionOnGround(pl_coord)
			GetPlayerVehicle():SetRotation(pl_rotate)
		end
	else
		if GetPlayerVehicle() and pl_coord and pl_rotate then
			GetPlayerVehicle():SetPosition(pl_coord)
			GetPlayerVehicle():SetRotation(pl_rotate)
		end
	end
	pl_coord = nil
	pl_rotate = nil
end

function PaintTrailer( vehicleName )
	local nametr = getObj( vehicleName ):GetTrailer()
	local trailer = getObj(nametr) 
	local skinnum = getObj( vehicleName ):GetSkin()
	trailer:SetSkin(skinnum)
end

function LogObjHeight(x, y, z, objName)

	if objName == nil then
		objName = "Object name missing"
	end

	local name = objName
	local level = GET_GLOBAL_OBJECT( "CurrentLevel" ):GetLevelName()

	local cont = g_ObjCont
	if cont then
		local height = cont:GetHeight(x, z)
		if y then
			height = math.ceil((height + y)*1000)
		else
			height = math.ceil(height*1000)
		end

		println("\""..name.."\" on level "..level)
		println("CVector("..x..", "..string.format("%.3f", height/1000)..", "..z..")")

	else
		LOG("g_ObjCont is missing!!!")
	end

end

function GetAllTolerance(belong)
	belongs = {1100, 1002, 1003, 1004, 1005, 1006, 1007, 1008, 1009, 1010, 1011, 1012, 
			   1013, 1014, 1015, 1016, 1017, 1018, 1019, 1020, 1021, 1022, 1023, 1024, 
			   1025, 1026, 1027, 1028, 1029, 1030, 1031, 1032, 1033, 1040, 1041, 1042, 
			   1043, 1044, 1045, 1046, 1047, 1048, 1049, 1050, 1051, 1052, 1053, 1054, 
			   1060, 1061, 1062, 1063, 1064, 1065, 1080, 1081, 1083, 1084, 1085, 1088, 
			   1089, 1090, 1091, 1092, 1093, 1094}
	i = 1
	while belongs[i] ~= nil do
		LOG("Belong_"..belongs[i].." has "..GetTolerance(belong, belongs[i]).." tolerance to "..belong..".")
		i = i + 1
	end
end

-- defaultkeybindings.lua overrides
IMPULSES:BindKey1( "GS_CINEMATIC",	"KEY_SPACE",	"IM_CINEMATIC_SKIP_MSG" )

-- dialoghelpers.lua overrides
function AutoSave(name)
	if name == nil then
		name = ""
	end
	
	SavesManager:AutoSave( name );
end

function RemoveQuestItem( itemPrototypeName )
	if g_Player:IsQuestItemPresent( itemPrototypeName ) then
		g_Player:RemoveQuestItem( itemPrototypeName )
	end
end

-- globalfunctions overrides
-- print-to-console function + \n
function println( s )
	if g_Console == nil then
		LOG( s )
	else
		g_Console:PrintF( "\n"..tostring(s).."\n" )
		LOG( s )
	end
end

-- server.lua overrides
--Activate trigger
function TActivate( TriggerName )
	local trig1 = GetEntityByName(TriggerName)
	if trig1 then 
		trig1:Activate()
	else
		println("ERROR! Trigger "..TriggerName.." does not exists.")
	end
end


--Deactivate trigger
function TDeactivate( TriggerName )
	local trig1 = GetEntityByName(TriggerName)
	if trig1 then 
		trig1:Deactivate() 
	else
		println("ERROR! Trigger "..TriggerName.." does not exists.")
	end
end

-- «апускает все зарегистрированные ролики на проигрывание
function StartCinematic()
	local cinematic = GetCinematic()
	cinematic:StartCinematic()
	
	if g_CinemaPanel then
		g_CinemaPanel:ClearMessages()	
	end
	
	UpdateCinematic( 0 ) -- by Anton: don't touch this!

	if not CorrectSkippingMode() then
		ASSERT(0, "Error: Critical problems with StartCinematic function, probably bad installation")
	end
end

function SpawnArtefacts()
	local art1 = CreateNewSgNodeObject( "artefact1", "or_artefact1", -1, -1, CVector(2753.203, 263.639, 3132.953), Quaternion(0, 0, 0, 1), 1)
	local art2 = CreateNewSgNodeObject( "artefact2", "or_artefact2", -1, -1, CVector(2929.175, 260.962, 3046.081), Quaternion(0, 0, 0, 1), 0.35)
	local art3 = CreateNewSgNodeObject( "mikro", "or_artefact3", -1, -1, CVector(3131.798, 260.963, 3488.884), Quaternion(0, 0, 0, 1), 1)
	local art4 = CreateNewSgNodeObject( "rabochee_oborudovanie", "or_artefact4", -1, -1, CVector(3130.698, 260.000, 3303.874), Quaternion(0, 0, 0, 1), 1)
end

function SwitchInfectionBelong(ZoneName, Belong)
	local zone = getObj(ZoneName)
	if zone then zone:SetProperty("Belong", Belong) end
end

function CreateTeam(Name, Belong, CreatePos, ListOfVehicle, WalkPos, IsWares, Rotate)
-- —оздает команду машин из списка ListOfVehicle, с именем Name и белонгом Belong, в позиции CreatePos.
-- Eсли надо кудато ехать, то надо указать WalkPos
-- возвращает указатель на созданную команду(если все ок), либо 0 - если ошибка
-- IsWares - 1 генерировать в машины случайный товар
-- Rotate - начальный угол поворотома машин
-- ѕример:
-- TeamCreate("ExtrGuardTeam",1012,CVector(985.260, 306.000, 2541.873),{"Revolutioner1","Revolutioner2","Bug01","Bug01","Revolutioner2"})
-- Ѕудет создана команда из 5 машин. ” команды будет им€ ExtrGuardTeam, а у машин
-- ExtrGuardTeam_vehicle_0, ExtrGuardTeam_vehicle_1, .. ExtrGuardTeam_vehicle_4.
-- ћашины высто€тс€ в р€д по оси Z (друг за другом). 
	local teamID = CreateNewObject{
			prototypeName = "team",
			objName = Name,
			belong = Belong
		}
	local team=GetEntityByID(teamID)
	if team then
--	   println("team created")
	   local i=1
	   local id=0
	   while ListOfVehicle[i] do
		 local id = CreateNewObject{
						prototypeName = ListOfVehicle[i],
						objName = Name.."_vehicle_"..i-1,
						belong = Belong
					}
		 local vehicle = GetEntityByID(id)
		 if vehicle then
			vehicle:SetRandomSkin()
		 	if IsWares==1 then
				local mapNum = 0
				local mapName = GET_GLOBAL_OBJECT( "CurrentLevel" ):GetLevelName()
				if mapName == "r1m1" then mapNum = 0 end
				if mapName == "r1m2" then mapNum = 1 end
				if mapName == "r1m3" then mapNum = 1 end
				if mapName == "r1m4" then mapNum = 2 end
				if mapName == "r1m5" then mapNum = 6 end
				if mapName == "r1m6" then mapNum = 6 end
				if mapName == "r2m1" then mapNum = 3 end
				if mapName == "r2m2" then mapNum = 4 end
				if mapName == "r3m1" then mapNum = 5 end
				if mapName == "r3m2" then mapNum = 6 end
				if mapName == "r4m1" then mapNum = 7 end
				if mapName == "r4m2" then mapNum = 8 end

				local RandWarez = {"potato","firewood","scrap_metal","oil","fuel","machinery","bottle","tobacco","book","electronics"}
    				local r = random(2) + mapNum

				vehicle:AddItemsToRepository(RandWarez[r], 1)
			end
			
			-- by Anton: это не нужно, т.к. вызываем SetGamePositionOnGround()
			-- CreatePos.y = g_ObjCont:GetHeight(CreatePos.x, CreatePos.z) + 1.3 * vehicle:GetSize().y
				if Rotate then
				-- by Anton: ”станавливаем вращение перед тем как поставить машинку на землю, ибо это правильно
					vehicle:SetRotation(Quaternion(Rotate))
				end
			vehicle:SetGamePositionOnGround(CreatePos)
			
			 team:AddChild(vehicle)
		 local vh_length=1.7 * vehicle:GetSize().z
		 CreatePos.z=CreatePos.z+vh_length
		 end
		 i = i + 1
	   end
	else
	   println("Error: Can't create team !!!")
--	   team:Remove()
	   return 0
	end
		if WalkPos then
			team:SetDestination(WalkPos)
		end
	return team
end

function CheckPlayerVehicle()
	local vehPlayer = GetPlayerVehicle()
	if vehPlayer then vehPlayer:Remove() end
end

function CreateBoxWithAffixGun(pos, GunPrototype, CountAffixes, ClassAffixes, BoxName)
-- —оздает бокс с именем name в позиции pos
-- 
-- 
	local name = BoxName
	if name==nil then 
		name = "ItemsChest"..random(10000)
	end
	if pos==nil or GunPrototype==nil then
		LOG("TRIGGER ERROR: Can't create box or gun. Not positiun ot gun prototype")			
		return nil
	end

	local chestID = CreateNewObject{	prototypeName = "someChest",
										objName = name
							  	   }	

	local MyChest=GetEntityByID(chestID)
	if MyChest==nil then
		LOG("TRIGGER ERROR: Can't create box ")
		return nil
	end
		
	MyChest:SetPosition(pos)
	local id = CreateNewObject{ prototypeName = GunPrototype, objName = "RandomGuns"..random(10000), belong = 1100 }
    local gun = GetEntityByID( id )

    if gun==nil then
       LOG("TRIGGER ERROR: Create Affixes - Can't create gun")
       return nil
    end

	local afflist = {}

	--if gun:IsKindOf("PlasmaBunchLauncher") then
	if GunPrototype == "maxim01" or GunPrototype == "fagot01" or GunPrototype == "odin01" or GunPrototype == "elephant01" or GunPrototype == "hammer01" or GunPrototype == "bumblebee01" or GunPrototype == "omega01" or GunPrototype == "big_swingfire01" or GunPrototype == "hurricane01" or GunPrototype == "mrakSideGun" or GunPrototype == "hailSideGun" or GunPrototype == "marsSideGun" or GunPrototype == "zeusSideGun" or GunPrototype == "hunterSideGun" or GunPrototype == "hunterLauncher" then
		local damageAffixes = { "weak_gun", "deadly_gun", "destructive_gun" }
		local i = random(1,4)
		if i ~= 4 then
			table.insert(afflist, damageAffixes[i])
		end
	elseif GunPrototype == "someTurboAccelerationPusher" then
		MyChest:AddChild(gun)
		return nil
	else
		--local afflist = GenerateRandomAffixList ( CountAffixes, ClassAffixes )
		afflist = CreateRandomAffixesForGun ( CountAffixes )
	end
	if afflist ~= nil then
    	for i=1,getn(afflist) do
			gun:ApplyAffixByName(afflist[i])
    	end
	end
	MyChest:AddChild(gun)
end

function SaveAllToleranceStatus(SetStatus, NoRestore)
	if GL_ToleranceStatus then
		AddImportantFadingMsgId("fm_tolerance_bug")
		println("ERROR: TOLERANCE BUG!")
	end

	GL_ToleranceStatus = {}
	for i=1,100 do
		GL_ToleranceStatus[i] = {}
		for j=1,100 do
			GL_ToleranceStatus[i][j] = GetTolerance(i+1000, j+1000)
			
	    end
  	end

  	if SetStatus then
		for i=1,100 do
			for j=1,100 do
				SetTolerance(i+1000, j+1000, SetStatus)
		    end
  		end
	else
		GL_ToleranceStatus = nil
  	end

	if NoRestore then
		GL_ToleranceStatus = nil
	end
end

function RestoreAllToleranceStatus()
	if not GL_ToleranceStatus then
		println("Error: GL_ToleranceStatus not set!")
        LOG("Error: GL_ToleranceStatus not set!")
		return
	end

	for i=1,100 do
		for j=1,100 do
		   SetTolerance(i+1000, j+1000, GL_ToleranceStatus[i][j])
    	end
    end

	GL_ToleranceStatus = nil
end

function DefineTheEnding()
	local good = 1

	LOG("Selecting appropriate ending...")

	if QuestStatus("Zachisti3_Quest")==Q_COMPLETED then
		LOG("Minin is safe: True")
	else
		LOG("Minin is safe: False")
		good = 0
	end

	if QuestStatus("r3m1_RescueUlukCivil_TakeToSet")==Q_COMPLETED and QuestStatus("r3m1_ClearSanctuary")==Q_COMPLETED then
		LOG("Uluk refugees: True")
	else
		LOG("Uluk refugees: False")
		good = 0
	end

	if QuestStatus("FinalBattle_Quest")==Q_COMPLETED then
		LOG("Antimilitarists: True")
	else
		LOG("Antimilitarists: False")
		good = 0
	end

	if QuestStatus("DefendSowth_Quest")==Q_COMPLETED then
		LOG("Sowth Defend: True")
	else
		LOG("Sowth Defend: False")
		good = 0
	end

	if QuestStatus("PeregReturn")==Q_COMPLETED then
		LOG("Oil Engineer: True")
	else
		LOG("Oil Engineer: False")
		good = 0
	end

	if QuestStatus("CaptureKateberg_Quest")==Q_COMPLETED then
		LOG("Liddencloud Locals: True")
	else
		LOG("Liddencloud Locals: False")
		good = 0
	end

	if QuestStatus("FreeExtremistLeader_Quest5")==Q_COMPLETED then
		LOG("Fishermen: True")
	else
		LOG("Fishermen: False")
		good = 0
	end

	if QuestStatus("GoBackWithoutDobr_Quest")==Q_COMPLETED then
		LOG("Tikhomir: True")
	else
		LOG("Tikhomir: False")
		good = 0
	end

	if (GetTolerance(1100, 1003)>1.499) then
		LOG("Adventurers Tolerance: True")
	else
		LOG("Adventurers Tolerance: False")
		good = 0
	end

	if (GetTolerance(1100, 1004)>1.499) then
		LOG("Explorers Tolerance: True")
	else
		LOG("Explorers Tolerance: False")
		good = 0
	end

	return good
end
