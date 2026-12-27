local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local Rayfield = loadstring(game:HttpGet("https://sirius.menu/gen2"))()

-- Совместимое уведомление: в некоторых сборках Rayfield метода Notify нет.
local function safeNotify(data)
    if Rayfield and type(Rayfield.Notify) == "function" then
        pcall(function()
            Rayfield:Notify(data)
        end)
    end
end

local Window = Rayfield:CreateWindow({
    name = "Immie Hub",
    subtitle = "Backstreet Survival",
    sidebarLayout = true,
})

local Tab = Window:CreateTab({
    name = "Игроки",
    icon = 93364949241311,
})

local WorkTab = Window:CreateTab({name = "Работа", icon = 6031075938})

local ESPFolder = Instance.new("Folder")
ESPFolder.Name = "_ImmieHubESP"
ESPFolder.Parent = Camera

local ESPEnabled = false
local selectedIndex = 1
local players = {}

local function refreshPlayers()
    players = Players:GetPlayers()
    if #players == 0 then
        selectedIndex = 1
    else
        selectedIndex = math.clamp(selectedIndex, 1, #players)
    end
end

local function getSelectedPlayer()
    refreshPlayers()
    return players[selectedIndex]
end

local function clearESP()
    ESPFolder:ClearAllChildren()
end

local function createESP(player)
    if not ESPEnabled then return end

    local character = player.Character
    if not character then return end

    local root = character:FindFirstChild("HumanoidRootPart")
    if not root then return end

    local old = ESPFolder:FindFirstChild(tostring(player.UserId))
    if old then old:Destroy() end

    local container = Instance.new("Folder")
    container.Name = tostring(player.UserId)
    container.Parent = ESPFolder

    local highlight = Instance.new("Highlight")
    highlight.Adornee = character
    highlight.FillColor = player.AccountAge < 14
        and Color3.fromRGB(255, 0, 0)
        or Color3.fromRGB(0, 170, 255)
    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    highlight.FillTransparency = 0.65
    highlight.OutlineTransparency = 0
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Parent = container

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "Info"
    billboard.Adornee = root
    billboard.Size = UDim2.fromOffset(190, 55)
    billboard.StudsOffset = Vector3.new(0, 3.5, 0)
    billboard.AlwaysOnTop = true
    billboard.Parent = container

    local label = Instance.new("TextLabel")
    label.Name = "Label"
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 0.35
    label.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.TextStrokeTransparency = 0
    label.TextScaled = true
    label.Font = Enum.Font.GothamBold
    label.Text = player.Name .. "\nСкорость: 0 | Возраст: " .. player.AccountAge .. " дн."
    label.Parent = billboard
end

local function refreshESP()
    clearESP()
    if not ESPEnabled then return end
    for _, player in ipairs(Players:GetPlayers()) do
        createESP(player)
    end
end

local function spectate(player)
    if not player or not player.Character then return end
    local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
    if humanoid then Camera.CameraSubject = humanoid end
end

local function stopSpectating()
    if not LocalPlayer.Character then return end
    local humanoid = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if humanoid then Camera.CameraSubject = humanoid end
end

local function nextPlayer()
    refreshPlayers()
    if #players == 0 then return end
    selectedIndex += 1
    if selectedIndex > #players then selectedIndex = 1 end
    spectate(getSelectedPlayer())
end

local function previousPlayer()
    refreshPlayers()
    if #players == 0 then return end
    selectedIndex -= 1
    if selectedIndex < 1 then selectedIndex = #players end
    spectate(getSelectedPlayer())
end

Tab:CreateSection({name = "Подсветка игроков"})
Tab:CreateToggle({
    name = "Подсветка игроков",
    flag = "PlayerESP",
    callback = function(value)
        ESPEnabled = value
        refreshESP()
    end,
})

Tab:CreateSection({name = "Переключение игроков"})
Tab:CreateButton({name = "Следующий игрок", callback = nextPlayer})
Tab:CreateButton({name = "Предыдущий игрок", callback = previousPlayer})
Tab:CreateButton({
    name = "Наблюдать за выбранным",
    callback = function() spectate(getSelectedPlayer()) end,
})
Tab:CreateButton({name = "Прекратить наблюдение", callback = stopSpectating})

RunService.RenderStepped:Connect(function()
    if not ESPEnabled then return end
    for _, player in ipairs(Players:GetPlayers()) do
        local container = ESPFolder:FindFirstChild(tostring(player.UserId))
        if container then
            local billboard = container:FindFirstChild("Info")
            local label = billboard and billboard:FindFirstChild("Label")
            local character = player.Character
            local root = character and character:FindFirstChild("HumanoidRootPart")
            if label and root then
                local velocity = root.AssemblyLinearVelocity
                local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
                label.Text = player.Name .. "\nСкорость: " .. math.floor(speed + 0.5)
                    .. " | Возраст: " .. player.AccountAge .. "d"
            elseif character then
                createESP(player)
            end
        elseif player.Character then
            createESP(player)
        end
    end
end)

Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function()
        task.wait(0.5)
        if ESPEnabled then createESP(player) end
    end)
    refreshPlayers()
end)

Players.PlayerRemoving:Connect(function(player)
    local esp = ESPFolder:FindFirstChild(tostring(player.UserId))
    if esp then esp:Destroy() end
    refreshPlayers()
end)

for _, player in ipairs(Players:GetPlayers()) do
    player.CharacterAdded:Connect(function()
        task.wait(0.5)
        if ESPEnabled then createESP(player) end
    end)
end
refreshPlayers()

local MovementTab = Window:CreateTab({
    name = "Передвижение",
    icon = 6031075938,
})

local currentWalkSpeed = 16

LocalPlayer.CharacterAdded:Connect(function(character)
    local humanoid = character:WaitForChild("Humanoid")
    task.wait(0.1)
    humanoid.WalkSpeed = currentWalkSpeed
end)

-- Mobile-friendly Fly
local flyEnabled = false
local flySpeed = 60
local flyConnection
local flyVelocity
local flyGyro
local flyUpHeld = false
local flyDownHeld = false
local flyGui

local function removeFlyGui()
    if flyGui then
        flyGui:Destroy()
        flyGui = nil
    end
    flyUpHeld = false
    flyDownHeld = false
end

local function makeFlyButton(parent, name, text, position, onDown, onUp)
    local button = Instance.new("TextButton")
    button.Name = name
    button.Size = UDim2.fromOffset(76, 58)
    button.Position = position
    button.BackgroundColor3 = Color3.fromRGB(25, 30, 40)
    button.BackgroundTransparency = 0.15
    button.Text = text
    button.TextColor3 = Color3.new(1, 1, 1)
    button.TextScaled = true
    button.Font = Enum.Font.GothamBold
    button.Parent = parent

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 12)
    corner.Parent = button

    button.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseButton1 then
            onDown()
        end
    end)
    button.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseButton1 then
            onUp()
        end
    end)
    return button
end

local function createFlyGui()
    removeFlyGui()
    local playerGui = LocalPlayer:WaitForChild("PlayerGui")
    flyGui = Instance.new("ScreenGui")
    flyGui.Name = "ImmieHubFlyControls"
    flyGui.ResetOnSpawn = false
    flyGui.IgnoreGuiInset = true
    flyGui.Parent = playerGui

    local frame = Instance.new("Frame")
    frame.Name = "VerticalControls"
    frame.Size = UDim2.fromOffset(170, 132)
    frame.Position = UDim2.new(1, -184, 0.58, -66)
    frame.BackgroundTransparency = 1
    frame.Parent = flyGui

    makeFlyButton(frame, "FlyUp", "▲", UDim2.fromOffset(88, 0),
        function() flyUpHeld = true end,
        function() flyUpHeld = false end)
    makeFlyButton(frame, "FlyDown", "▼", UDim2.fromOffset(88, 68),
        function() flyDownHeld = true end,
        function() flyDownHeld = false end)

    local hint = Instance.new("TextLabel")
    hint.Size = UDim2.fromOffset(82, 58)
    hint.Position = UDim2.fromOffset(0, 35)
    hint.BackgroundTransparency = 0.25
    hint.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
    hint.Text = "Движение\nджойстиком"
    hint.TextColor3 = Color3.new(1, 1, 1)
    hint.TextScaled = true
    hint.Font = Enum.Font.Gotham
    hint.Parent = frame
    local hintCorner = Instance.new("UICorner")
    hintCorner.CornerRadius = UDim.new(0, 10)
    hintCorner.Parent = hint
end

local function stopFly()
    flyEnabled = false
    if flyConnection then flyConnection:Disconnect(); flyConnection = nil end
    if flyVelocity then flyVelocity:Destroy(); flyVelocity = nil end
    if flyGyro then flyGyro:Destroy(); flyGyro = nil end
    removeFlyGui()

    local character = LocalPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid then
        humanoid.PlatformStand = false
        humanoid.AutoRotate = true
        humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
    end
end

local function startFly()
    local character = LocalPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not root or not humanoid then return end

    stopFly()
    flyEnabled = true
    humanoid.PlatformStand = false
    humanoid.AutoRotate = false
    humanoid:ChangeState(Enum.HumanoidStateType.Freefall)

    flyVelocity = Instance.new("BodyVelocity")
    flyVelocity.Name = "ImmieHubFlyVelocity"
    flyVelocity.MaxForce = Vector3.new(1e6, 1e6, 1e6)
    flyVelocity.P = 1e4
    flyVelocity.Velocity = Vector3.zero
    flyVelocity.Parent = root

    flyGyro = Instance.new("BodyGyro")
    flyGyro.Name = "ImmieHubFlyGyro"
    flyGyro.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
    flyGyro.P = 5e4
    flyGyro.D = 1e3
    flyGyro.CFrame = workspace.CurrentCamera.CFrame
    flyGyro.Parent = root

    createFlyGui()
    flyConnection = RunService.RenderStepped:Connect(function()
        if not flyEnabled or not root.Parent or not humanoid.Parent then
            stopFly()
            return
        end
        local camera = workspace.CurrentCamera
        local move = humanoid.MoveDirection
        local vertical = (flyUpHeld and 1 or 0) - (flyDownHeld and 1 or 0)
        local direction = Vector3.new(move.X, vertical, move.Z)
        if direction.Magnitude > 1 then direction = direction.Unit end
        flyVelocity.Velocity = direction * flySpeed
        if camera then
            local look = camera.CFrame.LookVector
            local flatLook = Vector3.new(look.X, 0, look.Z)
            if flatLook.Magnitude > 0.01 then
                flyGyro.CFrame = CFrame.lookAt(root.Position, root.Position + flatLook.Unit)
            end
        end
    end)
end

MovementTab:CreateToggle({
    name = "Полёт",
    currentValue = false,
    callback = function(value)
        if value then startFly() else stopFly() end
    end,
})

LocalPlayer.CharacterAdded:Connect(function() stopFly() end)

-- Live player coordinates overlay
local coordinatesEnabled = false
local coordinatesGui
local coordinatesLabel
local coordinatesConnection

local function removeCoordinates()
    if coordinatesConnection then
        coordinatesConnection:Disconnect()
        coordinatesConnection = nil
    end
    if coordinatesGui then
        coordinatesGui:Destroy()
        coordinatesGui = nil
        coordinatesLabel = nil
    end
end

local function startCoordinates()
    removeCoordinates()
    local playerGui = LocalPlayer:WaitForChild("PlayerGui")
    coordinatesGui = Instance.new("ScreenGui")
    coordinatesGui.Name = "ImmieHubCoordinates"
    coordinatesGui.ResetOnSpawn = false
    coordinatesGui.IgnoreGuiInset = true
    coordinatesGui.DisplayOrder = 999
    coordinatesGui.Parent = playerGui

    coordinatesLabel = Instance.new("TextLabel")
    coordinatesLabel.Name = "Coordinates"
    coordinatesLabel.AnchorPoint = Vector2.new(0.5, 0)
    coordinatesLabel.Position = UDim2.new(0.5, 0, 0, 90)
    coordinatesLabel.Size = UDim2.fromOffset(300, 42)
    coordinatesLabel.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    coordinatesLabel.BackgroundTransparency = 0.2
    coordinatesLabel.TextColor3 = Color3.fromRGB(120, 255, 140)
    coordinatesLabel.TextStrokeTransparency = 0.5
    coordinatesLabel.TextSize = 17
    coordinatesLabel.Font = Enum.Font.GothamBold
    coordinatesLabel.Text = "X: --   Y: --   Z: --"
    coordinatesLabel.Parent = coordinatesGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 9)
    corner.Parent = coordinatesLabel

    coordinatesConnection = RunService.RenderStepped:Connect(function()
        if not coordinatesEnabled then return end
        local character = LocalPlayer.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if root and coordinatesLabel then
            local p = root.Position
            coordinatesLabel.Text = string.format("X: %.1f   Y: %.1f   Z: %.1f", p.X, p.Y, p.Z)
        elseif coordinatesLabel then
            coordinatesLabel.Text = "Координаты: персонаж не найден"
        end
    end)
end

MovementTab:CreateToggle({
    name = "Показывать координаты",
    currentValue = false,
    callback = function(value)
        coordinatesEnabled = value
        if value then startCoordinates() else removeCoordinates() end
    end,
})

MovementTab:CreateButton({
    name = "Скопировать координаты",
    callback = function()
        local character = LocalPlayer.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if root and setclipboard then
            local p = root.Position
            pcall(function()
                setclipboard(string.format("X: %.3f, Y: %.3f, Z: %.3f", p.X, p.Y, p.Z))
            end)
        end
    end,
})

LocalPlayer.CharacterAdded:Connect(function()
    if coordinatesEnabled then
        task.wait(0.5)
        startCoordinates()
    end
end)

local noclipEnabled = false
MovementTab:CreateToggle({
    name = "Проходить сквозь стены",
    currentValue = false,
    callback = function(value) noclipEnabled = value end,
})

RunService.Stepped:Connect(function()
    local character = LocalPlayer.Character
    if not character then return end
    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") then
            part.CanCollide = not noclipEnabled
        end
    end
end)

local function getPlayerNames()
    local names = {}
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then table.insert(names, player.Name) end
    end
    return names
end

MovementTab:CreateDropdown({
    name = "Телепорт к игроку",
    options = getPlayerNames(),
    callback = function(playerName)
        local target = Players:FindFirstChild(playerName)
        if not target or not target.Character then return end
        local targetRoot = target.Character:FindFirstChild("HumanoidRootPart")
        local character = LocalPlayer.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if targetRoot and root then root.CFrame = targetRoot.CFrame + Vector3.new(0, 3, 0) end
    end,
})

-- Настройки скорости и прыжка расположены в самом низу вкладки
MovementTab:CreateSlider({
    name = "Скорость полёта",
    range = {10, 150},
    increment = 5,
    suffix = " ед.",
    currentValue = 60,
    callback = function(value) flySpeed = value end,
})

MovementTab:CreateSlider({
    name = "Скорость передвижения",
    range = {16, 200},
    increment = 1,
    suffix = " ед.",
    currentValue = currentWalkSpeed,
    callback = function(value)
        currentWalkSpeed = value
        local character = LocalPlayer.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if humanoid then humanoid.WalkSpeed = value end
    end,
})

local currentJumpHeight = 7.2
MovementTab:CreateSlider({
    name = "Высота прыжка",
    range = {7.2, 100},
    increment = 1,
    suffix = " ед.",
    currentValue = currentJumpHeight,
    callback = function(value)
        currentJumpHeight = value
        local character = LocalPlayer.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            humanoid.UseJumpPower = false
            humanoid.JumpHeight = value
        end
    end,
})

LocalPlayer.CharacterAdded:Connect(function(character)
    local humanoid = character:WaitForChild("Humanoid")
    task.wait(0.1)
    humanoid.UseJumpPower = false
    humanoid.JumpHeight = currentJumpHeight
end)

-- Отдельная скорость плавания: применяется только в состоянии Swimming
local currentSwimSpeed = 16

MovementTab:CreateSlider({
    name = "Скорость плавания",
    range = {16, 200},
    increment = 1,
    suffix = " ед.",
    currentValue = currentSwimSpeed,
    callback = function(value)
        currentSwimSpeed = value
        local character = LocalPlayer.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if humanoid and humanoid:GetState() == Enum.HumanoidStateType.Swimming then
            humanoid.WalkSpeed = value
        end
    end,
})

RunService.Heartbeat:Connect(function()
    local character = LocalPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid then return end

    if humanoid:GetState() == Enum.HumanoidStateType.Swimming then
        if humanoid.WalkSpeed ~= currentSwimSpeed then
            humanoid.WalkSpeed = currentSwimSpeed
        end
    elseif humanoid.WalkSpeed ~= currentWalkSpeed then
        humanoid.WalkSpeed = currentWalkSpeed
    end
end)

local TeleportTab = Window:CreateTab({name = "Телепорт", icon = 6031075938})

local DeleteTab = Window:CreateTab({
    name = "Удаление",
    icon = 6031075938,
})

DeleteTab:CreateButton({
    name = "Удалить охрану пляжа",
    callback = function()
        local npc = workspace.Map.NPC
        local spawnpoints = workspace.Map.ScriptObjects.NPC.Beach_Spawnpoints
        local guard = npc:FindFirstChild("Guard")
        if guard then guard:Destroy() end
        for _, name in ipairs({"Guard1", "Guard2", "Shark1", "Shark2"}) do
            local object = spawnpoints:FindFirstChild(name)
            if object then object:Destroy() end
        end
    end,
})

DeleteTab:CreateButton({
    name = "Удалить машины",
    callback = function()
        local cars = workspace.Map.ScriptObjects:FindFirstChild("Cars")
        if cars then cars:Destroy() end
    end,
})

DeleteTab:CreateButton({
    name = "Удалить акул",
    callback = function()
        local npc = workspace.Map.NPC
        local shark = npc:FindFirstChild("Shark")
        if shark then shark:Destroy() end
        local children = npc:GetChildren()
        local target = children[20]
        if target then target:Destroy() end
        local water = workspace.Map.ScriptObjects:FindFirstChild("Water")
        if water then water:Destroy() end
    end,
})

local GodmodeConnection
DeleteTab:CreateButton({
    name = "Режим бога",
    callback = function()
        local function removeHealthScript()
            local playerScript = workspace:FindFirstChild("playerusingscript")
            if playerScript then
                local healthScript = playerScript:FindFirstChild("Health")
                if healthScript then healthScript:Destroy() end
            end
        end
        removeHealthScript()
        if GodmodeConnection then GodmodeConnection:Disconnect() end
        GodmodeConnection = LocalPlayer.CharacterAdded:Connect(function()
            task.wait(0.5)
            removeHealthScript()
        end)
    end,
})

-- BeanCo points
local BeanCoPoints = {
    factory = Vector3.new(-272.5, 4.0, 159.3),
    start = Vector3.new(-254.4, 4.0, 191.6),
    bags = Vector3.new(-256.1, 4.0, 210.5),
    deposit = Vector3.new(-281.8, 4.0, 235.5),
    repair1 = Vector3.new(-291.9, 4.0, 236.4),
    repair2 = Vector3.new(-304.3, 4.0, 233.1),
}

local function teleportToPoint(position)
    local character = LocalPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then
        safeNotify({
            Title = "Телепорт",
            Content = "Персонаж не найден. Попробуй возродиться.",
            Duration = 4,
        })
        return false
    end
    root.CFrame = CFrame.new(position + Vector3.new(0, 2.5, 0))
    return true
end

TeleportTab:CreateSection({name = "Общие точки"})
TeleportTab:CreateButton({
    name = "Перейти к заводу BeanCo",
    callback = function()
        if teleportToPoint(BeanCoPoints.factory) then
            safeNotify({
                Title = "Телепорт",
                Content = "Ты перемещён к заводу BeanCo.",
                Duration = 2,
            })
        end
    end,
})

-- BEANCO: ОДНА КНОПКА ПОЛНОЙ АВТОМАТИЗАЦИИ
local BeanCoWorkEnabled = false
local BeanCoWorkRunId = 0
local BeanCoWorkStatus = "Остановлено"
local BeanCoMachineLine = ""
local BeanCoLastRepair = "Нет поломок"

-- Проверяет не только переключатель, но и поколение запуска.
-- Это не даёт старому потоку продолжить работу после выключения/повторного включения.
local function isBeanCoRunActive(runId)
    return BeanCoWorkEnabled and BeanCoWorkRunId == runId
end

-- Статус хранится внутри скрипта; экранное окно мониторинга отключено.
local function setBeanCoStatus(message)
    BeanCoWorkStatus = message
end

local function getPromptPart(prompt)
    local part = prompt and prompt.Parent
    if part and not part:IsA("BasePart") then
        part = part:FindFirstAncestorWhichIsA("BasePart")
    end
    return part
end

local function getBeanCoPromptText(prompt)
    local action = string.lower(tostring(prompt.ActionText or ""))
    local object = string.lower(tostring(prompt.ObjectText or ""))
    return action, object, action .. " " .. object
end

-- Ищем нужный ProximityPrompt по тексту и близости к целевой точке.
-- Не ограничиваем поиск расстоянием до персонажа: после телепорта prompt
-- может находиться чуть дальше старых тестовых координат.
local function findBeanCoPrompt(position, maxDistance, matcher)
    local best, bestDistance = nil, math.huge
    for _, object in ipairs(workspace:GetDescendants()) do
        if object:IsA("ProximityPrompt") and object.Enabled and matcher(object) then
            local part = getPromptPart(object)
            if part then
                local distance = position and (position - part.Position).Magnitude or 0
                if distance < bestDistance then
                    best, bestDistance = object, distance
                end
            end
        end
    end
    if best and maxDistance and bestDistance > maxDistance then
        -- Всё равно возвращаем ближайший совпавший prompt: точка телепорта
        -- может немного отличаться от фактического расположения взаимодействия.
        return best
    end
    return best
end

local function findWorkStartPrompt()
    return findBeanCoPrompt(BeanCoPoints.start, 100, function(prompt)
        local action, object, combined = getBeanCoPromptText(prompt)
        return string.find(combined, "start", 1, true) ~= nil
            and string.find(combined, "finish", 1, true) ~= nil
            and string.find(combined, "job", 1, true) ~= nil
    end)
end

local function findBagPickupPrompt()
    return findBeanCoPrompt(BeanCoPoints.bags, 100, function(prompt)
        local action, object, combined = getBeanCoPromptText(prompt)
        return string.find(combined, "get", 1, true) ~= nil
            and string.find(combined, "storage", 1, true) ~= nil
    end)
end

local function findBagDepositPrompt()
    return findBeanCoPrompt(BeanCoPoints.deposit, 100, function(prompt)
        local action, object, combined = getBeanCoPromptText(prompt)
        return string.find(combined, "put", 1, true) ~= nil
            and string.find(combined, "ingredients", 1, true) ~= nil
    end)
end

local function pressBeanCoPrompt(prompt)
    if not prompt or not prompt.Parent then return false, "Взаимодействие не найдено" end
    if typeof(fireproximityprompt) ~= "function" then
        return false, "Нет поддержки fireproximityprompt"
    end
    local ok, err = pcall(function() fireproximityprompt(prompt) end)
    if not ok then return false, tostring(err) end
    return true
end

local function getBrokenConveyorNumber()
    for number = 1, 2 do
        local console = workspace:FindFirstChild("Map")
        console = console and console:FindFirstChild("ScriptObjects")
        console = console and console:FindFirstChild("Factory")
        console = console and console:FindFirstChild("FactoryConveyor")
        console = console and console:FindFirstChild("Console")
        console = console and console:FindFirstChild("Console" .. tostring(number))
        local prompt = console and console:FindFirstChild("RepairPrompt")
        if prompt and prompt:IsA("ProximityPrompt") and prompt.Enabled then
            return number, prompt
        end
    end
    return nil
end

local function repairBeanCoConveyor(number, runId)
    local target = number == 1 and BeanCoPoints.repair1 or BeanCoPoints.repair2
    BeanCoLastRepair = "Обнаружена поломка аппарата №" .. number
    setBeanCoStatus("Перехожу к сломанному аппарату №" .. number)
    if not isBeanCoRunActive(runId) then return false end
    if not teleportToPoint(target) then
        BeanCoLastRepair = "Не удалось телепортироваться к аппарату №" .. number
        return false
    end
    task.wait(0.7)
    if not isBeanCoRunActive(runId) then return false end

    for attempt = 1, 3 do
        if not isBeanCoRunActive(runId) then return false end
        local brokenNumber = getBrokenConveyorNumber()
        if brokenNumber ~= number then
            BeanCoLastRepair = "Аппарат №" .. number .. " уже исправен"
            break
        end
        local console = workspace.Map.ScriptObjects.Factory.FactoryConveyor.Console
        local prompt = console:FindFirstChild("Console" .. tostring(number))
        prompt = prompt and prompt:FindFirstChild("RepairPrompt")
        if not prompt or not prompt.Enabled then break end
        local ok, err = pressBeanCoPrompt(prompt)
        if not ok then
            BeanCoLastRepair = "Ошибка ремонта №" .. number .. ": " .. tostring(err)
            return false
        end
        task.wait(0.55)
        if not isBeanCoRunActive(runId) then return false end
    end

    local console = workspace.Map.ScriptObjects.Factory.FactoryConveyor.Console
    local machine = console:FindFirstChild("Console" .. tostring(number))
    local prompt = machine and machine:FindFirstChild("RepairPrompt")
    if prompt and not prompt.Enabled then
        -- Enabled=false означает, что ремонт засчитан, но анимация ещё может идти.
        BeanCoLastRepair = "Аппарат №" .. number .. " починен — жду окончания анимации"
        task.wait(1)
        if not isBeanCoRunActive(runId) then return false end
        BeanCoLastRepair = "Аппарат №" .. number .. " починен"
        return true
    end
    BeanCoLastRepair = "Ремонт аппарата №" .. number .. " пока не подтверждён"
    return false
end

local function handleBrokenConveyors(runId)
    local number = getBrokenConveyorNumber()
    if not number then return true end
    local repaired = repairBeanCoConveyor(number, runId)
    if repaired then
        task.wait(0.35)
        return isBeanCoRunActive(runId)
    end
    task.wait(0.8)
    return false
end

local function waitWhileChecking(seconds, runId)
    local elapsed = 0
    while elapsed < seconds do
        if not isBeanCoRunActive(runId) then return false end
        local number = getBrokenConveyorNumber()
        if number then
            handleBrokenConveyors(runId)
            -- После ремонта продолжаем внешний цикл, который начнётся со сбора мешков.
            return isBeanCoRunActive(runId)
        end
        local step = math.min(0.1, seconds - elapsed)
        task.wait(step)
        elapsed += step
    end
    return isBeanCoRunActive(runId)
end

local function runBeanCoWork(runId)
    if not isBeanCoRunActive(runId) then return end
    setBeanCoStatus("Подготовка: начало работы / форма")

    -- Start\\Finish job одновременно запускает/завершает смену и переодевает персонажа.
    if not teleportToPoint(BeanCoPoints.start) then
        setBeanCoStatus("Персонаж не найден — ожидание")
        return
    end
    task.wait(0.65)
    if not isBeanCoRunActive(runId) then return end
    local startPrompt = findWorkStartPrompt()
    if startPrompt then
        local ok, err = pressBeanCoPrompt(startPrompt)
        if not ok then
            setBeanCoStatus("Не удалось начать работу: " .. tostring(err))
            return
        end
        task.wait(0.9)
        if not isBeanCoRunActive(runId) then return end
    else
        setBeanCoStatus("Не найден промт Start\\Finish job — проверь точку начала")
        task.wait(1)
        if not isBeanCoRunActive(runId) then return end
    end

    while isBeanCoRunActive(runId) do
        if getBrokenConveyorNumber() then
            handleBrokenConveyors(runId)
            -- После ремонта всегда начинаем заново с получения мешков.
        else
            setBeanCoStatus("Телепорт к ингредиентам и получение мешков")
            if not teleportToPoint(BeanCoPoints.bags) then
                task.wait(0.5)
            else
                task.wait(0.55)
                if not isBeanCoRunActive(runId) then return end
                local gotBags = false
                local pickup = findBagPickupPrompt()
                if pickup then
                    local ok, err = pressBeanCoPrompt(pickup)
                    if ok then
                        gotBags = true
                        setBeanCoStatus("Нажал Get [1 Storage] — перехожу к конвейеру")
                        task.wait(0.35)
                        if not isBeanCoRunActive(runId) then return end
                    else
                        setBeanCoStatus("Не удалось нажать Get [1 Storage]: " .. tostring(err))
                        task.wait(0.8)
                        if not isBeanCoRunActive(runId) then return end
                    end
                else
                    setBeanCoStatus("Не найден промт Get [1 Storage]")
                    task.wait(0.8)
                    if not isBeanCoRunActive(runId) then return end
                end

                if gotBags and isBeanCoRunActive(runId) and not getBrokenConveyorNumber() then
                    task.wait(0.25)
                    if not isBeanCoRunActive(runId) then return end
                    if teleportToPoint(BeanCoPoints.deposit) then
                        task.wait(0.55)
                        if not isBeanCoRunActive(runId) then return end
                        setBeanCoStatus("Нажимаю Put Ingredients до 7 раз")
                        -- До семи быстрых попыток: игра сама примет только доступные мешки.
                        for attempt = 1, 7 do
                            if not isBeanCoRunActive(runId) then return end
                            if getBrokenConveyorNumber() then
                                handleBrokenConveyors(runId)
                                break
                            end
                            local deposit = findBagDepositPrompt()
                            if not deposit then
                                setBeanCoStatus("Не найден промт Put Ingredients")
                                break
                            end
                            local ok, err = pressBeanCoPrompt(deposit)
                            if not ok then
                                setBeanCoStatus("Ошибка сдачи: " .. tostring(err))
                                break
                            end
                            task.wait(0.12)
                            if not isBeanCoRunActive(runId) then return end
                        end
                    end
                end
            end
        end
        -- Небольшая пауза перед новым циклом; при поломке цикл всё равно начинается с мешков.
        if not waitWhileChecking(0.35, runId) then return end
    end
end

WorkTab:CreateToggle({
    name = "BeanCo",
    currentValue = false,
    callback = function(value)
        BeanCoWorkEnabled = value
        BeanCoWorkRunId += 1
        local thisRun = BeanCoWorkRunId
        if value then
                    setBeanCoStatus("Автоматизация запущена")
            safeNotify({Title = "BeanCo", Content = "Автоматический сбор, сдача и ремонт включены.", Duration = 4})
            task.spawn(function()
                local ok, err = pcall(function() runBeanCoWork(thisRun) end)
                if not ok then
                    setBeanCoStatus("Ошибка: " .. tostring(err))
                    safeNotify({Title = "BeanCo", Content = tostring(err), Duration = 6})
                end
            end)
            -- Мониторинг обоих RepairPrompt независимо от текущего этапа.
            task.spawn(function()
                while BeanCoWorkEnabled and BeanCoWorkRunId == thisRun do
                    local broken = getBrokenConveyorNumber()
                    local s1 = broken == 1 and "СЛОМАН" or "исправен"
                    local s2 = broken == 2 and "СЛОМАН" or "исправен"
                    BeanCoMachineLine = "\nАппарат №1: " .. s1 .. " | №2: " .. s2
                    setBeanCoStatus(BeanCoWorkStatus)
                    task.wait(0.30)
                end
            end)
        else
            BeanCoWorkEnabled = false
            setBeanCoStatus("Автоматизация выключена")
            safeNotify({Title = "BeanCo", Content = "Автоматизация остановлена.", Duration = 3})
        end
    end,
})

WorkTab:CreateParagraph({
    Title = "Автоматический цикл",
    Content = "Включи «BeanCo»: Start\\Finish job → Get [1 Storage] → до 7 нажатий Put Ingredients → повтор. Оба аппарата контролируются каждые 0,30 сек.; после ремонта ждёт 1 секунду завершения анимации и начинает цикл заново со сбора мешков.",
})

-- =========================================
-- ПОРТЫ V12
-- =========================================

local PortsEnabled = false
local PortsRunId = 0

local function isPortsActive(runId)
    return PortsEnabled and PortsRunId == runId
end

local function portsNotify(message)
    safeNotify({
        Title = "Порты",
        Content = message,
        Duration = 4
    })
end

-- Проверка владельца корабля
local function getBoatOwnerId(boat)
    if not boat then return nil end

    local attribute = boat:GetAttribute("OwnerUserId")
    if attribute ~= nil then
        return tonumber(attribute)
    end

    for _, name in ipairs({"OwnerUserId", "OwnerId", "UserId"}) do
        local value = boat:FindFirstChild(name, true)

        if value and (
            value:IsA("IntValue")
            or value:IsA("NumberValue")
            or value:IsA("StringValue")
        ) then
            return tonumber(value.Value)
        end
    end

    return nil
end

-- Поиск именно своего BigBoat
local function getMyBigBoat()
    for _, object in ipairs(workspace:GetDescendants()) do
        if object:IsA("Model") and object.Name == "BigBoat" then
            if getBoatOwnerId(object) == LocalPlayer.UserId then
                return object
            end
        end
    end

    return nil
end

-- Контейнер груза
local function getBoatCargoContainer(boat)
    if not boat then return nil end

    return boat:FindFirstChild("CargoRacks", true)
        or boat:FindFirstChild("Loaded", true)
end

-- Подсчёт ящиков в грузе
local function countBoatCrates(boat)
    local container = getBoatCargoContainer(boat)
    if not container then return 0 end

    local found = {}

    for _, object in ipairs(container:GetDescendants()) do
        local name = string.lower(object.Name)

        local isCrate =
            name == "tradercrate"
            or name == "trader_crate"
            or name == "cargo_crate"
            or name == "loadedcrate"
            or name == "box delivery"

        if isCrate then
            local candidate =
                object:IsA("Model")
                or object:IsA("Tool")
                or object:IsA("BasePart")

            if candidate then
                -- Не считаем части одного и того же ящика отдельно.
                local parent = object.Parent
                local hasCrateAncestor = false

                while parent and parent ~= container do
                    local parentName = string.lower(parent.Name)

                    if parentName == "tradercrate"
                        or parentName == "trader_crate"
                        or parentName == "cargo_crate"
                        or parentName == "loadedcrate"
                        or parentName == "box delivery" then
                        hasCrateAncestor = true
                        break
                    end

                    parent = parent.Parent
                end

                if not hasCrateAncestor then
                    found[object] = true
                end
            end
        end
    end

    local count = 0

    for _ in pairs(found) do
        count += 1
    end

    return count
end

-- Проверка ящика в руках
local function isCrateObject(object)
    local name = string.lower(object.Name)

    return name:find("crate", 1, true) ~= nil
        or name:find("box delivery", 1, true) ~= nil
        or name:find("deliverybox", 1, true) ~= nil
end

local function findCrateInHands()
    local character = LocalPlayer.Character
    if not character then return nil end

    for _, object in ipairs(character:GetDescendants()) do
        if isCrateObject(object) then
            if object:IsA("Model")
                or object:IsA("Tool")
                or object:IsA("BasePart") then
                return object
            end
        end
    end

    return nil
end

-- Поиск точки на палубе
local function getBoatPosition(boat)
    if not boat then return nil end

    local names = {
        "CargoRacks",
        "CargoSlot",
        "Loaded"
    }

    for _, name in ipairs(names) do
        local object = boat:FindFirstChild(name, true)

        if object then
            if object:IsA("BasePart") then
                return object.Position
            end

            local part = object:FindFirstChildWhichIsA(
                "BasePart",
                true
            )

            if part then
                return part.Position
            end

            if object:IsA("Model") then
                return object:GetPivot().Position
            end
        end
    end

    local primary = boat.PrimaryPart
        or boat:FindFirstChildWhichIsA("BasePart", true)

    return primary and primary.Position or nil
end

-- Динамическая карта портов
local function getPortsMap()
    local seaRaid = workspace:FindFirstChild("SeaRaid")
    local generated = seaRaid and seaRaid:FindFirstChild("Generated")

    return generated and generated:FindFirstChild("Map1")
end

local function getPortsList()
    local map = getPortsMap()
    local result = {}

    if not map then return result end

    for _, island in ipairs(map:GetChildren()) do
        if island.Name:match("^Island%d+$") then
            if island:FindFirstChild("Trade") then
                table.insert(result, island.Name)
            end
        end
    end

    table.sort(result, function(a, b)
        return a < b
    end)

    return result
end

-- Ищем Deliver crates по всему острову
local function getPortPrompt(island)
    if not island then return nil end

    for _, object in ipairs(island:GetDescendants()) do
        if object:IsA("ProximityPrompt") and object.Enabled then
            local action = string.lower(
                tostring(object.ActionText or "")
            )

            local objectText = string.lower(
                tostring(object.ObjectText or "")
            )

            local combined = action .. " " .. objectText

            if combined:find("deliver", 1, true)
                and (
                    combined:find("crate", 1, true)
                    or combined:find("cargo", 1, true)
                ) then
                return object
            end
        end
    end

    return nil
end

local function getPortPromptPart(prompt)
    local parent = prompt and prompt.Parent
    if not parent then return nil end

    if parent:IsA("BasePart") then
        return parent
    end

    return parent:FindFirstAncestorWhichIsA("BasePart")
end

-- Шаг 1. Ждём, пока игрок возьмёт ящик
local function waitForCrate(runId)
    portsNotify("Жду ящик. Возьми его через Take Order.")

    while isPortsActive(runId) do
        if findCrateInHands() then
            portsNotify("Ящик обнаружен. Ищу твой корабль.")
            return true
        end

        task.wait(0.25)
    end

    return false
end

-- Шаг 2. Телепорт к своему кораблю и ожидание погрузки
local function loadCrateOnBoat(runId)
    if not waitForCrate(runId) then
        return false
    end

    local boat

    while isPortsActive(runId) do
        boat = getMyBigBoat()

        if boat then break end

        portsNotify("Ищу твой BigBoat по OwnerUserId...")
        task.wait(1)
    end

    if not boat then return false end

    local position = getBoatPosition(boat)

    if not position then
        portsNotify("Не удалось определить положение палубы.")
        return false
    end

    local beforeCount = countBoatCrates(boat)

    portsNotify("Нашёл твой корабль. Телепортирую к нему.")

    if not teleportToPoint(position) then
        return false
    end

    portsNotify("Установи ящик на корабль. Жду подтверждения погрузки.")

    -- ВАЖНО: к портам не переходим, пока погрузка не подтверждена.
    while isPortsActive(runId) do
        local currentBoat = getMyBigBoat()

        if currentBoat then
            local currentCount = countBoatCrates(currentBoat)

            if currentCount > beforeCount then
                portsNotify("Погрузка подтверждена! Начинаю доставку.")
                return true
            end
        end

        task.wait(0.3)
    end

    return false
end

-- Шаг 3. Обход портов
local function deliverAtPorts(runId)
    local boat = getMyBigBoat()

    if not boat then
        portsNotify("Твой корабль не найден.")
        return false
    end

    local beforeCount = countBoatCrates(boat)

    if beforeCount <= 0 then
        portsNotify("На корабле нет ящиков.")
        return false
    end

    local ports = getPortsList()

    if #ports == 0 then
        portsNotify("Порты не найдены.")
        return false
    end

    for _, islandName in ipairs(ports) do
        if not isPortsActive(runId) then
            return false
        end

        local map = getPortsMap()
        local island = map and map:FindFirstChild(islandName)

        local prompt = island and getPortPrompt(island)
        local part = getPortPromptPart(prompt)

        if prompt and part then
            portsNotify("Перехожу к " .. islandName)

            if not teleportToPoint(part.Position) then
                return false
            end

            task.wait(0.7)

            if not isPortsActive(runId) then
                return false
            end

            -- Повторный поиск после телепорта
            map = getPortsMap()
            island = map and map:FindFirstChild(islandName)
            prompt = island and getPortPrompt(island)

            if prompt and prompt.Enabled then
                local ok, err = pressBeanCoPrompt(prompt)

                if ok then
                    task.wait(0.8)

                    local currentBoat = getMyBigBoat()
                    local afterCount = currentBoat
                        and countBoatCrates(currentBoat)
                        or 0

                    if afterCount < beforeCount then
                        portsNotify("Сдача подтверждена!")
                        return true
                    end
                else
                    portsNotify(
                        "Ошибка взаимодействия: " .. tostring(err)
                    )
                end
            end
        end
    end

    portsNotify("Обошёл порты. Сдача пока не подтверждена.")
    return false
end

-- Главный цикл
local function runPorts(runId)
    while isPortsActive(runId) do

        -- Сначала погрузка
        local loaded = loadCrateOnBoat(runId)

        if not loaded then
            return
        end

        -- Только после подтверждения погрузки — порты
        while isPortsActive(runId) do
            local boat = getMyBigBoat()

            if not boat then
                portsNotify("Корабль потерян. Повторный поиск.")
                break
            end

            local count = countBoatCrates(boat)

            if count <= 0 then
                portsNotify("Груз пуст. Жду следующий ящик.")
                break
            end

            local delivered = deliverAtPorts(runId)

            if delivered then
                task.wait(0.5)

                local currentBoat = getMyBigBoat()
                local remaining = currentBoat
                    and countBoatCrates(currentBoat)
                    or 0

                if remaining <= 0 then
                    portsNotify("Ящик доставлен. Жду следующий.")
                    break
                end
            else
                task.wait(1)
            end
        end

        task.wait(0.5)
    end
end

WorkTab:CreateSection({
    name = "Автоматизация доставки"
})

WorkTab:CreateToggle({
    name = "Порты",
    currentValue = false,

    callback = function(value)
        PortsEnabled = value
        PortsRunId += 1

        local runId = PortsRunId

        if value then
            portsNotify("Включено. Возьми ящик через Take Order.")

            task.spawn(function()
                local ok, err = pcall(function()
                    runPorts(runId)
                end)

                if not ok and isPortsActive(runId) then
                    PortsEnabled = false
                    PortsRunId += 1

                    portsNotify("Ошибка: " .. tostring(err))
                end
            end)
        else
            portsNotify("Автоматизация остановлена.")
        end
    end
})