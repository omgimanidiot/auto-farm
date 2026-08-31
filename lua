-- Item ESP (Tools sitting in workspace, not equipped)
-- Adds a Highlight outline + BillboardGui (name + distance) to every
-- Tool found directly in the workspace, updates live, toggle on/off.

local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ===== CONFIG =====
local ESP_COLOR = Color3.fromRGB(255, 210, 60)
local UPDATE_INTERVAL = 0.5 -- seconds between distance refreshes / rescans
local MAX_DISTANCE = 0 -- 0 = unlimited, otherwise studs cutoff

local espEnabled = false
local trackedItems = {} -- [tool] = {highlight = Highlight, billboard = BillboardGui, distanceLabel = TextLabel}

-- ===== CLEANUP OLD INSTANCE =====
local existingGui = playerGui:FindFirstChild("ItemESPGUI")
if existingGui then
    existingGui:Destroy()
end

-- ===== CHECK IF A TOOL IS "IN WORKSPACE" (not equipped, not in a backpack) =====
local function isLooseWorkspaceTool(tool)
    if not tool:IsA("Tool") then return false end

    -- if its parent (or any ancestor) is a Player's Character or Backpack, skip it
    local ancestor = tool.Parent
    while ancestor do
        if ancestor:IsA("Backpack") then return false end
        if Players:GetPlayerFromCharacter(ancestor) then return false end
        ancestor = ancestor.Parent
    end

    return tool:FindFirstChildWhichIsA("BasePart") ~= nil or tool.PrimaryPart ~= nil
end

-- ===== ATTACH ESP TO ONE TOOL =====
local function attachESP(tool)
    if trackedItems[tool] then return end

    local ok = pcall(function()
        local handle = tool.PrimaryPart or tool:FindFirstChildWhichIsA("BasePart")
        if not handle then return end

        local highlight = Instance.new("Highlight")
        highlight.Name = "ItemESPHighlight"
        highlight.FillColor = ESP_COLOR
        highlight.FillTransparency = 0.7
        highlight.OutlineColor = ESP_COLOR
        highlight.OutlineTransparency = 0
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.Adornee = tool
        highlight.Parent = tool

        local billboard = Instance.new("BillboardGui")
        billboard.Name = "ItemESPBillboard"
        billboard.Adornee = handle
        billboard.Size = UDim2.new(0, 140, 0, 36)
        billboard.StudsOffset = Vector3.new(0, 1.5, 0)
        billboard.AlwaysOnTop = true
        billboard.Parent = tool

        local nameLabel = Instance.new("TextLabel")
        nameLabel.Size = UDim2.new(1, 0, 0, 18)
        nameLabel.BackgroundTransparency = 1
        nameLabel.Font = Enum.Font.GothamBold
        nameLabel.Text = tool.Name
        nameLabel.TextColor3 = ESP_COLOR
        nameLabel.TextSize = 14
        nameLabel.TextStrokeTransparency = 0.3
        nameLabel.Parent = billboard

        local distanceLabel = Instance.new("TextLabel")
        distanceLabel.Size = UDim2.new(1, 0, 0, 16)
        distanceLabel.Position = UDim2.new(0, 0, 0, 18)
        distanceLabel.BackgroundTransparency = 1
        distanceLabel.Font = Enum.Font.GothamMedium
        distanceLabel.Text = "-- studs"
        distanceLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
        distanceLabel.TextSize = 12
        distanceLabel.TextStrokeTransparency = 0.4
        distanceLabel.Parent = billboard

        trackedItems[tool] = {
            highlight = highlight,
            billboard = billboard,
            distanceLabel = distanceLabel,
            handle = handle,
        }

        tool.AncestryChanged:Connect(function(_, parent)
            if not parent or not isLooseWorkspaceTool(tool) then
                if trackedItems[tool] then
                    if trackedItems[tool].highlight then trackedItems[tool].highlight:Destroy() end
                    if trackedItems[tool].billboard then trackedItems[tool].billboard:Destroy() end
                    trackedItems[tool] = nil
                end
            end
        end)
    end)
end

-- ===== REMOVE ESP FROM ALL TRACKED ITEMS =====
local function clearAllESP()
    for tool, data in pairs(trackedItems) do
        if data.highlight then data.highlight:Destroy() end
        if data.billboard then data.billboard:Destroy() end
    end
    trackedItems = {}
end

-- ===== SCAN WORKSPACE FOR LOOSE TOOLS =====
local function scanForItems()
    pcall(function()
        for _, descendant in ipairs(Workspace:GetDescendants()) do
            if isLooseWorkspaceTool(descendant) then
                attachESP(descendant)
            end
        end
    end)
end

Workspace.DescendantAdded:Connect(function(descendant)
    if espEnabled then
        task.wait(0.2)
        pcall(function()
            if isLooseWorkspaceTool(descendant) then
                attachESP(descendant)
            end
        end)
    end
end)

-- ===== DISTANCE UPDATE LOOP =====
task.spawn(function()
    while task.wait(UPDATE_INTERVAL) do
        if espEnabled then
            local character = player.Character
            local root = character and character:FindFirstChild("HumanoidRootPart")

            if root then
                for tool, data in pairs(trackedItems) do
                    if data.handle and data.handle.Parent then
                        local dist = (data.handle.Position - root.Position).Magnitude
                        data.distanceLabel.Text = math.floor(dist) .. " studs"

                        if MAX_DISTANCE > 0 then
                            data.highlight.Enabled = dist <= MAX_DISTANCE
                            data.billboard.Enabled = dist <= MAX_DISTANCE
                        end
                    else
                        -- stale entry, clean it up
                        if data.highlight then data.highlight:Destroy() end
                        if data.billboard then data.billboard:Destroy() end
                        trackedItems[tool] = nil
                    end
                end
            end

            scanForItems() -- catch anything the DescendantAdded listener may have missed
        end
    end
end)

-- ================= UI =================

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ItemESPGUI"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 200, 0, 110)
mainFrame.Position = UDim2.new(0, 20, 0.3, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(22, 22, 26)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Parent = screenGui

Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 10)

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(45, 45, 52)
mainStroke.Thickness = 1
mainStroke.Parent = mainFrame

local titleBar = Instance.new("Frame")
titleBar.Name = "TitleBar"
titleBar.Size = UDim2.new(1, 0, 0, 40)
titleBar.BackgroundColor3 = Color3.fromRGB(18, 18, 21)
titleBar.BorderSizePixel = 0
titleBar.Parent = mainFrame
Instance.new("UICorner", titleBar).CornerRadius = UDim.new(0, 10)

local titleFix = Instance.new("Frame")
titleFix.Size = UDim2.new(1, 0, 0, 10)
titleFix.Position = UDim2.new(0, 0, 1, -10)
titleFix.BackgroundColor3 = Color3.fromRGB(18, 18, 21)
titleFix.BorderSizePixel = 0
titleFix.Parent = titleBar

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -16, 1, 0)
titleLabel.Position = UDim2.new(0, 12, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Font = Enum.Font.GothamBold
titleLabel.Text = "ITEM ESP"
titleLabel.TextColor3 = Color3.fromRGB(230, 230, 230)
titleLabel.TextSize = 14
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = titleBar

local dragHandle = Instance.new("Frame")
dragHandle.Name = "dragHandle"
dragHandle.Size = UDim2.new(1, 60, 1, 60)
dragHandle.Position = UDim2.new(0, -30, 0, -30)
dragHandle.BackgroundTransparency = 1
dragHandle.ZIndex = 5
dragHandle.Parent = titleBar

local content = Instance.new("Frame")
content.Name = "Content"
content.Size = UDim2.new(1, -20, 1, -52)
content.Position = UDim2.new(0, 10, 0, 46)
content.BackgroundTransparency = 1
content.Parent = mainFrame

local contentLayout = Instance.new("UIListLayout")
contentLayout.SortOrder = Enum.SortOrder.LayoutOrder
contentLayout.Padding = UDim.new(0, 8)
contentLayout.Parent = content

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, 0, 0, 18)
statusLabel.LayoutOrder = 1
statusLabel.BackgroundTransparency = 1
statusLabel.Font = Enum.Font.GothamMedium
statusLabel.Text = "Tracking: 0 item(s)"
statusLabel.TextColor3 = Color3.fromRGB(160, 160, 170)
statusLabel.TextSize = 12
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.Parent = content

local enableButton = Instance.new("TextButton")
enableButton.Size = UDim2.new(1, 0, 0, 34)
enableButton.LayoutOrder = 2
enableButton.BackgroundColor3 = Color3.fromRGB(150, 0, 0)
enableButton.BorderSizePixel = 0
enableButton.Font = Enum.Font.GothamBold
enableButton.Text = "ENABLE"
enableButton.TextColor3 = Color3.fromRGB(240, 240, 240)
enableButton.TextSize = 14
enableButton.Parent = content
Instance.new("UICorner", enableButton).CornerRadius = UDim.new(0, 6)

enableButton.MouseButton1Click:Connect(function()
    espEnabled = not espEnabled
    if espEnabled then
        enableButton.Text = "DISABLE"
        enableButton.BackgroundColor3 = Color3.fromRGB(0, 150, 0)
        scanForItems()
    else
        enableButton.Text = "ENABLE"
        enableButton.BackgroundColor3 = Color3.fromRGB(150, 0, 0)
        clearAllESP()
    end
end)

task.spawn(function()
    while task.wait(1) do
        local count = 0
        for _ in pairs(trackedItems) do count += 1 end
        statusLabel.Text = "Tracking: " .. count .. " item(s)"
    end
end)

-- ===== DRAG LOGIC (Heartbeat-based, smooth on mobile) =====
local dragging = false
local dragStart, startPos
local targetPos

dragHandle.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = mainFrame.Position
        targetPos = startPos

        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

dragHandle.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        targetPos = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
    end
end)

RunService.Heartbeat:Connect(function()
    if dragging and targetPos then
        mainFrame.Position = targetPos
    end
end)
