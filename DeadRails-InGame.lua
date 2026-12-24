local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")

local IconId = 111942939784300
local BannerId = 0
local LogoId = 127077069559435
local DiscordUrl = "https://discord.gg/fyEfwUa25w"
local SupportedPlaceIds = { 70876832253163 }
local ConfigFolder = "launvor/deadrails-ingame/configs"
local AutoFile = ConfigFolder .. "/autoload.txt"
local ScriptUrl = "https://raw.githubusercontent.com/d4nteenc-hub/Launvor-Hub/refs/heads/main/LaunvorHub.lua"

local LaunvorUI
local Window
local AntiAfkToggle
local FpsBoosterToggle

local ConfigManager
local ConfigDropdown
local AutoToggle
local Selected
local NewName = ""
local Ready = false
local Syncing = false
local Muted = false

local AutoExecuteToggle
local GameParagraph
local ServerParagraph
local PlayerParagraph
local KillAuraToggle
local KillAuraModeDropdown
local KillAuraRangeSlider
local KillAuraDelaySlider
local ChargedHitToggle
local KillAuraEnabled = false
local KillAuraRunning = false
local KillAuraHumanoids = setmetatable({}, { __mode = "k" })
local KillAuraConnection
local ChargeTime = 1.6

local InstantPromptToggle
local InstantPromptConnection
local InstantPromptHolds = setmetatable({}, { __mode = "k" })
local UiSizeDropdown
local ThemeDropdown
local AutoExecuteConnection
local AutoExecuteQueued = false
local Closed = false

local Settings = {}
local Defaults = {}
local TabKeys = {}
local Appliers = {}
local Elements = {}


local AntiAfkConnection

local FpsBoosterOn = false
local FpsEffects = setmetatable({}, { __mode = "k" })
local FpsConnections = {}
local FpsGlobalShadows
local FpsQuality

---------------------------------------------------------------- FUNCTIONS

---------------- Notif

local function Notif(content, icon, title)
    if Closed then
        return
    end

    LaunvorUI:Notify({
        Title = title or "Launvor",
        Content = content,
        Duration = 3,
        Icon = icon or "check",
    })
end

---------------- Discord

local function CopyDiscord()
    if pcall(setclipboard, DiscordUrl) then
        Notif("Discord link copied")
    else
        Notif(DiscordUrl, "x")
    end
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

local function NoApply() end

local function RegisterSetting(tabName, key, default, applier)
    Defaults[key] = default
    Appliers[key] = applier or NoApply
    TabKeys[tabName] = TabKeys[tabName] or {}
    table.insert(TabKeys[tabName], key)

    Settings[key] = default

    return Settings[key]
end

local function UpdateSetting(key, value)
    Settings[key] = value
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

---------------- Config

local function EnsureConfigFolder()
    local path = ""

    for part in ConfigFolder:gmatch("[^/]+") do
        path = path == "" and part or (path .. "/" .. part)

        if isfolder and makefolder and not isfolder(path) then
            pcall(makefolder, path)
        end
    end
end

local function ReadAuto()
    local ok, name = pcall(readfile, AutoFile)
    return ok and name ~= "" and name or nil
end

local function IsSaved(name)
    return name ~= nil and table.find(ConfigManager:AllConfigs(), name) ~= nil
end

local function SyncAuto()
    if AutoToggle then
        Syncing = true
        AutoToggle:Set(Selected ~= nil and ReadAuto() == Selected)
        Syncing = false
    end
end

local function RefreshConfigList(selected)
    Muted = true

    pcall(function()
        ConfigDropdown:Refresh(ConfigManager:AllConfigs())
        ConfigDropdown:Select(selected)
    end)

    Muted = false
end

local function InitConfig()
    ConfigManager = Window.ConfigManager

    EnsureConfigFolder()
    ConfigManager:SetPath(ConfigFolder .. "/")

    Selected = ReadAuto()
    if Selected and not table.find(ConfigManager:AllConfigs(), Selected) then
        Selected = nil
    end
end

local function SetNewName(value)
    NewName = tostring(value or ""):match("^%s*(.-)%s*$")
end

local function SelectConfig(value)
    if Muted or type(value) ~= "string" or value == "" then
        return
    end

    Selected = value
    SyncAuto()
end

local function CreateNewConfig()
    if NewName == "" then
        return Notif("Enter a config name first", "x")
    end

    if IsSaved(NewName) then
        return Notif("Config '" .. NewName .. "' already exists", "x")
    end

    EnsureConfigFolder()

    if ConfigManager:Config(NewName):Save() then
        Selected = NewName
        Notif("Config '" .. NewName .. "' created")
    else
        Notif("Failed to create config", "x")
    end

    RefreshConfigList(Selected)
    SyncAuto()
end

local function SaveSelectedConfig()
    if not IsSaved(Selected) then
        return Notif("Select a config first", "x")
    end

    EnsureConfigFolder()

    if ConfigManager:Config(Selected):Save() then
        Notif("Config '" .. Selected .. "' updated", "refresh-cw")
    end
end

local function LoadSelectedConfig()
    if not IsSaved(Selected) then
        return Notif("Select a config first", "x")
    end

    local ok, err = ConfigManager:CreateConfig(Selected):Load()
    if ok then
        Notif("Config '" .. Selected .. "' loaded", "refresh-cw")
    else
        Notif("Failed to load: " .. tostring(err), "x")
    end
end

local function SetAutoLoad(state)
    if not Ready or Syncing then
        return
    end

    if state then
        if not IsSaved(Selected) then
            Notif("Select a saved config first", "x")

            Syncing = true
            AutoToggle:Set(false)
            Syncing = false

            return
        end

        EnsureConfigFolder()

        if pcall(writefile, AutoFile, Selected) then
            Notif("Auto load set: '" .. Selected .. "'")
        else
            Notif("Failed to save auto load", "x")
        end
    elseif Selected and ReadAuto() == Selected then
        pcall(delfile, AutoFile)
        Notif("Auto load disabled")
    end
end

local function DeleteSelectedConfig()
    if not IsSaved(Selected) then
        return Notif("Select a config to delete", "x")
    end

    local deleted = Selected
    local ok, err = ConfigManager:DeleteConfig(deleted)

    if ok then
        if ReadAuto() == deleted then
            pcall(delfile, AutoFile)
        end

        Selected = nil
        RefreshConfigList(nil)
        SyncAuto()

        Notif("Config '" .. deleted .. "' deleted", "trash")
    else
        Notif("Failed to delete: " .. tostring(err), "x")
    end
end

local function DeleteAllConfigs()
    local failed = 0

    for _, name in ipairs(ConfigManager:AllConfigs()) do
        local ok = ConfigManager:DeleteConfig(name)
        if not ok then
            failed = failed + 1
        end
    end

    pcall(delfile, AutoFile)

    Selected = nil
    RefreshConfigList(nil)
    SyncAuto()

    if failed > 0 then
        Notif("Some files could not be deleted (" .. failed .. " failed)", "x")
    else
        Notif("All configs were deleted", "trash")
    end
end

local function ConfirmDeleteAllConfigs()
    LaunvorUI:Popup({
        Title = "Delete All Configs",
        Content = "This deletes every saved config. It cannot be undone.",
        Buttons = {
            {
                Title = "Cancel",
            },
            {
                Title = "Delete All",
                Variant = "Primary",
                Callback = DeleteAllConfigs,
            },
        },
    })
end

local function FinishConfigSetup()
    Ready = true

    local autoName = ReadAuto()
    if autoName and IsSaved(autoName) then
        ConfigManager:CreateConfig(autoName):Load()
    end
end

---------------- Close

local function MarkClosed()
    Closed = true
end

---------------- Kill Aura

local function GetMeleeRemote(name)
    local folder = ReplicatedStorage:FindFirstChild("Shared")
    folder = folder and folder:FindFirstChild("Universe")
    folder = folder and folder:FindFirstChild("Network")
    folder = folder and folder:FindFirstChild("RemoteEvent")

    return folder and folder:FindFirstChild(name)
end

local function GetMeleeTool()
    local character = Players.LocalPlayer.Character
    local tool = character and character:FindFirstChildOfClass("Tool")

    if tool and tool:GetAttribute("melee_id") then
        return tool
    end
end

local function TrackEnemy(obj)
    if obj:IsA("Humanoid") then
        KillAuraHumanoids[obj] = true
    end
end

local function GetKillAuraTargets()
    local character = Players.LocalPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local targets = {}

    if not root then
        return targets
    end

    for humanoid in pairs(KillAuraHumanoids) do
        local model = humanoid.Parent

        if model and humanoid.Health > 0 and not Players:GetPlayerFromCharacter(model) then
            local id = model:GetAttribute("ServerEntityId")
            local part = model:FindFirstChild("HumanoidRootPart")

            if id and part then
                local distance = (part.Position - root.Position).Magnitude

                if distance <= Settings.KillAuraRange then
                    table.insert(targets, { Id = id, Distance = distance })
                end
            end
        end
    end

    table.sort(targets, function(a, b)
        return a.Distance < b.Distance
    end)

    return targets
end

local function AttackTarget(tool, id)
    local swing = GetMeleeRemote("SwingMelee")
    local charge = GetMeleeRemote("ChargeMelee")
    local now = workspace:GetServerTimeNow()

    if Settings.ChargedHit and charge then
        charge:FireServer(tool, now - ChargeTime)
    end

    if swing then
        swing:FireServer(tool, now, id)
    end
end

local function RunKillAuraStep()
    local tool = GetMeleeTool()
    local targets = tool and GetKillAuraTargets() or {}

    for _, target in ipairs(targets) do
        AttackTarget(tool, target.Id)

        if Settings.KillAuraMode == "One" then
            break
        end
    end

    return #targets > 0
end

local function ApplyKillAura(state)
    KillAuraEnabled = state

    if not state then
        if KillAuraConnection then
            KillAuraConnection:Disconnect()
            KillAuraConnection = nil
        end

        return
    end

    if not KillAuraConnection then
        for _, obj in ipairs(workspace:GetDescendants()) do
            TrackEnemy(obj)
        end

        KillAuraConnection = workspace.DescendantAdded:Connect(TrackEnemy)
    end

    if KillAuraRunning then
        return
    end

    KillAuraRunning = true

    task.spawn(function()
        while KillAuraEnabled do
            local ok, attacked = pcall(RunKillAuraStep)
            task.wait(ok and attacked and Settings.KillAuraDelay or 0.1)
        end

        KillAuraRunning = false
    end)
end

local function SetKillAura(state)
    UpdateSetting("KillAura", state)
    ApplyKillAura(state)
end

local function SetKillAuraMode(value)
    UpdateSetting("KillAuraMode", value)
end

local function SetKillAuraRange(value)
    UpdateSetting("KillAuraRange", value)
end

local function SetKillAuraDelay(value)
    UpdateSetting("KillAuraDelay", value)
end

local function SetChargedHit(state)
    UpdateSetting("ChargedHit", state)
end

---------------- Instant Prompt

local function MakePromptInstant(prompt)
    if InstantPromptHolds[prompt] == nil then
        InstantPromptHolds[prompt] = prompt.HoldDuration
    end

    prompt.HoldDuration = 0
end

local function ApplyInstantPrompt(state)
    if state then
        if InstantPromptConnection then
            return
        end

        InstantPromptConnection = ProximityPromptService.PromptShown:Connect(MakePromptInstant)

        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("ProximityPrompt") then
                MakePromptInstant(obj)
            end
        end

        return
    end

    if InstantPromptConnection then
        InstantPromptConnection:Disconnect()
        InstantPromptConnection = nil
    end

    for prompt, duration in pairs(InstantPromptHolds) do
        prompt.HoldDuration = duration
        InstantPromptHolds[prompt] = nil
    end
end

local function SetInstantPrompt(state)
    UpdateSetting("InstantPrompt", state)
    ApplyInstantPrompt(state)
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

---------------- Auto Execute

local function WasAutoExecuted()
    return type(getgenv) == "function" and getgenv().LaunvorAutoExecute == true
end

local function QueueScript()
    local queue = queue_on_teleport or queueonteleport

    queue('if not game:IsLoaded() then game.Loaded:Wait() end '
        .. 'getgenv().LaunvorAutoExecute = true '
        .. 'loadstring(game:HttpGet("' .. ScriptUrl .. '"))()')
end

local function OnAutoExecuteTeleport()
    if not AutoExecuteQueued then
        AutoExecuteQueued = true
        QueueScript()
    end
end

local function ApplyAutoExecute(state)
    if type(getgenv) == "function" then
        getgenv().LaunvorAutoExecute = state or nil
    end

    if state then
        if type(queue_on_teleport or queueonteleport) ~= "function" then
            Notif("Your executor does not support queue on teleport", "x")
            return
        end

        AutoExecuteConnection = AutoExecuteConnection or Players.LocalPlayer.OnTeleport:Connect(OnAutoExecuteTeleport)
        return
    end

    if AutoExecuteConnection then
        AutoExecuteConnection:Disconnect()
        AutoExecuteConnection = nil
    end

    local clear = clear_teleport_queue or clearteleportqueue or clearqueueonteleport

    if AutoExecuteQueued and type(clear) == "function" then
        clear()
    end

    AutoExecuteQueued = false
end

local function SetAutoExecute(state)
    UpdateSetting("AutoExecute", state)
    ApplyAutoExecute(state)
end

---------------- UI Size

local function ApplyUiSize(value)
    Window:SetSize(value)
end

local function SetUiSize(value)
    UpdateSetting("UiSize", value)
    ApplyUiSize(value)
end

---------------- Theme

local function ApplyTheme(value)
    LaunvorUI:SetTheme(value)
end

local function SetTheme(value)
    UpdateSetting("Theme", value)
    ApplyTheme(value)
end

---------------- Home

local function GetGameName()
    local ok, info = pcall(function()
        return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
    end)

    return ok and tostring(info.Name) or "Unknown"
end

local function UpdateServerParagraph()
    local names = {}

    for _, player in ipairs(Players:GetPlayers()) do
        table.insert(names, player.DisplayName)
    end

    ServerParagraph:SetDesc("Players: " .. #names .. "/" .. Players.MaxPlayers .. "\n" .. table.concat(names, ", ") .. "\nServer ID: " .. tostring(game.JobId):sub(1, 8))
end

local function UpdatePlayerParagraph()
    local player = Players.LocalPlayer
    local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    local health = humanoid and (math.floor(humanoid.Health) .. "/" .. math.floor(humanoid.MaxHealth)) or "-"
    local speed = humanoid and math.floor(humanoid.WalkSpeed) or "-"
    local ping = math.floor(player:GetNetworkPing() * 1000)

    PlayerParagraph:SetDesc(player.DisplayName .. " (@" .. player.Name .. ")\nAccount age: " .. player.AccountAge .. " days\nHealth: " .. health .. "  |  Speed: " .. speed .. "  |  Ping: " .. ping .. " ms")
end

local function StartHomeInfo()
    task.spawn(function()
        GameParagraph:SetDesc(GetGameName() .. "\nPlace ID: " .. game.PlaceId)
    end)

    task.spawn(function()
        while not Closed do
            pcall(UpdateServerParagraph)
            pcall(UpdatePlayerParagraph)
            task.wait(2)
        end
    end)
end

---------------------------------------------------------------- LOADER

LaunvorUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/d4nteenc-hub/Launvor-Hub/refs/heads/main/LaunvorUI.lua"))()

if not IsSupportedPlace() then
    if WasAutoExecuted() then
        ApplyAutoExecute(true)
        return
    end

    Notif("Unsupported place (PlaceId " .. game.PlaceId .. "), script stopped", "x")
    return
end

local Loading = LaunvorUI:Loading({
    Title = "Launvor Hub",
    Logo = LogoId,
})

Loading:Set(0.2, "Loading icons")
LaunvorUI:LoadIcons()
Loading:Set(0.5, "Building interface")

Window = LaunvorUI:CreateWindow({
    Title = "Launvor Hub",
    Icon = "gamepad-2",
    Image = IconId,
    Author = "Dead Rails",
})

Window:Tag({
    Title = "v2.1",
})

Window:EditOpenButton({
    Image = IconId,
    Icon = "gamepad-2",
    Draggable = true,
})

Window:OnClose(MarkClosed)
Window:OnClose(ApplyAutoExecute, false)
Window:OnClose(ApplyAntiAfk, false)
Window:OnClose(ApplyFpsBooster, false)
Window:OnClose(ApplyInstantPrompt, false)
Window:OnClose(ApplyKillAura, false)

---------------------------------------------------------------- TAB HOME

local HomeTab = Window:Tab({
    Title = "Home",
    Icon = "house",
})

HomeTab:Banner({
    Title = "Launvor Hub",
    Image = BannerId,
})

HomeTab:Section({
    Title = "Community",
})

HomeTab:Button({
    Title = "Copy Discord Link",
    Icon = "message-circle",
    Desc = "Join Launvor Community: ideas, bug reports and chat",
    Justify = "Center",
    Callback = CopyDiscord,
})

HomeTab:Section({
    Title = "Information",
})

GameParagraph = HomeTab:Paragraph({
    Title = "Game",
    Icon = "gamepad-2",
    Desc = "Loading",
})

ServerParagraph = HomeTab:Paragraph({
    Title = "Server",
    Icon = "users",
    Desc = "Loading",
})

PlayerParagraph = HomeTab:Paragraph({
    Title = "Player",
    Icon = "user",
    Desc = "Loading",
})

StartHomeInfo()

---------------------------------------------------------------- TAB COMBAT

local CombatTab = Window:Tab({
    Title = "Combat",
    Icon = "swords",
})

CombatTab:Section({
    Title = "Kill Aura",
})

KillAuraToggle = CombatTab:Toggle({
    Title = "Kill Aura",
    Icon = "swords",
    Desc = "Hold a melee weapon",
    Value = RegisterSetting("Combat", "KillAura", false, ApplyKillAura),
    Callback = SetKillAura,
})

Elements.KillAura = KillAuraToggle

KillAuraModeDropdown = CombatTab:Dropdown({
    Title = "Target",
    Values = { "One", "All" },
    Value = RegisterSetting("Combat", "KillAuraMode", "One"),
    Callback = SetKillAuraMode,
})

Elements.KillAuraMode = KillAuraModeDropdown

KillAuraRangeSlider = CombatTab:Slider({
    Title = "Range",
    Step = 1,
    Value = { Min = 5, Max = 40, Default = RegisterSetting("Combat", "KillAuraRange", 15) },
    Callback = SetKillAuraRange,
})

Elements.KillAuraRange = KillAuraRangeSlider

KillAuraDelaySlider = CombatTab:Slider({
    Title = "Hit Delay",
    Step = 0.05,
    Value = { Min = 0.1, Max = 2, Default = RegisterSetting("Combat", "KillAuraDelay", 0.3) },
    Callback = SetKillAuraDelay,
})

Elements.KillAuraDelay = KillAuraDelaySlider

ChargedHitToggle = CombatTab:Toggle({
    Title = "Charged Hit (Experimental)",
    Desc = "Sends every hit as a fully charged one",
    Value = RegisterSetting("Combat", "ChargedHit", false),
    Callback = SetChargedHit,
})

Elements.ChargedHit = ChargedHitToggle

CombatTab:Section({
    Title = "Default",
})

CombatTab:Button({
    Title = "Reset to Default",
    Icon = "rotate-ccw",
    Variant = "Secondary",
    Justify = "Center",
    Callback = CreateResetCallback("Combat"),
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
    Icon = "coffee",
    Desc = "Prevents the idle kick while you are away",
    Value = RegisterSetting("Setting", "AntiAfk", true, ApplyAntiAfk),
    Callback = SetAntiAfk,
})

Elements.AntiAfk = AntiAfkToggle

AutoExecuteToggle = SettingTab:Toggle({
    Title = "Auto Execute",
    Icon = "rotate-cw",
    Desc = "Runs this script again after you teleport",
    Value = WasAutoExecuted(),
    Callback = SetAutoExecute,
})

RegisterSetting("Setting", "AutoExecute", false, ApplyAutoExecute)
Elements.AutoExecute = AutoExecuteToggle

InstantPromptToggle = SettingTab:Toggle({
    Title = "Instant Interact",
    Icon = "hand",
    Desc = "Interaction buttons work without holding",
    Value = RegisterSetting("Setting", "InstantPrompt", false, ApplyInstantPrompt),
    Callback = SetInstantPrompt,
})

Elements.InstantPrompt = InstantPromptToggle

SettingTab:Section({
    Title = "Performance",
})

FpsBoosterToggle = SettingTab:Toggle({
    Title = "FPS Booster",
    Icon = "zap",
    Desc = "Turns off particles, trails, beams and post effects, and lowers graphics quality",
    Value = RegisterSetting("Setting", "FpsBooster", false, ApplyFpsBooster),
    Callback = SetFpsBooster,
})

Elements.FpsBooster = FpsBoosterToggle

SettingTab:Section({
    Title = "Interface",
})

UiSizeDropdown = SettingTab:Dropdown({
    Title = "UI Size",
    Icon = "maximize",
    Desc = "Size of the window",
    Values = LaunvorUI.SizeNames,
    Value = RegisterSetting("Setting", "UiSize", "Medium", ApplyUiSize),
    Callback = SetUiSize,
})

Elements.UiSize = UiSizeDropdown

ThemeDropdown = SettingTab:Dropdown({
    Title = "Theme",
    Icon = "palette",
    Desc = "Colors of the window",
    Values = LaunvorUI.ThemeNames,
    Value = RegisterSetting("Setting", "Theme", "Launvor", ApplyTheme),
    Callback = SetTheme,
})

Elements.Theme = ThemeDropdown

SettingTab:Section({
    Title = "Default",
})

SettingTab:Button({
    Title = "Reset to Default",
    Icon = "rotate-ccw",
    Variant = "Secondary",
    Desc = "Restores every setting in this tab",
    Justify = "Center",
    Callback = CreateResetCallback("Setting"),
})

---------------------------------------------------------------- TAB CONFIG

local ConfigTab = Window:Tab({
    Title = "Config",
    Icon = "save",
})

Loading:Set(0.75, "Loading config")
InitConfig()

ConfigTab:Section({
    Title = "Create",
})

ConfigTab:Input({
    Title = "New Config Name",
    Icon = "file-pen",
    Placeholder = "e.g. farm-1",
    Value = "",
    Save = false,
    Callback = SetNewName,
})

ConfigTab:Button({
    Title = "Create New Config",
    Icon = "plus",
    Justify = "Center",
    Callback = CreateNewConfig,
})

ConfigTab:Section({
    Title = "Manage",
})

ConfigDropdown = ConfigTab:Dropdown({
    Title = "Saved Configs",
    Icon = "folder",
    Desc = "Select a saved config",
    Values = ConfigManager:AllConfigs(),
    Value = Selected,
    Save = false,
    Callback = SelectConfig,
})

ConfigTab:Button({
    Title = "Save Selected Config",
    Icon = "save",
    Justify = "Center",
    Callback = SaveSelectedConfig,
})

ConfigTab:Button({
    Title = "Load Config",
    Icon = "download",
    Justify = "Center",
    Callback = LoadSelectedConfig,
})

AutoToggle = ConfigTab:Toggle({
    Title = "Auto Load",
    Icon = "power",
    Desc = "Loads the selected config every time the script runs",
    Value = Selected ~= nil and ReadAuto() == Selected,
    Save = false,
    Callback = SetAutoLoad,
})

ConfigTab:Section({
    Title = "Delete",
})

ConfigTab:Button({
    Title = "Delete Config",
    Icon = "trash",
    Variant = "Secondary",
    Justify = "Center",
    Callback = DeleteSelectedConfig,
})

ConfigTab:Button({
    Title = "Delete All Configs",
    Desc = "Deletes every saved config",
    Icon = "trash-2",
    Variant = "Secondary",
    Justify = "Center",
    Callback = ConfirmDeleteAllConfigs,
})

FinishConfigSetup()

Loading:Finish()
