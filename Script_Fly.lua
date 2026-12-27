local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local Rayfield = loadstring(game:HttpGet("https://sirius.menu/gen2"))()

local Window = Rayfield:CreateWindow({
    name = "Immie Hub",
    subtitle = "Backstreet Survival",
    sidebarLayout = true,
})

local Tab = Window:CreateTab({
    name = "Игроки",
    icon = 93364949241311,
})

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
MovementTab:CreateSlider({
    name = "Скорость ходьбы",
    range = {16, 200},
    increment = 1,
    suffix = " ед.",
    currentValue = 16,
    callback = function(value)
        currentWalkSpeed = value
        local character = LocalPlayer.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if humanoid then humanoid.WalkSpeed = value end
    end,
})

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

MovementTab:CreateSlider({
    name = "Скорость полёта",
    range = {10, 150},
    increment = 5,
    suffix = " ед.",
    currentValue = 60,
    callback = function(value) flySpeed = value end,
})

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

-- BeanCo tabs and points
local TeleportTab = Window:CreateTab({name = "Телепорт", icon = 6031075938})
local WorkTab = Window:CreateTab({name = "Работа", icon = 6031075938})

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
        Rayfield:Notify({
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
            Rayfield:Notify({
                Title = "Телепорт",
                Content = "Ты перемещён к заводу BeanCo.",
                Duration = 2,
            })
        end
    end,
})

WorkTab:CreateSection({name = "Рабочий цикл BeanCo"})

local function createWorkTeleportButton(buttonName, targetPosition)
    WorkTab:CreateButton({
        name = buttonName,
        callback = function()
            if teleportToPoint(targetPosition) then
                Rayfield:Notify({
                    Title = "Работа BeanCo",
                    Content = "Ты рядом с точкой взаимодействия. Нажми игровую кнопку вручную.",
                    Duration = 3,
                })
            end
        end,
    })
end

WorkTab:CreateButton({
    name = "ТЕСТ: перейти и начать работу",
    callback = function()
        if not teleportToPoint(BeanCoPoints.start) then return end
        task.wait(0.7)
        local character = LocalPlayer.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if not root then return end

        local nearestPrompt = nil
        local nearestDistance = math.huge
        for _, object in ipairs(workspace:GetDescendants()) do
            if object:IsA("ProximityPrompt") and object.Enabled then
                local parent = object.Parent
                local promptText = string.lower(
                    tostring(object.ActionText) .. " " ..
                    tostring(object.ObjectText) .. " " ..
                    tostring(object.Name)
                )
                if string.find(promptText, "начать", 1, true)
                    or string.find(promptText, "фабрик", 1, true)
                    or string.find(promptText, "start", 1, true) then
                    local part = parent
                    if part and not part:IsA("BasePart") then
                        part = part:FindFirstAncestorWhichIsA("BasePart")
                    end
                    if part then
                        local distance = (root.Position - part.Position).Magnitude
                        if distance <= 18 and distance < nearestDistance then
                            nearestDistance = distance
                            nearestPrompt = object
                        end
                    end
                end
            end
        end

        if nearestPrompt and typeof(fireproximityprompt) == "function" then
            local ok = pcall(function() fireproximityprompt(nearestPrompt) end)
            Rayfield:Notify({
                Title = "Тест BeanCo",
                Content = ok and "Команда взаимодействия отправлена. Проверь, началась ли работа."
                    or "Не удалось активировать взаимодействие. Нажми игровую кнопку вручную.",
                Duration = 4,
            })
        else
            Rayfield:Notify({
                Title = "Тест BeanCo",
                Content = "Подходящий ProximityPrompt не найден. Возможно, игра использует собственную кнопку взаимодействия. Нажми её вручную.",
                Duration = 5,
            })
        end
    end,
})

-- TEST 2: start the shift, then collect the available bags.
local function activateNearbyPrompt(position, keywords, maxDistance)
    if not teleportToPoint(position) then
        return false, "Персонаж не найден"
    end
    task.wait(0.8)
    local character = LocalPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then return false, "Персонаж не найден" end

    local bestPrompt = nil
    local bestDistance = math.huge
    for _, object in ipairs(workspace:GetDescendants()) do
        if object:IsA("ProximityPrompt") and object.Enabled then
            local promptText = string.lower(
                tostring(object.ActionText) .. " " ..
                tostring(object.ObjectText) .. " " ..
                tostring(object.Name)
            )
            local matches = false
            for _, keyword in ipairs(keywords) do
                if string.find(promptText, keyword, 1, true) then
                    matches = true
                    break
                end
            end
            if matches then
                local part = object.Parent
                if part and not part:IsA("BasePart") then
                    part = part:FindFirstAncestorWhichIsA("BasePart")
                end
                if part then
                    local distance = (root.Position - part.Position).Magnitude
                    if distance <= maxDistance and distance < bestDistance then
                        bestDistance = distance
                        bestPrompt = object
                    end
                end
            end
        end
    end

    if not bestPrompt then return false, "Рядом не найдено подходящее взаимодействие" end
    if typeof(fireproximityprompt) ~= "function" then
        return false, "Delta не поддерживает автоматическое нажатие ProximityPrompt"
    end
    local ok = pcall(function() fireproximityprompt(bestPrompt) end)
    if not ok then return false, "Не удалось нажать взаимодействие" end
    return true, "Взаимодействие отправлено"
end

WorkTab:CreateButton({
    name = "ТЕСТ 2: начать работу и взять мешки",
    callback = function()
        local started, startMessage = activateNearbyPrompt(
            BeanCoPoints.start,
            {"начать", "фабрик", "start"},
            18
        )
        if not started then
            Rayfield:Notify({Title = "Тест 2 — запуск", Content = startMessage, Duration = 4})
            return
        end
        task.wait(1.2)
        local pickedUp, pickupMessage = activateNearbyPrompt(
            BeanCoPoints.bags,
            {"ингредиент", "мешок", "получить", "ingredient", "bag"},
            18
        )
        Rayfield:Notify({
            Title = "Тест 2 — BeanCo",
            Content = pickedUp
                and "Запуск выполнен, нажатие получения мешков отправлено. Проверь, появились ли мешки в руках."
                or ("Работа запущена, но мешки не получены: " .. pickupMessage),
            Duration = 6,
        })
    end,
})

-- ТЕСТ 3: сдача мешков BeanCo
WorkTab:CreateSection({name = "ТЕСТ 3 — СДАЧА МЕШКОВ"})
WorkTab:CreateButton({
    name = "ТЕСТ 3: сдать мешки",
    callback = function()
        if not teleportToPoint(BeanCoPoints.deposit) then return end
        task.wait(0.8)

        if typeof(fireproximityprompt) ~= "function" then
            Rayfield:Notify({
                Title = "Тест 3 — BeanCo",
                Content = "Delta не поддерживает автоматическое нажатие ProximityPrompt.",
                Duration = 5,
            })
            return
        end

        -- На точке сдачи используем ближайший доступный prompt без проверки текста:
        -- игра может показывать для получения и сдачи одинаковую кнопку.
        local sent = 0
        for attempt = 1, 2 do
            local character = LocalPlayer.Character
            local root = character and character:FindFirstChild("HumanoidRootPart")
            if not root then break end

            local nearestPrompt = nil
            local nearestDistance = math.huge
            for _, object in ipairs(workspace:GetDescendants()) do
                if object:IsA("ProximityPrompt") and object.Enabled then
                    local part = object.Parent
                    if part and not part:IsA("BasePart") then
                        part = part:FindFirstAncestorWhichIsA("BasePart")
                    end
                    if part then
                        local distance = (root.Position - part.Position).Magnitude
                        local allowedDistance = math.min(18, object.MaxActivationDistance + 2)
                        if distance <= allowedDistance and distance < nearestDistance then
                            nearestDistance = distance
                            nearestPrompt = object
                        end
                    end
                end
            end

            if not nearestPrompt then
                Rayfield:Notify({
                    Title = "Тест 3 — BeanCo",
                    Content = "Рядом с точкой сдачи не найдено доступное взаимодействие.",
                    Duration = 5,
                })
                break
            end

            local ok = pcall(function()
                fireproximityprompt(nearestPrompt)
            end)
            if not ok then
                Rayfield:Notify({Title = "Тест 3 — BeanCo", Content = "Не удалось отправить нажатие.", Duration = 5})
                break
            end
            sent += 1
            task.wait(0.7)
        end

        Rayfield:Notify({
            Title = "Тест 3 — BeanCo",
            Content = "Отправлено нажатий: " .. sent .. " из 2. Проверь, принял ли конвейер мешки.",
            Duration = 5,
        })
    end,
})

-- ТЕСТ 4: РЕМОНТ КОНВЕЙЕРОВ
WorkTab:CreateSection({name = "ТЕСТ 4 — РЕМОНТ КОНВЕЙЕРОВ"})

local function findPromptByPath(path)
    local current = workspace

    for _, name in ipairs(path) do
        current = current:FindFirstChild(name)
        if not current then
            return nil
        end
    end

    if current:IsA("ProximityPrompt") then
        return current
    end

    return nil
end

local function findRepairPromptNear(position, maxDistance)
    local bestPrompt = nil
    local bestDistance = math.huge

    for _, object in ipairs(workspace:GetDescendants()) do
        if object:IsA("ProximityPrompt") and object.Enabled then
            local action = string.lower(tostring(object:GetAttribute("Action") or ""))
            local actionText = string.lower(tostring(object.ActionText))
            local objectText = string.lower(tostring(object.ObjectText))

            local isRepair =
                action == "conveyorfix"
                or string.find(actionText, "control", 1, true)
                or string.find(objectText, "fix", 1, true)

            if isRepair then
                local part = object.Parent

                if part and not part:IsA("BasePart") then
                    part = part:FindFirstAncestorWhichIsA("BasePart")
                end

                if part then
                    local distance = (position - part.Position).Magnitude

                    if distance <= maxDistance and distance < bestDistance then
                        bestDistance = distance
                        bestPrompt = object
                    end
                end
            end
        end
    end

    return bestPrompt, bestDistance
end

local function testConveyorRepair(number, targetPosition)
    if not teleportToPoint(targetPosition) then
        return
    end

    task.wait(0.8)

    local prompt = nil

    prompt = findPromptByPath({
        "Map",
        "ScriptObjects",
        "Factory",
        "FactoryConveyor",
        "Console",
        "Console" .. tostring(number),
        "RepairPrompt"
    })

    if not prompt then
        Rayfield:Notify({
            Title = "Тест 4 — аппарат №" .. number,
            Content = "Ремонтный ProximityPrompt не найден. Ничего не нажималось.",
            Duration = 5,
        })
        return
    end

    if not prompt.Enabled then
        Rayfield:Notify({
            Title = "Тест 4 — аппарат №" .. number,
            Content = "Ремонтное взаимодействие найдено, но оно отключено.",
            Duration = 5,
        })
        return
    end

    if typeof(fireproximityprompt) ~= "function" then
        Rayfield:Notify({
            Title = "Тест 4",
            Content = "Delta не поддерживает автоматическое нажатие ProximityPrompt.",
            Duration = 5,
        })
        return
    end

    local ok = pcall(function()
        fireproximityprompt(prompt)
    end)

    Rayfield:Notify({
        Title = "Тест 4 — аппарат №" .. number,
        Content = ok
            and "Одно нажатие ремонта отправлено. Проверь, починился ли аппарат."
            or "Не удалось активировать ремонт.",
        Duration = 5,
    })
end

-- ТЕСТ 5: АВТОМОНИТОРИНГ И АВТОРЕМОНТ ДВУХ АППАРАТОВ
WorkTab:CreateSection({name = "ТЕСТ 5 — АВТОМОНИТОРИНГ И АВТОРЕМОНТ"})

local detectorEnabled = false
local detectorRunId = 0
local detectorStatusGui = nil
local previousConveyorStates = {}
local autoRepairHandled = {}
local repairQueue = {}
local repairQueued = {}
local repairWorkerRunning = false
local currentRepairMessage = "Ожидание поломок"

local function getConveyorRepairPrompt(number)
    return findPromptByPath({
        "Map", "ScriptObjects", "Factory", "FactoryConveyor",
        "Console", "Console" .. tostring(number), "RepairPrompt"
    })
end

local function getConveyorStatus(number)
    local prompt = getConveyorRepairPrompt(number)

    if not prompt then
        return "НЕ НАЙДЕН — RepairPrompt отсутствует по известному пути.", nil
    end

    if prompt.Enabled then
        return "СЛОМАН — RepairPrompt.Enabled = true.", true
    end

    return "ИСПРАВЕН — RepairPrompt.Enabled = false.", false
end

local function showDetectorStatus(message)
    local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if not playerGui then return end

    if not detectorStatusGui or not detectorStatusGui.Parent then
        detectorStatusGui = Instance.new("ScreenGui")
        detectorStatusGui.Name = "ImmieDetectorStatus"
        detectorStatusGui.ResetOnSpawn = false
        detectorStatusGui.DisplayOrder = 999
        detectorStatusGui.Parent = playerGui

        local frame = Instance.new("Frame")
        frame.Name = "Panel"
        frame.Size = UDim2.new(0, 330, 0, 138)
        frame.Position = UDim2.new(0, 12, 0.5, 0)
        frame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
        frame.BackgroundTransparency = 0.1
        frame.Parent = detectorStatusGui

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 8)
        corner.Parent = frame

        local label = Instance.new("TextLabel")
        label.Name = "Status"
        label.Size = UDim2.new(1, -16, 1, -12)
        label.Position = UDim2.new(0, 8, 0, 6)
        label.BackgroundTransparency = 1
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
        label.TextSize = 14
        label.Font = Enum.Font.Gotham
        label.TextWrapped = true
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.TextYAlignment = Enum.TextYAlignment.Center
        label.Parent = frame
    end

    local panel = detectorStatusGui:FindFirstChild("Panel")
    local label = panel and panel:FindFirstChild("Status")
    if label then label.Text = message end
end

local function updateConveyorMonitor()
    local status1, state1 = getConveyorStatus(1)
    local status2, state2 = getConveyorStatus(2)

    showDetectorStatus(
        "АВТОМОНИТОРИНГ: " .. (detectorEnabled and "ВКЛ" or "ВЫКЛ") ..
        "\nАппарат №1: " .. status1 ..
        "\nАппарат №2: " .. status2 ..
        "\nРемонт: " .. currentRepairMessage
    )

    for number = 1, 2 do
        local state = (number == 1) and state1 or state2

        if state == false then
            autoRepairHandled[number] = nil
        elseif state == true
            and detectorEnabled
            and not autoRepairHandled[number]
            and not repairQueued[number] then
            autoRepairHandled[number] = true
            repairQueued[number] = true
            table.insert(repairQueue, number)
            currentRepairMessage = "Аппарат №" .. number .. " обнаружен сломанным — ставлю в очередь"
            Rayfield:Notify({
                Title = "Обнаружена поломка",
                Content = "Аппарат №" .. number .. " сломан. Добавляю его в очередь авторемонта.",
                Duration = 5,
            })
        end

        previousConveyorStates[number] = state
    end
end

local function repairConveyorAutomatically(number)
    -- Используем те же координаты, что и в рабочем ТЕСТЕ 4.
    local targetPosition = (number == 1) and BeanCoPoints.repair1 or BeanCoPoints.repair2
    currentRepairMessage = "Готовлю телепорт к аппарату №" .. tostring(number)
    updateConveyorMonitor()

    -- Диагностика: если эта надпись появилась, очередь действительно дошла до ремонта.
    Rayfield:Notify({
        Title = "Авторемонт",
        Content = "Поломка аппарата №" .. tostring(number) .. ". Перемещаюсь к его панели.",
        Duration = 4,
    })

    local teleported = teleportToPoint(targetPosition)
    if not teleported then
        currentRepairMessage = "Телепорт к аппарату №" .. number .. " не выполнен: персонаж не найден"
        return false, currentRepairMessage
    end

    currentRepairMessage = "Телепорт к аппарату №" .. number .. " выполнен — ожидаю 0,8 сек."
    updateConveyorMonitor()
    task.wait(0.8)

    -- Берём Prompt тем же способом, что использует рабочая кнопка ТЕСТ 4.
    local prompt = findPromptByPath({
        "Map",
        "ScriptObjects",
        "Factory",
        "FactoryConveyor",
        "Console",
        "Console" .. tostring(number),
        "RepairPrompt"
    })

    if not prompt then
        currentRepairMessage = "После телепорта не найден RepairPrompt аппарата №" .. number
        return false, currentRepairMessage
    end

    if not prompt.Enabled then
        currentRepairMessage = "Аппарат №" .. number .. " уже исправен"
        return true, currentRepairMessage
    end

    if typeof(fireproximityprompt) ~= "function" then
        currentRepairMessage = "Нет fireproximityprompt для ремонта"
        return false, currentRepairMessage
    end

    for attempt = 1, 2 do
        -- Повторно получаем именно RepairPrompt выбранного аппарата.
        prompt = findPromptByPath({
            "Map", "ScriptObjects", "Factory", "FactoryConveyor",
            "Console", "Console" .. tostring(number), "RepairPrompt"
        })
        if not prompt or not prompt.Enabled then break end

        local ok, err = pcall(function()
            fireproximityprompt(prompt)
        end)
        if not ok then
            currentRepairMessage = "Ошибка нажатия панели №" .. number .. ": " .. tostring(err)
            return false, currentRepairMessage
        end
        task.wait(1)
    end

    prompt = findPromptByPath({
        "Map", "ScriptObjects", "Factory", "FactoryConveyor",
        "Console", "Console" .. tostring(number), "RepairPrompt"
    })

    if prompt and not prompt.Enabled then
        autoRepairHandled[number] = nil
        currentRepairMessage = "Аппарат №" .. number .. " успешно починен"
        return true, currentRepairMessage
    end

    currentRepairMessage = "До панели аппарата №" .. number .. " дошёл, но ремонт не подтвердился"
    return false, currentRepairMessage
end

local function startRepairQueueWorker()
    if repairWorkerRunning or not detectorEnabled or #repairQueue == 0 then
        return
    end

    repairWorkerRunning = true
    task.spawn(function()
        while detectorEnabled and #repairQueue > 0 do
            local number = table.remove(repairQueue, 1)
            repairQueued[number] = nil

            currentRepairMessage = "ОЧЕРЕДЬ ЗАПУЩЕНА: аппарат №" .. tostring(number)
            showDetectorStatus(
                "АВТОМОНИТОРИНГ: ВКЛ" ..
                "\nАппарат №1: " .. select(1, getConveyorStatus(1)) ..
                "\nАппарат №2: " .. select(1, getConveyorStatus(2)) ..
                "\nРемонт: " .. currentRepairMessage
            )
            Rayfield:Notify({
                Title = "Авторемонт: запуск",
                Content = "Очередь запустилась для аппарата №" .. tostring(number) .. ". Сейчас выполняю телепорт.",
                Duration = 5,
            })

            local callOk, repairSuccess, message = pcall(function()
                -- Вызываем тот же teleportToPoint, который использует рабочая кнопка ТЕСТ 4.
                local target = (number == 1) and BeanCoPoints.repair1 or BeanCoPoints.repair2
                currentRepairMessage = "ВЫЗЫВАЮ ТЕЛЕПОРТ к аппарату №" .. tostring(number)
                showDetectorStatus("АВТОРЕМОНТ: " .. currentRepairMessage)

                local moved = teleportToPoint(target)
                if not moved then
                    return false, "Телепорт не выполнен: HumanoidRootPart не найден"
                end

                currentRepairMessage = "ТЕЛЕПОРТ ВЫЗВАН для аппарата №" .. tostring(number)
                showDetectorStatus("АВТОРЕМОНТ: " .. currentRepairMessage)
                Rayfield:Notify({
                    Title = "Телепорт",
                    Content = "Команда перемещения к панели аппарата №" .. tostring(number) .. " выполнена.",
                    Duration = 4,
                })

                task.wait(0.8)
                local prompt = getConveyorRepairPrompt(number)
                if not prompt then
                    return false, "После телепорта RepairPrompt аппарата №" .. tostring(number) .. " не найден"
                end
                if not prompt.Enabled then
                    return true, "Аппарат №" .. tostring(number) .. " уже исправен"
                end
                if typeof(fireproximityprompt) ~= "function" then
                    return false, "fireproximityprompt недоступен"
                end

                for attempt = 1, 2 do
                    prompt = getConveyorRepairPrompt(number)
                    if not prompt or not prompt.Enabled then break end
                    fireproximityprompt(prompt)
                    task.wait(1)
                end

                prompt = getConveyorRepairPrompt(number)
                if prompt and not prompt.Enabled then
                    autoRepairHandled[number] = nil
                    return true, "Аппарат №" .. tostring(number) .. " успешно починен"
                end
                return false, "Телепорт выполнен, но ремонт аппарата №" .. tostring(number) .. " не подтвердился"
            end)

            if not callOk then
                local runtimeError = tostring(repairSuccess)
                repairSuccess = false
                message = "Ошибка авторемонта: " .. runtimeError
            end
            if type(message) ~= "string" then
                message = repairSuccess and "Ремонт завершён" or "Не удалось выполнить авторемонт"
            end

            currentRepairMessage = message
            if not repairSuccess then
                autoRepairHandled[number] = nil
            end
            updateConveyorMonitor()
            Rayfield:Notify({
                Title = repairSuccess and "Авторемонт завершён" or "Авторемонт остановлен",
                Content = currentRepairMessage,
                Duration = 6,
            })
            task.wait(repairSuccess and 0.5 or 2)
        end

        repairWorkerRunning = false
        if detectorEnabled and #repairQueue > 0 then
            startRepairQueueWorker()
        end
    end)
end

local function stopDetector()
    detectorEnabled = false
    detectorRunId += 1
    table.clear(repairQueue)
    table.clear(repairQueued)
    repairWorkerRunning = false

    if detectorStatusGui then
        detectorStatusGui:Destroy()
        detectorStatusGui = nil
    end
end

WorkTab:CreateButton({
    name = "Проверить оба аппарата сейчас",
    callback = function()
        local status1 = getConveyorStatus(1)
        local status2 = getConveyorStatus(2)
        showDetectorStatus("РАЗОВАЯ ПРОВЕРКА\nАппарат №1: " .. status1 .. "\nАппарат №2: " .. status2)
        Rayfield:Notify({
            Title = "Проверка аппаратов",
            Content = "Оба RepairPrompt проверены без телепортации.",
            Duration = 4,
        })
    end,
})

WorkTab:CreateToggle({
    name = "Автомониторинг + авторемонт (0.30 сек.)",
    currentValue = false,
    callback = function(value)
        if value then
            detectorEnabled = true
            detectorRunId += 1
            local thisRun = detectorRunId
            previousConveyorStates = {}
            autoRepairHandled = {}
            repairQueue = {}
            repairQueued = {}
            currentRepairMessage = "Ожидание поломок"

            -- Мгновенно обновляем панель при смене Enabled, не только по таймеру.
            for number = 1, 2 do
                local watchedPrompt = getConveyorRepairPrompt(number)
                if watchedPrompt then
                    watchedPrompt:GetPropertyChangedSignal("Enabled"):Connect(function()
                        if detectorEnabled then
                            updateConveyorMonitor()
                            startRepairQueueWorker()
                        end
                    end)
                end
            end

            updateConveyorMonitor()
            startRepairQueueWorker()

            task.spawn(function()
                while detectorEnabled and detectorRunId == thisRun do
                    task.wait(0.30)
                    if not detectorEnabled or detectorRunId ~= thisRun then break end
                    updateConveyorMonitor()
                    startRepairQueueWorker()
                end
            end)

            Rayfield:Notify({
                Title = "Автомониторинг + авторемонт",
                Content = "Проверяю оба аппарата каждые 0,30 сек. При поломке автоматически перемещусь к панели и нажму ремонт.",
                Duration = 5,
            })
        else
            stopDetector()
            Rayfield:Notify({
                Title = "Автомониторинг",
                Content = "Мониторинг и очередь авторемонта выключены.",
                Duration = 3,
            })
        end
    end,
})

WorkTab:CreateButton({
    name = "ТЕСТ 5: разовая проверка аппарата №1",
    callback = function()
        local status = getConveyorStatus(1)
        Rayfield:Notify({Title = "Аппарат №1", Content = status, Duration = 5})
    end,
})

WorkTab:CreateButton({
    name = "ТЕСТ 5: разовая проверка аппарата №2",
    callback = function()
        local status = getConveyorStatus(2)
        Rayfield:Notify({Title = "Аппарат №2", Content = status, Duration = 5})
    end,
})

WorkTab:CreateButton({
    name = "ТЕСТ 4: ремонт аппарата №1",
    callback = function()
        testConveyorRepair(1, BeanCoPoints.repair1)
    end,
})

WorkTab:CreateButton({
    name = "ТЕСТ 4: ремонт аппарата №2",
    callback = function()
        testConveyorRepair(2, BeanCoPoints.repair2)
    end,
})

createWorkTeleportButton("Перейти к началу / завершению работы", BeanCoPoints.start)
createWorkTeleportButton("Перейти к получению мешков", BeanCoPoints.bags)
createWorkTeleportButton("Перейти к сдаче мешков", BeanCoPoints.deposit)
createWorkTeleportButton("Перейти к панели конвейера №1", BeanCoPoints.repair1)
createWorkTeleportButton("Перейти к панели конвейера №2", BeanCoPoints.repair2)

WorkTab:CreateSection({name = "Порядок работы"})
WorkTab:CreateParagraph({
    Title = "BeanCo",
    Content = "1. Начни работу и получи мешки.  2. Сдай мешки по одному.  3. Нажми Test 5 для проверки поломок.  4. Если аппарат отмечен как сломанный, используй соответствующую кнопку Test 4 для ремонта.",
})
