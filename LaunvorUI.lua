local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SupportedPlaceIds = { 116495829188952 }
local SettingsFolder = "launvor/deadrails"
local SettingsFile = SettingsFolder .. "/lobby.json"
local GameModes = { "Normal", "Endless", "Snowbound", "BiteSized", "ScorchedEarth", "DeepFreeze", "ChristmasEvent2025" }
local Difficulties = { "Normal", "Hard", "Extreme", "Nightmare" }
local MaxMembersValues = { "1", "2", "3", "4" }
local ReserveTimeout = 3
local CreateTimeout = 4
local MaxFailures = 3

local LaunvorUI
local Window
local GameModeDropdown
local DifficultyDropdown
local MaxMembersDropdown
local PrivatePartyToggle
local AllowInvadersToggle
local AutoPlayToggle
local AntiAfkToggle
local FpsBoosterToggle

local Settings = {}
local Defaults = {}
local TabKeys = {}
local Appliers = {}
local Elements = {}

local PartyConnections = {}
local PartyBusy = false
local InParty = false
local LastReservedAt = -math.huge
local LastJoinedAt = -math.huge
local AutoPlayEnabled = false
local AutoPlayRunning = false

local AntiAfkConnection

local FpsBoosterOn = false
local FpsEffects = setmetatable({}, { __mode = "k" })
local FpsConnections = {}
local FpsGlobalShadows
local FpsQuality

---------------------------------------------------------------- FUNCTIONS

---------------- Notif

local function Notif(content, icon, title)
    LaunvorUI:Notify({
        Title = title or "Launvor",
        Content = content,
        Duration = 3,
        Icon = icon or "check",
    })
end

---------------- Place

local function IsSupportedPlace()
    for _, placeId in ipairs(SupportedPlaceIds) do
        if game.PlaceId == placeId then
            return true
        end
    end

    return false
end

---------------- Settings

local function ReadSettings()
    if type(isfile) ~= "function" or type(readfile) ~= "function" then
        return
    end

    local ok, decoded = pcall(function()
        if not isfile(SettingsFile) then
            return nil
        end

        return HttpService:JSONDecode(readfile(SettingsFile))
    end)

    if ok and type(decoded) == "table" then
        Settings = decoded
    end
end

local function WriteSettings()
    if type(writefile) ~= "function" then
        return
    end

    pcall(function()
        if type(isfolder) == "function" and type(makefolder) == "function" then
            if not isfolder("launvor") then
                makefolder("launvor")
            end

            if not isfolder(SettingsFolder) then
                makefolder(SettingsFolder)
            end
        end

        writefile(SettingsFile, HttpService:JSONEncode(Settings))
    end)
end

local function NoApply() end

local function RegisterSetting(tabName, key, default, applier)
    Defaults[key] = default
    Appliers[key] = applier or NoApply
    TabKeys[tabName] = TabKeys[tabName] or {}
    table.insert(TabKeys[tabName], key)

    if type(Settings[key]) ~= type(default) then
        Settings[key] = default
    end

    return Settings[key]
end

local function UpdateSetting(key, value)
    Settings[key] = value
    WriteSettings()
end

local function ApplySavedSettings()
    for key, applier in pairs(Appliers) do
        applier(Settings[key])
    end
end

---------------- Reset

local function SetElementValue(element, value)
    pcall(function()
        if type(element.Select) == "function" then
            element:Select(value)
        else
            element:Set(value)
        end
    end)
end

local function ResetTabSettings(tabName)
    for _, key in ipairs(TabKeys[tabName] or {}) do
        Settings[key] = Defaults[key]
        Appliers[key](Defaults[key])

        if Elements[key] then
            SetElementValue(Elements[key], Defaults[key])
        end
    end

    WriteSettings()
    Notif(tabName .. " settings reset to default", "refresh-cw")
end

local function ConfirmResetTab(tabName)
    LaunvorUI:Popup({
        Title = "Reset " .. tabName,
        Icon = "refresh-cw",
        Content = "Every setting in this tab goes back to its default value.",
        Buttons = {
            {
                Title = "Cancel",
                Callback = function() end,
                Variant = "Tertiary",
            },
            {
                Title = "Reset",
                Icon = "refresh-cw",
                Variant = "Primary",
                Callback = function()
                    ResetTabSettings(tabName)
                end,
            },
        },
    })
end

local function CreateResetCallback(tabName)
    return function()
        ConfirmResetTab(tabName)
    end
end

---------------- Party

local function FirstValue(value)
    if type(value) == "table" then
        return value[1]
    end

    return value
end

local function GetRoot()
    local character = Players.LocalPlayer.Character
    return character and character:FindFirstChild("HumanoidRootPart")
end

local function GetNetworkFolder()
    local shared = ReplicatedStorage:FindFirstChild("Shared")
    local universe = shared and shared:FindFirstChild("Universe")
    local network = universe and universe:FindFirstChild("Network")

    return network and network:FindFirstChild("RemoteEvent")
end

local function GetPartyRemote(name)
    local folder = GetNetworkFolder()

    return folder and folder:FindFirstChild(name)
end

local function OnPartyZoneReserved()
    LastReservedAt = os.clock()
end

local function OnPartyJoined()
    LastJoinedAt = os.clock()
    InParty = true
end

local function OnPartyExited()
    InParty = false
end

local function ConnectPartyEvents()
    local handlers = {
        PartyZoneReserved = OnPartyZoneReserved,
        JoinnedParty = OnPartyJoined,
        ExitParty = OnPartyExited,
    }

    for name, handler in pairs(handlers) do
        local remote = GetPartyRemote(name)

        if remote then
            table.insert(PartyConnections, remote.OnClientEvent:Connect(handler))
        end
    end
end

local function IsZoneFree(zone)
    local board = zone:FindFirstChild("BillboardGui")
    local count = board and board:FindFirstChild("PlayerCount")

    if not count or not count:IsA("TextLabel") then
        return false
    end

    return count.Text:match("^(%d+)/") == "0"
end

local function IsZoneAllowed(zone, mode)
    local forced = zone:GetAttribute("ForcedGameMode")

    if forced == nil then
        return true
    end

    return forced == mode
end

local function FindFreeZone(mode)
    local zones = workspace:FindFirstChild("PartyZones")

    if not zones then
        return nil
    end

    local fallback

    for _, zone in ipairs(zones:GetChildren()) do
        if zone:FindFirstChild("Hitbox") and IsZoneAllowed(zone, mode) and IsZoneFree(zone) then
            if zone:GetAttribute("ForcedGameMode") == mode then
                return zone
            end

            fallback = fallback or zone
        end
    end

    return fallback
end

local function BuildPartyArgs()
    return {
        isPrivate = Settings.IsPrivate == true,
        gameMode = Settings.GameMode,
        difficulty = Settings.Difficulty,
        allowInvaders = Settings.AllowInvaders == true,
        maxMembers = tonumber(Settings.MaxMembers) or 1,
        trainId = "default",
    }
end

local function WaitUntilAfter(read, since, timeout)
    local deadline = os.clock() + timeout

    while os.clock() < deadline do
        if read() >= since then
            return true
        end

        task.wait(0.05)
    end

    return read() >= since
end

local function TouchZone(root, hitbox)
    pcall(function()
        firetouchinterest(root, hitbox, 0)
        firetouchinterest(root, hitbox, 1)
    end)
end

local function AttemptParty()
    local remote = GetPartyRemote("CreateParty")

    if not remote then
        Notif("CreateParty remote not found", "x", "Party")
        return false
    end

    local mode = Settings.GameMode
    local zone = FindFreeZone(mode)

    if not zone then
        Notif("No free party zone for " .. tostring(mode), "x", "Party")
        return false
    end

    local root = GetRoot()

    if not root then
        Notif("Character not ready", "x", "Party")
        return false
    end

    local hitbox = zone:FindFirstChild("Hitbox")
    local since = os.clock()

    if type(firetouchinterest) == "function" then
        TouchZone(root, hitbox)
    end

    local reserved = WaitUntilAfter(function()
        return LastReservedAt
    end, since, ReserveTimeout)

    if not reserved then
        Notif("Zone " .. zone.Name .. " was not reserved", "x", "Party")
        return false
    end

    local joinedSince = os.clock()
    local args = BuildPartyArgs()

    local sent = pcall(function()
        remote:FireServer(args)
    end)

    if not sent then
        Notif("Create party failed", "x", "Party")
        return false
    end

    local created = WaitUntilAfter(function()
        return LastJoinedAt
    end, joinedSince, CreateTimeout)

    if not created then
        Notif("Party was not created (" .. tostring(args.gameMode) .. " / " .. tostring(args.difficulty) .. ")", "x", "Party")
        return false
    end

    Notif("Party created: " .. tostring(args.gameMode) .. " / " .. tostring(args.difficulty), "check", "Party")

    return true
end

local function CreateParty()
    if PartyBusy then
        return false
    end

    PartyBusy = true

    local ok, result = pcall(AttemptParty)

    PartyBusy = false

    return ok and result == true
end

local function CreatePartyAsync()
    task.spawn(CreateParty)
end

---------------- Auto Play

local function ApplyAutoPlay(state)
    AutoPlayEnabled = state

    if not state or AutoPlayRunning then
        return
    end

    AutoPlayRunning = true

    task.spawn(function()
        local failures = 0

        while AutoPlayEnabled do
            if not InParty and not PartyBusy and GetRoot() and FindFreeZone(Settings.GameMode) then
                if CreateParty() then
                    failures = 0
                else
                    failures = failures + 1
                end

                if failures >= MaxFailures then
                    AutoPlayEnabled = false
                    UpdateSetting("AutoPlay", false)

                    if Elements.AutoPlay then
                        SetElementValue(Elements.AutoPlay, false)
                    end

                    Notif("Auto Play stopped after " .. MaxFailures .. " failed attempts", "x", "Party")
                    break
                end
            end

            task.wait()
        end

        AutoPlayRunning = false
    end)
end

local function SetAutoPlay(state)
    UpdateSetting("AutoPlay", state)
    ApplyAutoPlay(state)
end

---------------- Party Options

local function SetGameMode(value)
    local picked = FirstValue(value)

    if picked then
        UpdateSetting("GameMode", picked)
    end
end

local function SetDifficulty(value)
    local picked = FirstValue(value)

    if picked then
        UpdateSetting("Difficulty", picked)
    end
end

local function SetMaxMembers(value)
    local picked = FirstValue(value)

    if picked then
        UpdateSetting("MaxMembers", tostring(picked))
    end
end

local function SetPrivateParty(state)
    UpdateSetting("IsPrivate", state)
end

local function SetAllowInvaders(state)
    UpdateSetting("AllowInvaders", state)
end

---------------- Anti AFK

local function PressAntiAfk()
    pcall(function()
        local virtualUser = game:GetService("VirtualUser")

        virtualUser:CaptureController()
        virtualUser:ClickButton2(Vector2.new())
    end)
end

local function ApplyAntiAfk(state)
    if state then
        if AntiAfkConnection then
            return
        end

        AntiAfkConnection = Players.LocalPlayer.Idled:Connect(PressAntiAfk)
        return
    end

    if AntiAfkConnection then
        AntiAfkConnection:Disconnect()
        AntiAfkConnection = nil
    end
end

local function SetAntiAfk(state)
    UpdateSetting("AntiAfk", state)
    ApplyAntiAfk(state)
end

---------------- FPS Booster

local function IsFpsTarget(obj)
    return obj:IsA("ParticleEmitter")
        or obj:IsA("Trail")
        or obj:IsA("Beam")
        or obj:IsA("Fire")
        or obj:IsA("Smoke")
        or obj:IsA("Sparkles")
        or obj:IsA("PostEffect")
end

local function DisableFpsTarget(obj)
    if FpsEffects[obj] == nil then
        FpsEffects[obj] = obj.Enabled
    end

    obj.Enabled = false
end

local function OnFpsDescendantAdded(obj)
    if IsFpsTarget(obj) then
        DisableFpsTarget(obj)
    end
end

local function ApplyFpsBooster(state)
    if state == FpsBoosterOn then
        return
    end

    FpsBoosterOn = state

    if state then
        FpsGlobalShadows = Lighting.GlobalShadows
        Lighting.GlobalShadows = false

        pcall(function()
            FpsQuality = settings().Rendering.QualityLevel
            settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        end)

        table.insert(FpsConnections, workspace.DescendantAdded:Connect(OnFpsDescendantAdded))
        table.insert(FpsConnections, Lighting.DescendantAdded:Connect(OnFpsDescendantAdded))

        task.spawn(function()
            local checked = 0

            for _, container in ipairs({ workspace, Lighting }) do
                for _, obj in ipairs(container:GetDescendants()) do
                    if not FpsBoosterOn then
                        return
                    end

                    if IsFpsTarget(obj) then
                        DisableFpsTarget(obj)
                    end

                    checked = checked + 1

                    if checked % 2000 == 0 then
                        task.wait()
                    end
                end
            end
        end)

        return
    end

    for _, connection in ipairs(FpsConnections) do
        connection:Disconnect()
    end

    FpsConnections = {}

    for obj, enabled in pairs(FpsEffects) do
        if obj.Parent then
            obj.Enabled = enabled
        end

        FpsEffects[obj] = nil
    end

    if FpsGlobalShadows ~= nil then
        Lighting.GlobalShadows = FpsGlobalShadows
    end

    pcall(function()
        if FpsQuality ~= nil then
            settings().Rendering.QualityLevel = FpsQuality
        end
    end)
end

local function SetFpsBooster(state)
    UpdateSetting("FpsBooster", state)
    ApplyFpsBooster(state)
end

---------------------------------------------------------------- LOADER

LaunvorUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/d4nteenc-hub/Launvor-Hub/refs/heads/main/LaunvorUI.lua"))()

if not IsSupportedPlace() then
    Notif("Unsupported place (PlaceId " .. game.PlaceId .. "), script stopped", "x")
    return
end

ReadSettings()

Window = LaunvorUI:CreateWindow({
    Title = "Launvor Hub",
    Icon = "gamepad-2",
    Author = "Dead Rails Lobby",
})

Window:Tag({
    Title = "v1.2",
})

Window:EditOpenButton({
    Image = 0,
    Icon = "gamepad-2",
    Draggable = true,
})

Window:OnClose(ApplyAutoPlay, false)
Window:OnClose(ApplyAntiAfk, false)
Window:OnClose(ApplyFpsBooster, false)

---------------------------------------------------------------- TAB PARTY

local PartyTab = Window:Tab({
    Title = "Party",
    Icon = "users",
    Locked = false,
})

PartyTab:Section({
    Title = "Game",
})

GameModeDropdown = PartyTab:Dropdown({
    Title = "Game Mode",
    Desc = "Endless works in every zone, other modes only in the main zones",
    Values = GameModes,
    Value = RegisterSetting("Party", "GameMode", "Normal"),
    Callback = SetGameMode,
})

Elements.GameMode = GameModeDropdown

DifficultyDropdown = PartyTab:Dropdown({
    Title = "Difficulty",
    Desc = "Locked difficulties may be refused by the server",
    Values = Difficulties,
    Value = RegisterSetting("Party", "Difficulty", "Normal"),
    Callback = SetDifficulty,
})

Elements.Difficulty = DifficultyDropdown

PartyTab:Section({
    Title = "Players",
})

MaxMembersDropdown = PartyTab:Dropdown({
    Title = "Max Players",
    Desc = "Maximum players in the party",
    Values = MaxMembersValues,
    Value = RegisterSetting("Party", "MaxMembers", "1"),
    Callback = SetMaxMembers,
})

Elements.MaxMembers = MaxMembersDropdown

PrivatePartyToggle = PartyTab:Toggle({
    Title = "Private Party",
    Desc = "Blocks late joins and invaders",
    Value = RegisterSetting("Party", "IsPrivate", false),
    Callback = SetPrivateParty,
})

Elements.IsPrivate = PrivatePartyToggle

AllowInvadersToggle = PartyTab:Toggle({
    Title = "Allow Invaders",
    Desc = "A stranger may hunt you one night",
    Value = RegisterSetting("Party", "AllowInvaders", true),
    Callback = SetAllowInvaders,
})

Elements.AllowInvaders = AllowInvadersToggle

PartyTab:Section({
    Title = "Action",
})

PartyTab:Button({
    Title = "Create Party",
    Desc = "Reserves a free zone and creates the party with the settings above",
    Justify = "Center",
    Callback = CreatePartyAsync,
})

AutoPlayToggle = PartyTab:Toggle({
    Title = "Auto Play",
    Desc = "Creates a party as soon as a zone is free, stops after 3 failed attempts",
    Value = RegisterSetting("Party", "AutoPlay", false, ApplyAutoPlay),
    Callback = SetAutoPlay,
})

Elements.AutoPlay = AutoPlayToggle

PartyTab:Section({
    Title = "Default",
})

PartyTab:Button({
    Title = "Reset to Default",
    Desc = "Restores every setting in this tab",
    Justify = "Center",
    Callback = CreateResetCallback("Party"),
})

---------------------------------------------------------------- TAB SETTING

local SettingTab = Window:Tab({
    Title = "Setting",
    Icon = "settings",
    Locked = false,
})

SettingTab:Section({
    Title = "Utility",
})

AntiAfkToggle = SettingTab:Toggle({
    Title = "Anti AFK",
    Desc = "Prevents the idle kick while you wait in the lobby",
    Value = RegisterSetting("Setting", "AntiAfk", false, ApplyAntiAfk),
    Callback = SetAntiAfk,
})

Elements.AntiAfk = AntiAfkToggle

SettingTab:Section({
    Title = "Performance",
})

FpsBoosterToggle = SettingTab:Toggle({
    Title = "FPS Booster",
    Desc = "Turns off particles, trails, beams and post effects, and lowers graphics quality",
    Value = RegisterSetting("Setting", "FpsBooster", false, ApplyFpsBooster),
    Callback = SetFpsBooster,
})

Elements.FpsBooster = FpsBoosterToggle

SettingTab:Section({
    Title = "Default",
})

SettingTab:Button({
    Title = "Reset to Default",
    Desc = "Restores every setting in this tab",
    Justify = "Center",
    Callback = CreateResetCallback("Setting"),
})

ConnectPartyEvents()
ApplySavedSettings()
