--========================================================
-- WS | SCRIPT ALL
-- UNIVERSAL ROBLOX HUB | MOBILE + PC
--========================================================


local function __WS_MAIN__()
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Stats = game:GetService("Stats")
local TeleportService = game:GetService("TeleportService")

local IsMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local shuttingDown = false
local Connections = {}

local TelemetryEnabled = false
local CoordinatesEnabled = false
local FPSBoostEnabled = false
local FPSBoostLevel = 0
local GraphicsSettings = {Quality=6, DrawDistance=10000, Shadows=true, Effects=true, Terrain=true, Water=true, SimpleMaterials=false}

local function connect(signal, fn)
local c = signal:Connect(fn)
table.insert(Connections, c)
return c
end

for _, name in ipairs({"WS_Hub", "WS_FlightControls"}) do
local old = PlayerGui:FindFirstChild(name)
if old then old:Destroy() end
end

local C = {
Black = Color3.fromRGB(4,5,4),
Panel = Color3.fromRGB(12,14,11),
Panel2 = Color3.fromRGB(20,23,18),
Green = Color3.fromRGB(175,245,55),
GreenDark = Color3.fromRGB(105,165,35),
Gray = Color3.fromRGB(65,69,62),
White = Color3.fromRGB(235,240,230),
}

local Settings = {
Players=false, NPCs=false, Vehicles=false, Prompts=false,
Interior=false, Objects=false,
ShowBoxes=true, ShowNames=true, ShowDistance=true,
ShowHealth=true, ShowIds=true, ShowPaths=false,
MaxDistance=1500, ScanInterval=2,
}

local PlayerSettings = {
Fly=false, FlySpeed=50, Sprint=false, SprintSpeed=32,
Jump=false, JumpPower=75, Noclip=false,
}

--========================================================
-- НАЗВАНИЕ ИГРЫ
--========================================================

local PlaceId = game.PlaceId
local GameName = game.Name

local gameInfoOK, gameInfo = pcall(function()
return MarketplaceService:GetProductInfo(PlaceId)
end)

if gameInfoOK and gameInfo and type(gameInfo.Name) == "string" then
GameName = gameInfo.Name
end

--========================================================
-- СОХРАНЕНИЕ ТОЧЕК ТЕЛЕПОРТА
--========================================================

local TeleportFile = "WS_Teleports_" .. tostring(PlaceId) .. ".json"

local Waypoints = {}

local FileAPI =
type(writefile) == "function"
and type(readfile) == "function"
and type(isfile) == "function"


--========================================================
-- СОХРАНЕНИЕ ВСЕХ НАСТРОЕК ОТДЕЛЬНО ДЛЯ КАЖДОЙ ИГРЫ
--========================================================
local SettingsFile = "WS_Wolf_Settings_" .. tostring(PlaceId) .. ".json"

local function saveSettings()
    if not FileAPI then
        warn("[WS Save] Executor не поддерживает файловое сохранение.")
        return false
    end

    local payload = {
        version = 1,
        placeId = PlaceId,
        Settings = Settings,
        PlayerSettings = PlayerSettings,
        TelemetryEnabled = TelemetryEnabled,
        CoordinatesEnabled = CoordinatesEnabled,
        FPSBoostEnabled = FPSBoostEnabled,
        FPSBoostLevel = FPSBoostLevel,
        GraphicsSettings = GraphicsSettings
    }

    local ok, err = pcall(function()
        writefile(SettingsFile, HttpService:JSONEncode(payload))
    end)
    if not ok then
        warn("[WS Save] Ошибка записи настроек: " .. tostring(err))
        return false
    end
    return true
end

local function loadSettings()
    if not FileAPI or not isfile(SettingsFile) then return end

    local ok, data = pcall(function()
        return HttpService:JSONDecode(readfile(SettingsFile))
    end)
    if not ok or type(data) ~= "table" then
        warn("[WS Save] Файл настроек повреждён; используются значения по умолчанию.")
        return
    end
    if tonumber(data.placeId) ~= PlaceId then
        warn("[WS Save] ID игры не совпадает; профиль не загружен.")
        return
    end

    local function restoreTable(saved, target)
        if type(saved) ~= "table" then return end
        for key, defaultValue in pairs(target) do
            local value = saved[key]
            if type(value) == type(defaultValue) then
                target[key] = value
            end
        end
    end

    restoreTable(data.Settings, Settings)
    restoreTable(data.PlayerSettings, PlayerSettings)
    if type(data.TelemetryEnabled) == "boolean" then
        TelemetryEnabled = data.TelemetryEnabled
    end
    if type(data.CoordinatesEnabled) == "boolean" then
        CoordinatesEnabled = data.CoordinatesEnabled
    end
    if type(data.FPSBoostEnabled) == "boolean" then
        FPSBoostEnabled = data.FPSBoostEnabled
    end
    if type(data.FPSBoostLevel) == "number" then
        FPSBoostLevel = math.clamp(math.floor(data.FPSBoostLevel + 0.5), 0, 3)
    end
    restoreTable(data.GraphicsSettings, GraphicsSettings)
    print("[WS Save] Настройки загружены для PlaceId " .. tostring(PlaceId))
end

loadSettings()

local function loadWaypoints()
if not FileAPI then
warn("[WS] Executor не поддерживает файловое сохранение.")
return
end

if not isfile(TeleportFile) then  
    return  
end  

local ok, data = pcall(function()  
    return HttpService:JSONDecode(readfile(TeleportFile))  
end)  

if ok and type(data) == "table" then  
    Waypoints = data  
else  
    warn("[WS] Не удалось загрузить сохранённые точки.")  
    Waypoints = {}  
end

end

local function saveWaypoints()
if not FileAPI then
warn("[WS] Файловое сохранение недоступно. Точки останутся до выхода из игры.")
return false
end

local ok, err = pcall(function()  
    writefile(TeleportFile, HttpService:JSONEncode(Waypoints))  
end)  

if not ok then  
    warn("[WS] Ошибка сохранения точек: " .. tostring(err))  
    return false  
end  

return true

end

loadWaypoints()

local function getWaypointCoordinates(cf)
local x, y, z = cf.Position.X, cf.Position.Y, cf.Position.Z
return string.format("X: %.1f   Y: %.1f   Z: %.1f", x, y, z)
end

local function saveCurrentWaypoint(name)
name = tostring(name or "")
name = name:match("^%s*(.-)%s*$")

if name == "" then  
    return false, "Введи название точки."  
end  

local character = LocalPlayer.Character  
local root = character and character:FindFirstChild("HumanoidRootPart")  

if not root then  
    return false, "Персонаж не найден."  
end  

local components = {root.CFrame:GetComponents()}  

table.insert(Waypoints, {  
    name = name,  
    cframe = components  
})  

saveWaypoints()  
return true

end

local function teleportToWaypoint(index)
local waypoint = Waypoints[index]
if not waypoint or type(waypoint.cframe) ~= "table" then
return
end

local character = LocalPlayer.Character  
local root = character and character:FindFirstChild("HumanoidRootPart")  

if not root then  
    warn("[WS] Персонаж не найден.")  
    return  
end  

local ok, err = pcall(function()  
    root.CFrame = CFrame.new(table.unpack(waypoint.cframe))  
    root.AssemblyLinearVelocity = Vector3.zero  
    root.AssemblyAngularVelocity = Vector3.zero  
end)  

if not ok then  
    warn("[WS] Ошибка телепорта: " .. tostring(err))  
end

end

local function deleteWaypoint(index)
if not Waypoints[index] then return end
table.remove(Waypoints, index)
saveWaypoints()
end

--========================================================
-- ИНТЕРФЕЙС
--========================================================

local Screen = Instance.new("ScreenGui")
Screen.Name="WS_Hub"
Screen.ResetOnSpawn=false
Screen.IgnoreGuiInset=true
Screen.DisplayOrder=999
Screen.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
Screen.Parent=PlayerGui

local Main = Instance.new("Frame")
Main.Name="Main"
Main.Size=UDim2.fromOffset(760,470)
Main.AnchorPoint=Vector2.new(.5,.5)
Main.Position=UDim2.new(.5,0,.5,0)
Main.BackgroundColor3=C.Black
Main.BackgroundTransparency=.18
Main.BorderSizePixel=0
Main.ClipsDescendants=true
Main.Active=true
Main.ZIndex=1
Main.Parent=Screen

local Scale=Instance.new("UIScale")
Scale.Scale=.85
Scale.Parent=Main

local function corner(o,r)
local x=Instance.new("UICorner")
x.CornerRadius=UDim.new(0,r or 5)
x.Parent=o
end

local function stroke(o,color,thickness)
local x=Instance.new("UIStroke")
x.Color=color or C.Green
x.Thickness=thickness or 1
x.Parent=o
end

local function label(parent,txt,size,pos,color)
local x=Instance.new("TextLabel")
x.BackgroundTransparency=1
x.Size=size
x.Position=pos
x.Font=Enum.Font.GothamBold
x.Text=txt
x.TextColor3=color or C.White
x.TextSize=14
x.TextXAlignment=Enum.TextXAlignment.Left
x.ZIndex=parent.ZIndex+1
x.Parent=parent
return x
end

local function button(parent,txt,size,pos)
local x=Instance.new("TextButton")
x.Size=size
x.Position=pos
x.BackgroundColor3=C.Panel2
x.BorderSizePixel=0
x.Text=txt
x.TextColor3=C.White
x.TextSize=14
x.Font=Enum.Font.GothamBold
x.AutoButtonColor=true
x.Active=true
x.Selectable=true
x.ZIndex=parent.ZIndex+2
x.Parent=parent
corner(x,5)
stroke(x,C.Green,1)
return x
end

corner(Main,9)
stroke(Main,C.Green,2)

local Header=Instance.new("Frame")
Header.Size=UDim2.new(1,0,0,65)
Header.BackgroundColor3=C.Black
Header.BackgroundTransparency=.22
Header.BorderSizePixel=0
Header.ZIndex=2
Header.Parent=Main

local DragArea=Instance.new("TextButton")
DragArea.Size=UDim2.new(1,-90,1,0)
DragArea.BackgroundTransparency=1
DragArea.Text=""
DragArea.Active=true
DragArea.AutoButtonColor=false
DragArea.ZIndex=3
DragArea.Parent=Header

local Logo=label(
Header,
"WS",
UDim2.new(1,0,1,0),
UDim2.new(0,0,0,0),
C.Green
)
Logo.TextSize=39
Logo.Font=Enum.Font.GothamBlack
Logo.TextXAlignment=Enum.TextXAlignment.Center
Logo.TextYAlignment=Enum.TextYAlignment.Center
Logo.ZIndex=4
Logo.Active=false

local MinButton=button(Header,"—",UDim2.fromOffset(35,29),UDim2.new(1,-82,0,15))
local CloseButton=button(Header,"X",UDim2.fromOffset(35,29),UDim2.new(1,-42,0,15))

local HeaderLine=Instance.new("Frame")
HeaderLine.Size=UDim2.new(1,-20,0,2)
HeaderLine.Position=UDim2.new(0,10,1,-2)
HeaderLine.BackgroundColor3=C.Green
HeaderLine.BorderSizePixel=0
HeaderLine.ZIndex=4
HeaderLine.Parent=Header

local MiniButton=Instance.new("TextButton")
MiniButton.Name="WS_Mini"
MiniButton.Size=UDim2.fromOffset(44,44)
MiniButton.AnchorPoint=Vector2.new(.5,.5)
MiniButton.Position=UDim2.new(.5,0,.5,0)
MiniButton.BackgroundColor3=C.Black
MiniButton.Text="WS"
MiniButton.TextColor3=C.Green
MiniButton.TextSize=16
MiniButton.Font=Enum.Font.GothamBlack
MiniButton.Visible=false
MiniButton.Active=true
MiniButton.Selectable=true
MiniButton.ZIndex=50
MiniButton.Parent=Screen
corner(MiniButton,50)
stroke(MiniButton,C.Green,2)

--========================================================
-- HUD: FPS / PING / КООРДИНАТЫ
--========================================================

local HUD=Instance.new("Frame")
HUD.Name="WS_HUD"
HUD.Size=UDim2.fromOffset(300,34)
HUD.AnchorPoint=Vector2.new(.5,0)
HUD.Position=UDim2.new(.5,0,0,8)
HUD.BackgroundTransparency=1
HUD.BorderSizePixel=0
HUD.Visible=false
HUD.ZIndex=100
HUD.Parent=Screen

local HUDScale=Instance.new("UIScale")
HUDScale.Scale=1
HUDScale.Parent=HUD

local TelemetryPanel=Instance.new("Frame")
TelemetryPanel.Name="TelemetryPanel"
TelemetryPanel.Size=UDim2.fromOffset(92,34)
TelemetryPanel.Position=UDim2.fromOffset(0,0)
TelemetryPanel.BackgroundColor3=C.Panel
TelemetryPanel.BackgroundTransparency=.48
TelemetryPanel.BorderSizePixel=0
TelemetryPanel.Visible=false
TelemetryPanel.ZIndex=101
TelemetryPanel.Parent=HUD
corner(TelemetryPanel,4)
stroke(TelemetryPanel,C.Green,1)

local FPSLabel=label(
TelemetryPanel,
"FPS: --",
UDim2.new(1,-8,0,15),
UDim2.fromOffset(4,1),
C.Green
)
FPSLabel.Font=Enum.Font.Code
FPSLabel.TextSize=11
FPSLabel.TextXAlignment=Enum.TextXAlignment.Center
FPSLabel.ZIndex=103

local PingLabel=label(
TelemetryPanel,
"PING: --",
UDim2.new(1,-8,0,15),
UDim2.fromOffset(4,17),
C.Green
)
PingLabel.Font=Enum.Font.Code
PingLabel.TextSize=11
PingLabel.TextXAlignment=Enum.TextXAlignment.Center
PingLabel.ZIndex=103

local CoordinatesPanel=Instance.new("Frame")
CoordinatesPanel.Name="CoordinatesPanel"
CoordinatesPanel.Size=UDim2.fromOffset(198,34)
CoordinatesPanel.Position=UDim2.fromOffset(100,0)
CoordinatesPanel.BackgroundColor3=C.Panel
CoordinatesPanel.BackgroundTransparency=.48
CoordinatesPanel.BorderSizePixel=0
CoordinatesPanel.Visible=false
CoordinatesPanel.ZIndex=101
CoordinatesPanel.Parent=HUD
corner(CoordinatesPanel,4)
stroke(CoordinatesPanel,C.Green,1)

local CoordinatesLabel=label(
CoordinatesPanel,
"X: --  Y: --  Z: --",
UDim2.new(1,-8,1,0),
UDim2.fromOffset(4,0),
C.Green
)
CoordinatesLabel.Font=Enum.Font.Code
CoordinatesLabel.TextSize=11
CoordinatesLabel.TextXAlignment=Enum.TextXAlignment.Center
CoordinatesLabel.ZIndex=103

local function updateHUDVisibility()
TelemetryPanel.Visible=TelemetryEnabled
CoordinatesPanel.Visible=CoordinatesEnabled
HUD.Visible=TelemetryEnabled or CoordinatesEnabled
end

local function updateHUDScale()
local camera=Workspace.CurrentCamera
if not camera then return end

local width=camera.ViewportSize.X  
HUDScale.Scale=math.clamp((width-16)/300,.65,1)

end

updateHUDScale()

if Workspace.CurrentCamera then
connect(Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"),updateHUDScale)
end

connect(Workspace:GetPropertyChangedSignal("CurrentCamera"),function()
local camera=Workspace.CurrentCamera
if camera then
updateHUDScale()
connect(camera:GetPropertyChangedSignal("ViewportSize"),updateHUDScale)
end
end)

local function getPingText()
local ok,value=pcall(function()
local network=Stats:FindFirstChild("Network")
local serverStats=network and network:FindFirstChild("ServerStatsItem")
local pingItem=serverStats and serverStats:FindFirstChild("Data Ping")

if pingItem then  
        return pingItem:GetValueString()  
    end  

    return nil  
end)  

if not ok or value==nil then  
    return "--"  
end  

local number=tostring(value):match("[%d%.]+")  

if number then  
    local ping=tonumber(number)  
    if ping then  
        return tostring(math.floor(ping+.5)).." ms"  
    end  
end  

return tostring(value)

end

local frameCount=0
local fpsElapsed=0
local coordinateElapsed=0
local pingElapsed=0

connect(RunService.RenderStepped,function(dt)
if shuttingDown or not HUD.Visible then return end

if TelemetryEnabled then  
    frameCount+=1  
    fpsElapsed+=dt  
    pingElapsed+=dt  

    if fpsElapsed>=.5 then  
        local fps=math.floor(frameCount/math.max(fpsElapsed,.001)+.5)  
        FPSLabel.Text="FPS: "..tostring(fps)  

        frameCount=0  
        fpsElapsed=0  
    end  

    if pingElapsed>=1 then  
        PingLabel.Text="PING: "..getPingText()  
        pingElapsed=0  
    end  
end  

if CoordinatesEnabled then  
    coordinateElapsed+=dt  

    if coordinateElapsed>=.1 then  
        coordinateElapsed=0  

        local character=LocalPlayer.Character  
        local root=character and character:FindFirstChild("HumanoidRootPart")  

        if root and root:IsA("BasePart") then  
            local position=root.Position  

            CoordinatesLabel.Text=string.format(  
                "X: %.1f  Y: %.1f  Z: %.1f",  
                position.X,  
                position.Y,  
                position.Z  
            )  
        else  
            CoordinatesLabel.Text="X: --  Y: --  Z: --"  
        end  
    end  
end

end)

--========================================================
-- ОКНО / СВОРАЧИВАНИЕ
--========================================================

local minimized=false
local windowPosition=Main.Position
local miniPosition=MiniButton.Position
local miniPositionChosen=false
local windowSize=Main.Size
local animating=false
local miniTweenInfo=TweenInfo.new(.24,Enum.EasingStyle.Quad,Enum.EasingDirection.InOut)

local function minimize()
if minimized or animating or shuttingDown then return end
minimized=true
animating=true
windowPosition=Main.Position
windowSize=Main.Size
MiniButton.Visible=true

if not miniPositionChosen then  
    MiniButton.Position=UDim2.fromOffset(  
        Main.AbsolutePosition.X+Main.AbsoluteSize.X/2,  
        math.max(26,Main.AbsolutePosition.Y+24)  
    )  
    miniPosition=MiniButton.Position  
else  
    MiniButton.Position=miniPosition  
end  

local visualMiniSize=44/math.max(Scale.Scale,.1)  
local tween=TweenService:Create(Main,miniTweenInfo,{  
    Size=UDim2.fromOffset(visualMiniSize,visualMiniSize),  
    Position=MiniButton.Position,  
    BackgroundTransparency=1  
})  
tween:Play()  
tween.Completed:Wait()  

if shuttingDown then return end  

Main.Visible=false  
Main.Size=windowSize  
Main.Position=windowPosition  
Main.BackgroundTransparency=.18  
animating=false

end

local function restore()
if not minimized or animating or shuttingDown then return end

minimized=false  
animating=true  

local visualMiniSize=44/math.max(Scale.Scale,.1)  
Main.Size=UDim2.fromOffset(visualMiniSize,visualMiniSize)  
Main.Position=MiniButton.Position  
Main.BackgroundTransparency=1  
Main.Visible=true  

local tween=TweenService:Create(Main,miniTweenInfo,{  
    Size=windowSize,  
    Position=windowPosition,  
    BackgroundTransparency=.18  
})  
tween:Play()  
tween.Completed:Wait()  

if shuttingDown then return end  

MiniButton.Visible=false  
animating=false

end

connect(MinButton.Activated,minimize)

local function makeDraggable(handle,target,onTap)
local activeInput,startPos,startTarget,moved
local threshold=8

connect(handle.InputBegan,function(input)  
    if input.UserInputType==Enum.UserInputType.Touch  
    or input.UserInputType==Enum.UserInputType.MouseButton1 then  
        activeInput=input  
        startPos=input.Position  
        startTarget=target.Position  
        moved=false  
    end  
end)  

connect(UserInputService.InputChanged,function(input)  
    if not activeInput then return end  

    local isMove=input.UserInputType==Enum.UserInputType.MouseMovement  
    or (input.UserInputType==Enum.UserInputType.Touch and input==activeInput)  

    if not isMove then return end  

    local delta=input.Position-startPos  

    if math.abs(delta.X)>threshold or math.abs(delta.Y)>threshold then  
        moved=true  
    end  

    if moved then  
        target.Position=UDim2.new(  
            startTarget.X.Scale,startTarget.X.Offset+delta.X,  
            startTarget.Y.Scale,startTarget.Y.Offset+delta.Y  
        )  

        if target==Main then  
            windowPosition=target.Position  
        elseif target==MiniButton then  
            miniPosition=target.Position  
            miniPositionChosen=true  
        end  
    end  
end)  

connect(UserInputService.InputEnded,function(input)  
    if input==activeInput or input.UserInputType==Enum.UserInputType.MouseButton1 then  
        local wasMoved=moved  
        activeInput=nil  
        if not wasMoved and onTap then onTap() end  
    end  
end)

end

makeDraggable(MiniButton,MiniButton,restore)

--========================================================
-- ПЕРЕМЕЩЕНИЕ ОКНА ЗА ВСЕ СТЕНКИ
-- ПРАВЫЙ НИЖНИЙ УГОЛ ОСТАЁТСЯ ДЛЯ МАСШТАБИРОВАНИЯ
--========================================================

local function createDragWall(name,size,position)
    local wall=Instance.new("TextButton")
    wall.Name=name
    wall.Size=size
    wall.Position=position
    wall.BackgroundTransparency=1
    wall.Text=""
    wall.AutoButtonColor=false
    wall.Active=true
    wall.Selectable=false
    wall.ZIndex=19
    wall.Parent=Main

    makeDraggable(wall,Main,nil)

    return wall
end

-- Левая стенка
createDragWall(
    "DragLeft",
    UDim2.new(0,12,1,-12),
    UDim2.new(0,0,0,0)
)

-- Правая стенка, кроме нижнего правого угла
createDragWall(
    "DragRight",
    UDim2.new(0,12,1,-50),
    UDim2.new(1,-12,0,0)
)

-- Верхняя стенка
createDragWall(
    "DragTop",
    UDim2.new(1,-24,0,12),
    UDim2.new(0,12,0,0)
)

-- Нижняя стенка, кроме зоны масштабирования
createDragWall(
    "DragBottom",
    UDim2.new(1,-42,0,12),
    UDim2.new(0,0,1,-12)
)

-- Заголовок тоже остаётся зоной перемещения
makeDraggable(DragArea,Main,nil)

local TabBar=Instance.new("Frame")
TabBar.Size=UDim2.new(0,112,1,-112)
TabBar.Position=UDim2.new(0,10,0,78)
TabBar.BackgroundTransparency=1
TabBar.BorderSizePixel=0
TabBar.ZIndex=3
TabBar.Parent=Main

local AccountButton=button(TabBar,"👤  АККАУНТ",UDim2.new(1,0,0,36),UDim2.new(0,0,0,0))
local ESPButton=button(TabBar,"◎  ESP",UDim2.new(1,0,0,36),UDim2.new(0,0,0,40))
local PlayerButton=button(TabBar,"♟  ИГРОК",UDim2.new(1,0,0,36),UDim2.new(0,0,0,80))
local TeleportButton=button(TabBar,"⌖  ТЕЛЕПОРТ",UDim2.new(1,0,0,36),UDim2.new(0,0,0,120))
local TelemetryButton=button(TabBar,"◉  ТЕЛЕМЕТРИЯ",UDim2.new(1,0,0,36),UDim2.new(0,0,0,160))
local GraphicsButton=button(TabBar,"▧  ГРАФИКА",UDim2.new(1,0,0,36),UDim2.new(0,0,0,200))
local RecorderButton=button(TabBar,"●  ЗАПИСЬ",UDim2.new(1,0,0,36),UDim2.new(0,0,0,240))

local function applyTabFont(tabButton)
tabButton.Font=Enum.Font.GothamSemibold
tabButton.TextSize=10
tabButton.TextScaled=false
tabButton.TextWrapped=false
tabButton.TextXAlignment=Enum.TextXAlignment.Center
end

applyTabFont(ESPButton)
applyTabFont(PlayerButton)
applyTabFont(TeleportButton)
applyTabFont(TelemetryButton)
applyTabFont(AccountButton)
applyTabFont(GraphicsButton)
applyTabFont(RecorderButton)

local Content=Instance.new("ScrollingFrame")
Content.Name="PageContent"
Content.Size=UDim2.new(1,-142,1,-88)
Content.Position=UDim2.new(0,132,0,78)
Content.BackgroundTransparency=1
Content.BorderSizePixel=0
Content.ClipsDescendants=true
Content.Active=true
Content.ScrollingEnabled=true
Content.ScrollingDirection=Enum.ScrollingDirection.Y
Content.ScrollBarThickness=4
Content.ScrollBarImageColor3=C.Green
Content.AutomaticCanvasSize=Enum.AutomaticSize.Y
Content.CanvasSize=UDim2.new(0,0,0,0)
Content.ZIndex=3
Content.Parent=Main

local CurrentTab="ESP"

local function clearPage()
for _,child in ipairs(Content:GetChildren()) do
child:Destroy()
end
end

local function updateTab()
ESPButton.BackgroundColor3=CurrentTab=="ESP" and C.Green or C.Panel2
ESPButton.TextColor3=CurrentTab=="ESP" and C.Black or C.White

PlayerButton.BackgroundColor3=CurrentTab=="Игрок" and C.Green or C.Panel2  
PlayerButton.TextColor3=CurrentTab=="Игрок" and C.Black or C.White  

TeleportButton.BackgroundColor3=CurrentTab=="Телепорт" and C.Green or C.Panel2  
TeleportButton.TextColor3=CurrentTab=="Телепорт" and C.Black or C.White  

TelemetryButton.BackgroundColor3=CurrentTab=="Телеметрия" and C.Green or C.Panel2  
TelemetryButton.TextColor3=CurrentTab=="Телеметрия" and C.Black or C.White

AccountButton.BackgroundColor3=CurrentTab=="Аккаунт" and C.Green or C.Panel2
AccountButton.TextColor3=CurrentTab=="Аккаунт" and C.Black or C.White
GraphicsButton.BackgroundColor3=CurrentTab=="Графика" and C.Green or C.Panel2
GraphicsButton.TextColor3=CurrentTab=="Графика" and C.Black or C.White
RecorderButton.BackgroundColor3=CurrentTab=="Запись" and C.Green or C.Panel2
RecorderButton.TextColor3=CurrentTab=="Запись" and C.Black or C.White

end

local function makeColumns(parent,leftScale)
local left=Instance.new("Frame")
left.Size=UDim2.new(leftScale or .5,-4,1,0)
left.BackgroundColor3=C.Panel
left.BackgroundTransparency=.28
left.BorderSizePixel=0
left.ZIndex=4
left.Parent=parent
corner(left,5)
stroke(left,C.Green,1)

local right=Instance.new("Frame")  
right.Size=UDim2.new(1-(leftScale or .5),-4,1,0)  
right.Position=UDim2.new(leftScale or .5,4,0,0)  
right.BackgroundColor3=C.Panel  
right.BackgroundTransparency=.28  
right.BorderSizePixel=0  
right.ZIndex=4  
right.Parent=parent  
corner(right,5)  
stroke(right,C.Green,1)  

for _,f in ipairs({left,right}) do  
    local l=Instance.new("UIListLayout")  
    l.Padding=UDim.new(0,3)  
    l.SortOrder=Enum.SortOrder.LayoutOrder  
    l.Parent=f  

    local pad=Instance.new("UIPadding")  
    pad.PaddingTop=UDim.new(0,4)  
    pad.PaddingBottom=UDim.new(0,4)  
    pad.PaddingLeft=UDim.new(0,4)  
    pad.PaddingRight=UDim.new(0,4)  
    pad.Parent=f  
end  

return left,right

end

local Resize=Instance.new("TextButton")
Resize.Name="ResizeCorner"
Resize.Size=UDim2.fromOffset(30,30)
Resize.Position=UDim2.new(1,-30,1,-30)
Resize.BackgroundColor3=C.Green
Resize.BackgroundTransparency=.12
Resize.Text="◢"
Resize.TextColor3=C.Black
Resize.TextSize=19
Resize.Font=Enum.Font.GothamBlack
Resize.Active=true
Resize.ZIndex=20
Resize.Parent=Main
corner(Resize,5)

local resizing,resizeInput,resizeStart,originalSize=false,nil,nil,nil

connect(Resize.InputBegan,function(input)
if input.UserInputType==Enum.UserInputType.Touch
or input.UserInputType==Enum.UserInputType.MouseButton1 then
resizing=true
resizeInput=input
resizeStart=input.Position
originalSize=Main.Size
end
end)

connect(UserInputService.InputChanged,function(input)
if resizing and (input.UserInputType==Enum.UserInputType.MouseMovement
or (input.UserInputType==Enum.UserInputType.Touch and input==resizeInput)) then
local d=input.Position-resizeStart
local s=math.max(Scale.Scale,.1)
Main.Size=UDim2.fromOffset(
math.clamp(originalSize.X.Offset+d.X/s,520,950),
math.clamp(originalSize.Y.Offset+d.Y/s,360,700)
)
end
end)

connect(UserInputService.InputEnded,function(input)
if input==resizeInput or input.UserInputType==Enum.UserInputType.MouseButton1 then
resizing=false
resizeInput=nil
end
end)

local function updateAutoScale()
local cam=Workspace.CurrentCamera
if not cam then return end

local v=cam.ViewportSize  
local fit=math.min(  
    IsMobile and .82 or .95,  
    (v.X-20)/Main.Size.X.Offset,  
    (v.Y-20)/Main.Size.Y.Offset  
)  

Scale.Scale=math.clamp(fit,IsMobile and .38 or .55,1.3)

end

updateAutoScale()

if Workspace.CurrentCamera then
connect(Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"),updateAutoScale)
end

connect(Main:GetPropertyChangedSignal("AbsoluteSize"),updateAutoScale)

local function addSection(txt,parent)
parent=parent or Content
local x=label(parent,"///  "..txt,UDim2.new(1,-6,0,19),UDim2.fromOffset(3,0),C.Green)
x.TextSize=12
return x
end

local function addToggle(txt,value,callback,parent,compact)
parent=parent or Content

local row=Instance.new("Frame")  
row.Size=compact and UDim2.new(1,0,0,29) or UDim2.new(1,-5,0,32)  
row.BackgroundColor3=C.Panel2  
row.BackgroundTransparency=.22  
row.BorderSizePixel=0  
row.ZIndex=4  
row.Parent=parent  
corner(row,4)  

local textLabel=label(  
    row,txt,  
    UDim2.new(1,compact and -42 or -90,1,0),  
    UDim2.fromOffset(compact and 5 or 10,0),  
    C.White  
)  

if compact then  
    textLabel.TextSize=11  
    textLabel.TextWrapped=true  
    textLabel.TextXAlignment=Enum.TextXAlignment.Center  
end  

local switch=Instance.new("TextButton")  
switch.Size=compact and UDim2.fromOffset(32,19) or UDim2.fromOffset(58,28)  
switch.Position=compact and UDim2.new(1,-36,.5,-9.5) or UDim2.new(1,-68,.5,-14)  
switch.BackgroundColor3=value and C.Green or C.Gray  
switch.BorderSizePixel=0  
switch.Text=""  
switch.Active=true  
switch.Selectable=true  
switch.AutoButtonColor=false  
switch.ZIndex=6  
switch.Parent=row  
corner(switch,20)  

local knob=Instance.new("Frame")  
knob.Size=compact and UDim2.fromOffset(15,15) or UDim2.fromOffset(22,22)  
knob.Position=compact  
    and (value and UDim2.new(1,-17,.5,-7.5) or UDim2.new(0,2,.5,-7.5))  
    or (value and UDim2.new(1,-25,.5,-11) or UDim2.new(0,3,.5,-11))  
knob.BackgroundColor3=C.Black  
knob.BorderSizePixel=0  
knob.ZIndex=7  
knob.Parent=switch  
corner(knob,20)  

local enabled=value  

local function refresh()  
    switch.BackgroundColor3=enabled and C.Green or C.Gray  
    knob.Position=compact  
        and (enabled and UDim2.new(1,-17,.5,-7.5) or UDim2.new(0,2,.5,-7.5))  
        or (enabled and UDim2.new(1,-25,.5,-11) or UDim2.new(0,3,.5,-11))  
end  

connect(switch.Activated,function()  
    if shuttingDown then return end  
    enabled=not enabled  
    refresh()  
    callback(enabled)  
    saveSettings()
end)  

return row

end

local function addSlider(txt,min,max,step,value,callback,parent)
parent=parent or Content

local row=Instance.new("Frame")  
row.Size=UDim2.new(1,-5,0,43)  
row.BackgroundColor3=C.Panel2  
row.BackgroundTransparency=.22  
row.BorderSizePixel=0  
row.ZIndex=4  
row.Parent=parent  
corner(row,4)  

local title=label(row,txt..": "..tostring(value),UDim2.new(1,-15,0,20),UDim2.fromOffset(8,1),C.White)  

local bar=Instance.new("TextButton")  
bar.Size=UDim2.new(1,-18,0,16)  
bar.Position=UDim2.new(0,9,0,24)  
bar.BackgroundTransparency=1  
bar.Text=""  
bar.Active=true  
bar.AutoButtonColor=false  
bar.ZIndex=5  
bar.Parent=row  

local track=Instance.new("Frame")  
track.Size=UDim2.new(1,0,0,8)  
track.Position=UDim2.new(0,0,.5,-4)  
track.BackgroundColor3=C.Black  
track.BorderSizePixel=0  
track.ZIndex=5  
track.Parent=bar  
corner(track,5)  

local fill=Instance.new("Frame")  
fill.Size=UDim2.new((value-min)/(max-min),0,1,0)  
fill.BackgroundColor3=C.Green  
fill.BorderSizePixel=0  
fill.ZIndex=6  
fill.Parent=track  
corner(fill,5)  

local knob=Instance.new("Frame")  
knob.Size=UDim2.fromOffset(15,15)  
knob.AnchorPoint=Vector2.new(.5,.5)  
knob.Position=UDim2.new((value-min)/(max-min),0,.5,0)  
knob.BackgroundColor3=C.Black  
knob.BorderSizePixel=0  
knob.ZIndex=7  
knob.Parent=track  
corner(knob,10)  
stroke(knob,C.Green,2)  

local activeInput,dragging  

local function setX(x)  
    if track.AbsoluteSize.X<=0 then return end  

    local pct=math.clamp((x-track.AbsolutePosition.X)/track.AbsoluteSize.X,0,1)  
    local n=math.clamp(math.floor((min+(max-min)*pct)/step+.5)*step,min,max)  
    local a=(n-min)/(max-min)  

    fill.Size=UDim2.new(a,0,1,0)  
    knob.Position=UDim2.new(a,0,.5,0)  
    title.Text=txt..": "..tostring(n)  
    callback(n)  
end  

connect(bar.InputBegan,function(input)  
    if input.UserInputType==Enum.UserInputType.Touch  
    or input.UserInputType==Enum.UserInputType.MouseButton1 then  
        dragging=true  
        activeInput=input  
        setX(input.Position.X)  
    end  
end)  

connect(UserInputService.InputChanged,function(input)  
    if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement  
    or (input.UserInputType==Enum.UserInputType.Touch and input==activeInput)) then  
        setX(input.Position.X)  
    end  
end)  

connect(UserInputService.InputEnded,function(input)  
    if input==activeInput or input.UserInputType==Enum.UserInputType.MouseButton1 then  
        dragging=false  
        activeInput=nil  
        saveSettings()
    end  
end)  

return row

end

local function addAction(txt,callback,parent)
parent=parent or Content
local b=button(parent,txt,UDim2.new(1,-5,0,38),UDim2.new())

connect(b.Activated,function()  
    if not shuttingDown then callback() end  
end)  

return b

end

--========================================================
-- ESP
--========================================================

local ESPFolder=Instance.new("Folder")
ESPFolder.Name="_WS_ESP"
ESPFolder.Parent=Workspace.CurrentCamera or Workspace

local tracked={}
local scanBusy=false
local nextId=0

local COLORS={
Player=Color3.fromRGB(0,190,255),
NPC=Color3.fromRGB(255,170,0),
Vehicle=Color3.fromRGB(0,255,150),
Prompt=Color3.fromRGB(255,230,0),
Interior=Color3.fromRGB(190,120,255),
Object=Color3.fromRGB(255,255,255),
}

local function getRoot(inst)
if not inst then return nil end
if inst:IsA("BasePart") then return inst end

if inst:IsA("Model") then  
    return inst:FindFirstChild("HumanoidRootPart")  
        or inst.PrimaryPart  
        or inst:FindFirstChildWhichIsA("BasePart",true)  
end  

return inst:FindFirstAncestorWhichIsA("BasePart")

end

local function getModel(inst)
if not inst then return nil end
if inst:IsA("Model") then return inst end
return inst:FindFirstAncestorWhichIsA("Model")
end

local function getHumanoid(inst)
local m=getModel(inst)
return m and m:FindFirstChildWhichIsA("Humanoid",true)
end

local function getDistance(root)
local ch=LocalPlayer.Character
local my=ch and ch:FindFirstChild("HumanoidRootPart")
if not my or not root then return nil end
return (my.Position-root.Position).Magnitude
end

local function getHealthText(inst)
local hum=getHumanoid(inst)

if hum then  
    return string.format(  
        "HP: %d/%d",  
        math.floor(hum.Health+.5),  
        math.floor(hum.MaxHealth+.5)  
    )  
end  

local target=getModel(inst) or inst  
local found={}  

for _,key in ipairs({"Health","HP","health","hp","CurrentHealth","MaxHealth"}) do  
    local v=target:GetAttribute(key)  
    if typeof(v)=="number" then  
        table.insert(found,key..": "..tostring(v))  
    end  
end  

return #found>0 and table.concat(found," | ") or nil

end

local function buildText(rec)
local inst=rec.instance
if not inst or not inst.Parent then return "" end

local lines={rec.title}  

if Settings.ShowHealth then  
    local hp=getHealthText(inst)  
    if hp then table.insert(lines,hp) end  
end  

if Settings.ShowIds then  
    if rec.userId then  
        table.insert(lines,"UserId: "..tostring(rec.userId))  
    else  
        local id=inst:GetAttribute("Id")  
            or inst:GetAttribute("ID")  
            or inst:GetAttribute("ObjectId")  

        if id~=nil then table.insert(lines,"ID: "..tostring(id)) end  
    end  
end  

if Settings.ShowDistance then  
    local d=getDistance(rec.root)  
    if d then  
        table.insert(lines,"Дистанция: "..math.floor(d+.5).." м")  
    end  
end  

if Settings.ShowPaths then  
    table.insert(lines,inst:GetFullName())  
    table.insert(lines,"Класс: "..inst.ClassName)  

    local attrs={}  
    for k,v in pairs((getModel(inst) or inst):GetAttributes()) do  
        table.insert(attrs,tostring(k).."="..tostring(v))  
    end  

    if #attrs>0 then  
        table.insert(lines,"Атрибуты: "..table.concat(attrs,", "))  
    end  
end  

return table.concat(lines,"\n")

end

local function removeRecord(inst)
local rec=tracked[inst]

if rec then  
    if rec.container then rec.container:Destroy() end  
    tracked[inst]=nil  
end

end

local function addRecord(inst,category,title,userId)
if not inst or not inst.Parent or tracked[inst] then return end

local root=getRoot(inst)  
if not root then return end  

local d=getDistance(root)  
if d and d>Settings.MaxDistance then return end  

nextId+=1  

local container=Instance.new("Folder")  
container.Name="WS_ESP_"..nextId  
container.Parent=ESPFolder  

if Settings.ShowBoxes then  
    local h=Instance.new("Highlight")  
    h.Adornee=getModel(inst) or inst  
    h.FillColor=COLORS[category] or COLORS.Object  
    h.OutlineColor=COLORS[category] or COLORS.Object  
    h.FillTransparency=.78  
    h.OutlineTransparency=.05  
    h.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop  
    h.Parent=container  
end  

local billboard=Instance.new("BillboardGui")  
billboard.Adornee=root  
billboard.Size=UDim2.fromOffset(260,100)  
billboard.StudsOffset=Vector3.new(0,3,0)  
billboard.AlwaysOnTop=true  
billboard.MaxDistance=Settings.MaxDistance  
billboard.Parent=container  

local text=Instance.new("TextLabel")  
text.BackgroundTransparency=1  
text.BorderSizePixel=0  
text.Size=UDim2.fromScale(1,1)  
text.Font=Enum.Font.Code  
text.TextSize=13  
text.TextColor3=COLORS[category] or COLORS.Object  
text.TextStrokeTransparency=0  
text.TextStrokeColor3=Color3.new(0,0,0)  
text.TextWrapped=true  
text.Parent=billboard  

local rec={  
    instance=inst,  
    root=root,  
    category=category,  
    title=title or inst.Name,  
    userId=userId,  
    container=container,  
    label=text  
}  

tracked[inst]=rec  
text.Text=buildText(rec)

end

local function clearCategory(category)
for inst,rec in pairs(tracked) do
if rec.category==category then
removeRecord(inst)
end
end
end

local function playerScan()
clearCategory("Player")

if not Settings.Players or shuttingDown then return end  

for _,plr in ipairs(Players:GetPlayers()) do  
    if plr~=LocalPlayer and plr.Character then  
        addRecord(  
            plr.Character,  
            "Player",  
            plr.DisplayName.." ("..plr.Name..")",  
            plr.UserId  
        )  
    end  
end

end

local function isPlayerCharacter(model)
for _,plr in ipairs(Players:GetPlayers()) do
if plr.Character==model then return true end
end
return false
end

local function looksLikeVehicle(model)
local n=string.lower(model.Name)

for _,word in ipairs({  
    "car","truck","boat","ship","vehicle","plane",  
    "helicopter","лод","маш","кораб","транспорт"  
}) do  
    if string.find(n,word) then return true end  
end  

return model:FindFirstChildWhichIsA("VehicleSeat",true)~=nil

end

local function worldScan()
if scanBusy or shuttingDown then return end
scanBusy=true

local ok,err=pcall(function()  
    for _,cat in ipairs({"NPC","Vehicle","Prompt","Interior","Object"}) do  
        clearCategory(cat)  
    end  

    local count=0  

    for _,inst in ipairs(Workspace:GetDescendants()) do  
        if count>=350 then break end  

        if inst~=LocalPlayer.Character then  
            if Settings.Prompts and inst:IsA("ProximityPrompt") then  
                local host=inst.Parent  

                if host and (host:IsA("Attachment") or host:IsA("BasePart")) then  
                    addRecord(  
                        host,  
                        "Prompt",  
                        "ПРОМТ: "..inst.ActionText.."\nОбъект: "..inst.ObjectText  
                    )  
                    count+=1  
                end  
            end  

            if inst:IsA("Model") then  
                if Settings.NPCs  
                and inst:FindFirstChildWhichIsA("Humanoid",true)  
                and not isPlayerCharacter(inst) then  
                    addRecord(inst,"NPC","NPC: "..inst.Name)  
                    count+=1  

                elseif Settings.Vehicles and looksLikeVehicle(inst) then  
                    addRecord(inst,"Vehicle","ТРАНСПОРТ: "..inst.Name)  
                    count+=1  

                elseif Settings.Interior then  
                    local n=string.lower(inst.Name)  

                    for _,word in ipairs({  
                        "door","chair","table","bed","window","furn",  
                        "двер","стол","стул","меб","окно"  
                    }) do  
                        if string.find(n,word) then  
                            addRecord(inst,"Interior","ИНТЕРЬЕР: "..inst.Name)  
                            count+=1  
                            break  
                        end  
                    end  
                end  

            elseif Settings.Objects and inst:IsA("BasePart") and inst.Parent==Workspace then  
                addRecord(inst,"Object","ОБЪЕКТ: "..inst.Name)  
                count+=1  
            end  
        end  
    end  
end)  

scanBusy=false  

if not ok then  
    warn("[WS] Scan error: "..tostring(err))  
end

end

local function refreshAll()
if shuttingDown then return end
playerScan()
worldScan()
end

local function setOption(key,value,category)
Settings[key]=value
if category then clearCategory(category) end
refreshAll()
end

--========================================================
-- РУЧНАЯ СЕТКА
--========================================================

local function makeGrid(parent,columns,cellHeight,cellGap)
columns=columns or 3
cellHeight=cellHeight or 34
cellGap=cellGap or 5

local frame=Instance.new("Frame")  
frame.Size=UDim2.new(1,-5,0,0)  
frame.BackgroundTransparency=1  
frame.ClipsDescendants=false  
frame.Parent=parent  

local items={}  

local function updateGrid()  
    local count=#items  
    local rows=math.ceil(count/columns)  

    for index,child in ipairs(items) do  
        if child and child.Parent==frame then  
            local zeroIndex=index-1  
            local column=zeroIndex%columns  
            local row=math.floor(zeroIndex/columns)  

            child.AnchorPoint=Vector2.new(0,0)  
            child.Size=UDim2.new(1/columns,-cellGap,0,cellHeight)  
            child.Position=UDim2.new(  
                column/columns,  
                column==0 and 0 or cellGap/2,  
                0,  
                row*(cellHeight+cellGap)  
            )  
        end  
    end  

    frame.Size=UDim2.new(  
        1,-5,0,  
        rows>0 and (rows*cellHeight+(rows-1)*cellGap) or 0  
    )  
end  

frame.ChildAdded:Connect(function(child)  
    if not child:IsA("GuiObject") then return end  
    table.insert(items,child)  
    updateGrid()  
end)  

frame.ChildRemoved:Connect(function(child)  
    for i,item in ipairs(items) do  
        if item==child then  
            table.remove(items,i)  
            break  
        end  
    end  
    updateGrid()  
end)  

return frame

end

local function buildESPPage()
clearPage()

local layout=Instance.new("UIListLayout")  
layout.Padding=UDim.new(0,4)  
layout.SortOrder=Enum.SortOrder.LayoutOrder  
layout.Parent=Content  

local pad=Instance.new("UIPadding")  
pad.PaddingTop=UDim.new(0,3)  
pad.PaddingLeft=UDim.new(0,5)  
pad.PaddingRight=UDim.new(0,5)  
pad.Parent=Content  

addSection("КАТЕГОРИИ ESP",Content)  

local categories=makeGrid(Content,3,34,5)  

addToggle("ESP игроков",Settings.Players,function(v)  
    setOption("Players",v,"Player")  
end,categories,true)  

addToggle("ESP интерьера",Settings.Interior,function(v)  
    setOption("Interior",v,"Interior")  
end,categories,true)  

addToggle("ESP транспорта",Settings.Vehicles,function(v)  
    setOption("Vehicles",v,"Vehicle")  
end,categories,true)  

addToggle("ESP NPC",Settings.NPCs,function(v)  
    setOption("NPCs",v,"NPC")  
end,categories,true)  

addToggle("ESP объектов",Settings.Objects,function(v)  
    setOption("Objects",v,"Object")  
end,categories,true)  

addToggle("ESP ProximityPrompt",Settings.Prompts,function(v)  
    setOption("Prompts",v,"Prompt")  
end,categories,true)  

addSection("ЧТО ОТОБРАЖАТЬ",Content)  

local display=makeGrid(Content,3,34,4)  

addToggle("Подсветка",Settings.ShowBoxes,function(v)  
    Settings.ShowBoxes=v  
    refreshAll()  
end,display,true)  

addToggle("HP",Settings.ShowHealth,function(v)  
    Settings.ShowHealth=v  
end,display,true)  

addToggle("ID",Settings.ShowIds,function(v)  
    Settings.ShowIds=v  
end,display,true)  

addToggle("Расстояние",Settings.ShowDistance,function(v)  
    Settings.ShowDistance=v  
end,display,true)  

addToggle("Пути и атрибуты",Settings.ShowPaths,function(v)  
    Settings.ShowPaths=v  
end,display,true)  

addSection("СКАНИРОВАНИЕ",Content)  

addSlider("Максимальная дистанция (м)",100,5000,100,Settings.MaxDistance,function(v)  
    Settings.MaxDistance=v  
    refreshAll()  
end,Content)  

addSlider("Интервал обновления (сек)",1,10,1,Settings.ScanInterval,function(v)  
    Settings.ScanInterval=v  
end,Content)  

local actions=Instance.new("Frame")  
actions.Size=UDim2.new(1,-5,0,36)  
actions.BackgroundTransparency=1  
actions.Parent=Content  

local refreshButton=addAction("⟳  ОБНОВИТЬ ESP",refreshAll,actions)  
refreshButton.Size=UDim2.new(.5,-3,1,0)  
refreshButton.TextSize=12  

local clearButton=addAction("▤  ОЧИСТИТЬ ESP",function()  
    for inst in pairs(tracked) do  
        removeRecord(inst)  
    end  
end,actions)  

clearButton.Size=UDim2.new(.5,-3,1,0)  
clearButton.Position=UDim2.new(.5,3,0,0)  
clearButton.TextSize=12

end

--========================================================
-- ИГРОК / ПЕРЕДВИЖЕНИЕ
--========================================================

local flyVelocity,flyGyro,flyConnection
local originalWalkSpeed=16
local originalJumpPower=50
local originalUseJumpPower=true
local noclipOriginal={}
local noclipConnection
local mobileUp,mobileDown=false,false

local function getCharacter()
return LocalPlayer.Character
end

local function getHumanoid()
local ch=getCharacter()
return ch and ch:FindFirstChildOfClass("Humanoid")
end

local function getRootPart()
local ch=getCharacter()
return ch and ch:FindFirstChild("HumanoidRootPart")
end

local FlightGui=Instance.new("ScreenGui")
FlightGui.Name="WS_FlightControls"
FlightGui.ResetOnSpawn=false
FlightGui.IgnoreGuiInset=true
FlightGui.DisplayOrder=1000
FlightGui.Enabled=false
FlightGui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
FlightGui.Parent=PlayerGui

local function makeFlightButton(name,txt,pos)
local b=Instance.new("TextButton")
b.Name=name
b.Size=UDim2.fromOffset(62,62)
b.Position=pos
b.BackgroundColor3=C.Black
b.BackgroundTransparency=.12
b.BorderSizePixel=0
b.Text=txt
b.TextColor3=C.Green
b.TextSize=27
b.Font=Enum.Font.GothamBlack
b.Active=true
b.Selectable=true
b.ZIndex=10
b.Parent=FlightGui
corner(b,40)
stroke(b,C.Green,2)
return b
end

local UpButton=makeFlightButton("FlightUp","▲",UDim2.new(1,-85,.52,-70))
local DownButton=makeFlightButton("FlightDown","▼",UDim2.new(1,-85,.52,4))

local function bindHold(b,setter)
connect(b.InputBegan,function(input)
if input.UserInputType==Enum.UserInputType.Touch
or input.UserInputType==Enum.UserInputType.MouseButton1 then
setter(true)
end
end)

connect(b.InputEnded,function(input)  
    if input.UserInputType==Enum.UserInputType.Touch  
    or input.UserInputType==Enum.UserInputType.MouseButton1 then  
        setter(false)  
    end  
end)

end

bindHold(UpButton,function(v) mobileUp=v end)
bindHold(DownButton,function(v) mobileDown=v end)

connect(UserInputService.WindowFocusReleased,function()
mobileUp=false
mobileDown=false
end)

local keyUp,keyDown=false,false

connect(UserInputService.InputBegan,function(input,processed)
if processed or IsMobile or shuttingDown then return end
if input.KeyCode==Enum.KeyCode.Space then keyUp=true end
if input.KeyCode==Enum.KeyCode.LeftControl
or input.KeyCode==Enum.KeyCode.RightControl then keyDown=true end
end)

connect(UserInputService.InputEnded,function(input)
if IsMobile then return end
if input.KeyCode==Enum.KeyCode.Space then keyUp=false end
if input.KeyCode==Enum.KeyCode.LeftControl
or input.KeyCode==Enum.KeyCode.RightControl then keyDown=false end
end)

local function applySprint()
local hum=getHumanoid()
if hum then
hum.WalkSpeed=PlayerSettings.Sprint and PlayerSettings.SprintSpeed or originalWalkSpeed
end
end

local function setSprint(state)
PlayerSettings.Sprint=state
local hum=getHumanoid()
if not hum then return end

if state then  
    originalWalkSpeed=hum.WalkSpeed  
    hum.WalkSpeed=PlayerSettings.SprintSpeed  
else  
    hum.WalkSpeed=originalWalkSpeed  
end

end

local function applyJump()
local hum=getHumanoid()
if not hum then return end

if PlayerSettings.Jump then  
    hum.UseJumpPower=true  
    hum.JumpPower=PlayerSettings.JumpPower  
else  
    hum.UseJumpPower=originalUseJumpPower  
    hum.JumpPower=originalJumpPower  
end

end

local function setJump(state)
PlayerSettings.Jump=state
local hum=getHumanoid()
if not hum then return end

if state then  
    originalJumpPower=hum.JumpPower  
    originalUseJumpPower=hum.UseJumpPower  
    hum.UseJumpPower=true  
    hum.JumpPower=PlayerSettings.JumpPower  
else  
    hum.UseJumpPower=originalUseJumpPower  
    hum.JumpPower=originalJumpPower  
end

end

local function stopFly()
PlayerSettings.Fly=false
mobileUp=false
mobileDown=false
keyUp=false
keyDown=false

if FlightGui and FlightGui.Parent then  
    FlightGui.Enabled=false  
end  

if flyConnection then  
    flyConnection:Disconnect()  
    flyConnection=nil  
end  

if flyVelocity then  
    flyVelocity:Destroy()  
    flyVelocity=nil  
end  

if flyGyro then  
    flyGyro:Destroy()  
    flyGyro=nil  
end  

local hum=getHumanoid()  
if hum then  
    hum.PlatformStand=false  
    hum:ChangeState(Enum.HumanoidStateType.GettingUp)  
end

end

local function startFly()
local hum,root=getHumanoid(),getRootPart()
if not hum or not root then return end

stopFly()  
PlayerSettings.Fly=true  
FlightGui.Enabled=IsMobile  
hum.PlatformStand=true  

flyVelocity=Instance.new("BodyVelocity")  
flyVelocity.Name="WS_FlyVelocity"  
flyVelocity.MaxForce=Vector3.new(1e9,1e9,1e9)  
flyVelocity.P=10000  
flyVelocity.Velocity=Vector3.zero  
flyVelocity.Parent=root  

flyGyro=Instance.new("BodyGyro")  
flyGyro.Name="WS_FlyGyro"  
flyGyro.MaxTorque=Vector3.new(1e9,1e9,1e9)  
flyGyro.P=10000  
flyGyro.CFrame=Workspace.CurrentCamera.CFrame  
flyGyro.Parent=root  

flyConnection=RunService.Heartbeat:Connect(function()  
    if shuttingDown or not PlayerSettings.Fly then return end  

    local r,h=getRootPart(),getHumanoid()  
    if not r or not h or not flyVelocity or not flyGyro then  
        stopFly()  
        return  
    end  

    local cam=Workspace.CurrentCamera  
    if not cam then return end  

    flyGyro.CFrame=cam.CFrame  

    local velocity=h.MoveDirection*PlayerSettings.FlySpeed  
    local vertical=((IsMobile and mobileUp or keyUp) and 1 or 0)  
        -((IsMobile and mobileDown or keyDown) and 1 or 0)  

    velocity+=Vector3.new(0,vertical*PlayerSettings.FlySpeed,0)  
    flyVelocity.Velocity=velocity  
end)

end

local function setFly(state)
if state then startFly() else stopFly() end
end

local function restoreNoclip()
for part,old in pairs(noclipOriginal) do
if part and part.Parent then
part.CanCollide=old
end
end
table.clear(noclipOriginal)
end

local function stopNoclip()
PlayerSettings.Noclip=false

if noclipConnection then  
    noclipConnection:Disconnect()  
    noclipConnection=nil  
end  

restoreNoclip()

end

local function startNoclip()
stopNoclip()
PlayerSettings.Noclip=true

noclipConnection=RunService.Stepped:Connect(function()  
    if not PlayerSettings.Noclip or shuttingDown then return end  

    local ch=getCharacter()  
    if not ch then return end  

    for _,part in ipairs(ch:GetDescendants()) do  
        if part:IsA("BasePart") then  
            if noclipOriginal[part]==nil then  
                noclipOriginal[part]=part.CanCollide  
            end  
            part.CanCollide=false  
        end  
    end  
end)

end

local function setNoclip(state)
if state then startNoclip() else stopNoclip() end
end

local playerGrid

local function makePlayerCard(title,enabled,toggleCallback,sliderTitle,minValue,maxValue,stepValue,currentValue,sliderCallback)
local card=Instance.new("Frame")
card.Size=UDim2.new(1,0,0,86)
card.BackgroundColor3=C.Panel2
card.BorderSizePixel=0
card.ZIndex=4
card.Parent=playerGrid
corner(card,5)
stroke(card,C.Gray,1)

local toggle=addToggle(title,enabled,toggleCallback,card,true)  
toggle.Position=UDim2.new(0,3,0,3)  
toggle.Size=UDim2.new(1,-6,0,30)  

local slider  

if sliderTitle then  
    slider=addSlider(  
        sliderTitle,minValue,maxValue,stepValue,  
        currentValue,sliderCallback,card  
    )  
    slider.Position=UDim2.new(0,3,0,37)  
    slider.Size=UDim2.new(1,-6,0,45)  
end  

return card,slider

end

local function buildPlayerPage()
clearPage()

local layout=Instance.new("UIListLayout")  
layout.Padding=UDim.new(0,4)  
layout.SortOrder=Enum.SortOrder.LayoutOrder  
layout.Parent=Content  

local pad=Instance.new("UIPadding")  
pad.PaddingTop=UDim.new(0,3)  
pad.PaddingLeft=UDim.new(0,5)  
pad.PaddingRight=UDim.new(0,5)  
pad.Parent=Content  

addSection("ПЕРЕДВИЖЕНИЕ",Content)  

playerGrid=makeGrid(Content,3,86,4)  

local flySlider  

local _,fs=makePlayerCard(  
    "ПОЛЁТ",  
    PlayerSettings.Fly,  
    function(v)  
        setFly(v)  
        if flySlider then flySlider.Visible=v end  
    end,  
    "СКОРОСТЬ ПОЛЁТА",10,250,5,PlayerSettings.FlySpeed,  
    function(v)  
        PlayerSettings.FlySpeed=v  
    end  
)  

flySlider=fs  
flySlider.Visible=PlayerSettings.Fly  

local sprintSlider  

local _,ss=makePlayerCard(  
    "БЕГ",  
    PlayerSettings.Sprint,  
    function(v)  
        setSprint(v)  
        if sprintSlider then sprintSlider.Visible=v end  
    end,  
    "СКОРОСТЬ БЕГА",16,200,1,PlayerSettings.SprintSpeed,  
    function(v)  
        PlayerSettings.SprintSpeed=v  
        if PlayerSettings.Sprint then applySprint() end  
    end  
)  

sprintSlider=ss  
sprintSlider.Visible=PlayerSettings.Sprint  

local jumpSlider  

local _,js=makePlayerCard(  
    "ПРЫЖОК",  
    PlayerSettings.Jump,  
    function(v)  
        setJump(v)  
        if jumpSlider then jumpSlider.Visible=v end  
    end,  
    "ВЫСОТА ПРЫЖКА",25,250,5,PlayerSettings.JumpPower,  
    function(v)  
        PlayerSettings.JumpPower=v  
        if PlayerSettings.Jump then applyJump() end  
    end  
)  

jumpSlider=js  
jumpSlider.Visible=PlayerSettings.Jump  

addSection("ПРОХОЖДЕНИЕ СКВОЗЬ ОБЪЕКТЫ",Content)  

local extra=makeGrid(Content,3,34,4)  

addToggle("Noclip",PlayerSettings.Noclip,function(v)  
    setNoclip(v)  
end,extra,true)  

if IsMobile then  
    local hint=label(  
        Content,  
        "Удерживай ▲ / ▼ для движения вверх и вниз.",  
        UDim2.new(1,-8,0,32),  
        UDim2.fromOffset(4,0),  
        C.White  
    )  
    hint.TextSize=11  
    hint.TextWrapped=true  
else  
    local hint=label(  
        Content,  
        "WASD — направление   |   Space — вверх   |   Ctrl — вниз",  
        UDim2.new(1,-8,0,28),  
        UDim2.fromOffset(4,0),  
        C.White  
    )  
    hint.TextSize=11  
    hint.TextWrapped=true  
end

end

--========================================================
-- ТЕЛЕПОРТ
--========================================================

local function buildTeleportPage()
clearPage()

Content.CanvasPosition = Vector2.zero  

local layout=Instance.new("UIListLayout")  
layout.Padding=UDim.new(0,6)  
layout.SortOrder=Enum.SortOrder.LayoutOrder  
layout.Parent=Content  

local pad=Instance.new("UIPadding")  
pad.PaddingTop=UDim.new(0,5)  
pad.PaddingLeft=UDim.new(0,5)  
pad.PaddingRight=UDim.new(0,5)  
pad.PaddingBottom=UDim.new(0,8)  
pad.Parent=Content  

addSection("ТЕКУЩАЯ ИГРА",Content)  

local gamePanel=Instance.new("Frame")  
gamePanel.Size=UDim2.new(1,-5,0,48)  
gamePanel.BackgroundColor3=C.Panel2  
gamePanel.BackgroundTransparency=.15  
gamePanel.BorderSizePixel=0  
gamePanel.ZIndex=4  
gamePanel.Parent=Content  
corner(gamePanel,5)  
stroke(gamePanel,C.Green,1)  

local gameLabel=label(  
    gamePanel,  
    "ИГРА: "..GameName,  
    UDim2.new(1,-14,0,23),  
    UDim2.fromOffset(8,3),  
    C.Green  
)  
gameLabel.TextSize=13  
gameLabel.TextTruncate=Enum.TextTruncate.AtEnd  

local placeLabel=label(  
    gamePanel,  
    "ID игры: "..tostring(PlaceId),  
    UDim2.new(1,-14,0,17),  
    UDim2.fromOffset(8,27),  
    C.White  
)  
placeLabel.TextSize=10  

addSection("ОТОБРАЖЕНИЕ",Content)  

addToggle("Координаты",CoordinatesEnabled,function(v)  
    CoordinatesEnabled=v  
    updateHUDVisibility()  
end,Content)  

addSection("СОХРАНИТЬ НОВУЮ ТОЧКУ",Content)  

local nameBox=Instance.new("TextBox")  
nameBox.Size=UDim2.new(1,-5,0,38)  
nameBox.BackgroundColor3=C.Panel2  
nameBox.BorderSizePixel=0  
nameBox.Text=""  
nameBox.PlaceholderText="Введи название места..."  
nameBox.PlaceholderColor3=C.Gray  
nameBox.TextColor3=C.White  
nameBox.TextSize=13  
nameBox.Font=Enum.Font.Gotham  
nameBox.ClearTextOnFocus=false  
nameBox.ZIndex=5  
nameBox.Parent=Content  
corner(nameBox,5)  
stroke(nameBox,C.Green,1)  

local saveButton=button(  
    Content,  
    "СОХРАНИТЬ ТОЧКУ",  
    UDim2.new(1,-5,0,36),  
    UDim2.new()  
)  
saveButton.TextSize=12  

local status=label(  
    Content,  
    FileAPI and "Автосохранение включено." or "Автосохранение недоступно — точки сохраняются до выхода.",  
    UDim2.new(1,-8,0,25),  
    UDim2.fromOffset(3,0),  
    FileAPI and C.Green or Color3.fromRGB(255,190,80)  
)  
status.TextSize=10  
status.TextWrapped=true  

local function renderWaypointList()  
    local old=Content:FindFirstChild("WaypointList")  
    if old then old:Destroy() end  

    local list=Instance.new("Frame")  
    list.Name="WaypointList"  
    list.Size=UDim2.new(1,-5,0,0)  
    list.BackgroundTransparency=1  
    list.AutomaticSize=Enum.AutomaticSize.Y  
    list.ZIndex=4  
    list.Parent=Content  

    local listLayout=Instance.new("UIListLayout")  
    listLayout.Padding=UDim.new(0,5)  
    listLayout.SortOrder=Enum.SortOrder.LayoutOrder  
    listLayout.Parent=list  

    if #Waypoints==0 then  
        local empty=label(  
            list,  
            "Сохранённых точек пока нет.",  
            UDim2.new(1,-5,0,30),  
            UDim2.fromOffset(3,0),  
            C.Gray  
        )  
        empty.TextSize=12  
        empty.TextXAlignment=Enum.TextXAlignment.Center  
        return  
    end  

    for index, waypoint in ipairs(Waypoints) do  
        local row=Instance.new("Frame")  
        row.Name="Waypoint_"..index  
        row.Size=UDim2.new(1,0,0,57)  
        row.BackgroundColor3=C.Panel2  
        row.BackgroundTransparency=.12  
        row.BorderSizePixel=0  
        row.ZIndex=4  
        row.LayoutOrder=index  
        row.Parent=list  
        corner(row,5)  
        stroke(row,C.GreenDark,1)  

        local coords="Координаты недоступны"  
        if type(waypoint.cframe)=="table" then  
            local cfOk,cf=pcall(function()  
                return CFrame.new(table.unpack(waypoint.cframe))  
            end)  
            if cfOk then  
                coords=getWaypointCoordinates(cf)  
            end  
        end  

        local coordinateLabel=label(  
            row,  
            coords,  
            UDim2.new(1,-52,0,17),  
            UDim2.fromOffset(8,2),  
            C.Green  
        )  
        coordinateLabel.TextSize=9  
        coordinateLabel.Font=Enum.Font.Code  
        coordinateLabel.TextTruncate=Enum.TextTruncate.AtEnd  

        local pointButton=Instance.new("TextButton")  
        pointButton.Size=UDim2.new(1,-52,0,32)  
        pointButton.Position=UDim2.fromOffset(4,21)  
        pointButton.BackgroundColor3=C.Black  
        pointButton.BackgroundTransparency=.18  
        pointButton.BorderSizePixel=0  
        pointButton.Text=tostring(waypoint.name or ("Точка "..index))  
        pointButton.TextColor3=C.White  
        pointButton.TextSize=13  
        pointButton.Font=Enum.Font.GothamBold  
        pointButton.TextXAlignment=Enum.TextXAlignment.Left  
        pointButton.TextTruncate=Enum.TextTruncate.AtEnd  
        pointButton.AutoButtonColor=true  
        pointButton.Active=true  
        pointButton.Selectable=true  
        pointButton.ZIndex=6  
        pointButton.Parent=row  
        corner(pointButton,4)  

        connect(pointButton.Activated,function()  
            if not shuttingDown then  
                teleportToWaypoint(index)  
            end  
        end)  

        local deleteButton=button(  
            row,  
            "×",  
            UDim2.fromOffset(34,34),  
            UDim2.new(1,-40,0,12)  
        )  
        deleteButton.TextSize=22  
        deleteButton.TextColor3=Color3.fromRGB(255,100,100)  
        deleteButton.ZIndex=8  

        connect(deleteButton.Activated,function()  
            if shuttingDown then return end  
            deleteWaypoint(index)  
            buildTeleportPage()  
        end)  
    end  
end  

connect(saveButton.Activated,function()  
    if shuttingDown then return end  

    local ok,message=saveCurrentWaypoint(nameBox.Text)  

    if ok then  
        nameBox.Text=""  
        status.Text="Точка сохранена."  
        status.TextColor3=C.Green  
        buildTeleportPage()  
    else  
        status.Text=message or "Не удалось сохранить точку."  
        status.TextColor3=Color3.fromRGB(255,100,100)  
    end  
end)  

addSection("СОХРАНЁННЫЕ ТОЧКИ",Content)  
renderWaypointList()

end

--========================================================
-- FPS BOOST (агрессивный, для слабых телефонов)
--========================================================

local FPSBoostOriginals = nil
local FPSBoostModified = {} -- сюда сохраняем изменённые объекты, чтобы вернуть

local function captureFPSBoostOriginals()
    if FPSBoostOriginals then return end
    local lighting = game:GetService("Lighting")
    FPSBoostOriginals = {
        GlobalShadows = lighting.GlobalShadows,
        FogEnd = lighting.FogEnd,
        FogStart = lighting.FogStart,
        Brightness = lighting.Brightness,
        Ambient = lighting.Ambient,
        OutdoorAmbient = lighting.OutdoorAmbient,
        Technology = lighting.Technology,
        Effects = {},
    }
    for _, effect in ipairs(lighting:GetChildren()) do
        if effect:IsA("PostEffect") then
            FPSBoostOriginals.Effects[effect] = effect.Enabled
        elseif effect:IsA("Atmosphere") then
            FPSBoostOriginals.Effects[effect] = {
                Density = effect.Density,
                Haze = effect.Haze,
                Glare = effect.Glare,
                Offset = effect.Offset,
            }
        end
    end
    pcall(function()
        FPSBoostOriginals.QualityLevel = settings().Rendering.QualityLevel
    end)
end

local function saveModified(obj, data)
    if not FPSBoostModified[obj] then
        FPSBoostModified[obj] = data
    end
end

local function restoreFPSBoost()
    -- Восстанавливаем освещение
    if FPSBoostOriginals then
        local lighting = game:GetService("Lighting")
        local o = FPSBoostOriginals
        pcall(function()
            lighting.GlobalShadows = o.GlobalShadows
            lighting.FogEnd = o.FogEnd
            lighting.FogStart = o.FogStart
            lighting.Brightness = o.Brightness
            lighting.Ambient = o.Ambient
            lighting.OutdoorAmbient = o.OutdoorAmbient
            if o.Technology then
                lighting.Technology = o.Technology
            end
            for effect, data in pairs(o.Effects) do
                if effect and effect.Parent then
                    if type(data) == "table" then
                        for k, v in pairs(data) do
                            pcall(function() effect[k] = v end)
                        end
                    else
                        pcall(function() effect.Enabled = data end)
                    end
                end
            end
            if o.QualityLevel ~= nil then
                settings().Rendering.QualityLevel = o.QualityLevel
            end
        end)
    end

    -- Восстанавливаем все изменённые объекты (текстуры, частицы и т.д.)
    for obj, data in pairs(FPSBoostModified) do
        if obj and obj.Parent then
            pcall(function()
                if data.TextureID ~= nil then
                    obj.TextureID = data.TextureID
                end
                if data.TextureId ~= nil then
                    obj.TextureId = data.TextureId
                end
                if data.RenderFidelity ~= nil then
                    obj.RenderFidelity = data.RenderFidelity
                end
                if data.Transparency ~= nil then
                    obj.Transparency = data.Transparency
                end
                if data.Enabled ~= nil then
                    obj.Enabled = data.Enabled
                end
                if data.ShirtTemplate ~= nil then
                    obj.ShirtTemplate = data.ShirtTemplate
                end
                if data.PantsTemplate ~= nil then
                    obj.PantsTemplate = data.PantsTemplate
                end
                if data.CastShadow ~= nil then
                    obj.CastShadow = data.CastShadow
                end
                if data.Material ~= nil then
                    obj.Material = data.Material
                end
            end)
        end
    end
    table.clear(FPSBoostModified)
end

local function applyFPSBoost(level)
    if not level or level < 1 then return end
    captureFPSBoostOriginals()
    local lighting = game:GetService("Lighting")

    pcall(function()
        -- ========== ОБЩЕЕ ДЛЯ ВСЕХ УРОВНЕЙ ==========
        lighting.GlobalShadows = false
        lighting.Brightness = 1

        for _, effect in ipairs(lighting:GetChildren()) do
            if effect:IsA("PostEffect") then
                effect.Enabled = false
            elseif effect:IsA("Atmosphere") then
                effect.Density = 0
                effect.Haze = 0
                effect.Glare = 0
                effect.Offset = 0
            end
        end

        pcall(function()
            lighting.Technology = Enum.Technology.Compatibility
        end)

        pcall(function()
            local terrain = Workspace:FindFirstChildOfClass("Terrain")
            if terrain then
                terrain.Decoration = false
                terrain.WaterWaveSize = 0
                terrain.WaterWaveSpeed = 0
                terrain.WaterReflectance = 0
                terrain.WaterTransparency = 1
            end
        end)

        -- ========== ЛЁГКИЙ ==========
        if level == 1 then
            settings().Rendering.QualityLevel = 2
            lighting.FogStart = 80
            lighting.FogEnd = 280
            lighting.Ambient = Color3.fromRGB(110, 110, 110)
            lighting.OutdoorAmbient = Color3.fromRGB(110, 110, 110)

            task.spawn(function()
                local count = 0
                for _, obj in ipairs(Workspace:GetDescendants()) do
                    if count > 800 then break end
                    if obj:IsA("MeshPart") then
                        pcall(function()
                            saveModified(obj, {RenderFidelity = obj.RenderFidelity, CastShadow = obj.CastShadow})
                            obj.RenderFidelity = Enum.RenderFidelity.Performance
                            obj.CastShadow = false
                        end)
                        count = count + 1
                    elseif obj:IsA("BasePart") and not obj:IsA("MeshPart") then
                        pcall(function()
                            saveModified(obj, {CastShadow = obj.CastShadow})
                            obj.CastShadow = false
                        end)
                        count = count + 1
                    elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") then
                        pcall(function()
                            saveModified(obj, {Enabled = obj.Enabled})
                            obj.Enabled = false
                        end)
                        count = count + 1
                    end
                end
            end)

        -- ========== СРЕДНИЙ ==========
        elseif level == 2 then
            settings().Rendering.QualityLevel = 1
            lighting.FogStart = 40
            lighting.FogEnd = 160
            lighting.Ambient = Color3.fromRGB(85, 85, 85)
            lighting.OutdoorAmbient = Color3.fromRGB(85, 85, 85)

            simplifyCharacters(false)

            task.spawn(function()
                local count = 0
                for _, obj in ipairs(Workspace:GetDescendants()) do
                    if count > 1500 then break end
                    if obj:IsA("MeshPart") then
                        pcall(function()
                            saveModified(obj, {
                                RenderFidelity = obj.RenderFidelity,
                                TextureID = obj.TextureID,
                                CastShadow = obj.CastShadow
                            })
                            obj.RenderFidelity = Enum.RenderFidelity.Performance
                            obj.CastShadow = false
                            if obj.TextureID and obj.TextureID ~= "" then
                                obj.TextureID = ""
                            end
                        end)
                        count = count + 1
                    elseif obj:IsA("SpecialMesh") then
                        pcall(function()
                            saveModified(obj, {TextureId = obj.TextureId})
                            if obj.TextureId and obj.TextureId ~= "" then
                                obj.TextureId = ""
                            end
                        end)
                        count = count + 1
                    elseif obj:IsA("BasePart") then
                        pcall(function()
                            saveModified(obj, {CastShadow = obj.CastShadow})
                            obj.CastShadow = false
                        end)
                        count = count + 1
                    elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam")
                        or obj:IsA("Smoke") or obj:IsA("Fire") then
                        pcall(function()
                            saveModified(obj, {Enabled = obj.Enabled})
                            obj.Enabled = false
                        end)
                        count = count + 1
                    end
                end
            end)

        -- ========== МАКС ==========
        else
            settings().Rendering.QualityLevel = 1
            lighting.FogStart = 20
            lighting.FogEnd = 90
            lighting.Ambient = Color3.fromRGB(55, 55, 55)
            lighting.OutdoorAmbient = Color3.fromRGB(55, 55, 55)

            simplifyCharacters(true)

            task.spawn(function()
                local count = 0
                for _, obj in ipairs(Workspace:GetDescendants()) do
                    if count > 3000 then break end

                    if obj:IsA("MeshPart") then
                        pcall(function()
                            saveModified(obj, {
                                RenderFidelity = obj.RenderFidelity,
                                TextureID = obj.TextureID,
                                CastShadow = obj.CastShadow,
                                Material = obj.Material
                            })
                            obj.RenderFidelity = Enum.RenderFidelity.Performance
                            obj.CastShadow = false
                            obj.Material = Enum.Material.Plastic
                            if obj.TextureID and obj.TextureID ~= "" then
                                obj.TextureID = ""
                            end
                        end)
                        count = count + 1

                    elseif obj:IsA("SpecialMesh") then
                        pcall(function()
                            saveModified(obj, {TextureId = obj.TextureId})
                            if obj.TextureId and obj.TextureId ~= "" then
                                obj.TextureId = ""
                            end
                        end)
                        count = count + 1

                    elseif obj:IsA("BasePart") then
                        pcall(function()
                            saveModified(obj, {
                                CastShadow = obj.CastShadow,
                                Material = obj.Material
                            })
                            obj.CastShadow = false
                            obj.Material = Enum.Material.Plastic
                        end)
                        count = count + 1

                    elseif obj:IsA("Decal") or obj:IsA("Texture") then
                        pcall(function()
                            saveModified(obj, {Transparency = obj.Transparency})
                            obj.Transparency = 1
                        end)
                        count = count + 1

                    elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam")
                        or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") then
                        pcall(function()
                            saveModified(obj, {Enabled = obj.Enabled})
                            obj.Enabled = false
                        end)
                        count = count + 1
                    end
                end
            end)
        end
    end)
end

local function simplifyCharacters(aggressive)
    -- Упрощает модели игроков и NPC
    task.spawn(function()
        local count = 0
        for _, model in ipairs(Workspace:GetDescendants()) do
            if count > 150 then break end
            if model:IsA("Model") and model:FindFirstChildOfClass("Humanoid") then
                -- Не трогаем своего персонажа слишком сильно на среднем уровне
                local isLocal = (model == LocalPlayer.Character)

                for _, obj in ipairs(model:GetDescendants()) do
                    if obj:IsA("Accessory") or obj:IsA("Hat") then
                        pcall(function()
                            -- Прячем аксессуары
                            for _, p in ipairs(obj:GetDescendants()) do
                                if p:IsA("BasePart") then
                                    saveModified(p, {Transparency = p.Transparency})
                                    p.Transparency = 1
                                end
                            end
                        end)
                        count = count + 1

                    elseif obj:IsA("MeshPart") then
                        pcall(function()
                            saveModified(obj, {
                                RenderFidelity = obj.RenderFidelity,
                                TextureID = obj.TextureID
                            })
                            obj.RenderFidelity = Enum.RenderFidelity.Performance
                            if aggressive or not isLocal then
                                if obj.TextureID and obj.TextureID ~= "" then
                                    obj.TextureID = ""
                                end
                            end
                        end)
                        count = count + 1

                    elseif obj:IsA("SpecialMesh") then
                        pcall(function()
                            saveModified(obj, {TextureId = obj.TextureId})
                            if aggressive or not isLocal then
                                if obj.TextureId and obj.TextureId ~= "" then
                                    obj.TextureId = ""
                                end
                            end
                        end)
                        count = count + 1

                    elseif aggressive and (obj:IsA("Shirt") or obj:IsA("Pants") or obj:IsA("ShirtGraphic")) then
                        pcall(function()
                            -- На максе прячем одежду (не удаляем)
                            if obj:IsA("Shirt") or obj:IsA("Pants") then
                                saveModified(obj, {
                                    ShirtTemplate = obj:IsA("Shirt") and obj.ShirtTemplate or nil,
                                    PantsTemplate = obj:IsA("Pants") and obj.PantsTemplate or nil
                                })
                                if obj:IsA("Shirt") then obj.ShirtTemplate = "" end
                                if obj:IsA("Pants") then obj.PantsTemplate = "" end
                            end
                        end)
                        count = count + 1
                    end
                end
            end
        end
    end)
end

local GraphicsOriginals = nil
local restoreManualGraphics = nil

local function setFPSBoostLevel(level)
    if FPSBoostEnabled and FPSBoostLevel == level then
        -- Повторное нажатие — выключаем
        FPSBoostEnabled = false
        FPSBoostLevel = 0
        restoreFPSBoost()
    else
        if GraphicsOriginals then restoreManualGraphics(); GraphicsOriginals=nil end
        FPSBoostEnabled = true
        FPSBoostLevel = level
        applyFPSBoost(level)
    end
    saveSettings()
end

--========================================================
-- РУЧНАЯ ГРАФИКА
--========================================================
GraphicsOriginals = nil
local GraphicsTouched = {}

local function captureGraphicsOriginals()
    if GraphicsOriginals then return end
    local lighting = game:GetService("Lighting")
    local terrain = Workspace:FindFirstChildOfClass("Terrain")
    GraphicsOriginals = {
        Quality = nil, GlobalShadows = lighting.GlobalShadows,
        FogStart = lighting.FogStart, FogEnd = lighting.FogEnd,
        Effects = {}, Terrain = terrain and {
            Decoration = terrain.Decoration, WaterWaveSize = terrain.WaterWaveSize,
            WaterWaveSpeed = terrain.WaterWaveSpeed, WaterReflectance = terrain.WaterReflectance,
            WaterTransparency = terrain.WaterTransparency
        } or nil
    }
    pcall(function() GraphicsOriginals.Quality = settings().Rendering.QualityLevel end)
    for _,obj in ipairs(lighting:GetChildren()) do
        if obj:IsA("PostEffect") then GraphicsOriginals.Effects[obj] = obj.Enabled end
    end
end

restoreManualGraphics = function()
    if not GraphicsOriginals then return end
    local o, lighting = GraphicsOriginals, game:GetService("Lighting")
    pcall(function()
        lighting.GlobalShadows=o.GlobalShadows; lighting.FogStart=o.FogStart; lighting.FogEnd=o.FogEnd
        if o.Quality ~= nil then settings().Rendering.QualityLevel=o.Quality end
        for effect,enabled in pairs(o.Effects) do if effect and effect.Parent then effect.Enabled=enabled end end
        local terrain=Workspace:FindFirstChildOfClass("Terrain")
        if terrain and o.Terrain then
            for k,v in pairs(o.Terrain) do terrain[k]=v end
        end
    end)
    for obj,old in pairs(GraphicsTouched) do
        if obj and obj.Parent then pcall(function() obj.Material=old.Material; obj.CastShadow=old.CastShadow end) end
    end
    table.clear(GraphicsTouched)
end

local function stopFPSBoostForGraphics()
    if FPSBoostEnabled then
        FPSBoostEnabled=false
        FPSBoostLevel=0
        restoreFPSBoost()
    end
end

local function applyManualGraphics()
    stopFPSBoostForGraphics()
    captureGraphicsOriginals()
    local lighting=game:GetService("Lighting")
    local terrain=Workspace:FindFirstChildOfClass("Terrain")
    pcall(function()
        settings().Rendering.QualityLevel=math.clamp(math.floor(GraphicsSettings.Quality+0.5),1,10)
        lighting.GlobalShadows=GraphicsSettings.Shadows
        lighting.FogStart=0
        lighting.FogEnd=math.clamp(GraphicsSettings.DrawDistance,100,10000)
        for effect, original in pairs(GraphicsOriginals.Effects) do
            if effect and effect.Parent then effect.Enabled=GraphicsSettings.Effects and original end
        end
        if terrain then
            terrain.Decoration=GraphicsSettings.Terrain
            if GraphicsSettings.Water then
                terrain.WaterWaveSize=GraphicsOriginals.Terrain and GraphicsOriginals.Terrain.WaterWaveSize or 0.15
                terrain.WaterWaveSpeed=GraphicsOriginals.Terrain and GraphicsOriginals.Terrain.WaterWaveSpeed or 10
                terrain.WaterReflectance=GraphicsOriginals.Terrain and GraphicsOriginals.Terrain.WaterReflectance or 1
                terrain.WaterTransparency=GraphicsOriginals.Terrain and GraphicsOriginals.Terrain.WaterTransparency or 0.3
            else
                terrain.WaterWaveSize=0; terrain.WaterWaveSpeed=0
                terrain.WaterReflectance=0; terrain.WaterTransparency=1
            end
        end
    end)
    if GraphicsSettings.SimpleMaterials then
        task.spawn(function()
            local count=0
            for _,obj in ipairs(Workspace:GetDescendants()) do
                if count>=2500 then break end
                if obj:IsA("BasePart") and not GraphicsTouched[obj] then
                    GraphicsTouched[obj]={Material=obj.Material,CastShadow=obj.CastShadow}
                    pcall(function() obj.Material=Enum.Material.Plastic; obj.CastShadow=false end)
                    count=count+1
                end
            end
        end)
    else
        for obj,old in pairs(GraphicsTouched) do
            if obj and obj.Parent then pcall(function() obj.Material=old.Material; obj.CastShadow=old.CastShadow end) end
        end
        table.clear(GraphicsTouched)
    end
    saveSettings()
end

local function buildGraphicsPage()
    clearPage()
    Content.CanvasPosition=Vector2.zero
    local layout=Instance.new("UIListLayout"); layout.Padding=UDim.new(0,6); layout.SortOrder=Enum.SortOrder.LayoutOrder; layout.Parent=Content
    local pad=Instance.new("UIPadding"); pad.PaddingTop=UDim.new(0,5); pad.PaddingLeft=UDim.new(0,5); pad.PaddingRight=UDim.new(0,5); pad.PaddingBottom=UDim.new(0,8); pad.Parent=Content
    addSection("КАЧЕСТВО И ДАЛЬНОСТЬ",Content)
    addSlider("Качество графики (1–10)",1,10,1,GraphicsSettings.Quality,function(v) GraphicsSettings.Quality=v; applyManualGraphics() end,Content)
    addSlider("Дальность прорисовки",100,10000,100,GraphicsSettings.DrawDistance,function(v) GraphicsSettings.DrawDistance=v; applyManualGraphics() end,Content)
    addSection("ЭФФЕКТЫ И ОКРУЖЕНИЕ",Content)
    addToggle("Динамические тени",GraphicsSettings.Shadows,function(v) GraphicsSettings.Shadows=v; applyManualGraphics() end,Content)
    addToggle("Эффекты освещения и постобработка",GraphicsSettings.Effects,function(v) GraphicsSettings.Effects=v; applyManualGraphics() end,Content)
    addToggle("Детализация ландшафта и трава",GraphicsSettings.Terrain,function(v) GraphicsSettings.Terrain=v; applyManualGraphics() end,Content)
    addToggle("Вода и отражения",GraphicsSettings.Water,function(v) GraphicsSettings.Water=v; applyManualGraphics() end,Content)
    addToggle("Упрощённые материалы (максимум FPS)",GraphicsSettings.SimpleMaterials,function(v) GraphicsSettings.SimpleMaterials=v; applyManualGraphics() end,Content)
    addSection("УПРАВЛЕНИЕ ПРОФИЛЕМ",Content)
    addAction("ПРИМЕНИТЬ ГРАФИКУ",function() applyManualGraphics(); buildGraphicsPage() end,Content)
    addAction("ВОССТАНОВИТЬ ИСХОДНУЮ ГРАФИКУ",function()
        restoreManualGraphics()
        GraphicsSettings={Quality=6,DrawDistance=10000,Shadows=true,Effects=true,Terrain=true,Water=true,SimpleMaterials=false}
        GraphicsOriginals=nil
        saveSettings(); buildGraphicsPage()
    end,Content)
    local note=label(Content,"При изменении любого параметра FPS Boost автоматически выключается. Некоторые параметры Roblox могут ограничиваться игрой, устройством или клиентом.",UDim2.new(1,-8,0,42),UDim2.fromOffset(3,0),C.Gray)
    note.TextSize=10; note.TextWrapped=true
end

--========================================================
-- ЗАПИСЬ И ПОВТОР ДЕЙСТВИЙ ИГРОКА
--========================================================
local RecorderFile = "WS_Recording_" .. tostring(PlaceId) .. ".json"
local RecordingData = nil
local RecorderMode = "idle" -- idle / recording / playing
local RecorderStartedAt = 0
local RecorderLastSample = 0
local RecorderHeartbeat = nil
local RecorderToolConnections = {}
local RecorderPlaybackToken = 0
local RecorderStatusLabel = nil
local RecorderInfoLabel = nil
local RecorderSampleRate = 0.10 -- 10 кадров в секунду
local RecorderMaxSamples = 18000
local RecorderSavedList = {}
local RecorderListFile = "WS_ActionsList_" .. tostring(PlaceId) .. ".json"
local stopRecording, stopPlayback, playRecording, startRecording
local FloatingGui, FloatingStopBtn = nil, nil

local function destroyFloatingButton()
	if FloatingStopBtn then pcall(function() FloatingStopBtn:Destroy() end) FloatingStopBtn = nil end
	if FloatingGui then pcall(function() FloatingGui:Destroy() end) FloatingGui = nil end
end

local function createFloatingStopButton()
	destroyFloatingButton()
	FloatingGui = Instance.new("ScreenGui")
	FloatingGui.Name = "WS_RecorderFloat"
	FloatingGui.ResetOnSpawn = false
	FloatingGui.IgnoreGuiInset = true
	FloatingGui.DisplayOrder = 2000
	FloatingGui.Parent = PlayerGui
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromOffset(52, 52)
	btn.AnchorPoint = Vector2.new(0.5, 0.5)
	btn.Position = UDim2.new(0.85, 0, 0.75, 0)
	btn.BackgroundColor3 = Color3.fromRGB(190, 40, 40)
	btn.BackgroundTransparency = 0.08
	btn.Text = "■"
	btn.TextColor3 = Color3.new(1,1,1)
	btn.TextSize = 20
	btn.Font = Enum.Font.GothamBlack
	btn.Parent = FloatingGui
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1,0); c.Parent = btn
	local s = Instance.new("UIStroke"); s.Color = Color3.fromRGB(255,80,80); s.Thickness = 1.5; s.Parent = btn
	local dragging, dragStart, startPos
	btn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = true; dragStart = input.Position; startPos = btn.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local d = input.Position - dragStart
			btn.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
	end)
	btn.Activated:Connect(function()
		if RecorderMode == "recording" then stopRecording()
		elseif RecorderMode == "playing" then stopPlayback() end
	end)
	FloatingStopBtn = btn
end

local function loadRecorderList()
	RecorderSavedList = {}
	if not FileAPI or not isfile(RecorderListFile) then return end
	local ok, data = pcall(function() return HttpService:JSONDecode(readfile(RecorderListFile)) end)
	if ok and type(data) == "table" then RecorderSavedList = data end
end

local function saveRecorderList()
	if not FileAPI then return end
	pcall(function() writefile(RecorderListFile, HttpService:JSONEncode(RecorderSavedList)) end)
end

loadRecorderList()

local function showNamePopup(onSave, onCancel)
	local gui = Instance.new("ScreenGui")
	gui.Name = "WS_NamePopup"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 5000
	gui.Parent = PlayerGui
	local overlay = Instance.new("TextButton")
	overlay.Size = UDim2.fromScale(1,1)
	overlay.BackgroundColor3 = Color3.new(0,0,0)
	overlay.BackgroundTransparency = 0.4
	overlay.Text = ""
	overlay.AutoButtonColor = false
	overlay.Parent = gui
	local box = Instance.new("Frame")
	box.Size = UDim2.fromOffset(300, 170)
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.42)
	box.BackgroundColor3 = Color3.fromRGB(18, 20, 16)
	box.Parent = gui
	local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0,10); bc.Parent = box
	local bs = Instance.new("UIStroke"); bs.Color = Color3.fromRGB(175,245,55); bs.Thickness = 2; bs.Parent = box
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1,-24,0,30); title.Position = UDim2.fromOffset(12,12)
	title.BackgroundTransparency = 1; title.Text = "Название записи"
	title.TextColor3 = Color3.fromRGB(235,240,230); title.TextSize = 16
	title.Font = Enum.Font.GothamBold; title.TextXAlignment = Enum.TextXAlignment.Left; title.Parent = box
	local nameBox = Instance.new("TextBox")
	nameBox.Size = UDim2.new(1,-24,0,38); nameBox.Position = UDim2.fromOffset(12,48)
	nameBox.BackgroundColor3 = Color3.fromRGB(30,34,28); nameBox.Text = ""
	nameBox.PlaceholderText = "Введите название..."; nameBox.PlaceholderColor3 = Color3.fromRGB(120,125,115)
	nameBox.TextColor3 = Color3.fromRGB(235,240,230); nameBox.TextSize = 14; nameBox.Font = Enum.Font.Gotham
	nameBox.ClearTextOnFocus = false; nameBox.Parent = box
	local nc = Instance.new("UICorner"); nc.CornerRadius = UDim.new(0,6); nc.Parent = nameBox
	local saveBtn = Instance.new("TextButton")
	saveBtn.Size = UDim2.new(0.46,0,0,38); saveBtn.Position = UDim2.new(0,12,0,100)
	saveBtn.BackgroundColor3 = Color3.fromRGB(175,245,55); saveBtn.Text = "СОХРАНИТЬ"
	saveBtn.TextColor3 = Color3.new(0,0,0); saveBtn.TextSize = 13; saveBtn.Font = Enum.Font.GothamBold; saveBtn.Parent = box
	local sc = Instance.new("UICorner"); sc.CornerRadius = UDim.new(0,6); sc.Parent = saveBtn
	local cancelBtn = Instance.new("TextButton")
	cancelBtn.Size = UDim2.new(0.46,0,0,38); cancelBtn.Position = UDim2.new(0.54,-4,0,100)
	cancelBtn.BackgroundColor3 = Color3.fromRGB(55,58,52); cancelBtn.Text = "ОТМЕНА"
	cancelBtn.TextColor3 = Color3.fromRGB(235,240,230); cancelBtn.TextSize = 13; cancelBtn.Font = Enum.Font.GothamBold; cancelBtn.Parent = box
	local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0,6); cc.Parent = cancelBtn
	local closed = false
	local function close()
		if closed then return end
		closed = true
		pcall(function() gui:Destroy() end)
	end
	saveBtn.Activated:Connect(function() local n = nameBox.Text; close(); if onSave then onSave(n) end end)
	cancelBtn.Activated:Connect(function() close(); if onCancel then onCancel() end end)
	overlay.Activated:Connect(function() close(); if onCancel then onCancel() end end)
	nameBox.FocusLost:Connect(function(enter)
		if enter and not closed then local n = nameBox.Text; close(); if onSave then onSave(n) end end
	end)
	task.delay(0.05, function() if not closed and nameBox.Parent then pcall(function() nameBox:CaptureFocus() end) end end)
end

local function saveNamedRecording(name)
	name = tostring(name or ""):match("^%s*(.-)%s*$")
	if name == "" then name = "Запись " .. tostring(#RecorderSavedList + 1) end
	if not RecordingData or not RecordingData.samples or #RecordingData.samples < 2 then return false end
	for i = #RecorderSavedList, 1, -1 do
		if RecorderSavedList[i].name == name then table.remove(RecorderSavedList, i) end
	end
	table.insert(RecorderSavedList, {name = name, data = RecordingData})
	saveRecorderList()
	return true, name
end


local function disconnectRecorderTools()
    for _, c in ipairs(RecorderToolConnections) do pcall(function() c:Disconnect() end) end
    table.clear(RecorderToolConnections)
end

local function getRecorderRoot()
    local character = LocalPlayer.Character
    local hum = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not character or not hum or not root or hum.Health <= 0 then return nil end
    return character, hum, root
end

local function recorderStatus(message)
    if RecorderStatusLabel and RecorderStatusLabel.Parent then
        RecorderStatusLabel.Text = "СТАТУС: " .. message
    end
end

local function recorderInfo()
    if not RecorderInfoLabel or not RecorderInfoLabel.Parent then return end
    local count = RecordingData and #(RecordingData.samples or {}) or 0
    local duration = RecordingData and (RecordingData.duration or 0) or 0
    RecorderInfoLabel.Text = string.format("Кадров: %d   |   Длительность: %.1f сек", count, duration)
end

stopRecording = function()
    if RecorderMode ~= "recording" then return end
    RecorderMode = "idle"
    if RecorderHeartbeat then RecorderHeartbeat:Disconnect(); RecorderHeartbeat=nil end
    disconnectRecorderTools()
    destroyFloatingButton()
    if RecordingData then
        RecordingData.duration = math.max(0, os.clock() - RecorderStartedAt)
        RecordingData.placeId = PlaceId
        RecordingData.version = 1
    end
    recorderStatus("ЗАПИСЬ ОСТАНОВЛЕНА")
    recorderInfo()
    if RecordingData and RecordingData.samples and #RecordingData.samples >= 2 then
        showNamePopup(function(name)
            local ok, n = saveNamedRecording(name)
            if ok then recorderStatus("СОХРАНЕНО: " .. tostring(n)) end
        end)
    end
end

local function recordTool(tool)
    if not tool or not tool:IsA("Tool") then return end
    local c = tool.Activated:Connect(function()
        if RecorderMode == "recording" and RecordingData then
            table.insert(RecordingData.actions, {
                t = os.clock() - RecorderStartedAt,
                kind = "tool",
                name = tool.Name
            })
        end
    end)
    table.insert(RecorderToolConnections, c)
end

startRecording = function()
    if RecorderMode == "playing" then
        recorderStatus("СНАЧАЛА ОСТАНОВИ ПОВТОР")
        return
    end
    if RecorderMode == "recording" then return end
    local character, hum, root = getRecorderRoot()
    if not root then recorderStatus("ПЕРСОНАЖ НЕ НАЙДЕН"); return end

    RecordingData = {version=1, placeId=PlaceId, samples={}, actions={}, duration=0}
    RecorderMode = "recording"
    RecorderStartedAt = os.clock()
    RecorderLastSample = 0
    recorderStatus("ИДЁТ ЗАПИСЬ")
    createFloatingStopButton()

    local function watchContainer(container)
        if not container then return end
        for _, child in ipairs(container:GetChildren()) do if child:IsA("Tool") then recordTool(child) end end
        table.insert(RecorderToolConnections, container.ChildAdded:Connect(function(child)
            if child:IsA("Tool") then recordTool(child) end
        end))
    end
    watchContainer(character)
    watchContainer(LocalPlayer:FindFirstChildOfClass("Backpack"))

    RecorderHeartbeat = RunService.Heartbeat:Connect(function()
        if RecorderMode ~= "recording" then return end
        local now = os.clock()
        if now - RecorderLastSample < RecorderSampleRate then return end
        RecorderLastSample = now
        local ch, h, r = getRecorderRoot()
        if not r then stopRecording(); return end
        if #RecordingData.samples >= RecorderMaxSamples then
            stopRecording()
            recorderStatus("ЛИМИТ ЗАПИСИ ДОСТИГНУТ")
            return
        end
        local state = h:GetState()
        table.insert(RecordingData.samples, {
            t = now - RecorderStartedAt,
            cf = {r.CFrame:GetComponents()},
            state = state.Name
        })
        RecordingData.duration = now - RecorderStartedAt
        recorderInfo()
    end)
end

stopPlayback = function()
    if RecorderMode ~= "playing" then return end
    RecorderMode = "idle"
    destroyFloatingButton()
    RecorderPlaybackToken = RecorderPlaybackToken + 1
    recorderStatus("ПОВТОР ОСТАНОВЛЕН")
end

local function findToolByName(name)
    local character = LocalPlayer.Character
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    local tool = character and character:FindFirstChild(name)
    if tool and tool:IsA("Tool") then return tool end
    tool = backpack and backpack:FindFirstChild(name)
    if tool and tool:IsA("Tool") then return tool end
    return nil
end

playRecording = function()
    if RecorderMode == "recording" then stopRecording() end
    if RecorderMode == "playing" then return end
    if not RecordingData or type(RecordingData.samples) ~= "table" or #RecordingData.samples < 2 then
        recorderStatus("НЕТ ЗАПИСИ ДЛЯ ПОВТОРА")
        return
    end
    if tonumber(RecordingData.placeId) ~= PlaceId then
        recorderStatus("ЗАПИСЬ СДЕЛАНА В ДРУГОЙ ИГРЕ")
        return
    end
    local character, hum, root = getRecorderRoot()
    if not root then recorderStatus("ПЕРСОНАЖ НЕ НАЙДЕН"); return end

    RecorderMode = "playing"
    RecorderPlaybackToken = RecorderPlaybackToken + 1
    local token = RecorderPlaybackToken
    recorderStatus("ПОВТОРЯЕТ ДЕЙСТВИЯ")
    createFloatingStopButton()

    task.spawn(function()
        local samples = RecordingData.samples
        local actions = RecordingData.actions or {}
        local actionIndex = 1
        local startAt = os.clock()
        local lastState = ""
        for i, sample in ipairs(samples) do
            if RecorderMode ~= "playing" or token ~= RecorderPlaybackToken or shuttingDown then break end
            local targetTime = tonumber(sample.t) or 0
            while os.clock() - startAt < targetTime do
                if RecorderMode ~= "playing" or token ~= RecorderPlaybackToken or shuttingDown then break end
                RunService.Heartbeat:Wait()
            end
            if RecorderMode ~= "playing" or token ~= RecorderPlaybackToken or shuttingDown then break end

            local ch, currentHum, currentRoot = getRecorderRoot()
            if not currentRoot then recorderStatus("ПЕРСОНАЖ ПОТЕРЯН"); break end
            if type(sample.cf) == "table" and #sample.cf >= 12 then
                local ok, cf = pcall(function() return CFrame.new(table.unpack(sample.cf)) end)
                if ok then
                    currentRoot.CFrame = cf
                    currentRoot.AssemblyLinearVelocity = Vector3.zero
                    currentRoot.AssemblyAngularVelocity = Vector3.zero
                end
            end
            local stateName = tostring(sample.state or "")
            if stateName == "Jumping" and lastState ~= "Jumping" then
                currentHum.Jump = true
            end
            lastState = stateName

            while actionIndex <= #actions do
                local action = actions[actionIndex]
                if type(action) ~= "table" then
                    actionIndex = actionIndex + 1
                elseif (tonumber(action.t) or math.huge) <= targetTime then
                    if action.kind == "tool" then
                        local tool = findToolByName(tostring(action.name or ""))
                        if tool then pcall(function() tool:Activate() end) end
                    end
                    actionIndex = actionIndex + 1
                else
                    break
                end
            end
        end
        -- цикл: если не остановили — запускаем снова
        if RecorderMode == "playing" and token == RecorderPlaybackToken and not shuttingDown then
            recorderStatus("ПОВТОР (ЦИКЛ)")
            task.defer(playRecording)
        end
    end)
end

local function saveRecording()
    if RecorderMode == "recording" then stopRecording() end
    if not RecordingData or #RecordingData.samples == 0 then recorderStatus("НЕЧЕГО СОХРАНЯТЬ"); return end
    if not FileAPI then recorderStatus("EXECUTOR НЕ ПОДДЕРЖИВАЕТ СОХРАНЕНИЕ ФАЙЛОВ"); return end
    local ok, err = pcall(function() writefile(RecorderFile, HttpService:JSONEncode(RecordingData)) end)
    recorderStatus(ok and "ЗАПИСЬ СОХРАНЕНА В ФАЙЛ" or ("ОШИБКА СОХРАНЕНИЯ: " .. tostring(err)))
end

local function loadRecording()
    if not FileAPI or not isfile(RecorderFile) then recorderStatus("ФАЙЛ ЗАПИСИ НЕ НАЙДЕН"); return end
    local ok, data = pcall(function() return HttpService:JSONDecode(readfile(RecorderFile)) end)
    if not ok or type(data) ~= "table" or type(data.samples) ~= "table" then
        recorderStatus("ФАЙЛ ЗАПИСИ ПОВРЕЖДЁН")
        return
    end
    if tonumber(data.placeId) ~= PlaceId then recorderStatus("ЗАПИСЬ ОТ ДРУГОЙ ИГРЫ"); return end
    RecordingData = data
    recorderStatus("ЗАПИСЬ ЗАГРУЖЕНА")
    recorderInfo()
end

local function buildRecorderPage()
    clearPage()
    Content.CanvasPosition = Vector2.zero
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0,6)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = Content
    local pad = Instance.new("UIPadding")
    pad.PaddingTop=UDim.new(0,5); pad.PaddingLeft=UDim.new(0,5)
    pad.PaddingRight=UDim.new(0,5); pad.PaddingBottom=UDim.new(0,8)
    pad.Parent=Content

    addSection("ЗАПИСЬ МАРШРУТА И ДЕЙСТВИЙ",Content)
    RecorderStatusLabel = label(Content,"СТАТУС: ГОТОВ",UDim2.new(1,-8,0,24),UDim2.fromOffset(4,0),C.Green)
    RecorderStatusLabel.TextSize=11
    RecorderInfoLabel = label(Content,"Кадров: 0   |   Длительность: 0.0 сек",UDim2.new(1,-8,0,22),UDim2.fromOffset(4,0),C.White)
    RecorderInfoLabel.TextSize=11

    addAction("●  НАЧАТЬ ЗАПИСЬ",startRecording,Content)
    addAction("■  ОСТАНОВИТЬ ЗАПИСЬ",stopRecording,Content)
    addAction("▶  ПОВТОРИТЬ ЗАПИСЬ",playRecording,Content)
    addAction("■  ОСТАНОВИТЬ ПОВТОР",stopPlayback,Content)
    addSection("СОХРАНЕНИЕ",Content)
    addAction("СОХРАНИТЬ В ФАЙЛ",saveRecording,Content)
    addAction("ЗАГРУЗИТЬ ИЗ ФАЙЛА",loadRecording,Content)
    addAction("УДАЛИТЬ ТЕКУЩУЮ ЗАПИСЬ",function()
        if RecorderMode == "recording" then stopRecording() end
        if RecorderMode == "playing" then stopPlayback() end
        RecordingData=nil
        recorderStatus("ТЕКУЩАЯ ЗАПИСЬ УДАЛЕНА")
        recorderInfo()
    end,Content)
    local note = label(Content,
        "Записывается положение и поворот персонажа примерно 10 раз в секунду, прыжки и активация Tool. Повтор воспроизводится в этой же игре. Для точного повтора нужны те же предметы и условия; действия, зависящие от сервера, могут отличаться.",
        UDim2.new(1,-8,0,66),UDim2.fromOffset(4,0),C.Gray)
    note.TextSize=10; note.TextWrapped=true
    recorderInfo()
end

--========================================================
-- ТЕЛЕМЕТРИЯ
--========================================================

local function buildTelemetryPage()
clearPage()

Content.CanvasPosition=Vector2.zero  

local layout=Instance.new("UIListLayout")  
layout.Padding=UDim.new(0,6)  
layout.SortOrder=Enum.SortOrder.LayoutOrder  
layout.Parent=Content  

local pad=Instance.new("UIPadding")  
pad.PaddingTop=UDim.new(0,5)  
pad.PaddingLeft=UDim.new(0,5)  
pad.PaddingRight=UDim.new(0,5)  
pad.PaddingBottom=UDim.new(0,8)  
pad.Parent=Content  

addSection("ТЕЛЕМЕТРИЯ",Content)  

addToggle("FPS и PING",TelemetryEnabled,function(v)  
    TelemetryEnabled=v  
    updateHUDVisibility()  

    if v then  
        FPSLabel.Text="FPS: --"  
        PingLabel.Text="PING: --"  
        frameCount=0  
        fpsElapsed=0  
        pingElapsed=0  
    end  
end,Content)

addSection("FPS BOOST",Content)

local levelRow = Instance.new("Frame")
levelRow.Size = UDim2.new(1, -5, 0, 38)
levelRow.BackgroundTransparency = 1
levelRow.ZIndex = 4
levelRow.Parent = Content

local function makeLevelButton(text, level, xScale)
    local b = button(levelRow, text, UDim2.new(0.32, -4, 1, 0), UDim2.new(xScale, 0, 0, 0))
    b.TextSize = 13
    if FPSBoostEnabled and FPSBoostLevel == level then
        b.BackgroundColor3 = C.Green
        b.TextColor3 = C.Black
    else
        b.BackgroundColor3 = C.Gray
        b.TextColor3 = C.White
    end
    connect(b.Activated, function()
        if shuttingDown then return end
        setFPSBoostLevel(level)
        buildTelemetryPage()
    end)
    return b
end

makeLevelButton("ЛЕГКИЙ", 1, 0)
makeLevelButton("СРЕДНИЙ", 2, 0.34)
makeLevelButton("МАКС", 3, 0.68)

local desc = label(Content, "Нажми = включить (зелёный)\nЕщё раз = выключить (серый)\nМакс: короткая дальность (Fog 90), без текстур, теней и частиц", UDim2.new(1,-8,0,48), UDim2.fromOffset(3,0), C.Gray)
desc.TextSize = 10
desc.TextWrapped = true

end

--========================================================
-- АККАУНТ
--========================================================

local AccountMonitorLabels = {}
local ServerListData = {}
local AccountServerStatusLabel = nil
local AccountAutoRefreshToken = 0
local ServerDropdownOpen = false
local ServerScrollFrame = nil
local ServerArrowButton = nil
local ServerDropdownFrame = nil

local function fetchServers(sortOrder)
    -- sortOrder: "Asc" = меньше игроков, "Desc" = больше игроков
    local url = "https://games.roblox.com/v1/games/" .. tostring(PlaceId) .. "/servers/Public?sortOrder=" .. (sortOrder or "Desc") .. "&limit=25"
    local ok, result = pcall(function()
        return HttpService:JSONDecode(game:HttpGet(url))
    end)
    if ok and type(result) == "table" and type(result.data) == "table" then
        return result.data
    end
    return {}
end

local function renderServerList(list, statusLabel)
    if not ServerScrollFrame or not ServerScrollFrame.Parent then return end

    for _, child in ipairs(ServerScrollFrame:GetChildren()) do
        if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
            child:Destroy()
        end
    end

    if not list or #list == 0 then
        if statusLabel then
            statusLabel.Text = "Серверы не найдены / API недоступен"
            statusLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
        end
        return
    end

    if statusLabel then
        statusLabel.Text = "Серверов: " .. #list .. "  |  автообновление 15 сек"
        statusLabel.TextColor3 = C.Green
    end

    for i, s in ipairs(list) do
        if i > 20 then break end
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -4, 0, 34)
        row.BackgroundColor3 = C.Panel2
        row.BackgroundTransparency = 0.12
        row.BorderSizePixel = 0
        row.ZIndex = 6
        row.Parent = ServerScrollFrame
        corner(row, 4)

        local playing = s.playing or 0
        local maxp = s.maxPlayers or "?"
        local isCurrent = (s.id == game.JobId)

        local info = label(row, (isCurrent and "[ВЫ ЗДЕСЬ] " or "") .. playing .. " / " .. maxp .. " игроков", UDim2.new(1, -90, 1, 0), UDim2.fromOffset(8, 0), isCurrent and C.Green or C.White)
        info.TextSize = 12
        info.ZIndex = 7

        if not isCurrent and s.id then
            local joinBtn = button(row, "ВОЙТИ", UDim2.fromOffset(68, 26), UDim2.new(1, -74, 0.5, -13))
            joinBtn.TextSize = 11
            joinBtn.ZIndex = 8
            connect(joinBtn.Activated, function()
                if not shuttingDown then
                    teleportToServer(s.id)
                end
            end)
        end
    end
end

local function teleportToServer(jobId)
    if not jobId then return end
    pcall(function()
        TeleportService:TeleportToPlaceInstance(PlaceId, jobId, LocalPlayer)
    end)
end

local function rejoinServer()
    pcall(function()
        TeleportService:Teleport(PlaceId, LocalPlayer)
    end)
end

local function buildAccountPage()
    clearPage()
    Content.CanvasPosition = Vector2.zero

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 6)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = Content

    local pad = Instance.new("UIPadding")
    pad.PaddingTop = UDim.new(0, 5)
    pad.PaddingLeft = UDim.new(0, 5)
    pad.PaddingRight = UDim.new(0, 5)
    pad.PaddingBottom = UDim.new(0, 8)
    pad.Parent = Content

    -- ===== ПРОФИЛЬ =====
    addSection("ПРОФИЛЬ", Content)

    local profileFrame = Instance.new("Frame")
    profileFrame.Size = UDim2.new(1, -5, 0, 90)
    profileFrame.BackgroundColor3 = C.Panel2
    profileFrame.BackgroundTransparency = 0.12
    profileFrame.BorderSizePixel = 0
    profileFrame.ZIndex = 4
    profileFrame.Parent = Content
    corner(profileFrame, 5)
    stroke(profileFrame, C.Green, 1)

    -- Аватар в кружке
    local avatar = Instance.new("ImageLabel")
    avatar.Size = UDim2.fromOffset(70, 70)
    avatar.Position = UDim2.fromOffset(10, 10)
    avatar.BackgroundColor3 = C.Black
    avatar.BorderSizePixel = 0
    avatar.ZIndex = 5
    avatar.Parent = profileFrame
    corner(avatar, 35)
    stroke(avatar, C.Green, 2)

    pcall(function()
        avatar.Image = "https://www.roblox.com/headshot-thumbnail/image?userId=" .. LocalPlayer.UserId .. "&width=150&height=150&format=png"
    end)

    local nameLabel = label(profileFrame, LocalPlayer.DisplayName, UDim2.new(1, -95, 0, 22), UDim2.fromOffset(90, 12), C.Green)
    nameLabel.TextSize = 15
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.TextTruncate = Enum.TextTruncate.AtEnd

    local userLabel = label(profileFrame, "@" .. LocalPlayer.Name, UDim2.new(1, -95, 0, 18), UDim2.fromOffset(90, 34), C.White)
    userLabel.TextSize = 12
    userLabel.TextTruncate = Enum.TextTruncate.AtEnd

    local idLabel = label(profileFrame, "ID: " .. LocalPlayer.UserId .. "  |  Аккаунт: " .. LocalPlayer.AccountAge .. " дн.", UDim2.new(1, -95, 0, 18), UDim2.fromOffset(90, 56), C.Gray)
    idLabel.TextSize = 11
    idLabel.TextTruncate = Enum.TextTruncate.AtEnd

    -- ===== МОНИТОРИНГ =====
    addSection("МОНИТОРИНГ", Content)

    local monFrame = Instance.new("Frame")
    monFrame.Size = UDim2.new(1, -5, 0, 70)
    monFrame.BackgroundColor3 = C.Panel2
    monFrame.BackgroundTransparency = 0.12
    monFrame.BorderSizePixel = 0
    monFrame.ZIndex = 4
    monFrame.Parent = Content
    corner(monFrame, 5)
    stroke(monFrame, C.Green, 1)

    AccountMonitorLabels.FPS = label(monFrame, "FPS: --", UDim2.new(0.5, -8, 0, 20), UDim2.fromOffset(8, 6), C.Green)
    AccountMonitorLabels.FPS.TextSize = 12
    AccountMonitorLabels.FPS.Font = Enum.Font.Code

    AccountMonitorLabels.Ping = label(monFrame, "PING: --", UDim2.new(0.5, -8, 0, 20), UDim2.fromOffset(8, 28), C.Green)
    AccountMonitorLabels.Ping.TextSize = 12
    AccountMonitorLabels.Ping.Font = Enum.Font.Code

    AccountMonitorLabels.Coords = label(monFrame, "XYZ: --", UDim2.new(1, -16, 0, 20), UDim2.fromOffset(8, 48), C.Green)
    AccountMonitorLabels.Coords.TextSize = 11
    AccountMonitorLabels.Coords.Font = Enum.Font.Code

    AccountMonitorLabels.Players = label(monFrame, "Игроков: " .. #Players:GetPlayers(), UDim2.new(0.5, -8, 0, 20), UDim2.new(0.5, 0, 0, 6), C.White)
    AccountMonitorLabels.Players.TextSize = 12

    AccountMonitorLabels.Server = label(monFrame, "Сервер: " .. string.sub(tostring(game.JobId), 1, 12) .. "...", UDim2.new(0.5, -8, 0, 20), UDim2.new(0.5, 0, 0, 28), C.Gray)
    AccountMonitorLabels.Server.TextSize = 10
    AccountMonitorLabels.Server.TextTruncate = Enum.TextTruncate.AtEnd

    -- ===== СЕРВЕРЫ =====
    addSection("СЕРВЕРЫ", Content)

    local btnRow = Instance.new("Frame")
    btnRow.Size = UDim2.new(1, -5, 0, 36)
    btnRow.BackgroundTransparency = 1
    btnRow.ZIndex = 4
    btnRow.Parent = Content

    local function makeSrvBtn(text, xScale, callback)
        local b = button(btnRow, text, UDim2.new(0.32, -4, 1, 0), UDim2.new(xScale, 0, 0, 0))
        b.TextSize = 11
        connect(b.Activated, function()
            if not shuttingDown then callback() end
        end)
        return b
    end

    local serverStatus = label(Content, "Автозагрузка серверов...", UDim2.new(1, -8, 0, 18), UDim2.fromOffset(3, 0), C.Gray)
    serverStatus.TextSize = 11
    AccountServerStatusLabel = serverStatus

    -- Шапка с стрелкой
    local dropHeader = Instance.new("TextButton")
    dropHeader.Size = UDim2.new(1, -5, 0, 36)
    dropHeader.BackgroundColor3 = C.Panel2
    dropHeader.BorderSizePixel = 0
    dropHeader.Text = ""
    dropHeader.AutoButtonColor = true
    dropHeader.Active = true
    dropHeader.Selectable = true
    dropHeader.ZIndex = 5
    dropHeader.Parent = Content
    corner(dropHeader, 5)
    stroke(dropHeader, C.Green, 1)

    local dropTitle = label(dropHeader, "Список серверов", UDim2.new(1, -50, 1, 0), UDim2.fromOffset(12, 0), C.White)
    dropTitle.TextSize = 13
    dropTitle.Font = Enum.Font.GothamBold
    dropTitle.ZIndex = 6
    dropTitle.Active = false
    dropTitle.Selectable = false

    local arrowLbl = label(dropHeader, "▼", UDim2.fromOffset(30, 36), UDim2.new(1, -36, 0, 0), C.Green)
    arrowLbl.TextSize = 16
    arrowLbl.TextXAlignment = Enum.TextXAlignment.Center
    arrowLbl.ZIndex = 6
    arrowLbl.Active = false
    arrowLbl.Selectable = false
    ServerArrowButton = arrowLbl

    -- Выезжающая область со скроллом
    local dropBody = Instance.new("Frame")
    dropBody.Name = "ServerDropdownBody"
    dropBody.Size = UDim2.new(1, -5, 0, 180)
    dropBody.BackgroundColor3 = C.Panel
    dropBody.BackgroundTransparency = 0.2
    dropBody.BorderSizePixel = 0
    dropBody.ClipsDescendants = true
    dropBody.Visible = ServerDropdownOpen
    dropBody.ZIndex = 5
    dropBody.Parent = Content
    corner(dropBody, 5)
    stroke(dropBody, C.GreenDark, 1)
    ServerDropdownFrame = dropBody

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -8, 1, -8)
    scroll.Position = UDim2.fromOffset(4, 4)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 4
    scroll.ScrollBarImageColor3 = C.Green
    scroll.ScrollingDirection = Enum.ScrollingDirection.Y
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.ZIndex = 6
    scroll.Parent = dropBody
    ServerScrollFrame = scroll

    local scrollLayout = Instance.new("UIListLayout")
    scrollLayout.Padding = UDim.new(0, 4)
    scrollLayout.SortOrder = Enum.SortOrder.LayoutOrder
    scrollLayout.Parent = scroll

    local scrollPad = Instance.new("UIPadding")
    scrollPad.PaddingTop = UDim.new(0, 2)
    scrollPad.PaddingBottom = UDim.new(0, 2)
    scrollPad.PaddingLeft = UDim.new(0, 2)
    scrollPad.PaddingRight = UDim.new(0, 2)
    scrollPad.Parent = scroll

    local function setDropdownOpen(open)
        ServerDropdownOpen = open
        dropBody.Visible = open
        dropBody.Size = open and UDim2.new(1, -5, 0, 180) or UDim2.new(1, -5, 0, 0)
        arrowLbl.Text = open and "▼" or "▶"
    end

    setDropdownOpen(ServerDropdownOpen)

    connect(dropHeader.Activated, function()
        if shuttingDown then return end
        setDropdownOpen(not ServerDropdownOpen)
    end)

    makeSrvBtn("БОЛЬШЕ ИГРОКОВ", 0, function()
        serverStatus.Text = "Поиск сервера..."
        serverStatus.TextColor3 = C.Green
        task.spawn(function()
            local list = fetchServers("Desc")
            ServerListData = list
            renderServerList(list, serverStatus)
            for _, s in ipairs(list) do
                if s.id and s.id ~= game.JobId and (s.playing or 0) < (s.maxPlayers or 100) then
                    serverStatus.Text = "Переход: " .. (s.playing or "?") .. "/" .. (s.maxPlayers or "?")
                    teleportToServer(s.id)
                    return
                end
            end
            serverStatus.Text = "Подходящий сервер не найден"
            serverStatus.TextColor3 = Color3.fromRGB(255, 190, 80)
        end)
    end)

    makeSrvBtn("МЕНЬШЕ ИГРОКОВ", 0.34, function()
        serverStatus.Text = "Поиск сервера..."
        serverStatus.TextColor3 = C.Green
        task.spawn(function()
            local list = fetchServers("Asc")
            ServerListData = list
            renderServerList(list, serverStatus)
            for _, s in ipairs(list) do
                if s.id and s.id ~= game.JobId and (s.playing or 0) > 0 then
                    serverStatus.Text = "Переход: " .. (s.playing or "?") .. "/" .. (s.maxPlayers or "?")
                    teleportToServer(s.id)
                    return
                end
            end
            serverStatus.Text = "Подходящий сервер не найден"
            serverStatus.TextColor3 = Color3.fromRGB(255, 190, 80)
        end)
    end)

    makeSrvBtn("ПЕРЕЗАХОД", 0.68, function()
        serverStatus.Text = "Перезаход..."
        serverStatus.TextColor3 = C.Green
        rejoinServer()
    end)

    -- Первая загрузка + автообновление
    AccountAutoRefreshToken = AccountAutoRefreshToken + 1
    local myToken = AccountAutoRefreshToken
    task.spawn(function()
        while not shuttingDown and CurrentTab == "Аккаунт" and myToken == AccountAutoRefreshToken do
            local list = fetchServers("Desc")
            ServerListData = list
            if CurrentTab == "Аккаунт" and myToken == AccountAutoRefreshToken then
                renderServerList(list, serverStatus)
            end
            task.wait(15)
        end
    end)
end

-- Обновление мониторинга на вкладке Аккаунт
connect(RunService.RenderStepped, function()
    if shuttingDown or CurrentTab ~= "Аккаунт" then return end
    if not AccountMonitorLabels.FPS or not AccountMonitorLabels.FPS.Parent then return end

    -- FPS берём из того же счётчика что и HUD если возможно
    local character = LocalPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")

    if AccountMonitorLabels.Ping then
        AccountMonitorLabels.Ping.Text = "PING: " .. getPingText()
    end
    if AccountMonitorLabels.Players then
        AccountMonitorLabels.Players.Text = "Игроков: " .. #Players:GetPlayers()
    end
    if AccountMonitorLabels.Server then
        local jid = tostring(game.JobId)
        AccountMonitorLabels.Server.Text = "Сервер: " .. (string.len(jid) > 12 and (string.sub(jid, 1, 12) .. "...") or jid)
    end
    if AccountMonitorLabels.Coords and root then
        local p = root.Position
        AccountMonitorLabels.Coords.Text = string.format("XYZ: %.0f  %.0f  %.0f", p.X, p.Y, p.Z)
    end
end)

-- Небольшой отдельный счётчик FPS для вкладки
local accFrameCount, accFpsElapsed = 0, 0
connect(RunService.RenderStepped, function(dt)
    if shuttingDown or CurrentTab ~= "Аккаунт" then return end
    if not AccountMonitorLabels.FPS or not AccountMonitorLabels.FPS.Parent then return end
    accFrameCount = accFrameCount + 1
    accFpsElapsed = accFpsElapsed + dt
    if accFpsElapsed >= 0.5 then
        local fps = math.floor(accFrameCount / math.max(accFpsElapsed, 0.001) + 0.5)
        AccountMonitorLabels.FPS.Text = "FPS: " .. tostring(fps)
        accFrameCount = 0
        accFpsElapsed = 0
    end
end)

--========================================================
-- ПЕРЕКЛЮЧЕНИЕ ВКЛАДОК
--========================================================

local function setTab(tab)
CurrentTab=tab
updateTab()

if tab=="ESP" then  
    buildESPPage()  
elseif tab=="Игрок" then  
    buildPlayerPage()  
elseif tab=="Телепорт" then  
    buildTeleportPage()  
elseif tab=="Телеметрия" then  
    buildTelemetryPage()  
elseif tab=="Графика" then
    buildGraphicsPage()
elseif tab=="Запись" then
    buildRecorderPage()
elseif tab=="Аккаунт" then
    buildAccountPage()
end

end

connect(ESPButton.Activated,function()
setTab("ESP")
end)

connect(PlayerButton.Activated,function()
setTab("Игрок")
end)

connect(TeleportButton.Activated,function()
setTab("Телепорт")
end)

connect(TelemetryButton.Activated,function()
setTab("Телеметрия")
end)

connect(AccountButton.Activated,function()
setTab("Аккаунт")
end)

connect(GraphicsButton.Activated,function()
setTab("Графика")
end)

connect(RecorderButton.Activated,function()
setTab("Запись")
end)

--========================================================
-- ОЧИСТКА
--========================================================

local function cleanup()
if shuttingDown then return end
saveSettings()
if RecorderMode == "recording" then stopRecording() end
if RecorderMode == "playing" then stopPlayback() end
shuttingDown=true

stopFly()  
stopNoclip()  
restoreFPSBoost()

PlayerSettings.Sprint=false  
PlayerSettings.Jump=false  

local hum=getHumanoid()  

if hum then  
    hum.WalkSpeed=originalWalkSpeed  
    hum.UseJumpPower=originalUseJumpPower  
    hum.JumpPower=originalJumpPower  
    hum.PlatformStand=false  
end  

for inst in pairs(tracked) do  
    removeRecord(inst)  
end  

if ESPFolder and ESPFolder.Parent then  
    ESPFolder:Destroy()  
end  

if FlightGui and FlightGui.Parent then  
    FlightGui:Destroy()  
end  

for _,c in ipairs(Connections) do  
    pcall(function()  
        c:Disconnect()  
    end)  
end  

table.clear(Connections)  

if Screen and Screen.Parent then  
    Screen:Destroy()  
end

end

connect(CloseButton.Activated,cleanup)

--========================================================
-- РЕСПАВН
--========================================================

connect(LocalPlayer.CharacterAdded,function(character)
task.wait(.7)

if shuttingDown or not Screen.Parent then return end  

local hum=character:WaitForChild("Humanoid",5)  
if not hum or shuttingDown then return end  

originalWalkSpeed=hum.WalkSpeed  
originalJumpPower=hum.JumpPower  
originalUseJumpPower=hum.UseJumpPower  

if PlayerSettings.Sprint then  
    hum.WalkSpeed=PlayerSettings.SprintSpeed  
end  

if PlayerSettings.Jump then  
    hum.UseJumpPower=true  
    hum.JumpPower=PlayerSettings.JumpPower  
end  

if PlayerSettings.Noclip then  
    startNoclip()  
end  

if PlayerSettings.Fly then  
    startFly()  
end

end)

connect(Workspace:GetPropertyChangedSignal("CurrentCamera"),function()
if not shuttingDown and Workspace.CurrentCamera and ESPFolder.Parent then
ESPFolder.Parent=Workspace.CurrentCamera
end
end)

connect(RunService.Heartbeat,function()
if shuttingDown then return end

for inst,rec in pairs(tracked) do  
    if not inst.Parent or not rec.root or not rec.root.Parent then  
        removeRecord(inst)  
    elseif rec.label then  
        rec.label.Text=buildText(rec)  
    end  
end

end)

connect(Players.PlayerAdded,function(plr)
connect(plr.CharacterAdded,function()
task.wait(.8)

if not shuttingDown and Settings.Players then  
        playerScan()  
    end  
end)

end)

connect(Players.PlayerRemoving,function()
if Settings.Players then
playerScan()
end
end)

task.spawn(function()
while Screen.Parent and not shuttingDown do
task.wait(Settings.ScanInterval)

if shuttingDown or not Screen.Parent then break end  

    if Settings.NPCs or Settings.Vehicles or Settings.Prompts  
    or Settings.Interior or Settings.Objects then  
        worldScan()  
    end  

    if Settings.Players then  
        playerScan()  
    end  
end

end)

setTab("ESP")
updateHUDVisibility()

-- Восстанавливаем активные функции после создания интерфейса.
task.spawn(function()
    task.wait(0.6)
    if shuttingDown or not Screen.Parent then return end

    local hum = getHumanoid()
    if hum then
        originalWalkSpeed = hum.WalkSpeed
        originalJumpPower = hum.JumpPower
        originalUseJumpPower = hum.UseJumpPower
    end

    if PlayerSettings.Sprint then setSprint(true) end
    if PlayerSettings.Jump then setJump(true) end
    if PlayerSettings.Noclip then setNoclip(true) end
    if PlayerSettings.Fly then setFly(true) end

    if FPSBoostEnabled and FPSBoostLevel > 0 then
        applyFPSBoost(FPSBoostLevel)
    end

    if Settings.Players or Settings.NPCs or Settings.Vehicles
        or Settings.Prompts or Settings.Interior or Settings.Objects then
        refreshAll()
    end
    saveSettings()
end)

print("[WS] SCRIPT ALL LOADED | DEVICE: "..(IsMobile and "MOBILE" or "PC"))
end

local __ws_ok, __ws_err = pcall(__WS_MAIN__)
if not __ws_ok then
    warn("[WS SCRIPT ERROR] " .. tostring(__ws_err))
end
