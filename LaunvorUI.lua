local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local LucideUrl = "https://github.com/latte-soft/lucide-roblox/releases/latest/download/lucide-roblox.luau"

local LaunvorUI = {}
local Window = {}
Window.__index = Window
local Tab = {}
Tab.__index = Tab

local Themes = {}
local Theme
local Lucide
local LucideTried = false
local Gui
local NotifyHolder

---------------------------------------------------------------- THEME

function LaunvorUI:Gradient(stops, props)
    local keys = {}

    for position, stop in pairs(stops) do
        table.insert(keys, { tonumber(position) / 100, stop.Color })
    end

    table.sort(keys, function(a, b)
        return a[1] < b[1]
    end)

    local points = {}

    for _, key in ipairs(keys) do
        table.insert(points, ColorSequenceKeypoint.new(key[1], key[2]))
    end

    return {
        Sequence = ColorSequence.new(points),
        Rotation = props and props.Rotation or 0,
    }
end

function LaunvorUI:AddTheme(theme)
    Themes[theme.Name] = theme
end

local function DefaultTheme()
    return {
        Accent = Color3.fromHex("#2563eb"),
        Background = Color3.fromHex("#0b1220"),
        Outline = Color3.fromHex("#3b82f6"),
        Text = Color3.fromHex("#e0f2fe"),
        Placeholder = Color3.fromHex("#64748b"),
        Button = Color3.fromHex("#1d4ed8"),
        Icon = Color3.fromHex("#60a5fa"),
    }
end

local function Surface(amount)
    return Theme.Background:Lerp(Color3.new(1, 1, 1), amount)
end

---------------------------------------------------------------- HELPERS

local function New(className, props, children)
    local object = Instance.new(className)

    for key, value in pairs(props or {}) do
        object[key] = value
    end

    for _, child in ipairs(children or {}) do
        child.Parent = object
    end

    return object
end

local function Corner(radius)
    return New("UICorner", { CornerRadius = UDim.new(0, radius or 8) })
end

local function Stroke(transparency, thickness)
    return New("UIStroke", {
        Color = Theme.Outline,
        Transparency = transparency or 0.6,
        Thickness = thickness or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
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

local function Paint(object, value)
    if type(value) == "table" then
        object.BackgroundColor3 = Color3.new(1, 1, 1)
        New("UIGradient", { Color = value.Sequence, Rotation = value.Rotation, Parent = object })
    else
        object.BackgroundColor3 = value
    end
end

local function Label(text, size, props)
    local label = New("TextLabel", {
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        Text = tostring(text or ""),
        TextSize = size,
        TextColor3 = Theme.Text,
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

local function Icon(parent, name, size, color, props)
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
        ImageColor3 = color or Theme.Icon,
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
        Size = UDim2.new(0, 250, 1, -60),
        ZIndex = 50,
        Parent = Gui,
    }, {
        List(Enum.FillDirection.Vertical, 8),
    })

    return Gui
end

---------------------------------------------------------------- NOTIFY

function LaunvorUI:Notify(config)
    Theme = Theme or DefaultTheme()
    GetGui()

    local card = New("Frame", {
        BackgroundColor3 = Surface(0.04),
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Parent = NotifyHolder,
    }, { Corner(10), Stroke(0.4), Pad(10, 8) })

    local hasIcon = Icon(card, config.Icon, 18) ~= nil
    local offset = hasIcon and 26 or 0

    New("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(offset, 0),
        Size = UDim2.new(1, -offset, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Parent = card,
    }, {
        List(Enum.FillDirection.Vertical, 2),
        Label(config.Title, 13, { Font = Enum.Font.GothamBold, LayoutOrder = 1 }),
        Label(config.Content, 12, { LayoutOrder = 2, TextTransparency = 0.2 }),
    })

    task.delay(config.Duration or 3, function()
        card:Destroy()
    end)
end

---------------------------------------------------------------- POPUP

function LaunvorUI:Popup(config)
    Theme = Theme or DefaultTheme()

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
        Size = UDim2.fromOffset(300, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = Theme.Background,
        Parent = overlay,
    }, { Corner(12), Stroke(0.3), Pad(14, 14), List(Enum.FillDirection.Vertical, 10) })

    Label(config.Title, 15, { Font = Enum.Font.GothamBold, LayoutOrder = 1 }).Parent = card
    Label(config.Content, 12, { LayoutOrder = 2, TextTransparency = 0.2 }).Parent = card

    local row = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 34),
        LayoutOrder = 3,
        Parent = card,
    }, {
        List(Enum.FillDirection.Horizontal, 8, { HorizontalAlignment = Enum.HorizontalAlignment.Right }),
    })

    for index, info in ipairs(config.Buttons or {}) do
        local button = New("TextButton", {
            Text = "",
            Size = UDim2.fromOffset(96, 34),
            LayoutOrder = index,
            Parent = row,
        }, {
            Corner(8),
            Label(info.Title, 13, {
                Font = Enum.Font.GothamMedium,
                TextXAlignment = Enum.TextXAlignment.Center,
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
            }),
        })

        if info.Variant == "Primary" then
            Paint(button, Theme.Button)
        else
            button.BackgroundColor3 = Surface(0.08)
        end

        button.Activated:Connect(function()
            overlay:Destroy()
            Run(info.Callback)
        end)
    end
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

        self.Drag = {
            Input = input,
            Touch = isTouch,
            Start = input.Position,
            Move = onMove,
            End = onEnd,
        }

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

local function MakeMovable(window, handle, target, onDragged)
    local origin

    window:Draggable(handle, function()
        origin = target.Position
    end, function(delta)
        target.Position = UDim2.new(
            origin.X.Scale,
            origin.X.Offset + delta.X,
            origin.Y.Scale,
            origin.Y.Offset + delta.Y
        )

        if onDragged and delta.Magnitude > 6 then
            onDragged()
        end
    end)
end

---------------------------------------------------------------- WINDOW

function LaunvorUI:CreateWindow(config)
    local environment = type(getgenv) == "function" and getgenv() or _G

    if environment.LaunvorWindow then
        pcall(environment.LaunvorWindow.Destroy, environment.LaunvorWindow)
    end

    Theme = Themes[config.Theme] or DefaultTheme()

    local window = setmetatable({
        Connections = {},
        CloseHooks = {},
        Tabs = {},
        Title = config.Title or "Launvor Hub",
    }, Window)

    environment.LaunvorWindow = window

    local gui = GetGui()
    window:ListenDrag()

    local scale = New("UIScale")

    local main = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(440, 280),
        BackgroundColor3 = Color3.new(1, 1, 1),
        ClipsDescendants = true,
        Parent = gui,
    }, {
        Corner(14),
        Stroke(0.35, 1.5),
        scale,
        New("UIGradient", { Color = ColorSequence.new(Surface(0.04), Theme.Background), Rotation = 90 }),
    })

    window.Main = main

    local function Rescale()
        local camera = workspace.CurrentCamera

        if camera then
            local view = camera.ViewportSize
            scale.Scale = math.clamp(math.min((view.X - 40) / 440, (view.Y - 80) / 280), 0.5, 1)
        end
    end

    Rescale()

    if workspace.CurrentCamera then
        window:Connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), Rescale)
    end

    local topBar = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 42),
        Active = true,
        Parent = main,
    })

    MakeMovable(window, topBar, main)

    New("Frame", {
        BackgroundColor3 = Theme.Outline,
        BackgroundTransparency = 0.75,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(12, 42),
        Size = UDim2.new(1, -24, 0, 1),
        Parent = main,
    })

    local titleRow = New("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(12, 0),
        Size = UDim2.new(1, -96, 1, 0),
        Parent = topBar,
    }, {
        List(Enum.FillDirection.Horizontal, 8, { VerticalAlignment = Enum.VerticalAlignment.Center }),
    })

    window.TitleRow = titleRow

    Icon(titleRow, config.Icon, 20, nil, { LayoutOrder = 1 })

    New("Frame", {
        BackgroundTransparency = 1,
        AutomaticSize = Enum.AutomaticSize.XY,
        LayoutOrder = 2,
        Parent = titleRow,
    }, {
        List(Enum.FillDirection.Vertical, 0),
        Label(window.Title, 14, {
            Font = Enum.Font.GothamBold,
            TextWrapped = false,
            AutomaticSize = Enum.AutomaticSize.XY,
            Size = UDim2.fromOffset(0, 0),
            LayoutOrder = 1,
        }),
        Label(config.Author, 10, {
            TextColor3 = Theme.Placeholder,
            TextWrapped = false,
            AutomaticSize = Enum.AutomaticSize.XY,
            Size = UDim2.fromOffset(0, 0),
            Visible = config.Author ~= nil,
            LayoutOrder = 2,
        }),
    })

    local function TopButton(offset, iconName, fallback, color)
        local button = New("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, offset, 0.5, 0),
            Size = UDim2.fromOffset(32, 30),
            BackgroundColor3 = Surface(0.09),
            Font = Enum.Font.GothamBold,
            Text = "",
            TextSize = 14,
            TextColor3 = Theme.Text,
            Parent = topBar,
        }, { Corner(8) })

        local icon = Icon(button, iconName, 16, color or Theme.Text, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
        })

        if not icon then
            button.Text = fallback
        end

        return button
    end

    local closeButton = TopButton(-8, "x", "X", Color3.fromHex("#f87171"))
    local minimizeButton = TopButton(-46, "minus", "-")

    local tabBar = New("ScrollingFrame", {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(8, 48),
        Size = UDim2.new(1, -16, 0, 34),
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.X,
        ScrollingDirection = Enum.ScrollingDirection.X,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = Theme.Outline,
        Active = true,
        Parent = main,
    }, {
        List(Enum.FillDirection.Horizontal, 6),
    })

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
        Position = UDim2.fromOffset(8, 88),
        Size = UDim2.new(1, -16, 1, -96),
        Parent = main,
    })

    local openStroke = Stroke(0, 2)

    local openButton = New("TextButton", {
        Text = "",
        Visible = false,
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 12),
        Size = UDim2.fromOffset(48, 48),
        BackgroundColor3 = Theme.Background,
        Parent = gui,
    }, { Corner(14), openStroke })

    window.OpenButton = openButton
    window.OpenStroke = openStroke
    window.OpenConfig = { Draggable = true }

    local openDragged = false
    local openOrigin

    window:Draggable(openButton, function()
        openDragged = false
        openOrigin = openButton.Position
    end, function(delta)
        if not window.OpenConfig.Draggable or delta.Magnitude <= 6 then
            return
        end

        openDragged = true
        openButton.Position = UDim2.new(
            openOrigin.X.Scale,
            openOrigin.X.Offset + delta.X,
            openOrigin.Y.Scale,
            openOrigin.Y.Offset + delta.Y
        )
    end)

    window:SetOpenIcon(nil, config.Icon)

    openButton.Activated:Connect(function()
        if not openDragged then
            openButton.Visible = false
            main.Visible = true
        end
    end)

    minimizeButton.Activated:Connect(function()
        main.Visible = false
        openButton.Visible = true
    end)

    closeButton.Activated:Connect(function()
        LaunvorUI:Popup({
            Title = "Close " .. window.Title,
            Content = "All running features will be stopped.",
            Buttons = {
                { Title = "Cancel" },
                {
                    Title = "Close",
                    Variant = "Primary",
                    Callback = function()
                        window:Destroy()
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

    if type(image) == "number" and image > 0 then
        image = "rbxthumb://type=Asset&id=" .. image .. "&w=150&h=150"
    end

    local center = {
        Name = "OpenIcon",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
    }

    if type(image) == "string" and image ~= "" then
        center.BackgroundTransparency = 1
        center.Size = UDim2.new(1, -8, 1, -8)
        center.Image = image
        center.Parent = self.OpenButton

        Corner(10).Parent = New("ImageLabel", center)
        self.OpenButton.Text = ""
    elseif not Icon(self.OpenButton, iconName, 26, Theme.Text, center) then
        self.OpenButton.Text = "L"
        self.OpenButton.TextColor3 = Theme.Text
        self.OpenButton.TextSize = 20
        self.OpenButton.Font = Enum.Font.GothamBold
    end
end

function Window:EditOpenButton(config)
    self.OpenConfig.Draggable = config.Draggable ~= false
    self:SetOpenIcon(config.Image, config.Icon)

    local corner = self.OpenButton:FindFirstChildOfClass("UICorner")

    if config.CornerRadius then
        corner.CornerRadius = config.CornerRadius
    end

    if config.StrokeThickness then
        self.OpenStroke.Thickness = config.StrokeThickness
    end

    if config.Color then
        self.OpenStroke.Color = Color3.new(1, 1, 1)
        New("UIGradient", { Color = config.Color, Parent = self.OpenStroke })
    end
end

function Window:Tag(config)
    local tag = Label(config.Title, 10, {
        Font = Enum.Font.GothamBold,
        TextColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 0,
        BackgroundColor3 = config.Color or Theme.Outline,
        TextWrapped = false,
        AutomaticSize = Enum.AutomaticSize.XY,
        Size = UDim2.fromOffset(0, 0),
        LayoutOrder = 3,
    })

    Corner(config.Radius or 6).Parent = tag
    Pad(6, 3).Parent = tag
    tag.Parent = self.TitleRow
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
    local gradient = type(Theme.Accent) == "table"

    for _, other in ipairs(self.Tabs) do
        local active = other == tab

        other.Page.Visible = active

        if gradient then
            other.Gradient.Enabled = active
            other.Handle.BackgroundColor3 = active and Color3.new(1, 1, 1) or Surface(0.07)
        else
            other.Handle.BackgroundColor3 = active and Theme.Accent or Surface(0.07)
        end
    end
end

function Window:Tab(config)
    local tab = setmetatable({ Window = self, Order = 0 }, Tab)

    local button = New("TextButton", {
        Text = "",
        Size = UDim2.fromOffset(0, 30),
        AutomaticSize = Enum.AutomaticSize.X,
        LayoutOrder = #self.Tabs + 1,
        Parent = self.TabBar,
    }, {
        Corner(8),
        Pad(12, 0),
        List(Enum.FillDirection.Horizontal, 6, { VerticalAlignment = Enum.VerticalAlignment.Center }),
    })

    if type(Theme.Accent) == "table" then
        tab.Gradient = New("UIGradient", {
            Color = Theme.Accent.Sequence,
            Rotation = Theme.Accent.Rotation,
            Parent = button,
        })
    end

    Icon(button, config.Icon, 15, Theme.Text, { LayoutOrder = 1 })

    Label(config.Title, 12, {
        Font = Enum.Font.GothamMedium,
        TextWrapped = false,
        AutomaticSize = Enum.AutomaticSize.XY,
        Size = UDim2.fromOffset(0, 0),
        LayoutOrder = 2,
    }).Parent = button

    tab.Handle = button
    tab.Page = New("ScrollingFrame", {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = Theme.Outline,
        Visible = false,
        Parent = self.Body,
    }, {
        List(Enum.FillDirection.Vertical, 6),
        New("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingLeft = UDim.new(0, 1), PaddingTop = UDim.new(0, 1), PaddingBottom = UDim.new(0, 4) }),
    })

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

    if #self.Tabs == 1 then
        self:Select(tab)
    end

    return tab
end

---------------------------------------------------------------- ELEMENTS

function Tab:Add(object)
    self.Order += 1
    object.LayoutOrder = self.Order
    object.Parent = self.Page

    return object
end

function Tab:Row(config, controlWidth, clickable)
    local row = self:Add(New(clickable and "TextButton" or "Frame", {
        BackgroundColor3 = Surface(0.05),
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
    }, { Corner(8), Stroke(0.8), Pad(10, 9), List(Enum.FillDirection.Vertical, 8) }))

    if clickable then
        row.Text = ""
        row.AutoButtonColor = false
    end

    local header = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = 1,
        Parent = row,
    })

    New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -(controlWidth + (controlWidth > 0 and 8 or 0)), 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Parent = header,
    }, {
        List(Enum.FillDirection.Vertical, 2),
        Label(config.Title, 13, { Font = Enum.Font.GothamMedium, LayoutOrder = 1 }),
        Label(config.Desc, 11, { TextColor3 = Theme.Placeholder, Visible = config.Desc ~= nil, LayoutOrder = 2 }),
    })

    return row, header
end

function Tab:Section(config)
    local holder = self:Add(New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 24),
    }))

    New("Frame", {
        BackgroundColor3 = Theme.Outline,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 2, 0.5, 2),
        Size = UDim2.fromOffset(3, 13),
        Parent = holder,
    }, { Corner(2) })

    Label(config.Title, 13, {
        Font = Enum.Font.GothamBold,
        TextColor3 = Theme.Icon,
        AutomaticSize = Enum.AutomaticSize.None,
        Position = UDim2.fromOffset(12, 2),
        Size = UDim2.new(1, -12, 1, 0),
    }).Parent = holder
end

function Tab:Space()
    self:Add(New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0) }))
end

function Tab:Paragraph(config)
    self:Row(config, 0)
end

function Tab:Button(config)
    local element = {}

    if config.Justify == "Center" then
        local button = self:Add(New("TextButton", {
            Text = "",
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
        }, {
            Corner(8),
            Pad(10, 9),
            List(Enum.FillDirection.Vertical, 2),
            Label(config.Title, 13, {
                Font = Enum.Font.GothamBold,
                TextXAlignment = Enum.TextXAlignment.Center,
                LayoutOrder = 1,
            }),
            Label(config.Desc, 11, {
                TextXAlignment = Enum.TextXAlignment.Center,
                TextTransparency = 0.25,
                Visible = config.Desc ~= nil,
                LayoutOrder = 2,
            }),
        }))

        Paint(button, Theme.Button)

        button.Activated:Connect(function()
            Run(config.Callback)
        end)
    else
        local row, header = self:Row(config, 20, true)

        Icon(header, config.Icon or "chevron-right", 18, nil, {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.fromScale(1, 0),
        })

        row.Activated:Connect(function()
            Run(config.Callback)
        end)
    end

    return element
end

function Tab:Toggle(config)
    local element = { Value = config.Value == true }
    local row, header = self:Row(config, 40, true)

    local track = New("Frame", {
        BackgroundColor3 = element.Value and Theme.Outline or Surface(0.18),
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.fromScale(1, 0),
        Size = UDim2.fromOffset(40, 22),
        Parent = header,
    }, { Corner(11) })

    local knob = New("Frame", {
        Position = UDim2.fromOffset(element.Value and 20 or 2, 2),
        BackgroundColor3 = Color3.new(1, 1, 1),
        Size = UDim2.fromOffset(18, 18),
        Parent = track,
    }, { Corner(9) })

    local function Render()
        local info = TweenInfo.new(0.15)

        TweenService:Create(track, info, { BackgroundColor3 = element.Value and Theme.Outline or Surface(0.18) }):Play()
        TweenService:Create(knob, info, { Position = UDim2.fromOffset(element.Value and 20 or 2, 2) }):Play()
    end

    function element:Set(value)
        value = value == true

        if value ~= self.Value then
            self.Value = value
            Render()
            Run(config.Callback, value)
        end
    end

    row.Activated:Connect(function()
        element:Set(not element.Value)
    end)

    Render()

    return element
end

function Tab:Slider(config)
    local range = config.Value
    local step = config.Step or 1
    local element = { Value = range.Default or range.Min }
    local row, header = self:Row(config, 50)

    local number = Label("", 12, {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.fromScale(1, 0),
        Size = UDim2.fromOffset(50, 0),
        TextXAlignment = Enum.TextXAlignment.Right,
    })
    number.Parent = header

    local area = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 20),
        Active = true,
        LayoutOrder = 2,
        Parent = row,
    })

    local track = New("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.new(1, 0, 0, 6),
        BackgroundColor3 = Surface(0.18),
        Parent = area,
    }, { Corner(3) })

    local fill = New("Frame", {
        BackgroundColor3 = Theme.Outline,
        Parent = track,
    }, { Corner(3) })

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

    return element
end

function Tab:Dropdown(config)
    local element = { Value = config.Value, Values = config.Values or {} }
    local row, header = self:Row(config, 130)

    local selected = New("TextButton", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.fromScale(1, 0),
        Size = UDim2.fromOffset(130, 28),
        BackgroundColor3 = Surface(0.1),
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
        TextColor3 = Theme.Text,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Parent = header,
    }, { Corner(6) })

    local options = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Visible = false,
        LayoutOrder = 2,
        Parent = row,
    }, { List(Enum.FillDirection.Vertical, 4) })

    local buttons = {}

    local function Render()
        selected.Text = tostring(element.Value or "Select") .. (options.Visible and "  ▲" or "  ▼")

        for value, button in pairs(buttons) do
            button.BackgroundColor3 = value == element.Value and Theme.Outline or Surface(0.1)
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
        self.Values = values

        for index, value in ipairs(values) do
            local button = New("TextButton", {
                Size = UDim2.new(1, 0, 0, 28),
                Font = Enum.Font.Gotham,
                Text = tostring(value),
                TextSize = 12,
                TextColor3 = Theme.Text,
                LayoutOrder = index,
                Parent = options,
            }, { Corner(6) })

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

    element:Refresh(element.Values)

    return element
end

function Tab:Input(config)
    local element = { Value = tostring(config.Value or "") }
    local _, header = self:Row(config, 130)

    local box = New("TextBox", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.fromScale(1, 0),
        Size = UDim2.fromOffset(130, 28),
        BackgroundColor3 = Surface(0.1),
        Font = Enum.Font.Gotham,
        TextSize = 11,
        TextColor3 = Theme.Text,
        PlaceholderText = config.Placeholder or "",
        PlaceholderColor3 = Theme.Placeholder,
        ClearTextOnFocus = false,
        ClipsDescendants = true,
        Text = element.Value,
        Parent = header,
    }, { Corner(6) })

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

    return element
end

return LaunvorUI
