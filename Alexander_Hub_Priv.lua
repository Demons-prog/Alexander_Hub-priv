-- Alexander_Hub-priv.lua
--==================================================
-- HUB PRIV (VERSIÓN CORREGIDA)
-- UI: WindUI | Créditos: Alexander
--==================================================

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local VU = game:GetService("VirtualUser")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local Workspace = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local player = Players.LocalPlayer

-- === WHITELIST ===
local MUSCLE_LEGENDS_PLACE_ID = 3623096087
local Whitelist = { UserIds = { } } -- Agrega aquí los UserIds autorizados, separados por coma

if game.PlaceId ~= MUSCLE_LEGENDS_PLACE_ID then
    return warn("[Hub] Solo funciona en Muscle Legends.")
end

local isWhitelisted = false
for _, id in ipairs(Whitelist.UserIds) do
    if player.UserId == id then
        isWhitelisted = true
        break
    end
end
if not isWhitelisted then
    return warn("[Hub] No autorizado.")
end

-- === ESTADO ===
local State = {
    AutoRepFarm = false, FastRep = false, UltraFastRep = false,
    AutoSell = { Enabled = false, SelectedPets = {}, KeepOnePerType = false },
    AutoEvo = { Enabled = false, SelectedPets = {}, KeepOneBase = false },
    AutoFarmBoss = false,
    BossSelection = { Boss1 = true, Boss2 = true, Boss3 = true, Boss4 = true, Boss5 = true, RainbowBoss = true },
    AutoFarmingNormal = false, AutoFarmingRebirth = false, FastRebirth = false,
    AutoKill = false,
    AutoKillWhitelist = {}, -- por UserId
    KillTarget = nil, KillTargetEnabled = false,
    AutoSpinWheel = false, AntiAFK = false,
    ZeroDegreesPos = nil, Noclip = false, InfJump = false,
    AutoEquipWeight = false, ReequipWeightAfterRebirth = true,
    ChaosHealth = false, ChaosDamage = false,
}

-- === CARGAR WINDUI ===
local okUI, WindUI = pcall(function()
    return loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
end)
if not okUI or not WindUI then
    return warn("[Hub] No se pudo cargar WindUI.")
end
WindUI.TransparencyValue = 0.45

local function tema(nombre, acento, fondo, texto)
    WindUI:AddTheme({
        Name = nombre, Accent = Color3.fromHex(acento), Dialog = Color3.fromHex(fondo),
        Outline = Color3.fromHex(acento), Text = Color3.fromHex(texto),
        Placeholder = Color3.fromHex("#9aa0a6"), Background = Color3.fromHex(fondo),
        Button = Color3.fromHex(acento), Icon = Color3.fromHex(texto),
    })
end
tema("Demon", "#e02424", "#0a0505", "#ffffff")
tema("Azul", "#1e6bff", "#0a1a3a", "#ffffff")
tema("Verde", "#22c55e", "#0a2a14", "#ffffff")
tema("Blanco", "#e8e8e8", "#f4f4f4", "#111111")
WindUI:SetTheme("Demon")

local Window = WindUI:CreateWindow({
    Title = "💀 Hub Priv",
    Author = "Créditos: Alexander",
    Folder = "HubPriv",
    Transparent = true,
    Theme = "Demon",
})

-- === UTILIDADES ===
local function GetCharacter() return player.Character end
local function GetHRP() local c = GetCharacter(); return c and c:FindFirstChild("HumanoidRootPart") end
local function GetHum() local c = GetCharacter(); return c and c:FindFirstChildOfClass("Humanoid") end

local function GetStats()
    local ls = player:FindFirstChild("leaderstats")
    local s = ls and ls:FindFirstChild("Strength")
    local r = ls and ls:FindFirstChild("Rebirths")
    return { Str = s and tonumber(s.Value) or 0, Reb = r and tonumber(r.Value) or 0 }
end
local function GetRequiredStrength() return math.floor(5000 + 2500 * GetStats().Reb) end

local function FirePunch()
    local ev = player:FindFirstChild("muscleEvent")
    if ev then pcall(function() ev:FireServer("punch", "leftHand"); ev:FireServer("punch", "rightHand") end) end
end
local function FireRep(n)
    local ev = player:FindFirstChild("muscleEvent")
    if ev then for _ = 1, n or 1 do pcall(function() ev:FireServer("rep") end) end end
end

local function EquipWeightOnce()
    local bp = player:FindFirstChild("Backpack")
    local char = GetCharacter()
    if not bp or not char then return end
    for _, t in ipairs(bp:GetChildren()) do
        if t:IsA("Tool") and string.find(string.lower(t.Name), "weight") then
            t.Parent = char
        end
    end
end

-- Convierte la selección de un dropdown multi en un set { [nombre] = true }
local function ToSet(sel)
    local set = {}
    if type(sel) == "table" then
        for k, v in pairs(sel) do
            if type(k) == "number" then set[tostring(v)] = true
            elseif v then set[tostring(k)] = true end
        end
    elseif type(sel) == "string" then
        set[sel] = true
    end
    return set
end

-- === AUTO REP ===
local repThread = nil
local function StopAutoRep()
    State.AutoRepFarm = false
    if repThread then
        pcall(task.cancel, repThread)
        repThread = nil
    end
end

local function StartAutoRep()
    if repThread then pcall(task.cancel, repThread); repThread = nil end
    State.AutoRepFarm = true
    repThread = task.spawn(function()
        local lag = false
        while State.AutoRepFarm do
            local ok, ping = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
            ping = (ok and ping) or 999
            if ping > 500 then lag = true elseif ping <= 250 then lag = false end
            if not lag then
                if State.UltraFastRep then FireRep(100); task.wait(0.01)
                elseif State.FastRep then FireRep(100); task.wait(0.05)
                else FireRep(55); task.wait(0.05) end
            else
                task.wait(0.1)
            end
        end
        repThread = nil
    end)
end

-- === PETS ===
local function GetAllPets()
    local out = {}
    local f = player:FindFirstChild("petsFolder")
    if not f then return out end
    for _, s in ipairs(f:GetChildren()) do
        if not string.find(string.lower(s.Name), "aura") then
            if s:IsA("Folder") then
                for _, p in ipairs(s:GetChildren()) do table.insert(out, p) end
            else
                table.insert(out, s)
            end
        end
    end
    return out
end

local function IsPetEquipped(pet)
    local eq = player:FindFirstChild("equippedPets")
    if not eq then return false end
    for _, h in ipairs(eq:GetChildren()) do
        if h == pet then return true end
        for _, d in ipairs(h:GetDescendants()) do
            if d:IsA("ObjectValue") and d.Value == pet then return true end
        end
    end
    return false
end

local function FindRemoteIn(folder, names)
    if not folder then return nil end
    for _, n in ipairs(names) do
        local o = folder:FindFirstChild(n)
        if o and (o:IsA("RemoteEvent") or o:IsA("RemoteFunction")) then return o end
    end
end

local function CallRemote(remote, action, arg)
    return pcall(function()
        if remote:IsA("RemoteFunction") then remote:InvokeServer(action, arg)
        else remote:FireServer(action, arg) end
    end)
end

local function FindSellRemote()
    return FindRemoteIn(RS:FindFirstChild("rEvents"), {"sellPetEvent","sellPetRemote","sellPet","sellPetsEvent","sellPetFunction"})
end
local function FindEvoRemote()
    return FindRemoteIn(RS:FindFirstChild("rEvents"), {"evolvePetEvent","evolvePetRemote","evoPetEvent","evoPetRemote","petEvolutionEvent"})
end
local function FindEquipRemote()
    return FindRemoteIn(RS:FindFirstChild("rEvents"), {"equipPetEvent","equipPetRemote","equipPet","EquipPet","equipPetsEvent"})
        or FindRemoteIn(RS:FindFirstChild("Remotes"), {"EquipPet","equipPet","EquipPetEvent"})
end

local function StartAutoSell()
    if State.AutoSell.Enabled then return end
    State.AutoSell.Enabled = true
    task.spawn(function()
        local remote = FindSellRemote()
        if not remote then State.AutoSell.Enabled = false; return warn("[Hub] Remote de venta no encontrado.") end
        while State.AutoSell.Enabled do
            local groups = {}
            for _, p in ipairs(GetAllPets()) do
                if State.AutoSell.SelectedPets[p.Name] and not IsPetEquipped(p) then
                    groups[p.Name] = groups[p.Name] or {}
                    table.insert(groups[p.Name], p)
                end
            end
            for _, list in pairs(groups) do
                local limit = State.AutoSell.KeepOnePerType and (#list - 1) or #list
                for i = 1, math.max(0, limit) do
                    if not State.AutoSell.Enabled then break end
                    if list[i] and list[i].Parent then CallRemote(remote, "sellPet", list[i]) end
                    task.wait(0.03)
                end
            end
            task.wait(0.3)
        end
    end)
end

local function StartAutoEvo()
    if State.AutoEvo.Enabled then return end
    State.AutoEvo.Enabled = true
    task.spawn(function()
        local remote = FindEvoRemote()
        if not remote then State.AutoEvo.Enabled = false; return warn("[Hub] Remote de evolución no encontrado.") end
        while State.AutoEvo.Enabled do
            local groups = {}
            for _, p in ipairs(GetAllPets()) do
                if State.AutoEvo.SelectedPets[p.Name] then
                    groups[p.Name] = groups[p.Name] or {}
                    table.insert(groups[p.Name], p)
                end
            end
            for _, list in pairs(groups) do
                local keep = State.AutoEvo.KeepOneBase and 1 or 0
                for i = 1, #list - keep do
                    if not State.AutoEvo.Enabled then break end
                    if list[i] and list[i].Parent then CallRemote(remote, "evolvePet", list[i]) end
                    task.wait(0.08)
                end
            end
            task.wait(0.5)
        end
    end)
end

local function EquipPetsByName(names, count)
    local folder = player:FindFirstChild("petsFolder")
    local eq = FindEquipRemote()
    if not folder or not eq then return end
    local n = 0
    for _, want in ipairs(names) do
        for _, sub in ipairs(folder:GetChildren()) do
            if sub:IsA("Folder") then
                for _, pet in ipairs(sub:GetChildren()) do
                    if pet.Name == want then
                        CallRemote(eq, "equipPet", pet)
                        n = n + 1
                        if n >= count then return end
                    end
                end
            elseif sub.Name == want then
                CallRemote(eq, "equipPet", sub)
                n = n + 1
                if n >= count then return end
            end
        end
    end
end

-- === CHAOS PACK ===
local CHAOS_HEALTH = { "Mighty Monster" }
local CHAOS_DAMAGE = { "Wild Wizard" }

local function EquipChaosPack(tipo)
    if tipo == "vida" then EquipPetsByName(CHAOS_HEALTH, 12)
    elseif tipo == "dano" then EquipPetsByName(CHAOS_DAMAGE, 12) end
end

-- === BOSSES ===
local BOSS_DISPLAY = { Boss1 = "Common", Boss2 = "Rare", Boss3 = "Epic", Boss4 = "Legendary", Boss5 = "Mythical", RainbowBoss = "Rainbow" }
local ChestSeen = setmetatable({}, { __mode = "k" })

local function MakeHitbox(boss)
    if not boss then return nil end
    local e = boss:FindFirstChild("Hitbox")
    if e and e:IsA("BasePart") then return e end
    local base = boss:FindFirstChild("BossDamageHitbox", true) or boss:FindFirstChild("HumanoidRootPart", true) or boss.PrimaryPart or boss:FindFirstChildWhichIsA("BasePart")
    if not base then return nil end
    local hb = Instance.new("Part")
    hb.Name = "Hitbox"; hb.Size = Vector3.new(12, 12, 12); hb.Transparency = 1
    hb.CanCollide = false; hb.CanTouch = true; hb.Massless = true; hb.Anchored = false
    hb.CFrame = base.CFrame
    local w = Instance.new("WeldConstraint"); w.Part0 = base; w.Part1 = hb; w.Parent = hb
    hb.Parent = boss
    return hb
end

local function GetBossList()
    local list = {}
    local ev = Workspace:FindFirstChild("Events")
    local arena = ev and ev:FindFirstChild("BossArena")
    if arena then
        for _, c in ipairs(arena:GetChildren()) do
            if c:IsA("Model") and State.BossSelection[c.Name] then table.insert(list, c) end
        end
    end
    for _, c in ipairs(CollectionService:GetTagged("BossEventBoss")) do
        if State.BossSelection[c.Name] then table.insert(list, c) end
    end
    return list
end

local function GetBossHealth(boss)
    local s = boss:FindFirstChild("stats")
    local hp = s and s:FindFirstChild("Health")
    if hp and hp:IsA("ValueBase") and type(hp.Value) == "number" then return hp.Value end
    local hum = boss:FindFirstChildOfClass("Humanoid")
    if hum then return hum.Health end
end

local function AttackTarget(target, hitbox)
    local char = GetCharacter()
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum or hum.Health <= 0 then return end
    local bp = player:FindFirstChild("Backpack")
    local punch = char:FindFirstChild("Punch") or (bp and bp:FindFirstChild("Punch"))
    if punch and punch.Parent == bp then hum:EquipTool(punch) end
    local head = target:FindFirstChild("Head", true)
    local pos = head and head.Position or (hitbox.Position + Vector3.new(0, hitbox.Size.Y * 0.35, 0))
    hrp.CFrame = CFrame.lookAt(pos + Vector3.new(0, 8, 0), pos)
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
    local lh, rh = char:FindFirstChild("LeftHand"), char:FindFirstChild("RightHand")
    if lh and rh and type(firetouchinterest) == "function" then
        pcall(function()
            firetouchinterest(hitbox, rh, 0); firetouchinterest(hitbox, rh, 1)
            firetouchinterest(hitbox, lh, 0); firetouchinterest(hitbox, lh, 1)
        end)
    end
    FirePunch()
    if punch and punch.Parent == char then pcall(function() punch:Activate() end) end
end

local function ClaimChest(boss, prompt, part)
    ChestSeen[boss] = true
    task.wait(0.3)
    local hrp = GetHRP()
    if hrp and part.Parent then
        pcall(function()
            hrp.CFrame = CFrame.lookAt(part.Position + Vector3.new(0, 3, 4), part.Position)
            hrp.AssemblyLinearVelocity = Vector3.zero
        end)
    end
    task.wait(0.2)
    for _ = 1, 6 do
        if not State.AutoFarmBoss or not boss.Parent then break end
        local ok = false
        if prompt and prompt.Parent and type(fireproximityprompt) == "function" then
            ok = pcall(fireproximityprompt, prompt)
        end
        if not ok then
            pcall(function()
                VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
                task.wait(0.1)
                VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
            end)
        end
        task.wait(0.5)
    end
end

local function FindChest()
    for _, c in ipairs(CollectionService:GetTagged("BossEventChest")) do
        if c:IsDescendantOf(Workspace) and not ChestSeen[c] then
            local p = c:FindFirstChild("bossChestPrompt", true)
            local part = p and p.Parent or c:FindFirstChildWhichIsA("BasePart", true)
            if part and part:IsA("BasePart") then return c, p, part end
        end
    end
end

local function StartBossFarm()
    task.spawn(function()
        while State.AutoFarmBoss do
            pcall(function()
                local chest, prompt, part = FindChest()
                if chest and part then ClaimChest(chest, prompt, part); return end
                local hrp = GetHRP()
                local best, bestD = nil, math.huge
                for _, b in ipairs(GetBossList()) do
                    local hp = GetBossHealth(b)
                    if hp == nil or hp > 0 then
                        local base = b:FindFirstChild("BossDamageHitbox", true) or b.PrimaryPart or b:FindFirstChildWhichIsA("BasePart", true)
                        local d = (hrp and base) and (hrp.Position - base.Position).Magnitude or 0
                        if d < bestD then best = b; bestD = d end
                    end
                end
                if not best then return end
                local hb = best:FindFirstChild("BossDamageHitbox", true)
                if not (hb and hb:IsA("BasePart")) then hb = MakeHitbox(best) end
                if hb then AttackTarget(best, hb) end
            end)
            task.wait(0.02)
        end
    end)
end

-- === REBIRTH ===
local REBIRTH_PACK_PETS = {"Swift Samurai","Omega Overlord","Mythic Boss Pet","Legendary Boss Pet","Rainbow Boss Pet","Zeus Spark","Epic Boss Pet"}
local rebirthRunning = {}

local function DoRebirthLoop(flagKey, usePacks, fast)
    if rebirthRunning[flagKey] then return end
    rebirthRunning[flagKey] = true
    task.spawn(function()
        while State[flagKey] do
            if usePacks then pcall(EquipPetsByName, REBIRTH_PACK_PETS, 12) end
            task.wait(fast and 0.1 or 0.5)
            local need = GetRequiredStrength()
            while GetStats().Str < need and State[flagKey] do
                FireRep(fast and 100 or 31)
                task.wait(fast and 0.01 or 0.05)
            end
            if not State[flagKey] then break end

            local before = GetStats().Reb
            local rEvents = RS:FindFirstChild("rEvents")
            local rr = rEvents and rEvents:FindFirstChild("rebirthRemote")
            if not rr then warn("[Hub] rebirthRemote no encontrado."); break end

            local attempts = 0
            repeat
                pcall(function()
                    if rr:IsA("RemoteFunction") then rr:InvokeServer("rebirthRequest")
                    else rr:FireServer("rebirthRequest") end
                end)
                task.wait(fast and 0.1 or 0.3)
                attempts = attempts + 1
            until GetStats().Reb > before or not State[flagKey] or attempts > 20

            if State.ReequipWeightAfterRebirth then
                task.wait(0.5)
                pcall(EquipWeightOnce)
            end
            task.wait(fast and 0.3 or 1)
        end
        rebirthRunning[flagKey] = nil
    end)
end

-- === UI ===

-- 1. FARM & REPS
local TabFarm = Window:Tab({ Title = "Farm & Reps", Icon = "dumbbell" })
TabFarm:Dropdown({
    Title = "Velocidad de Reps",
    Values = { "Normal (55 r/s)", "Fast Rep (100 r/s)", "Ultra Fast (1000 r/s)" },
    Value = "Normal (55 r/s)",
    Callback = function(o)
        State.FastRep = (o == "Fast Rep (100 r/s)")
        State.UltraFastRep = (o == "Ultra Fast (1000 r/s)")
    end,
})
TabFarm:Toggle({ Title = "Auto Rep Farm", Value = false, Callback = function(e)
    if e then StartAutoRep() else StopAutoRep() end
end })
TabFarm:Toggle({ Title = "Auto Equipar Pesa", Value = false, Callback = function(e)
    State.AutoEquipWeight = e
    if e then
        task.spawn(function()
            while State.AutoEquipWeight do
                pcall(EquipWeightOnce)
                task.wait(1)
            end
        end)
    end
end })
TabFarm:Toggle({ Title = "Reequipar pesa al renacer", Value = true, Callback = function(e) State.ReequipWeightAfterRebirth = e end })

-- 2. REBIRTHS
local TabReb = Window:Tab({ Title = "Rebirths", Icon = "refresh-cw" })
TabReb:Toggle({ Title = "Auto Rebirth Normal (Farm + Renace)", Value = false, Callback = function(e)
    State.AutoFarmingNormal = e
    if e then DoRebirthLoop("AutoFarmingNormal", false, false) end
end })
TabReb:Toggle({ Title = "Auto Rebirth Packs (Equipa mascotas + Renace)", Value = false, Callback = function(e)
    State.AutoFarmingRebirth = e
    if e then DoRebirthLoop("AutoFarmingRebirth", true, false) end
end })
TabReb:Toggle({ Title = "⚡ Fast Rebirth (rápido)", Value = false, Callback = function(e)
    State.FastRebirth = e
    if e then DoRebirthLoop("FastRebirth", true, true) end
end })

-- 3. BOSSES
local TabBoss = Window:Tab({ Title = "Bosses", Icon = "swords" })
TabBoss:Toggle({ Title = "Auto Farm Boss Arena", Value = false, Callback = function(e)
    local wasOn = State.AutoFarmBoss
    State.AutoFarmBoss = e
    if e and not wasOn then StartBossFarm() end
end })
for _, boss in ipairs({"Boss1", "Boss2", "Boss3", "Boss4", "Boss5", "RainbowBoss"}) do
    TabBoss:Toggle({ Title = "Farmear " .. (BOSS_DISPLAY[boss] or boss), Value = true, Callback = function(e) State.BossSelection[boss] = e end })
end

-- 4. PETS
local TabPets = Window:Tab({ Title = "Pets (Vender/Evo)", Icon = "paw-print" })
TabPets:Dropdown({
    Title = "Mascotas a Vender",
    Values = {"Spore Beast","Rift Hydra","Phase Mantis","Nebula Moth","Lunar Slug","UFO Axolotl"},
    Multi = true, AllowNone = true, Value = {},
    Callback = function(sel) State.AutoSell.SelectedPets = ToSet(sel) end,
})
TabPets:Toggle({ Title = "Mantener 1 por tipo (Vender)", Value = false, Callback = function(e) State.AutoSell.KeepOnePerType = e end })
TabPets:Toggle({ Title = "AUTO SELL", Value = false, Callback = function(e)
    if e then StartAutoSell() else State.AutoSell.Enabled = false end
end })
TabPets:Button({ Title = "Limpiar selección de venta", Callback = function() State.AutoSell.SelectedPets = {} end })

TabPets:Dropdown({
    Title = "Mascotas a Evolucionar",
    Values = {"Spore Beast","Rift Hydra","Phase Mantis","Nebula Moth"},
    Multi = true, AllowNone = true, Value = {},
    Callback = function(sel) State.AutoEvo.SelectedPets = ToSet(sel) end,
})
TabPets:Toggle({ Title = "Mantener 1 base (Evo)", Value = false, Callback = function(e) State.AutoEvo.KeepOneBase = e end })
TabPets:Toggle({ Title = "AUTO EVO", Value = false, Callback = function(e)
    if e then StartAutoEvo() else State.AutoEvo.Enabled = false end
end })
TabPets:Button({ Title = "Limpiar selección de evo", Callback = function() State.AutoEvo.SelectedPets = {} end })

-- 5. CHAOS PACK
local TabChaos = Window:Tab({ Title = "Pack del Caos", Icon = "flame" })
TabChaos:Toggle({ Title = "Equipar Pack Vida (Mighty Monster)", Value = false, Callback = function(e)
    local wasOn = State.ChaosHealth
    State.ChaosHealth = e
    if e and not wasOn then
        task.spawn(function()
            while State.ChaosHealth do
                pcall(EquipChaosPack, "vida")
                task.wait(1.5)
            end
        end)
    end
end })
TabChaos:Toggle({ Title = "Equipar Pack Daño (Wild Wizard)", Value = false, Callback = function(e)
    local wasOn = State.ChaosDamage
    State.ChaosDamage = e
    if e and not wasOn then
        task.spawn(function()
            while State.ChaosDamage do
                pcall(EquipChaosPack, "dano")
                task.wait(1.5)
            end
        end)
    end
end })
TabChaos:Button({ Title = "Equipar Pack Vida una vez", Callback = function() pcall(EquipChaosPack, "vida") end })
TabChaos:Button({ Title = "Equipar Pack Daño una vez", Callback = function() pcall(EquipChaosPack, "dano") end })
-- 6. KILLS
local function FindPlayerByName(txt)
    if not txt or txt == "" then return nil end
    local exact = Players:FindFirstChild(txt)
    if exact then return exact end
    local low = string.lower(txt)
    for _, p in ipairs(Players:GetPlayers()) do
        if string.sub(string.lower(p.Name), 1, #low) == low or string.sub(string.lower(p.DisplayName), 1, #low) == low then
            return p
        end
    end
end

local function HitPlayer(plr)
    local char = GetCharacter()
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp or not plr or not plr.Character then return false end
    local thrp = plr.Character:FindFirstChild("HumanoidRootPart")
    local hum = plr.Character:FindFirstChildOfClass("Humanoid")
    if not (thrp and hum and hum.Health > 0) then return false end
    hrp.CFrame = thrp.CFrame * CFrame.new(0, 0, 2)
    task.wait(0.05)
    if hum.Health > 0 then
        FirePunch()
        local bp = player:FindFirstChild("Backpack")
        local punch = char:FindFirstChild("Punch") or (bp and bp:FindFirstChild("Punch"))
        if punch and punch.Parent == char then pcall(function() punch:Activate() end) end
    end
    return true
end

local TabKills = Window:Tab({ Title = "Kills & Brawl", Icon = "skull" })
TabKills:Toggle({ Title = "Auto Kill Jugadores", Value = false, Callback = function(e) State.AutoKill = e end })
TabKills:Button({ Title = "Whitelist: Agregar TODOS mis amigos", Callback = function()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= player then
            local ok, isFriend = pcall(function() return player:IsFriendsWith(plr.UserId) end)
            if ok and isFriend then State.AutoKillWhitelist[plr.UserId] = true end
        end
    end
end })
TabKills:Button({ Title = "Whitelist: Limpiar Lista", Callback = function() State.AutoKillWhitelist = {} end })

TabKills:Input({ Title = "Nombre del objetivo (Target Kill)", Value = "", Callback = function(txt)
    State.KillTarget = (txt ~= "" and txt) or nil
end })
TabKills:Toggle({ Title = "🎯 Target Kill (solo al objetivo)", Value = false, Callback = function(e) State.KillTargetEnabled = e end })
TabKills:Button({ Title = "🎯 Matar objetivo AHORA (una vez)", Callback = function()
    local plr = FindPlayerByName(State.KillTarget)
    if not plr or plr == player then return end
    task.spawn(function() HitPlayer(plr) end)
end })

-- 7. JUGADOR / MISC
local TabMisc = Window:Tab({ Title = "Jugador & Extras", Icon = "user" })
TabMisc:Slider({ Title = "Velocidad", Step = 1, Value = { Min = 16, Max = 250, Default = 16 }, Callback = function(v)
    local h = GetHum(); if h then h.WalkSpeed = v end
end })
TabMisc:Slider({ Title = "Salto", Step = 1, Value = { Min = 50, Max = 300, Default = 50 }, Callback = function(v)
    local h = GetHum(); if h then h.UseJumpPower = true; h.JumpPower = v end
end })
TabMisc:Toggle({ Title = "Noclip", Value = false, Callback = function(e) State.Noclip = e end })
TabMisc:Toggle({ Title = "Salto Infinito", Value = false, Callback = function(e) State.InfJump = e end })
TabMisc:Toggle({ Title = "Anti-AFK", Value = false, Callback = function(e) State.AntiAFK = e end })
TabMisc:Toggle({ Title = "Auto Girar Ruleta (Fortune Wheel)", Value = false, Callback = function(e) State.AutoSpinWheel = e end })

local StatLabel = TabMisc:Paragraph({ Title = "Rendimiento de Fuerza", Desc = "Calculando..." })
local function fmt(n)
    if n >= 1e12 then return string.format("%.2fT", n / 1e12)
    elseif n >= 1e9 then return string.format("%.2fB", n / 1e9)
    elseif n >= 1e6 then return string.format("%.2fM", n / 1e6)
    elseif n >= 1e3 then return string.format("%.2fK", n / 1e3)
    else return string.format("%.0f", n) end
end
task.spawn(function()
    local lastStr, lastTime = GetStats().Str, tick()
    while true do
        task.wait(5)
        local cur, now = GetStats().Str, tick()
        local dt = now - lastTime
        if dt > 0 then
            local rate = (cur - lastStr) / dt
            local txt = string.format("Hora: %s\nDía: %s\nSemana: %s\nMes: %s",
                fmt(rate * 3600), fmt(rate * 86400), fmt(rate * 604800), fmt(rate * 2592000))
            pcall(function() StatLabel:SetDesc(txt) end)
            lastStr, lastTime = cur, now
        end
    end
end)

TabMisc:Button({ Title = "1. Guardar Ubicación (Portal Cero Grados)", Callback = function()
    local hrp = GetHRP(); if hrp then State.ZeroDegreesPos = hrp.CFrame end
end })
TabMisc:Button({ Title = "2. Teletransportarse al Portal", Callback = function()
    local hrp = GetHRP()
    if hrp and State.ZeroDegreesPos then
        hrp.CFrame = State.ZeroDegreesPos
        hrp.AssemblyLinearVelocity = Vector3.zero
    end
end })

-- 8. AJUSTES
local TabSet = Window:Tab({ Title = "Ajustes", Icon = "settings" })
TabSet:Dropdown({ Title = "Color del Menú", Values = { "Demon (Rojo)", "Azul", "Verde", "Blanco" }, Value = "Demon (Rojo)", Callback = function(c)
    if c == "Azul" then WindUI:SetTheme("Azul")
    elseif c == "Verde" then WindUI:SetTheme("Verde")
    elseif c == "Blanco" then WindUI:SetTheme("Blanco")
    else WindUI:SetTheme("Demon") end
end })

-- === NOCLIP / INFJUMP / ANTI-AFK ===
RunService.Stepped:Connect(function()
    if State.Noclip and GetCharacter() then
        for _, p in ipairs(GetCharacter():GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end
end)
UIS.JumpRequest:Connect(function()
    local h = GetHum()
    if State.InfJump and h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
end)
player.Idled:Connect(function()
    if State.AntiAFK then VU:CaptureController(); VU:ClickButton2(Vector2.new()) end
end)

-- === AUTO KILL + TARGET KILL ===
task.spawn(function()
    while true do
        if State.AutoKill or State.KillTargetEnabled then
            pcall(function()
                if not GetHRP() then return end
                if State.KillTargetEnabled and State.KillTarget then
                    local tp = FindPlayerByName(State.KillTarget)
                    if tp and tp ~= player and HitPlayer(tp) then return end
                end
                if State.AutoKill then
                    for _, plr in ipairs(Players:GetPlayers()) do
                        if plr ~= player and not State.AutoKillWhitelist[plr.UserId] then
                            if HitPlayer(plr) then break end
                        end
                    end
                end
            end)
        end
        task.wait(0.1)
    end
end)

-- === AUTO SPIN WHEEL ===
task.spawn(function()
    while true do
        if State.AutoSpinWheel then
            pcall(function()
                local r = RS:FindFirstChild("rEvents")
                local rf = r and r:FindFirstChild("openFortuneWheelRemote")
                if rf then rf:InvokeServer("openFortuneWheel") end
            end)
        end
        task.wait(0.5)
    end
end)

print("[Hub Priv] Cargado correctamente. Créditos: Alexander.")
