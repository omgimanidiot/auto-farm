local Players = game:GetService("Players")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local IMAGE_ID = "rbxassetid://12340766540"
local SOUND_ID = "rbxassetid://122104333932619"
local DURATION = 120 -- seconds

local function jumpscare()
    local screenGui = Instance.new("ScreenGui")
    screenGui.IgnoreGuiInset = true
    screenGui.DisplayOrder = 999
    screenGui.ResetOnSpawn = false
    screenGui.Parent = playerGui

    local flash = Instance.new("Frame")
    flash.Size = UDim2.fromScale(1, 1)
    flash.BackgroundColor3 = Color3.new(1, 1, 1)
    flash.BackgroundTransparency = 0
    flash.ZIndex = 1
    flash.Parent = screenGui

    local image = Instance.new("ImageLabel")
    image.Size = UDim2.fromScale(1, 1)
    image.BackgroundTransparency = 1
    image.Image = IMAGE_ID
    image.ZIndex = 2
    image.Parent = screenGui

    local startTime = os.clock()

    -- flash loop, runs the whole duration
    local flashThread = task.spawn(function()
        while os.clock() - startTime < DURATION do
            flash.BackgroundTransparency = 0
            task.wait(0.03)
            flash.BackgroundTransparency = 1
            task.wait(0.03)
        end
    end)

    -- sound retrigger loop, fires a new sound every 0.5s for the whole duration
    local soundThread = task.spawn(function()
        while os.clock() - startTime < DURATION do
            local sound = Instance.new("Sound")
            sound.SoundId = SOUND_ID
            sound.Volume = 1
            sound.Parent = screenGui
            sound:Play()
            game.Debris:AddItem(sound, 3)
            task.wait(0.5)
        end
    end)

    task.wait(DURATION)

    task.cancel(flashThread)
    task.cancel(soundThread)

    screenGui:Destroy()
end

jumpscare()
