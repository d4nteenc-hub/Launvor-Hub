local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()

local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Stats = game:GetService("Stats")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local GuiService = game:GetService("GuiService")
local VirtualUser = game:GetService("VirtualUser")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer

local Logo = "rbxthumb://type=Asset&id=128153740983795&w=420&h=420"
local InviteLink = "https://discord.gg/sBB7SfvwFK"
local ScriptUrl = "https://raw.githubusercontent.com/d4nteenc-hub/Launvor-Hub/refs/heads/main/LaunvorHub.lua"

local queueTeleport = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport)

local alive = true
local busy = false
local tried = {}

local configName = "default"
local antiAfk = true
local autoRejoin = false
local rejoining = false
local autoExecute = getgenv ~= nil and getgenv().LaunvorAutoExec == true
local autoExecuteQueued = false

local fpsBoost = false
local fpsOriginal = setmetatable({}, { __mode = "k" })
local fpsWorld = {}

local walkSpeedValue, jumpPowerValue, fovValue, brightnessValue = 24, 60, 90, 3
local infiniteJump, noclip, instantInteract = false, false, false
local overrideActive, overrideSaved = {}, {}
local noclipParts, promptSaved = {}, {}

local connections = {}
local fpsConnection, blackScreenGui, autoScale

local isDoorsLobby = game.PlaceId == 6516141723

local doorsElevator = { Destination = "Hotel", MaxPlayers = "1", FriendsOnly = false }

local doorsDestinations = {
    Hotel = "Hotel",
    Mines = "Mines",
    Rooms = "Rooms",
    Backdoor = "Backdoor",
    Outdoors = "Garden",
}

local Window, ConfigManager
local DiscordParagraph, GameInfoParagraph, ServerInfoParagraph
local ConfigNameInput, ConfigListDropdown, AutoLoadToggle

local function notify(content, icon)
    WindUI:Notify({
        Title = "LaunvorHub",
        Content = content,
        Icon = icon or "lucide:check",
        Duration = 3,
    })
end

local function discordButton()
    if setclipboard then
        setclipboard(InviteLink)
        notify("Discord link copied, paste it in your browser", "lucide:copy")
    else
        notify(InviteLink, "lucide:link")
    end
end

local function galleryHide()
    pcall(function()
        if not isfolder("WindUI") then
            makefolder("WindUI")
        end
        writefile("WindUI/.nomedia", "")
    end)
end

local function discordParagraphLoad()
    pcall(function()
        local api = "https://discord.com/api/v10/invites/" .. InviteLink:match("[^/]+$")
        local guild = HttpService:JSONDecode(game:HttpGet(api)).guild
        if not alive then
            return
        end

        DiscordParagraph:SetTitle(guild.name)

        if guild.banner then
            local banner = "https://cdn.discordapp.com/banners/" .. guild.id .. "/" .. guild.banner .. ".png?size=1024"
            DiscordParagraph:SetThumbnail(banner, 150)
        end
    end)
end

local function gameInfoParagraphLoad()
    local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, game.PlaceId)
    if not alive then
        return
    end

    GameInfoParagraph:SetTitle(ok and info.Name or "Couldn't load game name")

    if ok then
        GameInfoParagraph:SetDesc("by " .. info.Creator.Name)
    end

    local found, url = pcall(function()
        local api = "https://thumbnails.roblox.com/v1/games/multiget/thumbnails?universeIds="
            .. game.GameId
            .. "&countPerUniverse=1&defaults=true&size=768x432&format=Png"
        local thumbnail = HttpService:JSONDecode(game:HttpGet(api)).data[1].thumbnails[1]
        return "rbxthumb://type=Asset&id=" .. thumbnail.targetId .. "&w=420&h=420"
    end)
    local fallback = "rbxthumb://type=GameIcon&id=" .. game.GameId .. "&w=150&h=150"

    GameInfoParagraph:SetThumbnail(found and url or fallback, 150)
end

local function serverInfoParagraphLoop()
    while alive do
        local ok, ping = pcall(function()
            return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
        end)
        local seconds = math.floor(workspace.DistributedGameTime)

        local players = "Players: " .. #Players:GetPlayers() .. "/" .. Players.MaxPlayers
        local latency = "Ping: " .. (ok and (math.floor(ping) .. " ms") or "-")
        local age = "Server age: "
            .. string.format("%02d:%02d:%02d", seconds // 3600, seconds // 60 % 60, seconds % 60)

        ServerInfoParagraph:SetDesc(players .. "\n" .. latency .. "\n" .. age)
        task.wait(1)
    end
end

local function serverFetch()
    local url = "https://games.roblox.com/v1/games/"
        .. game.PlaceId
        .. "/servers/Public?sortOrder=Asc&excludeFullGames=true&limit=100"
    local list = {}

    for _, server in ipairs(HttpService:JSONDecode(game:HttpGet(url)).data) do
        local playing = server.playing
        local available = playing and playing > 0 and playing < server.maxPlayers

        if available and server.id ~= game.JobId and not tried[server.id] then
            table.insert(list, server)
        end
    end

    if #list == 0 and next(tried) then
        tried = {}
        return serverFetch()
    end

    return list
end

local function serverJoin(quietest)
    if busy then
        return
    end
    busy = true

    local ok, list = pcall(serverFetch)

    if not ok then
        notify("Failed to get the server list, try again in a moment", "lucide:x")
    elseif #list == 0 then
        notify("No other server available to join", "lucide:x")
    else
        local target = list[quietest and 1 or math.random(#list)]
        tried[target.id] = true
        notify("Joining server with " .. target.playing .. "/" .. target.maxPlayers .. " players")

        local joined = pcall(
            TeleportService.TeleportToPlaceInstance,
            TeleportService,
            game.PlaceId,
            target.id,
            LocalPlayer
        )
        if not joined then
            notify("Teleport failed", "lucide:x")
        end
    end

    busy = false
end

local function serverTeleportFailed(player, _, message)
    if player == LocalPlayer then
        notify("Teleport failed: " .. tostring(message), "lucide:x")
    end
end

local function quietServerButton()
    serverJoin(true)
end

local function serverHopButton()
    serverJoin(false)
end

local function rejoinServerButton()
    local ok = pcall(function()
        if #Players:GetPlayers() <= 1 then
            TeleportService:Teleport(game.PlaceId, LocalPlayer)
        else
            TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
        end
    end)

    if not ok then
        notify("Failed to rejoin", "lucide:x")
    end
end

local function copyJobIdButton()
    if setclipboard then
        setclipboard(game.JobId)
        notify("Job ID copied")
    else
        notify("Your executor doesn't support clipboard", "lucide:x")
    end
end

local function antiAfkIdled()
    if antiAfk then
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end
end

local function antiAfkToggle(state)
    antiAfk = state
end

local function autoRejoinError()
    if not autoRejoin or rejoining or GuiService:GetErrorMessage() == "" then
        return
    end

    local ok, code = pcall(GuiService.GetErrorCode, GuiService)
    if ok and code.Value >= 768 then
        return
    end

    rejoining = true

    while autoRejoin and alive do
        pcall(TeleportService.Teleport, TeleportService, game.PlaceId, LocalPlayer)
        task.wait(5)
    end

    rejoining = false
end

local function autoRejoinToggle(state)
    autoRejoin = state
end

local function autoExecuteTeleport()
    if not autoExecute or autoExecuteQueued or not queueTeleport or ScriptUrl == "" then
        return
    end
    autoExecuteQueued = true

    queueTeleport(
        "if not game:IsLoaded() then game.Loaded:Wait() end; "
            .. "if getgenv then getgenv().LaunvorAutoExec = true end; "
            .. "loadstring(game:HttpGet(" .. string.format("%q", ScriptUrl) .. "))()"
    )
end

local function autoExecuteToggle(state)
    autoExecute = state

    if getgenv then
        getgenv().LaunvorAutoExec = state
    end

    if state and not queueTeleport then
        notify("Your executor doesn't support auto execute", "lucide:x")
    elseif state and ScriptUrl == "" then
        notify("Fill ScriptUrl in the script first", "lucide:x")
    end
end

local function fpsBoostSet(object, property, value)
    fpsOriginal[object] = { property, object[property] }
    object[property] = value
end

local function fpsBoostApply(object)
    local isEffect = object:IsA("ParticleEmitter")
        or object:IsA("Trail")
        or object:IsA("Beam")
        or object:IsA("Fire")
        or object:IsA("Smoke")
        or object:IsA("Sparkles")
        or object:IsA("PostEffect")

    if isEffect then
        if object.Enabled then
            fpsBoostSet(object, "Enabled", false)
        end
    elseif object:IsA("BasePart") and object.CastShadow then
        fpsBoostSet(object, "CastShadow", false)
    end
end

local function fpsBoostWorld(object, property, value)
    table.insert(fpsWorld, { object, property, object[property] })
    object[property] = value
end

local function fpsBoostRestore()
    if fpsConnection then
        fpsConnection:Disconnect()
        fpsConnection = nil
    end

    for object, saved in pairs(fpsOriginal) do
        pcall(function()
            object[saved[1]] = saved[2]
        end)
    end

    for _, saved in ipairs(fpsWorld) do
        pcall(function()
            saved[1][saved[2]] = saved[3]
        end)
    end

    table.clear(fpsOriginal)
    table.clear(fpsWorld)
end

local function fpsBoostAdded(object)
    task.defer(pcall, fpsBoostApply, object)
end

local function fpsBoostToggle(state)
    if state == fpsBoost then
        return
    end
    fpsBoost = state

    if not state then
        return fpsBoostRestore()
    end

    local terrain = workspace.Terrain

    pcall(fpsBoostWorld, Lighting, "GlobalShadows", false)
    pcall(fpsBoostWorld, terrain, "WaterWaveSize", 0)
    pcall(fpsBoostWorld, terrain, "WaterWaveSpeed", 0)
    pcall(fpsBoostWorld, terrain, "WaterReflectance", 0)

    for _, root in ipairs({ workspace, Lighting }) do
        for _, object in ipairs(root:GetDescendants()) do
            pcall(fpsBoostApply, object)
        end
    end

    fpsConnection = workspace.DescendantAdded:Connect(fpsBoostAdded)
end

local function blackScreenToggle(state)
    if blackScreenGui then
        blackScreenGui:Destroy()
        blackScreenGui = nil
    end

    if state then
        blackScreenGui = Instance.new("ScreenGui")
        blackScreenGui.Name = "LaunvorBlackScreen"
        blackScreenGui.IgnoreGuiInset = true
        blackScreenGui.ResetOnSpawn = false
        blackScreenGui.DisplayOrder = -100000

        pcall(function()
            blackScreenGui.ScreenInsets = Enum.ScreenInsets.None
        end)

        local frame = Instance.new("Frame")
        frame.Size = UDim2.fromScale(1, 1)
        frame.BackgroundColor3 = Color3.new(0, 0, 0)
        frame.BorderSizePixel = 0
        frame.Parent = blackScreenGui

        blackScreenGui.Parent = WindUI.ScreenGui.Parent
    end

    pcall(function()
        RunService:Set3dRenderingEnabled(not state)
    end)
end

local function themeDropdown(value)
    WindUI:SetTheme(value)
end

local function uiSizeDropdown(value)
    local percent = tonumber(string.match(value, "%d+"))
    Window:SetUIScale(percent and percent / 100 or autoScale)
end

local function transparentToggle(state)
    Window:ToggleTransparency(state)
end

local function toggleKeyKeybind()
    Window:Toggle()
end

local function configCleanName(value)
    return (string.gsub(value, "[^%w_%- ]", ""))
end

local function configGetName()
    local name = configCleanName(configName)

    if name == "" then
        notify("Enter a config name first", "lucide:x")
        return nil
    end

    return name
end

local function configRead(name)
    local ok, data = pcall(function()
        return HttpService:JSONDecode(readfile(ConfigManager.Path .. name .. ".json"))
    end)

    return ok and data or nil
end

local function autoLoadIsOn(name)
    local data = configRead(name)
    return data ~= nil and data.__autoload == true
end

local function autoLoadWrite(name, state)
    local data = configRead(name)

    if data then
        data.__autoload = state
        writefile(ConfigManager.Path .. name .. ".json", HttpService:JSONEncode(data))
    end
end

local function configRefreshList(selected)
    ConfigListDropdown:Refresh(ConfigManager:AllConfigs())
    ConfigListDropdown:Select(selected)
end

local function configNameInput(value)
    configName = value

    if AutoLoadToggle then
        AutoLoadToggle:Set(autoLoadIsOn(configCleanName(value)), false)
    end
end

local function configListDropdown(value)
    if value then
        ConfigNameInput:Set(value)
    end
end

local function saveConfigButton()
    local name = configGetName()
    if not name then
        return
    end

    local ok = pcall(function()
        ConfigManager:Config(name):Save()
    end)

    if ok then
        configRefreshList(name)
        notify("Config '" .. name .. "' saved")
    else
        notify("Failed to save config", "lucide:x")
    end
end

local function loadConfigButton()
    local name = configGetName()
    if not name then
        return
    end

    if ConfigManager:Config(name):Load() then
        notify("Config '" .. name .. "' loaded")
    else
        notify("Couldn't load config '" .. name .. "'", "lucide:x")
    end
end

local function autoLoadToggle(state)
    local name = configGetName()
    if not name then
        return AutoLoadToggle:Set(false, false)
    end

    local ok = pcall(function()
        if not configRead(name) then
            ConfigManager:Config(name):Save()
        end

        if state then
            for _, other in ipairs(ConfigManager:AllConfigs()) do
                if other ~= name then
                    autoLoadWrite(other, false)
                end
            end
        end

        autoLoadWrite(name, state)
    end)

    if ok then
        configRefreshList(name)
        notify("Auto load " .. (state and "on" or "off") .. " for '" .. name .. "'")
    else
        notify("Failed to change auto load", "lucide:x")
    end
end

local function deleteConfigButton()
    local name = configGetName()
    if not name then
        return
    end

    if ConfigManager:DeleteConfig(name) then
        AutoLoadToggle:Set(false, false)
        configRefreshList(nil)
        notify("Config '" .. name .. "' deleted")
    else
        notify("Couldn't delete config '" .. name .. "'", "lucide:x")
    end
end

local function hubDestroy()
    alive = false
    antiAfk, autoRejoin, autoExecute, fpsBoost = false, false, false, false

    if getgenv then
        getgenv().LaunvorAutoExec = false
    end

    for _, connection in ipairs(connections) do
        connection:Disconnect()
    end

    fpsBoostRestore()
    blackScreenToggle(false)

    RunService:UnbindFromRenderStep("LaunvorOverride")
    for _, key in ipairs({ "walk", "jump", "fov", "brightness", "bright", "fog", "zoom" }) do
        overrideSet(key, false)
    end
    infiniteJump = false
    noclipToggle(false)
    instantInteractToggle(false)
end

local function humanoidGet()
    local character = LocalPlayer.Character
    return character and character:FindFirstChildOfClass("Humanoid")
end

local function overrideApply(saved, target)
    local object, property, value = target[1], target[2], target[3]
    if not object then
        return
    end

    saved[object] = saved[object] or {}
    if saved[object][property] == nil then
        saved[object][property] = object[property]
    end
    if object[property] ~= value then
        object[property] = value
    end
end

local function overrideStep()
    for key, targets in pairs(overrideActive) do
        for _, target in ipairs(targets()) do
            pcall(overrideApply, overrideSaved[key], target)
        end
    end
end

local function overrideSet(key, state, targets)
    if state then
        overrideActive[key] = targets
        overrideSaved[key] = overrideSaved[key] or {}
        return
    end

    overrideActive[key] = nil
    for object, properties in pairs(overrideSaved[key] or {}) do
        for property, value in pairs(properties) do
            pcall(function()
                object[property] = value
            end)
        end
    end
    overrideSaved[key] = nil
end

local function walkSpeedTargets()
    return { { humanoidGet(), "WalkSpeed", walkSpeedValue } }
end

local function jumpPowerTargets()
    local humanoid = humanoidGet()
    return { { humanoid, "UseJumpPower", true }, { humanoid, "JumpPower", jumpPowerValue } }
end

local function fovTargets()
    return { { workspace.CurrentCamera, "FieldOfView", fovValue } }
end

local function fullBrightTargets()
    local white = Color3.new(1, 1, 1)
    return { { Lighting, "Ambient", white }, { Lighting, "OutdoorAmbient", white } }
end

local function noFogTargets()
    return { { Lighting, "FogEnd", 1000000 }, { Lighting:FindFirstChildOfClass("Atmosphere"), "Density", 0 } }
end

local function brightnessTargets()
    return { { Lighting, "Brightness", brightnessValue } }
end

local function brightnessToggle(state)
    overrideSet("brightness", state, brightnessTargets)
end

local function brightnessSlider(value)
    brightnessValue = tonumber(value)
end

local function maxZoomTargets()
    return { { LocalPlayer, "CameraMaxZoomDistance", 1000 } }
end

local function walkSpeedToggle(state)
    overrideSet("walk", state, walkSpeedTargets)
end

local function walkSpeedSlider(value)
    walkSpeedValue = tonumber(value)
end

local function jumpPowerToggle(state)
    overrideSet("jump", state, jumpPowerTargets)
end

local function jumpPowerSlider(value)
    jumpPowerValue = tonumber(value)
end

local function fovToggle(state)
    overrideSet("fov", state, fovTargets)
end

local function fovSlider(value)
    fovValue = tonumber(value)
end

local function fullBrightToggle(state)
    overrideSet("bright", state, fullBrightTargets)
end

local function noFogToggle(state)
    overrideSet("fog", state, noFogTargets)
end

local function maxZoomToggle(state)
    overrideSet("zoom", state, maxZoomTargets)
end

local function infiniteJumpRequest()
    local humanoid = infiniteJump and humanoidGet()
    if humanoid then
        humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end

local function infiniteJumpToggle(state)
    infiniteJump = state
end

local function noclipStep()
    local character = noclip and LocalPlayer.Character
    if not character then
        return
    end

    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") and part.CanCollide then
            noclipParts[part] = true
            part.CanCollide = false
        end
    end
end

local function noclipToggle(state)
    noclip = state
    if state then
        return
    end

    for part in pairs(noclipParts) do
        pcall(function()
            part.CanCollide = true
        end)
    end
    table.clear(noclipParts)
end

local function instantInteractApply(prompt)
    if instantInteract and prompt:IsA("ProximityPrompt") and prompt.HoldDuration > 0 then
        promptSaved[prompt] = prompt.HoldDuration
        prompt.HoldDuration = 0
    end
end

local function instantInteractToggle(state)
    instantInteract = state
    if state then
        for _, object in ipairs(workspace:GetDescendants()) do
            instantInteractApply(object)
        end
        return
    end

    for prompt, duration in pairs(promptSaved) do
        pcall(function()
            prompt.HoldDuration = duration
        end)
    end
    table.clear(promptSaved)
end

local ChickenFarm = {
    PlaceId = 137233438285284,
    tokens = {},
    sent = setmetatable({}, { __mode = "k" }),
    buyAmount = 1,
    processUpgrade = "Upgrade Process Level",
    playtimeReplyShown = false,
}

function ChickenFarm.remote(name)
    return ReplicatedStorage.Paper.Remotes[name]
end

function ChickenFarm.invoke(...)
    return ChickenFarm.remote("__remotefunction"):InvokeServer(...)
end

function ChickenFarm.loop(key, token, action, delay)
    while alive and ChickenFarm.tokens[key] == token do
        pcall(action)
        task.wait(delay)
    end
end

function ChickenFarm.set(key, state, action, delay)
    if (ChickenFarm.tokens[key] ~= nil) == state then
        return
    end

    if not state then
        ChickenFarm.tokens[key] = nil
        return
    end

    local token = {}
    ChickenFarm.tokens[key] = token
    task.spawn(ChickenFarm.loop, key, token, action, delay or 0)
end

function ChickenFarm.touch(root, drop)
    if not firetouchinterest then
        drop:PivotTo(root.CFrame)
        return
    end

    for _, part in ipairs(drop:GetDescendants()) do
        if part:FindFirstChildOfClass("TouchTransmitter") then
            firetouchinterest(root, part, 0)
            firetouchinterest(root, part, 1)
        end
    end
end

function ChickenFarm.drops(isEgg)
    local folder = workspace:FindFirstChild("Eggs")
    local character = LocalPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not folder or not root then
        return
    end

    for _, drop in ipairs(folder:GetChildren()) do
        local hasHitbox = drop:FindFirstChild("Hitbox") ~= nil
        local sent = ChickenFarm.sent[drop]

        if hasHitbox == isEgg and (not sent or os.clock() - sent > 0.5) then
            ChickenFarm.sent[drop] = os.clock()
            pcall(ChickenFarm.touch, root, drop)
        end
    end
end

function ChickenFarm.collectEggAction()
    ChickenFarm.drops(true)
end

function ChickenFarm.collectLuckyAction()
    ChickenFarm.drops(false)
end

function ChickenFarm.depositEggAction()
    ChickenFarm.invoke("Deposit Eggs")
end

function ChickenFarm.collectCashAction()
    ChickenFarm.invoke("Collect Cash")
end

function ChickenFarm.buyChickenAction()
    ChickenFarm.invoke("Buy Chickens", ChickenFarm.buyAmount)
end

function ChickenFarm.mergeChickenAction()
    ChickenFarm.invoke("Merge Chickens")
end

function ChickenFarm.upgradeProcessAction()
    ChickenFarm.invoke(ChickenFarm.processUpgrade)
end

function ChickenFarm.upgradeTierAction()
    ChickenFarm.invoke("Upgrade Buy Tier Level")
end

function ChickenFarm.rebirthAction()
    ChickenFarm.invoke("Rebirth")
end

function ChickenFarm.openLuckyAction()
    ChickenFarm.invoke("Open Lucky Block")
    ChickenFarm.remote("__remoteevent"):FireServer("Claim Opened Chicken")
end

function ChickenFarm.replyNotify(title, ...)
    local ok, text = pcall(HttpService.JSONEncode, HttpService, { ... })
    notify(title .. ": " .. string.sub(tostring(ok and text or "unreadable reply"), 1, 150))
end

function ChickenFarm.playtimeRewardAction()
    pcall(ChickenFarm.invoke, "Get Playtime Rewards")

    for index = 1, 15 do
        local replies = { pcall(ChickenFarm.invoke, "Claim Playtime Reward", index) }

        if not ChickenFarm.playtimeReplyShown then
            ChickenFarm.playtimeReplyShown = true
            ChickenFarm.replyNotify("Playtime reply", table.unpack(replies))
        end
    end
end

function ChickenFarm.autoObbyAction()
    local reward = workspace.Obby.ClaimReward
    local label = reward.Button:FindFirstChild("Cooldown", true)
    local character = LocalPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root or not label or not string.find(label.Text, "Claim") then
        return
    end

    local home = root.CFrame
    root.CFrame = reward.Hitbox.CFrame
    task.wait(0.5)
    root.CFrame = home
    task.wait(5)

    if string.find(label.Text, "Claim") then
        task.wait(60)
    end
end

function ChickenFarm.collectEggToggle(state)
    ChickenFarm.set("egg", state, ChickenFarm.collectEggAction)
end

function ChickenFarm.depositEggToggle(state)
    ChickenFarm.set("deposit", state, ChickenFarm.depositEggAction)
end

function ChickenFarm.collectCashToggle(state)
    ChickenFarm.set("cash", state, ChickenFarm.collectCashAction)
end

function ChickenFarm.buyChickenDropdown(value)
    ChickenFarm.buyAmount = tonumber(value)
end

function ChickenFarm.buyChickenToggle(state)
    ChickenFarm.set("buy", state, ChickenFarm.buyChickenAction)
end

function ChickenFarm.mergeChickenToggle(state)
    ChickenFarm.set("merge", state, ChickenFarm.mergeChickenAction)
end

function ChickenFarm.processAmountDropdown(value)
    ChickenFarm.processUpgrade = "Upgrade Process Level" .. (value == "x1" and "" or " " .. value)
end

function ChickenFarm.upgradeProcessToggle(state)
    ChickenFarm.set("process", state, ChickenFarm.upgradeProcessAction)
end

function ChickenFarm.upgradeTierToggle(state)
    ChickenFarm.set("tier", state, ChickenFarm.upgradeTierAction)
end

function ChickenFarm.rebirthToggle(state)
    ChickenFarm.set("rebirth", state, ChickenFarm.rebirthAction)
end

function ChickenFarm.collectLuckyToggle(state)
    ChickenFarm.set("lucky", state, ChickenFarm.collectLuckyAction)
end

function ChickenFarm.openLuckyToggle(state)
    ChickenFarm.set("open", state, ChickenFarm.openLuckyAction)
end

function ChickenFarm.playtimeRewardToggle(state)
    if state then
        ChickenFarm.playtimeReplyShown = false
    end
    ChickenFarm.set("playtime", state, ChickenFarm.playtimeRewardAction, 5)
end

function ChickenFarm.autoObbyToggle(state)
    ChickenFarm.set("obby", state, ChickenFarm.autoObbyAction, 0.5)
end

function ChickenFarm.christmasGiftButton()
    ChickenFarm.replyNotify("Christmas reply", pcall(ChickenFarm.invoke, "Buy Christmas Deal", "Free", 1))
end

function ChickenFarm.buildTabs()
    local section = Window:Section({ Title = "Chicken Farm", Opened = true })

    local farm = section:Tab({ Title = "Farm", Icon = "lucide:egg" })
    farm:Section({ Title = "Collect" })
    farm:Toggle({ Flag = "CollectEgg", Title = "Auto Collect Eggs", Value = false, Callback = ChickenFarm.collectEggToggle })
    farm:Space()
    farm:Toggle({ Flag = "DepositEgg", Title = "Auto Deposit Eggs", Value = false, Callback = ChickenFarm.depositEggToggle })
    farm:Space()
    farm:Toggle({ Flag = "CollectCash", Title = "Auto Collect Cash", Value = false, Callback = ChickenFarm.collectCashToggle })
    farm:Section({ Title = "Chickens" })
    farm:Dropdown({ Flag = "BuyAmount", Title = "Buy Amount", Values = { "1", "5", "25", "100", "1000", "10000", "100000" }, Value = "1", Callback = ChickenFarm.buyChickenDropdown })
    farm:Space()
    farm:Toggle({ Flag = "BuyChicken", Title = "Auto Buy Chickens", Value = false, Callback = ChickenFarm.buyChickenToggle })
    farm:Space()
    farm:Toggle({ Flag = "MergeChicken", Title = "Auto Merge Chickens", Value = false, Callback = ChickenFarm.mergeChickenToggle })
    farm:Section({ Title = "Upgrade" })
    farm:Dropdown({ Flag = "ProcessAmount", Title = "Process Upgrade Amount", Values = { "x1", "x10", "x100" }, Value = "x1", Callback = ChickenFarm.processAmountDropdown })
    farm:Space()
    farm:Toggle({ Flag = "UpgradeProcess", Title = "Auto Upgrade Process", Value = false, Callback = ChickenFarm.upgradeProcessToggle })
    farm:Space()
    farm:Toggle({ Flag = "UpgradeTier", Title = "Auto Upgrade Buy Tier", Value = false, Callback = ChickenFarm.upgradeTierToggle })
    farm:Space()
    farm:Toggle({ Flag = "Rebirth", Title = "Auto Rebirth", Value = false, Callback = ChickenFarm.rebirthToggle })

    local rewards = section:Tab({ Title = "Rewards", Icon = "lucide:gift" })
    rewards:Section({ Title = "Lucky Block" })
    rewards:Toggle({ Flag = "CollectLucky", Title = "Auto Collect Lucky Block", Value = false, Callback = ChickenFarm.collectLuckyToggle })
    rewards:Space()
    rewards:Toggle({ Flag = "OpenLucky", Title = "Auto Open Lucky Block", Value = false, Callback = ChickenFarm.openLuckyToggle })
    rewards:Section({ Title = "Claim" })
    rewards:Toggle({ Flag = "PlaytimeReward", Title = "Auto Playtime Rewards", Value = false, Callback = ChickenFarm.playtimeRewardToggle })
    rewards:Space()
    rewards:Toggle({ Flag = "AutoObby", Title = "Auto Obby", Desc = "Teleport to the x2 Eggs button when it is ready", Value = false, Callback = ChickenFarm.autoObbyToggle })
    rewards:Space()
    rewards:Button({ Title = "Claim Christmas Gift", Icon = "lucide:gift", Callback = ChickenFarm.christmasGiftButton })
end

local function hubClose()
    Window:Destroy()
end

local function createWindow()
    WindUI:AddTheme({
        Name = "Obsidian",
        Accent = Color3.fromHex("#18181b"),
        Background = Color3.fromHex("#0a0a0a"),
        Outline = Color3.fromHex("#FFFFFF"),
        Text = Color3.fromHex("#FFFFFF"),
        Placeholder = Color3.fromHex("#7a7a7a"),
        Button = Color3.fromHex("#52525b"),
        Icon = Color3.fromHex("#FFFFFF"),
        Primary = Color3.fromHex("#71717a"),
        Toggle = Color3.fromHex("#8a8a8a"),
        Slider = Color3.fromHex("#d4d4d8"),
        Checkbox = Color3.fromHex("#71717a"),
    })

    WindUI.TransparencyValue = 0.15

    Window = WindUI:CreateWindow({
        Title = "LaunvorHub",
        Icon = Logo,
        IconThemed = true,
        IconSize = 30,
        Author = "by Launvor",
        Folder = "LaunvorHub",
        Theme = "Obsidian",
        Size = UDim2.fromOffset(580, 380),
        Transparent = true,
        ShadowTransparency = 1,
        User = {
            Enabled = true,
            Anonymous = false,
        },
    })

    Window:EditOpenButton({
        Title = "LaunvorHub",
        Icon = Logo,
        CornerRadius = UDim.new(0, 16),
        StrokeThickness = 2,
        Color = ColorSequence.new(Color3.fromHex("#ffffff"), Color3.fromHex("#3f3f46")),
        OnlyMobile = false,
        Enabled = true,
        Draggable = true,
    })

    ConfigManager = Window.ConfigManager
    autoScale = Window:GetUIScale()
end

local function connectEvents()
    RunService:BindToRenderStep("LaunvorOverride", Enum.RenderPriority.Last.Value, overrideStep)
    table.insert(connections, RunService.Stepped:Connect(noclipStep))
    table.insert(connections, UserInputService.JumpRequest:Connect(infiniteJumpRequest))
    table.insert(connections, ProximityPromptService.PromptShown:Connect(instantInteractApply))
    table.insert(connections, TeleportService.TeleportInitFailed:Connect(serverTeleportFailed))
    table.insert(connections, LocalPlayer.Idled:Connect(antiAfkIdled))
    table.insert(connections, GuiService.ErrorMessageChanged:Connect(autoRejoinError))
    table.insert(connections, LocalPlayer.OnTeleport:Connect(autoExecuteTeleport))
end

local function buildHomeTab(section)
    local tab = section:Tab({ Title = "Home", Icon = "lucide:house" })

    DiscordParagraph = tab:Paragraph({
        Title = "Launvor Community",
        Desc = "Join our Discord for news and updates",
        Image = "lucide:messages-square",
        ImageSize = 24,
        IconThemed = true,
        Buttons = {
            { Title = "Join Discord", Icon = "lucide:message-circle", Callback = discordButton },
        },
    })

    GameInfoParagraph = tab:Paragraph({
        Title = "Loading game name...",
        Desc = "Place ID: " .. game.PlaceId,
        Image = "lucide:gamepad-2",
        ImageSize = 24,
        IconThemed = true,
    })

    ServerInfoParagraph = tab:Paragraph({
        Title = "Server Info",
        Desc = "...",
        Image = "lucide:activity",
        ImageSize = 24,
        IconThemed = true,
    })

    return tab
end

local function doorsCreateElevator()
    local remotes = ReplicatedStorage:FindFirstChild("RemotesFolder")
    local remote = remotes and remotes:FindFirstChild("CreateElevator")
    if not remote then
        notify("Elevator remote not found", "lucide:x")
        return
    end

    remote:FireServer({
        Mods = {},
        Settings = {},
        Destination = doorsElevator.Destination,
        FriendsOnly = doorsElevator.FriendsOnly,
        MaxPlayers = doorsElevator.MaxPlayers,
    })
    notify("Creating elevator")
end

local function doorsLeaveElevator()
    local remotes = ReplicatedStorage:FindFirstChild("RemotesFolder")
    local remote = remotes and remotes:FindFirstChild("ElevatorExit")
    if remote then
        remote:FireServer()
    else
        notify("Elevator remote not found", "lucide:x")
    end
end

local function buildDoorsLobby(tab)
    tab:Section({ Title = "Elevator", Icon = "lucide:arrow-up-down" })

    tab:Dropdown({
        Flag = "DoorsDestination",
        Title = "Floor",
        Values = { "Hotel", "Mines", "Rooms", "Backdoor", "Outdoors" },
        Value = "Hotel",
        Callback = function(value)
            doorsElevator.Destination = doorsDestinations[value]
        end,
    })
    tab:Space()

    tab:Dropdown({
        Flag = "DoorsMaxPlayers",
        Title = "Max Players",
        Values = { "1", "2", "3", "4" },
        Value = "1",
        Callback = function(value)
            doorsElevator.MaxPlayers = value
        end,
    })
    tab:Space()

    tab:Toggle({
        Flag = "DoorsFriendsOnly",
        Title = "Friends Only",
        Value = false,
        Callback = function(state)
            doorsElevator.FriendsOnly = state
        end,
    })
    tab:Space()

    tab:Button({ Title = "Create Elevator", Icon = "lucide:plus", Callback = doorsCreateElevator })
    tab:Space()
    tab:Button({ Title = "Leave Elevator", Icon = "lucide:log-out", Callback = doorsLeaveElevator })
end

local function buildDoorsTabs()
    local section = Window:Section({ Title = "Doors", Opened = true })
    buildDoorsLobby(section:Tab({ Title = "Lobby", Icon = "lucide:door-closed" }))
end

local function buildUtilitySection(tab)
    tab:Section({ Title = "Utility", Icon = "lucide:wrench" })

    tab:Toggle({
        Flag = "AntiAfk",
        Title = "Anti AFK",
        Value = true,
        Callback = antiAfkToggle,
    })
    tab:Space()

    tab:Toggle({
        Flag = "AutoRejoin",
        Title = "Auto Rejoin",
        Desc = "Rejoin when disconnected or kicked",
        Value = false,
        Callback = autoRejoinToggle,
    })
    tab:Space()

    tab:Toggle({
        Flag = "AutoExecute",
        Title = "Auto Execute",
        Desc = "Run this script again after teleporting",
        Value = autoExecute,
        Callback = autoExecuteToggle,
    })
end

local function buildPerformanceSection(tab)
    tab:Section({ Title = "Performance", Icon = "lucide:gauge" })

    tab:Toggle({
        Flag = "FpsBoost",
        Title = "FPS Boost",
        Desc = "Turn off shadows and effects",
        Value = false,
        Callback = fpsBoostToggle,
    })
    tab:Space()

    tab:Toggle({
        Flag = "BlackScreen",
        Title = "Black Screen",
        Desc = "Stop 3D rendering while AFK",
        Value = false,
        Callback = blackScreenToggle,
    })
end

local function buildServerSection(tab)
    tab:Section({ Title = "Server", Icon = "lucide:server" })

    tab:Button({
        Title = "Join Quiet Server",
        Desc = "Move to the server with the fewest players",
        Icon = "lucide:users",
        Callback = quietServerButton,
    })
    tab:Space()

    tab:Button({
        Title = "Server Hop",
        Desc = "Move to another random server",
        Icon = "lucide:shuffle",
        Callback = serverHopButton,
    })
    tab:Space()

    tab:Button({
        Title = "Rejoin Server",
        Icon = "lucide:rotate-cw",
        Callback = rejoinServerButton,
    })
    tab:Space()

    tab:Button({
        Title = "Copy Job ID",
        Icon = "lucide:copy",
        Callback = copyJobIdButton,
    })
end

local function buildAppearanceSection(tab)
    local themeNames = {}
    for name in pairs(WindUI:GetThemes()) do
        table.insert(themeNames, name)
    end
    table.sort(themeNames)

    tab:Section({ Title = "Appearance", Icon = "lucide:palette" })

    tab:Dropdown({
        Flag = "Theme",
        Title = "Theme",
        Values = themeNames,
        Value = "Obsidian",
        Callback = themeDropdown,
    })
    tab:Space()

    tab:Dropdown({
        Flag = "UISize",
        Title = "UI Size",
        Values = { "Auto", "75%", "90%", "100%", "115%" },
        Value = "Auto",
        Callback = uiSizeDropdown,
    })
    tab:Space()

    tab:Toggle({
        Flag = "Transparent",
        Title = "Transparent Window",
        Value = true,
        Callback = transparentToggle,
    })
    tab:Space()

    tab:Keybind({
        Flag = "ToggleKey",
        Title = "Open/Close UI Key",
        Desc = "Click, then press a new key",
        Value = "RightShift",
        Callback = toggleKeyKeybind,
    })
end

local function buildVisualSection(tab)
    tab:Section({ Title = "Visual", Icon = "lucide:eye" })

    tab:Toggle({
        Flag = "FovOn",
        Title = "Custom FOV",
        Value = false,
        Callback = fovToggle,
    })
    tab:Space()

    tab:Slider({
        Flag = "Fov",
        Title = "Field of View",
        Step = 1,
        Value = { Min = 40, Max = 120, Default = 90 },
        Callback = fovSlider,
    })
    tab:Space()

    tab:Toggle({
        Flag = "BrightnessOn",
        Title = "Custom Brightness",
        Value = false,
        Callback = brightnessToggle,
    })
    tab:Space()

    tab:Slider({
        Flag = "Brightness",
        Title = "Brightness",
        Step = 1,
        Value = { Min = 0, Max = 10, Default = 3 },
        Callback = brightnessSlider,
    })
    tab:Space()

    tab:Toggle({
        Flag = "FullBright",
        Title = "Full Bright",
        Value = false,
        Callback = fullBrightToggle,
    })
    tab:Space()

    tab:Toggle({
        Flag = "NoFog",
        Title = "No Fog",
        Value = false,
        Callback = noFogToggle,
    })
    tab:Space()

    tab:Toggle({
        Flag = "MaxZoom",
        Title = "Max Camera Zoom",
        Value = false,
        Callback = maxZoomToggle,
    })
end

local function buildPlayerSection(tab)
    tab:Section({ Title = "Player", Icon = "lucide:user" })

    tab:Toggle({
        Flag = "WalkSpeedOn",
        Title = "Custom WalkSpeed",
        Value = false,
        Callback = walkSpeedToggle,
    })
    tab:Space()

    tab:Slider({
        Flag = "WalkSpeed",
        Title = "WalkSpeed",
        Step = 1,
        Value = { Min = 16, Max = 200, Default = 24 },
        Callback = walkSpeedSlider,
    })
    tab:Space()

    tab:Toggle({
        Flag = "JumpPowerOn",
        Title = "Custom JumpPower",
        Value = false,
        Callback = jumpPowerToggle,
    })
    tab:Space()

    tab:Slider({
        Flag = "JumpPower",
        Title = "JumpPower",
        Step = 1,
        Value = { Min = 50, Max = 300, Default = 60 },
        Callback = jumpPowerSlider,
    })
    tab:Space()

    tab:Toggle({
        Flag = "InfiniteJump",
        Title = "Infinite Jump",
        Value = false,
        Callback = infiniteJumpToggle,
    })
    tab:Space()

    tab:Toggle({
        Flag = "Noclip",
        Title = "Noclip",
        Desc = "Walk through walls",
        Value = false,
        Callback = noclipToggle,
    })
    tab:Space()

    tab:Toggle({
        Flag = "InstantInteract",
        Title = "Instant Interact",
        Desc = "No hold time on prompts",
        Value = false,
        Callback = instantInteractToggle,
    })
end

local function buildSettingsTab(section)
    local tab = section:Tab({ Title = "Settings", Icon = "lucide:settings" })

    buildUtilitySection(tab)
    buildVisualSection(tab)
    buildPlayerSection(tab)
    buildPerformanceSection(tab)
    buildServerSection(tab)
    buildAppearanceSection(tab)
end

local function buildConfigTab(section)
    local tab = section:Tab({ Title = "Config", Icon = "lucide:folder-cog" })

    if not ConfigManager then
        tab:Paragraph({
            Title = "Config unavailable",
            Desc = "Your executor doesn't support file functions (writefile).",
            Image = "lucide:triangle-alert",
            ImageSize = 24,
            IconThemed = true,
        })
        return
    end

    local autoLoadName
    for _, name in ipairs(ConfigManager:AllConfigs()) do
        if autoLoadIsOn(name) then
            autoLoadName, configName = name, name
            break
        end
    end

    ConfigNameInput = tab:Input({
        Title = "Config Name",
        Value = configName,
        InputIcon = "lucide:pencil",
        Callback = configNameInput,
    })
    tab:Space()

    ConfigListDropdown = tab:Dropdown({
        Title = "Config List",
        Values = ConfigManager:AllConfigs(),
        Callback = configListDropdown,
    })
    tab:Space()

    tab:Button({
        Title = "Save Config",
        Icon = "lucide:save",
        Callback = saveConfigButton,
    })
    tab:Space()

    tab:Button({
        Title = "Load Config",
        Icon = "lucide:download",
        Callback = loadConfigButton,
    })
    tab:Space()

    AutoLoadToggle = tab:Toggle({
        Title = "Auto Load",
        Desc = "Load this config every time the script runs",
        Value = autoLoadName ~= nil,
        Callback = autoLoadToggle,
    })
    tab:Space()

    tab:Button({
        Title = "Delete Config",
        Icon = "lucide:trash-2",
        Callback = deleteConfigButton,
    })

    if autoLoadName then
        ConfigManager:Config(autoLoadName)
    end
end

galleryHide()
createWindow()

local env = getgenv and getgenv() or _G
if env.LaunvorHubClose then
    pcall(env.LaunvorHubClose)
    env.LaunvorAutoExec = autoExecute
end
env.LaunvorHubClose = hubClose

connectEvents()

local mainSection = Window:Section({ Title = "Main", Opened = true })
local homeTab = buildHomeTab(mainSection)

if game.PlaceId == ChickenFarm.PlaceId then
    Window:Divider()
    ChickenFarm.buildTabs()
end

if isDoorsLobby then
    Window:Divider()
    buildDoorsTabs()
end

Window:Divider()

local moreSection = Window:Section({ Title = "More", Opened = true })
buildSettingsTab(moreSection)
buildConfigTab(moreSection)

Window:OnDestroy(hubDestroy)

task.spawn(discordParagraphLoad)
task.spawn(gameInfoParagraphLoad)
task.spawn(serverInfoParagraphLoop)

homeTab:Select()

notify("Script loaded successfully")
