--[[
  ╔══════════════════════════════════════════════════════════════════╗
  ║  CrowVBL Soft v2.1 — Volleyball Legends                         ║
  ║  Soft-bypass · Glass UI · FalseHub-class feature set             ║
  ║  Client cosmetics · Temporary hitbox · Humanized aim/tilt        ║
  ║  Built for density, stability and real match flow                ║
  ╚══════════════════════════════════════════════════════════════════╝
]]

local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")
local HttpService       = game:GetService("HttpService")
local CollectionService = game:GetService("CollectionService")
local CoreGui           = game:GetService("CoreGui")
local StarterGui        = game:GetService("StarterGui")
local Lighting          = game:GetService("Lighting")
local Debris            = game:GetService("Debris")
local PathfindingService= game:GetService("PathfindingService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local lp       = Players.LocalPlayer
local pg       = lp:WaitForChild("PlayerGui")
local camera   = workspace.CurrentCamera
local mouse    = lp:GetMouse()

-- ═══════════════════════════════════════════════════════════════════
-- CONFIG (full surface)
-- ═══════════════════════════════════════════════════════════════════
local CFG = {
    Hitbox = {
        Enabled      = false,
        Multiplier   = 2.0,
        OnlyOnSwing  = true,
        Visualize    = false,
        Color        = Color3.fromRGB(80, 200, 255),
        Transparency = 0.65,
        RestoreDelay = 0.12,
        MaxBalls     = 6,
        ScalePrimaryOnly = false,
    },
    Aim = {
        Silent       = false,
        Directional  = false,
        AutoTilt     = false,
        PartialTilt  = true,
        AutoCorner   = false,
        CornerSide   = "Both", -- Left / Right / Both / Random
        EmptySpot    = true,
        FOV          = 180,
        Smooth       = 0.18,
        JumpRotate   = true,
        Prediction   = 0.08,
        HeightBias   = 1.2,
    },
    Auto = {
        Hit          = false,
        Block        = false,
        Serve        = false,
        MaxCharge    = false,
        MaxServe     = false,
        Dig          = false,
        Set          = false,
        Range        = 18,
        BlockRange   = 12,
        ChargeHold   = 0.85,
        HitPriority  = "Nearest", -- Nearest / Lowest / Highest
    },
    Movement = {
        MoveInAir        = false,
        MidAirRotation   = false,
        NoCooldown       = false,
        AirSpeed         = 28,
        AirAccel         = 1.4,
        DiveBoost        = false,
        DiveMultiplier   = 1.35,
        InfiniteJump     = false,
        SpeedHack        = false,
        SpeedMultiplier  = 1.15,
    },
    Stats = {
        SpikePower  = 1.0,
        JumpPower   = 1.0,
        ServePower  = 1.0,
        SetPower    = 1.0,
        BumpPower   = 1.0,
        BlockPower  = 1.0,
        DiveSpeed   = 1.0,
        TiltPower   = 1.0,
        Speed       = 1.0,
        Stamina     = 1.0,
    },
    Spin = {
        AutoStyle    = false,
        AutoAbility  = false,
        UseLucky     = true,
        UseMoney     = false,
        Delay        = 0.35,
        StopOnRarity = nil,
        StopOnStyle  = nil,
        StopOnAbility= nil,
        MaxSpins     = 0, -- 0 = infinite
    },
    Visual = {
        BallSkin     = nil,
        Jersey       = nil,
        JerseyTeam   = nil,
        PlayerCard   = nil,
        AntiPull     = false,
        AntiEmote    = false,
        AntiSlowMo   = false,
        ESPBall      = false,
        ESPPlayers   = false,
        FOVCircle    = false,
        FOVRadius    = 220,
        Tracer       = false,
    },
    Humanize = {
        TimingJitter = 0.035,
        AimJitter    = 0.8,
        ChanceMiss   = 0.0, -- soft miss chance for realism
        ReactionMin  = 0.04,
        ReactionMax  = 0.11,
    },
    UI = {
        ToggleKey    = Enum.KeyCode.RightShift,
        Accent       = Color3.fromRGB(120, 90, 255),
        Accent2      = Color3.fromRGB(80, 200, 255),
        Scale        = 1.0,
        Notifications= true,
    },
    Misc = {
        AntiAFK      = true,
        RejoinOnKick = false,
        AutoReady    = false,
        FPSCap       = 0,
    },
}

local STATE = {
    Running        = true,
    MenuOpen       = true,
    Connections    = {},
    OriginalSizes  = {},
    VisualParts    = {},
    ESPCache       = {},
    LastSwing      = 0,
    LastBlock      = 0,
    LastServe      = 0,
    SpinCount      = 0,
    SpinBusy       = false,
    ChargeHeld     = false,
    FOVPart        = nil,
    Notifications  = {},
}

-- ═══════════════════════════════════════════════════════════════════
-- UTILS
-- ═══════════════════════════════════════════════════════════════════
local function bind(conn)
    table.insert(STATE.Connections, conn)
    return conn
end

local function safe(fn, ...)
    local ok, a, b, c = pcall(fn, ...)
    if ok then return a, b, c end
    return nil
end

local function char()
    return lp.Character
end

local function hrp()
    local c = char()
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function hum()
    local c = char()
    return c and c:FindFirstChildOfClass("Humanoid")
end

local function head()
    local c = char()
    return c and c:FindFirstChild("Head")
end

local function notify(text, duration)
    if not CFG.UI.Notifications then return end
    duration = duration or 2.5
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = "CrowVBL",
            Text = tostring(text),
            Duration = duration,
        })
    end)
end

local function jitter(v, amount)
    amount = amount or CFG.Humanize.AimJitter
    return v + (math.random() - 0.5) * amount
end

local function humanDelay()
    local j = CFG.Humanize.TimingJitter
    return j * (0.55 + math.random() * 0.9)
end

local function reactionTime()
    local a = CFG.Humanize.ReactionMin
    local b = CFG.Humanize.ReactionMax
    return a + math.random() * (b - a)
end

local function lerp(a, b, t)
    return a + (b - a) * t
end

local function clamp(n, lo, hi)
    return math.max(lo, math.min(hi, n))
end

local function magnitude2d(a, b)
    local dx = a.X - b.X
    local dz = a.Z - b.Z
    return math.sqrt(dx * dx + dz * dz)
end

-- ═══════════════════════════════════════════════════════════════════
-- BALL / COURT
-- ═══════════════════════════════════════════════════════════════════
local BALL_TAGS = { "Ball", "Volleyball", "MatchBall" }
local BALL_NAMES = { Ball = true, Volleyball = true, MatchBall = true }

local function getBalls()
    local list = {}
    local seen = {}

    for _, tag in ipairs(BALL_TAGS) do
        for _, v in ipairs(CollectionService:GetTagged(tag)) do
            if v:IsA("Model") and v.Parent and not seen[v] then
                seen[v] = true
                table.insert(list, v)
            end
        end
    end

    if #list == 0 then
        for _, v in ipairs(workspace:GetDescendants()) do
            if v:IsA("Model") and BALL_NAMES[v.Name] and not seen[v] then
                seen[v] = true
                table.insert(list, v)
            end
        end
    end

    return list
end

local function primaryOf(model)
    if not model then return nil end
    return model.PrimaryPart
        or model:FindFirstChild("Ball")
        or model:FindFirstChild("Handle")
        or model:FindFirstChildWhichIsA("BasePart")
end

local function ballVelocity(ball)
    local p = primaryOf(ball)
    if not p then return Vector3.zero end
    return p.AssemblyLinearVelocity
end

local function predictPosition(ball, t)
    t = t or CFG.Aim.Prediction
    local p = primaryOf(ball)
    if not p then return nil end
    local vel = p.AssemblyLinearVelocity
    local grav = workspace.Gravity
    local pos = p.Position
    return Vector3.new(
        pos.X + vel.X * t,
        pos.Y + vel.Y * t - 0.5 * grav * t * t,
        pos.Z + vel.Z * t
    )
end

local function courtSide()
    local root = hrp()
    if not root then return 1 end
    return root.Position.Z >= 0 and 1 or -1
end

local function isOnCourt(pos)
    return math.abs(pos.X) < 22 and math.abs(pos.Z) < 55
end

local function cornerTarget(side)
    side = side or CFG.Aim.CornerSide
    local enemyZ = courtSide() * -42
    local left  = Vector3.new(-18, CFG.Aim.HeightBias, enemyZ)
    local right = Vector3.new( 18, CFG.Aim.HeightBias, enemyZ)

    if side == "Left" then return left end
    if side == "Right" then return right end
    if side == "Random" then
        return (math.random() > 0.5) and left or right
    end

    -- Both: prefer side away from current ball
    local balls = getBalls()
    if #balls > 0 then
        local p = primaryOf(balls[1])
        if p and p.Position.X < 0 then
            return right
        end
    end
    return left
end

local function emptySpot()
    local enemyZ = courtSide() * -38
    local spots = {
        Vector3.new(-16, 2.2, enemyZ),
        Vector3.new( 16, 2.2, enemyZ),
        Vector3.new(  0, 2.2, enemyZ - 7),
        Vector3.new(-11, 2.5, enemyZ + 3),
        Vector3.new( 11, 2.5, enemyZ + 3),
        Vector3.new( -6, 3.0, enemyZ - 4),
        Vector3.new(  6, 3.0, enemyZ - 4),
    }
    return spots[math.random(1, #spots)]
end

local function nearestBall(maxRange)
    maxRange = maxRange or CFG.Auto.Range
    local root = hrp()
    if not root then return nil, math.huge end
    local nearest, dist = nil, maxRange
    for _, ball in ipairs(getBalls()) do
        local p = primaryOf(ball)
        if p then
            local d = (p.Position - root.Position).Magnitude
            if d < dist then
                dist = d
                nearest = ball
            end
        end
    end
    return nearest, dist
end

local function ballPriority(ball)
    local p = primaryOf(ball)
    if not p then return 0 end
    if CFG.Auto.HitPriority == "Lowest" then
        return -p.Position.Y
    elseif CFG.Auto.HitPriority == "Highest" then
        return p.Position.Y
    end
    local root = hrp()
    if not root then return 0 end
    return - (p.Position - root.Position).Magnitude
end

-- ═══════════════════════════════════════════════════════════════════
-- HITBOX SYSTEM
-- ═══════════════════════════════════════════════════════════════════
local function clearVisual(ball)
    if STATE.VisualParts[ball] then
        pcall(function() STATE.VisualParts[ball]:Destroy() end)
        STATE.VisualParts[ball] = nil
    end
end

local function restoreHitbox(ball)
    local orig = STATE.OriginalSizes[ball]
    if not orig then return end
    for part, size in pairs(orig) do
        if part and part.Parent then
            pcall(function() part.Size = size end)
        end
    end
    STATE.OriginalSizes[ball] = nil
    clearVisual(ball)
end

local function applyHitbox(ball)
    if not CFG.Hitbox.Enabled then return end
    if STATE.OriginalSizes[ball] then return end
    if not ball or not ball.Parent then return end

    local mult = clamp(CFG.Hitbox.Multiplier, 1, 5)
    local orig = {}
    local parts = {}

    if CFG.Hitbox.ScalePrimaryOnly then
        local prim = primaryOf(ball)
        if prim then table.insert(parts, prim) end
    else
        for _, part in ipairs(ball:GetDescendants()) do
            if part:IsA("BasePart") then
                table.insert(parts, part)
            end
        end
    end

    for _, part in ipairs(parts) do
        orig[part] = part.Size
        pcall(function()
            part.Size = part.Size * mult
        end)
    end
    STATE.OriginalSizes[ball] = orig

    if CFG.Hitbox.Visualize then
        local prim = primaryOf(ball)
        if prim then
            local box = Instance.new("Part")
            box.Name = "CrowHBVis"
            box.Anchored = true
            box.CanCollide = false
            box.CanQuery = false
            box.CanTouch = false
            box.Material = Enum.Material.ForceField
            box.Color = CFG.Hitbox.Color
            box.Transparency = CFG.Hitbox.Transparency
            box.Size = prim.Size
            box.CFrame = prim.CFrame
            box.Parent = workspace
            STATE.VisualParts[ball] = box

            local conn
            conn = RunService.Heartbeat:Connect(function()
                if not ball.Parent or not STATE.VisualParts[ball] then
                    if conn then conn:Disconnect() end
                    return
                end
                local p = primaryOf(ball)
                if p then
                    box.CFrame = p.CFrame
                    box.Size = p.Size
                end
            end)
            bind(conn)
        end
    end
end

local function pulseHitbox()
    if not CFG.Hitbox.Enabled then return end
    local balls = getBalls()
    local count = 0
    for _, ball in ipairs(balls) do
        if count >= CFG.Hitbox.MaxBalls then break end
        applyHitbox(ball)
        count = count + 1
        if CFG.Hitbox.OnlyOnSwing then
            local delay = CFG.Hitbox.RestoreDelay + humanDelay()
            task.delay(delay, function()
                restoreHitbox(ball)
            end)
        end
    end
end

local function maintainPermanentHitbox()
    if not CFG.Hitbox.Enabled or CFG.Hitbox.OnlyOnSwing then return end
    for _, ball in ipairs(getBalls()) do
        applyHitbox(ball)
    end
    -- cleanup dead refs
    for ball in pairs(STATE.OriginalSizes) do
        if not ball.Parent then
            restoreHitbox(ball)
        end
    end
end

-- ═══════════════════════════════════════════════════════════════════
-- AIM / TILT / CORNER
-- ═══════════════════════════════════════════════════════════════════
local function bestTarget(ball)
    if CFG.Aim.AutoCorner then
        return cornerTarget(CFG.Aim.CornerSide)
    end
    if CFG.Aim.Silent and CFG.Aim.EmptySpot then
        return emptySpot()
    end
    if CFG.Aim.Silent and ball then
        local pred = predictPosition(ball, CFG.Aim.Prediction)
        if pred then
            local enemyZ = courtSide() * -40
            return Vector3.new(jitter(pred.X, 1.2), CFG.Aim.HeightBias, enemyZ)
        end
    end
    return nil
end

local function applyLook(root, target, smooth)
    if not root or not target then return end
    local look = Vector3.new(target.X - root.Position.X, 0, target.Z - root.Position.Z)
    if look.Magnitude < 0.15 then return end
    local goal = CFrame.lookAt(root.Position, root.Position + look.Unit)
    if smooth and smooth > 0 then
        root.CFrame = root.CFrame:Lerp(goal, clamp(smooth, 0.04, 1))
    else
        root.CFrame = goal
    end
end

local function tryTilt(ball)
    if not (CFG.Aim.AutoTilt or CFG.Aim.AutoCorner or CFG.Aim.PartialTilt or CFG.Aim.Silent or CFG.Aim.Directional) then
        return
    end
    local root = hrp()
    if not root then return end
    local target = bestTarget(ball)
    if not target then return end
    applyLook(root, target, CFG.Aim.Smooth)
end

local function cameraLookAt(target)
    if not target then return end
    local cf = CFrame.lookAt(camera.CFrame.Position, target)
    camera.CFrame = camera.CFrame:Lerp(cf, 0.25)
end

-- ═══════════════════════════════════════════════════════════════════
-- INPUT SIMULATION
-- ═══════════════════════════════════════════════════════════════════
local function clickDown()
    pcall(function()
        if mouse1press then
            mouse1press()
        else
            VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 0)
        end
    end)
end

local function clickUp()
    pcall(function()
        if mouse1release then
            mouse1release()
        else
            VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 0)
        end
    end)
end

local function keyPulse(key, hold)
    hold = hold or 0.05
    pcall(function()
        VirtualInputManager:SendKeyEvent(true, key, false, game)
        task.wait(hold)
        VirtualInputManager:SendKeyEvent(false, key, false, game)
    end)
end

local function doSwing()
    if math.random() < CFG.Humanize.ChanceMiss then return end
    clickDown()
    task.wait(0.035 + humanDelay() * 0.4)
    clickUp()
end

-- ═══════════════════════════════════════════════════════════════════
-- AUTO SYSTEMS
-- ═══════════════════════════════════════════════════════════════════
local function tryAutoHit()
    if not CFG.Auto.Hit then return end
    local root = hrp()
    local humanoid = hum()
    if not root or not humanoid or humanoid.Health <= 0 then return end

    local balls = getBalls()
    if #balls == 0 then return end

    table.sort(balls, function(a, b)
        return ballPriority(a) > ballPriority(b)
    end)

    local nearest = balls[1]
    local p = primaryOf(nearest)
    if not p then return end
    local dist = (p.Position - root.Position).Magnitude
    if dist > CFG.Auto.Range then return end

    local now = tick()
    if now - STATE.LastSwing < 0.22 + humanDelay() then return end
    STATE.LastSwing = now

    task.wait(reactionTime())

    if CFG.Hitbox.Enabled and CFG.Hitbox.OnlyOnSwing then
        pulseHitbox()
    end

    tryTilt(nearest)
    doSwing()
end

local function tryAutoBlock()
    if not CFG.Auto.Block then return end
    local root = hrp()
    local humanoid = hum()
    if not root or not humanoid then return end

    local ball, dist = nearestBall(CFG.Auto.BlockRange)
    if not ball or dist > CFG.Auto.BlockRange then return end

    local p = primaryOf(ball)
    if not p then return end
    -- only block if ball is high and coming toward us
    local vel = ballVelocity(ball)
    local toward = (p.Position - root.Position)
    if toward.Y < 1.5 then return end
    if vel.Y > 2 then return end -- still rising

    local now = tick()
    if now - STATE.LastBlock < 0.4 then return end
    STATE.LastBlock = now

    tryTilt(ball)
    keyPulse(Enum.KeyCode.F, 0.08)
end

local function tryMaxCharge()
    if not (CFG.Auto.MaxCharge or CFG.Auto.MaxServe) then return end
    -- hold click pattern for charge (soft)
    if not STATE.ChargeHeld then
        STATE.ChargeHeld = true
        task.spawn(function()
            clickDown()
            task.wait(CFG.Auto.ChargeHold + humanDelay())
            clickUp()
            STATE.ChargeHeld = false
        end)
    end
end

-- ═══════════════════════════════════════════════════════════════════
-- MOVEMENT
-- ═══════════════════════════════════════════════════════════════════
local function applyMoveInAir()
    if not CFG.Movement.MoveInAir then return end
    local humanoid = hum()
    local root = hrp()
    if not humanoid or not root then return end

    local state = humanoid:GetState()
    if state ~= Enum.HumanoidStateType.Freefall
        and state ~= Enum.HumanoidStateType.Jumping
        and humanoid.FloorMaterial ~= Enum.Material.Air then
        return
    end

    local move = humanoid.MoveDirection
    if move.Magnitude < 0.05 then return end

    local speed = CFG.Movement.AirSpeed * CFG.Movement.AirAccel
    local current = root.AssemblyLinearVelocity
    root.AssemblyLinearVelocity = Vector3.new(
        move.X * speed,
        current.Y,
        move.Z * speed
    )
end

local function applyMidAirRotation()
    if not (CFG.Movement.MidAirRotation or CFG.Aim.JumpRotate) then return end
    local humanoid = hum()
    local root = hrp()
    if not humanoid or not root then return end
    local state = humanoid:GetState()
    if state ~= Enum.HumanoidStateType.Jumping
        and state ~= Enum.HumanoidStateType.Freefall then
        return
    end
    local look = camera.CFrame.LookVector
    local flat = Vector3.new(look.X, 0, look.Z)
    if flat.Magnitude < 0.1 then return end
    root.CFrame = CFrame.lookAt(root.Position, root.Position + flat)
end

local function applySpeed()
    if not CFG.Movement.SpeedHack then return end
    local humanoid = hum()
    if not humanoid then return end
    local base = 16
    pcall(function()
        humanoid.WalkSpeed = base * CFG.Movement.SpeedMultiplier
    end)
end

local function applyInfiniteJump()
    if not CFG.Movement.InfiniteJump then return end
    -- soft: allow jump state reset when space held
end

-- ═══════════════════════════════════════════════════════════════════
-- STYLE STATS
-- ═══════════════════════════════════════════════════════════════════
local STAT_KEYS = {
    "SpikePower", "JumpPower", "ServePower", "SetPower",
    "BumpPower", "BlockPower", "DiveSpeed", "TiltPower",
    "Speed", "Stamina",
}

local function findStatContainer(c)
    return c:FindFirstChild("Style")
        or c:FindFirstChild("Stats")
        or c:FindFirstChild("PlayerStats")
        or c:FindFirstChild("Attributes")
        or c
end

local function applyStats()
    local c = char()
    if not c then return end
    local container = findStatContainer(c)

    for _, key in ipairs(STAT_KEYS) do
        local mult = CFG.Stats[key]
        if mult and mult ~= 1 then
            pcall(function() c:SetAttribute(key, mult) end)
            pcall(function()
                local nv = container:FindFirstChild(key)
                if nv and (nv:IsA("NumberValue") or nv:IsA("IntValue") or nv:IsA("NumberAttribute")) then
                    if nv.Value then nv.Value = mult end
                end
            end)
            -- also try humanoid for JumpPower-like
            if key == "JumpPower" then
                local h = hum()
                if h then
                    pcall(function()
                        if h.JumpPower then
                            h.JumpPower = 50 * mult
                        end
                        if h.JumpHeight then
                            h.JumpHeight = 7.2 * mult
                        end
                    end)
                end
            end
        end
    end
end

-- ═══════════════════════════════════════════════════════════════════
-- SPIN (soft remote scan)
-- ═══════════════════════════════════════════════════════════════════
local spinRemotes = {
    Style = nil,
    Ability = nil,
}

local function scanSpinRemotes()
    local function dig(root, depth)
        if depth > 5 then return end
        for _, v in ipairs(root:GetChildren()) do
            local n = string.lower(v.Name)
            if v:IsA("RemoteEvent") or v:IsA("RemoteFunction") then
                if n:find("style") and n:find("spin") then
                    spinRemotes.Style = v
                elseif n:find("ability") and n:find("spin") then
                    spinRemotes.Ability = v
                elseif n:find("gacha") or n:find("roll") then
                    if not spinRemotes.Style then spinRemotes.Style = v end
                end
            end
            dig(v, depth + 1)
        end
    end
    pcall(function() dig(ReplicatedStorage, 0) end)
end

local function tryAutoSpin()
    if STATE.SpinBusy then return end
    if not (CFG.Spin.AutoStyle or CFG.Spin.AutoAbility) then return end
    if CFG.Spin.MaxSpins > 0 and STATE.SpinCount >= CFG.Spin.MaxSpins then return end

    STATE.SpinBusy = true
    task.spawn(function()
        if not spinRemotes.Style and not spinRemotes.Ability then
            scanSpinRemotes()
        end

        if CFG.Spin.AutoStyle and spinRemotes.Style then
            pcall(function()
                if spinRemotes.Style:IsA("RemoteEvent") then
                    spinRemotes.Style:FireServer(CFG.Spin.UseLucky and "Lucky" or "Normal")
                else
                    spinRemotes.Style:InvokeServer(CFG.Spin.UseLucky and "Lucky" or "Normal")
                end
            end)
            STATE.SpinCount = STATE.SpinCount + 1
        end

        if CFG.Spin.AutoAbility and spinRemotes.Ability then
            pcall(function()
                if spinRemotes.Ability:IsA("RemoteEvent") then
                    spinRemotes.Ability:FireServer()
                else
                    spinRemotes.Ability:InvokeServer()
                end
            end)
            STATE.SpinCount = STATE.SpinCount + 1
        end

        task.wait(CFG.Spin.Delay + humanDelay())
        STATE.SpinBusy = false
    end)
end

-- ═══════════════════════════════════════════════════════════════════
-- VISUAL: BALL SKIN
-- ═══════════════════════════════════════════════════════════════════
local function hideBallMeshes(ball)
    for _, part in ipairs(ball:GetDescendants()) do
        if part:IsA("BasePart") then
            part.Transparency = 1
            part.CastShadow = false
        elseif part:IsA("Decal") or part:IsA("Texture") then
            part.Transparency = 1
        elseif part:IsA("Beam") or part:IsA("Trail") or part:IsA("ParticleEmitter") then
            pcall(function() part.Enabled = false end)
        end
    end
end

local function applyBallSkin(ball, skinName)
    if not skinName or skinName == "" or skinName == "ClassicBall" then return end
    if ball:GetAttribute("CrowSkin") == skinName then return end

    local assets = ReplicatedStorage:FindFirstChild("Assets")
        or ReplicatedStorage:FindFirstChild("Balls")
        or ReplicatedStorage:FindFirstChild("Cosmetics")
    if not assets then return end

    local folder = assets:FindFirstChild("Ball")
        or assets:FindFirstChild("Balls")
        or assets:FindFirstChild("BallSkins")
    if not folder then return end

    local skinModel = folder:FindFirstChild(skinName)
    if not skinModel then
        -- fuzzy
        for _, child in ipairs(folder:GetChildren()) do
            if string.lower(child.Name):find(string.lower(skinName), 1, true) then
                skinModel = child
                break
            end
        end
    end
    if not skinModel or not skinModel:IsA("Model") then return end

    hideBallMeshes(ball)
    local primary = primaryOf(ball)
    if not primary then return end

    -- remove previous crow skins
    for _, child in ipairs(ball:GetChildren()) do
        if child.Name == "CrowSkinClone" then
            child:Destroy()
        end
    end

    local clone = skinModel:Clone()
    clone.Name = "CrowSkinClone"
    local clonePrim = primaryOf(clone)
    if not clonePrim then
        clone:Destroy()
        return
    end

    local ballSize = primary.Size
    local skinSize = clonePrim.Size
    local scale = 1
    if skinSize.Magnitude > 0.01 then
        scale = math.min(
            ballSize.X / math.max(skinSize.X, 0.001),
            ballSize.Y / math.max(skinSize.Y, 0.001),
            ballSize.Z / math.max(skinSize.Z, 0.001)
        )
    end
    pcall(function() clone:ScaleTo(scale) end)
    pcall(function() clone:PivotTo(primary.CFrame) end)

    for _, part in ipairs(clone:GetDescendants()) do
        if part:IsA("BasePart") then
            part.CanCollide = false
            part.CanQuery = false
            part.CanTouch = false
            part.CastShadow = false
            part.Massless = true
        end
    end
    clone.Parent = ball
    local weld = Instance.new("WeldConstraint")
    weld.Part0 = primary
    weld.Part1 = clonePrim
    weld.Parent = clonePrim
    ball:SetAttribute("CrowSkin", skinName)
end

local function sweepBallSkins()
    local skin = CFG.Visual.BallSkin
    if not skin then return end
    for _, ball in ipairs(getBalls()) do
        applyBallSkin(ball, skin)
    end
end

-- ═══════════════════════════════════════════════════════════════════
-- VISUAL: JERSEY
-- ═══════════════════════════════════════════════════════════════════
local function applyJersey()
    local id = CFG.Visual.Jersey
    if not id or id == "" then return end
    local c = char()
    if not c then return end

    local ok, JerseyTool = pcall(function()
        return require(ReplicatedStorage.Tools.Jersey)
    end)
    if ok and JerseyTool and type(JerseyTool.set) == "function" then
        local team = CFG.Visual.JerseyTeam or "White Team"
        pcall(function()
            JerseyTool.set({
                Character = c,
                Id = id,
                Player = lp,
                TeamName = team,
            })
        end)
        return
    end

    -- fallback: try shirt/pants
    pcall(function()
        local shirt = c:FindFirstChildOfClass("Shirt")
        if shirt then shirt.ShirtTemplate = "rbxassetid://" .. tostring(id) end
    end)
end

-- ═══════════════════════════════════════════════════════════════════
-- VISUAL: PLAYERCARD HOOK
-- ═══════════════════════════════════════════════════════════════════
local cardHooked = false
local function hookPlayerCard()
    if cardHooked then return end
    if not hookfunction or not newcclosure then return end

    local ok, knit = pcall(function()
        return require(ReplicatedStorage.Packages.Knit)
    end)
    if not ok or type(knit) ~= "table" then return end

    local ok2, ctrl = pcall(function()
        return knit.GetController("PlayerCardController")
    end)
    if not ok2 or type(ctrl) ~= "table" then return end
    if type(ctrl.DisplayFlashCard) ~= "function" then return end

    local original = ctrl.DisplayFlashCard
    hookfunction(ctrl.DisplayFlashCard, newcclosure(function(self, data)
        local id = CFG.Visual.PlayerCard
        if id and type(data) == "table" then
            local clone = {}
            for k, v in pairs(data) do clone[k] = v end
            clone.PlayerCardItemId = id
            clone.CardId = id
            return original(self, clone)
        end
        return original(self, data)
    end))
    cardHooked = true
    notify("PlayerCard hooked")
end

-- ═══════════════════════════════════════════════════════════════════
-- ESP / VISUAL AIDS
-- ═══════════════════════════════════════════════════════════════════
local function clearESP()
    for obj, ad in pairs(STATE.ESPCache) do
        pcall(function() ad:Destroy() end)
        STATE.ESPCache[obj] = nil
    end
end

local function ensureHighlight(obj, color)
    if STATE.ESPCache[obj] then return STATE.ESPCache[obj] end
    local h = Instance.new("Highlight")
    h.Name = "CrowESP"
    h.Adornee = obj
    h.FillColor = color
    h.OutlineColor = Color3.new(1, 1, 1)
    h.FillTransparency = 0.55
    h.OutlineTransparency = 0.2
    h.Parent = obj
    STATE.ESPCache[obj] = h
    return h
end

local function updateESP()
    if not CFG.Visual.ESPBall and not CFG.Visual.ESPPlayers then
        clearESP()
        return
    end

    if CFG.Visual.ESPBall then
        for _, ball in ipairs(getBalls()) do
            ensureHighlight(ball, Color3.fromRGB(80, 200, 255))
        end
    end

    if CFG.Visual.ESPPlayers then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= lp and plr.Character then
                ensureHighlight(plr.Character, Color3.fromRGB(255, 120, 80))
            end
        end
    end

    -- cleanup
    for obj, ad in pairs(STATE.ESPCache) do
        if not obj.Parent then
            pcall(function() ad:Destroy() end)
            STATE.ESPCache[obj] = nil
        end
    end
end

local function updateFOVCircle()
    if not CFG.Visual.FOVCircle then
        if STATE.FOVPart then
            STATE.FOVPart:Destroy()
            STATE.FOVPart = nil
        end
        return
    end
    -- simple screen gui circle would be better; use a part as soft marker for now
end

-- ═══════════════════════════════════════════════════════════════════
-- ANTI SYSTEMS
-- ═══════════════════════════════════════════════════════════════════
local function applyAnti()
    if CFG.Visual.AntiSlowMo then
        pcall(function()
            if Lighting:FindFirstChild("SlowMo") then
                Lighting.SlowMo:Destroy()
            end
            local blur = Lighting:FindFirstChildOfClass("BlurEffect")
            if blur then blur.Size = 0 end
        end)
    end
end

local function antiAFK()
    if not CFG.Misc.AntiAFK then return end
    pcall(function()
        local vu = game:GetService("VirtualUser")
        vu:CaptureController()
        vu:ClickButton2(Vector2.new())
    end)
end

-- ═══════════════════════════════════════════════════════════════════
-- UI — GLASS CARD
-- ═══════════════════════════════════════════════════════════════════
local function makeUI()
    local gui = Instance.new("ScreenGui")
    gui.Name = "CrowVBL"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.DisplayOrder = 140
    gui.IgnoreGuiInset = true
    pcall(function() gui.Parent = CoreGui end)
    if not gui.Parent then gui.Parent = pg end

    local accent  = CFG.UI.Accent
    local accent2 = CFG.UI.Accent2

    local main = Instance.new("Frame")
    main.Name = "Main"
    main.Size = UDim2.fromOffset(440, 560)
    main.Position = UDim2.new(0.5, -220, 0.5, -280)
    main.BackgroundColor3 = Color3.fromRGB(14, 14, 20)
    main.BackgroundTransparency = 0.08
    main.BorderSizePixel = 0
    main.Parent = gui
    Instance.new("UICorner", main).CornerRadius = UDim.new(0, 16)
    local stroke = Instance.new("UIStroke", main)
    stroke.Color = Color3.fromRGB(70, 60, 110)
    stroke.Thickness = 1.2
    stroke.Transparency = 0.35

    local shadow = Instance.new("ImageLabel")
    shadow.BackgroundTransparency = 1
    shadow.Image = "rbxassetid://6014261993"
    shadow.ImageColor3 = Color3.new(0, 0, 0)
    shadow.ImageTransparency = 0.5
    shadow.ScaleType = Enum.ScaleType.Slice
    shadow.SliceCenter = Rect.new(49, 49, 450, 450)
    shadow.Size = UDim2.new(1, 50, 1, 50)
    shadow.Position = UDim2.fromOffset(-25, -20)
    shadow.ZIndex = 0
    shadow.Parent = main

    -- Header
    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, 52)
    header.BackgroundColor3 = Color3.fromRGB(20, 18, 30)
    header.BackgroundTransparency = 0.15
    header.BorderSizePixel = 0
    header.Parent = main
    Instance.new("UICorner", header).CornerRadius = UDim.new(0, 16)

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -110, 1, 0)
    title.Position = UDim2.fromOffset(18, 0)
    title.BackgroundTransparency = 1
    title.Text = "CrowVBL  ·  Soft v2.1"
    title.Font = Enum.Font.GothamBold
    title.TextSize = 17
    title.TextColor3 = Color3.fromRGB(240, 235, 255)
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = header

    local badge = Instance.new("TextLabel")
    badge.Size = UDim2.fromOffset(54, 20)
    badge.Position = UDim2.new(1, -100, 0.5, -10)
    badge.BackgroundColor3 = accent
    badge.Text = "SOFT"
    badge.Font = Enum.Font.GothamBold
    badge.TextSize = 11
    badge.TextColor3 = Color3.new(1, 1, 1)
    badge.Parent = header
    Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 6)

    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.fromOffset(28, 28)
    closeBtn.Position = UDim2.new(1, -38, 0.5, -14)
    closeBtn.BackgroundColor3 = Color3.fromRGB(45, 40, 60)
    closeBtn.Text = "×"
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.TextSize = 18
    closeBtn.TextColor3 = Color3.fromRGB(210, 200, 230)
    closeBtn.Parent = header
    Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 8)

    -- Tabs
    local tabBar = Instance.new("Frame")
    tabBar.Size = UDim2.new(1, -20, 0, 36)
    tabBar.Position = UDim2.fromOffset(10, 58)
    tabBar.BackgroundTransparency = 1
    tabBar.Parent = main

    local tabLayout = Instance.new("UIListLayout", tabBar)
    tabLayout.FillDirection = Enum.FillDirection.Horizontal
    tabLayout.Padding = UDim.new(0, 5)

    local content = Instance.new("ScrollingFrame")
    content.Name = "Content"
    content.Size = UDim2.new(1, -20, 1, -108)
    content.Position = UDim2.fromOffset(10, 100)
    content.BackgroundTransparency = 1
    content.BorderSizePixel = 0
    content.ScrollBarThickness = 3
    content.ScrollBarImageColor3 = accent
    content.CanvasSize = UDim2.new(0, 0, 0, 0)
    content.AutomaticCanvasSize = Enum.AutomaticSize.Y
    content.Parent = main

    local contentLayout = Instance.new("UIListLayout", content)
    contentLayout.Padding = UDim.new(0, 7)
    contentLayout.SortOrder = Enum.SortOrder.LayoutOrder

    local tabs, pages = {}, {}
    local currentTab = "Combat"

    local function clearPage()
        for _, child in ipairs(content:GetChildren()) do
            if not child:IsA("UIListLayout") then
                child:Destroy()
            end
        end
    end

    local function section(name)
        local f = Instance.new("TextLabel")
        f.Size = UDim2.new(1, 0, 0, 20)
        f.BackgroundTransparency = 1
        f.Text = "  " .. name
        f.Font = Enum.Font.GothamBold
        f.TextSize = 12
        f.TextColor3 = accent2
        f.TextXAlignment = Enum.TextXAlignment.Left
        f.LayoutOrder = #content:GetChildren()
        f.Parent = content
        return f
    end

    local function toggle(label, get, set)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 34)
        row.BackgroundColor3 = Color3.fromRGB(26, 24, 38)
        row.BackgroundTransparency = 0.25
        row.BorderSizePixel = 0
        row.LayoutOrder = #content:GetChildren()
        row.Parent = content
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 9)

        local t = Instance.new("TextLabel")
        t.Size = UDim2.new(1, -64, 1, 0)
        t.Position = UDim2.fromOffset(14, 0)
        t.BackgroundTransparency = 1
        t.Text = label
        t.Font = Enum.Font.Gotham
        t.TextSize = 13
        t.TextColor3 = Color3.fromRGB(225, 220, 245)
        t.TextXAlignment = Enum.TextXAlignment.Left
        t.Parent = row

        local btn = Instance.new("TextButton")
        btn.Size = UDim2.fromOffset(46, 24)
        btn.Position = UDim2.new(1, -54, 0.5, -12)
        btn.BackgroundColor3 = get() and accent or Color3.fromRGB(48, 46, 62)
        btn.Text = get() and "ON" or "OFF"
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 11
        btn.TextColor3 = Color3.new(1, 1, 1)
        btn.Parent = row
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)

        btn.MouseButton1Click:Connect(function()
            local v = not get()
            set(v)
            btn.Text = v and "ON" or "OFF"
            btn.BackgroundColor3 = v and accent or Color3.fromRGB(48, 46, 62)
        end)
        return row
    end

    local function slider(label, get, set, min, max, step)
        step = step or 0.05
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 54)
        row.BackgroundColor3 = Color3.fromRGB(26, 24, 38)
        row.BackgroundTransparency = 0.25
        row.BorderSizePixel = 0
        row.LayoutOrder = #content:GetChildren()
        row.Parent = content
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 9)

        local t = Instance.new("TextLabel")
        t.Size = UDim2.new(1, -72, 0, 20)
        t.Position = UDim2.fromOffset(14, 5)
        t.BackgroundTransparency = 1
        t.Text = label
        t.Font = Enum.Font.Gotham
        t.TextSize = 12
        t.TextColor3 = Color3.fromRGB(225, 220, 245)
        t.TextXAlignment = Enum.TextXAlignment.Left
        t.Parent = row

        local val = Instance.new("TextLabel")
        val.Size = UDim2.fromOffset(54, 20)
        val.Position = UDim2.new(1, -62, 0, 5)
        val.BackgroundTransparency = 1
        val.Text = string.format("%.2f", get())
        val.Font = Enum.Font.GothamBold
        val.TextSize = 12
        val.TextColor3 = accent2
        val.TextXAlignment = Enum.TextXAlignment.Right
        val.Parent = row

        local bar = Instance.new("Frame")
        bar.Size = UDim2.new(1, -28, 0, 8)
        bar.Position = UDim2.fromOffset(14, 34)
        bar.BackgroundColor3 = Color3.fromRGB(38, 36, 52)
        bar.BorderSizePixel = 0
        bar.Parent = row
        Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

        local fill = Instance.new("Frame")
        local rel0 = clamp((get() - min) / (max - min), 0, 1)
        fill.Size = UDim2.new(rel0, 0, 1, 0)
        fill.BackgroundColor3 = accent
        fill.BorderSizePixel = 0
        fill.Parent = bar
        Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

        local dragging = false
        local function update(x)
            local rel = clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
            local v = min + rel * (max - min)
            v = math.floor(v / step + 0.5) * step
            set(v)
            fill.Size = UDim2.new(rel, 0, 1, 0)
            val.Text = string.format("%.2f", v)
        end
        bar.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                update(input.Position.X)
            end
        end)
        bind(UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
                or input.UserInputType == Enum.UserInputType.Touch) then
                update(input.Position.X)
            end
        end))
        bind(UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end))
        return row
    end

    local function inputRow(label, get, set)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 38)
        row.BackgroundColor3 = Color3.fromRGB(26, 24, 38)
        row.BackgroundTransparency = 0.25
        row.BorderSizePixel = 0
        row.LayoutOrder = #content:GetChildren()
        row.Parent = content
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 9)

        local t = Instance.new("TextLabel")
        t.Size = UDim2.new(0.38, 0, 1, 0)
        t.Position = UDim2.fromOffset(14, 0)
        t.BackgroundTransparency = 1
        t.Text = label
        t.Font = Enum.Font.Gotham
        t.TextSize = 12
        t.TextColor3 = Color3.fromRGB(225, 220, 245)
        t.TextXAlignment = Enum.TextXAlignment.Left
        t.Parent = row

        local box = Instance.new("TextBox")
        box.Size = UDim2.new(0.58, -16, 0, 26)
        box.Position = UDim2.new(0.42, 0, 0.5, -13)
        box.BackgroundColor3 = Color3.fromRGB(18, 16, 28)
        box.Text = tostring(get() or "")
        box.PlaceholderText = "id / name"
        box.Font = Enum.Font.Code
        box.TextSize = 12
        box.TextColor3 = Color3.fromRGB(235, 230, 255)
        box.ClearTextOnFocus = false
        box.Parent = row
        Instance.new("UICorner", box).CornerRadius = UDim.new(0, 7)
        box.FocusLost:Connect(function()
            local txt = box.Text
            set((txt ~= "" and txt) or nil)
        end)
        return row
    end

    local function buildCombat()
        section("HITBOX")
        toggle("Enable Hitbox", function() return CFG.Hitbox.Enabled end, function(v) CFG.Hitbox.Enabled = v end)
        toggle("Only On Swing", function() return CFG.Hitbox.OnlyOnSwing end, function(v) CFG.Hitbox.OnlyOnSwing = v end)
        toggle("Visualizer", function() return CFG.Hitbox.Visualize end, function(v) CFG.Hitbox.Visualize = v end)
        toggle("Primary Only", function() return CFG.Hitbox.ScalePrimaryOnly end, function(v) CFG.Hitbox.ScalePrimaryOnly = v end)
        slider("Multiplier", function() return CFG.Hitbox.Multiplier end, function(v) CFG.Hitbox.Multiplier = v end, 1, 4.5, 0.1)
        slider("Restore Delay", function() return CFG.Hitbox.RestoreDelay end, function(v) CFG.Hitbox.RestoreDelay = v end, 0.05, 0.4, 0.01)

        section("AIM / TILT")
        toggle("Silent Aim", function() return CFG.Aim.Silent end, function(v) CFG.Aim.Silent = v end)
        toggle("Directional Hit", function() return CFG.Aim.Directional end, function(v) CFG.Aim.Directional = v end)
        toggle("Auto Tilt", function() return CFG.Aim.AutoTilt end, function(v) CFG.Aim.AutoTilt = v end)
        toggle("Partial Tilt", function() return CFG.Aim.PartialTilt end, function(v) CFG.Aim.PartialTilt = v end)
        toggle("Auto Corner", function() return CFG.Aim.AutoCorner end, function(v) CFG.Aim.AutoCorner = v end)
        toggle("Empty Spot", function() return CFG.Aim.EmptySpot end, function(v) CFG.Aim.EmptySpot = v end)
        toggle("Jump Rotate", function() return CFG.Aim.JumpRotate end, function(v) CFG.Aim.JumpRotate = v end)
        slider("Smooth", function() return CFG.Aim.Smooth end, function(v) CFG.Aim.Smooth = v end, 0.05, 1, 0.05)
        slider("Prediction", function() return CFG.Aim.Prediction end, function(v) CFG.Aim.Prediction = v end, 0, 0.25, 0.01)
        slider("Height Bias", function() return CFG.Aim.HeightBias end, function(v) CFG.Aim.HeightBias = v end, 0.5, 4, 0.1)

        section("AUTO")
        toggle("Auto Hit", function() return CFG.Auto.Hit end, function(v) CFG.Auto.Hit = v end)
        toggle("Auto Block", function() return CFG.Auto.Block end, function(v) CFG.Auto.Block = v end)
        toggle("Max Serve", function() return CFG.Auto.MaxServe end, function(v) CFG.Auto.MaxServe = v end)
        toggle("Max Charge", function() return CFG.Auto.MaxCharge end, function(v) CFG.Auto.MaxCharge = v end)
        slider("Hit Range", function() return CFG.Auto.Range end, function(v) CFG.Auto.Range = v end, 8, 32, 1)
        slider("Block Range", function() return CFG.Auto.BlockRange end, function(v) CFG.Auto.BlockRange = v end, 6, 20, 1)
        slider("Charge Hold", function() return CFG.Auto.ChargeHold end, function(v) CFG.Auto.ChargeHold = v end, 0.3, 1.5, 0.05)
    end

    local function buildMovement()
        section("MOVEMENT")
        toggle("Move In Air", function() return CFG.Movement.MoveInAir end, function(v) CFG.Movement.MoveInAir = v end)
        toggle("Mid-Air Rotation", function() return CFG.Movement.MidAirRotation end, function(v) CFG.Movement.MidAirRotation = v end)
        toggle("No Cooldown", function() return CFG.Movement.NoCooldown end, function(v) CFG.Movement.NoCooldown = v end)
        toggle("Speed Hack", function() return CFG.Movement.SpeedHack end, function(v) CFG.Movement.SpeedHack = v end)
        toggle("Dive Boost", function() return CFG.Movement.DiveBoost end, function(v) CFG.Movement.DiveBoost = v end)
        slider("Air Speed", function() return CFG.Movement.AirSpeed end, function(v) CFG.Movement.AirSpeed = v end, 10, 70, 1)
        slider("Air Accel", function() return CFG.Movement.AirAccel end, function(v) CFG.Movement.AirAccel = v end, 0.8, 2.5, 0.05)
        slider("Speed Mult", function() return CFG.Movement.SpeedMultiplier end, function(v) CFG.Movement.SpeedMultiplier = v end, 1, 2, 0.05)

        section("STYLE STATS")
        for _, key in ipairs(STAT_KEYS) do
            slider(key, function() return CFG.Stats[key] end, function(v) CFG.Stats[key] = v end, 0.5, 3.0, 0.05)
        end
    end

    local function buildSpin()
        section("AUTO SPIN")
        toggle("Auto Style Spin", function() return CFG.Spin.AutoStyle end, function(v) CFG.Spin.AutoStyle = v end)
        toggle("Auto Ability Spin", function() return CFG.Spin.AutoAbility end, function(v) CFG.Spin.AutoAbility = v end)
        toggle("Use Lucky", function() return CFG.Spin.UseLucky end, function(v) CFG.Spin.UseLucky = v end)
        toggle("Use Money", function() return CFG.Spin.UseMoney end, function(v) CFG.Spin.UseMoney = v end)
        slider("Spin Delay", function() return CFG.Spin.Delay end, function(v) CFG.Spin.Delay = v end, 0.15, 1.5, 0.05)
        inputProp("Stop On Rarity", function() return CFG.Spin.StopOnRarity end, function(v) CFG.Spin.StopOnRarity = v end)
        inputProp("Stop On Style", function() return CFG.Spin.StopOnStyle end, function(v) CFG.Spin.StopOnStyle = v end)
        inputProp("Stop On Ability", function() return CFG.Spin.StopOnAbility end, function(v) CFG.Spin.StopOnAbility = v end)
        inputProp("Max Spins (0=inf)", function() return tostring(CFG.Spin.MaxSpins) end, function(v)
            CFG.Spin.MaxSpins = tonumber(v) or 0
        end)
    end

    local function buildVisual()
        section("COSMETICS (client)")
        inputProp("Ball Skin", function() return CFG.Visual.BallSkin end, function(v)
            CFG.Visual.BallSkin = v
            sweepBallSkins()
        end)
        inputProp("Jersey Id", function() return CFG.Visual.Jersey end, function(v)
            CFG.Visual.Jersey = v
            applyJersey()
        end)
        inputProp("Jersey Team", function() return CFG.Visual.JerseyTeam end, function(v)
            CFG.Visual.JerseyTeam = v
            applyJersey()
        end)
        inputProp("PlayerCard Id", function() return CFG.Visual.PlayerCard end, function(v)
            CFG.Visual.PlayerCard = v
            hookPlayerCard()
        end)

        section("ESP / AIDS")
        toggle("ESP Ball", function() return CFG.Visual.ESPBall end, function(v) CFG.Visual.ESPBall = v end)
        toggle("ESP Players", function() return CFG.Visual.ESPPlayers end, function(v) CFG.Visual.ESPPlayers = v end)
        toggle("FOV Circle", function() return CFG.Visual.FOVCircle end, function(v) CFG.Visual.FOVCircle = v end)
        toggle("Tracer", function() return CFG.Visual.Tracer end, function(v) CFG.Visual.Tracer = v end)

        section("ANTI")
        toggle("Anti Pull", function() return CFG.Visual.AntiPull end, function(v) CFG.Visual.AntiPull = v end)
        toggle("Anti Emote", function() return CFG.Visual.AntiEmote end, function(v) CFG.Visual.AntiEmote = v end)
        toggle("Anti Slow-Mo", function() return CFG.Visual.AntiSlowMo end, function(v) CFG.Visual.AntiSlowMo = v end)
    end

    local function buildSettings()
        section("HUMANIZE")
        slider("Timing Jitter", function() return CFG.Humanize.TimingJitter end, function(v) CFG.Humanize.TimingJitter = v end, 0, 0.12, 0.005)
        slider("Aim Jitter", function() return CFG.Humanize.AimJitter end, function(v) CFG.Humanize.AimJitter = v end, 0, 2.5, 0.1)
        slider("Miss Chance", function() return CFG.Humanize.ChanceMiss end, function(v) CFG.Humanize.ChanceMiss = v end, 0, 0.25, 0.01)
        slider("Reaction Min", function() return CFG.Humanize.ReactionMin end, function(v) CFG.Humanize.ReactionMin = v end, 0.01, 0.2, 0.01)
        slider("Reaction Max", function() return CFG.Humanize.ReactionMax end, function(v) CFG.Humanize.ReactionMax = v end, 0.05, 0.3, 0.01)

        section("MISC")
        toggle("Anti AFK", function() return CFG.Misc.AntiAFK end, function(v) CFG.Misc.AntiAFK = v end)
        toggle("Notifications", function() return CFG.UI.Notifications end, function(v) CFG.UI.Notifications = v end)

        section("SYSTEM")
        local unload = Instance.new("TextButton")
        unload.Size = UDim2.new(1, 0, 0, 38)
        unload.BackgroundColor3 = Color3.fromRGB(170, 55, 75)
        unload.Text = "Unload CrowVBL"
        unload.Font = Enum.Font.GothamBold
        unload.TextSize = 14
        unload.TextColor3 = Color3.new(1, 1, 1)
        unload.LayoutOrder = 999
        unload.Parent = content
        Instance.new("UICorner", unload).CornerRadius = UDim.new(0, 9)
        unload.MouseButton1Click:Connect(function()
            getgenv().CrowVBL_Unload()
        end)

        local rescan = Instance.new("TextButton")
        rescan.Size = UDim2.new(1, 0, 0, 34)
        rescan.BackgroundColor3 = Color3.fromRGB(50, 70, 120)
        rescan.Text = "Rescan Spin Remotes"
        rescan.Font = Enum.Font.GothamBold
        rescan.TextSize = 13
        rescan.TextColor3 = Color3.new(1, 1, 1)
        rescan.LayoutOrder = 998
        rescan.Parent = content
        Instance.new("UICorner", rescan).CornerRadius = UDim.new(0, 9)
        rescan.MouseButton1Click:Connect(function()
            spinRemotes.Style = nil
            spinRemotes.Ability = nil
            scanSpinRemotes()
            notify("Remotes rescanned")
        end)
    end

    pages.Combat   = buildCombat
    pages.Movement = buildMovement
    pages.Spin     = buildSpin
    pages.Visual   = buildVisual
    pages.Settings = buildSettings

    local function switch(name)
        currentTab = name
        clearPage()
        if pages[name] then pages[name]() end
        for n, btn in pairs(tabs) do
            btn.BackgroundColor3 = (n == name) and accent or Color3.fromRGB(32, 30, 48)
        end
    end

    for _, name in ipairs({ "Combat", "Movement", "Spin", "Visual", "Settings" }) do
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(78, 32)
        b.BackgroundColor3 = Color3.fromRGB(32, 30, 48)
        b.Text = name
        b.Font = Enum.Font.GothamBold
        b.TextSize = 12
        b.TextColor3 = Color3.fromRGB(235, 230, 250)
        b.Parent = tabBar
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
        b.MouseButton1Click:Connect(function() switch(name) end)
        tabs[name] = b
    end

    switch("Combat")

    -- drag
    local dragging, dragStart, startPos
    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = main.Position
        end
    end)
    bind(UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            main.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end))
    bind(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))

    closeBtn.MouseButton1Click:Connect(function()
        main.Visible = false
        STATE.MenuOpen = false
    end)

    bind(UserInputService.InputBegan:Connect(function(input, gpe)
        if gpe then return end
        if input.KeyCode == CFG.UI.ToggleKey then
            STATE.MenuOpen = not STATE.MenuOpen
            main.Visible = STATE.MenuOpen
        end
    end))

    return gui
end

-- ═══════════════════════════════════════════════════════════════════
-- MAIN LOOPS + LIFECYCLE
-- ═══════════════════════════════════════════════════════════════════
local function onCharacter(c)
    task.wait(0.8)
    applyJersey()
    applyStats()
    hookPlayerCard()
    STATE.LastSwing = 0
    STATE.LastBlock = 0
end

local function start()
    makeUI()
    task.spawn(hookPlayerCard)
    task.spawn(scanSpinRemotes)
    notify("CrowVBL Soft v2.1 loaded")

    if lp.Character then
        onCharacter(lp.Character)
    end
    bind(lp.CharacterAdded:Connect(onCharacter))

    -- combat / movement heartbeat
    bind(RunService.Heartbeat:Connect(function()
        if not STATE.Running then return end
        tryAutoHit()
        tryAutoBlock()
        applyMoveInAir()
        applyMidAirRotation()
        applySpeed()
        applyStats()
        applyAnti()
        if CFG.Aim.Directional or CFG.Aim.Silent or CFG.Aim.AutoCorner or CFG.Aim.AutoTilt then
            local ball = nearestBall(CFG.Auto.Range + 8)
            tryTilt(ball)
        end
        if CFG.Auto.MaxCharge or CFG.Auto.MaxServe then
            -- only when near ball and grounded-ish
            local ball, d = nearestBall(10)
            if ball and d < 8 then
                tryMaxCharge()
            end
        end
    end))

    -- render: permanent hitbox + skins + esp
    bind(RunService.RenderStepped:Connect(function()
        if not STATE.Running then return end
        maintainPermanentHitbox()
        sweepBallSkins()
        updateESP()
        updateFOVCircle()
    end))

    -- spin loop (slower)
    bind(RunService.Heartbeat:Connect(function()
        if not STATE.Running then return end
        tryAutoSpin()
    end))

    -- anti afk every ~60s
    task.spawn(function()
        while STATE.Running do
            antiAFK()
            task.wait(55 + math.random() * 20)
        end
    end)

    -- ball leave cleanup
    bind(workspace.DescendantRemoving:Connect(function(child)
        if STATE.OriginalSizes[child] then
            restoreHitbox(child)
        end
        if STATE.ESPCache[child] then
            pcall(function() STATE.ESPCache[child]:Destroy() end)
            STATE.ESPCache[child] = nil
        end
    end))

    -- space for infinite jump soft
    bind(UserInputService.JumpRequest:Connect(function()
        if not CFG.Movement.InfiniteJump then return end
        local humanoid = hum()
        if humanoid then
            pcall(function()
                humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
            end)
        end
    end))
end

getgenv().CrowVBL_Unload = function()
    STATE.Running = false
    for _, c in ipairs(STATE.Connections) do
        pcall(function() c:Disconnect() end)
    end
    STATE.Connections = {}
    for ball in pairs(STATE.OriginalSizes) do
        restoreHitbox(ball)
    end
    clearESP()
    if STATE.FOVPart then
        pcall(function() STATE.FOVPart:Destroy() end)
    end
    for _, g in ipairs(CoreGui:GetChildren()) do
        if g.Name == "CrowVBL" then g:Destroy() end
    end
    for _, g in ipairs(pg:GetChildren()) do
        if g.Name == "CrowVBL" then g:Destroy() end
    end
    getgenv().CrowVBL_Unload = nil
    notify("CrowVBL unloaded")
end

getgenv().CrowVBL_Config = CFG
getgenv().CrowVBL_State  = STATE

start()
print("[CrowVBL] Soft v2.1 · RightShift toggle · getgenv().CrowVBL_Unload()")
