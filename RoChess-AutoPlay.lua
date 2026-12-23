--[[
    RoChess AutoPlay GUI
    Pembuat: ell_Roblox ✓
    Engine: Built-in RoChess (Bot / VortexBot)
    Fitur: Auto Play, Delay Think, Engine Selector, Best Move Arrow, Splash, Logo
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- ============================================
-- KONFIGURASI
-- ============================================
local CONFIG = {
    CreatorName = "ell_Roblox",
    Verified = true,
    DefaultDelay = 800,
    MinDelay = 200,
    MaxDelay = 3000,
    SplashTime = 2.2,
    LogoURL = "https://files.catbox.moe/o12p5b.png",
}

-- ============================================
-- STATE
-- ============================================
local State = {
    AutoPlay = false,
    DelayThink = CONFIG.DefaultDelay,
    Engine = "Local",
    Running = false,
    LastMoveKey = "",
    Status = "Idle",
    BestMove = nil,
    ArrowEnabled = true,
}

-- ============================================
-- LOAD MODULES
-- ============================================
local Chess = ReplicatedStorage:WaitForChild("Chess")
local Client = ReplicatedStorage:WaitForChild("ChessClient")

local App, Bot, Vortex
pcall(function()
    App = require(Client:WaitForChild("App"))
    Bot = require(Chess:WaitForChild("Bot"))
    Vortex = require(Chess:WaitForChild("VortexBot"))
end)

-- ============================================
-- LOGO LOADER
-- ============================================
local function loadLogoImage()
    local ok, content = pcall(function()
        return game:HttpGet(CONFIG.LogoURL, true)
    end)
    if not ok or not content or #content == 0 then
        return nil
    end
    local success = pcall(function()
        writefile("rochess_logo.png", content)
    end)
    if success then
        local ok2, asset = pcall(function()
            return getcustomasset("rochess_logo.png")
        end)
        if ok2 and asset then
            return asset
        end
    end
    return nil
end

-- ============================================
-- SPLASH SCREEN
-- ============================================
local function showSplash()
    local gui = Instance.new("ScreenGui")
    gui.Name = "RoChessSplash"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.Parent = PlayerGui

    local bg = Instance.new("Frame")
    bg.Size = UDim2.new(1, 0, 1, 0)
    bg.BackgroundColor3 = Color3.fromRGB(12, 12, 18)
    bg.BorderSizePixel = 0
    bg.Parent = gui

    local logoUrl = loadLogoImage()
    local logo = Instance.new("ImageLabel")
    logo.Size = UDim2.new(0, 110, 0, 110)
    logo.Position = UDim2.new(0.5, -55, 0.5, -190)
    logo.BackgroundTransparency = 1
    logo.Image = logoUrl or ""
    logo.ImageTransparency = 1
    logo.ScaleType = Enum.ScaleType.Fit
    logo.Parent = bg

    if not logoUrl then
        logo.Image = "rbxassetid://0"
        local fallback = Instance.new("TextLabel")
        fallback.Size = UDim2.new(1, 0, 1, 0)
        fallback.BackgroundTransparency = 1
        fallback.Text = "♟"
        fallback.TextColor3 = Color3.fromRGB(180, 130, 255)
        fallback.Font = Enum.Font.GothamBold
        fallback.TextSize = 72
        fallback.TextTransparency = 1
        fallback.Parent = logo
        TweenService:Create(fallback, TweenInfo.new(0.4), {TextTransparency = 0}):Play()
    end

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(0, 500, 0, 60)
    title.Position = UDim2.new(0.5, -250, 0.5, -60)
    title.BackgroundTransparency = 1
    title.Text = "RoChess AutoPlay"
    title.TextColor3 = Color3.fromRGB(180, 130, 255)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 36
    title.TextTransparency = 1
    title.Parent = bg

    local sub = Instance.new("TextLabel")
    sub.Size = UDim2.new(0, 500, 0, 30)
    sub.Position = UDim2.new(0.5, -250, 0.5, 0)
    sub.BackgroundTransparency = 1
    sub.Text = "by " .. CONFIG.CreatorName .. (CONFIG.Verified and " ✓" or "")
    sub.TextColor3 = Color3.fromRGB(200, 200, 220)
    sub.Font = Enum.Font.Gotham
    sub.TextSize = 18
    sub.TextTransparency = 1
    sub.Parent = bg

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(0, 0, 0, 4)
    bar.Position = UDim2.new(0.5, -150, 0.5, 50)
    bar.BackgroundColor3 = Color3.fromRGB(180, 130, 255)
    bar.BorderSizePixel = 0
    bar.Parent = bg

    if logoUrl then
        TweenService:Create(logo, TweenInfo.new(0.4), {ImageTransparency = 0}):Play()
    end
    task.wait(0.2)
    TweenService:Create(title, TweenInfo.new(0.4), {TextTransparency = 0}):Play()
    task.wait(0.25)
    TweenService:Create(sub, TweenInfo.new(0.4), {TextTransparency = 0}):Play()
    TweenService:Create(bar, TweenInfo.new(CONFIG.SplashTime - 0.5), {Size = UDim2.new(0, 300, 0, 4)}):Play()
    task.wait(CONFIG.SplashTime - 0.3)

    TweenService:Create(bg, TweenInfo.new(0.35), {BackgroundTransparency = 1}):Play()
    TweenService:Create(logo, TweenInfo.new(0.35), {ImageTransparency = 1}):Play()
    TweenService:Create(title, TweenInfo.new(0.35), {TextTransparency = 1}):Play()
    TweenService:Create(sub, TweenInfo.new(0.35), {TextTransparency = 1}):Play()
    TweenService:Create(bar, TweenInfo.new(0.35), {BackgroundTransparency = 1}):Play()
    task.wait(0.4)
    gui:Destroy()
end

-- ============================================
-- ARROW DRAWING
-- ============================================
local function squareToScreen(square)
    if not App or not App.board then return nil end

    local ok, pos = pcall(function()
        return App.board:squareToScreen(square)
    end)
    if ok and pos then return pos end

    local ok2, pos2 = pcall(function()
        local v3 = App.board:GetSquarePosition(square)
        return workspace.CurrentCamera:WorldToViewportPoint(v3)
    end)
    if ok2 and pos2 then
        return Vector2.new(pos2.X, pos2.Y)
    end

    return nil
end

local arrowGui

local function destroyArrow()
    if arrowGui then
        arrowGui:Destroy()
        arrowGui = nil
    end
end

local function drawArrow(fromSq, toSq)
    destroyArrow()
    if not State.ArrowEnabled then return end

    local a = squareToScreen(fromSq)
    local b = squareToScreen(toSq)
    if not a or not b then return end

    arrowGui = Instance.new("ScreenGui")
    arrowGui.Name = "RoChessArrow"
    arrowGui.ResetOnSpawn = false
    arrowGui.IgnoreGuiInset = true
    arrowGui.Parent = PlayerGui

    local from = Instance.new("Frame")
    from.Size = UDim2.new(0, 22, 0, 22)
    from.Position = UDim2.new(0, a.X - 11, 0, a.Y - 11)
    from.BackgroundColor3 = Color3.fromRGB(120, 220, 120)
    from.BackgroundTransparency = 0.2
    from.BorderSizePixel = 0
    from.Parent = arrowGui

    local to = Instance.new("Frame")
    to.Size = UDim2.new(0, 22, 0, 22)
    to.Position = UDim2.new(0, b.X - 11, 0, b.Y - 11)
    to.BackgroundColor3 = Color3.fromRGB(120, 220, 120)
    to.BackgroundTransparency = 0.2
    to.BorderSizePixel = 0
    to.Parent = arrowGui

    local fromRing = Instance.new("UICorner")
    fromRing.CornerRadius = UDim.new(1, 0)
    fromRing.Parent = from

    local toRing = Instance.new("UICorner")
    toRing.CornerRadius = UDim.new(1, 0)
    toRing.Parent = to

    local dx = b.X - a.X
    local dy = b.Y - a.Y
    local len = math.sqrt(dx * dx + dy * dy)

    local line = Instance.new("Frame")
    line.Size = UDim2.new(0, len, 0, 6)
    line.Position = UDim2.new(0, a.X, 0, a.Y - 3)
    line.BackgroundColor3 = Color3.fromRGB(120, 220, 120)
    line.BackgroundTransparency = 0.1
    line.BorderSizePixel = 0
    line.Parent = arrowGui

    local lineCorner = Instance.new("UICorner")
    lineCorner.CornerRadius = UDim.new(1, 0)
    lineCorner.Parent = line

    line.Rotation = math.deg(math.atan2(dy, dx))

    local head = Instance.new("Frame")
    head.Size = UDim2.new(0, 14, 0, 14)
    head.Position = UDim2.new(0, b.X - 7, 0, b.Y - 7)
    head.BackgroundColor3 = Color3.fromRGB(120, 220, 120)
    head.BackgroundTransparency = 0.1
    head.BorderSizePixel = 0
    head.Rotation = math.deg(math.atan2(dy, dx)) + 45
    head.Parent = arrowGui

    TweenService:Create(from, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
        BackgroundTransparency = 0.6,
    }):Play()
    TweenService:Create(to, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
        BackgroundTransparency = 0.6,
    }):Play()
end

local function clearArrow()
    destroyArrow()
end

-- ============================================
-- ENGINE
-- ============================================
local function getSession()
    if not App then return nil end
    local ok, s = pcall(function()
        return App.session
    end)
    if ok and s and (s.kind == "online" or s.kind == "bot" or s.kind == "local") then
        return s
    end
    return nil
end

local function parseBestMove(result)
    if type(result) == "string" and #result >= 4 then
        return { from = result:sub(1, 2), to = result:sub(3, 4) }
    end
    if type(result) == "table" then
        if result.from and result.to then
            return { from = result.from, to = result.to }
        end
        if result.uci then
            local u = result.uci
            return { from = u:sub(1, 2), to = u:sub(3, 4) }
        end
    end
    return nil
end

local function getBestMove(fen, moves)
    local ok, result = pcall(function()
        if State.Engine == "Vortex" and Vortex then
            return Vortex.analyse(fen, moves, 0.5, 10)
        elseif Bot then
            return Bot.analyse(fen, moves, 0.5, 10)
        end
    end)
    if ok and result then
        return parseBestMove(result)
    end
    return nil
end

local function playMove(session, move)
    local ok = pcall(function()
        if session.playMove then
            session:playMove(move.from, move.to)
        elseif session.play then
            session:play(move.from .. move.to)
        elseif App.onBoardMove then
            App.onBoardMove(move.from, move.to)
        elseif App.board and App.board.move then
            App.board:move(move.from, move.to)
        end
    end)
    return ok
end

-- ============================================
-- MAIN LOOP
-- ============================================
local function isMyTurn(session)
    local ok, v = pcall(function()
        if session.isMyTurn then return session:isMyTurn() end
        if session.myTurn ~= nil then return session.myTurn end
        if session.turn and session.color then return session.turn == session.color end
        return false
    end)
    return ok and v
end

local function currentFen(session)
    local ok, fen = pcall(function()
        return session.fen or session.board or (App and App.fen)
    end)
    return ok and fen
end

local function currentMoves(session)
    local ok, moves = pcall(function()
        return session.ucis or session.moves or session.legalMoves
    end)
    return ok and moves
end

local function mainLoop()
    while task.wait(0.15) do
        if not State.AutoPlay then
            State.Status = "Idle"
            clearArrow()
            continue
        end

        local session = getSession()
        if not session then
            State.Status = "No Session"
            continue
        end

        if not isMyTurn(session) then
            State.Status = "Waiting"
            clearArrow()
            continue
        end

        local fen = currentFen(session)
        local moves = currentMoves(session)
        if not fen or not moves then
            State.Status = "No Data"
            continue
        end

        local key = tostring(fen) .. "|" .. tostring(#moves)
        if key == State.LastMoveKey then
            continue
        end

        State.Status = "Thinking"
        State.BestMove = nil
        clearArrow()

        task.wait(State.DelayThink / 1000)

        local best = getBestMove(fen, moves)
        if best then
            State.BestMove = best
            State.Status = "Playing"
            drawArrow(best.from, best.to)
            task.wait(0.25)
            playMove(session, best)
            State.LastMoveKey = key
            State.Status = "Idle"
        else
            State.Status = "No Move"
        end
    end
end

-- ============================================
-- GUI
-- ============================================
local function buildGUI()
    local gui = Instance.new("ScreenGui")
    gui.Name = "RoChessAutoPlay"
    gui.ResetOnSpawn = false
    gui.Parent = PlayerGui

    local main = Instance.new("Frame")
    main.Size = UDim2.new(0, 320, 0, 320)
    main.Position = UDim2.new(0, 20, 0, 20)
    main.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
    main.BorderSizePixel = 0
    main.Active = true
    main.Draggable = true
    main.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = main

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(60, 60, 90)
    stroke.Thickness = 1
    stroke.Parent = main

    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, 44)
    header.BackgroundColor3 = Color3.fromRGB(28, 28, 40)
    header.BorderSizePixel = 0
    header.Parent = main

    local hCorner = Instance.new("UICorner")
    hCorner.CornerRadius = UDim.new(0, 10)
    hCorner.Parent = header

    local logoUrl = loadLogoImage()
    local headerLogo = Instance.new("ImageLabel")
    headerLogo.Size = UDim2.new(0, 28, 0, 28)
    headerLogo.Position = UDim2.new(0, 10, 0, 8)
    headerLogo.BackgroundTransparency = 1
    headerLogo.Image = logoUrl or "rbxassetid://0"
    headerLogo.ScaleType = Enum.ScaleType.Fit
    headerLogo.Parent = header

    if not logoUrl then
        local fb = Instance.new("TextLabel")
        fb.Size = UDim2.new(1, 0, 1, 0)
        fb.BackgroundTransparency = 1
        fb.Text = "♟"
        fb.TextColor3 = Color3.fromRGB(180, 130, 255)
        fb.Font = Enum.Font.GothamBold
        fb.TextSize = 20
        fb.Parent = headerLogo
    end

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -80, 1, 0)
    title.Position = UDim2.new(0, 46, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = "RoChess AutoPlay"
    title.TextColor3 = Color3.fromRGB(220, 220, 240)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 17
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = header

    local minBtn = Instance.new("TextButton")
    minBtn.Size = UDim2.new(0, 28, 0, 28)
    minBtn.Position = UDim2.new(1, -36, 0, 8)
    minBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 70)
    minBtn.BorderSizePixel = 0
    minBtn.Text = "—"
    minBtn.TextColor3 = Color3.fromRGB(220, 220, 240)
    minBtn.Font = Enum.Font.GothamBold
    minBtn.TextSize = 14
    minBtn.Parent = header

    local minCorner = Instance.new("UICorner")
    minCorner.CornerRadius = UDim.new(0, 6)
    minCorner.Parent = minBtn

    local body = Instance.new("Frame")
    body.Size = UDim2.new(1, -28, 1, -60)
    body.Position = UDim2.new(0, 14, 0, 50)
    body.BackgroundTransparency = 1
    body.Parent = main

    local bodyLayout = Instance.new("UIListLayout")
    bodyLayout.Padding = UDim.new(0, 10)
    bodyLayout.SortOrder = Enum.SortOrder.LayoutOrder
    bodyLayout.Parent = body

    local autoBtn = Instance.new("TextButton")
    autoBtn.Size = UDim2.new(1, 0, 0, 40)
    autoBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
    autoBtn.BorderSizePixel = 0
    autoBtn.Text = "Auto Play: OFF"
    autoBtn.TextColor3 = Color3.fromRGB(220, 220, 240)
    autoBtn.Font = Enum.Font.GothamBold
    autoBtn.TextSize = 15
    autoBtn.LayoutOrder = 1
    autoBtn.Parent = body

    local autoCorner = Instance.new("UICorner")
    autoCorner.CornerRadius = UDim.new(0, 8)
    autoCorner.Parent = autoBtn

    autoBtn.MouseButton1Click:Connect(function()
        State.AutoPlay = not State.AutoPlay
        autoBtn.Text = "Auto Play: " .. (State.AutoPlay and "ON" or "OFF")
        autoBtn.BackgroundColor3 = State.AutoPlay and Color3.fromRGB(60, 160, 90) or Color3.fromRGB(40, 40, 60)
        if not State.AutoPlay then
            State.Status = "Idle"
            clearArrow()
        end
    end)

    local engineLabel = Instance.new("TextLabel")
    engineLabel.Size = UDim2.new(1, 0, 0, 18)
    engineLabel.BackgroundTransparency = 1
    engineLabel.Text = "Engine:"
    engineLabel.TextColor3 = Color3.fromRGB(160, 160, 190)
    engineLabel.Font = Enum.Font.Gotham
    engineLabel.TextSize = 13
    engineLabel.TextXAlignment = Enum.TextXAlignment.Left
    engineLabel.LayoutOrder = 2
    engineLabel.Parent = body

    local engineBtn = Instance.new("TextButton")
    engineBtn.Size = UDim2.new(1, 0, 0, 36)
    engineBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
    engineBtn.BorderSizePixel = 0
    engineBtn.Text = "Local Bot"
    engineBtn.TextColor3 = Color3.fromRGB(220, 220, 240)
    engineBtn.Font = Enum.Font.Gotham
    engineBtn.TextSize = 14
    engineBtn.LayoutOrder = 3
    engineBtn.Parent = body

    local engineCorner = Instance.new("UICorner")
    engineCorner.CornerRadius = UDim.new(0, 8)
    engineCorner.Parent = engineBtn

    local engineStates = {"Local", "Vortex"}
    local engineNames = {["Local"] = "Local Bot", ["Vortex"] = "Vortex"}
    local engineIndex = 1

    engineBtn.MouseButton1Click:Connect(function()
        engineIndex = engineIndex % #engineStates + 1
        State.Engine = engineStates[engineIndex]
        engineBtn.Text = engineNames[State.Engine]
    end)

    local delayLabel = Instance.new("TextLabel")
    delayLabel.Size = UDim2.new(1, 0, 0, 18)
    delayLabel.BackgroundTransparency = 1
    delayLabel.Text = "Delay Think: " .. State.DelayThink .. " ms"
    delayLabel.TextColor3 = Color3.fromRGB(160, 160, 190)
    delayLabel.Font = Enum.Font.Gotham
    delayLabel.TextSize = 13
    delayLabel.TextXAlignment = Enum.TextXAlignment.Left
    delayLabel.LayoutOrder = 4
    delayLabel.Parent = body

    local slider = Instance.new("Frame")
    slider.Size = UDim2.new(1, 0, 0, 24)
    slider.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
    slider.BorderSizePixel = 0
    slider.LayoutOrder = 5
    slider.Parent = body

    local sliderCorner = Instance.new("UICorner")
    sliderCorner.CornerRadius = UDim.new(1, 0)
    sliderCorner.Parent = slider

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((State.DelayThink - CONFIG.MinDelay) / (CONFIG.MaxDelay - CONFIG.MinDelay), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(120, 100, 220)
    fill.BorderSizePixel = 0
    fill.Parent = slider

    local fillCorner = Instance.new("UICorner")
    fillCorner.CornerRadius = UDim.new(1, 0)
    fillCorner.Parent = fill

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 18, 0, 18)
    knob.Position = UDim2.new((State.DelayThink - CONFIG.MinDelay) / (CONFIG.MaxDelay - CONFIG.MinDelay), -9, 0, 3)
    knob.BackgroundColor3 = Color3.fromRGB(220, 220, 240)
    knob.BorderSizePixel = 0
    knob.Parent = slider

    local knobCorner = Instance.new("UICorner")
    knobCorner.CornerRadius = UDim.new(1, 0)
    knobCorner.Parent = knob

    local dragging = false
    slider.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local rel = (input.Position.X - slider.AbsolutePosition.X) / slider.AbsoluteSize.X
            rel = math.clamp(rel, 0, 1)
            local value = math.floor(CONFIG.MinDelay + rel * (CONFIG.MaxDelay - CONFIG.MinDelay))
            State.DelayThink = value
            fill.Size = UDim2.new(rel, 0, 1, 0)
            knob.Position = UDim2.new(rel, -9, 0, 3)
            delayLabel.Text = "Delay Think: " .. value .. " ms"
        end
    end)

    local arrowBtn = Instance.new("TextButton")
    arrowBtn.Size = UDim2.new(1, 0, 0, 34)
    arrowBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
    arrowBtn.BorderSizePixel = 0
    arrowBtn.Text = "Arrow: ON"
    arrowBtn.TextColor3 = Color3.fromRGB(220, 220, 240)
    arrowBtn.Font = Enum.Font.Gotham
    arrowBtn.TextSize = 14
    arrowBtn.LayoutOrder = 6
    arrowBtn.Parent = body

    local arrowCorner = Instance.new("UICorner")
    arrowCorner.CornerRadius = UDim.new(0, 8)
    arrowCorner.Parent = arrowBtn

    arrowBtn.MouseButton1Click:Connect(function()
        State.ArrowEnabled = not State.ArrowEnabled
        arrowBtn.Text = "Arrow: " .. (State.ArrowEnabled and "ON" or "OFF")
        if not State.ArrowEnabled then
            clearArrow()
        end
    end)

    local status = Instance.new("TextLabel")
    status.Size = UDim2.new(1, 0, 0, 20)
    status.BackgroundTransparency = 1
    status.Text = "Status: Idle"
    status.TextColor3 = Color3.fromRGB(160, 160, 190)
    status.Font = Enum.Font.Gotham
    status.TextSize = 13
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.LayoutOrder = 7
    status.Parent = body

    local footer = Instance.new("TextLabel")
    footer.Size = UDim2.new(1, 0, 0, 20)
    footer.BackgroundTransparency = 1
    footer.Text = "by " .. CONFIG.CreatorName .. (CONFIG.Verified and " ✓" or "")
    footer.TextColor3 = Color3.fromRGB(180, 130, 255)
    footer.Font = Enum.Font.GothamBold
    footer.TextSize = 13
    footer.TextXAlignment = Enum.TextXAlignment.Left
    footer.LayoutOrder = 8
    footer.Parent = body

    task.spawn(function()
        while gui.Parent do
            status.Text = "Status: " .. State.Status
            task.wait(0.1)
        end
    end)

    local minimized = false
    minBtn.MouseButton1Click:Connect(function()
        minimized = not minimized
        main.Size = minimized and UDim2.new(0, 320, 0, 44) or UDim2.new(0, 320, 0, 320)
        body.Visible = not minimized
    end)

    return gui
end

-- ============================================
-- START
-- ============================================
showSplash()
buildGUI()
task.spawn(mainLoop)
