-- ============================================================
-- ФИНАЛЬНЫЙ ЧИТ ДЛЯ ТЕЛЕФОНА
-- ============================================================
-- ✅ ESP - БЫСТРАЯ КНОПКА
-- ✅ AIMBOT - БЫСТРАЯ КНОПКА
-- ✅ FOV КРУГ ПО ЦЕНТРУ (НЕ ПЕРЕТАСКИВАЕТСЯ)
-- ✅ МЕНЮ ПЕРЕТАСКИВАЕТСЯ ПАЛЬЦЕМ
-- ✅ РАБОТАЕТ ПОСЛЕ СМЕРТИ (АВТОМАТИЧЕСКИ)
-- ✅ ВЫБОР ЧАСТИ ТЕЛА
-- ✅ ФИКСАЦИЯ ЦЕЛИ
-- ============================================================

-- ============================================================
-- === НАСТРОЙКИ ===
-- ============================================================
local Settings = {
    ESP = true,
    Aimbot = true,
    AutoAim = false,
    WallCheck = true,
    ShowFOV = true,
    FOV_Radius = 400,
    Aimbot_Smooth = 0,
    Aimbot_Part = "Head",
    AutoAim_Delay = 0.15,
}

-- ============================================================
-- === СЕРВИСЫ ===
-- ============================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()

if not LocalPlayer then 
    repeat task.wait() until LocalPlayer
end

-- ============================================================
-- === ПРОВЕРКА ЖИВ ИГРОК ===
-- ============================================================
local function IsPlayerAlive()
    if not LocalPlayer then return false end
    if not LocalPlayer.Character then return false end
    local humanoid = LocalPlayer.Character:FindFirstChild("Humanoid")
    if not humanoid then return false end
    if humanoid.Health <= 0 then return false end
    return true
end

-- ============================================================
-- === ПЕРЕМЕННЫЕ ===
-- ============================================================
local lockedTarget = nil
local lockedCharacter = nil
local currentTarget = nil
local lastShotTime = 0

-- ============================================================
-- === ESP (HIGHLIGHT) ===
-- ============================================================
local espHighlights = {}

function UpdateESP()
    for _, h in ipairs(espHighlights) do
        pcall(function() h:Destroy() end)
    end
    espHighlights = {}
    
    if not Settings.ESP then return end
    
    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        if not player.Character then continue end
        
        local char = player.Character
        local humanoid = char:FindFirstChild("Humanoid")
        if not humanoid or humanoid.Health <= 0 then continue end
        
        local visible = true
        if Settings.WallCheck and IsPlayerAlive() then
            local origin = Camera.CFrame.Position
            local targetPart = char:FindFirstChild("HumanoidRootPart")
            if targetPart then
                local ray = Ray.new(origin, (targetPart.Position - origin).Unit * 1000)
                local hit = workspace:FindPartOnRay(ray, LocalPlayer.Character)
                if hit and not hit:IsDescendantOf(char) then
                    visible = false
                end
            end
        end
        
        local color = visible and Color3.new(0, 1, 0) or Color3.new(1, 0, 0)
        if lockedCharacter == char then
            color = Color3.new(1, 1, 0)
        end
        
        local highlight = Instance.new("Highlight")
        highlight.Parent = char
        highlight.FillColor = color
        highlight.FillTransparency = 0.2
        highlight.OutlineColor = color
        highlight.OutlineTransparency = 0.3
        highlight.Adornee = char
        table.insert(espHighlights, highlight)
    end
end

-- ============================================================
-- === SHOW FOV (ПО ЦЕНТРУ, НЕ ПЕРЕТАСКИВАЕТСЯ) ===
-- ============================================================
local FOVGui = Instance.new("ScreenGui")
FOVGui.Parent = LocalPlayer.PlayerGui

local FOVContainer = Instance.new("Frame")
FOVContainer.Size = UDim2.new(0, Settings.FOV_Radius * 2, 0, Settings.FOV_Radius * 2)
FOVContainer.Position = UDim2.new(0.5, -Settings.FOV_Radius, 0.5, -Settings.FOV_Radius)
FOVContainer.BackgroundTransparency = 1
FOVContainer.Visible = Settings.ShowFOV
FOVContainer.Parent = FOVGui

-- Круг (рамка)
local FOVCircle = Instance.new("Frame")
FOVCircle.Size = UDim2.new(1, 0, 1, 0)
FOVCircle.BackgroundTransparency = 1
FOVCircle.BorderSizePixel = 2
FOVCircle.BorderColor3 = Color3.new(1, 1, 1)
FOVCircle.Parent = FOVContainer

local FOVCorner = Instance.new("UICorner")
FOVCorner.CornerRadius = UDim.new(1, 0)
FOVCorner.Parent = FOVCircle

-- Заливка
local FOVFill = Instance.new("Frame")
FOVFill.Size = UDim2.new(1, 0, 1, 0)
FOVFill.BackgroundColor3 = Color3.new(1, 1, 1)
FOVFill.BackgroundTransparency = 0.85
FOVFill.BorderSizePixel = 0
FOVFill.Parent = FOVContainer

local FOVFillCorner = Instance.new("UICorner")
FOVFillCorner.CornerRadius = UDim.new(1, 0)
FOVFillCorner.Parent = FOVFill

function UpdateFOV()
    local radius = Settings.FOV_Radius
    FOVContainer.Size = UDim2.new(0, radius * 2, 0, radius * 2)
    FOVContainer.Position = UDim2.new(0.5, -radius, 0.5, -radius)
    FOVContainer.Visible = Settings.ShowFOV
end

-- ============================================================
-- === ПОИСК ЦЕЛИ ===
-- ============================================================
function IsTargetValid(character)
    if not character then return false end
    
    local humanoid = character:FindFirstChild("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return false end
    
    if not IsPlayerAlive() then return false end
    
    local centerX = Camera.ViewportSize.X / 2
    local centerY = Camera.ViewportSize.Y / 2
    
    local targetPart = character:FindFirstChild(Settings.Aimbot_Part) or character:FindFirstChild("HumanoidRootPart")
    if not targetPart then return false end
    
    local screenPos, onScreen = Camera:WorldToViewportPoint(targetPart.Position)
    if not onScreen then return false end
    
    local distFromCenter = Vector2.new(screenPos.X - centerX, screenPos.Y - centerY).Magnitude
    
    if distFromCenter > Settings.FOV_Radius then
        return false
    end
    
    if Settings.WallCheck then
        local origin = Camera.CFrame.Position
        local ray = Ray.new(origin, (targetPart.Position - origin).Unit * 1000)
        local hit = workspace:FindPartOnRay(ray, LocalPlayer.Character)
        if hit and not hit:IsDescendantOf(character) then
            return false
        end
    end
    
    return true
end

function FindBestTarget()
    if not IsPlayerAlive() then return nil end
    
    local best = nil
    local bestDist = math.huge
    local centerX = Camera.ViewportSize.X / 2
    local centerY = Camera.ViewportSize.Y / 2
    
    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        if not player.Character then continue end
        
        local char = player.Character
        local humanoid = char:FindFirstChild("Humanoid")
        if not humanoid or humanoid.Health <= 0 then continue end
        
        local targetPart = char:FindFirstChild(Settings.Aimbot_Part) or char:FindFirstChild("HumanoidRootPart")
        if not targetPart then continue end
        
        local screenPos, onScreen = Camera:WorldToViewportPoint(targetPart.Position)
        if not onScreen then continue end
        
        local distFromCenter = Vector2.new(screenPos.X - centerX, screenPos.Y - centerY).Magnitude
        
        if distFromCenter > Settings.FOV_Radius then continue end
        
        if Settings.WallCheck then
            local origin = Camera.CFrame.Position
            local ray = Ray.new(origin, (targetPart.Position - origin).Unit * 1000)
            local hit = workspace:FindPartOnRay(ray, LocalPlayer.Character)
            if hit and not hit:IsDescendantOf(char) then
                continue
            end
        end
        
        local dist = (Camera.CFrame.Position - targetPart.Position).Magnitude
        
        if dist < bestDist then
            bestDist = dist
            best = {
                Character = char,
                TargetPart = targetPart,
                Distance = dist
            }
        end
    end
    
    return best
end

-- ============================================================
-- === AIMBOT ===
-- ============================================================
function UpdateAimbot()
    if not Settings.Aimbot then
        lockedTarget = nil
        lockedCharacter = nil
        currentTarget = nil
        return
    end
    
    if not IsPlayerAlive() then
        return
    end
    
    if lockedCharacter and IsTargetValid(lockedCharacter) then
        local targetPart = lockedCharacter:FindFirstChild(Settings.Aimbot_Part) or lockedCharacter:FindFirstChild("HumanoidRootPart")
        if targetPart then
            currentTarget = {
                Character = lockedCharacter,
                TargetPart = targetPart
            }
            
            local targetPos = targetPart.Position
            local cameraPos = Camera.CFrame.Position
            local targetCFrame = CFrame.lookAt(cameraPos, targetPos)
            Camera.CFrame = targetCFrame
            
            if Settings.AutoAim then
                local currentTime = tick()
                if currentTime - lastShotTime >= Settings.AutoAim_Delay then
                    pcall(function()
                        Mouse.Button1Down:Fire()
                    end)
                    lastShotTime = currentTime
                end
            end
            
            return
        end
    end
    
    lockedTarget = nil
    lockedCharacter = nil
    
    local newTarget = FindBestTarget()
    if newTarget then
        lockedCharacter = newTarget.Character
        lockedTarget = newTarget
        currentTarget = newTarget
        
        local targetPos = newTarget.TargetPart.Position
        local cameraPos = Camera.CFrame.Position
        local targetCFrame = CFrame.lookAt(cameraPos, targetPos)
        Camera.CFrame = targetCFrame
        
        if Settings.AutoAim then
            local currentTime = tick()
            if currentTime - lastShotTime >= Settings.AutoAim_Delay then
                pcall(function()
                    Mouse.Button1Down:Fire()
                end)
                lastShotTime = currentTime
            end
        end
    else
        currentTarget = nil
        lockedTarget = nil
        lockedCharacter = nil
    end
end

-- ============================================================
-- === БЫСТРЫЕ КНОПКИ ===
-- ============================================================
local QuickGui = Instance.new("ScreenGui")
QuickGui.Parent = LocalPlayer.PlayerGui

-- Кнопка ESP
local ESPBtn = Instance.new("TextButton")
ESPBtn.Size = UDim2.new(0, 70, 0, 50)
ESPBtn.Position = UDim2.new(0, 10, 0.3, 0)
ESPBtn.BackgroundColor3 = Settings.ESP and Color3.new(0, 0.8, 0) or Color3.new(0.4, 0.1, 0.1)
ESPBtn.Text = "👁️ ESP\n" .. (Settings.ESP and "ON" or "OFF")
ESPBtn.TextColor3 = Color3.new(1, 1, 1)
ESPBtn.TextSize = 14
ESPBtn.Font = Enum.Font.GothamBold
ESPBtn.Parent = QuickGui

local ESPCorner = Instance.new("UICorner")
ESPCorner.CornerRadius = UDim.new(0, 10)
ESPCorner.Parent = ESPBtn

ESPBtn.MouseButton1Click:Connect(function()
    Settings.ESP = not Settings.ESP
    ESPBtn.BackgroundColor3 = Settings.ESP and Color3.new(0, 0.8, 0) or Color3.new(0.4, 0.1, 0.1)
    ESPBtn.Text = "👁️ ESP\n" .. (Settings.ESP and "ON" or "OFF")
    UpdateESP()
end)

-- Кнопка AIMBOT
local AimBtn = Instance.new("TextButton")
AimBtn.Size = UDim2.new(0, 70, 0, 50)
AimBtn.Position = UDim2.new(1, -80, 0.3, 0)
AimBtn.BackgroundColor3 = Settings.Aimbot and Color3.new(0, 0.8, 0) or Color3.new(0.4, 0.1, 0.1)
AimBtn.Text = "🎯 AIM\n" .. (Settings.Aimbot and "ON" or "OFF")
AimBtn.TextColor3 = Color3.new(1, 1, 1)
AimBtn.TextSize = 14
AimBtn.Font = Enum.Font.GothamBold
AimBtn.Parent = QuickGui

local AimCorner = Instance.new("UICorner")
AimCorner.CornerRadius = UDim.new(0, 10)
AimCorner.Parent = AimBtn

AimBtn.MouseButton1Click:Connect(function()
    Settings.Aimbot = not Settings.Aimbot
    AimBtn.BackgroundColor3 = Settings.Aimbot and Color3.new(0, 0.8, 0) or Color3.new(0.4, 0.1, 0.1)
    AimBtn.Text = "🎯 AIM\n" .. (Settings.Aimbot and "ON" or "OFF")
end)

-- ============================================================
-- === МЕНЮ (ПЕРЕТАСКИВАЕТСЯ ПАЛЬЦЕМ) ===
-- ============================================================
local MenuGui = Instance.new("ScreenGui")
MenuGui.Parent = LocalPlayer.PlayerGui

local OpenBtn = Instance.new("TextButton")
OpenBtn.Size = UDim2.new(0, 50, 0, 50)
OpenBtn.Position = UDim2.new(0.5, -25, 0.9, 0)
OpenBtn.BackgroundColor3 = Color3.new(0.1, 0.1, 0.2)
OpenBtn.BackgroundTransparency = 0.2
OpenBtn.Text = "⚙️"
OpenBtn.TextColor3 = Color3.new(1, 1, 1)
OpenBtn.TextSize = 28
OpenBtn.Parent = MenuGui

local OpenCorner = Instance.new("UICorner")
OpenCorner.CornerRadius = UDim.new(1, 0)
OpenCorner.Parent = OpenBtn

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 230, 0, 460)
MainFrame.Position = UDim2.new(0.5, -115, 0.5, -230)
MainFrame.BackgroundColor3 = Color3.new(0.05, 0.05, 0.12)
MainFrame.BackgroundTransparency = 0.1
MainFrame.BorderSizePixel = 0
MainFrame.Visible = false
MainFrame.Parent = MenuGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 12)
MainCorner.Parent = MainFrame

-- Заголовок (за него можно тянуть)
local TitleBar = Instance.new("Frame")
TitleBar.Size = UDim2.new(1, 0, 0, 40)
TitleBar.BackgroundColor3 = Color3.new(0.15, 0.15, 0.25)
TitleBar.Parent = MainFrame

local TitleCorner = Instance.new("UICorner")
TitleCorner.CornerRadius = UDim.new(0, 12)
TitleCorner.Parent = TitleBar

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -50, 1, 0)
Title.Position = UDim2.new(0, 10, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "⚡ ЧИТ v13"
Title.TextColor3 = Color3.new(1, 1, 0)
Title.TextSize = 18
Title.Font = Enum.Font.GothamBold
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = TitleBar

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 30, 0, 30)
CloseBtn.Position = UDim2.new(1, -35, 0, 5)
CloseBtn.BackgroundColor3 = Color3.new(0.8, 0.1, 0.1)
CloseBtn.Text = "✕"
CloseBtn.TextColor3 = Color3.new(1, 1, 1)
CloseBtn.TextSize = 16
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.Parent = TitleBar

local CloseCorner = Instance.new("UICorner")
CloseCorner.CornerRadius = UDim.new(0, 6)
CloseCorner.Parent = CloseBtn

CloseBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = false
    OpenBtn.Visible = true
end)

OpenBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = true
    OpenBtn.Visible = false
end)

-- ============================================================
-- === ПЕРЕТАСКИВАНИЕ МЕНЮ ПАЛЬЦЕМ ===
-- ============================================================
local dragData = {active = false, startPos = nil, startMouse = nil}

TitleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch then
        dragData.active = true
        dragData.startMouse = input.Position
        dragData.startPos = MainFrame.Position
    end
end)

TitleBar.InputEnded:Connect(function()
    dragData.active = false
end)

UserInputService.TouchMoved:Connect(function(input)
    if not dragData.active then return end
    local delta = input.Position - dragData.startMouse
    MainFrame.Position = UDim2.new(
        dragData.startPos.X.Scale,
        dragData.startPos.X.Offset + delta.X,
        dragData.startPos.Y.Scale,
        dragData.startPos.Y.Offset + delta.Y
    )
end)

-- ============================================================
-- === КОНТЕНТ МЕНЮ ===
-- ============================================================
local Content = Instance.new("ScrollingFrame")
Content.Size = UDim2.new(1, -10, 1, -50)
Content.Position = UDim2.new(0, 5, 0, 45)
Content.BackgroundTransparency = 1
Content.CanvasSize = UDim2.new(0, 0, 0, 0)
Content.ScrollBarThickness = 3
Content.Parent = MainFrame

function CreateToggle(parent, text, setting, yPos)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 0, 40)
    frame.Position = UDim2.new(0, 0, 0, yPos)
    frame.BackgroundColor3 = Color3.new(0.1, 0.1, 0.18)
    frame.BackgroundTransparency = 0.3
    frame.Parent = parent
    
    local frameCorner = Instance.new("UICorner")
    frameCorner.CornerRadius = UDim.new(0, 6)
    frameCorner.Parent = frame
    
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0.6, 0, 1, 0)
    label.Position = UDim2.new(0, 10, 0, 0)
    label.Text = text
    label.TextColor3 = Color3.new(0.9, 0.9, 0.9)
    label.TextSize = 14
    label.Font = Enum.Font.Gotham
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.BackgroundTransparency = 1
    label.Parent = frame
    
    local toggle = Instance.new("TextButton")
    toggle.Size = UDim2.new(0, 55, 0, 28)
    toggle.Position = UDim2.new(0.7, 0, 0.15, 0)
    toggle.BackgroundColor3 = Settings[setting] and Color3.new(0, 0.8, 0) or Color3.new(0.5, 0.1, 0.1)
    toggle.Text = Settings[setting] and "ON" or "OFF"
    toggle.TextColor3 = Color3.new(1, 1, 1)
    toggle.TextSize = 13
    toggle.Font = Enum.Font.GothamBold
    toggle.Parent = frame
    
    local toggleCorner = Instance.new("UICorner")
    toggleCorner.CornerRadius = UDim.new(0, 6)
    toggleCorner.Parent = toggle
    
    toggle.MouseButton1Click:Connect(function()
        Settings[setting] = not Settings[setting]
        toggle.BackgroundColor3 = Settings[setting] and Color3.new(0, 0.8, 0) or Color3.new(0.5, 0.1, 0.1)
        toggle.Text = Settings[setting] and "ON" or "OFF"
        
        if setting == "ESP" or setting == "WallCheck" then
            UpdateESP()
        end
        if setting == "ShowFOV" then
            UpdateFOV()
        end
        if setting == "ESP" then
            ESPBtn.BackgroundColor3 = Settings.ESP and Color3.new(0, 0.8, 0) or Color3.new(0.4, 0.1, 0.1)
            ESPBtn.Text = "👁️ ESP\n" .. (Settings.ESP and "ON" or "OFF")
        end
        if setting == "Aimbot" then
            AimBtn.BackgroundColor3 = Settings.Aimbot and Color3.new(0, 0.8, 0) or Color3.new(0.4, 0.1, 0.1)
            AimBtn.Text = "🎯 AIM\n" .. (Settings.Aimbot and "ON" or "OFF")
        end
    end)
    
    return frame
end

function CreateSlider(parent, text, setting, min, max, yPos)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 0, 55)
    frame.Position = UDim2.new(0, 0, 0, yPos)
    frame.BackgroundColor3 = Color3.new(0.1, 0.1, 0.18)
    frame.BackgroundTransparency = 0.3
    frame.Parent = parent
    
    local frameCorner = Instance.new("UICorner")
    frameCorner.CornerRadius = UDim.new(0, 6)
    frameCorner.Parent = frame
    
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 0.5, 0)
    label.Position = UDim2.new(0, 10, 0, 2)
    label.Text = text .. " (" .. Settings[setting] .. ")"
    label.TextColor3 = Color3.new(0.9, 0.9, 0.9)
    label.TextSize = 14
    label.Font = Enum.Font.Gotham
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.BackgroundTransparency = 1
    label.Parent = frame
    
    local sliderBg = Instance.new("Frame")
    sliderBg.Size = UDim2.new(0.85, 0, 0, 6)
    sliderBg.Position = UDim2.new(0.05, 0, 0.65, 0)
    sliderBg.BackgroundColor3 = Color3.new(0.3, 0.3, 0.4)
    sliderBg.Parent = frame
    
    local sliderBgCorner = Instance.new("UICorner")
    sliderBgCorner.CornerRadius = UDim.new(0, 3)
    sliderBgCorner.Parent = sliderBg
    
    local percent = (Settings[setting] - min) / (max - min)
    local sliderFill = Instance.new("Frame")
    sliderFill.Size = UDim2.new(percent, 0, 1, 0)
    sliderFill.BackgroundColor3 = Color3.new(0.3, 0.7, 1)
    sliderFill.Parent = sliderBg
    
    local sliderFillCorner = Instance.new("UICorner")
    sliderFillCorner.CornerRadius = UDim.new(0, 3)
    sliderFillCorner.Parent = sliderFill
    
    local sliderBtn = Instance.new("TextButton")
    sliderBtn.Size = UDim2.new(0, 20, 0, 20)
    sliderBtn.Position = UDim2.new(percent, -10, 0.5, -10)
    sliderBtn.BackgroundColor3 = Color3.new(0.3, 0.7, 1)
    sliderBtn.Text = ""
    sliderBtn.Parent = sliderBg
    
    local sliderBtnCorner = Instance.new("UICorner")
    sliderBtnCorner.CornerRadius = UDim.new(1, 0)
    sliderBtnCorner.Parent = sliderBtn
    
    local dragging = false
    
    sliderBtn.MouseButton1Down:Connect(function()
        dragging = true
    end)
    
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    
    RunService.RenderStepped:Connect(function()
        if not dragging then return end
        
        local mousePos = UserInputService:GetMouseLocation()
        local sliderPos = sliderBg.AbsolutePosition
        local sliderSize = sliderBg.AbsoluteSize.X
        
        local newPercent = (mousePos.X - sliderPos.X) / sliderSize
        newPercent = math.clamp(newPercent, 0, 1)
        
        local value = min + (max - min) * newPercent
        value = math.round(value / 5) * 5
        value = math.clamp(value, min, max)
        
        Settings[setting] = value
        sliderFill.Size = UDim2.new(newPercent, 0, 1, 0)
        sliderBtn.Position = UDim2.new(newPercent, -10, 0.5, -10)
        label.Text = text .. " (" .. value .. ")"
        
        UpdateFOV()
    end)
    
    return frame
end

function CreatePartSelector(parent, text, setting, options, yPos)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 0, 55)
    frame.Position = UDim2.new(0, 0, 0, yPos)
    frame.BackgroundColor3 = Color3.new(0.1, 0.1, 0.18)
    frame.BackgroundTransparency = 0.3
    frame.Parent = parent
    
    local frameCorner = Instance.new("UICorner")
    frameCorner.CornerRadius = UDim.new(0, 6)
    frameCorner.Parent = frame
    
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 0.4, 0)
    label.Position = UDim2.new(0, 10, 0, 2)
    label.Text = text .. ":"
    label.TextColor3 = Color3.new(0.9, 0.9, 0.9)
    label.TextSize = 14
    label.Font = Enum.Font.Gotham
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.BackgroundTransparency = 1
    label.Parent = frame
    
    local valueLabel = Instance.new("TextLabel")
    valueLabel.Size = UDim2.new(1, 0, 0.4, 0)
    valueLabel.Position = UDim2.new(0, 10, 0.5, 0)
    valueLabel.Text = Settings[setting]
    valueLabel.TextColor3 = Color3.new(0.3, 0.8, 1)
    valueLabel.TextSize = 16
    valueLabel.Font = Enum.Font.GothamBold
    valueLabel.TextXAlignment = Enum.TextXAlignment.Left
    valueLabel.BackgroundTransparency = 1
    valueLabel.Parent = frame
    
    local btnWidth = 0.4 / #options
    for i, opt in ipairs(options) do
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(btnWidth, -5, 0, 28)
        btn.Position = UDim2.new(0.6 + (i-1) * btnWidth, 0, 0.6, 0)
        btn.BackgroundColor3 = Settings[setting] == opt and Color3.new(0.3, 0.7, 1) or Color3.new(0.2, 0.2, 0.3)
        btn.Text = opt
        btn.TextColor3 = Color3.new(1, 1, 1)
        btn.TextSize = 13
        btn.Font = Enum.Font.GothamBold
        btn.Parent = frame
        
        local btnCorner = Instance.new("UICorner")
        btnCorner.CornerRadius = UDim.new(0, 6)
        btnCorner.Parent = btn
        
        btn.MouseButton1Click:Connect(function()
            Settings[setting] = opt
            valueLabel.Text = opt
            
            for _, child in ipairs(frame:GetChildren()) do
                if child:IsA("TextButton") then
                    child.BackgroundColor3 = child.Text == opt and Color3.new(0.3, 0.7, 1) or Color3.new(0.2, 0.2, 0.3)
                end
            end
        end)
    end
    
    return frame
end

-- === ЗАПОЛНЕНИЕ МЕНЮ ===
local yPos = 5
CreateToggle(Content, "AUTO AIM (Стрельба)", "AutoAim", yPos)
yPos = yPos + 45
CreateToggle(Content, "WALL CHECK (Стены)", "WallCheck", yPos)
yPos = yPos + 45
CreateToggle(Content, "SHOW FOV (Круг)", "ShowFOV", yPos)
yPos = yPos + 45
CreateSlider(Content, "Радиус FOV", "FOV_Radius", 50, 500, yPos)
yPos = yPos + 60
CreatePartSelector(Content, "Часть тела", "Aimbot_Part", {"Head", "HumanoidRootPart"}, yPos)

Content.CanvasSize = UDim2.new(0, 0, 0, yPos + 70)

-- ============================================================
-- === ИНФОРМАЦИЯ НА ЭКРАНЕ ===
-- ============================================================
local InfoGui = Instance.new("ScreenGui")
InfoGui.Parent = LocalPlayer.PlayerGui

local InfoText = Instance.new("TextLabel")
InfoText.Size = UDim2.new(0, 350, 0, 25)
InfoText.Position = UDim2.new(0.5, -175, 0.9, -35)
InfoText.BackgroundTransparency = 1
InfoText.Text = "🔒 FIX | 🎯 " .. Settings.Aimbot_Part
InfoText.TextColor3 = Color3.new(1, 1, 0)
InfoText.TextSize = 14
InfoText.Font = Enum.Font.GothamBold
InfoText.TextScaled = true
InfoText.Parent = InfoGui

RunService.RenderStepped:Connect(function()
    if IsPlayerAlive() and lockedCharacter then
        InfoText.Text = "🔒 ЦЕЛЬ FIX | 🎯 " .. Settings.Aimbot_Part
        InfoText.TextColor3 = Color3.new(1, 1, 0)
    elseif IsPlayerAlive() then
        InfoText.Text = "🔍 ПОИСК | 🎯 " .. Settings.Aimbot_Part
        InfoText.TextColor3 = Color3.new(0, 1, 1)
    else
        InfoText.Text = "💀 ВЫ МЁРТВЫ | ОЖИДАНИЕ..."
        InfoText.TextColor3 = Color3.new(1, 0, 0)
    end
end)

-- ============================================================
-- === ОТСЛЕЖИВАНИЕ ВОЗРОЖДЕНИЯ ===
-- ============================================================
LocalPlayer.CharacterAdded:Connect(function()
    print("🔄 Персонаж возродился! Чит активен.")
end)

-- ============================================================
-- === ГЛАВНЫЙ ЦИКЛ ===
-- ============================================================
RunService.RenderStepped:Connect(function()
    pcall(function()
        UpdateESP()
        UpdateAimbot()
    end)
end)

UserInputService.InputBegan:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.Insert then
        MainFrame.Visible = not MainFrame.Visible
        OpenBtn.Visible = not MainFrame.Visible
    end
end)

print("✅ ФИНАЛЬНЫЙ ЧИТ ЗАГРУЖЕН!")
print("📌 Меню перетаскивается пальцем за заголовок")
print("📌 FOV круг по центру экрана")
print("📌 После смерти скрипт не отключается")
