local StarterGui = game:GetService("StarterGui")

local BaseUrl = "https://raw.githubusercontent.com/d4nteenc-hub/Launvor-Hub/refs/heads/main/"
local DiscordUrl = "https://discord.gg/fyEfwUa25w"
local Scripts = {
    [116495829188952] = "DeadRails-Lobby.lua",
    [70876832253163] = "DeadRails-InGame.lua",
}

---------------------------------------------------------------- FUNCTIONS

---------------- Loader

local function LoadScript(file)
    loadstring(game:HttpGet(BaseUrl .. file))()
end

---------------- Unsupported

local function NotifyUnsupported()
    pcall(setclipboard, DiscordUrl)
    pcall(StarterGui.SetCore, StarterGui, "SendNotification", {
        Title = "Launvor Hub",
        Text = "Game not supported yet. Discord link copied.",
        Duration = 6,
    })
end

---------------------------------------------------------------- LOADER

if not game:IsLoaded() then
    game.Loaded:Wait()
end

if Scripts[game.PlaceId] then
    LoadScript(Scripts[game.PlaceId])
else
    NotifyUnsupported()
end
