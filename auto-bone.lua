if getgenv and getgenv().TzuanAutoBondRunning then
    warn("[Tzuan] Auto Bond Farm is already running.")
    return
end

task.spawn(function()
    if getgenv then
        getgenv().TzuanAutoBondRunning = true
        task.wait(3)
        getgenv().TzuanAutoBondRunning = false
    end
end)

if not game:IsLoaded() then
    game.Loaded:Wait()
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

local TZUAN_CONFIG = {
    Brand = "TZUAN",
    OwnerName = "Tzuan",
    HubName = "Tzuan Hub",
    CommunityName = "Tzuan | Community",
    Subtitle = "Auto Bond Farm • Dead Rails",
    DiscordInviteCode = "usv255Pw4t",
    DiscordUrl = "https://discord.com/invite/usv255Pw4t",
    DiscordApiUrl = "https://discord.com/api/v10/invites/usv255Pw4t?with_counts=true&with_expiration=true",
    YouTubeUrl = "https://youtube.com/@tzuanww",
    -- Optional: set getgenv().TzuanAutoExecUrl or getgenv().TzuanAutoExecFile to re-run after teleport
    AutoExecUrl = (getgenv and getgenv().TzuanAutoExecUrl) or nil,
    AutoExecFile = (getgenv and getgenv().TzuanAutoExecFile) or nil,
    ConfigFolder = "TzuanHub",
    MediaFolder = "TzuanHub/media",
    WebhookConfigFile = "TzuanHub/webhook_config.json",
    SessionStatsFile = "TzuanHub/session_stats.json",
    -- Verified external animated VP8 WebM video (1280x720, 826 KB, V_VP8 for Roblox VideoFrame)
    VideoUrl = (getgenv and getgenv().TzuanVideoUrl)
        or "https://upload.wikimedia.org/wikipedia/commons/1/13/Artist%E2%80%99s_impression_of_the_black_hole_inside_NGC_300_X-1_%28ESO_1004c%29.webm",
    -- Verified Tzuan | Community official Discord splash artwork & server icon (HTTP 200 PNG)
    SplashUrl = (getgenv and getgenv().TzuanImageUrl)
        or "https://cdn.discordapp.com/splashes/1355811230870409368/e448d5500501fa5ddb56447139c13d39.png?size=1024",
    IconUrl = (getgenv and getgenv().TzuanIconUrl)
        or "https://cdn.discordapp.com/icons/1355811230870409368/f605feb6a710a84148a90fe36857ddc0.png?size=256",
    -- Verified crisp white brand mark PNGs (HTTP 200 PNG, 1.7 KB / 1.1 KB)
    DiscordLogoUrl = "https://img.icons8.com/ios-filled/100/ffffff/discord-logo.png",
    YouTubeLogoUrl = "https://img.icons8.com/ios-filled/100/ffffff/youtube-play.png",
    -- Optional external animated spritesheet/flipbook override
    SpriteSheet = (getgenv and getgenv().TzuanSpriteSheet) or nil,
}

local PlayRequest = game:GetService("ReplicatedStorage").Shared.Universe.Network.RemoteEvent.PlayRequest

local function disableStreamingPause()
    pcall(function()
        GuiService:SetGameplayPausedNotificationEnabled(false)
    end)
    pcall(function()
        workspace.StreamingPauseMode = Enum.StreamingPauseMode.Disabled
    end)
    pcall(function()
        if type(sethiddenproperty) == "function" then
            sethiddenproperty(workspace, "StreamingPauseMode", Enum.StreamingPauseMode.Disabled)
            sethiddenproperty(workspace, "InterpolationThrottling", Enum.InterpolationThrottlingMode.Disabled)
        end
    end)
    pcall(function()
        if type(hookfunction) == "function" and GuiService.IsGameplayPaused then
            hookfunction(GuiService.IsGameplayPaused, function()
                return false
            end)
        end
    end)
    pcall(function()
        local coreGui = game:GetService("CoreGui")
        local pauseNotif = coreGui:FindFirstChild("RobloxNetworkPauseNotification", true)
        if pauseNotif then
            pauseNotif.Enabled = false
        end
    end)
end

disableStreamingPause()

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
    task.wait()
    LocalPlayer = Players.LocalPlayer
end

local INGAME_PLACE_ID = 70876832253163
local LOBBY_PLACE_ID = 116495829188952

if game.PlaceId ~= INGAME_PLACE_ID and game.PlaceId ~= LOBBY_PLACE_ID then
    return
end

local function formatTime(seconds)
    local total = math.max(0, math.floor(seconds))
    local hours = math.floor(total / 3600)
    local minutes = math.floor((total % 3600) / 60)
    local secs = total % 60
    return string.format("%02d:%02d:%02d", hours, minutes, secs)
end

local function getCharacterAndRoot()
    local char = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
    return char, char:WaitForChild("HumanoidRootPart")
end

local function isAutoExec()
    if getgenv and getgenv().autoexec == true then
        return true
    end
    return _G.autoexec == true
end

local function queueAutoExec()
    local qot = rawget(_G, "queue_on_teleport") or queue_on_teleport or queueonteleport
    if type(qot) ~= "function" then
        return
    end
    local prefix = isAutoExec() and "getgenv().autoexec = true; " or ""
    local autoUrl = (getgenv and getgenv().TzuanAutoExecUrl) or TZUAN_CONFIG.AutoExecUrl
    local autoFile = (getgenv and getgenv().TzuanAutoExecFile) or TZUAN_CONFIG.AutoExecFile
    if type(autoUrl) == "string" and #autoUrl > 0 then
        local safeUrl = string.format("%q", autoUrl)
        qot(prefix .. "getgenv().TzuanAutoExecUrl = " .. safeUrl .. "; loadstring(game:HttpGet(" .. safeUrl .. "))()")
    elseif type(autoFile) == "string" and #autoFile > 0 then
        local safeFile = string.format("%q", autoFile)
        qot(prefix .. "getgenv().TzuanAutoExecFile = " .. safeFile .. "; loadfile(" .. safeFile .. ")()")
    end
end

local function hasCowboyClass()
    local ok, isCowboy = pcall(function()
        local controller = require(ReplicatedStorage.Client.Universe.PlayerDataController)
        return controller._replica and controller._replica.Data and controller._replica.Data.currentClass == "Cowboy"
    end)
    return ok and isCowboy == true
end

local function runInGameFarm(setStatus, getBondsCollected, onTelemetry, onMatchEnd, getFarmSettings)
    local function emitTelemetry(patch)
        if type(onTelemetry) == "function" then
            pcall(onTelemetry, patch)
        end
    end

    local char = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
    char:WaitForChild("HumanoidRootPart")

    local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Universe"):WaitForChild("Remotes"))
    local clientReplicator = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("Universe"):WaitForChild("Replication"):WaitForChild("clientReplicator"))
    local world = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Universe"):WaitForChild("ECS"):WaitForChild("world"))
    local components = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Universe"):WaitForChild("ECS"):WaitForChild("components"))

    local function moveToTarget(hrp, character, targetPosOrFn, maxSteps)
        for _, part in ipairs(character:GetChildren()) do
            if part:IsA("BasePart") then
                part.CanCollide = false
            end
        end
        for _ = 1, (maxSteps or 350) do
            local targetPos = typeof(targetPosOrFn) == "function" and targetPosOrFn() or targetPosOrFn
            local diff = targetPos - hrp.Position
            if diff.Magnitude <= 5 then
                return true
            end
            hrp.CFrame = CFrame.new(hrp.Position + diff.Unit * math.min(diff.Magnitude, 0.8))
            hrp.AssemblyLinearVelocity = Vector3.zero
            task.wait(0.04)
        end
        return false
    end

    local function findBestHorse(refPos)
        local myChar = LocalPlayer.Character
        local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
        local bestModel, bestServerEntity
        local bestScore = math.huge

        for entity, model in world:query(components.ModelInstance) do
            if typeof(model) == "Instance"
                and model.Name == "Model_Horse"
                and model.Parent ~= nil
                and model.Parent.Name ~= "RuntimeItems"
            then
                local serverEntity = clientReplicator:get_server_entity(entity)
                local seat = model:FindFirstChildWhichIsA("VehicleSeat", true)
                local occupiedByOther = seat and seat.Occupant and seat.Occupant ~= myHum and seat.Occupant.Health > 0

                if serverEntity and seat and not occupiedByOther then
                    local ownerId = world:get(entity, components.MasteryHorseOwnerUserId)
                    local dist = (model:GetPivot().Position - refPos).Magnitude
                    if ownerId == LocalPlayer.UserId or not seat.Disabled then
                        local ownerPenalty = (ownerId == LocalPlayer.UserId) and 0 or 1000
                        local disabledPenalty = (not seat.Disabled) and 0 or 500
                        local score = ownerPenalty + disabledPenalty + dist
                        if score < bestScore then
                            bestScore = score
                            bestModel = model
                            bestServerEntity = serverEntity
                        end
                    end
                end
            end
        end

        return bestModel, bestServerEntity
    end

    local function findBestSaddle(refPos)
        local bestEntity, bestServerEntity, bestPos, bestModel
        local bestScore = math.huge

        for entity, objectId in world:query(components.ObjectId) do
            if tostring(objectId) == "saddle" and not world:target(entity, components.ShopProperty) then
                local transform = world:get(entity, components.Transform)
                local serverEntity = clientReplicator:get_server_entity(entity)
                if serverEntity and transform and transform.Position.Magnitude > 1 then
                    local dist = (transform.Position - refPos).Magnitude
                    local ownerId = world:get(entity, components.OwnedByUserId)
                    local score = ((ownerId == LocalPlayer.UserId) and 0 or 1000) + dist
                    if score < bestScore then
                        bestScore = score
                        bestEntity = entity
                        bestServerEntity = serverEntity
                        bestPos = transform.Position
                        bestModel = world:get(entity, components.ModelInstance)
                    end
                end
            end
        end

        return bestEntity, bestServerEntity, bestPos, bestModel
    end

    local function disableFallStates(hum)
        hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
        hum:SetStateEnabled(Enum.HumanoidStateType.Freefall, false)
        hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
        hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
    end

    local function mountHorse()
        local character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
        local hum = character:WaitForChild("Humanoid")
        local hrp = character:WaitForChild("HumanoidRootPart")

        if hum.Health <= 0 then
            print("[Tzuan] mountFail: dead0")
            return nil
        end

        -- Already mounted on a valid horse
        if hum.SeatPart and hum.SeatPart:IsA("VehicleSeat") and not hum.SeatPart.Disabled then
            local horseModel = hum.SeatPart:FindFirstAncestorOfClass("Model")
            if typeof(horseModel) == "Instance"
                and horseModel.Name == "Model_Horse"
                and horseModel.Parent ~= nil
                and horseModel.Parent.Name ~= "RuntimeItems"
            then
                pcall(function()
                    disableFallStates(hum)
                end)
                return horseModel
            end
        end

        -- Find an available horse, or spawn from Class Items crate
        local horse, horseServerEntity = findBestHorse(hrp.Position)
        if not horse then
            local crateServerEntity, cratePos
            for entity, name in world:query(components.Name) do
                if name == "Class Items" then
                    crateServerEntity = clientReplicator:get_server_entity(entity)
                    local tf = world:get(entity, components.Transform)
                    if tf then
                        cratePos = tf.Position
                    end
                    break
                end
            end

            if crateServerEntity and cratePos then
                moveToTarget(hrp, character, cratePos + Vector3.new(0, 2.5, 0), 200)
                task.wait(0.1)
                Remotes.Actionable:FireServer(crateServerEntity)
            end

            local startTick = tick()
            while not horse and tick() - startTick < 6 do
                horse, horseServerEntity = findBestHorse(hrp.Position)
                if horse then
                    break
                end
                task.wait(0.08)
            end
        end

        if not horse then
            local debugList = {}
            for _, inst in ipairs(workspace:GetDescendants()) do
                if inst:IsA("Model") and inst.Name == "Model_Horse" then
                    local h = inst:FindFirstChildOfClass("Humanoid")
                    local vs = inst:FindFirstChildWhichIsA("VehicleSeat", true)
                    table.insert(debugList, string.format(
                        "%s(hp=%.0f,y=%.0f,dis=%s)",
                        inst.Parent and inst.Parent.Name or "nil",
                        h and h.Health or -1,
                        inst:GetPivot().Position.Y,
                        tostring(vs and vs.Disabled)
                    ))
                end
            end
            print("[Tzuan] mountFail: noHorse | " .. table.concat(debugList, ","))
            return nil
        end

        local seat = horse:FindFirstChildWhichIsA("VehicleSeat", true) or horse:FindFirstChildWhichIsA("Seat", true)
        if not seat then
            print("[Tzuan] mountFail: noSeat")
            return nil
        end

        -- If seat is disabled (unsaddled), find a saddle and weld it onto the horse
        if seat.Disabled then
            local saddleEntity, saddleServerEntity, saddlePos, saddleModel
            local startTick = tick()
            while tick() - startTick < 3 do
                saddleEntity, saddleServerEntity, saddlePos, saddleModel = findBestSaddle(hrp.Position)
                if saddleServerEntity and saddlePos then
                    break
                end
                task.wait(0.1)
            end

            if saddleServerEntity and saddlePos then
                moveToTarget(hrp, character, saddlePos + Vector3.new(0, 2, 0), 250)
                task.wait(0.1)
                Remotes.StartDrag:FireServer(saddleServerEntity)
                task.wait(0.12)

                moveToTarget(hrp, character, function()
                    local hPos = horse:GetPivot().Position
                    if saddleModel and saddleModel.Parent then
                        saddleModel:PivotTo(CFrame.new(hPos + Vector3.new(0, 2, 0)))
                    end
                    return hPos + Vector3.new(0, 2, 0)
                end, 350)

                local saddlePart = saddleModel and saddleModel:FindFirstChildWhichIsA("BasePart", true)
                local horsePart = horse.PrimaryPart or horse:FindFirstChildWhichIsA("BasePart", true)
                if saddleModel and saddleModel.Parent and horsePart then
                    saddleModel:PivotTo(horsePart.CFrame)
                end

                if saddlePart and type(firetouchinterest) == "function" then
                    for _, part in ipairs(horse:GetDescendants()) do
                        if part:IsA("BasePart") and saddlePart:IsDescendantOf(workspace) then
                            pcall(firetouchinterest, saddlePart, part, 0)
                        end
                    end
                    task.wait(0.1)
                    for _, part in ipairs(horse:GetDescendants()) do
                        if part:IsA("BasePart") and saddlePart:IsDescendantOf(workspace) then
                            pcall(firetouchinterest, saddlePart, part, 1)
                        end
                    end
                end

                task.wait(0.25)
                pcall(function()
                    Remotes.StopDrag:FireServer(saddleServerEntity)
                end)

                local waitStart = tick()
                local welded = false
                while seat.Disabled and tick() - waitStart < 2.5 do
                    if not welded and tick() - waitStart > 1 then
                        welded = true
                        pcall(function()
                            Remotes.Weld:FireServer(saddleServerEntity, horseServerEntity)
                        end)
                    end
                    task.wait(0.08)
                end
            end
        end

        if seat.Disabled then
            print("[Tzuan] mountFail: seatDisabled")
            return nil
        end

        if (seat.Position - hrp.Position).Magnitude > 50 then
            moveToTarget(hrp, character, function()
                return seat.Position + Vector3.new(0, 1, 0)
            end, 100)
        end

        local horseRoot = horse.PrimaryPart or seat
        horseRoot.AssemblyLinearVelocity = Vector3.zero
        horseRoot.AssemblyAngularVelocity = Vector3.zero
        horse:PivotTo(CFrame.new(horse:GetPivot().Position + Vector3.new(0, 1, 0)))

        for _ = 1, 30 do
            if hum.Health <= 0 then
                print("[Tzuan] mountFail: dead0")
                return nil
            end
            if hum.SeatPart == seat then
                pcall(function()
                    disableFallStates(hum)
                end)
                task.wait(0.25)
                return horse
            end
            if not hum.SeatPart then
                if seat.Occupant and seat.Occupant ~= hum then
                    pcall(function()
                        seat.Occupant.Sit = false
                    end)
                end
                horseRoot.AssemblyLinearVelocity = Vector3.zero
                horseRoot.AssemblyAngularVelocity = Vector3.zero
                hrp.CFrame = seat.CFrame + Vector3.new(0, 0.5, 0)
                hrp.AssemblyLinearVelocity = Vector3.zero
                if not seat.Occupant then
                    pcall(function()
                        seat:Sit(hum)
                    end)
                end
            end
            task.wait(0.06)
        end

        if hum.SeatPart == seat then
            return horse
        end

        print(string.format(
            "[Tzuan] mountFail: sitFail hp=%.0f occ=%s parent=%s",
            hum.Health,
            tostring(seat.Occupant),
            tostring(horse.Parent and horse.Parent.Name)
        ))
        return nil
    end

    -- Safety floor under the horse when floating in the air
    local floorPart = Instance.new("Part")
    floorPart.Size = Vector3.new(200, 6, 200)
    floorPart.Anchored = true
    floorPart.CanCollide = true
    floorPart.Transparency = 1
    floorPart.CFrame = CFrame.new(0, -500, 0)
    floorPart.Parent = workspace

    local safeAirPos = nil

    local function pivotHorse(horseModel, targetPos, yOffset, highAltitude)
        local root = horseModel.PrimaryPart or horseModel:FindFirstChild("HumanoidRootPart") or horseModel:FindFirstChildWhichIsA("BasePart")
        task.spawn(function()
            pcall(function()
                LocalPlayer:RequestStreamAroundAsync(targetPos)
            end)
        end)

        local character = LocalPlayer.Character
        local y = highAltitude and (math.max(targetPos.Y, 4) + 140) or (targetPos.Y + (type(yOffset) == "number" and yOffset or 14))
        local dest = Vector3.new(targetPos.X, y, targetPos.Z)
        safeAirPos = highAltitude and dest or nil
        floorPart.CFrame = CFrame.new(targetPos.X, y - 6.5, targetPos.Z)

        local horseHum = horseModel:FindFirstChildOfClass("Humanoid")
        if horseHum then
            pcall(function()
                horseHum:SetStateEnabled(Enum.HumanoidStateType.Freefall, false)
            end)
        end
        if character then
            for _, part in ipairs(character:GetChildren()) do
                if part:IsA("BasePart") then
                    part.CanCollide = false
                end
            end
        end
        if root then
            root.Anchored = false
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end
        horseModel:PivotTo(CFrame.new(dest))
    end

    local function findNearestBond(refPos, collectedSet)
        local bestEntity, bestPos, bestServerEntity
        local bestDist = math.huge

        for entity, objectId in world:query(components.ObjectId) do
            if objectId == "bond" and not collectedSet[entity] then
                local tf = world:get(entity, components.Transform)
                local serverEntity = clientReplicator:get_server_entity(entity)
                if tf and tf.Position.Magnitude > 1 and serverEntity then
                    local dist = (tf.Position - refPos).Magnitude
                    if dist < bestDist then
                        bestDist = dist
                        bestEntity = entity
                        bestPos = tf.Position
                        bestServerEntity = serverEntity
                    end
                end
            end
        end

        return bestEntity, bestPos, bestServerEntity
    end

    local function collectBondEntity(entity, serverEntity)
        if Remotes.Pickup and world:has(entity, components.Pickupable) then
            Remotes.Pickup:FireServer(serverEntity)
        elseif Remotes.Actionable then
            Remotes.Actionable:FireServer(serverEntity)
        end
    end

    local finished = false
    local function finishAndReturn(reason)
        if finished then
            return
        end
        finished = true
        print("[Tzuan] FINISH: " .. tostring(reason or "done"))
        pcall(function()
            floorPart:Destroy()
        end)
        local finalReason = reason or "Completed! Returning to lobby..."
        setStatus(finalReason)
        emitTelemetry({ phase = "returning" })
        if type(onMatchEnd) == "function" then
            pcall(onMatchEnd, finalReason)
        end
        queueAutoExec()
        local remotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
        local returnRemote = remotesFolder and remotesFolder:FindFirstChild("ReturnToLooby")
        if returnRemote then
            returnRemote:FireServer()
            task.wait(5)
        end
        TeleportService:Teleport(LOBBY_PLACE_ID, LocalPlayer)
    end

    local function countAllBonds()
        local count = 0
        for _, objectId in world:query(components.ObjectId) do
            if objectId == "bond" then
                count = count + 1
            end
        end
        return count
    end

    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.Died:Connect(function()
            finishAndReturn("Died! Returning to lobby...")
        end)
    end

    emitTelemetry({ phase = "mounting" })
    local horse = mountHorse()
    if not horse then
        horse = mountHorse()
    end
    if not horse then
        finishAndReturn("Horse mount failed! Returning to lobby...")
        return
    end

    setStatus("Farming bonds...")
    emitTelemetry({ phase = "farming" })

    local collectedBonds = {}
    local collectedCount = 0
    local maxBondsSeen = countAllBonds()

    local function waitEntityRemoved(entity, timeout)
        local deadline = os.clock() + timeout
        while world:contains(entity) and os.clock() < deadline do
            RunService.Heartbeat:Wait()
        end
        return not world:contains(entity)
    end

    local function collectNearbyBonds(isTopPOI)
        local myHum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        local lastHealth = (myHum and myHum.Health) or 100
        local lastBondPos = nil
        local batchCount = 0

        while not finished do
            horse = mountHorse()
            if not horse then
                return false
            end

            local bondEntity, bondPos, serverEntity = findNearestBond(horse:GetPivot().Position, collectedBonds)
            if not bondEntity then
                if lastBondPos then
                    pivotHorse(horse, lastBondPos, false, true)
                end
                return true
            end

            local wasHigh = safeAirPos ~= nil
            lastBondPos = bondPos
            pivotHorse(horse, bondPos, -4)
            task.wait(wasHigh and 0.085 or 0.065)

            collectBondEntity(bondEntity, serverEntity)
            if not waitEntityRemoved(bondEntity, 0.14) then
                local retryOffsets = bondPos.Z < -46000 and { -1.5 } or { -1.5, 2 }
                for _, yOff in ipairs(retryOffsets) do
                    if not world:contains(bondEntity) then
                        break
                    end
                    pivotHorse(horse, bondPos, yOff)
                    task.wait(0.07)
                    collectBondEntity(bondEntity, serverEntity)
                    if waitEntityRemoved(bondEntity, 0.16) then
                        break
                    end
                end
            end

            collectedBonds[bondEntity] = true
            if not world:contains(bondEntity) then
                collectedCount = collectedCount + 1
                maxBondsSeen = math.max(maxBondsSeen, countAllBonds() + collectedCount)
                emitTelemetry({
                    collectedCount = collectedCount,
                    maxBondsSeen = maxBondsSeen,
                    zCoord = bondPos.Z,
                })
            end
            batchCount = batchCount + 1

            local horseHum = horse:FindFirstChildOfClass("Humanoid")
            local curHum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            local curHealth = (curHum and curHum.Health) or lastHealth
            local tookDamage = curHealth < lastHealth
            lastHealth = curHealth

            local needLift = isTopPOI or bondPos.Z < -46000
            if not needLift then
                needLift = batchCount >= 2 or tookDamage or (horseHum and horseHum.Health < 70) or curHealth < 70
            end

            if needLift then
                batchCount = 0
                pivotHorse(horse, bondPos, false, true)
                local waitTime
                if tookDamage or (horseHum and horseHum.Health < 85) then
                    waitTime = 0.25
                elseif bondPos.Z < -46000 then
                    waitTime = 0.16
                else
                    waitTime = 0.1
                end
                task.wait(waitTime)
                lastBondPos = nil
            end
        end

        return false
    end

    local visitedPOIs = {}
    local ignoredModels = {
        default = true,
        StartingZone = true,
        StartingBaseplate = true,
        SuspiciousLevers = true,
        Model_Horse = true,
        MexicoSign = true,
        TravellingMerchant = true,
        TeslaLab = true,
    }

    local function findNearbyPOIs(targetZ, maxRangeZ)
        maxRangeZ = maxRangeZ or 1800
        local pois = {}

        local towns = workspace:FindFirstChild("Towns")
        if towns then
            for _, child in ipairs(towns:GetChildren()) do
                if child:IsA("Model") and not visitedPOIs[child] then
                    local ok, pos = pcall(function()
                        return child:GetPivot().Position
                    end)
                    if ok and pos and math.abs(pos.Z - targetZ) <= maxRangeZ then
                        table.insert(pois, {
                            model = child,
                            pos = pos,
                            isTown = true,
                            isTopPOI = false,
                        })
                    end
                end
            end
        end

        for _, child in ipairs(workspace:GetChildren()) do
            if child:IsA("Model")
                and not ignoredModels[child.Name]
                and not child.Name:find("wanderer")
                and not child.Name:find("Unicorn")
                and not Players:GetPlayerFromCharacter(child)
                and not visitedPOIs[child]
            then
                local ok, pos = pcall(function()
                    return child:GetPivot().Position
                end)
                if ok and pos and pos.Z < 29000 and math.abs(pos.Z - targetZ) <= maxRangeZ then
                    table.insert(pois, {
                        model = child,
                        pos = pos,
                        isTown = false,
                        isTopPOI = true,
                    })
                end
            end
        end

        table.sort(pois, function(a, b)
            return a.pos.Z > b.pos.Z
        end)
        return pois
    end

    local function countActiveBonds()
        local count = 0
        for entity, objectId in world:query(components.ObjectId) do
            if objectId == "bond" and not collectedBonds[entity] then
                local tf = world:get(entity, components.Transform)
                if tf and tf.Position.Magnitude > 1 and clientReplicator:get_server_entity(entity) then
                    count = count + 1
                end
            end
        end
        return count
    end

    local function waitForBondsToStream(maxWait, quietWait)
        local startTime = os.clock()
        local lastCount = countActiveBonds()
        local lastChange = startTime
        quietWait = quietWait or 0.25

        while not finished and os.clock() - startTime < maxWait do
            task.wait(0.06)
            if safeAirPos and horse and (safeAirPos - horse:GetPivot().Position).Magnitude > 10 then
                pivotHorse(horse, Vector3.new(safeAirPos.X, math.max(safeAirPos.Y - 140, 0), safeAirPos.Z), false, true)
            end
            local curCount = countActiveBonds()
            if curCount > lastCount then
                lastCount = curCount
                lastChange = os.clock()
            elseif curCount > 0 and os.clock() - lastChange >= quietWait then
                return
            end
        end
    end

    local function getPOISubPositions(poi)
        local positions = {}
        if poi.isTown then
            local deadline = os.clock() + 0.6
            local buildings = poi.model:FindFirstChild("Buildings")
            while (not buildings or #buildings:GetChildren() == 0) and os.clock() < deadline do
                task.wait(0.06)
                buildings = poi.model:FindFirstChild("Buildings")
            end
            if buildings then
                for _, bldg in ipairs(buildings:GetChildren()) do
                    if bldg:IsA("Model") and bldg.Name:find("Bank") then
                        local ok, pos = pcall(function()
                            return bldg:GetPivot().Position
                        end)
                        if ok and pos then
                            table.insert(positions, pos)
                        end
                    end
                end
            end
        elseif poi.isTopPOI then
            table.insert(positions, poi.pos)
            for _, child in ipairs(poi.model:GetChildren()) do
                if child:IsA("Model") and #positions < 3 then
                    local ok, pos = pcall(function()
                        return child:GetPivot().Position
                    end)
                    if ok and pos then
                        local farEnough = true
                        for _, existing in ipairs(positions) do
                            if (existing - pos).Magnitude < 140 then
                                farEnough = false
                                break
                            end
                        end
                        if farEnough then
                            table.insert(positions, pos)
                        end
                    end
                end
            end
        end

        if #positions == 0 then
            table.insert(positions, poi.pos)
        end
        return positions
    end

    local function farmStop(stop, stopIndex, totalStops)
        if finished then
            return false
        end

        horse = mountHorse()
        if not horse then
            return false
        end

        setStatus(string.format("Farming %d/%d...", stopIndex, totalStops))
        emitTelemetry({
            stopIndex = stopIndex,
            totalStops = totalStops,
            zCoord = stop.pos.Z,
            phase = "farming",
        })
        local poiCount = 0

        if stop.isEndgame then
            local endgameSpots = {
                Vector3.new(-25, 2, -47650),
                Vector3.new(-200, 2, -47650),
            }
            for _, spot in ipairs(endgameSpots) do
                if finished then
                    return false
                end
                pivotHorse(horse, spot, false, true)
                waitForBondsToStream(1.3, 0.22)
                if not collectNearbyBonds(true) then
                    return false
                end
            end
        else
            pivotHorse(horse, stop.pos, false, true)
            if stop.anchor then
                local startTime = os.clock()
                local waitDur = (stopIndex <= 3) and 2.3 or 2
                local repivoted = false
                while not finished and os.clock() - startTime < waitDur do
                    if countActiveBonds() > 0 then
                        waitForBondsToStream(0.45, 0.22)
                        break
                    end
                    if not repivoted and os.clock() - startTime >= 1 then
                        repivoted = true
                        pivotHorse(horse, stop.pos, false, true)
                    end
                    task.wait(0.06)
                end
            else
                local startTime = os.clock()
                while not finished and os.clock() - startTime < 0.4 do
                    if #findNearbyPOIs(stop.pos.Z, 1800) > 0 or countActiveBonds() > 0 then
                        break
                    end
                    task.wait(0.06)
                end
            end

            local pois = findNearbyPOIs(stop.pos.Z, 1800)
            local hasTopPOI = false
            for _, poi in ipairs(pois) do
                if poi.isTopPOI then
                    hasTopPOI = true
                    break
                end
            end

            local beforeCount = collectedCount
            if countActiveBonds() > 0 then
                if not collectNearbyBonds(hasTopPOI) then
                    return false
                end
            end

            if stop.anchor and (horse:GetPivot().Position - stop.pos).Magnitude > 1000 then
                pivotHorse(horse, stop.pos, false, true)
                waitForBondsToStream(1.2, 0.22)
                if not collectNearbyBonds(hasTopPOI) then
                    return false
                end
            end

            for _, poi in ipairs(pois) do
                if finished then
                    return false
                end
                visitedPOIs[poi.model] = true
                poiCount = poiCount + 1

                if (not poi.isTown or collectedCount == beforeCount) or poi.isTopPOI then
                    for _, subPos in ipairs(getPOISubPositions(poi)) do
                        if finished then
                            return false
                        end
                        pivotHorse(horse, subPos, false, true)
                        waitForBondsToStream(1.4, 0.22)
                        if not collectNearbyBonds(poi.isTopPOI) then
                            return false
                        end
                    end
                end
            end
        end

        maxBondsSeen = math.max(maxBondsSeen, countAllBonds() + collectedCount)
        local curPos = horse:GetPivot().Position
        local myHum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        local hp = (myHum and myHum.Health) or -1

        emitTelemetry({
            stopIndex = stopIndex,
            totalStops = totalStops,
            zCoord = curPos.Z,
            poiCount = poiCount,
            collectedCount = collectedCount,
            maxBondsSeen = maxBondsSeen,
        })

        print(string.format(
            "[Tzuan] Stop %d/%d (z=%.0f) | pos=%.0f,%.0f,%.0f | pois=%d | hp=%.0f | bonds=%d/%d | gui=%d",
            stopIndex,
            totalStops,
            stop.pos.Z,
            curPos.X,
            curPos.Y,
            curPos.Z,
            poiCount,
            hp,
            collectedCount,
            maxBondsSeen,
            getBondsCollected()
        ))

        return true
    end

    if not collectNearbyBonds() then
        return
    end

    local anchors = {
        Vector3.new(-640.7, 35.1, 21950.3),
        Vector3.new(-115.8, 49.9, 14062.7),
        Vector3.new(-168.1, 80, 6071.4),
        Vector3.new(-533.1, 36.3, -1782),
        Vector3.new(354.9, 27.1, -8348.3),
        Vector3.new(94.1, 32.3, -17690.3),
        Vector3.new(-642.4, 42.1, -25633.5),
        Vector3.new(212.4, 56.2, -33732.7),
        Vector3.new(10, 12, -47647),
    }

    local baseStops = {}
    local function addIntermediateStops(zStart, zEnd)
        local dz = zStart - zEnd
        if dz <= 3600 then
            return
        end
        local segments = math.ceil(dz / 3400)
        for step = 1, segments - 1 do
            local z = zStart - (dz * step / segments)
            table.insert(baseStops, { pos = Vector3.new(0, 30, z), anchor = false, isEndgame = false })
        end
    end

    addIntermediateStops(28000, anchors[1].Z)
    for i, anchorPos in ipairs(anchors) do
        table.insert(baseStops, { pos = anchorPos, anchor = true, isEndgame = (anchorPos.Z < -46000) })
        if i < #anchors then
            addIntermediateStops(anchorPos.Z, anchors[i + 1].Z)
        end
    end

    local function readFarmPlan()
        local mode = "Normal"
        local target = #baseStops -- 27
        if type(getFarmSettings) == "function" then
            local ok, cfgMode, cfgStops = pcall(getFarmSettings)
            if ok and type(cfgMode) == "string" then
                mode = cfgMode
            end
            if ok and mode ~= "Normal" and tonumber(cfgStops) then
                target = math.clamp(math.floor(tonumber(cfgStops)), 20, 80)
            end
        end
        if mode == "Normal" then
            target = #baseStops
        end
        return mode, target
    end

    local function getStopAt(idx, mode)
        local base = baseStops[idx]
        if base then
            return {
                pos = base.pos,
                anchor = base.anchor,
                isEndgame = (base.isEndgame == true and mode ~= "Endless"),
            }
        end
        local extraStep = idx - #baseStops
        local lastZ = anchors[#anchors].Z
        return {
            pos = Vector3.new(0, 30, lastZ - (extraStep * 3000)),
            anchor = false,
            isEndgame = false,
        }
    end

    local initMode, initTarget = readFarmPlan()
    emitTelemetry({ stopIndex = 0, totalStops = initTarget })

    local idx = 1
    while true do
        local curMode, targetStops = readFarmPlan()
        if idx > targetStops then
            break
        end
        local stop = getStopAt(idx, curMode)
        if not farmStop(stop, idx, targetStops) then
            finishAndReturn("Horse lost! Returning to lobby...")
            return
        end
        idx = idx + 1
    end

    local _, finalTotal = readFarmPlan()
    local pct = (maxBondsSeen > 0) and (collectedCount / maxBondsSeen * 100) or 100
    print(string.format("[Tzuan] DONE (%s, %d stops) bonds=%d/%d (%.1f%%) | gui=%d", initMode, finalTotal, collectedCount, maxBondsSeen, pct, getBondsCollected()))
    emitTelemetry({ stopIndex = finalTotal, totalStops = finalTotal, phase = "done" })
    finishAndReturn("Completed! Returning to lobby...")
end

-- ============================================================================
-- TZUAN AETHER V2.5 UI & DISCORD WEBHOOK ENGINE
-- Refined Dark Glass HUD • Always-On Aurora + External VP8 WebM / Artwork
-- Verified Assets: Fluent Acrylic, WindUI Shadow, Rayfield Lucide 48px,
-- Dead Rails Bond Asset (116863509767780), Live Discord Community Presence
-- ============================================================================

local TZUAN_ASSETS = {
    Shadow9Slice = "rbxassetid://8992230677",
    ShadowSliceCenter = Rect.new(99, 99, 99, 99),
    AcrylicTex = "rbxassetid://9968344105",
    AcrylicNoise = "rbxassetid://9968344227",
    FontAsset = "rbxassetid://12187365364",
    BondIcon = "rbxassetid://116863509767780",
    Icons = {
        ["clock"] = { Id = "rbxassetid://16898613044", Size = Vector2.new(48, 48), Offset = Vector2.new(771, 661) },
        ["gem"] = { Id = "rbxassetid://16898613353", Size = Vector2.new(48, 48), Offset = Vector2.new(918, 857) },
        ["palette"] = { Id = "rbxassetid://16898613613", Size = Vector2.new(48, 48), Offset = Vector2.new(453, 918) },
        ["check"] = { Id = "rbxassetid://16898612819", Size = Vector2.new(48, 48), Offset = Vector2.new(710, 869) },
        ["minus"] = { Id = "rbxassetid://16898613613", Size = Vector2.new(48, 48), Offset = Vector2.new(771, 196) },
        ["maximize-2"] = { Id = "rbxassetid://16898613613", Size = Vector2.new(48, 48), Offset = Vector2.new(820, 514) },
        ["x"] = { Id = "rbxassetid://16898613869", Size = Vector2.new(48, 48), Offset = Vector2.new(869, 906) },
        ["alert-triangle"] = { Id = "rbxassetid://16898612629", Size = Vector2.new(48, 48), Offset = Vector2.new(771, 98) },
        ["info"] = { Id = "rbxassetid://16898613509", Size = Vector2.new(48, 48), Offset = Vector2.new(612, 869) },
        ["users"] = { Id = "rbxassetid://16898613869", Size = Vector2.new(48, 48), Offset = Vector2.new(967, 98) },
        ["youtube"] = { Id = "rbxassetid://16898613869", Size = Vector2.new(48, 48), Offset = Vector2.new(820, 955) },
        ["message-circle"] = { Id = "rbxassetid://16898613613", Size = Vector2.new(48, 48), Offset = Vector2.new(563, 820) },
        ["webhook"] = { Id = "rbxassetid://16898613869", Size = Vector2.new(48, 48), Offset = Vector2.new(967, 196) },
        ["send"] = { Id = "rbxassetid://16898613699", Size = Vector2.new(48, 48), Offset = Vector2.new(967, 857) },
        ["save"] = { Id = "rbxassetid://16898613699", Size = Vector2.new(48, 48), Offset = Vector2.new(918, 453) },
    },
}

local TZUAN_THEMES = {
    {
        Name = "Tzuan Prism",
        AccentA = Color3.fromRGB(26, 213, 255),   -- Official Tzuan Community Cyan #1ad5ff
        AccentB = Color3.fromRGB(189, 149, 255),  -- Official Tzuan Community Amethyst #bd95ff
        AccentC = Color3.fromRGB(64, 232, 204),
        Gold = Color3.fromRGB(255, 216, 92),
        GoldDeep = Color3.fromRGB(245, 158, 48),
        Surface = Color3.fromRGB(8, 11, 20),
        Card = Color3.fromRGB(14, 19, 34),
        CardStroke = Color3.fromRGB(120, 168, 255),
    },
    {
        Name = "Solar Amber",
        AccentA = Color3.fromRGB(255, 196, 86),
        AccentB = Color3.fromRGB(255, 108, 62),
        AccentC = Color3.fromRGB(244, 72, 114),
        Gold = Color3.fromRGB(255, 222, 108),
        GoldDeep = Color3.fromRGB(245, 134, 38),
        Surface = Color3.fromRGB(15, 10, 9),
        Card = Color3.fromRGB(26, 17, 15),
        CardStroke = Color3.fromRGB(255, 174, 96),
    },
    {
        Name = "Violet Dusk",
        AccentA = Color3.fromRGB(244, 114, 182),
        AccentB = Color3.fromRGB(167, 102, 250),
        AccentC = Color3.fromRGB(56, 189, 248),
        Gold = Color3.fromRGB(255, 214, 107),
        GoldDeep = Color3.fromRGB(245, 142, 74),
        Surface = Color3.fromRGB(14, 9, 19),
        Card = Color3.fromRGB(24, 15, 34),
        CardStroke = Color3.fromRGB(216, 132, 250),
    },
    {
        Name = "Emerald Slate",
        AccentA = Color3.fromRGB(36, 232, 162),
        AccentB = Color3.fromRGB(22, 184, 214),
        AccentC = Color3.fromRGB(142, 224, 92),
        Gold = Color3.fromRGB(255, 220, 102),
        GoldDeep = Color3.fromRGB(245, 156, 48),
        Surface = Color3.fromRGB(7, 15, 14),
        Card = Color3.fromRGB(13, 27, 24),
        CardStroke = Color3.fromRGB(74, 212, 160),
    },
}

local function formatNumber(n)
    local num = math.floor(tonumber(n) or 0)
    local str = tostring(math.abs(num))
    local formatted = string.reverse(str):gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
    return (num < 0 and "-" or "") .. formatted
end

local TzuanUi = {}

function TzuanUi.getGuiParent()
    if type(gethui) == "function" then
        local ok, root = pcall(gethui)
        if ok and typeof(root) == "Instance" then
            return root
        end
    end
    local okCore, coreGui = pcall(function()
        return game:GetService("CoreGui")
    end)
    if okCore and typeof(coreGui) == "Instance" then
        local okTest, probe = pcall(function()
            local f = Instance.new("Folder")
            f.Name = "_TzuanProbe"
            f.Parent = coreGui
            f:Destroy()
            return true
        end)
        if okTest and probe then
            return coreGui
        end
    end
    return LocalPlayer:WaitForChild("PlayerGui")
end

function TzuanUi.cleanupLegacyGuis(names)
    local containers = {}
    if type(gethui) == "function" then
        local ok, root = pcall(gethui)
        if ok and typeof(root) == "Instance" then
            table.insert(containers, root)
        end
    end
    pcall(function()
        table.insert(containers, game:GetService("CoreGui"))
    end)
    pcall(function()
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        if pg then
            table.insert(containers, pg)
        end
    end)
    for _, parent in ipairs(containers) do
        for _, name in ipairs(names) do
            pcall(function()
                local existing = parent:FindFirstChild(name)
                if existing then
                    existing:Destroy()
                end
            end)
        end
    end
end

function TzuanUi.new(className, props, parent)
    local inst = Instance.new(className)
    if props then
        for k, v in pairs(props) do
            inst[k] = v
        end
    end
    if parent then
        inst.Parent = parent
    end
    return inst
end

function TzuanUi.applyFont(inst, weightName)
    local weightMap = {
        ExtraBold = Enum.FontWeight.ExtraBold,
        Bold = Enum.FontWeight.Bold,
        SemiBold = Enum.FontWeight.SemiBold,
        Medium = Enum.FontWeight.Medium,
        Regular = Enum.FontWeight.Regular,
    }
    local fallbackMap = {
        ExtraBold = Enum.Font.GothamBlack,
        Bold = Enum.Font.GothamBold,
        SemiBold = Enum.Font.GothamSemibold,
        Medium = Enum.Font.GothamMedium,
        Regular = Enum.Font.Gotham,
    }
    local ok = pcall(function()
        if Font and Font.new then
            inst.FontFace = Font.new(TZUAN_ASSETS.FontAsset, weightMap[weightName] or Enum.FontWeight.SemiBold, Enum.FontStyle.Normal)
        else
            error("no FontFace")
        end
    end)
    if not ok then
        pcall(function()
            inst.Font = fallbackMap[weightName] or Enum.Font.GothamBold
        end)
    end
end

function TzuanUi.setIcon(img, iconName)
    local data = TZUAN_ASSETS.Icons[iconName]
    if not data then
        return
    end
    img.Image = data.Id
    img.ImageRectSize = data.Size
    img.ImageRectOffset = data.Offset
end

function TzuanUi.setFullImage(img, assetUri)
    img.ImageRectSize = Vector2.new(0, 0)
    img.ImageRectOffset = Vector2.new(0, 0)
    img.Image = assetUri
end

function TzuanUi.makeIcon(iconName, sizePx, color, parent, zIndex)
    local img = TzuanUi.new("ImageLabel", {
        Name = "Icon_" .. iconName,
        Size = UDim2.fromOffset(sizePx, sizePx),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        BackgroundTransparency = 1,
        ImageColor3 = color or Color3.fromRGB(255, 255, 255),
        ScaleType = Enum.ScaleType.Fit,
        ZIndex = zIndex or 12,
    }, parent)
    TzuanUi.setIcon(img, iconName)
    return img
end

function TzuanUi.spawnRipple(button, rippleColor)
    if not button or not button.Parent then
        return
    end
    local ripple = TzuanUi.new("Frame", {
        Name = "Ripple",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(8, 8),
        BackgroundColor3 = rippleColor or Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 0.62,
        BorderSizePixel = 0,
        ZIndex = button.ZIndex + 3,
    }, button)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(1, 0) }, ripple)
    local maxDim = math.max(button.AbsoluteSize.X, button.AbsoluteSize.Y) * 1.8
    if maxDim < 56 then
        maxDim = 150
    end
    local tw = TweenService:Create(
        ripple,
        TweenInfo.new(0.42, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
        { Size = UDim2.fromOffset(maxDim, maxDim), BackgroundTransparency = 1 }
    )
    tw.Completed:Connect(function()
        if ripple and ripple.Parent then
            ripple:Destroy()
        end
    end)
    tw:Play()
end

function TzuanUi.enableSmoothDrag(handle, target, onTapIfStatic)
    local dragging = false
    local moved = false
    local dragInput = nil
    local dragStart = nil
    local startPos = nil
    local conns = {}

    table.insert(conns, handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            moved = false
            dragInput = input
            dragStart = input.Position
            startPos = target.Position
        end
    end))

    table.insert(conns, UserInputService.InputChanged:Connect(function(input)
        if not dragging then
            return
        end
        if input.UserInputType == Enum.UserInputType.MouseMovement or input == dragInput then
            local delta = input.Position - dragStart
            if delta.Magnitude > 5 then
                moved = true
            end
            if moved then
                local nextPos = UDim2.new(
                    startPos.X.Scale,
                    startPos.X.Offset + delta.X,
                    startPos.Y.Scale,
                    startPos.Y.Offset + delta.Y
                )
                TweenService:Create(
                    target,
                    TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                    { Position = nextPos }
                ):Play()
            end
        end
    end))

    table.insert(conns, UserInputService.InputEnded:Connect(function(input)
        if dragging and (input == dragInput or input.UserInputType == Enum.UserInputType.MouseButton1) then
            dragging = false
            dragInput = nil
            if not moved and type(onTapIfStatic) == "function" then
                onTapIfStatic()
            end
        end
    end))

    return conns
end

-- ============================================================================
-- EXTERNAL MEDIA LOADER & HTTP HELPER
-- ============================================================================

local TzuanMedia = {}

function TzuanMedia.getRequestFn()
    if type(request) == "function" then
        return request
    end
    if type(http_request) == "function" then
        return http_request
    end
    if syn and type(syn.request) == "function" then
        return syn.request
    end
    if http and type(http.request) == "function" then
        return http.request
    end
    return nil
end

function TzuanMedia.getAssetFn()
    if type(getcustomasset) == "function" then
        return getcustomasset
    end
    if type(getsynasset) == "function" then
        return getsynasset
    end
    if syn and type(syn.getcustomasset) == "function" then
        return syn.getcustomasset
    end
    return nil
end

function TzuanMedia.httpFetch(url)
    local ok, body = pcall(function()
        return game:HttpGet(url)
    end)
    if ok and type(body) == "string" and #body > 0 then
        return body
    end
    local reqFn = TzuanMedia.getRequestFn()
    if reqFn then
        local okReq, res = pcall(reqFn, {
            Url = url,
            Method = "GET",
            Headers = { ["User-Agent"] = "Mozilla/5.0 (TzuanHub)" },
        })
        if okReq and type(res) == "table" and type(res.Body) == "string" and #res.Body > 0 then
            return res.Body
        end
    end
    return nil
end

function TzuanMedia.isValidPayload(bytes, kind)
    if type(bytes) ~= "string" then
        return false
    end
    if kind == "webm" then
        return #bytes > 4096 and string.sub(bytes, 1, 4) == "\26\69\223\163"
    end
    if kind == "image" then
        if #bytes < 256 then
            return false
        end
        local sig4 = string.sub(bytes, 1, 4)
        local sig3 = string.sub(bytes, 1, 3)
        return sig4 == "\137PNG" or sig3 == "\255\216\255" or sig4 == "RIFF" or sig4 == "GIF8"
    end
    return #bytes > 64
end

function TzuanMedia.ensureFolder(path)
    if type(makefolder) ~= "function" then
        return
    end
    local acc = ""
    for part in string.gmatch(path, "[^/]+") do
        acc = (acc == "") and part or (acc .. "/" .. part)
        local exists = false
        if type(isfolder) == "function" then
            local ok, res = pcall(isfolder, acc)
            exists = ok and res == true
        end
        if not exists then
            pcall(makefolder, acc)
        end
    end
end

function TzuanMedia.hashUrl(str)
    local h = 5381
    for i = 1, #str do
        h = (h * 33 + string.byte(str, i)) % 2147483647
    end
    return string.format("%x", h)
end

function TzuanMedia.loadCustomAsset(url, ext, kind)
    if type(url) ~= "string" or #url == 0 then
        return nil
    end
    if string.sub(url, 1, 13) == "rbxassetid://" then
        return url
    end
    local getAsset = TzuanMedia.getAssetFn()
    if not getAsset or type(writefile) ~= "function" then
        return nil
    end

    TzuanMedia.ensureFolder(TZUAN_CONFIG.MediaFolder)
    local filePath = TZUAN_CONFIG.MediaFolder .. "/tz_" .. TzuanMedia.hashUrl(url) .. "." .. ext

    local hasValidCache = false
    if type(isfile) == "function" and type(readfile) == "function" then
        local okExist, exists = pcall(isfile, filePath)
        if okExist and exists then
            local okRead, cached = pcall(readfile, filePath)
            if okRead and TzuanMedia.isValidPayload(cached, kind) then
                hasValidCache = true
            end
        end
    end

    if not hasValidCache then
        local payload = TzuanMedia.httpFetch(url)
        if not TzuanMedia.isValidPayload(payload, kind) then
            return nil
        end
        local okWrite = pcall(writefile, filePath, payload)
        if not okWrite then
            return nil
        end
    end

    local okAsset, assetUri = pcall(getAsset, filePath)
    if okAsset and type(assetUri) == "string" and #assetUri > 0 then
        return assetUri
    end
    return nil
end

function TzuanMedia.fetchDiscordCounts()
    local raw = TzuanMedia.httpFetch(TZUAN_CONFIG.DiscordApiUrl)
    if not raw then
        return nil
    end
    local ok, data = pcall(function()
        return HttpService:JSONDecode(raw)
    end)
    if not ok or type(data) ~= "table" then
        return nil
    end
    local total = tonumber(data.approximate_member_count)
    local online = tonumber(data.approximate_presence_count)
    if not total and not online then
        return nil
    end
    total = math.max(0, math.floor(total or 0))
    online = math.max(0, math.floor(online or 0))
    local offline = math.max(0, total - online)
    return {
        total = total,
        online = online,
        offline = offline,
    }
end

-- ============================================================================
-- PERSISTENT SESSION MATCH TRACKER & CLEAN DISCORD WEBHOOK ENGINE (NO ICONS)
-- ============================================================================

local TZUAN_GAMEMODES = {
    { Id = "Normal", Label = "Normal", Width = 105 },
    { Id = "BiteSized", Label = "BiteSized", Width = 105 },
    { Id = "Endless", Label = "Endless", Width = 105 },
    { Id = "DeepFreeze", Label = "DeepFreeze", Width = 105 },
}

local FARM_STOPS_NORMAL = 27
local FARM_STOPS_MIN = 20
local FARM_STOPS_MAX = 80

local TzuanWebhook = {}

function TzuanWebhook.resolveGameMode(mode)
    if type(mode) == "string" then
        for _, item in ipairs(TZUAN_GAMEMODES) do
            if item.Id == mode then
                return item.Id
            end
        end
    end
    return "Normal"
end

function TzuanWebhook.resolveFarmStops(mode, stopsVal)
    if TzuanWebhook.resolveGameMode(mode) == "Normal" then
        return FARM_STOPS_NORMAL
    end
    local n = math.floor(tonumber(stopsVal) or FARM_STOPS_NORMAL)
    return math.clamp(n, FARM_STOPS_MIN, FARM_STOPS_MAX)
end

function TzuanWebhook.resolveThemeIdx(idx)
    local n = math.floor(tonumber(idx) or 1)
    return math.clamp(n, 1, #TZUAN_THEMES)
end

function TzuanWebhook.defaultConfig()
    local gCfg = (getgenv and type(getgenv().TzuanWebhookConfig) == "table") and getgenv().TzuanWebhookConfig or {}
    local gTheme = (getgenv and getgenv().TzuanThemeIdx) or gCfg.ThemeIdx
    local mode = TzuanWebhook.resolveGameMode(gCfg.GameMode)
    local rawStops = math.clamp(math.floor(tonumber(gCfg.FarmStops) or FARM_STOPS_NORMAL), FARM_STOPS_MIN, FARM_STOPS_MAX)
    return {
        Url = tostring(gCfg.Url or ""),
        SendBonds = (gCfg.SendBonds == nil) and true or (gCfg.SendBonds == true),
        SendSessionMatch = (gCfg.SendSessionMatch == nil) and true or (gCfg.SendSessionMatch == true),
        GameMode = mode,
        FarmStops = rawStops,
        ThemeIdx = TzuanWebhook.resolveThemeIdx(gTheme),
    }
end

function TzuanWebhook.loadConfig()
    local cfg = TzuanWebhook.defaultConfig()
    if type(isfile) == "function" and type(readfile) == "function" then
        local okExist, exists = pcall(isfile, TZUAN_CONFIG.WebhookConfigFile)
        if okExist and exists then
            local okRead, raw = pcall(readfile, TZUAN_CONFIG.WebhookConfigFile)
            if okRead and type(raw) == "string" and #raw > 2 then
                local okDec, dec = pcall(function()
                    return HttpService:JSONDecode(raw)
                end)
                if okDec and type(dec) == "table" then
                    if type(dec.Url) == "string" then cfg.Url = dec.Url end
                    if type(dec.SendBonds) == "boolean" then cfg.SendBonds = dec.SendBonds end
                    if type(dec.SendSessionMatch) == "boolean" then cfg.SendSessionMatch = dec.SendSessionMatch end
                    if type(dec.GameMode) == "string" then cfg.GameMode = TzuanWebhook.resolveGameMode(dec.GameMode) end
                    if dec.FarmStops ~= nil then
                        cfg.FarmStops = math.clamp(math.floor(tonumber(dec.FarmStops) or FARM_STOPS_NORMAL), FARM_STOPS_MIN, FARM_STOPS_MAX)
                    end
                    if dec.ThemeIdx ~= nil then cfg.ThemeIdx = TzuanWebhook.resolveThemeIdx(dec.ThemeIdx) end
                end
            end
        end
    end
    if getgenv then
        getgenv().TzuanWebhookConfig = cfg
        getgenv().TzuanThemeIdx = cfg.ThemeIdx
    end
    return cfg
end

function TzuanWebhook.saveConfig(cfg)
    cfg.GameMode = TzuanWebhook.resolveGameMode(cfg.GameMode)
    cfg.FarmStops = math.clamp(math.floor(tonumber(cfg.FarmStops) or FARM_STOPS_NORMAL), FARM_STOPS_MIN, FARM_STOPS_MAX)
    cfg.ThemeIdx = TzuanWebhook.resolveThemeIdx(cfg.ThemeIdx)
    if getgenv then
        getgenv().TzuanWebhookConfig = cfg
        getgenv().TzuanThemeIdx = cfg.ThemeIdx
    end
    if type(writefile) == "function" then
        TzuanMedia.ensureFolder(TZUAN_CONFIG.ConfigFolder)
        pcall(function()
            writefile(TZUAN_CONFIG.WebhookConfigFile, HttpService:JSONEncode(cfg))
        end)
    end
end

function TzuanWebhook.loadSession(incrementMatch)
    local now = os.time()
    local stats = {
        matches = 0,
        lastActive = now,
    }
    if type(isfile) == "function" and type(readfile) == "function" then
        local okExist, exists = pcall(isfile, TZUAN_CONFIG.SessionStatsFile)
        if okExist and exists then
            local okRead, raw = pcall(readfile, TZUAN_CONFIG.SessionStatsFile)
            if okRead and type(raw) == "string" and #raw > 2 then
                local okDec, dec = pcall(function()
                    return HttpService:JSONDecode(raw)
                end)
                if okDec and type(dec) == "table" then
                    local last = tonumber(dec.lastActive) or 0
                    -- Auto-reset session if idle longer than 45 minutes
                    if now - last <= 2700 then
                        stats.matches = math.max(0, math.floor(tonumber(dec.matches) or 0))
                    end
                end
            end
        end
    elseif getgenv and type(getgenv().TzuanSessionStats) == "table" then
        local gs = getgenv().TzuanSessionStats
        stats.matches = math.max(0, math.floor(tonumber(gs.matches) or 0))
    end

    if incrementMatch then
        stats.matches = stats.matches + 1
    end
    stats.lastActive = now
    TzuanWebhook.saveSession(stats)
    return stats
end

function TzuanWebhook.saveSession(stats)
    stats.lastActive = os.time()
    if getgenv then
        getgenv().TzuanSessionStats = stats
    end
    if type(writefile) == "function" then
        TzuanMedia.ensureFolder(TZUAN_CONFIG.ConfigFolder)
        pcall(function()
            writefile(TZUAN_CONFIG.SessionStatsFile, HttpService:JSONEncode(stats))
        end)
    end
end

function TzuanWebhook.isValidUrl(url)
    if type(url) ~= "string" then
        return false
    end
    local trimmed = url:match("^%s*(.-)%s*$") or ""
    return trimmed:match("^https://[%w%-%.]*discorda?p?p?%.com/api/webhooks/%d+/[%w%-%_]+") ~= nil
end

function TzuanWebhook.buildPayload(cfg, snap, reason, isTest)
    local playerName = LocalPlayer and LocalPlayer.Name or "Unknown"
    local displayName = (LocalPlayer and LocalPlayer.DisplayName) or playerName
    local statusLine = tostring(reason or (isTest and "Webhook test signal verified" or "Match completed"))
    local modeName = TzuanWebhook.resolveGameMode(cfg and cfg.GameMode)
    local effectiveStops = TzuanWebhook.resolveFarmStops(modeName, cfg and cfg.FarmStops)

    local colorDec = 1758719 -- #1AD5FF Tzuan Cyan
    if isTest then
        colorDec = 2942592 -- #2CE680 Emerald
    elseif string.find(string.lower(statusLine), "completed") then
        colorDec = 2942592 -- #2CE680 Emerald
    elseif string.find(string.lower(statusLine), "died") or string.find(string.lower(statusLine), "lost") or string.find(string.lower(statusLine), "failed") then
        colorDec = 16096779 -- #F59E0B Amber
    end

    local matchBonds = math.max(0, math.floor(tonumber(snap.matchBonds) or 0))
    local collected = math.max(0, math.floor(tonumber(snap.collectedCount) or 0))
    local maxSeen = math.max(collected, math.floor(tonumber(snap.maxBondsSeen) or 0))
    local silver = math.max(0, math.floor(tonumber(snap.silver) or 0))
    local matches = math.max(1, math.floor(tonumber(snap.matchCount) or 1))
    local elapsed = math.max(0, tonumber(snap.elapsedSec) or 0)

    local fields = {}

    if cfg.SendBonds then
        table.insert(fields, {
            name = "BONDS",
            value = string.format(
                "**+%s** This Match\nCollected: `+%d / %d`\nSilver: `%s`",
                formatNumber(matchBonds),
                collected,
                maxSeen,
                formatNumber(silver)
            ),
            inline = true,
        })
    end

    if cfg.SendSessionMatch then
        table.insert(fields, {
            name = "SESSION & MATCH",
            value = string.format(
                "**Match #%d**\nDuration: `%s`",
                matches,
                formatTime(elapsed)
            ),
            inline = true,
        })
    end

    -- Community links are always included by default whenever a webhook URL is set
    table.insert(fields, {
        name = "COMMUNITY",
        value = string.format(
            "Discord: [%s](%s)\nYouTube: [youtube.com/@tzuanww](%s)",
            TZUAN_CONFIG.CommunityName,
            TZUAN_CONFIG.DiscordUrl,
            TZUAN_CONFIG.YouTubeUrl
        ),
        inline = false,
    })

    local desc = string.format(
        "```yaml\nStatus : %s\nPlayer : %s (@%s)\nMode   : %s (%d stops)\n```",
        statusLine,
        displayName,
        playerName,
        modeName,
        effectiveStops
    )

    local utcIso = nil
    pcall(function()
        utcIso = os.date("!%Y-%m-%dT%H:%M:%SZ")
    end)

    local embed = {
        author = {
            name = "TZUAN  |  DEAD RAILS AUTO BOND",
            url = TZUAN_CONFIG.DiscordUrl,
            icon_url = TZUAN_CONFIG.IconUrl,
        },
        title = isTest and "Webhook Connection Verified" or "Match Farm Report",
        description = desc,
        color = colorDec,
        fields = fields,
        footer = {
            text = "Tzuan Hub  |  Dead Rails",
        },
    }
    if utcIso then
        embed.timestamp = utcIso
    end

    return {
        username = "Tzuan Hub",
        avatar_url = TZUAN_CONFIG.IconUrl,
        embeds = { embed },
    }
end

function TzuanWebhook.send(cfg, snap, reason, isTest)
    local url = (type(cfg.Url) == "string") and (cfg.Url:match("^%s*(.-)%s*$") or "") or ""
    if not TzuanWebhook.isValidUrl(url) then
        return false, "Invalid Discord webhook URL"
    end

    local reqFn = TzuanMedia.getRequestFn()
    if not reqFn then
        return false, "Executor does not support HTTP POST (request)"
    end

    local okEnc, bodyJson = pcall(function()
        return HttpService:JSONEncode(TzuanWebhook.buildPayload(cfg, snap, reason, isTest))
    end)
    if not okEnc or type(bodyJson) ~= "string" then
        return false, "Failed to encode webhook JSON"
    end

    local okReq, res = pcall(reqFn, {
        Url = url,
        Method = "POST",
        Headers = {
            ["Content-Type"] = "application/json",
            ["User-Agent"] = "TzuanHub/2.5",
        },
        Body = bodyJson,
    })
    if not okReq then
        return false, tostring(res)
    end

    local code = (type(res) == "table") and (tonumber(res.StatusCode) or tonumber(res.Status)) or nil
    if code and code >= 200 and code < 300 then
        return true, "HTTP " .. tostring(code)
    elseif code then
        return false, "HTTP " .. tostring(code)
    end
    return true, "Sent"
end

-- ============================================================================
-- MINIMALIST GLASS TOAST NOTIFICATIONS (ZERO SPARKLES / ZERO VIBE CLUTTER)
-- ============================================================================

local function showTzuanToast(title, message, kind, duration)
    local ok = pcall(function()
        local parent = TzuanUi.getGuiParent()
        local toastGui = parent:FindFirstChild("TzuanToastOverlay")
        if not toastGui then
            toastGui = TzuanUi.new("ScreenGui", {
                Name = "TzuanToastOverlay",
                ResetOnSpawn = false,
                IgnoreGuiInset = true,
                ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
                DisplayOrder = 1005,
            }, parent)
            local stack = TzuanUi.new("Frame", {
                Name = "ToastStack",
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.new(1, -18, 0, 18),
                Size = UDim2.fromOffset(304, 420),
                BackgroundTransparency = 1,
            }, toastGui)
            TzuanUi.new("UIListLayout", {
                FillDirection = Enum.FillDirection.Vertical,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                VerticalAlignment = Enum.VerticalAlignment.Top,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 8),
            }, stack)
        end

        local stack = toastGui:FindFirstChild("ToastStack")
        if not stack then
            return
        end

        local accent = Color3.fromRGB(26, 213, 255)
        local iconName = "info"
        if kind == "success" then
            accent = Color3.fromRGB(36, 232, 162)
            iconName = "check"
        elseif kind == "warn" then
            accent = Color3.fromRGB(255, 184, 56)
            iconName = "alert-triangle"
        end

        local holder = TzuanUi.new("Frame", {
            Size = UDim2.fromOffset(296, 62),
            BackgroundTransparency = 1,
        }, stack)

        local card = TzuanUi.new("Frame", {
            Size = UDim2.fromScale(1, 1),
            Position = UDim2.fromOffset(330, 0),
            BackgroundColor3 = Color3.fromRGB(10, 14, 24),
            BackgroundTransparency = 0.08,
            BorderSizePixel = 0,
            ClipsDescendants = true,
        }, holder)
        TzuanUi.new("UICorner", { CornerRadius = UDim.new(0, 12) }, card)
        local stroke = TzuanUi.new("UIStroke", {
            Thickness = 1.1,
            Color = accent,
            Transparency = 0.42,
        }, card)

        TzuanUi.new("ImageLabel", {
            Image = TZUAN_ASSETS.AcrylicNoise,
            ImageTransparency = 0.94,
            ScaleType = Enum.ScaleType.Tile,
            TileSize = UDim2.fromOffset(128, 128),
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
        }, card)

        local sideBar = TzuanUi.new("Frame", {
            Size = UDim2.new(0, 3, 1, -18),
            Position = UDim2.fromOffset(8, 9),
            BackgroundColor3 = accent,
            BorderSizePixel = 0,
        }, card)
        TzuanUi.new("UICorner", { CornerRadius = UDim.new(1, 0) }, sideBar)

        local iconBadge = TzuanUi.new("Frame", {
            Size = UDim2.fromOffset(30, 30),
            Position = UDim2.new(0, 18, 0.5, -15),
            BackgroundColor3 = accent,
            BackgroundTransparency = 0.85,
            BorderSizePixel = 0,
        }, card)
        TzuanUi.new("UICorner", { CornerRadius = UDim.new(0, 9) }, iconBadge)
        TzuanUi.makeIcon(iconName, 15, accent, iconBadge, 4)

        local titleLbl = TzuanUi.new("TextLabel", {
            Size = UDim2.new(1, -66, 0, 18),
            Position = UDim2.fromOffset(56, 11),
            BackgroundTransparency = 1,
            Text = tostring(title or TZUAN_CONFIG.HubName),
            TextSize = 13,
            TextColor3 = Color3.fromRGB(246, 250, 255),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, card)
        TzuanUi.applyFont(titleLbl, "Bold")

        local msgLbl = TzuanUi.new("TextLabel", {
            Size = UDim2.new(1, -66, 0, 16),
            Position = UDim2.fromOffset(56, 31),
            BackgroundTransparency = 1,
            Text = tostring(message or ""),
            TextSize = 11,
            TextColor3 = Color3.fromRGB(164, 182, 212),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, card)
        TzuanUi.applyFont(msgLbl, "Medium")

        local lifeTrack = TzuanUi.new("Frame", {
            Size = UDim2.new(1, 0, 0, 2),
            Position = UDim2.new(0, 0, 1, -2),
            BackgroundColor3 = Color3.fromRGB(255, 255, 255),
            BackgroundTransparency = 0.92,
            BorderSizePixel = 0,
        }, card)
        local lifeFill = TzuanUi.new("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = accent,
            BorderSizePixel = 0,
        }, lifeTrack)

        local dur = duration or 3.2
        TweenService:Create(
            card,
            TweenInfo.new(0.38, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
            { Position = UDim2.fromOffset(0, 0) }
        ):Play()
        TweenService:Create(
            lifeFill,
            TweenInfo.new(dur, Enum.EasingStyle.Linear),
            { Size = UDim2.fromScale(0, 1) }
        ):Play()

        task.delay(dur, function()
            if not card or not card.Parent then
                return
            end
            TweenService:Create(stroke, TweenInfo.new(0.25), { Transparency = 1 }):Play()
            local outTw = TweenService:Create(
                card,
                TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.In),
                { Position = UDim2.fromOffset(330, 0), BackgroundTransparency = 1 }
            )
            outTw.Completed:Connect(function()
                if holder and holder.Parent then
                    holder:Destroy()
                end
            end)
            outTw:Play()
        end)
    end)

    if not ok then
        pcall(function()
            game.StarterGui:SetCore("SendNotification", {
                Title = tostring(title or TZUAN_CONFIG.HubName),
                Text = tostring(message or ""),
                Duration = duration or 4,
            })
        end)
    end
end

-- ============================================================================
-- BACKGROUND VISUAL STACK (ALWAYS-ON AURORA + EXTERNAL VIDEO / KEN-BURNS ART)
-- ============================================================================

local function createBackgroundLayers(canvas, theme)
    local layers = {
        orbs = {},
        ambientParticles = {},
        burstParticles = {},
    }

    -- 1. External Animated VideoFrame (VP8 WebM cosmic loop, centered 16:9)
    layers.videoFrame = TzuanUi.new("VideoFrame", {
        Name = "ExternalVideoBG",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromScale(1.18, 1.18),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Looped = true,
        Volume = 0,
        Visible = false,
        ZIndex = 1,
    }, canvas)
    TzuanUi.new("UIAspectRatioConstraint", {
        AspectRatio = 16 / 9,
        AspectType = Enum.AspectType.ScaleWithParentSize,
        DominantAxis = Enum.DominantAxis.Height,
    }, layers.videoFrame)
    layers.videoFrame.Ended:Connect(function()
        pcall(function()
            layers.videoFrame.TimePosition = 0
            layers.videoFrame.Playing = true
        end)
    end)

    -- 2. External Animated Ken-Burns Splash Artwork (Tzuan Community Splash)
    layers.splashImage = TzuanUi.new("ImageLabel", {
        Name = "ExternalSplashBG",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromScale(1.14, 1.14),
        BackgroundTransparency = 1,
        ImageTransparency = 1,
        ScaleType = Enum.ScaleType.Crop,
        ImageColor3 = Color3.fromRGB(220, 232, 255),
        ZIndex = 2,
    }, canvas)

    -- 3. Optional External Spritesheet Flipbook Layer
    layers.spriteImage = TzuanUi.new("ImageLabel", {
        Name = "ExternalSpriteBG",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ImageTransparency = 1,
        ScaleType = Enum.ScaleType.Crop,
        Visible = false,
        ZIndex = 2,
    }, canvas)

    -- Subtle Theme Color Wash harmonizing video/artwork with selected theme
    layers.videoTint = TzuanUi.new("Frame", {
        Name = "MediaThemeWash",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = theme.AccentA,
        BackgroundTransparency = 0.9,
        BorderSizePixel = 0,
        ZIndex = 2,
    }, canvas)
    layers.videoTintGrad = TzuanUi.new("UIGradient", {
        Rotation = 135,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.0, theme.AccentA),
            ColorSequenceKeypoint.new(1.0, theme.AccentB),
        }),
    }, layers.videoTint)

    -- 4. Always-On Volumetric 60 FPS Aurora Nebula Clouds
    layers.auroraHolder = TzuanUi.new("Frame", {
        Name = "ProceduralAurora",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = true,
        ZIndex = 3,
    }, canvas)

    local orbSpecs = {
        { size = 350, color = theme.AccentA, alpha = 0.62, speedX = 0.44, speedY = 0.34, phase = 0.0, cx = 0.22, cy = 0.24, rx = 0.22, ry = 0.20 },
        { size = 370, color = theme.AccentB, alpha = 0.60, speedX = 0.36, speedY = 0.49, phase = 2.0, cx = 0.78, cy = 0.68, rx = 0.20, ry = 0.22 },
        { size = 280, color = theme.AccentC, alpha = 0.70, speedX = 0.54, speedY = 0.38, phase = 3.8, cx = 0.54, cy = 0.14, rx = 0.25, ry = 0.16 },
        { size = 230, color = theme.Gold,    alpha = 0.82, speedX = 0.30, speedY = 0.42, phase = 5.2, cx = 0.50, cy = 0.88, rx = 0.24, ry = 0.12 },
    }
    for i, spec in ipairs(orbSpecs) do
        local orb = TzuanUi.new("ImageLabel", {
            Name = "AuroraOrb_" .. i,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(spec.cx, spec.cy),
            Size = UDim2.fromOffset(spec.size, spec.size),
            BackgroundTransparency = 1,
            Image = TZUAN_ASSETS.Shadow9Slice,
            ScaleType = Enum.ScaleType.Slice,
            SliceCenter = TZUAN_ASSETS.ShadowSliceCenter,
            ImageColor3 = spec.color,
            ImageTransparency = spec.alpha,
            ZIndex = 3,
        }, layers.auroraHolder)
        table.insert(layers.orbs, { img = orb, spec = spec })
    end

    -- 5. Dark Contrast Vignette Scrim (keeps obsidian depth & razor text contrast)
    layers.scrim = TzuanUi.new("Frame", {
        Name = "ReadabilityScrim",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = theme.Surface,
        BackgroundTransparency = 0.16,
        BorderSizePixel = 0,
        ZIndex = 4,
    }, canvas)
    TzuanUi.new("UIGradient", {
        Rotation = 90,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0.0, 0.38),
            NumberSequenceKeypoint.new(0.46, 0.20),
            NumberSequenceKeypoint.new(1.0, 0.04),
        }),
    }, layers.scrim)

    -- 6. Fine Frosted Acrylic Texture Layers
    TzuanUi.new("ImageLabel", {
        Name = "AcrylicGrainA",
        Image = TZUAN_ASSETS.AcrylicTex,
        ImageTransparency = 0.96,
        ScaleType = Enum.ScaleType.Tile,
        TileSize = UDim2.fromOffset(128, 128),
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex = 5,
    }, canvas)
    TzuanUi.new("ImageLabel", {
        Name = "AcrylicGrainB",
        Image = TZUAN_ASSETS.AcrylicNoise,
        ImageTransparency = 0.93,
        ScaleType = Enum.ScaleType.Tile,
        TileSize = UDim2.fromOffset(128, 128),
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex = 5,
    }, canvas)

    -- 7. Subtle Rising Dust Motes (14 calm ambient particles)
    layers.particleHolder = TzuanUi.new("Frame", {
        Name = "ParticleField",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex = 6,
    }, canvas)

    for i = 1, 14 do
        local sz = (i % 4 == 0) and 3 or 2
        local p = TzuanUi.new("Frame", {
            Name = "Mote_" .. i,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.fromOffset(sz, sz),
            Position = UDim2.fromScale(((i * 61) % 94 + 3) / 100, ((i * 41) % 100) / 100),
            BackgroundColor3 = (i % 3 == 0) and theme.AccentA or ((i % 3 == 1) and theme.AccentB or Color3.fromRGB(240, 246, 255)),
            BackgroundTransparency = 0.5,
            BorderSizePixel = 0,
            ZIndex = 6,
        }, layers.particleHolder)
        TzuanUi.new("UICorner", { CornerRadius = UDim.new(1, 0) }, p)
        table.insert(layers.ambientParticles, {
            frame = p,
            baseX = ((i * 61) % 94 + 3) / 100,
            y = ((i * 41) % 100) / 100,
            speed = 0.036 + (i % 5) * 0.012,
            sway = 0.012 + (i % 4) * 0.005,
            freq = 1.0 + (i % 4) * 0.4,
            phase = i * 1.1,
            tintSlot = i % 3,
        })
    end

    -- 8. Bond-Pickup Gold Burst Pool (10 pooled sparks)
    for i = 1, 10 do
        local b = TzuanUi.new("Frame", {
            Name = "BondSpark_" .. i,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.fromOffset(4, 4),
            Position = UDim2.fromScale(0.5, 0.6),
            BackgroundColor3 = theme.Gold,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Rotation = 45,
            Visible = false,
            ZIndex = 18,
        }, canvas)
        TzuanUi.new("UICorner", { CornerRadius = UDim.new(1, 0) }, b)
        table.insert(layers.burstParticles, {
            frame = b,
            active = false,
            x = 0.5,
            y = 0.6,
            vx = 0,
            vy = 0,
            life = 0,
            maxLife = 0.6,
        })
    end

    -- 9. Subtle Specular Sheen Sweep & Top Studio Rim Reflection
    layers.sheen = TzuanUi.new("Frame", {
        Name = "GlassSheen",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(-0.35, 0.5),
        Size = UDim2.new(0, 110, 1.8, 0),
        Rotation = 20,
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 0.92,
        BorderSizePixel = 0,
        ZIndex = 7,
    }, canvas)
    TzuanUi.new("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0.0, 1.0),
            NumberSequenceKeypoint.new(0.45, 0.5),
            NumberSequenceKeypoint.new(0.5, 0.0),
            NumberSequenceKeypoint.new(0.55, 0.5),
            NumberSequenceKeypoint.new(1.0, 1.0),
        }),
    }, layers.sheen)

    layers.topRim = TzuanUi.new("Frame", {
        Name = "TopStudioRim",
        Size = UDim2.new(1, -28, 0, 1),
        Position = UDim2.fromOffset(14, 1),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
        ZIndex = 8,
    }, canvas)
    layers.topRimGrad = TzuanUi.new("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.0, theme.AccentA),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
            ColorSequenceKeypoint.new(1.0, theme.AccentB),
        }),
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0.0, 1.0),
            NumberSequenceKeypoint.new(0.25, 0.35),
            NumberSequenceKeypoint.new(0.5, 0.0),
            NumberSequenceKeypoint.new(0.75, 0.35),
            NumberSequenceKeypoint.new(1.0, 1.0),
        }),
    }, layers.topRim)

    return layers
end

-- ============================================================================
-- HEADER: AVATAR + CLEAN WORDMARK + LIVE DISCORD MEMBER ONLINE/OFFLINE COUNTS
-- ============================================================================

local function createHeaderSection(content, theme)
    local ui = {}

    local header = TzuanUi.new("Frame", {
        Name = "Header",
        Size = UDim2.new(1, 0, 0, 48),
        Position = UDim2.fromOffset(0, 0),
        BackgroundTransparency = 1,
        Active = true,
        ZIndex = 10,
    }, content)
    ui.dragHandle = header

    -- Tzuan Server Avatar Badge
    local avatarWrap = TzuanUi.new("Frame", {
        Name = "AvatarBadge",
        Size = UDim2.fromOffset(44, 44),
        Position = UDim2.fromOffset(0, 2),
        BackgroundColor3 = theme.Card,
        BorderSizePixel = 0,
        ZIndex = 11,
    }, header)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(0, 12) }, avatarWrap)

    local avatarStroke = TzuanUi.new("UIStroke", {
        Thickness = 1.4,
        Color = Color3.fromRGB(255, 255, 255),
        Transparency = 0.25,
    }, avatarWrap)
    ui.avatarGrad = TzuanUi.new("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.0, theme.AccentA),
            ColorSequenceKeypoint.new(0.5, theme.AccentB),
            ColorSequenceKeypoint.new(1.0, theme.AccentA),
        }),
    }, avatarStroke)

    ui.avatarFallback = TzuanUi.new("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "TZ",
        TextSize = 16,
        TextColor3 = Color3.fromRGB(246, 250, 255),
        ZIndex = 12,
    }, avatarWrap)
    TzuanUi.applyFont(ui.avatarFallback, "ExtraBold")

    ui.avatarImage = TzuanUi.new("ImageLabel", {
        Name = "DiscordIcon",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ImageTransparency = 1,
        ScaleType = Enum.ScaleType.Crop,
        ZIndex = 13,
    }, avatarWrap)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(0, 12) }, ui.avatarImage)

    -- Clean Live Online Status Dot on Avatar
    ui.radarRing = TzuanUi.new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(1, -2, 1, -2),
        Size = UDim2.fromOffset(9, 9),
        BackgroundColor3 = Color3.fromRGB(35, 209, 139),
        BackgroundTransparency = 0.45,
        BorderSizePixel = 0,
        ZIndex = 14,
    }, avatarWrap)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(1, 0) }, ui.radarRing)

    local dot = TzuanUi.new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(1, -2, 1, -2),
        Size = UDim2.fromOffset(8, 8),
        BackgroundColor3 = Color3.fromRGB(35, 209, 139),
        BorderSizePixel = 0,
        ZIndex = 15,
    }, avatarWrap)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
    TzuanUi.new("UIStroke", { Thickness = 1.6, Color = theme.Surface }, dot)

    -- Row 1: Crisp Wordmark + Subtle Dead Rails Tag
    local titleRow = TzuanUi.new("Frame", {
        Size = UDim2.new(1, -130, 0, 23),
        Position = UDim2.fromOffset(56, 2),
        BackgroundTransparency = 1,
        ZIndex = 11,
    }, header)
    TzuanUi.new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 8),
    }, titleRow)

    local brandLbl = TzuanUi.new("TextLabel", {
        LayoutOrder = 1,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 23),
        BackgroundTransparency = 1,
        Text = TZUAN_CONFIG.Brand,
        TextSize = 20,
        TextColor3 = Color3.fromRGB(248, 251, 255),
        ZIndex = 12,
    }, titleRow)
    TzuanUi.applyFont(brandLbl, "ExtraBold")
    ui.brandGrad = TzuanUi.new("UIGradient", {
        Rotation = 90,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.0, Color3.fromRGB(255, 255, 255)),
            ColorSequenceKeypoint.new(1.0, Color3.fromRGB(205, 222, 245)),
        }),
    }, brandLbl)

    local gameBadge = TzuanUi.new("Frame", {
        LayoutOrder = 2,
        Size = UDim2.fromOffset(74, 17),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 0.92,
        BorderSizePixel = 0,
        ZIndex = 12,
    }, titleRow)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(0, 5) }, gameBadge)
    ui.gameBadgeStroke = TzuanUi.new("UIStroke", {
        Thickness = 1,
        Color = theme.AccentA,
        Transparency = 0.62,
    }, gameBadge)
    local gameBadgeLbl = TzuanUi.new("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "DEAD RAILS",
        TextSize = 9,
        TextColor3 = Color3.fromRGB(216, 232, 252),
        ZIndex = 13,
    }, gameBadge)
    TzuanUi.applyFont(gameBadgeLbl, "Bold")

    -- Row 2: Tzuan | Community  +  [Member Icon]  [Green Dot Online]  [Grey Dot Offline]
    local commRow = TzuanUi.new("Frame", {
        Name = "CommunityPresenceRow",
        Size = UDim2.new(1, -130, 0, 18),
        Position = UDim2.fromOffset(56, 27),
        BackgroundTransparency = 1,
        ZIndex = 11,
    }, header)
    TzuanUi.new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 6),
    }, commRow)

    local commName = TzuanUi.new("TextLabel", {
        LayoutOrder = 1,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 16),
        BackgroundTransparency = 1,
        Text = TZUAN_CONFIG.CommunityName,
        TextSize = 11,
        TextColor3 = Color3.fromRGB(196, 210, 234),
        ZIndex = 12,
    }, commRow)
    TzuanUi.applyFont(commName, "SemiBold")

    -- Hairline Vertical Divider
    TzuanUi.new("Frame", {
        LayoutOrder = 2,
        Size = UDim2.fromOffset(1, 10),
        BackgroundColor3 = Color3.fromRGB(120, 138, 168),
        BackgroundTransparency = 0.55,
        BorderSizePixel = 0,
        ZIndex = 12,
    }, commRow)

    -- Member Icon Container
    local memberIconWrap = TzuanUi.new("Frame", {
        LayoutOrder = 3,
        Size = UDim2.fromOffset(13, 13),
        BackgroundTransparency = 1,
        ZIndex = 12,
    }, commRow)
    TzuanUi.makeIcon("users", 12, Color3.fromRGB(148, 168, 200), memberIconWrap, 12)

    -- Green Online Dot + Live Count
    local onlineGroup = TzuanUi.new("Frame", {
        LayoutOrder = 4,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 16),
        BackgroundTransparency = 1,
        ZIndex = 12,
    }, commRow)
    TzuanUi.new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 4),
    }, onlineGroup)
    local greenDot = TzuanUi.new("Frame", {
        LayoutOrder = 1,
        Size = UDim2.fromOffset(6, 6),
        BackgroundColor3 = Color3.fromRGB(35, 209, 139),
        BorderSizePixel = 0,
        ZIndex = 13,
    }, onlineGroup)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(1, 0) }, greenDot)
    ui.onlineCountLbl = TzuanUi.new("TextLabel", {
        LayoutOrder = 2,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 16),
        BackgroundTransparency = 1,
        Text = "--",
        TextSize = 11,
        TextColor3 = Color3.fromRGB(202, 245, 224),
        ZIndex = 13,
    }, onlineGroup)
    TzuanUi.applyFont(ui.onlineCountLbl, "SemiBold")

    -- Grey Offline Dot + Live Count
    local offlineGroup = TzuanUi.new("Frame", {
        LayoutOrder = 5,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 16),
        BackgroundTransparency = 1,
        ZIndex = 12,
    }, commRow)
    TzuanUi.new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 4),
    }, offlineGroup)
    local greyDot = TzuanUi.new("Frame", {
        LayoutOrder = 1,
        Size = UDim2.fromOffset(6, 6),
        BackgroundColor3 = Color3.fromRGB(116, 128, 150),
        BorderSizePixel = 0,
        ZIndex = 13,
    }, offlineGroup)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(1, 0) }, greyDot)
    ui.offlineCountLbl = TzuanUi.new("TextLabel", {
        LayoutOrder = 2,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 16),
        BackgroundTransparency = 1,
        Text = "--",
        TextSize = 11,
        TextColor3 = Color3.fromRGB(142, 156, 180),
        ZIndex = 13,
    }, offlineGroup)
    TzuanUi.applyFont(ui.offlineCountLbl, "Medium")

    -- Top-Right Minimal Controls (ONLY Theme & Minimize — zero Aurora toggle clutter)
    local actions = TzuanUi.new("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.fromOffset(68, 30),
        BackgroundTransparency = 1,
        ZIndex = 12,
    }, header)
    TzuanUi.new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 6),
    }, actions)

    local function makeMiniBtn(name, iconName, order)
        local btn = TzuanUi.new("TextButton", {
            Name = name,
            LayoutOrder = order,
            Size = UDim2.fromOffset(30, 30),
            BackgroundColor3 = Color3.fromRGB(255, 255, 255),
            BackgroundTransparency = 0.93,
            Text = "",
            AutoButtonColor = false,
            ClipsDescendants = true,
            ZIndex = 13,
        }, actions)
        TzuanUi.new("UICorner", { CornerRadius = UDim.new(0, 9) }, btn)
        local st = TzuanUi.new("UIStroke", {
            Thickness = 1,
            Color = Color3.fromRGB(255, 255, 255),
            Transparency = 0.85,
        }, btn)
        local ic = TzuanUi.makeIcon(iconName, 14, Color3.fromRGB(218, 228, 246), btn, 14)

        btn.MouseEnter:Connect(function()
            TweenService:Create(btn, TweenInfo.new(0.16), { BackgroundTransparency = 0.84 }):Play()
            TweenService:Create(st, TweenInfo.new(0.16), { Transparency = 0.5 }):Play()
        end)
        btn.MouseLeave:Connect(function()
            TweenService:Create(btn, TweenInfo.new(0.16), { BackgroundTransparency = 0.93 }):Play()
            TweenService:Create(st, TweenInfo.new(0.16), { Transparency = 0.85 }):Play()
        end)
        return btn, ic, st
    end

    ui.themeBtn, ui.themeIcon = makeMiniBtn("ThemeBtn", "palette", 1)
    ui.minBtn, ui.minIcon = makeMiniBtn("MinBtn", "minus", 2)

    -- Hairline Editorial Divider
    local divider = TzuanUi.new("Frame", {
        Name = "HeaderDivider",
        Size = UDim2.new(1, 0, 0, 1),
        Position = UDim2.fromOffset(0, 55),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 0.86,
        BorderSizePixel = 0,
        ZIndex = 10,
    }, content)
    ui.dividerGrad = TzuanUi.new("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0.0, 1.0),
            NumberSequenceKeypoint.new(0.15, 0.0),
            NumberSequenceKeypoint.new(0.85, 0.0),
            NumberSequenceKeypoint.new(1.0, 1.0),
        }),
    }, divider)

    return ui
end

-- ============================================================================
-- ROUTE TELEMETRY & LIQUID PROGRESS BAR
-- ============================================================================

local function createTelemetrySection(content, theme)
    local ui = {}

    local strip = TzuanUi.new("Frame", {
        Name = "TelemetryStrip",
        Size = UDim2.new(1, 0, 0, 56),
        Position = UDim2.fromOffset(0, 64),
        BackgroundColor3 = theme.Card,
        BackgroundTransparency = 0.34,
        BorderSizePixel = 0,
        ZIndex = 10,
    }, content)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(0, 12) }, strip)
    ui.stripBg = strip
    ui.stripStroke = TzuanUi.new("UIStroke", {
        Thickness = 1,
        Color = Color3.fromRGB(255, 255, 255),
        Transparency = 0.88,
    }, strip)

    -- Clean Breathing Status Beacon Dot
    ui.statusDot = TzuanUi.new("Frame", {
        Position = UDim2.fromOffset(13, 15),
        Size = UDim2.fromOffset(7, 7),
        BackgroundColor3 = theme.AccentA,
        BorderSizePixel = 0,
        ZIndex = 12,
    }, strip)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(1, 0) }, ui.statusDot)

    ui.statusLabel = TzuanUi.new("TextLabel", {
        Size = UDim2.new(1, -206, 0, 20),
        Position = UDim2.fromOffset(28, 9),
        BackgroundTransparency = 1,
        Text = "Initializing engine...",
        TextSize = 13,
        TextColor3 = Color3.fromRGB(242, 247, 255),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 11,
    }, strip)
    TzuanUi.applyFont(ui.statusLabel, "SemiBold")

    ui.routeLabel = TzuanUi.new("TextLabel", {
        Size = UDim2.fromOffset(170, 20),
        Position = UDim2.new(1, -182, 0, 9),
        BackgroundTransparency = 1,
        Text = "MATCH #1  •  00/00 (0%)",
        TextSize = 10,
        TextColor3 = theme.AccentA,
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 11,
    }, strip)
    TzuanUi.applyFont(ui.routeLabel, "Bold")

    local track = TzuanUi.new("Frame", {
        Name = "ProgressTrack",
        Size = UDim2.new(1, -24, 0, 7),
        Position = UDim2.fromOffset(12, 37),
        BackgroundColor3 = Color3.fromRGB(6, 9, 18),
        BackgroundTransparency = 0.22,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ZIndex = 11,
    }, strip)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
    TzuanUi.new("UIStroke", {
        Thickness = 1,
        Color = Color3.fromRGB(255, 255, 255),
        Transparency = 0.92,
    }, track)

    ui.progressFill = TzuanUi.new("Frame", {
        Size = UDim2.fromScale(0.03, 1),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ZIndex = 12,
    }, track)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(1, 0) }, ui.progressFill)
    ui.progressGrad = TzuanUi.new("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.0, theme.AccentA),
            ColorSequenceKeypoint.new(0.6, theme.AccentB),
            ColorSequenceKeypoint.new(1.0, theme.AccentC),
        }),
    }, ui.progressFill)

    ui.progressWave = TzuanUi.new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(-0.2, 0.5),
        Size = UDim2.new(0, 60, 1.5, 0),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 0.45,
        BorderSizePixel = 0,
        ZIndex = 13,
    }, ui.progressFill)
    TzuanUi.new("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0.0, 1.0),
            NumberSequenceKeypoint.new(0.5, 0.0),
            NumberSequenceKeypoint.new(1.0, 1.0),
        }),
    }, ui.progressWave)

    return ui
end

-- ============================================================================
-- 3 GLASS STAT CARDS (SESSION / BONDS WITH ASSET 116863509767780 / SILVER & HP)
-- ============================================================================

local function createStatsSection(content, theme)
    local ui = { cards = {} }

    local row = TzuanUi.new("Frame", {
        Name = "StatsRow",
        Size = UDim2.new(1, 0, 0, 98),
        Position = UDim2.fromOffset(0, 130),
        BackgroundTransparency = 1,
        ZIndex = 10,
    }, content)
    TzuanUi.new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 9),
    }, row)

    local function makeStatCard(order, labelText, iconSpec, accentColor, isHeroGold)
        local card = TzuanUi.new("Frame", {
            LayoutOrder = order,
            Size = UDim2.fromOffset(150, 98),
            BackgroundColor3 = theme.Card,
            BackgroundTransparency = isHeroGold and 0.24 or 0.34,
            BorderSizePixel = 0,
            ClipsDescendants = true,
            ZIndex = 11,
        }, row)
        TzuanUi.new("UICorner", { CornerRadius = UDim.new(0, 13) }, card)
        local st = TzuanUi.new("UIStroke", {
            Thickness = isHeroGold and 1.25 or 1.0,
            Color = isHeroGold and accentColor or Color3.fromRGB(255, 255, 255),
            Transparency = isHeroGold and 0.56 or 0.88,
        }, card)

        local topGlow = TzuanUi.new("Frame", {
            Size = UDim2.new(1, 0, 0, 30),
            BackgroundColor3 = accentColor,
            BackgroundTransparency = isHeroGold and 0.88 or 0.94,
            BorderSizePixel = 0,
            ZIndex = 11,
        }, card)
        TzuanUi.new("UIGradient", {
            Rotation = 90,
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0.0, 0.0),
                NumberSequenceKeypoint.new(1.0, 1.0),
            }),
        }, topGlow)

        local badge = TzuanUi.new("Frame", {
            Size = UDim2.fromOffset(26, 26),
            Position = UDim2.fromOffset(10, 9),
            BackgroundColor3 = accentColor,
            BackgroundTransparency = 0.86,
            BorderSizePixel = 0,
            ZIndex = 12,
        }, card)
        TzuanUi.new("UICorner", { CornerRadius = UDim.new(0, 8) }, badge)

        local icon
        if iconSpec.customAsset then
            -- Full-color Dead Rails Bond texture (116863509767780) with zero color washout
            icon = TzuanUi.new("ImageLabel", {
                Name = "BondCustomAsset",
                Size = UDim2.fromOffset(22, 22),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                BackgroundTransparency = 1,
                Image = iconSpec.customAsset,
                ImageColor3 = Color3.fromRGB(255, 255, 255),
                ScaleType = Enum.ScaleType.Fit,
                ZIndex = 13,
            }, badge)
        else
            icon = TzuanUi.makeIcon(iconSpec.lucide, 14, accentColor, badge, 13)
        end

        local headLbl = TzuanUi.new("TextLabel", {
            Size = UDim2.new(1, -48, 0, 18),
            Position = UDim2.fromOffset(42, 13),
            BackgroundTransparency = 1,
            Text = labelText,
            TextSize = 10,
            TextColor3 = Color3.fromRGB(154, 172, 204),
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 12,
        }, card)
        TzuanUi.applyFont(headLbl, "Bold")

        local valLbl = TzuanUi.new("TextLabel", {
            Size = UDim2.new(1, -20, 0, 30),
            Position = UDim2.fromOffset(10, 39),
            BackgroundTransparency = 1,
            Text = "0",
            TextSize = isHeroGold and 24 or 20,
            TextColor3 = Color3.fromRGB(246, 250, 255),
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 12,
        }, card)
        TzuanUi.applyFont(valLbl, "ExtraBold")

        local valScale = TzuanUi.new("UIScale", { Scale = 1 }, valLbl)

        local subLbl = TzuanUi.new("TextLabel", {
            Size = UDim2.new(1, -20, 0, 16),
            Position = UDim2.fromOffset(10, 74),
            BackgroundTransparency = 1,
            Text = "",
            TextSize = 10,
            TextColor3 = Color3.fromRGB(142, 162, 196),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 12,
        }, card)
        TzuanUi.applyFont(subLbl, "SemiBold")

        table.insert(ui.cards, card)
        return {
            card = card,
            stroke = st,
            topGlow = topGlow,
            badge = badge,
            icon = icon,
            val = valLbl,
            valScale = valScale,
            sub = subLbl,
        }
    end

    -- Card 1: Session Time & Pace
    ui.timeCard = makeStatCard(1, "SESSION", { lucide = "clock" }, theme.AccentA, false)
    ui.timeCard.val.Text = "00:00:00"
    ui.timeCard.sub.Text = "Rate: 0.0 / min"

    -- Card 2: Bonds Earned with Real Asset ID 116863509767780
    ui.bondCard = makeStatCard(2, "BONDS", { customAsset = TZUAN_ASSETS.BondIcon }, theme.Gold, true)
    ui.bondCard.val.Text = "+0"
    ui.bondCard.sub.Text = "Map: 0 / 0"
    ui.bondGrad = TzuanUi.new("UIGradient", {
        Rotation = 25,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.0, theme.Gold),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 248, 208)),
            ColorSequenceKeypoint.new(1.0, theme.GoldDeep),
        }),
    }, ui.bondCard.val)

    -- Card 3: Grave Silver & Player HP Bar
    ui.silverCard = makeStatCard(3, "SILVER", { lucide = "gem" }, theme.AccentB, false)
    ui.silverCard.val.Text = "0"
    ui.silverCard.sub.Visible = false

    local hpRow = TzuanUi.new("Frame", {
        Size = UDim2.new(1, -20, 0, 16),
        Position = UDim2.fromOffset(10, 74),
        BackgroundTransparency = 1,
        ZIndex = 12,
    }, ui.silverCard.card)

    ui.hpLabel = TzuanUi.new("TextLabel", {
        Size = UDim2.fromOffset(48, 16),
        BackgroundTransparency = 1,
        Text = "HP 100%",
        TextSize = 10,
        TextColor3 = Color3.fromRGB(52, 232, 162),
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 13,
    }, hpRow)
    TzuanUi.applyFont(ui.hpLabel, "Bold")

    local hpTrack = TzuanUi.new("Frame", {
        Size = UDim2.new(1, -54, 0, 5),
        Position = UDim2.new(0, 54, 0.5, -2),
        BackgroundColor3 = Color3.fromRGB(7, 10, 19),
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ZIndex = 13,
    }, hpRow)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(1, 0) }, hpTrack)

    ui.hpFill = TzuanUi.new("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(52, 232, 162),
        BorderSizePixel = 0,
        ZIndex = 14,
    }, hpTrack)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(1, 0) }, ui.hpFill)

    return ui
end

-- ============================================================================
-- COMPACT BOTTOM DOCK: [Discord]  [YouTube]  [Webhook]
-- ============================================================================

local function createFooterSection(content, theme)
    local ui = {}

    local dock = TzuanUi.new("Frame", {
        Name = "ActionDock",
        Size = UDim2.new(1, 0, 0, 44),
        Position = UDim2.fromOffset(0, 240),
        BackgroundTransparency = 1,
        ZIndex = 10,
    }, content)
    TzuanUi.new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 9),
    }, dock)

    local function makeDockBtn(order, name, labelText, fallbackIcon, fillColor, strokeColor, iconColor)
        local btn = TzuanUi.new("TextButton", {
            Name = name,
            LayoutOrder = order,
            Size = UDim2.fromOffset(150, 42),
            BackgroundColor3 = fillColor,
            BackgroundTransparency = 0.14,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            ClipsDescendants = true,
            ZIndex = 11,
        }, dock)
        TzuanUi.new("UICorner", { CornerRadius = UDim.new(0, 11) }, btn)
        local scale = TzuanUi.new("UIScale", { Scale = 1 }, btn)
        local stroke = TzuanUi.new("UIStroke", {
            Thickness = 1.15,
            Color = strokeColor,
            Transparency = 0.52,
        }, btn)

        local inner = TzuanUi.new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromOffset(0, 22),
            BackgroundTransparency = 1,
            ZIndex = 12,
        }, btn)
        TzuanUi.new("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 8),
        }, inner)

        local iconHolder = TzuanUi.new("Frame", {
            LayoutOrder = 1,
            Size = UDim2.fromOffset(18, 18),
            BackgroundTransparency = 1,
            ZIndex = 12,
        }, inner)
        local iconImg = TzuanUi.makeIcon(fallbackIcon, 17, iconColor or Color3.fromRGB(255, 255, 255), iconHolder, 13)

        local textLbl = TzuanUi.new("TextLabel", {
            LayoutOrder = 2,
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromOffset(0, 20),
            BackgroundTransparency = 1,
            Text = labelText,
            TextSize = 13,
            TextColor3 = Color3.fromRGB(246, 250, 255),
            ZIndex = 13,
        }, inner)
        TzuanUi.applyFont(textLbl, "Bold")

        btn.MouseEnter:Connect(function()
            TweenService:Create(scale, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.025 }):Play()
            TweenService:Create(stroke, TweenInfo.new(0.16), { Transparency = 0.2 }):Play()
        end)
        btn.MouseLeave:Connect(function()
            TweenService:Create(scale, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.0 }):Play()
            TweenService:Create(stroke, TweenInfo.new(0.16), { Transparency = 0.52 }):Play()
        end)
        btn.MouseButton1Down:Connect(function()
            TweenService:Create(scale, TweenInfo.new(0.08), { Scale = 0.96 }):Play()
        end)
        btn.MouseButton1Up:Connect(function()
            TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.0 }):Play()
        end)

        return {
            btn = btn,
            stroke = stroke,
            icon = iconImg,
            label = textLbl,
            inner = inner,
            defaultFill = fillColor,
            defaultStroke = strokeColor,
        }
    end

    -- 1. Discord (Logo + "Discord" -> copies https://discord.com/invite/usv255Pw4t)
    ui.discord = makeDockBtn(
        1,
        "DiscordBtn",
        "Discord",
        "message-circle",
        Color3.fromRGB(24, 30, 62),
        Color3.fromRGB(98, 114, 255),
        Color3.fromRGB(168, 178, 255)
    )

    -- 2. YouTube (Logo + "YouTube" -> copies https://youtube.com/@tzuanww)
    ui.youtube = makeDockBtn(
        2,
        "YouTubeBtn",
        "YouTube",
        "youtube",
        Color3.fromRGB(48, 18, 26),
        Color3.fromRGB(255, 72, 96),
        Color3.fromRGB(255, 112, 128)
    )

    -- 3. Webhook (Webhook Logo + "Webhook" + live status dot -> opens Webhook Settings)
    ui.webhook = makeDockBtn(
        3,
        "WebhookBtn",
        "Webhook",
        "webhook",
        theme.Card,
        theme.AccentA,
        theme.AccentA
    )
    local whDot = TzuanUi.new("Frame", {
        LayoutOrder = 3,
        Size = UDim2.fromOffset(6, 6),
        BackgroundColor3 = Color3.fromRGB(108, 122, 148),
        BorderSizePixel = 0,
        ZIndex = 13,
    }, ui.webhook.inner)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(1, 0) }, whDot)
    ui.webhookDot = whDot

    return ui
end

-- ============================================================================
-- DISCORD WEBHOOK SETTINGS MODAL (URL + TOGGLES + SAVE / TEST / RESET MATCH)
-- ============================================================================

local function createWebhookModal(canvas, theme, cfg, callbacks)
    local ui = { toggles = {}, modePills = {}, conns = {} }

    local overlay = TzuanUi.new("Frame", {
        Name = "WebhookModalOverlay",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(4, 6, 12),
        BackgroundTransparency = 0.22,
        BorderSizePixel = 0,
        Visible = false,
        Active = true,
        ZIndex = 40,
    }, canvas)
    ui.overlay = overlay

    local panel = TzuanUi.new("Frame", {
        Name = "WebhookPanel",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(466, 266),
        BackgroundColor3 = theme.Surface,
        BackgroundTransparency = 0.04,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ZIndex = 42,
    }, overlay)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(0, 15) }, panel)
    ui.panel = panel
    ui.panelScale = TzuanUi.new("UIScale", { Scale = 0.92 }, panel)
    ui.panelStroke = TzuanUi.new("UIStroke", {
        Thickness = 1.25,
        Color = theme.AccentA,
        Transparency = 0.45,
    }, panel)

    TzuanUi.new("ImageLabel", {
        Image = TZUAN_ASSETS.AcrylicNoise,
        ImageTransparency = 0.94,
        ScaleType = Enum.ScaleType.Tile,
        TileSize = UDim2.fromOffset(128, 128),
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex = 42,
    }, panel)

    -- Header Bar
    local mHeader = TzuanUi.new("Frame", {
        Size = UDim2.new(1, -28, 0, 28),
        Position = UDim2.fromOffset(14, 8),
        BackgroundTransparency = 1,
        ZIndex = 44,
    }, panel)

    local whIconBox = TzuanUi.new("Frame", {
        Size = UDim2.fromOffset(24, 24),
        Position = UDim2.fromOffset(0, 2),
        BackgroundColor3 = theme.AccentA,
        BackgroundTransparency = 0.85,
        BorderSizePixel = 0,
        ZIndex = 45,
    }, mHeader)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(0, 7) }, whIconBox)
    ui.whIconBox = whIconBox
    ui.whIcon = TzuanUi.makeIcon("webhook", 13, theme.AccentA, whIconBox, 46)

    local mTitle = TzuanUi.new("TextLabel", {
        Size = UDim2.new(1, -76, 0, 24),
        Position = UDim2.fromOffset(33, 2),
        BackgroundTransparency = 1,
        Text = "Webhook & Config",
        TextSize = 14,
        TextColor3 = Color3.fromRGB(246, 250, 255),
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 45,
    }, mHeader)
    TzuanUi.applyFont(mTitle, "Bold")

    local closeBtn = TzuanUi.new("TextButton", {
        Name = "CloseWebhookBtn",
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.fromOffset(24, 24),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 0.92,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 45,
    }, mHeader)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(0, 7) }, closeBtn)
    TzuanUi.makeIcon("x", 12, Color3.fromRGB(214, 224, 242), closeBtn, 46)
    ui.closeBtn = closeBtn

    -- Section 1: Webhook URL Input
    local urlLbl = TzuanUi.new("TextLabel", {
        Size = UDim2.new(1, -28, 0, 12),
        Position = UDim2.fromOffset(14, 41),
        BackgroundTransparency = 1,
        Text = "WEBHOOK URL  (AUTO-SENDS WHEN SET)",
        TextSize = 9,
        TextColor3 = Color3.fromRGB(148, 166, 198),
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 44,
    }, panel)
    TzuanUi.applyFont(urlLbl, "Bold")

    local inputWrap = TzuanUi.new("Frame", {
        Size = UDim2.new(1, -28, 0, 30),
        Position = UDim2.fromOffset(14, 55),
        BackgroundColor3 = theme.Card,
        BackgroundTransparency = 0.15,
        BorderSizePixel = 0,
        ZIndex = 44,
    }, panel)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(0, 8) }, inputWrap)
    local inputStroke = TzuanUi.new("UIStroke", {
        Thickness = 1,
        Color = Color3.fromRGB(255, 255, 255),
        Transparency = 0.84,
    }, inputWrap)
    ui.inputWrap = inputWrap

    local urlBox = TzuanUi.new("TextBox", {
        Name = "WebhookUrlInput",
        Size = UDim2.new(1, -18, 1, 0),
        Position = UDim2.fromOffset(9, 0),
        BackgroundTransparency = 1,
        Text = cfg.Url or "",
        PlaceholderText = "https://discord.com/api/webhooks/...",
        PlaceholderColor3 = Color3.fromRGB(102, 118, 146),
        TextColor3 = Color3.fromRGB(238, 245, 255),
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 45,
    }, inputWrap)
    TzuanUi.applyFont(urlBox, "Medium")
    ui.urlBox = urlBox

    urlBox.Focused:Connect(function()
        TweenService:Create(inputStroke, TweenInfo.new(0.16), { Color = theme.AccentA, Transparency = 0.25 }):Play()
    end)
    urlBox.FocusLost:Connect(function()
        TweenService:Create(inputStroke, TweenInfo.new(0.16), { Color = Color3.fromRGB(255, 255, 255), Transparency = 0.84 }):Play()
        cfg.Url = urlBox.Text
        callbacks.onConfigChanged(true)
    end)

    -- Section 2: Lobby Gamemode Selector (Normal, BiteSized, Endless, DeepFreeze)
    local modeLbl = TzuanUi.new("TextLabel", {
        Size = UDim2.new(1, -28, 0, 12),
        Position = UDim2.fromOffset(14, 92),
        BackgroundTransparency = 1,
        Text = "GAMEMODE CONFIG  (NORMAL LOCKED 27 STOPS)",
        TextSize = 9,
        TextColor3 = Color3.fromRGB(148, 166, 198),
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 44,
    }, panel)
    TzuanUi.applyFont(modeLbl, "Bold")

    local modeRow = TzuanUi.new("Frame", {
        Name = "GameModeRow",
        Size = UDim2.new(1, -28, 0, 28),
        Position = UDim2.fromOffset(14, 106),
        BackgroundTransparency = 1,
        ZIndex = 44,
    }, panel)
    TzuanUi.new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 6),
    }, modeRow)

    -- Section 2B: Conditional Draggable Farming Stops Slider (20-80, hidden on Normal)
    local sliderSection = TzuanUi.new("Frame", {
        Name = "FarmingSliderSection",
        Size = UDim2.new(1, -28, 0, 40),
        Position = UDim2.fromOffset(14, 141),
        BackgroundTransparency = 1,
        Visible = false,
        ZIndex = 44,
    }, panel)
    ui.sliderSection = sliderSection

    local sliderLbl = TzuanUi.new("TextLabel", {
        Size = UDim2.new(0.6, 0, 0, 14),
        Position = UDim2.fromOffset(0, 0),
        BackgroundTransparency = 1,
        Text = "FARMING DISTANCE (20 - 80 STOPS)",
        TextSize = 9,
        TextColor3 = Color3.fromRGB(148, 166, 198),
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 45,
    }, sliderSection)
    TzuanUi.applyFont(sliderLbl, "Bold")

    local sliderValLbl = TzuanUi.new("TextLabel", {
        Name = "FarmingStopsValue",
        Size = UDim2.new(0.4, 0, 0, 14),
        Position = UDim2.fromScale(0.6, 0),
        BackgroundTransparency = 1,
        Text = "27 / 80",
        TextSize = 11,
        TextColor3 = theme.AccentA,
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 45,
    }, sliderSection)
    TzuanUi.applyFont(sliderValLbl, "Bold")
    ui.sliderValLbl = sliderValLbl

    local sliderHit = TzuanUi.new("Frame", {
        Name = "FarmingSliderTrack",
        Size = UDim2.new(1, 0, 0, 22),
        Position = UDim2.fromOffset(0, 16),
        BackgroundTransparency = 1,
        Active = true,
        ZIndex = 45,
    }, sliderSection)

    local sliderBg = TzuanUi.new("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.new(1, 0, 0, 6),
        BackgroundColor3 = theme.Card,
        BorderSizePixel = 0,
        ZIndex = 45,
    }, sliderHit)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(1, 0) }, sliderBg)
    TzuanUi.new("UIStroke", {
        Thickness = 1,
        Color = Color3.fromRGB(255, 255, 255),
        Transparency = 0.88,
    }, sliderBg)
    ui.sliderBg = sliderBg

    local sliderFill = TzuanUi.new("Frame", {
        Size = UDim2.fromScale(0.12, 1),
        BackgroundColor3 = theme.AccentA,
        BorderSizePixel = 0,
        ZIndex = 46,
    }, sliderBg)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(1, 0) }, sliderFill)
    ui.sliderFill = sliderFill

    local sliderThumb = TzuanUi.new("Frame", {
        Name = "SliderThumb",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.12, 0.5),
        Size = UDim2.fromOffset(14, 14),
        BackgroundColor3 = Color3.fromRGB(248, 251, 255),
        BorderSizePixel = 0,
        ZIndex = 47,
    }, sliderBg)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(1, 0) }, sliderThumb)
    local sliderThumbStroke = TzuanUi.new("UIStroke", {
        Thickness = 2,
        Color = theme.AccentA,
        Transparency = 0.15,
    }, sliderThumb)
    ui.sliderThumbStroke = sliderThumbStroke

    local function updateSliderVisual(val)
        local clamped = math.clamp(math.floor(tonumber(val) or FARM_STOPS_NORMAL), FARM_STOPS_MIN, FARM_STOPS_MAX)
        local alpha = (clamped - FARM_STOPS_MIN) / (FARM_STOPS_MAX - FARM_STOPS_MIN)
        sliderFill.Size = UDim2.fromScale(math.clamp(alpha, 0.02, 1), 1)
        sliderThumb.Position = UDim2.fromScale(alpha, 0.5)
        sliderValLbl.Text = string.format("%d / %d", clamped, FARM_STOPS_MAX)
    end
    ui.setSliderValue = function(val, persist)
        local clamped = math.clamp(math.floor(tonumber(val) or FARM_STOPS_NORMAL), FARM_STOPS_MIN, FARM_STOPS_MAX)
        cfg.FarmStops = clamped
        updateSliderVisual(clamped)
        if persist then
            callbacks.onConfigChanged(true)
        end
    end
    updateSliderVisual(cfg.FarmStops)

    local sliderDragging = false
    local sliderInput = nil
    local function applySliderFromX(absX)
        local trackPos = sliderBg.AbsolutePosition.X
        local trackW = sliderBg.AbsoluteSize.X
        if trackW <= 1 then
            trackW = 438
        end
        local ratio = math.clamp((absX - trackPos) / trackW, 0, 1)
        local newVal = math.floor(FARM_STOPS_MIN + ratio * (FARM_STOPS_MAX - FARM_STOPS_MIN) + 0.5)
        if newVal ~= cfg.FarmStops then
            cfg.FarmStops = newVal
            updateSliderVisual(newVal)
            callbacks.onConfigChanged(true)
        end
    end

    table.insert(ui.conns, sliderHit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            sliderDragging = true
            sliderInput = input
            applySliderFromX(input.Position.X)
        end
    end))
    table.insert(ui.conns, UserInputService.InputChanged:Connect(function(input)
        if not sliderDragging then
            return
        end
        if input.UserInputType == Enum.UserInputType.MouseMovement or input == sliderInput then
            applySliderFromX(input.Position.X)
        end
    end))
    table.insert(ui.conns, UserInputService.InputEnded:Connect(function(input)
        if sliderDragging and (input == sliderInput or input.UserInputType == Enum.UserInputType.MouseButton1) then
            sliderDragging = false
            sliderInput = nil
            callbacks.onConfigChanged(true)
        end
    end))

    -- Section 3: 2 Clean Optional Webhook Toggles (Bond Stats & Session Match)
    local grid = TzuanUi.new("Frame", {
        Size = UDim2.new(1, -28, 0, 42),
        Position = UDim2.fromOffset(14, 143),
        BackgroundTransparency = 1,
        ZIndex = 44,
    }, panel)

    local function makeToggleCell(col, key, titleTxt, subTxt)
        local cellW = 214
        local cellH = 42
        local xPos = (col == 1) and 0 or (cellW + 10)

        local cell = TzuanUi.new("TextButton", {
            Name = "Toggle_" .. key,
            Size = UDim2.fromOffset(cellW, cellH),
            Position = UDim2.fromOffset(xPos, 0),
            BackgroundColor3 = theme.Card,
            BackgroundTransparency = 0.22,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 45,
        }, grid)
        TzuanUi.new("UICorner", { CornerRadius = UDim.new(0, 10) }, cell)
        local cStroke = TzuanUi.new("UIStroke", {
            Thickness = 1,
            Color = Color3.fromRGB(255, 255, 255),
            Transparency = 0.88,
        }, cell)

        local tLbl = TzuanUi.new("TextLabel", {
            Size = UDim2.new(1, -56, 0, 15),
            Position = UDim2.fromOffset(10, 6),
            BackgroundTransparency = 1,
            Text = titleTxt,
            TextSize = 12,
            TextColor3 = Color3.fromRGB(242, 248, 255),
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 46,
        }, cell)
        TzuanUi.applyFont(tLbl, "SemiBold")

        local sLbl = TzuanUi.new("TextLabel", {
            Size = UDim2.new(1, -56, 0, 13),
            Position = UDim2.fromOffset(10, 23),
            BackgroundTransparency = 1,
            Text = subTxt,
            TextSize = 10,
            TextColor3 = Color3.fromRGB(138, 156, 186),
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 46,
        }, cell)
        TzuanUi.applyFont(sLbl, "Medium")

        local track = TzuanUi.new("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -10, 0.5, 0),
            Size = UDim2.fromOffset(34, 18),
            BackgroundColor3 = Color3.fromRGB(42, 50, 68),
            BorderSizePixel = 0,
            ZIndex = 46,
        }, cell)
        TzuanUi.new("UICorner", { CornerRadius = UDim.new(1, 0) }, track)

        local knob = TzuanUi.new("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 2, 0.5, 0),
            Size = UDim2.fromOffset(14, 14),
            BackgroundColor3 = Color3.fromRGB(255, 255, 255),
            BorderSizePixel = 0,
            ZIndex = 47,
        }, track)
        TzuanUi.new("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)

        local function renderState(instant)
            local on = cfg[key] == true
            local targetPos = on and UDim2.new(0, 18, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)
            local targetCol = on and theme.AccentA or Color3.fromRGB(46, 54, 72)
            local strokeCol = on and theme.AccentA or Color3.fromRGB(255, 255, 255)
            local strokeAlpha = on and 0.62 or 0.88
            if instant then
                knob.Position = targetPos
                track.BackgroundColor3 = targetCol
                cStroke.Color = strokeCol
                cStroke.Transparency = strokeAlpha
            else
                TweenService:Create(knob, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = targetPos }):Play()
                TweenService:Create(track, TweenInfo.new(0.18), { BackgroundColor3 = targetCol }):Play()
                TweenService:Create(cStroke, TweenInfo.new(0.18), { Color = strokeCol, Transparency = strokeAlpha }):Play()
            end
        end
        renderState(true)

        cell.MouseButton1Click:Connect(function()
            cfg[key] = not (cfg[key] == true)
            renderState(false)
            callbacks.onConfigChanged(true)
        end)

        table.insert(ui.toggles, { cell = cell, render = renderState })
    end

    makeToggleCell(1, "SendBonds", "Bond Stats", "Match bonds, collected & silver")
    makeToggleCell(2, "SendSessionMatch", "Session Match", "Match # & duration")

    -- Section 4: Live Status Line
    ui.sessionInfoLbl = TzuanUi.new("TextLabel", {
        Size = UDim2.new(1, -28, 0, 15),
        Position = UDim2.fromOffset(14, 192),
        BackgroundTransparency = 1,
        Text = "Status: Waiting for URL  •  Mode: Normal (27)",
        TextSize = 11,
        TextColor3 = Color3.fromRGB(152, 170, 202),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 44,
    }, panel)
    TzuanUi.applyFont(ui.sessionInfoLbl, "Medium")

    -- Section 5: Bottom Action Buttons (Save Config & Test Webhook)
    local btnRow = TzuanUi.new("Frame", {
        Size = UDim2.new(1, -28, 0, 34),
        Position = UDim2.fromOffset(14, 214),
        BackgroundTransparency = 1,
        ZIndex = 44,
    }, panel)
    TzuanUi.new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 10),
    }, btnRow)

    local function makeModalBtn(order, name, width, labelText, iconName, bgCol, strokeCol)
        local b = TzuanUi.new("TextButton", {
            Name = name,
            LayoutOrder = order,
            Size = UDim2.fromOffset(width, 34),
            BackgroundColor3 = bgCol,
            BackgroundTransparency = 0.08,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            ClipsDescendants = true,
            ZIndex = 45,
        }, btnRow)
        TzuanUi.new("UICorner", { CornerRadius = UDim.new(0, 9) }, b)
        local st = TzuanUi.new("UIStroke", {
            Thickness = 1.1,
            Color = strokeCol,
            Transparency = 0.45,
        }, b)
        local inner = TzuanUi.new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromOffset(0, 18),
            BackgroundTransparency = 1,
            ZIndex = 46,
        }, b)
        TzuanUi.new("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 6),
        }, inner)
        if iconName then
            local iw = TzuanUi.new("Frame", {
                LayoutOrder = 1,
                Size = UDim2.fromOffset(14, 14),
                BackgroundTransparency = 1,
                ZIndex = 46,
            }, inner)
            TzuanUi.makeIcon(iconName, 13, Color3.fromRGB(246, 250, 255), iw, 47)
        end
        local lbl = TzuanUi.new("TextLabel", {
            LayoutOrder = 2,
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromOffset(0, 18),
            BackgroundTransparency = 1,
            Text = labelText,
            TextSize = 12,
            TextColor3 = Color3.fromRGB(248, 251, 255),
            ZIndex = 47,
        }, inner)
        TzuanUi.applyFont(lbl, "Bold")
        return b, lbl, st
    end

    ui.saveBtn, ui.saveLbl, ui.saveStroke = makeModalBtn(1, "SaveWebhookBtn", 214, "Save Config", "save", Color3.fromRGB(22, 134, 186), theme.AccentA)
    ui.testBtn, ui.testLbl, ui.testStroke = makeModalBtn(2, "TestWebhookBtn", 214, "Test Webhook", "send", theme.Card, theme.AccentB)

    -- Dynamically show/hide Farming Slider only when non-Normal mode is selected
    local function syncModalLayout(instant)
        local activeMode = TzuanWebhook.resolveGameMode(cfg.GameMode)
        local showSlider = (activeMode ~= "Normal")
        sliderSection.Visible = showSlider

        local targetH = showSlider and 304 or 260
        local baseY = showSlider and 189 or 143
        local panelSize = UDim2.fromOffset(466, targetH)
        local gridPos = UDim2.fromOffset(14, baseY)
        local statusPos = UDim2.fromOffset(14, baseY + 48)
        local btnPos = UDim2.fromOffset(14, baseY + 69)

        if instant then
            panel.Size = panelSize
            grid.Position = gridPos
            ui.sessionInfoLbl.Position = statusPos
            btnRow.Position = btnPos
        else
            local ti = TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            TweenService:Create(panel, ti, { Size = panelSize }):Play()
            TweenService:Create(grid, ti, { Position = gridPos }):Play()
            TweenService:Create(ui.sessionInfoLbl, ti, { Position = statusPos }):Play()
            TweenService:Create(btnRow, ti, { Position = btnPos }):Play()
        end
    end

    local function refreshModePills(instant)
        local activeMode = TzuanWebhook.resolveGameMode(cfg.GameMode)
        for _, mp in ipairs(ui.modePills) do
            local selected = (mp.id == activeMode)
            local bgCol = selected and theme.AccentA or theme.Card
            local bgAlpha = selected and 0.78 or 0.22
            local stCol = selected and theme.AccentA or Color3.fromRGB(255, 255, 255)
            local stAlpha = selected and 0.25 or 0.88
            local txtCol = selected and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(162, 178, 206)
            if instant then
                mp.btn.BackgroundColor3 = bgCol
                mp.btn.BackgroundTransparency = bgAlpha
                mp.stroke.Color = stCol
                mp.stroke.Transparency = stAlpha
                mp.lbl.TextColor3 = txtCol
            else
                TweenService:Create(mp.btn, TweenInfo.new(0.18), { BackgroundColor3 = bgCol, BackgroundTransparency = bgAlpha }):Play()
                TweenService:Create(mp.stroke, TweenInfo.new(0.18), { Color = stCol, Transparency = stAlpha }):Play()
                TweenService:Create(mp.lbl, TweenInfo.new(0.18), { TextColor3 = txtCol }):Play()
            end
        end
        syncModalLayout(instant)
    end

    for orderIdx, item in ipairs(TZUAN_GAMEMODES) do
        local mBtn = TzuanUi.new("TextButton", {
            Name = "ModeBtn_" .. item.Id,
            LayoutOrder = orderIdx,
            Size = UDim2.fromOffset(item.Width, 28),
            BackgroundColor3 = theme.Card,
            BackgroundTransparency = 0.22,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            ClipsDescendants = true,
            ZIndex = 45,
        }, modeRow)
        TzuanUi.new("UICorner", { CornerRadius = UDim.new(0, 8) }, mBtn)
        local mStroke = TzuanUi.new("UIStroke", {
            Thickness = 1,
            Color = Color3.fromRGB(255, 255, 255),
            Transparency = 0.88,
        }, mBtn)
        local mLbl = TzuanUi.new("TextLabel", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Text = item.Label,
            TextSize = 11,
            TextColor3 = Color3.fromRGB(162, 178, 206),
            ZIndex = 46,
        }, mBtn)
        TzuanUi.applyFont(mLbl, "SemiBold")

        mBtn.MouseButton1Click:Connect(function()
            TzuanUi.spawnRipple(mBtn, theme.AccentA)
            cfg.GameMode = item.Id
            refreshModePills(false)
            callbacks.onConfigChanged(true)
            local effStops = TzuanWebhook.resolveFarmStops(cfg.GameMode, cfg.FarmStops)
            showTzuanToast("Gamemode Config", string.format("%s (%d stops)", item.Label, effStops), "info", 2.0)
        end)

        table.insert(ui.modePills, {
            id = item.Id,
            btn = mBtn,
            stroke = mStroke,
            lbl = mLbl,
        })
    end
    refreshModePills(true)

    function ui.setOpen(open)
        if open then
            overlay.Visible = true
            syncModalLayout(true)
            ui.panelScale.Scale = 0.92
            TweenService:Create(ui.panelScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.0 }):Play()
        else
            local tw = TweenService:Create(ui.panelScale, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Scale = 0.92 })
            tw.Completed:Connect(function()
                overlay.Visible = false
            end)
            tw:Play()
        end
    end

    function ui.applyTheme(newTheme)
        theme = newTheme
        TweenService:Create(panel, TweenInfo.new(0.3), { BackgroundColor3 = theme.Surface }):Play()
        TweenService:Create(ui.panelStroke, TweenInfo.new(0.3), { Color = theme.AccentA }):Play()
        TweenService:Create(ui.whIconBox, TweenInfo.new(0.3), { BackgroundColor3 = theme.AccentA }):Play()
        TweenService:Create(ui.whIcon, TweenInfo.new(0.3), { ImageColor3 = theme.AccentA }):Play()
        TweenService:Create(ui.inputWrap, TweenInfo.new(0.3), { BackgroundColor3 = theme.Card }):Play()
        TweenService:Create(ui.saveStroke, TweenInfo.new(0.3), { Color = theme.AccentA }):Play()
        TweenService:Create(ui.testStroke, TweenInfo.new(0.3), { Color = theme.AccentB }):Play()
        TweenService:Create(ui.sliderBg, TweenInfo.new(0.3), { BackgroundColor3 = theme.Card }):Play()
        TweenService:Create(ui.sliderFill, TweenInfo.new(0.3), { BackgroundColor3 = theme.AccentA }):Play()
        TweenService:Create(ui.sliderThumbStroke, TweenInfo.new(0.3), { Color = theme.AccentA }):Play()
        TweenService:Create(ui.sliderValLbl, TweenInfo.new(0.3), { TextColor3 = theme.AccentA }):Play()
        for _, tg in ipairs(ui.toggles) do
            TweenService:Create(tg.cell, TweenInfo.new(0.3), { BackgroundColor3 = theme.Card }):Play()
            tg.render(true)
        end
        refreshModePills(true)
    end

    closeBtn.MouseButton1Click:Connect(function()
        ui.setOpen(false)
    end)

    ui.saveBtn.MouseButton1Click:Connect(function()
        TzuanUi.spawnRipple(ui.saveBtn, Color3.fromRGB(255, 255, 255))
        cfg.Url = urlBox.Text
        callbacks.onConfigChanged(false)
    end)

    ui.testBtn.MouseButton1Click:Connect(function()
        TzuanUi.spawnRipple(ui.testBtn, theme.AccentB)
        cfg.Url = urlBox.Text
        callbacks.onTestSend()
    end)

    return ui
end

-- ============================================================================
-- DYNAMIC ISLAND FLOATING PILL (MINIMIZED MODE WITH REAL BOND ICON 116863509767780)
-- ============================================================================

local function createDynamicIsland(rootContainer, theme)
    local pill = TzuanUi.new("Frame", {
        Name = "TzuanDynamicIsland",
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 18),
        Size = UDim2.fromOffset(274, 42),
        BackgroundColor3 = theme.Surface,
        BackgroundTransparency = 0.08,
        BorderSizePixel = 0,
        Active = true,
        Visible = false,
        ZIndex = 20,
    }, rootContainer)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(1, 0) }, pill)

    local scale = TzuanUi.new("UIScale", { Scale = 0.72 }, pill)

    local halo = TzuanUi.new("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.new(1, 44, 1, 44),
        BackgroundTransparency = 1,
        Image = TZUAN_ASSETS.Shadow9Slice,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = TZUAN_ASSETS.ShadowSliceCenter,
        ImageColor3 = theme.AccentA,
        ImageTransparency = 0.62,
        ZIndex = 19,
    }, pill)

    local stroke = TzuanUi.new("UIStroke", {
        Thickness = 1.4,
        Color = Color3.fromRGB(255, 255, 255),
        Transparency = 0.16,
    }, pill)
    local strokeGrad = TzuanUi.new("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.0, theme.AccentA),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
            ColorSequenceKeypoint.new(1.0, theme.AccentB),
        }),
    }, stroke)

    local miniBadge = TzuanUi.new("Frame", {
        Size = UDim2.fromOffset(26, 26),
        Position = UDim2.new(0, 9, 0.5, -13),
        BackgroundColor3 = theme.Card,
        BorderSizePixel = 0,
        ZIndex = 22,
    }, pill)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(1, 0) }, miniBadge)
    local miniAvatar = TzuanUi.new("ImageLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ImageTransparency = 1,
        ScaleType = Enum.ScaleType.Crop,
        ZIndex = 23,
    }, miniBadge)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(1, 0) }, miniAvatar)
    local miniTz = TzuanUi.new("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "TZ",
        TextSize = 10,
        TextColor3 = theme.AccentA,
        ZIndex = 22,
    }, miniBadge)
    TzuanUi.applyFont(miniTz, "ExtraBold")

    -- Center inline row: TZUAN  •  [Bond Asset] +0  •  00:00:00
    local centerRow = TzuanUi.new("Frame", {
        Size = UDim2.new(1, -82, 1, 0),
        Position = UDim2.fromOffset(42, 0),
        BackgroundTransparency = 1,
        ZIndex = 22,
    }, pill)
    TzuanUi.new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 6),
    }, centerRow)

    local brandShort = TzuanUi.new("TextLabel", {
        LayoutOrder = 1,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 18),
        BackgroundTransparency = 1,
        Text = "TZUAN",
        TextSize = 12,
        TextColor3 = Color3.fromRGB(246, 250, 255),
        ZIndex = 22,
    }, centerRow)
    TzuanUi.applyFont(brandShort, "ExtraBold")

    TzuanUi.new("ImageLabel", {
        LayoutOrder = 2,
        Size = UDim2.fromOffset(15, 15),
        BackgroundTransparency = 1,
        Image = TZUAN_ASSETS.BondIcon,
        ImageColor3 = Color3.fromRGB(255, 255, 255),
        ScaleType = Enum.ScaleType.Fit,
        ZIndex = 22,
    }, centerRow)

    local bondLbl = TzuanUi.new("TextLabel", {
        LayoutOrder = 3,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 18),
        BackgroundTransparency = 1,
        Text = "+0",
        TextSize = 12,
        TextColor3 = theme.Gold,
        ZIndex = 22,
    }, centerRow)
    TzuanUi.applyFont(bondLbl, "Bold")

    local timeLbl = TzuanUi.new("TextLabel", {
        LayoutOrder = 4,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 18),
        BackgroundTransparency = 1,
        Text = "•  00:00:00",
        TextSize = 11,
        TextColor3 = Color3.fromRGB(178, 194, 222),
        ZIndex = 22,
    }, centerRow)
    TzuanUi.applyFont(timeLbl, "SemiBold")

    local expandWrap = TzuanUi.new("Frame", {
        Size = UDim2.fromOffset(26, 26),
        Position = UDim2.new(1, -34, 0.5, -13),
        BackgroundColor3 = theme.AccentA,
        BackgroundTransparency = 0.86,
        BorderSizePixel = 0,
        ZIndex = 22,
    }, pill)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(1, 0) }, expandWrap)
    local expandIcon = TzuanUi.makeIcon("maximize-2", 12, theme.AccentA, expandWrap, 23)

    return {
        pill = pill,
        scale = scale,
        halo = halo,
        strokeGrad = strokeGrad,
        miniAvatar = miniAvatar,
        miniTz = miniTz,
        bondLbl = bondLbl,
        timeLbl = timeLbl,
        expandWrap = expandWrap,
        expandIcon = expandIcon,
    }
end

-- ============================================================================
-- MAIN HUD CONTROLLER
-- ============================================================================

local function buildTzuanHud()
    TzuanUi.cleanupLegacyGuis({ "TzuanGUI" })

    local guiParent = TzuanUi.getGuiParent()
    local screenGui = TzuanUi.new("ScreenGui", {
        Name = "TzuanGUI",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = 999,
    }, guiParent)

    local rootContainer = TzuanUi.new("Frame", {
        Name = "Root",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
    }, screenGui)

    local webhookCfg = TzuanWebhook.loadConfig()
    local sessionStats = TzuanWebhook.loadSession(true)

    local state = {
        themeIdx = TzuanWebhook.resolveThemeIdx(webhookCfg.ThemeIdx),
        videoReady = false,
        splashReady = false,
        spriteReady = false,
        minimized = false,
        lastBonds = 0,
        lastSilver = 0,
        lastElapsed = 0,
        collectedCount = 0,
        maxBondsSeen = 0,
        stopIndex = 0,
        totalStops = 0,
        zCoord = 0,
        phase = "mounting",
        haloFlash = 0,
        sheenTimer = 0,
        spriteAcc = 0,
        spriteFrame = 0,
        discordLogoUri = nil,
        youtubeLogoUri = nil,
        conns = {},
    }

    local theme = TZUAN_THEMES[state.themeIdx]

    -- Outer Responsive Stage (holds viewport UIScale & smooth drag position)
    local cardStage = TzuanUi.new("Frame", {
        Name = "TzuanCardStage",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(500, 316),
        BackgroundTransparency = 1,
    }, rootContainer)
    local responsiveScale = TzuanUi.new("UIScale", { Scale = 1 }, cardStage)

    -- Inner Animated Card Root (holds spring intro/minimize UIScale + shadows + halo)
    local cardRoot = TzuanUi.new("Frame", {
        Name = "TzuanCardRoot",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Active = true,
    }, cardStage)
    local introScale = TzuanUi.new("UIScale", { Scale = 0.86 }, cardRoot)

    local function updateResponsiveScale()
        local cam = workspace.CurrentCamera
        if not cam then
            return
        end
        local vp = cam.ViewportSize
        if vp.X > 0 and vp.Y > 0 then
            local sx = (vp.X - 24) / 520
            local sy = (vp.Y - 24) / 340
            responsiveScale.Scale = math.clamp(math.min(sx, sy), 0.62, 1.12)
        end
    end
    updateResponsiveScale()
    pcall(function()
        if workspace.CurrentCamera then
            table.insert(state.conns, workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateResponsiveScale))
        end
    end)

    -- Layer 0A: Deep Black Elevation Shadow
    TzuanUi.new("ImageLabel", {
        Name = "ElevationShadow",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 8),
        Size = UDim2.new(1, 114, 1, 114),
        BackgroundTransparency = 1,
        Image = TZUAN_ASSETS.Shadow9Slice,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = TZUAN_ASSETS.ShadowSliceCenter,
        ImageColor3 = Color3.fromRGB(0, 0, 0),
        ImageTransparency = 0.26,
        ZIndex = 0,
    }, cardRoot)

    -- Layer 0B: Restrained Breathing Ambient Glow Halo
    local neonHalo = TzuanUi.new("ImageLabel", {
        Name = "NeonAuraHalo",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.new(1, 76, 1, 76),
        BackgroundTransparency = 1,
        Image = TZUAN_ASSETS.Shadow9Slice,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = TZUAN_ASSETS.ShadowSliceCenter,
        ImageColor3 = Color3.fromRGB(255, 255, 255),
        ImageTransparency = 0.64,
        ZIndex = 0,
    }, cardRoot)
    local haloGrad = TzuanUi.new("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.0, theme.AccentA),
            ColorSequenceKeypoint.new(0.5, theme.AccentB),
            ColorSequenceKeypoint.new(1.0, theme.AccentC),
        }),
    }, neonHalo)

    -- Layer 1: Clipping Glass Card Canvas
    local canvas = TzuanUi.new("Frame", {
        Name = "GlassCanvas",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = theme.Surface,
        BackgroundTransparency = 0.04,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ZIndex = 1,
    }, cardRoot)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(0, 18) }, canvas)

    -- Layer 2: Sleek 1.4px Refracted Glass Edge Border + Fine Inner Bevel
    local borderFrame = TzuanUi.new("Frame", {
        Name = "PrismaticBorder",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex = 15,
    }, cardRoot)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(0, 18) }, borderFrame)
    local mainStroke = TzuanUi.new("UIStroke", {
        Thickness = 1.45,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Color = Color3.fromRGB(255, 255, 255),
        Transparency = 0.22,
    }, borderFrame)
    local mainStrokeGrad = TzuanUi.new("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.0, theme.AccentA),
            ColorSequenceKeypoint.new(0.32, Color3.fromRGB(240, 248, 255)),
            ColorSequenceKeypoint.new(0.62, theme.AccentB),
            ColorSequenceKeypoint.new(1.0, theme.AccentA),
        }),
    }, mainStroke)

    local innerBevel = TzuanUi.new("Frame", {
        Name = "InnerGlassBevel",
        Size = UDim2.new(1, -2, 1, -2),
        Position = UDim2.fromOffset(1, 1),
        BackgroundTransparency = 1,
        ZIndex = 9,
    }, canvas)
    TzuanUi.new("UICorner", { CornerRadius = UDim.new(0, 17) }, innerBevel)
    TzuanUi.new("UIStroke", {
        Thickness = 1,
        Color = Color3.fromRGB(255, 255, 255),
        Transparency = 0.9,
    }, innerBevel)

    local bg = createBackgroundLayers(canvas, theme)

    -- Main Content Padding Frame (468 x 288 usable)
    local content = TzuanUi.new("Frame", {
        Name = "Content",
        Size = UDim2.new(1, -32, 1, -28),
        Position = UDim2.fromOffset(16, 14),
        BackgroundTransparency = 1,
        ZIndex = 10,
    }, canvas)

    local headerUi = createHeaderSection(content, theme)
    local teleUi = createTelemetrySection(content, theme)
    local statsUi = createStatsSection(content, theme)
    local footerUi = createFooterSection(content, theme)
    local islandUi = createDynamicIsland(rootContainer, theme)

    local function getLiveSnapshot()
        return {
            matchBonds = state.lastBonds,
            collectedCount = state.collectedCount,
            maxBondsSeen = state.maxBondsSeen,
            silver = state.lastSilver,
            matchCount = sessionStats.matches,
            elapsedSec = state.lastElapsed,
        }
    end

    local webhookUi
    local function refreshWebhookIndicators()
        local isReady = TzuanWebhook.isValidUrl(webhookCfg.Url)
        local activeMode = TzuanWebhook.resolveGameMode(webhookCfg.GameMode)
        local activeStops = TzuanWebhook.resolveFarmStops(activeMode, webhookCfg.FarmStops)
        footerUi.webhookDot.BackgroundColor3 = isReady and Color3.fromRGB(35, 209, 139) or Color3.fromRGB(108, 122, 148)
        if webhookUi and webhookUi.sessionInfoLbl then
            local statusTxt = isReady and "Auto-send active" or "Waiting for URL"
            webhookUi.sessionInfoLbl.Text = string.format(
                "Status: %s  •  %s (%d stops)  •  Match #%d",
                statusTxt,
                activeMode,
                activeStops,
                sessionStats.matches
            )
        end
        state.totalStops = activeStops
        if teleUi.routeLabel and teleUi.routeLabel.Parent then
            local pct = math.floor((activeStops > 0 and (math.min(state.stopIndex, activeStops) / activeStops * 100) or 0) + 0.5)
            teleUi.routeLabel.Text = string.format(
                "MATCH #%d  •  %02d/%02d (%d%%)",
                sessionStats.matches,
                state.stopIndex,
                activeStops,
                pct
            )
        end
    end

    webhookUi = createWebhookModal(canvas, theme, webhookCfg, {
        onConfigChanged = function(silent)
            TzuanWebhook.saveConfig(webhookCfg)
            refreshWebhookIndicators()
            if not silent then
                if webhookCfg.Url ~= "" and not TzuanWebhook.isValidUrl(webhookCfg.Url) then
                    showTzuanToast("Webhook Config", "Saved, but URL does not look like a Discord webhook.", "warn", 3.5)
                elseif TzuanWebhook.isValidUrl(webhookCfg.Url) then
                    showTzuanToast("Webhook Config", "Saved! Auto-send is now active.", "success", 2.6)
                else
                    showTzuanToast("Webhook Config", "Config saved cleanly.", "info", 2.4)
                end
            end
        end,
        onTestSend = function()
            TzuanWebhook.saveConfig(webhookCfg)
            refreshWebhookIndicators()
            showTzuanToast("Discord Webhook", "Sending test embed...", "info", 1.8)
            task.spawn(function()
                local okSend, info = TzuanWebhook.send(webhookCfg, getLiveSnapshot(), "Manual test from Tzuan Hub", true)
                if okSend then
                    showTzuanToast("Discord Webhook", "Test embed sent (" .. tostring(info) .. ")", "success", 3.2)
                else
                    showTzuanToast("Webhook Error", tostring(info), "warn", 4.2)
                end
            end)
        end,
    })
    for _, c in ipairs(webhookUi.conns) do
        table.insert(state.conns, c)
    end
    refreshWebhookIndicators()

    -- Apply Theme Smoothly across All Elements & Auto-Save to Disk
    local function applyTheme(idx, silent)
        idx = TzuanWebhook.resolveThemeIdx(idx)
        state.themeIdx = idx
        theme = TZUAN_THEMES[idx]
        webhookCfg.ThemeIdx = idx
        TzuanWebhook.saveConfig(webhookCfg)

        TweenService:Create(canvas, TweenInfo.new(0.32), { BackgroundColor3 = theme.Surface }):Play()
        TweenService:Create(bg.scrim, TweenInfo.new(0.32), { BackgroundColor3 = theme.Surface }):Play()
        TweenService:Create(teleUi.stripBg, TweenInfo.new(0.32), { BackgroundColor3 = theme.Card }):Play()
        TweenService:Create(teleUi.statusDot, TweenInfo.new(0.32), { BackgroundColor3 = theme.AccentA }):Play()
        TweenService:Create(teleUi.routeLabel, TweenInfo.new(0.32), { TextColor3 = theme.AccentA }):Play()
        TweenService:Create(headerUi.gameBadgeStroke, TweenInfo.new(0.32), { Color = theme.AccentA }):Play()
        TweenService:Create(footerUi.webhook.btn, TweenInfo.new(0.32), { BackgroundColor3 = theme.Card }):Play()
        TweenService:Create(footerUi.webhook.stroke, TweenInfo.new(0.32), { Color = theme.AccentA }):Play()
        TweenService:Create(footerUi.webhook.icon, TweenInfo.new(0.32), { ImageColor3 = theme.AccentA }):Play()
        TweenService:Create(islandUi.pill, TweenInfo.new(0.32), { BackgroundColor3 = theme.Surface }):Play()
        TweenService:Create(islandUi.halo, TweenInfo.new(0.32), { ImageColor3 = theme.AccentA }):Play()
        TweenService:Create(islandUi.expandWrap, TweenInfo.new(0.32), { BackgroundColor3 = theme.AccentA }):Play()
        TweenService:Create(islandUi.expandIcon, TweenInfo.new(0.32), { ImageColor3 = theme.AccentA }):Play()
        TweenService:Create(islandUi.miniTz, TweenInfo.new(0.32), { TextColor3 = theme.AccentA }):Play()

        for _, c in ipairs(statsUi.cards) do
            TweenService:Create(c, TweenInfo.new(0.32), { BackgroundColor3 = theme.Card }):Play()
        end
        TweenService:Create(statsUi.timeCard.topGlow, TweenInfo.new(0.32), { BackgroundColor3 = theme.AccentA }):Play()
        TweenService:Create(statsUi.timeCard.badge, TweenInfo.new(0.32), { BackgroundColor3 = theme.AccentA }):Play()
        TweenService:Create(statsUi.timeCard.icon, TweenInfo.new(0.32), { ImageColor3 = theme.AccentA }):Play()

        TweenService:Create(statsUi.silverCard.topGlow, TweenInfo.new(0.32), { BackgroundColor3 = theme.AccentB }):Play()
        TweenService:Create(statsUi.silverCard.badge, TweenInfo.new(0.32), { BackgroundColor3 = theme.AccentB }):Play()
        TweenService:Create(statsUi.silverCard.icon, TweenInfo.new(0.32), { ImageColor3 = theme.AccentB }):Play()

        mainStrokeGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.0, theme.AccentA),
            ColorSequenceKeypoint.new(0.32, Color3.fromRGB(240, 248, 255)),
            ColorSequenceKeypoint.new(0.62, theme.AccentB),
            ColorSequenceKeypoint.new(1.0, theme.AccentA),
        })
        haloGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.0, theme.AccentA),
            ColorSequenceKeypoint.new(0.5, theme.AccentB),
            ColorSequenceKeypoint.new(1.0, theme.AccentC),
        })
        headerUi.avatarGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.0, theme.AccentA),
            ColorSequenceKeypoint.new(0.5, theme.AccentB),
            ColorSequenceKeypoint.new(1.0, theme.AccentA),
        })
        bg.videoTintGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.0, theme.AccentA),
            ColorSequenceKeypoint.new(1.0, theme.AccentB),
        })
        bg.topRimGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.0, theme.AccentA),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
            ColorSequenceKeypoint.new(1.0, theme.AccentB),
        })
        teleUi.progressGrad.Color = haloGrad.Color
        statsUi.bondGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.0, theme.Gold),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 248, 208)),
            ColorSequenceKeypoint.new(1.0, theme.GoldDeep),
        })
        islandUi.strokeGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.0, theme.AccentA),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
            ColorSequenceKeypoint.new(1.0, theme.AccentB),
        })

        local orbColors = { theme.AccentA, theme.AccentB, theme.AccentC, theme.Gold }
        for i, orbObj in ipairs(bg.orbs) do
            TweenService:Create(orbObj.img, TweenInfo.new(0.45), { ImageColor3 = orbColors[i] or theme.AccentA }):Play()
        end
        for _, mp in ipairs(bg.ambientParticles) do
            mp.frame.BackgroundColor3 = (mp.tintSlot == 0) and theme.AccentA
                or ((mp.tintSlot == 1) and theme.AccentB or Color3.fromRGB(240, 246, 255))
        end

        webhookUi.applyTheme(theme)

        if not silent then
            showTzuanToast("Tzuan Theme", theme.Name, "info", 2.0)
        end
    end

    -- Bond Pickup Celebration
    local function triggerBondCelebration(delta)
        state.haloFlash = 1.0
        TweenService:Create(
            statsUi.bondCard.valScale,
            TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
            { Scale = 1.18 }
        ):Play()
        task.delay(0.15, function()
            if statsUi.bondCard.valScale and statsUi.bondCard.valScale.Parent then
                TweenService:Create(
                    statsUi.bondCard.valScale,
                    TweenInfo.new(0.26, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
                    { Scale = 1.0 }
                ):Play()
            end
        end)

        TweenService:Create(statsUi.bondCard.stroke, TweenInfo.new(0.12), { Transparency = 0.08, Thickness = 2.0 }):Play()
        task.delay(0.22, function()
            if statsUi.bondCard.stroke and statsUi.bondCard.stroke.Parent then
                TweenService:Create(statsUi.bondCard.stroke, TweenInfo.new(0.4), { Transparency = 0.56, Thickness = 1.25 }):Play()
            end
        end)

        local pop = TzuanUi.new("TextLabel", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.76, 0, 0.42, 0),
            Size = UDim2.fromOffset(44, 20),
            BackgroundTransparency = 1,
            Text = "+" .. tostring(delta),
            TextSize = 13,
            TextColor3 = theme.Gold,
            ZIndex = 19,
        }, statsUi.bondCard.card)
        TzuanUi.applyFont(pop, "ExtraBold")
        local popTw = TweenService:Create(
            pop,
            TweenInfo.new(0.7, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
            { Position = UDim2.new(0.76, 0, 0.08, 0), TextTransparency = 1 }
        )
        popTw.Completed:Connect(function()
            if pop and pop.Parent then
                pop:Destroy()
            end
        end)
        popTw:Play()

        for i, bp in ipairs(bg.burstParticles) do
            local angle = (i / #bg.burstParticles) * math.pi * 2 + (math.random() * 0.35)
            local speed = 0.16 + math.random() * 0.2
            bp.active = true
            bp.x = 0.5
            bp.y = 0.58
            bp.vx = math.cos(angle) * speed
            bp.vy = math.sin(angle) * speed * 1.1 - 0.09
            bp.life = 0
            bp.maxLife = 0.5 + math.random() * 0.22
            bp.frame.BackgroundColor3 = (i % 2 == 0) and theme.Gold or Color3.fromRGB(255, 250, 220)
            bp.frame.Visible = true
        end
    end

    -- Minimize / Expand Dynamic Island Transition
    local function setMinimized(minimized)
        if state.minimized == minimized then
            return
        end
        state.minimized = minimized
        if minimized then
            webhookUi.overlay.Visible = false
            local hideTw = TweenService:Create(
                introScale,
                TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.In),
                { Scale = 0.74 }
            )
            hideTw.Completed:Connect(function()
                if state.minimized then
                    cardStage.Visible = false
                end
            end)
            hideTw:Play()

            islandUi.pill.Visible = true
            islandUi.scale.Scale = 0.74
            TweenService:Create(
                islandUi.scale,
                TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
                { Scale = 1.0 }
            ):Play()
        else
            local pillOut = TweenService:Create(
                islandUi.scale,
                TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.In),
                { Scale = 0.72 }
            )
            pillOut.Completed:Connect(function()
                if not state.minimized then
                    islandUi.pill.Visible = false
                end
            end)
            pillOut:Play()

            cardStage.Visible = true
            introScale.Scale = 0.82
            TweenService:Create(
                introScale,
                TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
                { Scale = 1.0 }
            ):Play()
        end
    end

    -- Helper for Compact Copy Buttons (Discord & YouTube)
    local hasClipboard = type(setclipboard) == "function"
    local function bindCopyButton(slot, defaultText, fallbackIcon, customUriGetter, url, toastTitle)
        local token = 0
        slot.btn.MouseButton1Click:Connect(function()
            TzuanUi.spawnRipple(slot.btn, Color3.fromRGB(255, 255, 255))
            token = token + 1
            local myToken = token

            if hasClipboard then
                pcall(setclipboard, url)
                slot.label.Text = "Copied!"
                TzuanUi.setIcon(slot.icon, "check")
                TweenService:Create(slot.stroke, TweenInfo.new(0.16), { Color = Color3.fromRGB(35, 209, 139) }):Play()
                showTzuanToast(toastTitle, "Copied link: " .. url, "success", 2.8)
            else
                warn("[Tzuan] setclipboard not supported")
                slot.label.Text = "No Clip"
                showTzuanToast(toastTitle, url, "warn", 4.0)
            end

            task.delay(2.0, function()
                if token == myToken and slot.btn and slot.btn.Parent then
                    slot.label.Text = defaultText
                    local uri = customUriGetter()
                    if uri then
                        TzuanUi.setFullImage(slot.icon, uri)
                    else
                        TzuanUi.setIcon(slot.icon, fallbackIcon)
                    end
                    TweenService:Create(slot.stroke, TweenInfo.new(0.2), { Color = slot.defaultStroke }):Play()
                end
            end)
        end)
    end

    bindCopyButton(
        footerUi.discord,
        "Discord",
        "message-circle",
        function() return state.discordLogoUri end,
        TZUAN_CONFIG.DiscordUrl,
        "Tzuan Discord"
    )
    bindCopyButton(
        footerUi.youtube,
        "YouTube",
        "youtube",
        function() return state.youtubeLogoUri end,
        TZUAN_CONFIG.YouTubeUrl,
        "Tzuan YouTube"
    )

    -- Wire Webhook Modal + Header Buttons
    footerUi.webhook.btn.MouseButton1Click:Connect(function()
        TzuanUi.spawnRipple(footerUi.webhook.btn, theme.AccentA)
        refreshWebhookIndicators()
        webhookUi.setOpen(not webhookUi.overlay.Visible)
    end)

    headerUi.themeBtn.MouseButton1Click:Connect(function()
        TzuanUi.spawnRipple(headerUi.themeBtn, theme.AccentA)
        applyTheme((state.themeIdx % #TZUAN_THEMES) + 1, false)
    end)

    headerUi.minBtn.MouseButton1Click:Connect(function()
        TzuanUi.spawnRipple(headerUi.minBtn, Color3.fromRGB(255, 255, 255))
        setMinimized(true)
    end)

    -- Smooth PC Mouse + Mobile Touch Dragging
    for _, c in ipairs(TzuanUi.enableSmoothDrag(headerUi.dragHandle, cardStage)) do
        table.insert(state.conns, c)
    end
    for _, c in ipairs(TzuanUi.enableSmoothDrag(islandUi.pill, islandUi.pill, function()
        setMinimized(false)
    end)) do
        table.insert(state.conns, c)
    end

    table.insert(state.conns, UserInputService.InputBegan:Connect(function(input, gp)
        if not gp and input.KeyCode == Enum.KeyCode.RightShift then
            setMinimized(not state.minimized)
        end
    end))

    -- Async External Media & Live Discord Community Presence Fetchers (0ms UI block)
    task.spawn(function()
        -- 1. Live Discord Server Online / Offline Member Counts
        local counts = TzuanMedia.fetchDiscordCounts()
        if counts and screenGui.Parent then
            headerUi.onlineCountLbl.Text = formatNumber(counts.online)
            headerUi.offlineCountLbl.Text = formatNumber(counts.offline)
        end
    end)

    task.spawn(function()
        -- 2. Official Tzuan | Community Server Icon
        local iconUri = TzuanMedia.loadCustomAsset(TZUAN_CONFIG.IconUrl, "png", "image")
        if iconUri and screenGui.Parent then
            headerUi.avatarImage.Image = iconUri
            islandUi.miniAvatar.Image = iconUri
            TweenService:Create(headerUi.avatarImage, TweenInfo.new(0.4), { ImageTransparency = 0 }):Play()
            TweenService:Create(headerUi.avatarFallback, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
            TweenService:Create(islandUi.miniAvatar, TweenInfo.new(0.4), { ImageTransparency = 0 }):Play()
            islandUi.miniTz.Visible = false
        end
    end)

    task.spawn(function()
        -- 3. Crisp Brand Mark PNGs for Discord & YouTube Buttons
        local dUri = TzuanMedia.loadCustomAsset(TZUAN_CONFIG.DiscordLogoUrl, "png", "image")
        if dUri and screenGui.Parent then
            state.discordLogoUri = dUri
            if footerUi.discord.label.Text == "Discord" then
                TzuanUi.setFullImage(footerUi.discord.icon, dUri)
            end
        end
        local yUri = TzuanMedia.loadCustomAsset(TZUAN_CONFIG.YouTubeLogoUrl, "png", "image")
        if yUri and screenGui.Parent then
            state.youtubeLogoUri = yUri
            if footerUi.youtube.label.Text == "YouTube" then
                TzuanUi.setFullImage(footerUi.youtube.icon, yUri)
            end
        end
    end)

    task.spawn(function()
        -- 4. Official Tzuan | Community Splash Art (Ken-Burns fallback under always-on Aurora)
        local splashUri = TzuanMedia.loadCustomAsset(TZUAN_CONFIG.SplashUrl, "png", "image")
        if splashUri and screenGui.Parent then
            bg.splashImage.Image = splashUri
            state.splashReady = true
            if not state.videoReady and not state.spriteReady then
                TweenService:Create(bg.splashImage, TweenInfo.new(0.55), { ImageTransparency = 0.44 }):Play()
            end
        end
    end)

    task.spawn(function()
        -- 5. Optional External Spritesheet Flipbook
        local sp = TZUAN_CONFIG.SpriteSheet
        if type(sp) == "table" and type(sp.Url) == "string" then
            local spUri = TzuanMedia.loadCustomAsset(sp.Url, "png", "image")
            if spUri and screenGui.Parent then
                bg.spriteImage.Image = spUri
                bg.spriteImage.ImageRectSize = sp.FrameSize or Vector2.new(256, 256)
                bg.spriteImage.Visible = true
                state.spriteReady = true
                TweenService:Create(bg.spriteImage, TweenInfo.new(0.45), { ImageTransparency = 0.42 }):Play()
                TweenService:Create(bg.splashImage, TweenInfo.new(0.35), { ImageTransparency = 1 }):Play()
            end
        end
    end)

    task.spawn(function()
        -- 6. External VP8 WebM Cosmic Background Video (blended under always-on Aurora)
        local videoUri = TzuanMedia.loadCustomAsset(TZUAN_CONFIG.VideoUrl, "webm", "webm")
        if videoUri and screenGui.Parent then
            local okSet = pcall(function()
                bg.videoFrame.Video = videoUri
                bg.videoFrame.Looped = true
                bg.videoFrame.Volume = 0
                bg.videoFrame.Playing = true
            end)
            if okSet then
                local deadline = os.clock() + 5.0
                while screenGui.Parent and os.clock() < deadline do
                    local loaded = false
                    pcall(function()
                        loaded = bg.videoFrame.IsLoaded or (bg.videoFrame.TimeLength and bg.videoFrame.TimeLength > 0)
                    end)
                    if loaded then
                        state.videoReady = true
                        if not state.spriteReady then
                            bg.videoFrame.Visible = true
                            TweenService:Create(bg.splashImage, TweenInfo.new(0.4), { ImageTransparency = 1 }):Play()
                            TweenService:Create(bg.scrim, TweenInfo.new(0.4), { BackgroundTransparency = 0.28 }):Play()
                        end
                        break
                    end
                    task.wait(0.15)
                end
            end
        end
    end)

    -- 60 FPS Animation Loop (Always-On Aurora + Borders + Motes + Shimmer + Burst Physics)
    local animStart = os.clock()
    table.insert(state.conns, RunService.RenderStepped:Connect(function(dt)
        if not screenGui.Parent then
            return
        end
        local clampedDt = math.min(dt, 0.05)
        local t = os.clock() - animStart

        -- Rotating subtle glass border refraction
        local rot = (t * 36) % 360
        mainStrokeGrad.Rotation = rot
        haloGrad.Rotation = (360 - (t * 22) % 360)
        headerUi.avatarGrad.Rotation = (t * 64) % 360
        islandUi.strokeGrad.Rotation = rot
        statsUi.bondGrad.Offset = Vector2.new(math.sin(t * 1.5) * 0.25, 0)

        -- Halo breath + gold pickup flash
        if state.haloFlash > 0 then
            state.haloFlash = math.max(0, state.haloFlash - clampedDt * 2.2)
        end
        local baseHaloAlpha = 0.64 + math.sin(t * 1.8) * 0.08
        neonHalo.ImageTransparency = math.clamp(baseHaloAlpha - state.haloFlash * 0.3, 0.24, 0.8)

        -- Subtle radar pulse on avatar online dot
        local radarCycle = (t * 0.75) % 1
        local rSz = 8 + radarCycle * 10
        headerUi.radarRing.Size = UDim2.fromOffset(rSz, rSz)
        headerUi.radarRing.BackgroundTransparency = 0.35 + radarCycle * 0.65

        if not state.minimized then
            -- Status dot pulse
            teleUi.statusDot.BackgroundTransparency = 0.1 + (math.sin(t * 4.2) * 0.5 + 0.5) * 0.45

            -- Progress bar moving reflection wave
            local waveX = ((t * 0.5) % 1.6) - 0.3
            teleUi.progressWave.Position = UDim2.fromScale(waveX, 0.5)

            -- Periodic subtle glass sheen sweep
            state.sheenTimer = state.sheenTimer + clampedDt
            if state.sheenTimer >= 5.4 then
                state.sheenTimer = 0
                bg.sheen.Position = UDim2.fromScale(-0.35, 0.5)
                TweenService:Create(
                    bg.sheen,
                    TweenInfo.new(0.95, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
                    { Position = UDim2.fromScale(1.35, 0.5) }
                ):Play()
            end

            -- Always-on flowing Aurora orbs
            for _, orbObj in ipairs(bg.orbs) do
                local s = orbObj.spec
                local x = s.cx + math.sin(t * s.speedX + s.phase) * s.rx
                local y = s.cy + math.cos(t * s.speedY + s.phase) * s.ry
                orbObj.img.Position = UDim2.fromScale(x, y)
            end

            -- Ken-Burns slow living artwork drift when splash is active
            if state.splashReady and not state.videoReady and not state.spriteReady then
                local zoom = 1.12 + math.sin(t * 0.32) * 0.04
                bg.splashImage.Size = UDim2.fromScale(zoom, zoom)
                bg.splashImage.Position = UDim2.fromScale(0.5 + math.sin(t * 0.22) * 0.022, 0.5 + math.cos(t * 0.17) * 0.018)
            end

            -- Optional Spritesheet Flipbook Playback
            if state.spriteReady and type(TZUAN_CONFIG.SpriteSheet) == "table" then
                local sp = TZUAN_CONFIG.SpriteSheet
                local fps = sp.FPS or 20
                state.spriteAcc = state.spriteAcc + clampedDt
                if state.spriteAcc >= (1 / fps) then
                    state.spriteAcc = state.spriteAcc - (1 / fps)
                    local cols = math.max(1, sp.Columns or 4)
                    local total = math.max(1, sp.Frames or (cols * (sp.Rows or 4)))
                    state.spriteFrame = (state.spriteFrame + 1) % total
                    local fSize = sp.FrameSize or Vector2.new(256, 256)
                    local col = state.spriteFrame % cols
                    local row = math.floor(state.spriteFrame / cols)
                    bg.spriteImage.ImageRectOffset = Vector2.new(col * fSize.X, row * fSize.Y)
                end
            end

            -- Always-on subtle rising ambient motes
            for _, mp in ipairs(bg.ambientParticles) do
                mp.y = mp.y - mp.speed * clampedDt
                if mp.y < -0.05 then
                    mp.y = 1.05
                end
                local x = mp.baseX + math.sin(t * mp.freq + mp.phase) * mp.sway
                mp.frame.Position = UDim2.fromScale(x, mp.y)
                local fadeEdge = 1.0
                if mp.y < 0.15 then
                    fadeEdge = mp.y / 0.15
                elseif mp.y > 0.85 then
                    fadeEdge = (1.0 - mp.y) / 0.15
                end
                local twinkle = 0.55 + math.sin(t * 2.6 + mp.phase) * 0.3
                mp.frame.BackgroundTransparency = math.clamp(1.0 - (0.58 * fadeEdge * twinkle), 0.3, 0.98)
            end

            -- Bond pickup burst particles
            for _, bp in ipairs(bg.burstParticles) do
                if bp.active then
                    bp.life = bp.life + clampedDt
                    if bp.life >= bp.maxLife then
                        bp.active = false
                        bp.frame.Visible = false
                    else
                        bp.x = bp.x + bp.vx * clampedDt
                        bp.y = bp.y + bp.vy * clampedDt
                        bp.vy = bp.vy + 0.34 * clampedDt
                        local p = bp.life / bp.maxLife
                        bp.frame.Position = UDim2.fromScale(bp.x, bp.y)
                        bp.frame.BackgroundTransparency = p
                    end
                end
            end
        end
    end))

    screenGui.Destroying:Connect(function()
        for _, c in ipairs(state.conns) do
            pcall(function()
                c:Disconnect()
            end)
        end
    end)

    -- Smooth Entrance
    TweenService:Create(
        introScale,
        TweenInfo.new(0.48, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
        { Scale = 1.0 }
    ):Play()
    task.delay(0.18, function()
        if bg.sheen and bg.sheen.Parent then
            TweenService:Create(
                bg.sheen,
                TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
                { Position = UDim2.fromScale(1.35, 0.5) }
            ):Play()
        end
    end)

    -- Public HUD Controller API
    local api = { ScreenGui = screenGui }

    function api.setStatus(text)
        if teleUi.statusLabel and teleUi.statusLabel.Parent then
            teleUi.statusLabel.Text = tostring(text)
        end
    end

    function api.updateTelemetry(patch)
        if type(patch) ~= "table" then
            return
        end
        if patch.stopIndex ~= nil then state.stopIndex = patch.stopIndex end
        if patch.totalStops ~= nil then state.totalStops = patch.totalStops end
        if patch.zCoord ~= nil then state.zCoord = patch.zCoord end
        if patch.collectedCount ~= nil then state.collectedCount = patch.collectedCount end
        if patch.maxBondsSeen ~= nil then state.maxBondsSeen = patch.maxBondsSeen end
        if patch.phase ~= nil then state.phase = patch.phase end

        local ratio = 0.03
        local pct = 0
        if state.totalStops > 0 then
            ratio = math.clamp(state.stopIndex / state.totalStops, 0.03, 1.0)
            pct = math.floor((state.stopIndex / state.totalStops * 100) + 0.5)
        end
        if teleUi.routeLabel and teleUi.routeLabel.Parent then
            teleUi.routeLabel.Text = string.format(
                "MATCH #%d  •  %02d/%02d (%d%%)",
                sessionStats.matches,
                state.stopIndex,
                state.totalStops,
                pct
            )
        end
        if teleUi.progressFill and teleUi.progressFill.Parent then
            TweenService:Create(
                teleUi.progressFill,
                TweenInfo.new(0.42, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
                { Size = UDim2.fromScale(ratio, 1) }
            ):Play()
        end
        if statsUi.bondCard.sub and statsUi.bondCard.sub.Parent then
            statsUi.bondCard.sub.Text = string.format("Map: %d / %d", state.collectedCount, state.maxBondsSeen)
        end
    end

    function api.updateMetrics(elapsedSec, bonds, silver, hpPct)
        state.lastElapsed = elapsedSec
        state.lastSilver = silver

        local timeStr = formatTime(elapsedSec)
        statsUi.timeCard.val.Text = timeStr

        local mins = math.max(elapsedSec / 60, 0.05)
        local pace = bonds / mins
        statsUi.timeCard.sub.Text = string.format("Rate: %.1f / min", pace)

        if bonds > state.lastBonds then
            local delta = bonds - state.lastBonds
            state.lastBonds = bonds
            triggerBondCelebration(delta)
        end
        statsUi.bondCard.val.Text = "+" .. formatNumber(bonds)
        statsUi.silverCard.val.Text = formatNumber(silver)

        local clampedHp = math.clamp(math.floor(hpPct + 0.5), 0, 100)
        statsUi.hpLabel.Text = string.format("HP %d%%", clampedHp)
        statsUi.hpFill.Size = UDim2.fromScale(clampedHp / 100, 1)
        local hpColor = Color3.fromRGB(52, 232, 162)
        if clampedHp <= 35 then
            hpColor = Color3.fromRGB(255, 82, 108)
        elseif clampedHp <= 68 then
            hpColor = Color3.fromRGB(255, 198, 72)
        end
        statsUi.hpFill.BackgroundColor3 = hpColor
        statsUi.hpLabel.TextColor3 = hpColor

        islandUi.bondLbl.Text = "+" .. formatNumber(bonds)
        islandUi.timeLbl.Text = "•  " .. timeStr
    end

    function api.getFarmSettings()
        local mode = TzuanWebhook.resolveGameMode(webhookCfg.GameMode)
        local stops = TzuanWebhook.resolveFarmStops(mode, webhookCfg.FarmStops)
        return mode, stops
    end

    function api.onMatchEnd(reason)
        TzuanWebhook.saveSession(sessionStats)
        if TzuanWebhook.isValidUrl(webhookCfg.Url) then
            local okSend, info = TzuanWebhook.send(webhookCfg, getLiveSnapshot(), reason, false)
            if okSend then
                print("[Tzuan] Webhook delivered (" .. tostring(info) .. ")")
            else
                warn("[Tzuan] Webhook delivery failed: " .. tostring(info))
            end
        end
    end

    return api
end

local function startGuiAndFarm()
    disableStreamingPause()
    getCharacterAndRoot()

    local playerGui = LocalPlayer:WaitForChild("PlayerGui")
    playerGui:WaitForChild("BondGui", 10)

    local totalBondsEarned = 0
    local lastGuiBonds = nil

    local function getBondsCollected()
        local bondGui = playerGui:FindFirstChild("BondGui")
        local bondInfo = bondGui and bondGui:FindFirstChild("BondInfo")
        local bondCount = bondInfo and bondInfo:FindFirstChild("BondCount")
        local cur = (bondCount and tonumber(bondCount.Text)) or 0
        if lastGuiBonds == nil then
            lastGuiBonds = cur
        elseif cur > lastGuiBonds then
            totalBondsEarned = totalBondsEarned + (cur - lastGuiBonds)
            lastGuiBonds = cur
        elseif cur < lastGuiBonds then
            lastGuiBonds = cur
        end
        return totalBondsEarned
    end

    local function getSilverCount()
        local silverGui = playerGui:FindFirstChild("GraveSilverGui")
        local silverInfo = silverGui and silverGui:FindFirstChild("GraveSilverInfo")
        local silverCount = silverInfo and silverInfo:FindFirstChild("GraveSilverCount")
        return (silverCount and tonumber(silverCount.Text)) or 0
    end

    local function getPlayerHpPercent()
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum and hum.MaxHealth and hum.MaxHealth > 0 then
            return (hum.Health / hum.MaxHealth) * 100
        end
        return 100
    end

    local hud = buildTzuanHud()
    local startTick = tick()

    task.spawn(function()
        while hud.ScreenGui and hud.ScreenGui.Parent do
            local elapsed = tick() - startTick
            hud.updateMetrics(elapsed, getBondsCollected(), getSilverCount(), getPlayerHpPercent())
            task.wait(0.1)
        end
    end)

    hud.setStatus("Mounting horse...")
    task.spawn(function()
        runInGameFarm(hud.setStatus, getBondsCollected, hud.updateTelemetry, hud.onMatchEnd, hud.getFarmSettings)
    end)
end

-- Main execution routing
if isAutoExec() then
    queueAutoExec()
end

if game.PlaceId == INGAME_PLACE_ID and hasCowboyClass() then
    startGuiAndFarm()
elseif game.PlaceId == LOBBY_PLACE_ID and hasCowboyClass() then
    local lobbyCfg = TzuanWebhook.loadConfig()
    local selectedMode = TzuanWebhook.resolveGameMode(lobbyCfg.GameMode)
    PlayRequest:FireServer(3, {
        kind = "play",
        mode = selectedMode,
        queue = "Solo",
    })
elseif not hasCowboyClass() then
    showTzuanToast(TZUAN_CONFIG.HubName, "Cowboy Class is required to run Auto Bond Farm!", "warn", 5.5)
end
