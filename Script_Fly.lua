-- Immie Hub / BeanCo: локальный сканер состояния двух аппаратов
-- Запускайте после основного Immie Hub. Не изменяет Test 2 / Test 3.

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local TARGETS = {
    {name = "Аппарат №1", position = Vector3.new(-291.9, 4.0, 236.4)},
    {name = "Аппарат №2", position = Vector3.new(-304.3, 4.0, 233.1)},
}
local RADIUS = 28
local snapshots = {}
local guiName = "ImmieBeanCoScanner"

local old = LocalPlayer:WaitForChild("PlayerGui"):FindFirstChild(guiName)
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = guiName
gui.ResetOnSpawn = false
gui.DisplayOrder = 10000
gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0.88, 0, 0.62, 0)
frame.Position = UDim2.new(0.06, 0, 0.18, 0)
frame.BackgroundColor3 = Color3.fromRGB(22, 25, 32)
frame.BorderSizePixel = 0
frame.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -42, 0, 34)
title.Position = UDim2.fromOffset(10, 4)
title.BackgroundTransparency = 1
title.Text = "BeanCo — сканер аппаратов"
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = frame

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(32, 30)
close.Position = UDim2.new(1, -36, 0, 4)
close.Text = "×"
close.TextSize = 22
close.TextColor3 = Color3.new(1, 1, 1)
close.BackgroundColor3 = Color3.fromRGB(130, 45, 45)
close.Parent = frame
close.MouseButton1Click:Connect(function() gui:Destroy() end)

local function makeButton(text, x, width)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(width, -6, 0, 34)
    b.Position = UDim2.new(x, 3, 0, 42)
    b.BackgroundColor3 = Color3.fromRGB(45, 90, 130)
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 13
    b.Text = text
    b.Parent = frame
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
    return b
end

local scanButton = makeButton("Снять снимок", 0, 0.5)
local compareButton = makeButton("Сравнить снимки", 0.5, 0.5)

local output = Instance.new("TextBox")
output.Size = UDim2.new(1, -16, 1, -88)
output.Position = UDim2.fromOffset(8, 82)
output.BackgroundColor3 = Color3.fromRGB(12, 14, 19)
output.TextColor3 = Color3.fromRGB(220, 230, 240)
output.Font = Enum.Font.Code
output.TextSize = 11
output.TextXAlignment = Enum.TextXAlignment.Left
output.TextYAlignment = Enum.TextYAlignment.Top
output.TextWrapped = false
output.MultiLine = true
output.ClearTextOnFocus = false
output.TextEditable = true
output.Text = "Сначала нажми «Снять снимок», когда оба аппарата исправны.\nЗатем после случайной поломки нажми эту кнопку ещё раз.\nПосле этого выбери «Сравнить снимки»."
output.Parent = frame

local function safeString(value)
    local ok, result = pcall(tostring, value)
    return ok and result or "<ошибка чтения>"
end

local function getPath(instance)
    local ok, result = pcall(function() return instance:GetFullName() end)
    return ok and result or instance.Name
end

local function collectSnapshot()
    local records = {}
    local lines = {}
    for _, target in ipairs(TARGETS) do
        table.insert(lines, "===== " .. target.name .. " =====")
        local found = 0
        for _, obj in ipairs(workspace:GetDescendants()) do
            local relevant = false
            if obj:IsA("BasePart") then
                relevant = (obj.Position - target.position).Magnitude <= RADIUS
            elseif obj:IsA("ProximityPrompt") then
                local part = obj.Parent
                if part and not part:IsA("BasePart") then
                    part = part:FindFirstAncestorWhichIsA("BasePart")
                end
                relevant = part ~= nil and (part.Position - target.position).Magnitude <= RADIUS
            else
                local ancestor = obj.Parent
                while ancestor and ancestor ~= workspace do
                    if ancestor:IsA("BasePart") then
                        if (ancestor.Position - target.position).Magnitude <= RADIUS then
                            relevant = true
                        end
                        break
                    end
                    ancestor = ancestor.Parent
                end
            end

            if relevant then
                found += 1
                local path = getPath(obj)
                local distance = "?"
                local part = obj:IsA("BasePart") and obj or obj:FindFirstAncestorWhichIsA("BasePart")
                if part then distance = string.format("%.1f", (part.Position - target.position).Magnitude) end
                local record = {key = target.name .. "|" .. path, lines = {}}
                table.insert(record.lines, obj.ClassName .. " | " .. path .. " | dist=" .. distance)

                local attrs = {}
                local okAttrs, attrTable = pcall(function() return obj:GetAttributes() end)
                if okAttrs then
                    for key, value in pairs(attrTable) do
                        table.insert(attrs, key .. "=" .. safeString(value))
                    end
                    table.sort(attrs)
                end
                for _, attr in ipairs(attrs) do table.insert(record.lines, "  ATTR " .. attr) end

                if obj:IsA("ValueBase") then
                    table.insert(record.lines, "  VALUE " .. safeString(obj.Value))
                end
                if obj:IsA("ProximityPrompt") then
                    table.insert(record.lines, "  PROMPT Enabled=" .. safeString(obj.Enabled)
                        .. " Action=" .. safeString(obj.ActionText)
                        .. " Object=" .. safeString(obj.ObjectText)
                        .. " MaxDistance=" .. safeString(obj.MaxActivationDistance)
                        .. " Hold=" .. safeString(obj.HoldDuration))
                end
                if obj:IsA("BasePart") then
                    table.insert(record.lines, "  PART Anchored=" .. safeString(obj.Anchored)
                        .. " Transparency=" .. safeString(obj.Transparency)
                        .. " CanCollide=" .. safeString(obj.CanCollide)
                        .. " Material=" .. safeString(obj.Material)
                        .. " Color=" .. safeString(obj.Color))
                end
                records[record.key] = table.concat(record.lines, "\n")
                for _, line in ipairs(record.lines) do table.insert(lines, line) end
            end
        end
        table.insert(lines, "Объектов в зоне: " .. found)
        table.insert(lines, "")
    end
    return records, table.concat(lines, "\n")
end

scanButton.MouseButton1Click:Connect(function()
    local records, report = collectSnapshot()
    if not snapshots[1] then
        snapshots[1] = records
        output.Text = "СНИМОК №1 СОХРАНЁН (исходное состояние).\nТеперь дождись поломки одного аппарата и нажми «Снять снимок» ещё раз.\n\n" .. report
    else
        snapshots[2] = records
        output.Text = "СНИМОК №2 СОХРАНЁН (после изменения состояния).\nТеперь нажми «Сравнить снимки».\n\n" .. report
    end
end)

compareButton.MouseButton1Click:Connect(function()
    if not snapshots[1] or not snapshots[2] then
        output.Text = "Нужны два снимка: один до поломки и один после неё."
        return
    end
    local changes = {}
    local keys = {}
    for key in pairs(snapshots[1]) do keys[key] = true end
    for key in pairs(snapshots[2]) do keys[key] = true end
    for key in pairs(keys) do
        local before = snapshots[1][key]
        local after = snapshots[2][key]
        if before ~= after then
            table.insert(changes, "--- ИЗМЕНЕНИЕ: " .. key .. " ---")
            table.insert(changes, "ДО: " .. (before or "<объект отсутствовал>"))
            table.insert(changes, "ПОСЛЕ: " .. (after or "<объект отсутствует>"))
        end
    end
    table.sort(changes)
    if #changes == 0 then
        output.Text = "В доступных клиенту объектах различий не найдено. Возможно, состояние хранится только на сервере или сканируемая зона слишком мала."
    else
        output.Text = "НАЙДЕНО ИЗМЕНЕНИЙ: " .. #changes .. "\n\n" .. table.concat(changes, "\n\n")
    end
end)