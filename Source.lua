-- SaveAndReturn.lua
-- LocalScript: put in StarterPlayerScripts or StarterGui
-- Creates a small GUI with "Save Teleport" and "Teleport" buttons.
-- Saves local player's current CFrame and later moves them back safely.
-- NOTE: Use responsibly and only for allowed gameplay actions.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local LocalPlayer = Players.LocalPlayer

-- UI settings
local UI_NAME = "SaveTeleportUI"
local COOLDOWN = 1.0 -- seconds between actions
local ANCHOR_DURATION = 0.18 -- how long to anchor briefly to avoid physics issues
local RAISE_AMOUNT = 3 -- how many studs above saved position to place the root part during teleport

-- remove old UI if exists
local playerGui = LocalPlayer:WaitForChild("PlayerGui")
local old = playerGui:FindFirstChild(UI_NAME)
if old then old:Destroy() end

-- helper to create instances
local function new(class, props)
    local inst = Instance.new(class)
    if props then
        for k, v in pairs(props) do inst[k] = v end
    end
    return inst
end

-- build GUI
local screenGui = new("ScreenGui", {Name = UI_NAME, ResetOnSpawn = false, IgnoreGuiInset = true, Parent = playerGui})

local container = new("Frame", {
    Name = "Container",
    Size = UDim2.new(0.92, 0, 0.14, 0),
    Position = UDim2.new(0.04, 0, 0.82, 0),
    BackgroundColor3 = Color3.fromRGB(28,28,28),
    BorderSizePixel = 0,
    Parent = screenGui,
})
new("UICorner", {Parent = container, CornerRadius = UDim.new(0,10)})
new("UIStroke", {Parent = container, Thickness = 1, Transparency = 0.85})

local title = new("TextLabel", {
    Parent = container,
    Size = UDim2.new(1, -12, 0, 28),
    Position = UDim2.new(0, 6, 0, 6),
    BackgroundTransparency = 1,
    Text = "Save Teleport",
    TextColor3 = Color3.fromRGB(230,230,230),
    Font = Enum.Font.SourceSansBold,
    TextSize = 18,
    TextXAlignment = Enum.TextXAlignment.Left,
})
local btnSave = new("TextButton", {
    Name = "SaveButton",
    Parent = container,
    Size = UDim2.new(0.48, -8, 0.6, 0),
    Position = UDim2.new(0.02, 0, 0.32, 0),
    BackgroundColor3 = Color3.fromRGB(55, 130, 250),
    Text = "Save Teleport",
    Font = Enum.Font.SourceSansBold,
    TextSize = 16,
    TextColor3 = Color3.fromRGB(255,255,255),
})
new("UICorner", {Parent = btnSave, CornerRadius = UDim.new(0,8)})

local btnTeleport = new("TextButton", {
    Name = "TeleportButton",
    Parent = container,
    Size = UDim2.new(0.48, -8, 0.6, 0),
    Position = UDim2.new(0.5, 8, 0.32, 0),
    BackgroundColor3 = Color3.fromRGB(55, 200, 120),
    Text = "Teleport",
    Font = Enum.Font.SourceSansBold,
    TextSize = 16,
    TextColor3 = Color3.fromRGB(255,255,255),
})
new("UICorner", {Parent = btnTeleport, CornerRadius = UDim.new(0,8)})

local statusLabel = new("TextLabel", {
    Parent = container,
    Size = UDim2.new(1, -12, 0.25, 0),
    Position = UDim2.new(0, 6, 0.75, 0),
    BackgroundTransparency = 1,
    Text = "No location saved.",
    Font = Enum.Font.SourceSans,
    TextSize = 14,
    TextColor3 = Color3.fromRGB(200,200,200),
    TextWrapped = true,
})
statusLabel.TextXAlignment = Enum.TextXAlignment.Left

-- state
local savedCFrame = nil
local lastActionTime = 0

local function setStatus(text, isError)
    statusLabel.Text = text
    statusLabel.TextColor3 = isError and Color3.fromRGB(255,120,120) or Color3.fromRGB(200,200,200)
end

-- helper to get character and parts
local function getCharacterParts()
    local char = LocalPlayer.Character
    if not char then return nil end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    if not hrp or not humanoid then return nil end
    return char, hrp, humanoid
end

-- Save Teleport pressed
btnSave.MouseButton1Click:Connect(function()
    if tick() - lastActionTime < COOLDOWN then
        setStatus("Please wait before saving again.", true)
        return
    end
    lastActionTime = tick()

    local char, hrp, hum = getCharacterParts()
    if not char then
        setStatus("Character not ready.", true)
        return
    end

    -- Save current root CFrame (we store exact CFrame so rotation kept)
    savedCFrame = hrp.CFrame
    setStatus("Location saved.", false)
end)

-- Teleport pressed
btnTeleport.MouseButton1Click:Connect(function()
    if tick() - lastActionTime < COOLDOWN then
        setStatus("Please wait before teleporting again.", true)
        return
    end
    lastActionTime = tick()

    if not savedCFrame then
        setStatus("No saved location. Press Save Teleport first.", true)
        return
    end

    local char, hrp, hum = getCharacterParts()
    if not char then
        setStatus("Character not ready.", true)
        return
    end

    -- Teleport logic wrapped to attempt safety
    setStatus("Teleporting...", false)

    -- store values to restore later
    local ok, err = pcall(function()
        local savedHealth = hum.Health
        local maxHealth = hum.MaxHealth
        local savedPlatformStand = hum.PlatformStand
        local savedRootAnchored = hrp.Anchored
        local savedWalkSpeed = hum.WalkSpeed
        local savedJumpPower = hum.JumpPower

        -- disable movement & physics for a short time
        hum.PlatformStand = true
        hum.WalkSpeed = 0
        -- Some older R15 use JumpPower, R6 uses Jump
        pcall(function() hum.JumpPower = 0 end)

        -- Anchor root to avoid falling through geometry while moving; brief anchor to avoid stuck physics
        hrp.Anchored = true

        -- place slightly above saved position (avoid embedding in floor/walls)
        local target = savedCFrame + Vector3.new(0, RAISE_AMOUNT, 0)
        hrp.CFrame = target

        -- small wait to let physics settle
        task.wait(ANCHOR_DURATION)

        -- unanchor and restore movement
        hrp.Anchored = false
        hum.PlatformStand = savedPlatformStand
        hum.WalkSpeed = savedWalkSpeed
        pcall(function() hum.JumpPower = savedJumpPower end)

        -- restore health to at least a safe value (set to max to avoid death). You can adjust this behavior.
        hum.Health = math.max(hum.Health, maxHealth)

        setStatus("Teleported to saved location.", false)
    end)

    if not ok then
        setStatus("Teleport failed: ".. tostring(err), true)
    end
end)

-- clean-up if player respawns (clear saved CFrame or keep: here we keep it but update status)
LocalPlayer.CharacterAdded:Connect(function(char)
    -- brief delay while character finishes loading
    task.delay(0.6, function()
        if savedCFrame then
            setStatus("Saved location available.", false)
        else
            setStatus("No location saved.", false)
        end
    end)
end)

-- helpful mobile notification (optional)
pcall(function()
    StarterGui:SetCore("SendNotification", {
        Title = "Save Teleport Ready";
        Text = "Use Save Teleport to store a spot, then Teleport to return safely.";
        Duration = 4;
    })
end)
