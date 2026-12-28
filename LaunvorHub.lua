local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()

local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Stats = game:GetService("Stats")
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

local connections = {}
local fpsConnection, blackScreenGui, autoScale

local doorsGameData = ReplicatedStorage:FindFirstChild("GameData")
local isDoorsLobby = game.PlaceId == 6516141723
local isDoorsRun = not isDoorsLobby
    and doorsGameData ~= nil
    and doorsGameData:FindFirstChild("LatestRoom") ~= nil
    and workspace:FindFirstChild("CurrentRooms") ~= nil

local doorsNotifier, doorsAutoLoot, doorsInstant, doorsFullbright = true, false, false, false
local doorsEsp = { Door = false, Item = false, Gold = false, Chest = false, Closet = false, Entity = false }
local doorsMarks = {}
local doorsPrompts = {}
local doorsHold = setmetatable({}, { __mode = "k" })
local doorsLooted = setmetatable({}, { __mode = "k" })
local doorsFolder, doorsLighting

local doorsEntities = {
    RushMoving = { "Rush", "hide!" },
    AmbushMoving = { "Ambush", "hide, then stay ready, it comes back!" },
    Eyes = { "Eyes", "look away!" },
    Lookman = { "Eyes", "look away!" },
    BackdoorRush = { "Blitz", "hide!" },
    BackdoorLookman = { "Lookman", "don't look at its eyes!" },
    A60 = { "A-60", "hide!" },
    A120 = { "A-120", "hide!" },
    BashMoving = { "Bash", "hide!" },
    Scribbles = { "Scribbles", "hide!" },
    GlitchRush = { "Glitch Rush", "hide!" },
    GlitchAmbush = { "Glitch Ambush", "hide!" },
    FrozenAmbush = { "Frozen Ambush", "hide!" },
    GloombatSwarm = { "Gloombats", "turn off your light!" },
    SallyMoving = { "Sally", "find her toy and drop it!" },
    Groundskeeper = { "Groundskeeper", "stay off the grass!" },
    MonumentEntity = { "Monument", "keep looking at it!" },
    JeffTheKiller = { "Jeff the Killer", "don't touch him!" },
    SeekMoving = { "Seek" },
    SeekMovingNewClone = { "Seek" },
    FigureRig = { "Figure" },
    FigureRagdoll = { "Figure" },
    GrumbleRig = { "Grumble" },
    GiggleCeiling = { "Giggle" },
    Snare = { "Snare" },
    DoorFake = { "Fake Door" },
    FakeDoor = { "Fake Door" },
}

local doorsItems = {
    KeyObtain = "Key",
    ElectricalKeyObtain = "Electrical Key",
    KeyIron = "Iron Key",
    KeyBackdoor = "Backdoor Key",
    LiveHintBook = "Book",
    LibraryHintPaper = "Code Paper",
    LibraryHintPaperHard = "Code Paper",
    LiveBreakerPolePickup = "Breaker",
    ElevatorBreaker = "Breaker Box",
    FuseObtain = "Fuse",
    MinesGenerator = "Generator",
    MinesAnchor = "Anchor",
    WaterPump = "Valve",
    LeverForGate = "Gate Lever",
    TimerLever = "Timer Lever",
}

local doorsChests = {
    ChestBox = "Chest",
    ChestBoxLocked = "Locked Chest",
    Chest_Vine = "Vine Chest",
    Toolshed_Small = "Toolshed",
    Locker_Small_Locked = "Locked Locker",
}

local doorsPickups = {
    "KeyObtain",
    "ElectricalKeyObtain",
    "LiveHintBook",
    "LiveBreakerPolePickup",
    "FuseObtain",
}

local doorsElevator = { Destination = "Hotel", MaxPlayers = "1", FriendsOnly = false }

local doorsDestinations = {
    Hotel = "Hotel",
    Mines = "Mines",
    Rooms = "Rooms",
    Backdoor = "Backdoor",
    Outdoors = "Garden",
}

local doorsModes = {
    {
        floor = "Hotel",
        title = "Hotel",
        icon = "lucide:hotel",
        items = "Keys, Books, Breakers",
        esp = { "Door", "Item", "Gold", "Chest", "Closet", "Entity" },
        loot = true,
    },
    {
        floor = "Mines",
        title = "The Mines",
        icon = "lucide:pickaxe",
        items = "Keys, Fuses, Anchors, Valves",
        esp = { "Door", "Item", "Gold", "Chest", "Closet", "Entity" },
        loot = true,
    },
    {
        floor = "Rooms",
        title = "The Rooms",
        icon = "lucide:square-stack",
        esp = { "Door", "Closet", "Entity" },
    },
    {
        floor = "Backdoor",
        title = "Backdoor",
        icon = "lucide:fence",
        items = "Keys and Timer Levers",
        esp = { "Door", "Item", "Closet", "Entity" },
        loot = true,
    },
    {
        floor = "Garden",
        title = "Outdoors",
        icon = "lucide:trees",
        items = "Keys and Objectives",
        esp = { "Door", "Item", "Gold", "Chest", "Closet", "Entity" },
        loot = true,
    },
    {
        floor = "Archives",
        title = "Archives",
        icon = "lucide:archive",
        items = "Keys and Objectives",
        esp = { "Door", "Item", "Gold", "Chest", "Closet", "Entity" },
        loot = true,
    },
    {
        floor = "Stairwell",
        title = "Stairwell",
        icon = "lucide:move-vertical",
        items = "Keys and Objectives",
        esp = { "Door", "Item", "Gold", "Chest", "Closet", "Entity" },
        loot = true,
    },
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
        return HttpService:JSONDecode(game:HttpGet(api)).data[1].thumbnails[1].imageUrl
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

local function doorsAlert(object)
    local entity = doorsEntities[object.Name]
    if doorsNotifier and alive and entity and entity[2] then
        notify(entity[1] .. ": " .. entity[2], "lucide:triangle-alert")
    end
end

local function doorsMark(object, label, color)
    local highlight = Instance.new("Highlight")
    highlight.Adornee = object
    highlight.FillColor = color
    highlight.OutlineColor = color
    highlight.FillTransparency = 0.7
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Parent = doorsFolder

    local billboard = Instance.new("BillboardGui")
    billboard.Adornee = object
    billboard.AlwaysOnTop = true
    billboard.Size = UDim2.fromOffset(120, 20)
    billboard.Parent = doorsFolder

    local text = Instance.new("TextLabel")
    text.Size = UDim2.fromScale(1, 1)
    text.BackgroundTransparency = 1
    text.Font = Enum.Font.GothamBold
    text.TextSize = 14
    text.TextColor3 = color
    text.TextStrokeTransparency = 0.4
    text.Text = label
    text.Parent = billboard

    doorsMarks[object] = { highlight, billboard }
end

local function doorsUnmark(object)
    for _, part in ipairs(doorsMarks[object]) do
        part:Destroy()
    end
    doorsMarks[object] = nil
end

local function doorsClassify(object, wanted)
    local entity = doorsEntities[object.Name]
    if entity then
        if doorsEsp.Entity then
            wanted[object] = { entity[1], Color3.fromRGB(255, 70, 70) }
        end
        return
    end

    if not object:IsA("Model") then
        return
    end

    if doorsItems[object.Name] then
        if doorsEsp.Item then
            wanted[object] = { doorsItems[object.Name], Color3.fromRGB(80, 220, 255) }
        end
    elseif doorsChests[object.Name] then
        if doorsEsp.Chest then
            wanted[object] = { doorsChests[object.Name], Color3.fromRGB(255, 150, 60) }
        end
    elseif object.Name == "GoldPile" then
        if doorsEsp.Gold then
            wanted[object] = { "Gold", Color3.fromRGB(255, 210, 60) }
        end
    end
end

local function doorsClassifyPrompt(prompt, wanted)
    if prompt.Name ~= "HidePrompt" and prompt.Name ~= "HidingPrompt" then
        return
    end

    local spot = prompt:FindFirstAncestorOfClass("Model")
    if spot and doorsEsp.Closet then
        wanted[spot] = { "Hide", Color3.fromRGB(180, 130, 255) }
    end
end

local function doorsMarkDoor(rooms, wanted)
    local latest = doorsGameData.LatestRoom.Value
    local room = rooms:FindFirstChild(tostring(latest))
    local door = room and room:FindFirstChild("Door")
    if not door or not doorsEsp.Door then
        return
    end

    local floor = doorsGameData:FindFirstChild("Floor")
    local number = latest + 1 + ((floor and floor.Value == "Mines") and 100 or 0)
    local label = "Door " .. number

    if door:FindFirstChild("Lock") then
        label = label .. " (Locked)"
    end

    wanted[door] = { label, Color3.fromRGB(90, 255, 120) }
end

local function doorsScan()
    local wanted, prompts = {}, {}
    local rooms = workspace:FindFirstChild("CurrentRooms")

    for _, object in ipairs(workspace:GetChildren()) do
        doorsClassify(object, wanted)
    end

    local liveEntities = workspace:FindFirstChild("LiveEntities")
    if liveEntities then
        for _, object in ipairs(liveEntities:GetChildren()) do
            doorsClassify(object, wanted)
        end
    end

    if rooms then
        for _, object in ipairs(rooms:GetDescendants()) do
            if object:IsA("ProximityPrompt") then
                table.insert(prompts, object)
                doorsClassifyPrompt(object, wanted)
            else
                doorsClassify(object, wanted)
            end
        end

        doorsMarkDoor(rooms, wanted)
    end

    return wanted, prompts
end

local function doorsPromptRestore()
    for prompt, duration in pairs(doorsHold) do
        pcall(function()
            prompt.HoldDuration = duration
        end)
    end
    table.clear(doorsHold)
end

local function doorsRefresh()
    local wanted, prompts = doorsScan()
    doorsPrompts = prompts

    for object in pairs(doorsMarks) do
        if not wanted[object] or not object.Parent then
            doorsUnmark(object)
        end
    end

    for object, data in pairs(wanted) do
        if not doorsMarks[object] then
            doorsMark(object, data[1], data[2])
        end
    end

    if doorsInstant then
        for _, prompt in ipairs(prompts) do
            if prompt.HoldDuration > 0 then
                doorsHold[prompt] = prompt.HoldDuration
                prompt.HoldDuration = 0
            end
        end
    end
end

local function doorsPromptPosition(prompt)
    local parent = prompt.Parent
    if not parent then
        return nil
    elseif parent:IsA("Attachment") then
        return parent.WorldPosition
    elseif parent:IsA("BasePart") then
        return parent.Position
    elseif parent:IsA("Model") then
        return parent:GetPivot().Position
    end

    return nil
end

local function doorsIsLoot(prompt)
    if prompt.Name == "LootPrompt" or prompt.ActionText == "Loot" then
        return true
    end

    for _, name in ipairs(doorsPickups) do
        if prompt:FindFirstAncestor(name) then
            return true
        end
    end

    return false
end

local function doorsLoot()
    local character = LocalPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root or not fireproximityprompt then
        return
    end

    for _, prompt in ipairs(doorsPrompts) do
        if prompt.Parent and prompt.Enabled and not doorsLooted[prompt] and doorsIsLoot(prompt) then
            local position = doorsPromptPosition(prompt)
            if position and (position - root.Position).Magnitude <= prompt.MaxActivationDistance then
                doorsLooted[prompt] = true
                pcall(fireproximityprompt, prompt)
            end
        end
    end
end

local function doorsLightingApply()
    if not doorsLighting then
        doorsLighting = {
            Ambient = Lighting.Ambient,
            OutdoorAmbient = Lighting.OutdoorAmbient,
            Brightness = Lighting.Brightness,
            FogEnd = Lighting.FogEnd,
        }
    end

    Lighting.Ambient = Color3.new(1, 1, 1)
    Lighting.OutdoorAmbient = Color3.new(1, 1, 1)
    Lighting.Brightness = 2
    Lighting.FogEnd = 100000
end

local function doorsLightingRestore()
    if not doorsLighting then
        return
    end

    for property, value in pairs(doorsLighting) do
        Lighting[property] = value
    end
    doorsLighting = nil
end

local function doorsLoop()
    local elapsed = 1

    while alive do
        if elapsed >= 1 then
            elapsed = 0
            pcall(doorsRefresh)
        end

        if doorsFullbright then
            pcall(doorsLightingApply)
        end

        if doorsAutoLoot then
            pcall(doorsLoot)
        end

        elapsed += task.wait(0.2)
    end
end

local function doorsStart()
    doorsFolder = Instance.new("Folder")
    doorsFolder.Name = "LaunvorDoors"
    doorsFolder.Parent = WindUI.ScreenGui.Parent

    table.insert(connections, workspace.ChildAdded:Connect(doorsAlert))

    local liveEntities = workspace:FindFirstChild("LiveEntities")
    if liveEntities then
        table.insert(connections, liveEntities.ChildAdded:Connect(doorsAlert))
    end

    task.spawn(doorsLoop)
end

local function doorsStop()
    doorsNotifier, doorsAutoLoot, doorsInstant, doorsFullbright = false, false, false, false
    pcall(doorsPromptRestore)
    pcall(doorsLightingRestore)
    table.clear(doorsMarks)

    if doorsFolder then
        doorsFolder:Destroy()
        doorsFolder = nil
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
    doorsStop()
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

local function buildDoorsFloor(tab, mode)
    tab:Section({ Title = "Entity", Icon = "lucide:ghost" })

    tab:Toggle({
        Flag = "DoorsNotifier",
        Title = "Entity Notifier",
        Desc = "Warn when an entity spawns",
        Value = true,
        Callback = function(state)
            doorsNotifier = state
        end,
    })

    tab:Section({ Title = "ESP", Icon = "lucide:eye" })

    local espTitles = {
        Door = "Next Door",
        Item = mode.items,
        Gold = "Gold",
        Chest = "Chests and Lockers",
        Closet = "Hiding Spots",
        Entity = "Entities and Traps",
    }

    for index, key in ipairs(mode.esp) do
        if index > 1 then
            tab:Space()
        end

        tab:Toggle({
            Flag = "DoorsEsp" .. key,
            Title = espTitles[key],
            Value = false,
            Callback = function(state)
                doorsEsp[key] = state
            end,
        })
    end

    tab:Section({ Title = "Player", Icon = "lucide:user" })

    if mode.loot then
        tab:Toggle({
            Flag = "DoorsAutoLoot",
            Title = "Auto Loot",
            Desc = "Loot and pick up objectives nearby",
            Value = false,
            Callback = function(state)
                doorsAutoLoot = state
            end,
        })
        tab:Space()
    end

    tab:Toggle({
        Flag = "DoorsInstant",
        Title = "Instant Interact",
        Desc = "No more holding buttons",
        Value = false,
        Callback = function(state)
            doorsInstant = state
            if not state then
                doorsPromptRestore()
            end
        end,
    })
    tab:Space()

    tab:Toggle({
        Flag = "DoorsFullbright",
        Title = "Fullbright",
        Desc = "See in dark rooms",
        Value = false,
        Callback = function(state)
            doorsFullbright = state
            if not state then
                doorsLightingRestore()
            end
        end,
    })
end

local function buildDoorsTabs()
    local section = Window:Section({ Title = "Doors", Opened = true })
    local floorValue = isDoorsRun and doorsGameData:WaitForChild("Floor", 5)
    local floor = floorValue and floorValue.Value
    local found = false

    local function addTab(title, icon, unlocked)
        return section:Tab({
            Title = title,
            Icon = unlocked and icon or "lucide:lock",
            Locked = not unlocked,
        })
    end

    local lobby = addTab("Lobby", "lucide:door-closed", isDoorsLobby)
    if isDoorsLobby then
        buildDoorsLobby(lobby)
    end

    for _, mode in ipairs(doorsModes) do
        local unlocked = floor == mode.floor
        local tab = addTab(mode.title, mode.icon, unlocked)

        if unlocked then
            found = true
            buildDoorsFloor(tab, mode)
        end
    end

    if isDoorsRun and not found then
        local tab = addTab(floor or "Other", "lucide:door-open", true)
        buildDoorsFloor(tab, {
            items = "Keys and Objectives",
            esp = { "Door", "Item", "Gold", "Chest", "Closet", "Entity" },
            loot = true,
        })
    end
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

local function buildSettingsTab(section)
    local tab = section:Tab({ Title = "Settings", Icon = "lucide:settings" })

    buildUtilitySection(tab)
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

createWindow()
connectEvents()

local mainSection = Window:Section({ Title = "Main", Opened = true })
local homeTab = buildHomeTab(mainSection)

if isDoorsRun then
    doorsStart()
end

if isDoorsLobby or isDoorsRun then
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
