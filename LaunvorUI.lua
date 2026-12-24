local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ContentProvider = game:GetService("ContentProvider")

local LucideUrl = "https://github.com/latte-soft/lucide-roblox/releases/latest/download/lucide-roblox.luau"

local Blue = Color3.fromHex("#3b82f6")
local Back = Color3.fromHex("#0f1013")
local Strip = Color3.fromHex("#181a1f")
local Panel = Color3.fromHex("#181a1f")
local Field = Color3.fromHex("#262a33")
local Line = Color3.fromHex("#262931")
local White = Color3.fromHex("#f4f5f7")
local Muted = Color3.fromHex("#8d93a1")

local Regular = Enum.Font.BuilderSans
local Medium = Enum.Font.BuilderSansMedium
local Bold = Enum.Font.BuilderSansBold

local Width, Height = 460, 318
local Sizes = { Small = 0.78, Medium = 0.98, Large = 1.18 }

local LaunvorUI = {}
LaunvorUI.ThemeNames = { "Launvor", "Nord", "Dracula", "Catppuccin", "Tokyo Night" }
LaunvorUI.SizeNames = { "Small", "Medium", "Large" }
local Window = {}
Window.__index = Window
local Tab = {}
Tab.__index = Tab

local Lucide
local LucideTried = false
local Gui
local NotifyHolder

---------------------------------------------------------------- THEME

local Themes = {
    Launvor = { "#3b82f6", "#0f1013", "#181a1f", "#262a33", "#262931", "#f4f5f7", "#8d93a1" },
    Nord = { "#5e81ac", "#2e3440", "#3b4252", "#434c5e", "#4c566a", "#eceff4", "#aab3c5" },
    Dracula = { "#9871e0", "#21222c", "#282a36", "#44475a", "#383a4a", "#f8f8f2", "#9ea3c0" },
    Catppuccin = { "#6c8fe0", "#181825", "#1e1e2e", "#313244", "#2b2c3d", "#cdd6f4", "#9399b2" },
    ["Tokyo Night"] = { "#5a7fd6", "#16161e", "#1a1b26", "#292e42", "#252a3c", "#c0caf5", "#787c99" },
}

local ColorProperties = {
    Frame = { "BackgroundColor3" },
    ScrollingFrame = { "BackgroundColor3", "ScrollBarImageColor3" },
    TextButton = { "BackgroundColor3", "TextColor3" },
    TextLabel = { "BackgroundColor3", "TextColor3" },
    TextBox = { "BackgroundColor3", "TextColor3", "PlaceholderColor3" },
    ImageLabel = { "BackgroundColor3", "ImageColor3" },
    UIStroke = { "Color" },
}

local function Palette()
    return { Blue, Back, Strip, Field, Line, White, Muted, Blue:Lerp(White, 0.25) }
end

function LaunvorUI:SetTheme(name)
    local theme = Themes[name]

    if not theme then
        return
    end

    local old = Palette()

    Blue = Color3.fromHex(theme[1])
    Back = Color3.fromHex(theme[2])
    Strip = Color3.fromHex(theme[3])
    Panel = Strip
    Field = Color3.fromHex(theme[4])
    Line = Color3.fromHex(theme[5])
    White = Color3.fromHex(theme[6])
    Muted = Color3.fromHex(theme[7])

    if not Gui then
        return
    end

    local new = Palette()
    local swap = {}

    for index, color in ipairs(old) do
        swap[color:ToHex()] = new[index]
    end

    for _, object in ipairs(Gui:GetDescendants()) do
        for _, property in ipairs(ColorProperties[object.ClassName] or {}) do
            local color = swap[object[property]:ToHex()]

            if color then
                object[property] = color
            end
        end
    end
end

---------------------------------------------------------------- HELPERS

local function New(className, props, children)
    local object = Instance.new(className)

    if className ~= "ScreenGui" and not className:find("^UI") then
        object.BorderSizePixel = 0
    end

    for key, value in pairs(props or {}) do
        object[key] = value
    end

    for _, child in ipairs(children or {}) do
        child.Parent = object
    end

    return object
end

local function Corner(radius)
    return New("UICorner", { CornerRadius = UDim.new(0, radius) })
end

local function Stroke(color)
    return New("UIStroke", { Color = color, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

local function Pad(x, y)
    return New("UIPadding", {
        PaddingLeft = UDim.new(0, x),
        PaddingRight = UDim.new(0, x),
        PaddingTop = UDim.new(0, y),
        PaddingBottom = UDim.new(0, y),
    })
end

local function List(direction, spacing, props)
    local layout = New("UIListLayout", {
        FillDirection = direction,
        Padding = UDim.new(0, spacing),
        SortOrder = Enum.SortOrder.LayoutOrder,
    })

    for key, value in pairs(props or {}) do
        layout[key] = value
    end

    return layout
end

local function Label(text, size, props)
    local label = New("TextLabel", {
        BackgroundTransparency = 1,
        Font = Regular,
        Text = tostring(text or ""),
        TextSize = size,
        TextColor3 = White,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.new(1, 0, 0, 0),
    })

    for key, value in pairs(props or {}) do
        label[key] = value
    end

    return label
end

local function GetLucide()
    if not LucideTried then
        LucideTried = true

        local ok, result = pcall(function()
            return loadstring(game:HttpGet(LucideUrl))()
        end)

        if ok then
            Lucide = result
        end
    end

    return Lucide
end

local function Icon(parent, name, size, props)
    local library = name and GetLucide()

    if not library then
        return nil
    end

    local ok, asset = pcall(library.GetAsset, name, 48)

    if not ok or not asset then
        return nil
    end

    local image = New("ImageLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(size, size),
        Image = asset.Url,
        ImageRectSize = asset.ImageRectSize,
        ImageRectOffset = asset.ImageRectOffset,
        ImageColor3 = White,
    })

    for key, value in pairs(props or {}) do
        image[key] = value
    end

    image.Parent = parent

    return image
end

local function Run(callback, ...)
    if callback then
        task.spawn(callback, ...)
    end
end

local function Tween(object, duration, goal, style, direction)
    TweenService:Create(
        object,
        TweenInfo.new(duration, style or Enum.EasingStyle.Quart, direction or Enum.EasingDirection.Out),
        goal
    ):Play()
end

local function ImageUrl(id, size)
    if type(id) == "number" and id > 0 then
        return "rbxthumb://type=Asset&id=" .. id .. "&w=" .. size .. "&h=" .. size
    end

    return type(id) == "string" and id ~= "" and id or nil
end

local function PopIn(object, from)
    local scale = New("UIScale", { Scale = from, Parent = object })
    Tween(scale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
end

local function GetGui()
    if Gui and Gui.Parent then
        return Gui
    end

    Gui = New("ScreenGui", {
        Name = "LaunvorUI",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        DisplayOrder = 999,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    })

    local ok = pcall(function()
        Gui.Parent = type(gethui) == "function" and gethui() or game:GetService("CoreGui")
    end)

    if not ok then
        Gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
    end

    NotifyHolder = New("Frame", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -12, 0, 48),
        Size = UDim2.new(0, 240, 1, -60),
        ZIndex = 50,
        Parent = Gui,
    }, { List(Enum.FillDirection.Vertical, 6) })

    return Gui
end

---------------------------------------------------------------- NOTIFY

function LaunvorUI:Notify(config)
    GetGui()

    local card = New("Frame", {
        BackgroundColor3 = Strip,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Parent = NotifyHolder,
    }, {
        Corner(14),
        Stroke(Field),
        Pad(14, 11),
        List(Enum.FillDirection.Vertical, 1),
        Label(config.Title, 14, { Font = Bold, LayoutOrder = 1 }),
        Label(config.Content, 13, { TextColor3 = Muted, LayoutOrder = 2 }),
    })

    PopIn(card, 0.7)

    task.delay(config.Duration or 3, function()
        card:Destroy()
    end)
end

---------------------------------------------------------------- POPUP

function LaunvorUI:Popup(config)
    local overlay = New("TextButton", {
        AutoButtonColor = false,
        Text = "",
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 0.45,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 40,
        Parent = GetGui(),
    })

    local card = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(290, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = Back,
        Parent = overlay,
    }, {
        Corner(16),
        Stroke(Field),
        Pad(18, 16),
        List(Enum.FillDirection.Vertical, 8),
        Label(config.Title, 16, { Font = Bold, LayoutOrder = 1 }),
        Label(config.Content, 13, { TextColor3 = Muted, LayoutOrder = 2 }),
    })

    overlay.BackgroundTransparency = 1
    Tween(overlay, 0.18, { BackgroundTransparency = 0.45 })
    PopIn(card, 0.88)

    local row = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 32),
        LayoutOrder = 3,
        Parent = card,
    }, {
        List(Enum.FillDirection.Horizontal, 6, { HorizontalAlignment = Enum.HorizontalAlignment.Right }),
    })

    for index, info in ipairs(config.Buttons or {}) do
        local button = New("TextButton", {
            BackgroundColor3 = info.Variant == "Primary" and Blue or Field,
            Font = Medium,
            Text = info.Title,
            TextSize = 14,
            TextColor3 = White,
            Size = UDim2.fromOffset(88, 32),
            LayoutOrder = index,
            Parent = row,
        }, { Corner(10) })

        button.Activated:Connect(function()
            overlay:Destroy()
            Run(info.Callback)
        end)
    end
end

---------------------------------------------------------------- LOADING

function LaunvorUI:LoadIcons()
    return GetLucide() ~= nil
end

function LaunvorUI:Loading(config)
    local card = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(320, 160),
        BackgroundColor3 = Back,
        ZIndex = 30,
        Parent = GetGui(),
    }, { Corner(18), Stroke(Field) })

    local url = ImageUrl(config.Logo, 420)

    if url then
        New("ImageLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(20, 18),
            Size = UDim2.new(1, -40, 0, 78),
            Image = url,
            ScaleType = Enum.ScaleType.Crop,
            Parent = card,
        })
    else
        Label(config.Title, 26, {
            Font = Bold,
            TextXAlignment = Enum.TextXAlignment.Center,
            AutomaticSize = Enum.AutomaticSize.None,
            Position = UDim2.fromOffset(0, 40),
            Size = UDim2.new(1, 0, 0, 32),
            Parent = card,
        })
    end

    local status = Label("Starting", 13, {
        TextColor3 = Muted,
        AutomaticSize = Enum.AutomaticSize.None,
        Position = UDim2.fromOffset(22, 112),
        Size = UDim2.new(1, -90, 0, 16),
        Parent = card,
    })

    local percent = Label("0%", 14, {
        Font = Bold,
        TextColor3 = Blue,
        TextXAlignment = Enum.TextXAlignment.Right,
        AutomaticSize = Enum.AutomaticSize.None,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -22, 0, 112),
        Size = UDim2.fromOffset(50, 16),
        Parent = card,
    })

    local track = New("Frame", {
        BackgroundColor3 = Field,
        Position = UDim2.fromOffset(22, 136),
        Size = UDim2.new(1, -44, 0, 6),
        Parent = card,
    }, { Corner(3) })

    local fill = New("Frame", {
        BackgroundColor3 = Blue,
        Size = UDim2.fromScale(0, 1),
        Parent = track,
    }, { Corner(3) })

    local scale = New("UIScale", { Scale = 0.85, Parent = card })
    Tween(scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)

    local loading = {}

    LaunvorUI.ActiveLoading = loading

    function loading:Set(progress, text)
        status.Text = text or status.Text
        percent.Text = math.floor(progress * 100 + 0.5) .. "%"
        Tween(fill, 0.2, { Size = UDim2.fromScale(progress, 1) })
    end

    function loading:Finish()
        local window = self.Window

        if window then
            self:Set(0.9, "Loading images")
            pcall(ContentProvider.PreloadAsync, ContentProvider, { window.Main, window.OpenButton })
        end

        self:Set(1, "Ready")
        task.wait(0.25)
        Tween(scale, 0.18, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
        task.wait(0.18)

        card:Destroy()
        LaunvorUI.ActiveLoading = nil

        if window and not window.Destroyed then
            window:Open()
        end
    end

    task.delay(25, function()
        if LaunvorUI.ActiveLoading == loading then
            loading:Finish()
        end
    end)

    return loading
end

---------------------------------------------------------------- ANIMATION

local function OpenTarget(window)
    local position = window.OpenButton.Position

    return UDim2.new(position.X.Scale, position.X.Offset, position.Y.Scale, position.Y.Offset + 23)
end

function Window:Open()
    self.Main.Visible = true
    self.Scale.Scale = self.BaseScale * 0.85
    Tween(self.Scale, 0.25, { Scale = self.BaseScale }, Enum.EasingStyle.Back)
end

function Window:Minimize()
    if self.Animating then
        return
    end

    self.Animating = true

    local home = self.Main.Position

    Tween(self.Main, 0.22, { Position = OpenTarget(self) }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
    Tween(self.Scale, 0.22, { Scale = 0.08 }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)

    task.delay(0.22, function()
        self.Main.Visible = false
        self.Main.Position = home
        self.OpenButton.Visible = true
        self.OpenScale.Scale = 0.4
        Tween(self.OpenScale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
        self.Animating = false
    end)
end

function Window:Restore()
    if self.Animating then
        return
    end

    self.Animating = true

    local home = self.Main.Position

    self.OpenButton.Visible = false
    self.Main.Position = OpenTarget(self)
    self.Scale.Scale = 0.08
    self.Main.Visible = true

    Tween(self.Main, 0.25, { Position = home })
    Tween(self.Scale, 0.25, { Scale = self.BaseScale })

    task.delay(0.25, function()
        self.Animating = false
    end)
end

function Window:Close()
    if self.Animating then
        return
    end

    self.Animating = true

    Tween(self.Scale, 0.18, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)

    task.delay(0.18, function()
        self:Destroy()
    end)
end

---------------------------------------------------------------- DRAG

function Window:Connect(signal, handler)
    local connection = signal:Connect(handler)
    table.insert(self.Connections, connection)

    return connection
end

function Window:Draggable(object, onStart, onMove, onEnd, mouseOnly)
    self:Connect(object.InputBegan, function(input)
        local kind = input.UserInputType
        local isTouch = kind == Enum.UserInputType.Touch

        if kind ~= Enum.UserInputType.MouseButton1 and (mouseOnly or not isTouch) then
            return
        end

        self.Drag = { Input = input, Touch = isTouch, Start = input.Position, Move = onMove, End = onEnd }

        if onStart then
            onStart(input)
        end
    end)
end

function Window:ListenDrag()
    self:Connect(UserInputService.InputChanged, function(input)
        local drag = self.Drag

        if not drag then
            return
        end

        local matches

        if drag.Touch then
            matches = input == drag.Input
        else
            matches = input.UserInputType == Enum.UserInputType.MouseMovement
        end

        if matches then
            drag.Move(input.Position - drag.Start, input.Position)
        end
    end)

    self:Connect(UserInputService.InputEnded, function(input)
        local drag = self.Drag

        if not drag then
            return
        end

        if input == drag.Input or (not drag.Touch and input.UserInputType == Enum.UserInputType.MouseButton1) then
            self.Drag = nil

            if drag.End then
                drag.End()
            end
        end
    end)
end

local function Offset(origin, delta)
    return UDim2.new(origin.X.Scale, origin.X.Offset + delta.X, origin.Y.Scale, origin.Y.Offset + delta.Y)
end

---------------------------------------------------------------- CONFIG

local ConfigManager = {}
ConfigManager.__index = ConfigManager

function ConfigManager:SetPath(path)
    self.Path = path:gsub("/+$", "") .. "/"
end

function ConfigManager:File(name)
    return self.Path .. name:gsub('[\\/:*?"<>|]', "_") .. ".json"
end

function ConfigManager:AllConfigs()
    local names = {}
    local ok, files = pcall(listfiles, self.Path:sub(1, -2))

    if ok and type(files) == "table" then
        for _, file in ipairs(files) do
            local name = file:match("([^/\\]+)%.json$")

            if name then
                table.insert(names, name)
            end
        end
    end

    table.sort(names)

    return names
end

function ConfigManager:Config(name)
    local manager = self
    local config = {}

    function config:Save()
        local data = {}

        for _, item in ipairs(manager.Window.Elements) do
            data[item.Key] = item.Element.Value
        end

        return (pcall(function()
            writefile(manager:File(name), HttpService:JSONEncode(data))
        end))
    end

    function config:Load()
        local ok, data = pcall(function()
            return HttpService:JSONDecode(readfile(manager:File(name)))
        end)

        if not ok or type(data) ~= "table" then
            return false, "config cannot be read"
        end

        for _, toggles in ipairs({ false, true }) do
            for _, item in ipairs(manager.Window.Elements) do
                local value = data[item.Key]

                if value ~= nil and (item.Element.IsToggle == true) == toggles then
                    item.Element:Set(value)
                end
            end
        end

        return true
    end

    return config
end

ConfigManager.CreateConfig = ConfigManager.Config

function ConfigManager:DeleteConfig(name)
    local ok, err = pcall(delfile, self:File(name))

    return ok, err
end

---------------------------------------------------------------- WINDOW

function LaunvorUI:CreateWindow(config)
    local environment = type(getgenv) == "function" and getgenv() or _G

    if environment.LaunvorWindow then
        pcall(environment.LaunvorWindow.Destroy, environment.LaunvorWindow)
    end

    local window = setmetatable({
        Connections = {},
        CloseHooks = {},
        Tabs = {},
        Title = config.Title or "Launvor Hub",
        OpenDraggable = true,
        Elements = {},
    }, Window)

    window.ConfigManager = setmetatable({ Window = window, Path = "launvor/configs/" }, ConfigManager)

    environment.LaunvorWindow = window

    local gui = GetGui()
    window:ListenDrag()

    local scale = New("UIScale")

    local main = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(Width, Height),
        BackgroundColor3 = Back,
        ClipsDescendants = true,
        Visible = LaunvorUI.ActiveLoading == nil,
        Parent = gui,
    }, { Corner(18), Stroke(Field), scale })

    window.Main = main
    window.Scale = scale
    window.BaseScale = 1

    if LaunvorUI.ActiveLoading then
        LaunvorUI.ActiveLoading.Window = window
    end

    local function Rescale()
        local camera = workspace.CurrentCamera

        if camera then
            local view = camera.ViewportSize
            local fit = math.min((view.X - 20) / Width, (view.Y - 20) / Height)
            window.BaseScale = math.clamp(math.min(Sizes[window.SizeName] or Sizes.Medium, fit), 0.5, 1.2)
            scale.Scale = window.BaseScale
        end
    end

    window.Rescale = Rescale
    Rescale()

    if workspace.CurrentCamera then
        window:Connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), Rescale)
    end

    local topBar = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 50),
        Active = true,
        Parent = main,
    })

    local mainOrigin

    window:Draggable(topBar, function()
        mainOrigin = main.Position
    end, function(delta)
        main.Position = Offset(mainOrigin, delta)
    end)

    local badge = New("Frame", {
        BackgroundColor3 = Blue,
        Position = UDim2.fromOffset(14, 9),
        Size = UDim2.fromOffset(34, 34),
        Parent = topBar,
    }, { Corner(11) })

    local badgeUrl = ImageUrl(config.Image, 150)

    if badgeUrl then
        badge.BackgroundTransparency = 1
        New("ImageLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Image = badgeUrl,
            Parent = badge,
        }, { Corner(11) })
    else
        Icon(badge, config.Icon, 20, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
    end

    Label(window.Title, 18, {
        Font = Bold,
        TextWrapped = false,
        AutomaticSize = Enum.AutomaticSize.None,
        Position = UDim2.fromOffset(58, 9),
        Size = UDim2.fromOffset(240, 20),
        Parent = topBar,
    })

    Label(config.Author or "", 13, {
        TextColor3 = Muted,
        TextWrapped = false,
        AutomaticSize = Enum.AutomaticSize.None,
        Position = UDim2.fromOffset(58, 29),
        Size = UDim2.fromOffset(240, 15),
        Parent = topBar,
    })

    local function TopButton(offset, iconName, fallback)
        local button = New("TextButton", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, offset, 0, 10),
            Size = UDim2.fromOffset(30, 30),
            BackgroundTransparency = 1,
            Font = Bold,
            Text = "",
            TextSize = 15,
            TextColor3 = White,
            Parent = topBar,
        }, { Corner(7) })

        local icon = Icon(button, iconName, 17, {
            ImageColor3 = Muted,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
        })

        if not icon then
            button.Text = fallback
        end

        return button
    end

    window.CloseButton = TopButton(-10, "x", "X")
    window.MinimizeButton = TopButton(-46, "minus", "-")

    local footer = New("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 0, 1, -28),
        Size = UDim2.new(1, 0, 0, 28),
        Parent = main,
    })

    local player = Players.LocalPlayer

    New("ImageLabel", {
        BackgroundColor3 = Field,
        Position = UDim2.fromOffset(16, 5),
        Size = UDim2.fromOffset(18, 18),
        Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(player.UserId) .. "&w=48&h=48",
        Parent = footer,
    }, { Corner(9) })

    Label(player.DisplayName, 13, {
        TextWrapped = false,
        TextTruncate = Enum.TextTruncate.AtEnd,
        AutomaticSize = Enum.AutomaticSize.None,
        Position = UDim2.fromOffset(40, 1),
        Size = UDim2.new(0.6, -40, 1, 0),
        Parent = footer,
    })

    window.VersionLabel = Label("", 12, {
        TextColor3 = Muted,
        TextXAlignment = Enum.TextXAlignment.Right,
        AutomaticSize = Enum.AutomaticSize.None,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -16, 0, 1),
        Size = UDim2.new(0.4, 0, 1, 0),
        Parent = footer,
    })

    local strip = New("Frame", {
        BackgroundColor3 = Strip,
        Position = UDim2.fromOffset(12, 54),
        Size = UDim2.new(1, -24, 0, 36),
        Parent = main,
    }, { Corner(12) })

    local tabBar = New("ScrollingFrame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.X,
        ScrollingDirection = Enum.ScrollingDirection.X,
        ScrollBarThickness = 0,
        Active = true,
        Parent = strip,
    }, { List(Enum.FillDirection.Horizontal, 0) })

    window.TabBar = tabBar

    local canvasStart = 0

    window.StartTabDrag = function()
        window.TabDragged = false
        canvasStart = tabBar.CanvasPosition.X
    end

    window.MoveTabDrag = function(delta)
        if math.abs(delta.X) > 6 then
            window.TabDragged = true
        end

        tabBar.CanvasPosition = Vector2.new(canvasStart - delta.X / scale.Scale, 0)
    end

    window:Draggable(tabBar, window.StartTabDrag, window.MoveTabDrag, nil, true)

    window:Connect(tabBar.InputChanged, function(input)
        if input.UserInputType == Enum.UserInputType.MouseWheel then
            tabBar.CanvasPosition = Vector2.new(tabBar.CanvasPosition.X - input.Position.Z * 50, 0)
        end
    end)

    window.Body = New("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 94),
        Size = UDim2.new(1, 0, 1, -122),
        Parent = main,
    })

    local openButton = New("TextButton", {
        Text = "",
        Visible = false,
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 12),
        Size = UDim2.fromOffset(46, 46),
        BackgroundColor3 = Blue,
        Parent = gui,
    }, { Corner(12) })

    window.OpenButton = openButton
    window.OpenScale = New("UIScale", { Parent = openButton })

    local openDragged = false
    local openOrigin

    window:Draggable(openButton, function()
        openDragged = false
        openOrigin = openButton.Position
    end, function(delta)
        if window.OpenDraggable and delta.Magnitude > 6 then
            openDragged = true
            openButton.Position = Offset(openOrigin, delta)
        end
    end)

    window:SetOpenIcon(nil, config.Icon)

    openButton.Activated:Connect(function()
        if not openDragged then
            window:Restore()
        end
    end)

    window.MinimizeButton.Activated:Connect(function()
        window:Minimize()
    end)

    window.CloseButton.Activated:Connect(function()
        LaunvorUI:Popup({
            Title = "Close " .. window.Title,
            Content = "All running features will be stopped.",
            Buttons = {
                { Title = "Cancel" },
                {
                    Title = "Close",
                    Variant = "Primary",
                    Callback = function()
                        window:Close()
                    end,
                },
            },
        })
    end)

    return window
end

function Window:SetOpenIcon(image, iconName)
    local old = self.OpenButton:FindFirstChild("OpenIcon")

    if old then
        old:Destroy()
    end

    local url = ImageUrl(image, 150)

    self.OpenButton.Text = ""
    self.OpenButton.BackgroundTransparency = url and 1 or 0

    local center = {
        Name = "OpenIcon",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
    }

    if url then
        center.BackgroundTransparency = 1
        center.Size = UDim2.fromScale(1, 1)
        center.Image = url
        center.Parent = self.OpenButton
        New("ImageLabel", center, { Corner(12) })
    elseif not Icon(self.OpenButton, iconName, 24, center) then
        self.OpenButton.Text = "L"
        self.OpenButton.TextColor3 = White
        self.OpenButton.TextSize = 22
        self.OpenButton.Font = Bold
    end
end

function Window:EditOpenButton(config)
    self.OpenDraggable = config.Draggable ~= false
    self:SetOpenIcon(config.Image, config.Icon)
end

function Window:SetSize(name)
    if Sizes[name] then
        self.SizeName = name
        self.Rescale()
    end
end

function Window:Tag(config)
    self.VersionLabel.Text = config.Title
end

function Window:OnClose(callback, ...)
    table.insert(self.CloseHooks, { callback, table.pack(...) })
end

function Window:Destroy()
    if self.Destroyed then
        return
    end

    self.Destroyed = true

    for _, hook in ipairs(self.CloseHooks) do
        pcall(hook[1], table.unpack(hook[2], 1, hook[2].n))
    end

    for _, connection in ipairs(self.Connections) do
        connection:Disconnect()
    end

    if Gui then
        Gui:Destroy()
        Gui = nil
    end
end

---------------------------------------------------------------- TAB

function Window:Select(tab)
    self.Current = tab

    for _, other in ipairs(self.Tabs) do
        local active = other == tab

        other.Page.Visible = active
        other.Highlight.Visible = active
        other.Text.TextColor3 = active and White or Muted

        if other.Image then
            other.Image.ImageColor3 = active and White or Muted
        end
    end
end

function Tab:Select()
    self.Window:Select(self)
end

function Window:Tab(config)
    local tab = setmetatable({ Window = self, Order = 0, Title = config.Title, Dividers = {} }, Tab)

    local button = New("TextButton", {
        BackgroundTransparency = 1,
        Text = "",
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        LayoutOrder = #self.Tabs + 1,
        Parent = self.TabBar,
    })

    local content = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        ZIndex = 2,
        Parent = button,
    }, {
        Pad(18, 0),
        List(Enum.FillDirection.Horizontal, 6, { VerticalAlignment = Enum.VerticalAlignment.Center }),
    })

    tab.Image = Icon(content, config.Icon, 14, { LayoutOrder = 1 })

    tab.Text = Label(config.Title, 14, {
        Font = Medium,
        TextWrapped = false,
        AutomaticSize = Enum.AutomaticSize.XY,
        Size = UDim2.fromOffset(0, 0),
        LayoutOrder = 2,
        Parent = content,
    })

    tab.Highlight = New("Frame", {
        BackgroundColor3 = Blue,
        Position = UDim2.fromOffset(4, 4),
        Size = UDim2.new(1, -8, 1, -8),
        Parent = button,
    }, { Corner(9) })

    New("Frame", {
        BackgroundColor3 = Field,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.fromScale(1, 0.5),
        Size = UDim2.fromOffset(1, 14),
        Parent = button,
    })

    tab.Page = New("ScrollingFrame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = Blue,
        Visible = false,
        Parent = self.Body,
    }, { Pad(12, 4), List(Enum.FillDirection.Vertical, 8) })

    self:Draggable(button, self.StartTabDrag, self.MoveTabDrag, nil, true)

    button.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch then
            self.TabDragged = false
        end
    end)

    button.Activated:Connect(function()
        if not self.TabDragged then
            self:Select(tab)
        end
    end)

    table.insert(self.Tabs, tab)

    self:Select(self.Current or tab)

    return tab
end

---------------------------------------------------------------- ELEMENTS

function Tab:Register(config, element)
    if config.Save ~= false then
        table.insert(self.Window.Elements, { Key = self.Title .. "/" .. config.Title, Element = element })
    end
end

function Tab:NewGroup()
    self.Order += 1
    self.Count = 0

    self.Group = New("Frame", {
        BackgroundColor3 = Panel,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = self.Order,
        Parent = self.Page,
    }, { Corner(14), List(Enum.FillDirection.Vertical, 0, { HorizontalAlignment = Enum.HorizontalAlignment.Center }) })
end

local function Divider(parent, order)
    return New("Frame", {
        BackgroundColor3 = Line,
        Size = UDim2.new(1, -24, 0, 1),
        LayoutOrder = order,
        Parent = parent,
    })
end

function Tab:Add(object)
    if not self.Group then
        self:NewGroup()
    end

    self.Count += 1

    if self.Count > 1 then
        self.Dividers[object] = Divider(self.Group, self.Count * 2 - 1)
    end

    object.LayoutOrder = self.Count * 2
    object.Parent = self.Group

    return object
end

function Tab:Row(config, controlWidth, clickable)
    local row = self:Add(New(clickable and "TextButton" or "Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
    }))

    if clickable then
        row.Text = ""
    end

    local inner = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Parent = row,
    }, { Pad(12, 10), List(Enum.FillDirection.Vertical, 8) })

    local header = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = 1,
        Parent = inner,
    })

    local left = 0

    if config.Icon then
        local tile = New("Frame", {
            BackgroundColor3 = Blue,
            BackgroundTransparency = 0.86,
            Size = UDim2.fromOffset(32, 32),
            Parent = header,
        }, { Corner(10) })

        Icon(tile, config.Icon, 16, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            ImageColor3 = Blue:Lerp(White, 0.25),
        })

        left = 43
    end

    New("Frame", {
        Name = "Text",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(left, 0),
        Size = UDim2.new(1, -(controlWidth + 10 + left), 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Parent = header,
    }, {
        List(Enum.FillDirection.Vertical, 2),
        Label(config.Title, 15, { Font = Medium, LayoutOrder = 1 }),
        Label(config.Desc, 12, { Name = "Description", TextColor3 = Muted, Visible = config.Desc ~= nil, LayoutOrder = 2 }),
    })

    local column = header:FindFirstChild("Text")
    local description = column and column:FindFirstChild("Description")

    return row, header, inner, description
end

function Tab:Section(config)
    self.Order += 1

    Label(config.Title, 14, {
        Font = Bold,
        TextColor3 = Muted,
        AutomaticSize = Enum.AutomaticSize.None,
        Size = UDim2.new(1, 0, 0, 16),
        TextYAlignment = Enum.TextYAlignment.Bottom,
        LayoutOrder = self.Order,
        Parent = self.Page,
    })

    self.Group = nil
end

local function AddVisibility(tab, element, row)
    function element:SetVisible(state)
        row.Visible = state

        if tab.Dividers[row] then
            tab.Dividers[row].Visible = state
        end
    end
end

function Tab:Paragraph(config)
    local _, _, _, description = self:Row(config, 0)
    local element = {}

    function element:SetDesc(text)
        if description then
            description.Text = text
            description.Visible = true
        end
    end

    return element
end

function Tab:Banner(config)
    local frame = New("Frame", {
        BackgroundColor3 = Panel,
        Size = UDim2.new(1, 0, 0, 240),
        LayoutOrder = self.Order + 1,
        Parent = self.Page,
    }, { Corner(14) })

    self.Order += 1
    self.Group = nil

    local url = ImageUrl(config.Image, 420)

    if url then
        New("ImageLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Image = url,
            ScaleType = Enum.ScaleType.Crop,
            Parent = frame,
        }, { Corner(14) })
    else
        Label(config.Title, 24, {
            Font = Bold,
            TextXAlignment = Enum.TextXAlignment.Center,
            AutomaticSize = Enum.AutomaticSize.None,
            Size = UDim2.fromScale(1, 1),
            Parent = frame,
        })
    end
end

function Tab:Button(config)
    if config.Justify ~= "Center" then
        local row, header = self:Row({ Title = config.Title, Desc = config.Desc }, 20, true)

        Icon(header, config.Icon or "chevron-right", 18, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0) })

        row.Activated:Connect(function()
            Run(config.Callback)
        end)

        return
    end

    local holder = self:Add(New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
    }, { Pad(12, 10), List(Enum.FillDirection.Vertical, 6) }))

    local secondary = config.Variant == "Secondary"

    local button = New("TextButton", {
        Text = "",
        BackgroundColor3 = secondary and Field or Blue,
        Size = UDim2.new(1, 0, 0, 38),
        LayoutOrder = 1,
        Parent = holder,
    }, {
        Corner(11),
        List(Enum.FillDirection.Horizontal, 7, {
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Center,
        }),
    })

    Icon(button, config.Icon, 15, { LayoutOrder = 1 })

    Label(config.Title, 15, {
        Font = Bold,
        TextWrapped = false,
        AutomaticSize = Enum.AutomaticSize.XY,
        Size = UDim2.fromOffset(0, 0),
        LayoutOrder = 2,
        Parent = button,
    })

    Label(config.Desc, 12, {
        TextColor3 = Muted,
        TextXAlignment = Enum.TextXAlignment.Center,
        Visible = config.Desc ~= nil,
        LayoutOrder = 2,
        Parent = holder,
    })

    button.Activated:Connect(function()
        Run(config.Callback)
    end)
end

function Tab:Toggle(config)
    local element = { Value = config.Value == true }
    local row, header = self:Row(config, 40, true)
    AddVisibility(self, element, row)

    local track = New("Frame", {
        BackgroundColor3 = element.Value and Blue or Field,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.fromScale(1, 0),
        Size = UDim2.fromOffset(40, 22),
        Parent = header,
    }, { Corner(11) })

    local knob = New("Frame", {
        BackgroundColor3 = White,
        Position = UDim2.fromOffset(element.Value and 20 or 2, 2),
        Size = UDim2.fromOffset(18, 18),
        Parent = track,
    }, { Corner(9) })

    function element:Set(value)
        value = value == true

        if value ~= self.Value then
            self.Value = value

            local info = TweenInfo.new(0.12)
            TweenService:Create(track, info, { BackgroundColor3 = value and Blue or Field }):Play()
            TweenService:Create(knob, info, { Position = UDim2.fromOffset(value and 20 or 2, 2) }):Play()

            Run(config.Callback, value)
        end
    end

    row.Activated:Connect(function()
        element:Set(not element.Value)
    end)

    element.IsToggle = true
    self:Register(config, element)

    if element.Value and config.Save ~= false then
        task.defer(function()
            if element.Value then
                Run(config.Callback, true)
            end
        end)
    end

    return element
end

function Tab:Slider(config)
    local range = config.Value
    local step = config.Step or 1
    local element = { Value = range.Default or range.Min }
    local _, header, inner = self:Row(config, 50)

    local number = Label("", 14, {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.fromScale(1, 0),
        Size = UDim2.fromOffset(50, 0),
        TextXAlignment = Enum.TextXAlignment.Right,
        Parent = header,
    })

    local area = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 18),
        Active = true,
        LayoutOrder = 2,
        Parent = inner,
    })

    local track = New("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.new(1, 0, 0, 4),
        BackgroundColor3 = Field,
        Parent = area,
    })

    local fill = New("Frame", { BackgroundColor3 = Blue, Parent = track })

    local function Render()
        local span = range.Max - range.Min
        fill.Size = UDim2.fromScale(span > 0 and (element.Value - range.Min) / span or 0, 1)
        number.Text = tostring(element.Value)
    end

    function element:Set(value)
        value = math.floor((value - range.Min) / step + 0.5) * step + range.Min
        value = math.clamp(math.floor(value * 1000 + 0.5) / 1000, range.Min, range.Max)

        if value ~= self.Value then
            self.Value = value
            Render()
            Run(config.Callback, value)
        end
    end

    local function FromPosition(position)
        local alpha = math.clamp((position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        element:Set(range.Min + (range.Max - range.Min) * alpha)
    end

    local page = self.Page

    self.Window:Draggable(area, function(input)
        page.ScrollingEnabled = false
        FromPosition(input.Position)
    end, function(_, position)
        FromPosition(position)
    end, function()
        page.ScrollingEnabled = true
    end)

    Render()
    self:Register(config, element)

    return element
end

function Tab:Dropdown(config)
    local element = { Value = config.Value }
    local row, header, inner = self:Row(config, 124)
    AddVisibility(self, element, row)

    local selected = New("TextButton", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.fromScale(1, 0),
        Size = UDim2.fromOffset(124, 30),
        BackgroundColor3 = Field,
        Font = Medium,
        TextSize = 13,
        TextColor3 = White,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Parent = header,
    }, { Corner(10) })

    local chevron = Icon(header, "chevron-down", 14, {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -8, 0, 8),
        ImageColor3 = Muted,
        ZIndex = 2,
    })

    local options = New("Frame", {
        BackgroundColor3 = Strip,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Visible = false,
        LayoutOrder = 2,
        Parent = inner,
    }, { List(Enum.FillDirection.Vertical, 0) })

    local buttons = {}

    local function Render()
        selected.Text = tostring(element.Value or "Select")

        if chevron then
            chevron.Rotation = options.Visible and 180 or 0
        end

        for value, button in pairs(buttons) do
            button.BackgroundTransparency = value == element.Value and 0 or 1
        end
    end

    function element:Select(value)
        if value ~= self.Value then
            self.Value = value
            Render()
            Run(config.Callback, value)
        end
    end

    element.Set = element.Select

    function element:Refresh(values)
        for _, button in pairs(buttons) do
            button:Destroy()
        end

        buttons = {}

        for index, value in ipairs(values) do
            local button = New("TextButton", {
                BackgroundColor3 = Blue,
                Size = UDim2.new(1, 0, 0, 26),
                Font = Regular,
                Text = tostring(value),
                TextSize = 14,
                TextColor3 = White,
                LayoutOrder = index,
                Parent = options,
            }, { Corner(9) })

            buttons[value] = button

            button.Activated:Connect(function()
                options.Visible = false
                element:Select(value)
                Render()
            end)
        end

        Render()
    end

    selected.Activated:Connect(function()
        options.Visible = not options.Visible
        Render()
    end)

    element:Refresh(config.Values or {})
    self:Register(config, element)

    return element
end

function Tab:Input(config)
    local element = { Value = tostring(config.Value or "") }
    local _, header = self:Row(config, 130)

    local box = New("TextBox", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.fromScale(1, 0),
        Size = UDim2.fromOffset(130, 26),
        BackgroundColor3 = Field,
        Font = Regular,
        TextSize = 13,
        TextColor3 = White,
        PlaceholderText = config.Placeholder or "",
        PlaceholderColor3 = Muted,
        ClearTextOnFocus = false,
        ClipsDescendants = true,
        Text = element.Value,
        Parent = header,
    }, { Corner(10) })

    function element:Set(value)
        value = tostring(value or "")
        box.Text = value

        if value ~= self.Value then
            self.Value = value
            Run(config.Callback, value)
        end
    end

    box.FocusLost:Connect(function()
        element:Set(box.Text)
    end)

    self:Register(config, element)

    return element
end

return LaunvorUI
