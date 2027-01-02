local AURA_VERSION = "19"
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer
local RENDER_STEP_NAME = "RelayNaturalAuraStep"
local GLOBAL_KEY = "__RelayNaturalKillAura"
local SCAFFOLD_KEY = "__BedwarsScaffold"

local Config = {
  acquireFov = 180,
  keepFov = 180,
  aimResponse = 46,
  yawSpeed = 2400,
  pitchSpeed = 1700,
  aimJitter = 0.5,
  rangeMargin = 0.15,
  scanInterval = 0.02,
  cameraGuardWindow = 0.045,
  cameraGuardScale = 0.7,
  predictionLead = 0.03,
  predictionMax = 1.2,
  retryDelay = 0.02,
}

local okUi, UI = pcall(function()
	return loadstring(game:HttpGet("https://raw.githubusercontent.com/eaf112/Script/refs/heads/main/ui-lib"))()
end)
if not okUi then
	warn("UI 라이브러리 로드 오류 " .. tostring(UI))
	return
end

local env = getgenv()
local previous = env[GLOBAL_KEY]
local previousStates = {}
local previousConfigs = {}
if type(previous) == "table" and type(previous.destroy) == "function" then
  for name, feature in pairs({aura = previous, scaffold = previous.scaffold, nameTags = previous.nameTags, bedPlates = previous.bedPlates, autoKit = previous.autoKit, nuker = previous.nuker, projectileAimbot = previous.projectileAimbot}) do
    if type(feature) == "table" then
      if type(feature.getConfig) == "function" then
        local ok, values = pcall(feature.getConfig)
        if ok and type(values) == "table" then previousConfigs[name] = values end
      elseif type(feature.config) == "table" then
        previousConfigs[name] = feature.config
      end
    end
    if type(feature) == "table" and type(feature.isEnabled) == "function" then
      local ok, value = pcall(feature.isEnabled)
      if ok then previousStates[name] = value == true end
    end
  end
  pcall(previous.destroy)
end
local previousScaffold = env[SCAFFOLD_KEY]
if type(previousScaffold) == "table" and type(previousScaffold.destroy) == "function" then
  pcall(previousScaffold.destroy)
end

local function waitChild(parent, name, timeout)
  if not parent then
    return nil
  end
  local found = parent:FindFirstChild(name)
  if found then
    return found
  end
  local deadline = os.clock() + (timeout or 10)
  while os.clock() < deadline do
    found = parent:FindFirstChild(name)
    if found then
      return found
    end
    task.wait(0.05)
  end
  return nil
end

local function waitPath(root, path, timeout)
  local node = root
  local deadline = os.clock() + (timeout or 10)
  for _, name in ipairs(path) do
    local remaining = deadline - os.clock()
    if remaining <= 0 then
      return nil
    end
    local child = waitChild(node, name, remaining)
    if not child then
      return nil
    end
    node = child
  end
  return node
end

local playerScripts = LocalPlayer:WaitForChild("PlayerScripts")
local swordModule = waitPath(playerScripts, {"TS", "controllers", "global", "combat", "sword", "sword-controller"}, 20)
local entityUtilModule = waitPath(ReplicatedStorage, {"TS", "entity", "entity-util"}, 20)
local itemMetaModule = waitPath(ReplicatedStorage, {"TS", "item", "item-meta"}, 20)
if not swordModule or not entityUtilModule or not itemMetaModule then
  warn("[Aura] required game modules were not found")
  return
end

local okSword, swordRequired = pcall(require, swordModule)
local SwordController = okSword and type(swordRequired) == "table" and swordRequired.SwordController or nil
local okEntity, entityRequired = pcall(require, entityUtilModule)
local EntityUtil = okEntity and type(entityRequired) == "table" and entityRequired.EntityUtil or nil
local okItem, ItemMeta = pcall(require, itemMetaModule)
if not SwordController or not EntityUtil or not okItem or type(ItemMeta) ~= "table" or type(ItemMeta.getItemMeta) ~= "function" then
  warn("[Aura] required game controllers were not found")
  return
end

local defaultRange = 14.4
do
  local module = waitPath(ReplicatedStorage, {"TS", "combat", "combat-constant"}, 5)
  if module then
    local ok, result = pcall(require, module)
    if ok and type(result) == "table" and type(result.CombatConstant) == "table" then
      local value = result.CombatConstant.RAYCAST_SWORD_CHARACTER_DISTANCE
      if type(value) == "number" and value == value and value > 0 then
        defaultRange = value
      end
    end
  end
end

local Knit = nil
do
  local module = waitPath(ReplicatedStorage, {"rbxts_include", "node_modules", "@easy-games", "knit", "src"}, 10)
  if module then
    local ok, result = pcall(require, module)
    if ok and type(result) == "table" and type(result.KnitClient) == "table" then
      Knit = result.KnitClient
    end
  end
end

local RUNNING_STATE = 1
do
  local module = waitPath(ReplicatedStorage, {"TS", "match", "match-state"}, 5)
  if module then
    local ok, result = pcall(require, module)
    if ok and type(result) == "table" then
      if type(result.MatchState) == "table" and type(result.MatchState.RUNNING) == "number" then
        RUNNING_STATE = result.MatchState.RUNNING
      elseif type(result.RUNNING) == "number" then
        RUNNING_STATE = result.RUNNING
      end
    end
  end
end

local rng = Random.new(math.floor((os.clock() * 1000000) % 2147483647) + 12345)
local enabled = false
local destroyed = false
local targetModel = nil
local targetEntity = nil
local aimPart = nil
local aimOffsetY = 0
local selfEntity = nil
local selfRoot = nil
local itemType = nil
local attackSpeed = 0.3
local range = defaultRange
local nextScanAt = 0
local nextSwingAt = 0
local aimSeed = rng:NextNumber(0, 100)
local speedFactor = 1
local entityCache = setmetatable({}, {__mode = "k"})
local losParams = RaycastParams.new()
losParams.FilterType = Enum.RaycastFilterType.Exclude
local losFilter = {nil, nil}

local cameraHooks = {}
local activeCameraInput = nil
local lastUserRotationAt = -10
local pendingOffset = Vector2.zero
local playerModuleCache = nil
local uiConnections = {}
local toggleGui = nil
local toggleButton = nil
local toggleStroke = nil
local scaffoldApi = nil
local nameTagsApi = nil
local bedPlatesApi = nil
local autoKitApi = nil
local nukerApi = nil
local projectileAimbotApi = nil
local controlPanelApi = nil

local featureBadges = {}
local function createFeatureBadge(id, guiName, title, y, width)
	local gui = Instance.new("ScreenGui")
	gui.Name = guiName
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 10000
	gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
	local button = Instance.new("TextButton")
	button.Name = "Toggle"
	button.Size = UDim2.fromOffset(width, 34)
	button.Position = UDim2.fromOffset(16, y)
	button.BackgroundColor3 = Color3.fromRGB(22, 24, 30)
	button.BackgroundTransparency = 0.08
	button.BorderSizePixel = 0
	button.Text = title
	button.TextColor3 = Color3.fromRGB(178, 184, 196)
	button.Font = Enum.Font.GothamBold
	button.TextSize = 13
	button.AutoButtonColor = true
	button.Active = true
	button.Visible = false
	button.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 17)
	corner.Parent = button
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1
	stroke.Transparency = 0.45
	stroke.Color = Color3.fromRGB(128, 134, 148)
	stroke.Parent = button
	featureBadges[id] = {gui = gui, button = button, stroke = stroke}
	return gui, button, stroke
end


local function clearTarget()
  targetModel = nil
  targetEntity = nil
  aimPart = nil
  aimOffsetY = 0
  pendingOffset = Vector2.zero
end

local function resolveEntity(model)
  local cached = entityCache[model]
  if cached then
    local ok, inst = pcall(cached.getInstance, cached)
    if ok and inst == model then
      return cached
    end
  end
  local ent = EntityUtil:getEntity(model)
  if ent then
    entityCache[model] = ent
  end
  return ent
end

local function findCameraInput()
  if not playerModuleCache then
    local module = playerScripts:FindFirstChild("PlayerModule")
    if not module then
      return nil
    end
    local ok, result = pcall(require, module)
    if not ok or type(result) ~= "table" then
      return nil
    end
    playerModuleCache = result
  end
  local cameras = playerModuleCache.cameras
  local controller = cameras and cameras.activeCameraController
  if type(controller) ~= "table" then
    return nil
  end
  local update = controller.Update
  if type(update) ~= "function" then
    return nil
  end
  local ok, upvalues = pcall(debug.getupvalues, update)
  if not ok or type(upvalues) ~= "table" then
    return nil
  end
  for _, value in ipairs(upvalues) do
    if type(value) == "table" and type(value.getRotation) == "function" then
      return value
    end
  end
  return nil
end

local function restoreCameraInput(input)
  local data = cameraHooks[input]
  if not data then
    return
  end
  if input.getRotation == data.hook then
    input.getRotation = data.orig
  end
  cameraHooks[input] = nil
end

local function removeAllCameraHooks()
  for input in pairs(cameraHooks) do
    restoreCameraInput(input)
  end
  activeCameraInput = nil
end

local function ensureCameraHook()
  local input = findCameraInput()
  if not input then
    return false
  end
  if activeCameraInput and activeCameraInput ~= input then
    restoreCameraInput(activeCameraInput)
  end
  activeCameraInput = input
  local data = cameraHooks[input]
  if not data then
    local original = input.getRotation
    local hook = function(...)
      local value = original(...)
      if typeof(value) == "Vector2" and value.Magnitude > 0.004 then
        lastUserRotationAt = os.clock()
      end
      local add = pendingOffset
      pendingOffset = Vector2.zero
      if typeof(value) == "Vector2" then
        return value + add
      end
      return value
    end
    cameraHooks[input] = {orig = original, hook = hook}
    input.getRotation = hook
  elseif input.getRotation ~= data.hook then
    input.getRotation = data.hook
  end
  return true
end

local function wrapAngle(angle)
  return (angle + math.pi) % (math.pi * 2) - math.pi
end

local function isMatchRunning()
  if not Knit or type(Knit.Controllers) ~= "table" then
    return false
  end
  local controller = Knit.Controllers.MatchController
  if not controller then
    return false
  end
  local ok, state = pcall(controller.getMatchState, controller)
  return ok and state == RUNNING_STATE
end

local function readSwordInfo()
  local okHand, hand = pcall(SwordController.getHandItem, SwordController)
  if not okHand or type(hand) ~= "table" or not hand.itemType then
    return nil
  end
  local okMeta, meta = pcall(ItemMeta.getItemMeta, hand.itemType)
  if not okMeta or type(meta) ~= "table" or type(meta.sword) ~= "table" then
    return nil
  end
  local sword = meta.sword
  local attackRange = sword.attackRange
  if type(attackRange) ~= "number" or attackRange ~= attackRange or attackRange <= 0 then
    attackRange = defaultRange
  end
  local speed = sword.attackSpeed
  if type(speed) ~= "number" or speed ~= speed or speed <= 0 then
    speed = 0.3
  end
  return hand.itemType, attackRange, speed
end

local function findAimPart(model)
  local torso = model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso")
  if torso and torso:IsA("BasePart") then
    return torso, torso.Size.Y * 0.12
  end
  local head = model:FindFirstChild("Head")
  if head and head:IsA("BasePart") then
    return head, 0
  end
  local root = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart")
  if root and root:IsA("BasePart") then
    return root, 2.0
  end
  return nil, 0
end

local function scan(now)
  if not enabled or destroyed then
    clearTarget()
    return
  end
  if not ensureCameraHook() then
    clearTarget()
    return
  end
  local character = LocalPlayer.Character
  local root = character and (character.PrimaryPart or character:FindFirstChild("HumanoidRootPart"))
  if not character or not root or not isMatchRunning() then
    clearTarget()
    return
  end
  if SwordController.disableSwingState then
    clearTarget()
    return
  end
  local okCast, castRemaining = pcall(SwordController.getRemainingCastingTime, SwordController)
  if okCast and type(castRemaining) == "number" and castRemaining > 0 then
    clearTarget()
    return
  end
  local newItemType, newRange, newSpeed = readSwordInfo()
  if not newItemType then
    itemType = nil
    clearTarget()
    return
  end
  itemType = newItemType
  range = newRange
  attackSpeed = newSpeed
  local me = selfEntity
  if me then
    local okInst, inst = pcall(me.getInstance, me)
    if not okInst or inst ~= character then
      me = nil
    end
  end
  if not me then
    me = EntityUtil:getLocalPlayerEntity()
    selfEntity = me
  end
  if not me or not me:isAlive() then
    clearTarget()
    return
  end
  selfRoot = root
  local camera = workspace.CurrentCamera
  if not camera then
    clearTarget()
    return
  end
  local camPos = camera.CFrame.Position
  local look = camera.CFrame.LookVector
  local maxRange = range - Config.rangeMargin
  losFilter[1] = character
  local function makeCandidate(model, ent)
    if not model or model == character or not model:IsA("Model") then
      return nil
    end
    if not ent then
      ent = resolveEntity(model)
    end
    if not ent or not ent:isAlive() or not me:canAttack(ent) then
      return nil
    end
    local part, offset = findAimPart(model)
    if not part or not part.Parent then
      return nil
    end
    local aim = part.Position + Vector3.new(0, offset, 0)
    if (root.Position - aim).Magnitude > maxRange then
      return nil
    end
    local to = aim - camPos
    local dist = to.Magnitude
    if dist < 0.15 then
      return nil
    end
    local dot = math.clamp(look:Dot(to / dist), -1, 1)
    local angle = math.deg(math.acos(dot))
    local fov = model == targetModel and Config.keepFov or Config.acquireFov
    if angle > fov then
      return nil
    end
    return {
      model = model,
      part = part,
      offset = offset,
      entity = ent,
      angle = angle,
      dist = dist,
      score = angle + dist * 0.12,
      to = to,
    }
  end
  local function validate(candidate)
    if not candidate then
      return false
    end
    losFilter[2] = candidate.model
    losParams.FilterDescendantsInstances = losFilter
    if workspace:Raycast(camPos, candidate.to, losParams) ~= nil then
      return false
    end
    local okSee, see = pcall(SwordController.canSee, SwordController, candidate.entity)
    return okSee and see
  end
  local chosen = nil
  local targetCandidate = nil
  if targetModel and targetModel.Parent then
    targetCandidate = makeCandidate(targetModel, targetEntity)
  end
  if targetCandidate and validate(targetCandidate) then
    chosen = targetCandidate
  else
    local alternatives = {}
    for _, model in ipairs(CollectionService:GetTagged("entity")) do
      if model ~= character and model ~= targetModel then
        local candidate = makeCandidate(model, nil)
        if candidate then
          table.insert(alternatives, candidate)
        end
      end
    end
    table.sort(alternatives, function(a, b)
      return a.score < b.score
    end)
    for _, candidate in ipairs(alternatives) do
      if validate(candidate) then
        chosen = candidate
        break
      end
    end
  end
  if chosen then
    if chosen.model ~= targetModel then
      targetModel = chosen.model
      targetEntity = chosen.entity
      aimPart = chosen.part
      aimOffsetY = chosen.offset
      aimSeed = rng:NextNumber(0, 100)
      speedFactor = rng:NextNumber(0.94, 1.06)
    else
      targetEntity = chosen.entity
      aimPart = chosen.part
      aimOffsetY = chosen.offset
    end
  else
    clearTarget()
  end
end

local function hasAttackTarget()
  local character = LocalPlayer.Character
  local root = character and (character.PrimaryPart or character:FindFirstChild("HumanoidRootPart"))
  if not root or root ~= selfRoot or not root.Parent or not selfEntity
    or not targetModel or not targetModel.Parent or not targetEntity
    or not aimPart or not aimPart:IsDescendantOf(targetModel) then
    clearTarget()
    return false
  end
  local okEntity, validEntity = pcall(function()
    return selfEntity:getInstance() == character and targetEntity:getInstance() == targetModel
      and selfEntity:isAlive() and targetEntity:isAlive() and selfEntity:canAttack(targetEntity)
  end)
  if not okEntity or not validEntity then
    clearTarget()
    return false
  end
  local aim = aimPart.Position + Vector3.new(0, aimOffsetY, 0)
  if (root.Position - aim).Magnitude > range - Config.rangeMargin then
    clearTarget()
    return false
  end
  local okSee, visible = pcall(SwordController.canSee, SwordController, targetEntity)
  if not okSee or not visible then
    clearTarget()
    return false
  end
  return true
end

local function stepFrame(dt)
  if not enabled or destroyed then
    return
  end
  local now = os.clock()
  if now >= nextScanAt then
    nextScanAt = now + Config.scanInterval
    scan(now)
  end
  pendingOffset = Vector2.zero
  local camera = workspace.CurrentCamera
  if not camera then
    return
  end
  if targetModel and targetEntity and aimPart and aimPart.Parent then
    if SwordController.disableSwingState then
      return
    end
    local root = selfRoot
    if root and root.Parent and selfEntity then
      local camCF = camera.CFrame
      local aimPoint = aimPart.Position + Vector3.new(0, aimOffsetY, 0)
      local velocity = aimPart.AssemblyLinearVelocity
      if velocity.X * velocity.X + velocity.Y * velocity.Y + velocity.Z * velocity.Z > 0.25 then
        local lead = velocity * Config.predictionLead
        local leadMagnitude = lead.Magnitude
        if leadMagnitude > Config.predictionMax then
          lead = lead * (Config.predictionMax / leadMagnitude)
        end
        aimPoint = aimPoint + lead
      end
      local to = aimPoint - camCF.Position
      local dist = to.Magnitude
      if dist >= 0.15 then
        local dir = to / dist
        local look = camCF.LookVector
        local curYaw = math.atan2(look.X, look.Z)
        local curPitch = math.asin(math.clamp(look.Y, -1, 1))
        local desYaw = math.atan2(dir.X, dir.Z)
        local desPitch = math.asin(math.clamp(dir.Y, -1, 1))
        local wobbleYaw = Config.aimJitter * (math.sin(now * 1.8 + aimSeed) * 0.32 + math.sin(now * 0.61 + aimSeed * 1.7) * 0.18)
        local wobblePitch = Config.aimJitter * (math.sin(now * 1.4 + aimSeed * 1.3) * 0.22 + math.sin(now * 0.47 + aimSeed * 0.7) * 0.12)
        local yawError = wrapAngle(desYaw + math.rad(wobbleYaw) - curYaw)
        local pitchError = (desPitch + math.rad(wobblePitch)) - curPitch
        local response = 1 - math.exp(-Config.aimResponse * dt)
        local maxYawStep = math.rad(Config.yawSpeed) * speedFactor * dt
        local maxPitchStep = math.rad(Config.pitchSpeed) * speedFactor * dt
        local stepYaw = math.clamp(yawError * response, -maxYawStep, maxYawStep)
        local stepPitch = math.clamp(pitchError * response, -maxPitchStep, maxPitchStep)
        local assist = 1
        if now - lastUserRotationAt < Config.cameraGuardWindow then
          assist = Config.cameraGuardScale
        end
        pendingOffset = Vector2.new(-stepYaw * assist, -stepPitch * assist)
      end
    end
  end
  if now < nextSwingAt then
    return
  end
  if not hasAttackTarget() then
    return
  end
  if not isMatchRunning() or not selfEntity or not selfEntity:isAlive() or not itemType then
    return
  end
  if SwordController.disableSwingState then
    return
  end
  local okCast, castRemaining = pcall(SwordController.getRemainingCastingTime, SwordController)
  if not okCast or (type(castRemaining) == "number" and castRemaining > 0) then
    return
  end
  local okCooldown, cooldown = pcall(SwordController.getRemainingSwingCooldown, SwordController, itemType)
  if not okCooldown then
    return
  end
  if type(cooldown) == "number" and cooldown > 0 then
    nextSwingAt = now + cooldown + 0.002
    return
  end
  local before = SwordController.lastAttack
  local okSwing = pcall(SwordController.swingSwordAtViewportPoint, SwordController, camera.ViewportSize * 0.5)
  if okSwing and SwordController.lastAttack ~= before then
    nextSwingAt = now + math.max(attackSpeed, 0.05) + 0.002
  else
    nextSwingAt = now + Config.retryDelay
  end
end

local function refreshButton()
  if not toggleButton then
    return
  end
  if enabled then
    toggleButton.Text = "오라 v" .. AURA_VERSION .. " · 켜짐"
    toggleButton.TextColor3 = Color3.fromRGB(116, 235, 154)
    if toggleStroke then
      toggleStroke.Color = Color3.fromRGB(116, 235, 154)
    end
  else
    toggleButton.Text = "오라 v" .. AURA_VERSION .. " · 꺼짐"
    toggleButton.TextColor3 = Color3.fromRGB(178, 184, 196)
    if toggleStroke then
      toggleStroke.Color = Color3.fromRGB(128, 134, 148)
    end
  end
end

local function bindRender()
  pcall(function()
    RunService:UnbindFromRenderStep(RENDER_STEP_NAME)
  end)
  RunService:BindToRenderStep(RENDER_STEP_NAME, Enum.RenderPriority.Camera.Value + 1, stepFrame)
end

local function unbindRender()
  pcall(function()
    RunService:UnbindFromRenderStep(RENDER_STEP_NAME)
  end)
end

local function setEnabled(value)
  if destroyed then
    return
  end
  local nextValue = value == true
  if enabled == nextValue then
    refreshButton()
    return
  end
  enabled = nextValue
  pendingOffset = Vector2.zero
  clearTarget()
  nextScanAt = 0
  nextSwingAt = 0
  if enabled then
    ensureCameraHook()
    bindRender()
  else
    removeAllCameraHooks()
    unbindRender()
  end
  refreshButton()
  print("[Aura] " .. (enabled and "ON" or "OFF"))
end

local function createUi()
	toggleGui, toggleButton, toggleStroke = createFeatureBadge("aura", "NaturalAuraBadge", "오라", 46, 110)
  table.insert(uiConnections, UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if not gameProcessed and input.KeyCode == Enum.KeyCode.RightShift then
      setEnabled(not enabled)
    end
  end))
end

local function setupScaffold()
  if not Knit then
    warn("[Scaffold] Knit controller was not found")
    return nil
  end
  local packages = waitPath(ReplicatedStorage, {"rbxts_include", "node_modules", "@easy-games"}, 10)
  if not packages then
    warn("[Scaffold] game module folder was not found")
    return nil
  end
  local function requireExport(root, path, exportName)
    local node = waitPath(root, path, 10)
    if not node then
      return nil
    end
    local ok, result = pcall(require, node)
    if not ok or type(result) ~= "table" then
      return nil
    end
    if exportName ~= nil then
      return result[exportName]
    end
    return result
  end
  local Engine = requireExport(packages, {"block-engine", "out"}, "BlockEngine")
  local BlockPlacer = requireExport(packages, {"block-engine", "out", "client", "placement", "block-placer"}, "BlockPlacer")
  local ClientEngine = requireExport(playerScripts, {"TS", "lib", "block-engine", "client-block-engine"}, "ClientBlockEngine")
  local InventoryUtil = requireExport(ReplicatedStorage, {"TS", "inventory", "inventory-util"}, "InventoryUtil")
  local CpsConstants = requireExport(ReplicatedStorage, {"TS", "shared-constants"}, "CpsConstants")
  local ClientStore = requireExport(playerScripts, {"TS", "ui", "store"}, "ClientStore")
  local getItemMeta = ItemMeta.getItemMeta
  if not Engine or not BlockPlacer or not ClientEngine or not InventoryUtil or not CpsConstants or not ClientStore or type(getItemMeta) ~= "function" then
    warn("[Scaffold] required game modules were not found")
    return nil
  end
  local AnimationType = nil
  do
    local node = waitPath(ReplicatedStorage, {"TS", "animation", "animation-type"}, 5)
    if node then
      local ok, result = pcall(require, node)
      if ok and type(result) == "table" and type(result.AnimationType) == "table" then
        AnimationType = result.AnimationType
      end
    end
  end

  local CELL_SIZE = 3
  local blockStore = Engine:getStore()
  local cpsValue = tonumber(CpsConstants.BLOCK_PLACE_CPS)
  if not cpsValue or cpsValue <= 0 or cpsValue ~= cpsValue or cpsValue == math.huge then
    cpsValue = 12
  end
  local placeInterval = 1 / cpsValue + 0.01
  local maxPending = 6
  local VERSION = "1.0.0"

  local alive = true
  local enabled = false
  local errorLocked = false
  local generation = 0
  local pending = {}
  local cooldowns = {}
  local pendingCount = 0
  local activeCalls = 0
  local nextSendAt = 0
  local trackedCharacter = nil
  local lastTarget = nil
  local selectedType = nil
  local selectedAmount = 0
  local message = "꺼짐"
  local lastError = nil
  local counters = {sent = 0, accepted = 0, confirmed = 0, refused = 0, errors = 0}
  local gui = nil
  local button = nil
  local buttonStroke = nil
  local connections = {}

  local faceOffsets = {
    Vector3.new(0, -1, 0),
    Vector3.new(0, 1, 0),
    Vector3.new(1, 0, 0),
    Vector3.new(-1, 0, 0),
    Vector3.new(0, 0, 1),
    Vector3.new(0, 0, -1),
  }
  local scanOffsets = {0}
  for offset = 1, 4 do
    scanOffsets[#scanOffsets + 1] = offset
    scanOffsets[#scanOffsets + 1] = -offset
  end

  local function cellKey(cell)
    return string.format("%d:%d:%d", cell.X, cell.Y, cell.Z)
  end

  local function chainValid(request)
    while request do
      if request.failed then return false end
      if request.confirmed then return true end
      request = request.parent
    end
    return true
  end

  local function lookup(cell)
    local block = blockStore:getBlockAt(cell)
    if block then return block, nil end
    local request = pending[cellKey(cell)]
    if request and request.accepted and not request.failed and chainValid(request) then
      return request, request
    end
    return nil
  end

  local function supportAt(cell)
    local pendingSupport, pendingParent = nil, nil
    for _, offset in ipairs(faceOffsets) do
      local support = cell + offset
      if blockStore:getBlockAt(support) then
        return support, nil
      end
      if not pendingSupport then
        local request = pending[cellKey(support)]
        if request and request.accepted and not request.failed and chainValid(request) then
          pendingSupport = support
          pendingParent = request
        end
      end
    end
    if pendingSupport then return pendingSupport, pendingParent end
    return nil
  end

  local function taken(cell, now)
    local key = cellKey(cell)
    return blockStore:getBlockAt(cell) ~= nil or pending[key] ~= nil or (cooldowns[key] or 0) > now
  end

  local function cellBefore(a, b)
    if a.X ~= b.X then return a.X < b.X end
    if a.Y ~= b.Y then return a.Y < b.Y end
    return a.Z < b.Z
  end

  local function distanceSq(a, b)
    local delta = a - b
    return delta.X * delta.X + delta.Y * delta.Y + delta.Z * delta.Z
  end

  local function candidateList(goal, now)
    local list = {}
    local seen = {}
    local goalWorld = goal * CELL_SIZE
    local function insert(cell, support, parent, dist)
      local key = cellKey(cell)
      if seen[key] then return end
      seen[key] = true
      local index = #list + 1
      for i = 1, #list do
        local other = list[i]
        if dist < other.dist or (dist == other.dist and cellBefore(cell, other.cell)) then
          index = i
          break
        end
      end
      table.insert(list, index, {cell = cell, support = support, parent = parent, dist = dist})
      if #list > 4 then
        local removed = table.remove(list)
        seen[cellKey(removed.cell)] = nil
      end
    end
    local worst = math.huge
    for _, dx in ipairs(scanOffsets) do
      local gx = math.max(math.abs(dx) * CELL_SIZE - CELL_SIZE, 0)
      if gx * gx > worst then break end
      for _, dy in ipairs(scanOffsets) do
        local gy = math.max(math.abs(dy) * CELL_SIZE - CELL_SIZE, 0)
        if gx * gx + gy * gy > worst then break end
        for _, dz in ipairs(scanOffsets) do
          local gz = math.max(math.abs(dz) * CELL_SIZE - CELL_SIZE, 0)
          if gx * gx + gy * gy + gz * gz > worst then break end
          local solidCell = goal + Vector3.new(dx, dy, dz)
          local solid, solidParent = lookup(solidCell)
          if solid then
            for _, offset in ipairs(faceOffsets) do
              local cell = solidCell + offset
              if not taken(cell, now) then
                local dist = distanceSq(cell * CELL_SIZE, goalWorld)
                if dist <= worst then
                  insert(cell, solidCell, solidParent, dist)
                  if #list >= 4 then worst = list[4].dist end
                end
              end
            end
          end
        end
      end
    end
    return list
  end

  local function chooseTarget(goal, now)
    if taken(goal, now) then return nil end
    local support, parent = supportAt(goal)
    if support and Engine:isAllowedPlacement(LocalPlayer, selectedType, goal, 0, nil) then
      return goal, support, parent
    end
    local list = candidateList(goal, now)
    for _, entry in ipairs(list) do
      if Engine:isAllowedPlacement(LocalPlayer, selectedType, entry.cell, 0, nil) then
        return entry.cell, entry.support, entry.parent
      end
    end
    return nil
  end

  local metaCache = {}
  local function metaOf(itemType)
    if type(itemType) ~= "string" then return nil end
    local cached = metaCache[itemType]
    if cached ~= nil then
      if cached == false then return nil end
      return cached
    end
    local ok, meta = pcall(getItemMeta, itemType)
    if not ok or type(meta) ~= "table" then
      metaCache[itemType] = false
      return nil
    end
    metaCache[itemType] = meta
    return meta
  end

  local function metaIsBlock(meta)
    if meta == nil then return false end
    local block = meta.block
    if block == nil then block = meta.placesBlock end
    return block ~= nil and block ~= false
  end

  local function metaIsWool(meta, itemType)
    if meta ~= nil and type(meta.block) == "table" and meta.block.wool then
      return true
    end
    return type(itemType) == "string" and string.find(itemType, "wool", 1, true) ~= nil
  end

  local function toAmount(value)
    if type(value) == "number" then
      if value ~= value then return 0 end
      return value
    elseif type(value) == "string" then
      local lower = string.lower(value)
      if lower == "inf" or lower == "infinity" or lower == "∞" then
        return math.huge
      end
      return tonumber(value) or 0
    end
    return 0
  end

  local function readHand()
    local observed = nil
    local okState, state = pcall(ClientStore.getState, ClientStore)
    if okState and type(state) == "table" and type(state.Inventory) == "table"
      and state.Inventory.observedPlayer == LocalPlayer then
      observed = state.Inventory.observedInventory
    end
    local items = nil
    local handItem = nil
    local hotbar = nil
    local hotbarSlot = 0
    if type(observed) == "table" then
      local inv = observed.inventory
      if type(inv) == "table" then
        if type(inv.items) == "table" then items = inv.items end
        if type(inv.hand) == "table" and type(inv.hand.itemType) == "string" then
          handItem = inv.hand
        end
      end
      if type(observed.hotbar) == "table" then hotbar = observed.hotbar end
      hotbarSlot = tonumber(observed.hotbarSlot) or 0
    end
    if items == nil or next(items) == nil then
      local okInv, inventory = pcall(InventoryUtil.getInventory, LocalPlayer)
      if okInv and type(inventory) == "table" then
        if type(inventory.items) == "table" then items = inventory.items end
        if handItem == nil and type(inventory.hand) == "table" and type(inventory.hand.itemType) == "string" then
          handItem = inventory.hand
        end
        if (hotbar == nil or next(hotbar) == nil) and type(inventory.hotbar) == "table" then
          hotbar = inventory.hotbar
        end
      end
    end
    if handItem == nil and type(hotbar) == "table" then
      local slotItem = hotbar[hotbarSlot + 1]
      if type(slotItem) == "table" then
        local item = slotItem.item or slotItem
        if type(item) == "table" and type(item.itemType) == "string" then
          handItem = item
        end
      end
    end
    if handItem == nil then return nil, 0 end
    local handType = handItem.itemType
    local total = nil
    if type(items) == "table" then
      for _, item in pairs(items) do
        if type(item) == "table" and item.itemType == handType then
          local amount = toAmount(item.amount)
          if total == nil then total = amount else total = total + amount end
        end
      end
    end
    local own = toAmount(handItem.amount)
    if total == nil or own > total then total = own end
    return handType, total or 0
  end

  local function chooseHandBlock()
    local handType, amount = readHand()
    if type(handType) ~= "string" then
      selectedType, selectedAmount = nil, 0
      message = "양털 들기"
      return nil, 0
    end
    local meta = metaOf(handType)
    local wool = metaIsWool(meta, handType)
    if metaIsBlock(meta) or (meta == nil and wool) then
      selectedType, selectedAmount = handType, amount
      if not wool then
        message = "양털만 사용"
        return nil, 0
      end
      return handType, amount
    end
    selectedType, selectedAmount = nil, 0
    message = "양털 들기"
    return nil, 0
  end

  local function computeGoal(root, humanoid)
    local downOffset = root.Size.Y / 2 + humanoid.HipHeight + 1.5
    local base = root.Position - Vector3.new(0, downOffset, 0)
    local moveDir = humanoid.MoveDirection
    local diagonal = false
    if moveDir.Magnitude > 0.05 then
      local angle = math.deg(math.atan2(-moveDir.X, -moveDir.Z))
      diagonal = math.abs(math.round(angle / 45) * 45) % 90 == 45
    end
    local cell = Engine:getBlockPosition(base + moveDir * 3.5)
    local world = cell * CELL_SIZE
    if diagonal and lastTarget ~= nil then
      local delta = lastTarget - world
      if (delta.X == 0 and delta.Z ~= 0) or (delta.X ~= 0 and delta.Z == 0) then
        world = lastTarget
      end
    end
    lastTarget = world
    return Engine:getBlockPosition(world)
  end

  local function updatePending(now)
    for key, request in pairs(pending) do
      local block = blockStore:getBlockAt(request.cell)
      local matches = block ~= nil and block.Name == request.blockType
        and block:GetAttribute("ServerPlaced") == true
        and block:GetAttribute("PlacedByUserId") == LocalPlayer.UserId
      if matches and not request.confirmed then
        request.confirmed = true
        request.parent = nil
        counters.confirmed = counters.confirmed + 1
      elseif not request.failed then
        local settled = request.returnedAt ~= nil and now - request.returnedAt >= 0.5
        if request.error
          or (request.returnedAt ~= nil and not request.accepted)
          or now - request.sentAt >= 3
          or (settled and block == nil)
          or (settled and block ~= nil and not matches)
          or not chainValid(request.parent) then
          request.failed = true
          request.parent = nil
          cooldowns[key] = now + 0.25
          if request.error then
            counters.errors = counters.errors + 1
            lastError = request.error
          else
            counters.refused = counters.refused + 1
          end
        end
      end
      if request.confirmed or (request.failed and request.returnedAt ~= nil) then
        pending[key] = nil
        pendingCount = pendingCount - 1
      end
    end
    for key, deadline in pairs(cooldowns) do
      if now >= deadline then cooldowns[key] = nil end
    end
  end

  local function sendPlacement(cell, support, parent, character, blockType, now)
    local key = cellKey(cell)
    local placer = BlockPlacer.new(ClientEngine, blockType)
    local request = {
      cell = cell,
      blockType = blockType,
      parent = parent,
      sentAt = now,
      accepted = false,
      failed = false,
      confirmed = false,
    }
    pending[key] = request
    pendingCount = pendingCount + 1
    activeCalls = activeCalls + 1
    counters.sent = counters.sent + 1
    local dispatchGeneration = generation
    local signal = placer.onPlace:Connect(function()
      if request.accepted then return end
      request.accepted = true
      counters.accepted = counters.accepted + 1
      if AnimationType then
        local controllers = Knit.Controllers
        local viewmodel = controllers and controllers.ViewmodelController
        if viewmodel and type(viewmodel.playAnimation) == "function" then
          pcall(function() viewmodel:playAnimation(AnimationType.FP_USE_ITEM) end)
        end
      end
    end)
    task.spawn(function()
      local ok, err = pcall(function()
        if not alive or not enabled or dispatchGeneration ~= generation
          or LocalPlayer.Character ~= character
          or not chainValid(parent)
          or lookup(support) == nil
          or blockStore:getBlockAt(cell) ~= nil then
          return
        end
        placer:placeBlock(cell)
      end)
      request.returnedAt = os.clock()
      if not ok then request.error = tostring(err) end
      signal:Disconnect()
      pcall(function() placer:disable() end)
      pcall(function() placer.onPlace:Destroy() end)
      activeCalls = activeCalls - 1
    end)
  end

  local function updateButton()
    if not button then return end
    if errorLocked then
      button.Text = "스캐폴드  ERR"
      button.TextColor3 = Color3.fromRGB(240, 110, 110)
      if buttonStroke then buttonStroke.Color = Color3.fromRGB(240, 110, 110) end
    elseif enabled then
      button.Text = "스캐폴드  ON"
      button.TextColor3 = Color3.fromRGB(116, 235, 154)
      if buttonStroke then buttonStroke.Color = Color3.fromRGB(116, 235, 154) end
    else
      button.Text = "스캐폴드  OFF"
      button.TextColor3 = Color3.fromRGB(178, 184, 196)
      if buttonStroke then buttonStroke.Color = Color3.fromRGB(128, 134, 148) end
    end
  end

  local function setEnabled(value)
    if not alive then return end
    local nextValue = value == true
    if enabled == nextValue then return end
    enabled = nextValue
    errorLocked = false
    generation = generation + 1
    lastTarget = nil
    nextSendAt = 0
    message = enabled and "준비" or "꺼짐"
    updateButton()
  end

  local function handleStepError(err)
    counters.errors = counters.errors + 1
    lastError = tostring(err)
    enabled = false
    errorLocked = true
    generation = generation + 1
    message = "오류: " .. lastError
    updateButton()
    warn("[Scaffold] " .. lastError)
  end

  local function step()
    local now = os.clock()
    updatePending(now)
    if not enabled then return end
    local character = LocalPlayer.Character
    if character ~= trackedCharacter then
      trackedCharacter = character
      lastTarget = nil
      generation = generation + 1
      for _, request in pairs(pending) do
        request.failed = true
        request.parent = nil
      end
    end
    local root = character and (character.PrimaryPart or character:FindFirstChild("HumanoidRootPart"))
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not root or not humanoid or humanoid.Health <= 0 then
      selectedType, selectedAmount = nil, 0
      message = "캐릭터 대기"
      return
    end
    local blockType, amount = chooseHandBlock()
    selectedAmount = amount or 0
    if not blockType then return end
    local controllers = Knit.Controllers
    local match = controllers and controllers.MatchController
    if match and type(match.getMatchState) == "function" then
      local ok, state = pcall(match.getMatchState, match)
      if ok and state ~= RUNNING_STATE then
        message = "경기 시작 대기"
        return
      end
    end
    local controller = controllers and controllers.BlockPlacementController
    if controller and controller.disabled then
      message = "설치 제한 대기"
      return
    end
    if LocalPlayer:GetAttribute("DenyBlockPlace") == true then
      message = "설치 제한 대기"
      return
    end
    if UserInputService:GetFocusedTextBox() ~= nil then
      message = "입력 중 대기"
      return
    end
    local reserved = 0
    for _, request in pairs(pending) do
      if request.blockType == blockType and not request.failed and not request.confirmed then
        reserved = reserved + 1
      end
    end
    if selectedAmount <= reserved then
      message = "양털 수량 대기"
      return
    end
    if pendingCount >= maxPending then
      message = "설치 응답 대기"
      return
    end
    if now < nextSendAt then return end
    local serverNow = Workspace:GetServerTimeNow()
    local cpsController = controllers and controllers.BlockCpsController
    local lastPlace = cpsController and tonumber(cpsController.lastPlaceTimestamp) or 0
    if serverNow < lastPlace + placeInterval then return end
    local goal = computeGoal(root, humanoid)
    local cell, support, parent = chooseTarget(goal, now)
    if not cell then
      message = "연결 위치 대기"
      return
    end
    nextSendAt = now + placeInterval
    sendPlacement(cell, support, parent, character, blockType, now)
    message = "연결 설치 중"
  end

  local api = {}
  api.version = VERSION
  api.setEnabled = function(value)
    setEnabled(value == true)
  end
  api.toggle = function()
    setEnabled(not enabled)
  end
  api.isEnabled = function()
    return enabled
  end
  api.getStatus = function()
    return {
      version = VERSION,
      enabled = enabled,
      message = message,
      blockType = selectedType,
      blocks = selectedAmount == math.huge and "∞" or tostring(selectedAmount),
      pending = pendingCount,
      activeCalls = activeCalls,
      sent = counters.sent,
      accepted = counters.accepted,
      confirmed = counters.confirmed,
      refused = counters.refused,
      errors = counters.errors,
      lastError = lastError,
    }
  end
  api.destroy = function()
    if not alive then return end
    alive = false
    enabled = false
    generation = generation + 1
    for _, request in pairs(pending) do
      request.failed = true
      request.parent = nil
    end
    for _, connection in ipairs(connections) do
      pcall(function() connection:Disconnect() end)
    end
    table.clear(connections)
    if gui then
      gui:Destroy()
      gui = nil
      button = nil
      buttonStroke = nil
    end
    if env[SCAFFOLD_KEY] == api then
      env[SCAFFOLD_KEY] = nil
    end
  end

  gui, button, buttonStroke = createFeatureBadge("scaffold", "ScaffoldBadge", "스캐폴드", 84, 128)
  updateButton()
  connections[#connections + 1] = UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed or not alive then return end
    if input.KeyCode == Enum.KeyCode.RightControl then
      setEnabled(not enabled)
    end
  end)
  connections[#connections + 1] = RunService.Heartbeat:Connect(function()
    if not alive or errorLocked then return end
    local ok, err = pcall(step)
    if not ok then handleStepError(err) end
  end)
  return api
end

local function setupNameTags()
	local TextService = game:GetService("TextService")
	local inventoryModule = waitPath(ReplicatedStorage, {"TS", "inventory", "inventory-util"}, 5)
	local inventoryExport = inventoryModule and require(inventoryModule)
	local InventoryUtil = inventoryExport and inventoryExport.InventoryUtil
	local config = {
		DisplayName = true, Health = true, Distance = true, Equipment = true,
		Teammates = false, Background = true, Range = 0, Scale = 10, Font = Enum.Font.SourceSans,
	}
	local alive, enabled = true, false
	local entries, connections, iconCache = {}, {}, {}
	local errorCount, lastError = 0, nil
	local kitItems = {
		jade = "jade_hammer", archer = "tactical_crossbow", cowgirl = "lasso", dasher = "wood_dao",
		axolotl = "axolotl", yeti = "snowball", smoke = "smoke_block", trapper = "snap_trap",
		pyro = "flamethrower", davey = "cannon", regent = "void_axe", baker = "apple",
		builder = "builder_hammer", farmer_cletus = "carrot_seeds", melody = "guitar",
		barbarian = "rageblade", gingerbread_man = "gumdrop_bounce_pad", spirit_catcher = "spirit",
		fisherman = "fishing_rod", oil_man = "oil_consumable", santa = "tnt", miner = "miner_pickaxe",
		sheep_herder = "crook", beast = "speed_potion", metal_detector = "metal_detector",
		cyber = "drone", vesta = "damage_banner", lumen = "light_sword", ember = "infernal_saber", queen_bee = "bee",
	}
	local gui, button = createFeatureBadge("nameTags", "PlayerNameTags", "이름표", 122, 128)
	gui.DisplayOrder = 9999
	local folder = Instance.new("Folder")
	folder.Name = "Labels"
	folder.Parent = gui

	local function escape(text)
		return tostring(text):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;"):gsub("'", "&apos;")
	end

	local function itemImage(itemType)
		if type(itemType) ~= "string" then return "" end
		if iconCache[itemType] ~= nil then return iconCache[itemType] end
		local ok, meta = pcall(ItemMeta.getItemMeta, itemType)
		local image = ok and type(meta) == "table" and meta.image or ""
		if type(image) == "number" then image = "rbxassetid://" .. image end
		if type(image) ~= "string" then image = "" end
		iconCache[itemType] = image
		return image
	end

	local function clearCharacter(entry)
		entry.character, entry.root, entry.head, entry.humanoid = nil, nil, nil, nil
		entry.label.Visible = false
		entry.nextEquipment = 0
	end

	local function bindCharacter(entry, character)
		clearCharacter(entry)
		entry.character = character
	end

	local function addPlayer(player)
		if player == LocalPlayer or entries[player] then return end
		local label = Instance.new("TextLabel")
		label.Name = tostring(player.UserId)
		label.AnchorPoint = Vector2.new(0.5, 1)
		label.BackgroundColor3 = Color3.new(0, 0, 0)
		label.BorderSizePixel = 0
		label.RichText = true
		label.Visible = false
		label.ZIndex = 2
		label:SetAttribute("PlayerUserId", player.UserId)
		label.Parent = folder
		local entry = {player = player, label = label, images = {}, connections = {}, nextEquipment = 0, nextText = 0}
		local positions = {
			Hand = Vector2.new(-30, -30), Helmet = Vector2.new(5, -30),
			Chestplate = Vector2.new(35, -30), Boots = Vector2.new(65, -30), Kit = Vector2.new(-30, -65),
		}
		for name, position in pairs(positions) do
			local image = Instance.new("ImageLabel")
			image.Name = name
			image.Size = UDim2.fromOffset(30, 30)
			image.Position = UDim2.fromOffset(position.X, position.Y)
			image.BackgroundTransparency = 1
			image.Image = ""
			image.Visible = false
			image.ZIndex = 3
			image.Parent = label
			entry.images[name] = image
		end
		entries[player] = entry
		bindCharacter(entry, player.Character)
		entry.connections[1] = player.CharacterAdded:Connect(function(character) bindCharacter(entry, character) end)
		entry.connections[2] = player.CharacterRemoving:Connect(function(character)
			if entry.character == character then clearCharacter(entry) end
		end)
	end

	local function removePlayer(player)
		local entry = entries[player]
		if not entry then return end
		entries[player] = nil
		for _, connection in ipairs(entry.connections) do connection:Disconnect() end
		entry.label:Destroy()
	end

	local function refreshEquipment(entry, now)
		if now < entry.nextEquipment then return end
		entry.nextEquipment = now + 0.5
		local equipped = {}
		if InventoryUtil then
			local ok, inventory = pcall(InventoryUtil.getInventory, entry.player)
			if ok and type(inventory) == "table" then
				equipped.Hand = inventory.hand and inventory.hand.itemType
				local armorSlots = {[0] = "Helmet", [1] = "Chestplate", [2] = "Boots"}
				for _, item in pairs(inventory.armor or {}) do
					if type(item) == "table" then
						local okMeta, meta = pcall(ItemMeta.getItemMeta, item.itemType)
						local slot = okMeta and type(meta) == "table" and meta.armor and meta.armor.slot
						local name = armorSlots[slot]
						if name then equipped[name] = item.itemType end
					end
				end
			end
		end
		equipped.Kit = kitItems[entry.player:GetAttribute("PlayingAsKit")]
		for name, image in pairs(entry.images) do
			image.Image = itemImage(equipped[name])
			image.Visible = config.Equipment and image.Image ~= ""
			image.ResampleMode = image.Image:find("rbxasset://", 1, true) and Enum.ResamplerMode.Pixelated or Enum.ResamplerMode.Default
		end
	end

	local function refreshText(entry, distance, now)
		if now < entry.nextText then return end
		entry.nextText = now + 0.1
		local player, humanoid, label = entry.player, entry.humanoid, entry.label
		local name = config.DisplayName and player.DisplayName or player.Name
		local plain, text = name, escape(name)
		if config.Distance then
			local value = tostring(math.floor(distance))
			plain = "[" .. value .. "] " .. plain
			text = '<font color="rgb(85,255,85)">[</font><font color="rgb(255,255,255)">' .. value .. '</font><font color="rgb(85,255,85)">]</font> ' .. text
		end
		if config.Health then
			local health = math.max(0, math.round(humanoid.Health))
			local color = Color3.fromHSV(math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1) / 2.5, 0.89, 1)
			plain = plain .. " " .. tostring(health)
			text = text .. string.format(' <font color="rgb(%d,%d,%d)">%d</font>', math.floor(color.R * 255), math.floor(color.G * 255), math.floor(color.B * 255), health)
		end
		local textSize = 14 * math.clamp(config.Scale, 1, 50) / 10
		if text ~= entry.text or textSize ~= label.TextSize or config.Font ~= label.Font then
			local size = TextService:GetTextSize(plain, textSize, config.Font, Vector2.new(100000, 100000))
			label.Text = text
			label.TextSize = textSize
			label.Font = config.Font
			label.Size = UDim2.fromOffset(size.X + 4, size.Y + 2)
			entry.text = text
		end
		label.BackgroundTransparency = config.Background and 0.5 or 1
		label.TextColor3 = player.Team and player.TeamColor.Color or Color3.fromHSV(0.44, 0.8, 1)
	end

	local function isTeammate(player)
		local myTeam = LocalPlayer:GetAttribute("Team")
		local theirTeam = player:GetAttribute("Team")
		if myTeam ~= nil and theirTeam ~= nil then
			return tostring(myTeam) == tostring(theirTeam)
		end
		return LocalPlayer.Team ~= nil and player.Team == LocalPlayer.Team
	end

	local function render()
		local camera = Workspace.CurrentCamera
		local localCharacter = LocalPlayer.Character
		local localRoot = localCharacter and (localCharacter.PrimaryPart or localCharacter:FindFirstChild("HumanoidRootPart"))
		local now = os.clock()
		for player, entry in pairs(entries) do
			local character = player.Character
			if entry.character ~= character then bindCharacter(entry, character) end
			entry.root = character and (character.PrimaryPart or character:FindFirstChild("HumanoidRootPart"))
			entry.head = character and character:FindFirstChild("Head")
			entry.humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local valid = enabled and camera and entry.root and entry.head and entry.humanoid and entry.humanoid.Health > 0
			if valid and not config.Teammates and isTeammate(player) then valid = false end
			if valid then
				local origin = localRoot and localRoot.Position or camera.CFrame.Position
				local distance = (origin - entry.root.Position).Magnitude
				local position = (entry.root:GetRenderCFrame() * CFrame.new(0, entry.head.Size.Y + entry.root.Size.Y, 0)).Position
				local projected, onScreen = camera:WorldToViewportPoint(position)
				valid = onScreen and projected.Z > 0 and (config.Range == 0 or distance <= config.Range)
				if valid then
					refreshText(entry, distance, now)
					refreshEquipment(entry, now)
					entry.label.Position = UDim2.fromOffset(math.floor(projected.X), math.floor(projected.Y))
				end
			end
			entry.label.Visible = valid == true
		end
	end

	local function updateButton()
		button.Text = enabled and "이름표 · 켜짐" or "이름표 · 꺼짐"
		button.TextColor3 = enabled and Color3.fromRGB(116, 235, 154) or Color3.fromRGB(178, 184, 196)
	end
	local function setEnabled(value)
		if not alive then return end
		enabled = value == true
		for _, entry in pairs(entries) do entry.label.Visible = false entry.nextText = 0 entry.nextEquipment = 0 end
		updateButton()
	end
	local api = {version = AURA_VERSION, config = config, gui = gui}
	api.setEnabled = setEnabled
	api.isEnabled = function() return enabled end
	api.getStatus = function()
		local players, visible, icons = 0, 0, 0
		for _, entry in pairs(entries) do
			players = players + 1
			if entry.label.Visible then visible = visible + 1 end
			for _, image in pairs(entry.images) do if entry.label.Visible and image.Visible then icons = icons + 1 end end
		end
		return {enabled = enabled, players = players, visible = visible, icons = icons, errors = errorCount, lastError = lastError}
	end
	api.destroy = function()
		if not alive then return end
		alive, enabled = false, false
		for _, connection in ipairs(connections) do connection:Disconnect() end
		local players = {}
		for player in pairs(entries) do players[#players + 1] = player end
		for _, player in ipairs(players) do removePlayer(player) end
		gui:Destroy()
	end
	connections[#connections + 1] = Players.PlayerAdded:Connect(addPlayer)
	connections[#connections + 1] = Players.PlayerRemoving:Connect(removePlayer)
	for _, player in ipairs(Players:GetPlayers()) do addPlayer(player) end
	connections[#connections + 1] = RunService.RenderStepped:Connect(function()
		if not alive then return end
		local ok, err = pcall(render)
		if not ok then
			errorCount = errorCount + 1
			lastError = tostring(err)
			setEnabled(false)
			warn("이름표 표시 오류 " .. lastError)
		end
	end)
	updateButton()
	return api
end

local function setupAutoKit()
  if not Knit then
    warn("[AutoKit] Knit controller was not found")
    return nil
  end
  local packages = waitPath(ReplicatedStorage, {"rbxts_include", "node_modules", "@easy-games"}, 10)
  if not packages then
    warn("[AutoKit] game module folder was not found")
    return nil
  end
  local function findPath(root, path)
    local node = root
    for _, name in ipairs(path) do
      if not node then
        return nil
      end
      node = node:FindFirstChild(name)
    end
    return node
  end
  local function requireExport(root, path, exportName)
    local node = waitPath(root, path, 10)
    if not node then
      return nil
    end
    local ok, result = pcall(require, node)
    if not ok or type(result) ~= "table" then
      return nil
    end
    if exportName ~= nil then
      return result[exportName]
    end
    return result
  end
  local Engine = requireExport(packages, {"block-engine", "out"}, "BlockEngine")
  local InventoryUtil = requireExport(ReplicatedStorage, {"TS", "inventory", "inventory-util"}, "InventoryUtil")
  local ClientStore = requireExport(playerScripts, {"TS", "ui", "store"}, "ClientStore")
  local clientSyncEventsModule = findPath(playerScripts, {"TS", "client-sync-events"})
  local ClientSyncEvents = nil
  if clientSyncEventsModule then
    local okSync, result = pcall(require, clientSyncEventsModule)
    if okSync and type(result) == "table" then
      ClientSyncEvents = result.ClientSyncEvents
    end
  end
  local sharedSyncEventsModule = findPath(ReplicatedStorage, {"TS", "shared-sync-events"})
  local SharedSyncEvents = nil
  if sharedSyncEventsModule then
    local okShared, result = pcall(require, sharedSyncEventsModule)
    if okShared and type(result) == "table" then
      SharedSyncEvents = result.SharedSyncEvents
    end
  end
  local TargetSelector = nil
  local targetSelectorModule = findPath(playerScripts, {"TS", "controllers", "game", "target-selector", "target-selector-util"})
  if targetSelectorModule then
    local okTs, result = pcall(require, targetSelectorModule)
    if okTs and type(result) == "table" then
      TargetSelector = result.TargetSelector
    end
  end
  local clients = nil
  local remotesModule = findPath(ReplicatedStorage, {"TS", "remotes"})
  if remotesModule then
    local okRem, result = pcall(require, remotesModule)
    if okRem and type(result) == "table" and type(result.default) == "table" then
      clients = result.default.Client
    end
  end
  local function remote(name)
    if not clients or type(clients.Get) ~= "function" then
      return nil
    end
    local ok, result = pcall(clients.Get, clients, name)
    if ok then
      return result
    end
    return nil
  end
  local flamework = nil
  do
    local node = findPath(ReplicatedStorage, {"rbxts_include", "node_modules", "@flamework", "core", "out"})
    if node then
      local okFl, result = pcall(require, node)
      if okFl and type(result) == "table" then
        flamework = result.Flamework
      end
    end
  end
  local abilityDependency = "@easy-games/game-core:client/controllers/ability/ability-controller@AbilityController"
  local function getAbilityController()
    local controller = Knit.Controllers and Knit.Controllers.AbilityController
    if controller then
      return controller
    end
    if flamework and type(flamework.resolveDependency) == "function" then
      local ok, res = pcall(function()
        return flamework.resolveDependency(abilityDependency)
      end)
      if ok and res then
        return res
      end
      local okColon, resColon = pcall(function()
        return flamework:resolveDependency(abilityDependency)
      end)
      if okColon and resColon then
        return resColon
      end
    end
    return nil
  end
  local function getStoreState()
    if not ClientStore then
      return nil
    end
    local ok, state = pcall(ClientStore.getState, ClientStore)
    if ok and type(state) == "table" then
      return state
    end
    return nil
  end
  local function readInventory()
    local state = getStoreState()
    if not state then
      return nil
    end
    local observed = nil
    if type(state.Inventory) == "table" and state.Inventory.observedPlayer == LocalPlayer then
      observed = state.Inventory.observedInventory
    end
    local inv = type(observed) == "table" and observed.inventory or nil
    if type(inv) ~= "table" and InventoryUtil and type(InventoryUtil.getInventory) == "function" then
      local okInv, res = pcall(InventoryUtil.getInventory, LocalPlayer)
      if okInv and type(res) == "table" then
        inv = res
      end
    end
    if type(inv) ~= "table" then
      return nil
    end
    return inv
  end
  local function handItemType()
    local inv = readInventory()
    if type(inv) == "table" and type(inv.hand) == "table" and type(inv.hand.itemType) == "string" then
      return inv.hand.itemType
    end
    if type(SwordController.getHandItem) == "function" then
      local ok, hand = pcall(SwordController.getHandItem, SwordController)
      if ok and type(hand) == "table" and type(hand.itemType) == "string" then
        return hand.itemType
      end
    end
    return nil
  end
  local function hasItem(itemType)
    local inv = readInventory()
    if type(inv) ~= "table" then
      return false
    end
    if type(inv.hand) == "table" and inv.hand.itemType == itemType then
      return true
    end
    if type(inv.items) == "table" then
      for _, item in pairs(inv.items) do
        if type(item) == "table" and item.itemType == itemType then
          local amount = tonumber(item.amount)
          if amount == nil or amount > 0 then
            return true
          end
        end
      end
    end
    return false
  end
  local function localTeamId()
    local state = getStoreState()
    if state and type(state.Game) == "table" and type(state.Game.myTeam) == "table" and state.Game.myTeam.id ~= nil then
      return state.Game.myTeam.id
    end
    return LocalPlayer:GetAttribute("Team")
  end
  local function sameTeam(player)
    if player == LocalPlayer then
      return true
    end
    local mine = localTeamId()
    local theirs = player:GetAttribute("Team")
    return mine ~= nil and theirs ~= nil and mine == theirs
  end
  local function getCharacter()
    return LocalPlayer.Character
  end
  local function getRootPos()
    local c = LocalPlayer.Character
    if not c then
      return nil
    end
    local root = c.PrimaryPart or c:FindFirstChild("HumanoidRootPart")
    return root and root.Position or nil
  end
  local function isAlive()
    local c = LocalPlayer.Character
    if not c then
      return false
    end
    local h = c:FindFirstChildOfClass("Humanoid")
    return h ~= nil and h.Health > 0 and (c.PrimaryPart ~= nil or c:FindFirstChild("HumanoidRootPart") ~= nil)
  end
  local function matchRunning()
    local mc = Knit.Controllers and Knit.Controllers.MatchController
    if mc and type(mc.getMatchState) == "function" then
      local ok, state = pcall(mc.getMatchState, mc)
      return ok and state == RUNNING_STATE
    end
    return false
  end
  local function modelPos(model)
    if not model then
      return nil
    end
    if model:IsA("BasePart") then
      return model.Position
    end
    if model:IsA("Model") then
      local p = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Root")
      if p then
        return p.Position
      end
      local ok, cf = pcall(model.GetPivot, model)
      if ok and cf then
        return cf.Position
      end
    end
    return nil
  end
  local function partOf(inst)
    if not inst then
      return nil
    end
    if inst:IsA("BasePart") then
      return inst
    end
    if inst:IsA("Model") then
      return inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart")
    end
    return inst:FindFirstChildWhichIsA("BasePart")
  end
  local function hasLos(fromPos, target)
    local targetPos = modelPos(target)
    if not fromPos or not targetPos then
      return false
    end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local filter = {LocalPlayer.Character}
    if target then
      filter[#filter + 1] = target
    end
    params.FilterDescendantsInstances = filter
    local dir = targetPos - fromPos
    if dir.Magnitude < 0.01 then
      return true
    end
    local hit = Workspace:Raycast(fromPos, dir, params)
    return hit == nil
  end
  local function isEnemyPlayer(player)
    if not player or player == LocalPlayer then
      return false
    end
    if sameTeam(player) then
      return false
    end
    local c = player.Character
    if not c then
      return false
    end
    local h = c:FindFirstChildOfClass("Humanoid")
    return h ~= nil and h.Health > 0
  end
  local function findNearestEnemy(maxDist, refPos, needLos, frontDot)
    local pos = refPos or getRootPos()
    if not pos then
      return nil
    end
    local losFrom = getRootPos() or pos
    local cam = Workspace.CurrentCamera
    local look = cam and cam.CFrame.LookVector or nil
    local best, bestDist, bestPos, bestModel
    for _, player in ipairs(Players:GetPlayers()) do
      if isEnemyPlayer(player) then
        local model = player.Character
        local ep = modelPos(model)
        if ep then
          local dist = (ep - pos).Magnitude
          if dist <= maxDist then
            local ok = true
            if frontDot and look then
              local dir = ep - pos
              if dir.Magnitude > 0.01 and look:Dot(dir.Unit) < frontDot then
                ok = false
              end
            end
            if ok and needLos and not hasLos(losFrom, model) then
              ok = false
            end
            if ok and (not best or dist < bestDist) then
              best, bestDist, bestPos, bestModel = player, dist, ep, model
            end
          end
        end
      end
    end
    return bestPos, best, bestModel, bestDist
  end
  local function nearestTagged(tag, maxDist, filter)
    local pos = getRootPos()
    if not pos then
      return nil
    end
    local best, bestDist, bestPart
    for _, inst in ipairs(CollectionService:GetTagged(tag)) do
      if inst and inst.Parent then
        local part = partOf(inst)
        if part then
          local d = (part.Position - pos).Magnitude
          if d <= maxDist and (not filter or filter(inst, part, d)) and (not best or d < bestDist) then
            best, bestDist, bestPart = inst, d, part
          end
        end
      end
    end
    return best, bestDist, bestPart
  end
  local throttle = setmetatable({}, {__mode = "k"})
  local function allow(key, interval)
    local now = os.clock()
    local t = throttle[key]
    if t and now - t < interval then
      return false
    end
    throttle[key] = now
    return true
  end
  local alive = true
  local enabled = false
  local generation = 0
  local activeKit = ""
  local lastError = nil
  local errorCount = 0
  local consecutiveErrors = 0
  local actionText = ""
  local actionAt = 0
  local nextStepAt = 0
  local nextUiAt = 0
  local gui = nil
  local button = nil
  local stroke = nil
  local statusLabel = nil
  local connections = {}
  local emberReleaseAt = nil
  local summonerFinish = false
  local summonerFinishAt = 0
  local sorcererPending = nil
  local voidDragonExitAt = nil
  local minerHoldPart = nil
  local minerHoldAt = 0
  local function resetRuntime()
    emberReleaseAt = nil
    summonerFinish = false
    summonerFinishAt = 0
    sorcererPending = nil
    voidDragonExitAt = nil
    minerHoldPart = nil
    minerHoldAt = 0
    table.clear(throttle)
  end
  local function markAction(text)
    actionText = text
    actionAt = os.clock()
  end
  local function getAbility(id)
    if type(id) ~= "string" or id == "" then
      return nil
    end
    local ac = getAbilityController()
    if not ac or type(ac.getEnabledAbility) ~= "function" then
      return nil
    end
    local ok, res = pcall(ac.getEnabledAbility, ac, id)
    if ok then
      return res
    end
    return nil
  end
  local function canUseAbility(id)
    if type(id) ~= "string" or id == "" then
      return false
    end
    local ac = getAbilityController()
    if not ac or type(ac.canUseAbility) ~= "function" then
      return false
    end
    local ok, res = pcall(ac.canUseAbility, ac, id, {showButtonHint = false, disableBlockedAbilityAlert = true})
    return ok and res == true
  end
  local function useAbility(id, extraData, requireEnabled, inputObj)
    if requireEnabled and getAbility(id) == nil then
      return false
    end
    if not canUseAbility(id) then
      return false
    end
    local ac = getAbilityController()
    if not ac or type(ac.useAbility) ~= "function" then
      return false
    end
    local input = inputObj or newproxy(true)
    local ok = pcall(ac.useAbility, ac, id, input, extraData)
    if ok then
      markAction(id)
    end
    return ok
  end
  local promptStub = {Destroy = function() end, InputHoldEnd = function() end}
  local function findPrompt(registry, tag, target)
    local list = registry.proximityPrompts and registry.proximityPrompts[tag]
    if type(list) == "table" then
      for _, prompt in ipairs(list) do
        if prompt and prompt.Parent then
          if prompt.Parent == target or (target and prompt:IsDescendantOf(target)) then
            return prompt
          end
        end
      end
    end
    return nil
  end
  local function invokeInteraction(tag, target)
    local registry = Knit.Controllers and Knit.Controllers.InteractionRegistryController
    if not registry or not target then
      return false
    end
    local okDef, def = pcall(registry.getInteractionDefinition, registry, tag)
    if not okDef or type(def) ~= "table" or type(def.onInteracted) ~= "function" then
      return false
    end
    local prompt = findPrompt(registry, tag, target) or promptStub
    local ok = pcall(def.onInteracted, LocalPlayer, target, prompt)
    if ok and def.removePromptOnInteract and type(registry.removePrompt) == "function" then
      pcall(registry.removePrompt, registry, target, tag)
    end
    if ok then
      markAction(tag)
    end
    return ok
  end
  local function currentKit()
    local attr = LocalPlayer:GetAttribute("PlayingAsKits")
    if type(attr) == "string" and attr ~= "" and attr ~= "none" then
      return attr
    end
    local kc = Knit.Controllers and Knit.Controllers.KitController
    if kc then
      if type(kc.getPrimaryActiveKit) == "function" then
        local ok, res = pcall(kc.getPrimaryActiveKit, kc, LocalPlayer)
        if ok and type(res) == "string" and res ~= "" and res ~= "none" then
          return res
        end
      end
      if type(kc.getActiveKits) == "function" then
        local ok, res = pcall(kc.getActiveKits, kc, LocalPlayer)
        if ok and type(res) == "table" then
          for _, value in ipairs(res) do
            if type(value) == "string" and value ~= "" and value ~= "none" then
              return value
            end
          end
        end
      end
    end
    return ""
  end
  local function getHandData()
    if type(SwordController.getHandItem) == "function" then
      local ok, hand = pcall(SwordController.getHandItem, SwordController)
      if ok and type(hand) == "table" then
        return hand
      end
    end
    return nil
  end
  local function getChargedMeta(itemType)
    if type(ItemMeta.getItemMeta) ~= "function" or type(itemType) ~= "string" then
      return nil
    end
    local ok, meta = pcall(ItemMeta.getItemMeta, itemType)
    if ok and type(meta) == "table" and type(meta.sword) == "table" and type(meta.sword.chargedAttack) == "table" then
      return meta.sword.chargedAttack
    end
    return nil
  end
  local function releaseEmber(charge, hand, itemType)
    local tool = type(hand) == "table" and hand.tool or nil
    local okStop, elapsed = pcall(charge.stopCharging, charge, itemType)
    if not okStop or type(elapsed) ~= "number" then
      return
    end
    if type(SwordController.getSwordSwingDisabled) == "function" then
      local okDis, disabled = pcall(SwordController.getSwordSwingDisabled, SwordController)
      if okDis and disabled then
        return
      end
    end
    local charged = getChargedMeta(tool and tool.Name or itemType)
    local minCharge = 0
    if charged then
      local maxSec = tonumber(charged.maxChargeTimeSec) or 0
      local minSec = tonumber(charged.minChargeTimeSec) or 0
      minCharge = minSec
      if ClientSyncEvents and ClientSyncEvents.SwordChargeTimeModifierCheck then
        local okMod, mod = pcall(function()
          return ClientSyncEvents.SwordChargeTimeModifierCheck:fire(maxSec, minSec)
        end)
        if okMod and type(mod) == "table" then
          minCharge = tonumber(mod.minChargeTime) or minCharge
        end
      end
    end
    local skipSwing = tool ~= nil and charged ~= nil and charged.skipSwingDamage == true and minCharge < elapsed
    if not skipSwing and type(SwordController.swingSwordAtMouse) == "function" then
      pcall(SwordController.swingSwordAtMouse, SwordController, elapsed)
    end
    if SharedSyncEvents and SharedSyncEvents.SwordChargedSwing then
      pcall(function()
        SharedSyncEvents.SwordChargedSwing:fire(LocalPlayer, tool, {chargeTime = elapsed})
      end)
    end
    markAction("infernal_saber")
  end
  local function resetEmber()
    if handItemType() ~= "infernal_saber" then
      emberReleaseAt = nil
      return
    end
    local charge = Knit.Controllers and Knit.Controllers.SwordChargeController
    if not charge or type(charge.startCharging) ~= "function" or type(charge.stopCharging) ~= "function" then
      emberReleaseAt = nil
      return
    end
    local pos = getRootPos()
    if not pos then
      emberReleaseAt = nil
      return
    end
    if emberReleaseAt then
      if os.clock() >= emberReleaseAt then
        emberReleaseAt = nil
        local hand = getHandData()
        local itemType = type(hand) == "table" and hand.itemType or handItemType()
        if type(itemType) == "string" then
          releaseEmber(charge, hand, itemType)
        end
      end
      return
    end
    local enemyPos = findNearestEnemy(11, pos, true, 0.45)
    if not enemyPos then
      return
    end
    local charging = false
    if type(charge.isWeaponCharging) == "function" then
      local okChk, res = pcall(charge.isWeaponCharging, charge, "infernal_saber")
      charging = okChk and res == true
    end
    if charging then
      return
    end
    if type(SwordController.getSwordSwingDisabled) == "function" then
      local okDis, disabled = pcall(SwordController.getSwordSwingDisabled, SwordController)
      if okDis and disabled then
        return
      end
    end
    if not allow("ember", 1.2) then
      return
    end
    local okStart = pcall(charge.startCharging, charge, "infernal_saber")
    if okStart then
      local okChk, isCharging = pcall(charge.isWeaponCharging, charge, "infernal_saber")
      if okChk and isCharging then
        emberReleaseAt = os.clock() + 1.05
      end
    end
  end
  local function hDragonSlayer()
    local ctrl = Knit.Controllers and Knit.Controllers.DragonSlayerController
    if not ctrl or type(ctrl.hasEligiblePunchTarget) ~= "function" then
      return
    end
    if getAbility("dragon_slayer_punch") == nil then
      return
    end
    local ok, eligible = pcall(ctrl.hasEligiblePunchTarget, ctrl)
    if ok and eligible then
      useAbility("dragon_slayer_punch", nil, true)
    end
  end
  local function hNecromancer()
    local pos = getRootPos()
    if not pos then
      return
    end
    for _, grave in ipairs(CollectionService:GetTagged("Gravestone")) do
      if grave and grave.Parent and grave:IsA("Model") then
        local gp = modelPos(grave)
        if gp and (gp - pos).Magnitude <= 12 then
          local secret = grave:GetAttribute("GravestoneSecret")
          local gpos = grave:GetAttribute("GravestonePosition")
          local uid = grave:GetAttribute("GravestonePlayerUserId")
          local armor = grave:GetAttribute("ArmorType")
          local sword = grave:GetAttribute("SwordType")
          if secret ~= nil and gpos ~= nil and uid ~= nil and armor ~= nil and sword ~= nil then
            if allow(grave, 1.5) then
              local r = remote("ActivateGravestone")
              if r then
                local payload = {
                  secret = secret,
                  position = gpos,
                  skeletonData = {
                    associatedPlayerUserId = uid,
                    armorType = armor,
                    weaponType = sword,
                    bowType = grave:GetAttribute("BowType")
                  }
                }
                local ok, res = pcall(function()
                  return r:CallServer(payload)
                end)
                if ok and (res == true or (type(res) == "table" and res.success == true)) then
                  markAction("ActivateGravestone")
                end
              end
            end
          end
        end
      end
    end
  end
  local function hBattery()
    local ctrl = Knit.Controllers and Knit.Controllers.BatteryEffectsController
    if not ctrl or type(ctrl.liveBatteries) ~= "table" then
      return
    end
    local pos = getRootPos()
    if not pos then
      return
    end
    local now = Workspace:GetServerTimeNow()
    for id, info in pairs(ctrl.liveBatteries) do
      if type(info) == "table" and type(info.position) == "Vector3" then
        local detail = info
        if type(ctrl.getBatteryInfo) == "function" then
          local ok, res = pcall(ctrl.getBatteryInfo, ctrl, id)
          if ok and type(res) == "table" then
            detail = res
          end
        end
        if detail.activateTime ~= nil and detail.activateTime <= now and (detail.consumeTime or 0) + 0.1 < now then
          if (detail.position - pos).Magnitude <= 10 and allow("battery_" .. tostring(id), 0.2) then
            detail.consumeTime = now
            local r = remote("ConsumeBattery")
            if r then
              local ok = pcall(function()
                r:SendToServer({batteryId = id})
              end)
              if ok then
                markAction("ConsumeBattery")
              end
            end
          end
        end
      end
    end
  end
  local function hBeekeeper()
    if handItemType() ~= "bee_net" then
      return
    end
    local ctrl = Knit.Controllers and Knit.Controllers.BeeNetController
    if not ctrl or type(ctrl.trigger) ~= "function" then
      return
    end
    local bee = nearestTagged("bee", 10)
    if not bee then
      return
    end
    if not allow(bee, 0.4) then
      return
    end
    local ok = pcall(ctrl.trigger, ctrl, LocalPlayer, bee)
    if ok then
      markAction("PickUpBee")
    end
  end
  local function hBigman()
    local orb = nearestTagged("treeOrb", 12)
    if not orb then
      return
    end
    if not allow(orb, 0.5) then
      return
    end
    invokeInteraction("treeOrb", orb)
  end
  local function hBlockKicker()
    local pos = getRootPos()
    if not pos then
      return
    end
    local targetPos = findNearestEnemy(14, pos, true, 0.35)
    if not targetPos then
      return
    end
    local ctrl = Knit.Controllers and Knit.Controllers.BlockKickerKitController
    local blocks = ctrl and type(ctrl.blocks) == "table" and ctrl.blocks[LocalPlayer] or nil
    local count = type(blocks) == "table" and #blocks or 0
    if count > 0 then
      if allow("block_kick", 0.45) then
        useAbility("BLOCK_KICK", nil, false)
      end
    else
      if (targetPos - pos).Magnitude <= 9 and allow("block_stomp", 0.8) then
        useAbility("BLOCK_STOMP", nil, false)
      end
    end
  end
  local function hCat()
    local pos = getRootPos()
    if not pos then
      return
    end
    local targetPos = findNearestEnemy(14, pos, true, 0.4)
    if not targetPos then
      return
    end
    if getAbility("CAT_POUNCE") == nil then
      return
    end
    if allow("cat", 0.35) then
      useAbility("CAT_POUNCE", nil, true)
    end
  end
  local function hDavey()
    local hand = handItemType()
    if hand ~= "tnt" and hand ~= "siege_tnt" then
      return
    end
    local ctrl = Knit.Controllers and Knit.Controllers.CannonController
    local handCtrl = Knit.Controllers and Knit.Controllers.CannonHandController
    if not ctrl or not handCtrl or type(ctrl.getCannons) ~= "function" or type(handCtrl.fireCannon) ~= "function" then
      return
    end
    local pos = getRootPos()
    if not pos then
      return
    end
    local targetPos = findNearestEnemy(32, pos, true, 0.35)
    if not targetPos then
      return
    end
    local okC, cannons = pcall(ctrl.getCannons, ctrl)
    if not okC or type(cannons) ~= "table" then
      return
    end
    for _, cannon in ipairs(cannons) do
      local cpart = nil
      if cannon and cannon.Parent then
        if cannon:IsA("BasePart") then
          cpart = cannon
        elseif cannon:IsA("Model") then
          cpart = cannon.PrimaryPart
        end
      end
      if cpart and (cpart.Position - pos).Magnitude <= 10 and (cpart.Position - targetPos).Magnitude <= 36 then
        if allow("davey_fire", 1.2) then
          local ok = pcall(handCtrl.fireCannon, handCtrl, cpart)
          if ok then
            markAction("FireCannon")
          end
        end
        break
      end
    end
  end
  local function hFarmer()
    if not Engine or type(Engine.getBlockPosition) ~= "function" then
      return
    end
    local _, _, part = nearestTagged("HarvestableCrop", 6)
    if not part then
      return
    end
    local placedBy = part:GetAttribute("PlacedByUserId")
    if placedBy and placedBy ~= 0 then
      local owner = Players:GetPlayerByUserId(placedBy)
      if owner and not sameTeam(owner) then
        return
      end
    end
    if not hasLos(getRootPos(), part) then
      return
    end
    if not allow(part, 0.45) then
      return
    end
    local okPos, blockPos = pcall(Engine.getBlockPosition, Engine, part.Position)
    if not okPos or blockPos == nil then
      return
    end
    local r = remote("CropHarvest")
    if r then
      local ok = pcall(function()
        return r:CallServer({position = blockPos})
      end)
      if ok then
        markAction("CropHarvest")
      end
    end
  end
  local function hHannah()
    local registry = Knit.Controllers and Knit.Controllers.InteractionRegistryController
    if not registry then
      return
    end
    local maxDist = 10
    local okDef, def = pcall(registry.getInteractionDefinition, registry, "HannahExecuteInteraction")
    if okDef and type(def) == "table" then
      local v = tonumber(def.maxActivationDistance)
      if v and v > 0 then
        maxDist = math.min(v, 16)
      end
    end
    local target = nearestTagged("HannahExecuteInteraction", maxDist, function(inst)
      return inst:IsA("Model")
    end)
    if not target then
      return
    end
    if not allow(target, 0.6) then
      return
    end
    invokeInteraction("HannahExecuteInteraction", target)
  end
  local function hJailor()
    local ctrl = Knit.Controllers and Knit.Controllers.JailorController
    if not ctrl or type(ctrl.collectEntity) ~= "function" then
      return
    end
    local soul = nearestTagged("jailor_soul", 10)
    if not soul then
      return
    end
    if not allow(soul, 0.5) then
      return
    end
    local ok = pcall(ctrl.collectEntity, ctrl, LocalPlayer, soul, "JailorSoul")
    if ok then
      markAction("JailorSoul")
    end
  end
  local function hGrim()
    local c = getCharacter()
    if not c then
      return
    end
    if c:GetAttribute("GrimReaperChannel") == true then
      return
    end
    local h = c:FindFirstChildOfClass("Humanoid")
    if not h or h.Health > h.MaxHealth * 0.25 then
      return
    end
    local soul = nearestTagged("GrimSoul", 20, function(inst)
      return inst:IsA("Model")
    end)
    if not soul then
      return
    end
    if not allow(soul, 0.5) then
      return
    end
    invokeInteraction("GrimSoul", soul)
  end
  local function hMelody()
    if handItemType() ~= "guitar" then
      return
    end
    if getAbility("melody_heal") == nil then
      return
    end
    if not allow("melody", 0.9) then
      return
    end
    local pos = getRootPos()
    if not pos then
      return
    end
    local found = false
    for _, player in ipairs(Players:GetPlayers()) do
      if player ~= LocalPlayer and sameTeam(player) then
        local mc = player.Character
        local mh = mc and mc:FindFirstChildOfClass("Humanoid")
        local mp = mc and modelPos(mc)
        if mh and mp and mh.Health > 0 and mh.Health < mh.MaxHealth * 0.8 and (mp - pos).Magnitude <= 24 then
          found = true
          break
        end
      end
    end
    if found then
      useAbility("melody_heal", nil, true)
    end
  end
  local function hMetalDetector()
    local model = nearestTagged("hidden-metal-prompt", 8, function(inst)
      return inst:GetAttribute("Id") ~= nil
    end)
    if not model then
      return
    end
    if not allow(model, 1.2) then
      return
    end
    invokeInteraction("hidden-metal-prompt", model)
  end
  local function hMiner()
    local pos = getRootPos()
    if not pos then
      minerHoldPart = nil
      minerHoldAt = 0
      return
    end
    local team = localTeamId()
    local bestPart, bestDist = nil, nil
    for _, part in ipairs(CollectionService:GetTagged("MinerInteraction")) do
      if part and part.Parent and part:IsA("BasePart") then
        local model = part.Parent
        if model:IsA("Model") and part:IsDescendantOf(model) and model:GetAttribute("PetrifyId") ~= nil then
          local pteam = part:GetAttribute("Team")
          if team == nil or pteam == nil or pteam ~= team then
            local d = (part.Position - pos).Magnitude
            if d <= 6 and (not bestDist or d < bestDist) then
              bestPart, bestDist = part, d
            end
          end
        end
      end
    end
    if not bestPart then
      minerHoldPart = nil
      minerHoldAt = 0
      return
    end
    local now = os.clock()
    if minerHoldPart ~= bestPart then
      minerHoldPart = bestPart
      minerHoldAt = now
      return
    end
    if now - minerHoldAt < 2.5 then
      return
    end
    if allow(bestPart, 2.6) then
      invokeInteraction("MinerInteraction", bestPart)
      minerHoldAt = now
    end
  end
  local function hPinata()
    if not hasItem("candy") then
      return
    end
    local target = nil
    local wanted = tostring(LocalPlayer.Name) .. ":pinata"
    for _, inst in ipairs(Workspace:GetChildren()) do
      if inst.Name == wanted then
        target = inst
        break
      end
    end
    if not target then
      return
    end
    local pos = getRootPos()
    local tp = modelPos(target)
    if not pos or not tp or (tp - pos).Magnitude > 6 then
      return
    end
    if not allow(target, 1.0) then
      return
    end
    local r = remote("DepositCoins")
    if r then
      local ok = pcall(function()
        return r:CallServer(target)
      end)
      if ok then
        markAction("DepositCoins")
      end
    end
  end
  local function hSpirit()
    local soul = nearestTagged("EvelynnSoul", 20, function(inst)
      return inst:IsA("Model")
    end)
    if not soul then
      return
    end
    if not allow(soul, 0.5) then
      return
    end
    invokeInteraction("EvelynnSoul", soul)
  end
  local function hStarCollector()
    local star = nearestTagged("stars", 5)
    if not star then
      return
    end
    if not allow(star, 0.25) then
      return
    end
    if not invokeInteraction("stars_ProximityPrompt", star) then
      local ctrl = Knit.Controllers and Knit.Controllers.StarCollectorController
      if ctrl and type(ctrl.collectEntity) == "function" then
        local ok = pcall(ctrl.collectEntity, ctrl, LocalPlayer, star, star.Name)
        if ok then
          markAction("stars")
        end
      end
    end
  end
  local function hSummoner()
    local pos = getRootPos()
    if not pos then
      return
    end
    local hand = handItemType()
    local clawCtrl = Knit.Controllers and Knit.Controllers.SummonerClawHandController
    if clawCtrl and hand and string.sub(hand, 1, 13) == "summoner_claw" then
      local targetPos = findNearestEnemy(10, pos, true, 0.45)
      if targetPos and type(clawCtrl.attack) == "function" and allow("summoner_claw", 0.55) then
        local ok = pcall(clawCtrl.attack, clawCtrl, hand)
        if ok then
          markAction("SummonerClaw")
        end
      end
    end
    local ctrl = Knit.Controllers and (Knit.Controllers.SummonerKitController or Knit.Controllers.SummonerController)
    if not ctrl then
      return
    end
    local casting = false
    if type(ctrl.isPlayerCastingSpell) == "function" then
      local ok, res = pcall(ctrl.isPlayerCastingSpell, ctrl, LocalPlayer)
      casting = ok and res == true
    end
    if summonerFinish then
      if os.clock() - summonerFinishAt > 6 then
        summonerFinish = false
      elseif getAbility("summoner_finish_charging") ~= nil then
        if allow("summoner_finish", 0.4) then
          if useAbility("summoner_finish_charging", nil, true) then
            summonerFinish = false
          end
        end
      elseif not casting and os.clock() - summonerFinishAt > 1 then
        summonerFinish = false
      end
      return
    end
    if casting then
      return
    end
    if type(ctrl.enableTargeting) == "function" and ctrl.targetIndicator == nil then
      if type(ctrl.canActivateTargeting) == "function" then
        local ok, can = pcall(ctrl.canActivateTargeting, ctrl)
        if ok and can then
          pcall(ctrl.enableTargeting, ctrl)
        end
      end
      return
    end
    if ctrl.awaitingSummonStart == true then
      return
    end
    local targetPos = findNearestEnemy(24, pos, true, nil)
    if not targetPos then
      return
    end
    if not allow("summoner_start", 0.8) then
      return
    end
    if useAbility("summoner_start_charging", {targetPosition = targetPos}, false) then
      summonerFinish = true
      summonerFinishAt = os.clock()
    end
  end
  local function hVoidDragon()
    local ctrl = Knit.Controllers and Knit.Controllers.VoidDragonController
    if not ctrl then
      return
    end
    local pos = getRootPos()
    if not pos then
      return
    end
    if ctrl.inDragonForm then
      local targetPos = findNearestEnemy(24, pos, true, 0.15)
      if targetPos then
        voidDragonExitAt = nil
        local readyAt = tonumber(ctrl.breathReadyTime) or 0
        if time() >= readyAt and allow("dragon_breath", 1.0) then
          local r = remote("DragonBreath")
          if r then
            local ok = pcall(function()
              r:SendToServer({player = LocalPlayer, targetPoint = targetPos})
            end)
            if ok then
              ctrl.breathReadyTime = time() + 1
              markAction("DragonBreath")
            end
          end
        end
      else
        if not voidDragonExitAt then
          voidDragonExitAt = os.clock() + 5
        end
        if os.clock() >= voidDragonExitAt and getAbility("END_DRAGON") ~= nil and allow("dragon_exit", 2) then
          if useAbility("END_DRAGON", nil, true) then
            voidDragonExitAt = nil
          end
        end
      end
    else
      voidDragonExitAt = nil
      local targetPos = findNearestEnemy(30, pos, true, 0.1)
      if targetPos and allow("dragon_enter", 4) then
        local r = remote("VoidDragonActive")
        if r then
          local ok, res = pcall(function()
            return r:CallServer()
          end)
          if ok and res == true and type(ctrl.voidDragonActive) == "function" then
            pcall(ctrl.voidDragonActive, ctrl, LocalPlayer)
            markAction("VoidDragonActive")
          end
        end
      end
    end
  end
  local function hWarlock()
    if handItemType() ~= "warlock_staff" then
      return
    end
    if getAbility("WARLOCK_LINK") == nil then
      return
    end
    local pos = getRootPos()
    if not pos then
      return
    end
    local valid = false
    local targetEntity = nil
    if TargetSelector and type(TargetSelector.getTargetEntity) == "function" then
      local ok, res = pcall(TargetSelector.getTargetEntity, TargetSelector)
      if ok then
        targetEntity = res
      end
      if targetEntity then
        local okInst, inst = pcall(function()
          return targetEntity:getInstance()
        end)
        if okInst and inst then
          local ep = modelPos(inst)
          if ep and (ep - pos).Magnitude <= 28 then
            local player = inst:IsA("Model") and Players:GetPlayerFromCharacter(inst) or nil
            if player then
              if isEnemyPlayer(player) then
                valid = true
              elseif sameTeam(player) then
                local h = inst:FindFirstChildOfClass("Humanoid")
                if h and h.Health > 0 and h.Health < h.MaxHealth * 0.7 then
                  valid = true
                end
              end
            else
              valid = true
            end
          end
        end
      end
    else
      local targetPos, enemy = findNearestEnemy(20, pos, true, 0.55)
      if targetPos and enemy then
        valid = true
      end
    end
    if valid and allow("warlock_link", 0.4) then
      useAbility("WARLOCK_LINK", nil, true)
    end
  end
  local function hWizard()
    local hand = handItemType()
    if not hand or (hand ~= "wizard_staff" and hand ~= "wizard_staff_2" and hand ~= "wizard_staff_3") then
      return
    end
    local ability = LocalPlayer:GetAttribute("WizardAbility")
    if ability ~= "LIGHTNING_STRIKE" and ability ~= "LIGHTNING_STORM" and ability ~= "SHOCKWAVE" then
      return
    end
    if getAbility(ability) == nil then
      return
    end
    local pos = getRootPos()
    if not pos then
      return
    end
    local targetPos = findNearestEnemy(28, pos, true, 0.3)
    if not targetPos then
      return
    end
    if not allow("wizard_" .. ability, 0.5) then
      return
    end
    useAbility(ability, {target = targetPos}, true)
  end
  local function hAlchemist()
    local ctrl = Knit.Controllers and Knit.Controllers.AlchemistController
    if not ctrl or type(ctrl.collectEntity) ~= "function" then
      return
    end
    local model = nearestTagged("alchemist_ingedients", 3.5)
    if not model then
      return
    end
    if not allow(model, 0.4) then
      return
    end
    local ok = pcall(ctrl.collectEntity, ctrl, LocalPlayer, model, model.Name)
    if ok then
      markAction("alchemist")
    end
  end
  local function hMage()
    local registry = Knit.Controllers and Knit.Controllers.InteractionRegistryController
    local maxDist = 10
    if registry then
      local okDef, def = pcall(registry.getInteractionDefinition, registry, "ElementTome")
      if okDef and type(def) == "table" then
        local v = tonumber(def.maxActivationDistance)
        if v and v > 0 then
          maxDist = math.min(v, 14)
        end
      end
    end
    local tome = nearestTagged("ElementTome", maxDist, function(inst)
      return inst:GetAttribute("TomeSecret") ~= nil
    end)
    if not tome then
      return
    end
    if not allow(tome, 0.8) then
      return
    end
    invokeInteraction("ElementTome", tome)
  end
  local function hSorcerer()
    local charges = tonumber(LocalPlayer:GetAttribute("SpellCharges")) or 0
    if charges <= 0 then
      sorcererPending = nil
      return
    end
    if sorcererPending then
      if os.clock() - sorcererPending > 8 then
        sorcererPending = nil
      else
        if getAbility("SORCERER_PROJECTILE_FIRE") ~= nil and canUseAbility("SORCERER_PROJECTILE_FIRE") then
          if useAbility("SORCERER_PROJECTILE_FIRE", nil, true) then
            sorcererPending = nil
          end
        end
        return
      end
    end
    local pos = getRootPos()
    if not pos then
      return
    end
    local targetPos = findNearestEnemy(30, pos, true, 0.55)
    if not targetPos then
      return
    end
    if not allow("sorcerer_cast", 1.0) then
      return
    end
    for tier = 1, 10 do
      local id = "SORCERER_EXPLOSION_TIER_" .. tier
      if getAbility(id) ~= nil then
        if canUseAbility(id) and useAbility(id, nil, true) then
          sorcererPending = os.clock()
        end
        return
      end
      if tier == 5 then
        break
      end
    end
  end
  local function hNazar()
    local pos = getRootPos()
    if not pos then
      return
    end
    local targetPos = findNearestEnemy(26, pos, true, 0.1)
    if not targetPos then
      return
    end
    if allow("nazar_enable", 0.5) and canUseAbility("enable_life_force_attack") then
      useAbility("enable_life_force_attack", nil, false)
    end
    local c = getCharacter()
    local h = c and c:FindFirstChildOfClass("Humanoid")
    if h and h.Health < h.MaxHealth and allow("nazar_consume", 0.55) and canUseAbility("consume_life_foce") then
      useAbility("consume_life_foce", nil, false)
    end
  end
  local function hBloodAssassin()
    local state = getStoreState()
    if not state or type(state.Kit) ~= "table" then
      return
    end
    if state.Kit.activeContract ~= nil then
      return
    end
    local list = state.Kit.availableContracts
    if type(list) ~= "table" then
      return
    end
    if not allow("blood_select", 2.0) then
      return
    end
    local pos = getRootPos()
    if not pos then
      return
    end
    local best, bestScore = nil, -1
    for _, contract in pairs(list) do
      if type(contract) == "table" and contract.id ~= nil then
        local target = contract.target
        if typeof(target) == "Instance" and target:IsA("Player") and isEnemyPlayer(target) then
          local tp = modelPos(target.Character)
          if tp and (tp - pos).Magnitude <= 48 then
            local score = (tonumber(contract.difficulty) or 0) * 100 - (tp - pos).Magnitude
            if score > bestScore then
              best, bestScore = contract, score
            end
          end
        end
      end
    end
    if best then
      local r = remote("BloodAssassinSelectContract")
      if r then
        local ok = pcall(function()
          r:SendToServer({contractId = best.id})
        end)
        if ok then
          markAction("BloodAssassinSelectContract")
        end
      end
    end
  end
  local handlers = {
    dragon_slayer = hDragonSlayer,
    ember = resetEmber,
    necromancer = hNecromancer,
    battery = hBattery,
    beekeeper = hBeekeeper,
    bigman = hBigman,
    block_kicker = hBlockKicker,
    cat = hCat,
    davey = hDavey,
    farmer_cletus = hFarmer,
    hannah = hHannah,
    jailor = hJailor,
    grim_reaper = hGrim,
    melody = hMelody,
    metal_detector = hMetalDetector,
    miner = hMiner,
    pinata = hPinata,
    spirit_assassin = hSpirit,
    star_collector = hStarCollector,
    summoner = hSummoner,
    void_dragon = hVoidDragon,
    warlock = hWarlock,
    wizard = hWizard,
    alchemist = hAlchemist,
    mage = hMage,
    sorcerer = hSorcerer,
    nazar = hNazar,
    blood_assassin = hBloodAssassin
  }
  local manualKits = {
    fisherman = "수동 필요(낚시 미니게임)",
    gingerbread_man = "수동(발판 자동)"
  }
  local function updateUi()
    if not button or not statusLabel then
      return
    end
    if not enabled then
      button.Text = "키트 자동 사용 v" .. AURA_VERSION .. " · 꺼짐"
      button.TextColor3 = Color3.fromRGB(178, 184, 196)
      if stroke then
        stroke.Color = Color3.fromRGB(128, 134, 148)
      end
      statusLabel.Text = "AutoKit · 꺼짐"
      return
    end
    button.Text = "키트 자동 사용 v" .. AURA_VERSION .. " · 켜짐"
    button.TextColor3 = Color3.fromRGB(116, 235, 154)
    if stroke then
      stroke.Color = Color3.fromRGB(116, 235, 154)
    end
    local kit = activeKit
    local label
    if kit == "" then
      label = "AutoKit · 대기 중"
    elseif handlers[kit] then
      label = "AutoKit · " .. kit .. " · 동작 중"
    elseif manualKits[kit] then
      label = "AutoKit · " .. kit .. " · " .. manualKits[kit]
    else
      label = "AutoKit · " .. kit .. " · 미지원"
    end
    if actionText ~= "" and os.clock() - actionAt < 1.5 then
      label = label .. " · " .. actionText
    end
    if lastError then
      label = label .. " · 오류 " .. tostring(errorCount)
    end
    statusLabel.Text = label
  end
  local function setEnabled(value)
    if not alive then
      return
    end
    local nextValue = value == true
    if enabled == nextValue then
      updateUi()
      return
    end
    enabled = nextValue
    generation = generation + 1
    consecutiveErrors = 0
    errorCount = 0
    lastError = nil
    actionText = ""
    resetRuntime()
    activeKit = ""
    if enabled then
      activeKit = currentKit()
    end
    updateUi()
    print("[AutoKit] " .. (enabled and "ON" or "OFF"))
  end
  local function createUi()
    gui, button, stroke = createFeatureBadge("autoKit", "AutoKitBadge", "키트 자동 사용", 160, 140)
    statusLabel = Instance.new("TextLabel")
    statusLabel.Name = "AutoKitStatus"
    statusLabel.Visible = false
    statusLabel.Parent = gui
  end
  local function runStep()
    if not isAlive() or not matchRunning() then
      return
    end
    local kit = currentKit()
    if kit ~= activeKit then
      activeKit = kit
      resetRuntime()
      updateUi()
    end
    local handler = handlers[kit]
    if not handler then
      return
    end
    handler()
  end
  local function destroy()
    if not alive then
      return
    end
    alive = false
    enabled = false
    for _, connection in ipairs(connections) do
      pcall(function()
        connection:Disconnect()
      end)
    end
    table.clear(connections)
    table.clear(throttle)
    if gui then
      gui:Destroy()
      gui = nil
      button = nil
      stroke = nil
      statusLabel = nil
    end
  end
  createUi()
  connections[#connections + 1] = RunService.Heartbeat:Connect(function()
    if not alive or not enabled then
      return
    end
    local now = os.clock()
    if now < nextStepAt then
      return
    end
    nextStepAt = now + 0.08
    local ok, err = pcall(runStep)
    if ok then
      consecutiveErrors = 0
    else
      errorCount = errorCount + 1
      consecutiveErrors = consecutiveErrors + 1
      lastError = tostring(err)
      if consecutiveErrors == 1 then
        warn("[AutoKit] " .. lastError)
      end
      if consecutiveErrors >= 5 then
        setEnabled(false)
        if statusLabel then
          statusLabel.Text = "AutoKit · 오류로 중지"
        end
        return
      end
    end
    if now >= nextUiAt then
      nextUiAt = now + 0.3
      updateUi()
    end
  end)
  local handlerCount = 0
  for _ in pairs(handlers) do
    handlerCount = handlerCount + 1
  end
  local api = {version = AURA_VERSION, gui = gui}
  api.setEnabled = setEnabled
  api.isEnabled = function()
    return enabled
  end
  api.getStatus = function()
    return {
      enabled = enabled,
      kit = activeKit,
      supported = handlers[activeKit] ~= nil,
      manual = manualKits[activeKit] ~= nil,
      errors = errorCount,
      lastError = lastError,
      handlers = handlerCount,
      manualKits = 2
    }
  end
  api.destroy = destroy
  updateUi()
  return api
end


local function setupBedPlates()
	local Engine = require(ReplicatedStorage.rbxts_include.node_modules["@easy-games"]["block-engine"].out).BlockEngine
	local store = Engine:getStore()
	local gui, button, stroke = createFeatureBadge("bedPlates", "BedPlates", "침대 방어 표시", 236, 144)
	gui.DisplayOrder = 9999
	local folder = Instance.new("Folder")
	folder.Name = "Plates"
	folder.Parent = gui
	local alive, enabled = true, false
	local entries, connections, imageCache = {}, {}, {}
	local nextRefresh, errors, lastError = 0, 0, nil
	local sides = {}
	for _, normal in ipairs(Enum.NormalId:GetEnumItems()) do
		if normal.Name ~= "Bottom" then sides[#sides + 1] = Vector3.FromNormalId(normal) end
	end
	local materialNames = {
		wood = "나무", wood_plank_oak = "나무", stone = "돌", stone_brick = "돌벽돌",
		obsidian = "흑요석", ceramic = "도자기", blastproof_ceramic = "폭발 방지",
		snow = "눈", snow_pile = "눈", unbreakable = "파괴 불가",
	}
	local function clear()
		for bed, entry in pairs(entries) do
			entry.plate:Destroy()
			entries[bed] = nil
		end
	end
	local function enemy(bed, team)
		local owner = bed:GetAttribute("TeamId")
		return team ~= nil and owner ~= nil and tostring(owner) ~= tostring(team) and bed:IsDescendantOf(Workspace)
	end
	local function materials(bed, cells)
		local found = {}
		for _, rootCell in ipairs(cells) do
			for _, side in ipairs(sides) do
				for layer = 1, 20 do
					local cell = rootCell + side * layer
					local block = store:getBlockAt(cell)
					if not block or not block.Parent then break end
					if block ~= bed and block.Name ~= "bed" then
						if block:GetAttribute("NoBreak") or not Engine:isBlockBreakable({blockPosition = cell}, LocalPlayer) then
							found.unbreakable = true
							break
						end
						found[block.Name] = true
					end
				end
			end
		end
		local result = {}
		for name in pairs(found) do result[#result + 1] = name end
		table.sort(result)
		return result
	end
	local function imageFor(name)
		if imageCache[name] ~= nil then return imageCache[name] end
		local ok, meta = pcall(ItemMeta.getItemMeta, name)
		local image = ok and type(meta) == "table" and meta.image or ""
		if type(image) == "number" then image = "rbxassetid://" .. image end
		if type(image) ~= "string" then image = "" end
		imageCache[name] = image
		return image
	end
	local function refresh(bed)
		local handler = Engine:getHandlerRegistry():getHandler(bed.Name)
		local cells = handler and handler:getContainedPositions(bed) or {Engine:getBlockPosition(bed.Position)}
		local center = Vector3.zero
		for _, cell in ipairs(cells) do center = center + Engine:getWorldPosition(cell) end
		center = #cells > 0 and center / #cells or bed.Position
		local entry = entries[bed]
		if not entry then
			local plate = Instance.new("BillboardGui")
			plate.Name = "BedPlate"
			plate.Adornee = bed
			plate.AlwaysOnTop = true
			plate.Size = UDim2.fromOffset(44, 42)
			plate.Parent = folder
			local frame = Instance.new("Frame")
			frame.Name = "Materials"
			frame.Size = UDim2.fromScale(1, 1)
			frame.BackgroundColor3 = Color3.fromRGB(20, 23, 30)
			frame.BackgroundTransparency = 0.2
			frame.BorderSizePixel = 0
			frame.Parent = plate
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, 6)
			corner.Parent = frame
			local list = Instance.new("UIListLayout")
			list.FillDirection = Enum.FillDirection.Horizontal
			list.HorizontalAlignment = Enum.HorizontalAlignment.Center
			list.VerticalAlignment = Enum.VerticalAlignment.Center
			list.SortOrder = Enum.SortOrder.LayoutOrder
			list.Padding = UDim.new(0, 4)
			list.Parent = frame
			entry = {plate = plate, frame = frame, tiles = {}, count = 0}
			entries[bed] = entry
		end
		entry.plate.StudsOffsetWorldSpace = center - bed.Position + Vector3.new(0, 3, 0)
		local names = materials(bed, cells)
		local signature = table.concat(names, "|")
		if signature == entry.signature then return end
		for _, tile in ipairs(entry.tiles) do tile:Destroy() end
		entry.tiles = {}
		for index, name in ipairs(#names > 0 and names or {"exposed"}) do
			local image = imageFor(name)
			local tile = Instance.new(image ~= "" and "ImageLabel" or "TextLabel")
			tile.Name = name
			tile.Size = UDim2.fromOffset(32, 32)
			tile.LayoutOrder = index
			tile.BackgroundTransparency = 1
			if image ~= "" then
				tile.Image = image
			else
				tile.Text = name == "exposed" and "노출" or materialNames[name] or (name:find("wool", 1, true) and "양털" or "블록")
				tile.Font = Enum.Font.GothamBold
				tile.TextSize = 11
				tile.TextColor3 = Color3.fromRGB(235, 238, 247)
				tile.TextWrapped = true
			end
			tile.Parent = entry.frame
			entry.tiles[#entry.tiles + 1] = tile
		end
		entry.signature, entry.count = signature, #names
		entry.plate.Size = UDim2.fromOffset(math.max(44, #entry.tiles * 36 + 8), 42)
	end
	local function sync()
		local team = LocalPlayer:GetAttribute("Team")
		for bed, entry in pairs(entries) do
			if not enemy(bed, team) then entry.plate:Destroy() entries[bed] = nil end
		end
		for _, bed in ipairs(CollectionService:GetTagged("bed")) do
			if enemy(bed, team) then refresh(bed) end
		end
	end
	local function setEnabled(value)
		if not alive then return end
		enabled = value == true
		nextRefresh = 0
		if not enabled then clear() end
		button.Text = "침대 방어 표시 · " .. (enabled and "켜짐" or "꺼짐")
		local color = enabled and Color3.fromRGB(116, 235, 154) or Color3.fromRGB(178, 184, 196)
		button.TextColor3, stroke.Color = color, color
	end
	connections[#connections + 1] = LocalPlayer:GetAttributeChangedSignal("Team"):Connect(function()
		clear()
		nextRefresh = 0
	end)
	connections[#connections + 1] = CollectionService:GetInstanceAddedSignal("bed"):Connect(function() nextRefresh = 0 end)
	connections[#connections + 1] = CollectionService:GetInstanceRemovedSignal("bed"):Connect(function(bed)
		local entry = entries[bed]
		if entry then entry.plate:Destroy() entries[bed] = nil end
	end)
	connections[#connections + 1] = RunService.Heartbeat:Connect(function()
		if not alive or not enabled or os.clock() < nextRefresh then return end
		nextRefresh = os.clock() + 0.35
		local ok, err = pcall(sync)
		if not ok then
			errors, lastError = errors + 1, tostring(err)
			setEnabled(false)
			warn("침대 방어 표시 오류 " .. lastError)
		end
	end)
	local api = {version = AURA_VERSION, gui = gui}
	api.setEnabled = setEnabled
	api.isEnabled = function() return enabled end
	api.getStatus = function()
		local beds, count = 0, 0
		for _, entry in pairs(entries) do beds = beds + 1 count = count + entry.count end
		return {enabled = enabled, beds = beds, materials = count, errors = errors, lastError = lastError}
	end
	api.destroy = function()
		if not alive then return end
		setEnabled(false)
		alive = false
		for _, connection in ipairs(connections) do connection:Disconnect() end
		gui:Destroy()
	end
	setEnabled(false)
	return api
end

local function setupNuker()
	local controller = assert(Knit and Knit.Controllers.BlockBreakController, "블록 파괴 컨트롤러를 찾지 못했습니다")
	local packages = ReplicatedStorage.rbxts_include.node_modules["@easy-games"]
	local exports = require(packages["block-engine"].out)
	local Engine, remotes = exports.BlockEngine, exports.BlockEngineRemotes
	local events = require(packages["block-engine"].out.client["block-engine-client-events"]).BlockEngineClientEvents
	local responses = require(packages["block-engine"].out.shared.remotes).DamageBlockResponse
	local animationId = require(packages["block-engine"].out.shared.animation["animation-id"]).AnimationId
	local core = require(packages["game-core"].out)
	local Maid = require(ReplicatedStorage.rbxts_include.node_modules["@rbxts"].maid.Maid)
	local InventoryUtil = require(ReplicatedStorage.TS.inventory["inventory-util"]).InventoryUtil
	local ClientStore = require(playerScripts.TS.ui.store).ClientStore
	local store = Engine:getStore()
	local blockSize = require(packages["block-engine"].out.shared.block["block-constants"]).BLOCK_SIZE
	local damageRemote = remotes.Client:Get("DamageBlock")
	local config = {range = 30}
	local alive, enabled, busy = true, false, false
	local locked, inventory, desiredTool, requestedTool = nil, nil, nil, nil
	local nextEquipAt, nextAttemptAt = 0, 0
	local hits, destroyedCount, rejected, pending, errors = 0, 0, 0, 0, 0
	local status, lastResponse, lastError, cooldown = "꺼짐", nil, nil, nil
	local hitMaid = Maid.new()
	local gui, button, stroke = createFeatureBadge("nuker", "BedNukerBadge", "침대 파괴", 198, 132)
	local sides = {}
	for _, normal in ipairs(Enum.NormalId:GetEnumItems()) do
		if normal.Name ~= "Bottom" then sides[#sides + 1] = {normal = normal, offset = Vector3.FromNormalId(normal)} end
	end
	local function bestTool(block)
		local blockMeta = ItemMeta.getItemMeta(block.Name).block
		local kind = blockMeta and blockMeta.breakType
		local best, damage = nil, -1
		local function consider(item)
			if not item or not item.tool then return end
			local meta = ItemMeta.getItemMeta(item.itemType)
			if type(meta.breakBlock) ~= "table" then return end
			local value = kind and tonumber(meta.breakBlock[kind]) or 0
			value = value or 0
			if value > damage then best, damage = item, value end
		end
		consider(controller:getHandItem())
		for _, item in pairs(inventory.items or {}) do consider(item) end
		return best, math.max(0, damage)
	end
	local function equipTool(block)
		local best = bestTool(block)
		if not best then return false, "보유한 파괴 도구 대기" end
		desiredTool = best.itemType
		local hand = controller:getHandItem()
		if hand and hand.itemType == best.itemType and controller:isBlockBreakEnabled() then requestedTool = nil return true end
		if requestedTool == best.itemType and os.clock() < nextEquipAt then return false, "도구 장착 중 · " .. best.itemType end
		requestedTool, nextEquipAt = best.itemType, os.clock() + 0.5
		local state = ClientStore:getState().Inventory
		local slot
		if state.observedPlayer == LocalPlayer then
			for index, entry in pairs(state.observedInventory.hotbar or {}) do
				local item = entry.item or entry
				if item.tool == best.tool or item.itemType == best.itemType then slot = index - 1 break end
			end
		end
		if slot and slot ~= state.observedInventory.hotbarSlot then
			ClientStore:dispatch({type = "InventorySelectHotbarSlot", slot = slot})
		else
			local entity = EntityUtil:getLocalPlayerEntity()
			if not entity or not entity:isAlive() then return false, "캐릭터 대기" end
			entity:equipItem(best.tool)
		end
		return false, "도구 장착 중 · " .. best.itemType
	end
	local function covered(cell)
		for _, side in ipairs(sides) do if not store:getBlockAt(cell + side.offset) then return false end end
		return true
	end
	local function validBed(bed, team)
		local owner = bed:GetAttribute("TeamId")
		local shield = bed:GetAttribute("BedShieldEndTime")
		return bed:IsDescendantOf(Workspace) and owner ~= nil and tostring(owner) ~= tostring(team)
			and bed:GetAttribute("NoBreak") ~= true and not (type(shield) == "number" and shield > Workspace:GetServerTimeNow())
	end
	local function footprint(bed)
		local handler = Engine:getHandlerRegistry():getHandler(bed.Name)
		return handler and handler:getContainedPositions(bed) or {Engine:getBlockPosition(bed.Position)}
	end
	local function sidePlan(bed, rootCell, side)
		local cost, cell, block = 0, rootCell, bed
		for layer = 1, 20 do
			local nextCell = rootCell + side.offset * layer
			local nextBlock = store:getBlockAt(nextCell)
			if not nextBlock then break end
			if nextBlock:GetAttribute("NoBreak") == true or (nextBlock ~= bed and CollectionService:HasTag(nextBlock, "bed")) then return nil end
			local meta = ItemMeta.getItemMeta(nextBlock.Name).block
			if meta and meta.unbreakable then return nil end
			if nextBlock.Name ~= "bed" and nextBlock.Name ~= "ceramic" then
				local _, power = bestTool(nextBlock)
				cost = cost + (meta and meta.health or 10) - power
			end
			cell, block = nextCell, nextBlock
			if not covered(nextCell) then break end
		end
		return {bed = bed, rootCell = rootCell, side = side, cell = cell, block = block, cost = cost}
	end
	local function exposedPlan(bed)
		for _, cell in ipairs(footprint(bed)) do
			for _, side in ipairs(sides) do
				if not store:getBlockAt(cell + side.offset) then
					return {bed = bed, rootCell = cell, side = side, cell = cell, block = bed, cost = 0}
				end
			end
		end
	end
	local function bestPlan(bed)
		local exposed = exposedPlan(bed)
		if exposed then return exposed end
		local best
		for _, cell in ipairs(footprint(bed)) do
			for _, side in ipairs(sides) do
				local plan = sidePlan(bed, cell, side)
				if plan and (not best or plan.cost <= best.cost) then best = plan end
			end
		end
		return best
	end
	local function choose(root, team)
		if locked and validBed(locked.bed, team) and (root.Position - locked.bed.Position).Magnitude <= config.range then
			local exposed = exposedPlan(locked.bed)
			if exposed then locked = exposed return exposed end
			local block = store:getBlockAt(locked.cell)
			if block and block:GetAttribute("NoBreak") ~= true then locked.block = block return locked end
			locked = sidePlan(locked.bed, locked.rootCell, locked.side)
			if locked then return locked end
		end
		locked = nil
		local distance = math.huge
		for _, bed in ipairs(CollectionService:GetTagged("bed")) do
			local length = (root.Position - bed.Position).Magnitude
			if validBed(bed, team) and length <= config.range then
				local plan = bestPlan(bed)
				if plan then
					local direct = plan.block == bed
					local oldDirect = locked and locked.block == locked.bed
					if not locked or (direct and not oldDirect) or (direct == oldDirect and length < distance) then locked, distance = plan, length end
				end
			end
		end
		return locked
	end
	local function health(block, cell, breaker)
		local data = store:getBlockData(cell)
		local name = breaker.blockHealthbar:getHealthKey(block)
		return (data and data:GetAttribute(name)) or block:GetAttribute(name) or block:GetAttribute("Health") or block:GetAttribute("MaxHealth") or 1
	end
	local function setEnabled(value)
		if not alive then return end
		enabled = value == true
		locked, desiredTool, requestedTool = nil, nil, nil
		nextEquipAt, nextAttemptAt = 0, 0
		hitMaid:DoCleaning()
		status = enabled and "적 침대 대기" or "꺼짐"
		button.Text = "침대 파괴 · " .. (enabled and "켜짐" or "꺼짐")
		local color = enabled and Color3.fromRGB(116, 235, 154) or Color3.fromRGB(178, 184, 196)
		button.TextColor3, stroke.Color = color, color
	end
	local function step()
		if not alive or not enabled then return end
		local character = LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character.PrimaryPart
		if not root or not humanoid or humanoid.Health <= 0 then locked = nil status = "캐릭터 대기" return end
		local match = Knit.Controllers.MatchController
		if not match or match:getMatchState() ~= RUNNING_STATE then locked = nil status = "경기 시작 대기" return end
		local team = LocalPlayer:GetAttribute("Team")
		if team == nil or LocalPlayer:GetAttribute("DenyBlockBreak") == true then status = "파괴 조건 대기" return end
		local hand = controller:getHandItem()
		local handMeta = hand and ItemMeta.getItemMeta(hand.itemType)
		if not hand or not hand.tool or not handMeta or type(handMeta.breakBlock) ~= "table" then
			locked, desiredTool, requestedTool = nil, nil, nil
			nextEquipAt = 0
			hitMaid:DoCleaning()
			status = "파괴 도구를 들면 작동"
			return
		end
		inventory = InventoryUtil.getInventory(LocalPlayer)
		local target = choose(root, team)
		if not target then status = "주변 적 침대 대기" return end
		local world = Engine:getWorldPosition(target.cell)
		if (root.Position - world).Magnitude > config.range or target.block:GetAttribute("NoBreak") == true then status = "타격 거리 대기" return end
		local ready, reason = equipTool(target.block)
		if not ready then status = reason return end
		local breaker = controller:getBlockBreaker()
		cooldown = math.max(0, breaker.cooldown or controller:getNormalCooldown())
		if tick() < nextAttemptAt or tick() - breaker.lastHitTime < cooldown then status = "선택 블록 · 타격 간격 대기" return end
		if pending >= 8 then status = "서버 응답 대기" return end
		local ref = {blockPosition = target.cell}
		if not Engine:isBlockBreakable(ref, LocalPlayer) then status = "블록 파괴 조건 대기" return end
		if events.DamageBlock:fire(target.block.Name, target.cell, target.block):isCancelled() then
			nextAttemptAt = tick() + math.max(0, breaker.cooldown)
			status = "게임 타격 조건 대기"
			return
		end
		local block, cell, normal = target.block, target.cell, target.side.offset
		local beforeHealth = health(block, cell, breaker)
		local damage = Engine:calculateBlockDamage(LocalPlayer, ref)
		hitMaid:DoCleaning()
		local animation = core.AnimationUtil:playAnimation(LocalPlayer, Engine:getAnimationController():getAssetId(animationId.BREAK_BLOCK))
		if animation then hitMaid:GiveTask(function() animation:Stop() animation:Destroy() end) end
		breaker.lastHitTime = tick()
		breaker.onBreak:Fire()
		pending = pending + 1
		status = block == target.bed and "침대 타격 요청" or "보호 블록 타격 요청"
		damageRemote:CallServerAsync({blockRef = ref, hitPosition = world, hitNormal = normal}):andThen(function(response)
			if not alive then return end
			lastResponse = tostring(response)
			if response == responses.DAMAGED or response == responses.DESTROYED then
				hits = hits + 1
				status = block == target.bed and "침대 타격 확인" or "보호 블록 타격 확인"
				if response == responses.DESTROYED then
					destroyedCount = destroyedCount + 1
					breaker.breakEffect:playBreak(block.Name, cell, LocalPlayer)
					if store:getBlockAt(cell) == block then Engine:destroyBlock(ref) end
				else
					breaker.breakEffect:playHit(block.Name, cell, LocalPlayer)
					if locked and locked.cell == cell then breaker:updateHealthbar(ref, beforeHealth, block:GetAttribute("MaxHealth") or beforeHealth, damage, block) end
				end
			else
				rejected = rejected + 1
				status = "서버 응답 · " .. tostring(response)
			end
		end):catch(function(err)
			if alive then rejected = rejected + 1 lastError = tostring(err) status = "타격 응답 오류" end
		end):finally(function()
			pending = math.max(0, pending - 1)
		end)
	end
	local connection = RunService.Heartbeat:Connect(function()
		if not alive or not enabled or busy then return end
		busy = true
		local ok, err = pcall(step)
		busy = false
		if not ok then errors = errors + 1 lastError = tostring(err) setEnabled(false) status = "오류로 중지" warn("침대 파괴 오류 " .. lastError) end
	end)
	local api = {version = AURA_VERSION, gui = gui}
	api.setEnabled = setEnabled
	api.isEnabled = function() return enabled end
	api.configure = function(values)
		assert(type(values) == "table", "설정 값이 필요합니다")
		if type(values.range) == "number" and values.range == values.range then config.range = math.clamp(values.range, 1, 30) end
	end
	api.getConfig = function() return {range = config.range, algorithm = "original"} end
	api.getStatus = function()
		return {enabled = enabled, text = status, hits = hits, destroyed = destroyedCount, rejected = rejected, pending = pending,
			errors = errors, lastError = lastError, lastResponse = lastResponse, cooldown = cooldown, tool = desiredTool, targetCell = locked and tostring(locked.cell)}
	end
	api.destroy = function()
		if not alive then return end
		setEnabled(false)
		alive = false
		connection:Disconnect()
		hitMaid:DoCleaning()
		gui:Destroy()
	end
	setEnabled(false)
	return api
end

local function solveProjectileIntercept(displacement, velocity, acceleration, speed, lifetime, minimumTime)
	local coefficients = {
		displacement:Dot(displacement),
		2 * displacement:Dot(velocity),
		velocity:Dot(velocity) + displacement:Dot(acceleration) - speed * speed,
		velocity:Dot(acceleration),
		0.25 * acceleration:Dot(acceleration),
	}
	local scale = 0
	for index, value in ipairs(coefficients) do
		coefficients[index] = value * lifetime ^ (index - 1)
		scale = math.max(scale, math.abs(coefficients[index]))
	end
	if scale <= 0 or scale == math.huge or scale ~= scale then return nil end
	for index, value in ipairs(coefficients) do coefficients[index] = value / scale end
	local function evaluate(polynomial, point)
		local value = 0
		for index = #polynomial, 1, -1 do value = value * point + polynomial[index] end
		return value
	end
	local function roots(polynomial, lower, upper)
		while #polynomial > 1 and math.abs(polynomial[#polynomial]) < 1e-14 do table.remove(polynomial) end
		local degree = #polynomial - 1
		if degree == 0 then return {} end
		if degree == 1 then
			local value = -polynomial[1] / polynomial[2]
			return value >= lower and value <= upper and {value} or {}
		end
		local derivative = {}
		for index = 2, #polynomial do derivative[index - 1] = polynomial[index] * (index - 1) end
		local points = roots(derivative, lower, upper)
		table.insert(points, 1, lower)
		points[#points + 1] = upper
		local found = {}
		for index, point in ipairs(points) do
			if math.abs(evaluate(polynomial, point)) < 1e-10 then found[#found + 1] = point end
			local nextPoint = points[index + 1]
			if nextPoint then
				local left, right = point, nextPoint
				local leftValue = evaluate(polynomial, left)
				if leftValue * evaluate(polynomial, right) < 0 then
					for _ = 1, 42 do
						local middle = (left + right) * 0.5
						local value = evaluate(polynomial, middle)
						if leftValue * value <= 0 then right = middle else left, leftValue = middle, value end
					end
					found[#found + 1] = (left + right) * 0.5
				end
			end
		end
		table.sort(found)
		return found
	end
	for _, value in ipairs(roots(coefficients, (minimumTime or 0) / lifetime, 1)) do
		local time = value * lifetime
		if time > 0.0001 then
			local launch = (displacement + velocity * time + acceleration * (0.5 * time * time)) / time
			if math.abs(launch.Magnitude - speed) <= math.max(0.01, speed * 0.0001) then
				return launch.Unit * speed, time
			end
		end
	end
	return nil
end

local function setupProjectileAimbot()
	local controller = assert(Knit and Knit.Controllers and Knit.Controllers.ProjectileController, "투척물 컨트롤러를 찾지 못했습니다")
	assert(type(controller.calculateImportantLaunchValues) == "function", "투척물 발사 계산을 찾지 못했습니다")
	local GuiService = game:GetService("GuiService")
	local config = {
		part = "RootPart", fov = 120, range = 100, aimOrigin = "Center",
		players = true, npcs = false, wallcheck = true, prediction = true,
		gravity = true, otherProjectiles = true, highlight = true,
	}
	local alive, enabled = true, false
	local installation, currentTarget = nil, nil
	local lastCalculationAt, correctionCount, errorCount, consecutiveErrors = 0, 0, 0, 0
	local lastError, state = nil, "꺼짐"
	local gui, button, stroke = createFeatureBadge("projectileAimbot", "ProjectileAimBadge", "투척물 조준", 236, 144)
	local outline = Instance.new("Highlight")
	outline.Name = "ProjectileAimTarget"
	outline.FillTransparency = 1
	outline.OutlineColor = Color3.fromRGB(255, 178, 94)
	outline.OutlineTransparency = 0.05
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Enabled = false
	outline.Parent = Workspace
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.IgnoreWater = true
	rayParams.RespectCanCollide = true
	local function finite(value)
		return type(value) == "number" and value == value and math.abs(value) < math.huge
	end
	local function validVector(value)
		return typeof(value) == "Vector3" and finite(value.X) and finite(value.Y) and finite(value.Z)
	end
	local function clearTarget()
		currentTarget = nil
		outline.Enabled = false
		outline.Adornee = nil
	end
	local function updateButton()
		button.Text = "투척물 조준 · " .. (enabled and "켜짐" or "꺼짐")
		local color = enabled and Color3.fromRGB(116, 235, 154) or Color3.fromRGB(178, 184, 196)
		button.TextColor3, stroke.Color = color, color
	end
	local function visible(origin, position, model)
		local hit = Workspace:Raycast(origin, position - origin, rayParams)
		return not hit or hit.Instance:IsDescendantOf(model)
	end
	local function findTarget(origin)
		local character = LocalPlayer.Character
		local root = character and (character.PrimaryPart or character:FindFirstChild("HumanoidRootPart"))
		local camera = Workspace.CurrentCamera
		if not root or not camera or not isMatchRunning() then return nil end
		local me = EntityUtil:getLocalPlayerEntity()
		if not me or not me:isAlive() then return nil end
		rayParams.FilterDescendantsInstances = {character, camera}
		rayParams.CollisionGroup = root.CollisionGroup
		local center = camera.ViewportSize * 0.5
		if config.aimOrigin == "Pointer" then
			local inset = GuiService:GetGuiInset()
			center = UserInputService:GetMouseLocation() - inset
		end
		local nearest, bestScore = nil, config.fov
		for _, model in ipairs(CollectionService:GetTagged("entity")) do
			if model ~= character and model:IsA("Model") and model:IsDescendantOf(Workspace) then
				local player = Players:GetPlayerFromCharacter(model)
				if (player and config.players) or (not player and config.npcs) then
					local entity = resolveEntity(model)
					local part = config.part == "Head" and model:FindFirstChild("Head")
						or (config.part == "RootPart" and (model.PrimaryPart or model:FindFirstChild("HumanoidRootPart")))
					if entity and entity:isAlive() and me:canAttack(entity) and part and part:IsA("BasePart")
						and (root.Position - part.Position).Magnitude <= config.range then
						local point, onScreen = camera:WorldToViewportPoint(part.Position)
						local score = (Vector2.new(point.X, point.Y) - center).Magnitude
						if onScreen and point.Z > 0 and score <= bestScore
							and (not config.wallcheck or visible(origin, part.Position, model)) then
							nearest = {model = model, part = part, root = model.PrimaryPart or part}
							bestScore = score
						end
					end
				end
			end
		end
		return nearest
	end
	local function trajectory(target, base)
		local speed, lifetime = base.initialVelocity.Magnitude, base.deltaT
		if not finite(speed) or speed <= 0.01 or not finite(lifetime) or lifetime <= 0.0001 then return nil end
		local gravity = config.gravity and base.gravitationalAcceleration or 0
		if not finite(gravity) then return nil end
		local displacement = target.part.Position - base.positionFrom
		local velocity = config.prediction and target.part.AssemblyLinearVelocity or Vector3.zero
		if not validVector(velocity) then return nil end
		local targetGravity, groundTime, groundDisplacement = 0, nil, nil
		local humanoid = target.model:FindFirstChildOfClass("Humanoid")
		if config.prediction and humanoid and humanoid.FloorMaterial == Enum.Material.Air then
			targetGravity = Workspace.Gravity
			local balloons = target.model:GetAttribute("InflatedBalloons")
			if type(balloons) == "number" and balloons > 0 then
				targetGravity = targetGravity * (1 - (balloons >= 4 and 1.2 or balloons >= 3 and 1 or 0.975))
			end
			if targetGravity > 0 then
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Exclude
				params.FilterDescendantsInstances = {LocalPlayer.Character, target.model, Workspace.CurrentCamera}
				params.RespectCanCollide = true
				params.CollisionGroup = target.root.CollisionGroup
				local fallDistance = math.max(16, math.abs(velocity.Y) * lifetime + 0.5 * targetGravity * lifetime * lifetime)
				local ground = Workspace:Raycast(target.root.Position, Vector3.new(0, -fallDistance, 0), params)
				if ground then
					local floor = ground.Position.Y + humanoid.HipHeight + target.root.Size.Y * 0.5
					local height = math.max(0, target.root.Position.Y - floor)
					groundTime = (velocity.Y + math.sqrt(velocity.Y * velocity.Y + 2 * targetGravity * height)) / targetGravity
					groundDisplacement = Vector3.new(displacement.X, floor + target.part.Position.Y - target.root.Position.Y - base.positionFrom.Y, displacement.Z)
				end
			end
		end
		local beforeLanding = groundTime and math.min(lifetime, math.max(0, groundTime)) or lifetime
		local launch, flightTime
		if beforeLanding > 0.0001 then
			launch, flightTime = solveProjectileIntercept(displacement, velocity, Vector3.new(0, gravity - targetGravity, 0), speed, beforeLanding)
		end
		if not launch and groundTime and groundTime < lifetime then
			launch, flightTime = solveProjectileIntercept(groundDisplacement, Vector3.new(velocity.X, 0, velocity.Z), Vector3.new(0, gravity, 0), speed, lifetime, math.max(0, groundTime))
		end
		if launch and config.wallcheck then
			local segments = math.clamp(math.ceil(flightTime / 0.06), 8, 32)
			local previous = base.positionFrom
			for index = 1, segments do
				local time = flightTime * index / segments
				local position = base.positionFrom + launch * time - Vector3.new(0, base.gravitationalAcceleration * 0.5 * time * time, 0)
				if not visible(previous, position, target.model) then return nil end
				previous = position
			end
		end
		return launch
	end
	local function adjust(base, source)
		lastCalculationAt = os.clock()
		if type(base) ~= "table" or not validVector(base.initialVelocity) or not validVector(base.positionFrom) then
			clearTarget()
			state = "발사 정보 대기"
			return base
		end
		local projectile = source and source.projectile
		if not config.otherProjectiles and (type(projectile) ~= "string" or not projectile:find("arrow", 1, true)) then
			clearTarget()
			state = "화살 무기 대기"
			return base
		end
		local target = findTarget(base.positionFrom)
		if not target then clearTarget() state = "조준 범위 안의 대상 대기" return base end
		local launch = trajectory(target, base)
		if not launch then clearTarget() state = "유효한 탄도 대기" return base end
		currentTarget = target.model
		outline.Adornee = currentTarget
		outline.Enabled = config.highlight
		state = "조준 보정 중"
		local result = {}
		for key, value in pairs(base) do result[key] = value end
		result.initialVelocity = launch
		correctionCount = correctionCount + 1
		return result
	end
	local setEnabled
	local function install()
		local original = controller.calculateImportantLaunchValues
		local record = {original = original, previousRaw = rawget(controller, "calculateImportantLaunchValues")}
		record.wrapper = function(self, source, ...)
			local base = original(self, source, ...)
			if not alive or not enabled or installation ~= record then return base end
			local ok, result = pcall(adjust, base, source)
			if ok then consecutiveErrors = 0 return result end
			errorCount, consecutiveErrors = errorCount + 1, consecutiveErrors + 1
			lastError = tostring(result)
			clearTarget()
			state = "조준 계산 오류"
			if consecutiveErrors == 1 then warn("투척물 조준 오류 " .. lastError) end
			if consecutiveErrors >= 3 then setEnabled(false) end
			return base
		end
		installation = record
		controller.calculateImportantLaunchValues = record.wrapper
	end
	setEnabled = function(value)
		if not alive then return end
		local nextValue = value == true
		if nextValue == enabled then return end
		enabled = nextValue
		clearTarget()
		if enabled then
			consecutiveErrors = 0
			install()
			state = "투척물 사용 대기"
		else
			if installation and controller.calculateImportantLaunchValues == installation.wrapper then
				controller.calculateImportantLaunchValues = installation.previousRaw
			end
			installation = nil
			state = "꺼짐"
		end
		updateButton()
	end
	local connection = RunService.Heartbeat:Connect(function()
		if currentTarget and (not currentTarget.Parent or os.clock() - lastCalculationAt > 0.25) then
			clearTarget()
			state = enabled and "투척물 사용 대기" or "꺼짐"
		end
	end)
	local api = {version = AURA_VERSION, gui = gui}
	api.setEnabled = setEnabled
	api.isEnabled = function() return enabled end
	api.getConfig = function()
		local result = {}
		for key, value in pairs(config) do result[key] = value end
		return result
	end
	api.configure = function(values)
		assert(type(values) == "table", "설정 값이 필요합니다")
		for key, bounds in pairs({fov = {20, 1000}, range = {10, 500}}) do
			if finite(values[key]) then config[key] = math.clamp(values[key], bounds[1], bounds[2]) end
		end
		for _, key in ipairs({"players", "npcs", "wallcheck", "prediction", "gravity", "otherProjectiles", "highlight"}) do
			if type(values[key]) == "boolean" then config[key] = values[key] end
		end
		if values.part == "RootPart" or values.part == "Head" then config.part = values.part end
		if values.aimOrigin == "Center" or values.aimOrigin == "Pointer" then config.aimOrigin = values.aimOrigin end
		clearTarget()
	end
	api.getStatus = function()
		return {enabled = enabled, text = state, target = currentTarget and currentTarget.Name,
			corrections = correctionCount, errors = errorCount, lastError = lastError}
	end
	api.destroy = function()
		if not alive then return end
		setEnabled(false)
		alive = false
		connection:Disconnect()
		outline:Destroy()
		gui:Destroy()
	end
	updateButton()
	return api
end

local function setupMobileControls()
	if not UserInputService.TouchEnabled then return nil end
local player = game:GetService("Players").LocalPlayer
local input = game:GetService("UserInputService")
local rs = game:GetService("ReplicatedStorage")
assert(input.TouchEnabled, "터치 입력이 확인되지 않았습니다")
local packages = rs.rbxts_include.node_modules["@easy-games"]
local device = require(packages["game-core"].out).DeviceUtil
local knit = require(packages.knit.src).KnitClient
local env = getgenv()
local key = "__BedwarsTouchControls"
local record = env[key]
if type(record) ~= "table" or record.device ~= device then
 local original = device.isMobileControls
 local loader = knit.Controllers.MobileLayoutLoadController
 record = {device = device, original = original, initialized = original() or (loader and loader.hasLoadedMobileLayout) == true}
 record.wrapper = function(...) return input.TouchEnabled or original(...) end
 env[key] = record
end
device.isMobileControls = record.wrapper
local loader = knit.Controllers.MobileLayoutLoadController
if loader and not record.initialized and not record.layoutStarted then
 record.layoutStarted = true
 loader:KnitStart()
end
local shift = knit.Controllers.MobileShiftLockController
if shift and not record.initialized and not record.shiftStarted then
 record.shiftStarted = true
 shift:KnitStart()
end
local pg = player:WaitForChild("PlayerGui")
local controller = assert(knit.Controllers.MobileUiController, "모바일 UI 컨트롤러를 찾지 못했습니다")
controller.touchGui = pg:FindFirstChild("TouchGui")
if #controller.uiHiddenIds == 0 then
 if not pg:FindFirstChild("MobileUI") then controller:mountMobileUI() end
 controller:enableTouchGui()
end
record.getStatus = function()
 local ui = pg:FindFirstChild("MobileUI")
 local buttons = 0
 if ui then for _, object in ipairs(ui:GetDescendants()) do if object:IsA("GuiButton") then buttons = buttons + 1 end end end
 return {mobile = device.isMobileControls(), mounted = ui ~= nil, buttons = buttons, layoutLoaded = loader and loader.hasLoadedMobileLayout == true}
end
	record.version = AURA_VERSION
	return record
end

local function setupControlPanel(rootApi)
	local HttpService = game:GetService("HttpService")
	local GuiService = game:GetService("GuiService")
	local SETTINGS_FILE = "bedwars_ui_positions.json"
	local layout = {schema = 2, minimized = false, positions = {}, floating = {}}
	local saveError, saveCount, loaded = nil, 0, false
	local function finite(value)
		return type(value) == "number" and value == value and math.abs(value) < math.huge
	end
	local function validPosition(value)
		return type(value) == "table" and finite(value.x) and finite(value.y)
	end
	local function configValues(feature)
		local source = type(feature.getConfig) == "function" and feature.getConfig() or feature.config
		local result = {}
		for key, value in pairs(type(source) == "table" and source or {}) do
			if typeof(value) == "EnumItem" then result[key] = value.Name
			elseif type(value) == "boolean" or type(value) == "string" or finite(value) then result[key] = value end
		end
		return result
	end
	local function restoreConfig(feature, values)
		if type(values) ~= "table" then return end
		if feature == rootApi.nuker and values.algorithm ~= "original" then return end
		if type(feature.configure) == "function" then feature.configure(values) return end
		for key, current in pairs(type(feature.config) == "table" and feature.config or {}) do
			local value = values[key]
			if typeof(current) == "EnumItem" and type(value) == "string" then
				local ok, item = pcall(function() return current.EnumType[value] end)
				if ok and item then feature.config[key] = item end
			elseif type(value) == type(current) and (type(value) ~= "number" or finite(value)) then
				feature.config[key] = value
			end
		end
	end
	local function sameSettings(left, right)
		if not right then return false end
		for category, values in pairs(left) do
			local previous = right[category]
			if type(previous) ~= "table" then return false end
			for key, value in pairs(values) do if previous[key] ~= value then return false end end
			for key in pairs(previous) do if values[key] == nil then return false end end
		end
		return true
	end
	if type(readfile) == "function" and type(isfile) == "function" then
		for _, path in ipairs({SETTINGS_FILE, SETTINGS_FILE .. ".bak"}) do
			if isfile(path) then
				local ok, saved = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
				if ok and type(saved) == "table" and (saved.schema == 1 or saved.schema == 2) then
					layout.minimized = saved.minimized == true
					for id, position in pairs(type(saved.positions) == "table" and saved.positions or {}) do
						if type(id) == "string" and validPosition(position) then
							layout.positions[id] = {x = math.clamp(position.x, 0, 1), y = math.clamp(position.y, 0, 1)}
						end
					end
					for id, value in pairs(type(saved.floating) == "table" and saved.floating or {}) do
						if type(id) == "string" then layout.floating[id] = value == true end
					end
					local geometry = saved.window
					if type(geometry) == "table" and finite(geometry.x) and finite(geometry.y)
						and finite(geometry.width) and finite(geometry.height) then layout.window = geometry end
					for _, key in ipairs({"enabled", "aura", "nameTags", "nuker", "projectileAimbot"}) do
						if type(saved[key]) == "table" then layout[key] = saved[key] end
					end
					if type(saved.uiConfig) == "string" then layout.uiConfig = saved.uiConfig end
					if finite(saved.textScale) then layout.textScale = saved.textScale end
					if type(saved.tab) == "string" then layout.tab = saved.tab end
					loaded = true
					break
				else
					saveError = "설정 읽기 오류 " .. tostring(saved)
				end
			end
		end
	end
	local features = {
		{id = "aura", title = "오라", api = rootApi},
		{id = "scaffold", title = "스캐폴드", api = rootApi.scaffold},
		{id = "nameTags", title = "이름표", api = rootApi.nameTags},
		{id = "bedPlates", title = "침대 방어 표시", api = rootApi.bedPlates},
		{id = "autoKit", title = "키트 자동 사용", api = rootApi.autoKit},
		{id = "nuker", title = "침대 파괴", api = rootApi.nuker},
		{id = "projectileAimbot", title = "투척물 조준", api = rootApi.projectileAimbot},
	}
	for _, feature in ipairs(features) do
		if feature.api then
			restoreConfig(feature.api, previousConfigs[feature.id])
			restoreConfig(feature.api, layout[feature.id])
			local value = layout.enabled and layout.enabled[feature.id]
			if type(value) ~= "boolean" then value = previousStates[feature.id] end
			if type(value) ~= "boolean" then value = feature.id == "aura" or feature.id == "nameTags" or feature.id == "bedPlates" end
			feature.api.setEnabled(value)
			layout[feature.id] = configValues(feature.api)
		end
	end
	local window = UI:CreateWindow({
		Id = "bedwars-feature-controls", Title = "게임 도우미 v" .. AURA_VERSION,
		Subtitle = "기능 · 조준 설정 · 버튼 배치", Theme = "CodexDark", Locale = "ko",
		Width = 520, Height = 460, Search = false, ThemeToggle = false,
		ToggleKey = Enum.KeyCode.Insert, CloseBehavior = "Minimize",
		Parent = LocalPlayer:WaitForChild("PlayerGui"), DisplayOrder = 10002,
	})
	if layout.window then window:SetGeometry(layout.window) end
	if layout.uiConfig then
		local ok, err = window:ImportConfig(layout.uiConfig, {Silent = true})
		if not ok then saveError = tostring(err) end
	end
	if layout.textScale then window:SetTextScale(layout.textScale) end
	local requestedTab = layout.tab
	local alive, restoring = true, true
	local cancelSave, saveLabel, activeDrag = nil, nil, nil
	local widgets, controls, pinControls = {}, {}, {}
	local launcherGui, launcher, launcherStroke
	rootApi.ui = {destroy = function()
		alive = false
		if cancelSave then cancelSave() end
		if launcherGui then launcherGui:Destroy() end
		window:Destroy()
	end}
	launcherGui, launcher, launcherStroke = createFeatureBadge("launcher", "FeatureLauncher", "열기", 140, 44)
	launcher.Size = UDim2.fromOffset(44, 44)
	launcher.BackgroundColor3 = Color3.fromRGB(32, 36, 48)
	launcher.TextColor3 = Color3.fromRGB(210, 222, 255)
	launcher.TextSize = 12
	launcher:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
	launcherStroke.Color = Color3.fromRGB(120, 158, 235)
	launcherGui.DisplayOrder = 10003
	local function bounds(button)
		local camera = Workspace.CurrentCamera
		local size = camera and camera.ViewportSize or Vector2.new(800, 600)
		local topLeft, bottomRight = GuiService:GetGuiInset()
		local width, height = button.Size.X.Offset, button.Size.Y.Offset
		local minX, minY = topLeft.X + 8, topLeft.Y + 8
		return minX, minY, math.max(minX, size.X - bottomRight.X - width - 8), math.max(minY, size.Y - bottomRight.Y - height - 8)
	end
	local function place(id)
		local widget = widgets[id]
		local position = layout.positions[id]
		if not widget or not position then return end
		local minX, minY, maxX, maxY = bounds(widget.button)
		widget.button.Position = UDim2.fromOffset(math.round(minX + (maxX - minX) * position.x), math.round(minY + (maxY - minY) * position.y))
	end
	local function remember(id)
		local button = widgets[id].button
		local minX, minY, maxX, maxY = bounds(button)
		layout.positions[id] = {
			x = math.clamp((button.Position.X.Offset - minX) / math.max(1, maxX - minX), 0, 1),
			y = math.clamp((button.Position.Y.Offset - minY) / math.max(1, maxY - minY), 0, 1),
		}
	end
	local observedSettings
	local function settingsSnapshot()
		local snapshot = {enabled = {}, ui = {
			config = window.Alive and window:ExportConfig() or layout.uiConfig,
			textScale = window.TextScale, tab = layout.tab,
		}}
		for id, value in pairs(type(layout.enabled) == "table" and layout.enabled or {}) do
			if type(value) == "boolean" then snapshot.enabled[id] = value end
		end
		for _, feature in ipairs(features) do
			if feature.api then
				snapshot.enabled[feature.id] = feature.api.isEnabled()
				snapshot[feature.id] = configValues(feature.api)
			end
		end
		return snapshot
	end
	local function save()
		local snapshot = settingsSnapshot()
		layout.window = window:GetGeometry()
		layout.enabled = snapshot.enabled
		layout.uiConfig, layout.textScale, layout.tab = snapshot.ui.config, snapshot.ui.textScale, snapshot.ui.tab
		for _, feature in ipairs(features) do if feature.api then layout[feature.id] = snapshot[feature.id] end end
		local ok, err = pcall(function()
			assert(type(writefile) == "function" and type(readfile) == "function", "파일 저장 API가 없습니다")
			local encoded = HttpService:JSONEncode(layout)
			local backup = encoded
			local previousOk, previous = pcall(function() return readfile(SETTINGS_FILE) end)
			if previousOk then
				local valid, document = pcall(function() return HttpService:JSONDecode(previous) end)
				if valid and type(document) == "table" and (document.schema == 1 or document.schema == 2) then backup = previous end
			end
			writefile(SETTINGS_FILE .. ".bak", backup)
			assert(readfile(SETTINGS_FILE .. ".bak") == backup, "설정 보관본 내용이 일치하지 않습니다")
			writefile(SETTINGS_FILE, encoded)
			assert(readfile(SETTINGS_FILE) == encoded, "저장 후 내용이 일치하지 않습니다")
		end)
		if ok then
			saveError = nil
			saveCount = saveCount + 1
			observedSettings = snapshot
		else
			saveError = tostring(err)
		end
		if saveLabel and saveLabel.Alive and window.Alive then saveLabel:SetText(ok and "모든 설정 저장됨" or "저장 오류 · " .. saveError) end
		return ok, saveError
	end
	local function scheduleSave()
		if not alive or restoring then return end
		if cancelSave then cancelSave() end
		cancelSave = window:Defer(0.35, function()
			cancelSave = nil
			save()
		end)
	end
	local originalSelectTab = window.SelectTab
	function window:SelectTab(target)
		originalSelectTab(self, target)
		for _, tab in ipairs(self.Tabs) do
			if tab.Frame.Visible then layout.tab = tab.Id break end
		end
		scheduleSave()
		return self
	end
	local function setPosition(id, x, y)
		assert(widgets[id] and finite(x) and finite(y), "올바른 버튼 위치가 필요합니다")
		layout.positions[id] = {x = math.clamp(x, 0, 1), y = math.clamp(y, 0, 1)}
		place(id)
		scheduleSave()
	end
	local function attachWidget(id, button, action, index)
		local widget = {button = button, action = action}
		widgets[id] = widget
		if not layout.positions[id] then
			layout.positions[id] = {x = 0.04, y = math.min(0.9, 0.18 + index * 0.09)}
		end
		place(id)
		window:Give(button.InputBegan:Connect(function(input)
			if activeDrag or not button.Visible then return end
			if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
			activeDrag = {id = id, input = input, start = input.Position, origin = button.Position, moved = false}
		end))
	end
	local originalShow, originalHide = window.Show, window.Hide
	function window:Show()
		originalShow(self)
		launcher.Visible = false
		layout.minimized = false
		scheduleSave()
		return self
	end
	function window:Minimize()
		originalHide(self)
		launcher.Visible = true
		layout.minimized = true
		scheduleSave()
		return self
	end
	attachWidget("launcher", launcher, function() window:Show() end, 0)
	local mainTab = window:Tab({Id = "features", Title = "기능"})
	local mainSection = mainTab:Section({Title = "기능 켜기·끄기"})
	local pinsTab = window:Tab({Id = "buttons", Title = "개별 버튼"})
	local pinsSection = pinsTab:Section({Title = "화면에 꺼내 놓기", Description = "버튼을 드래그하면 위치가 자동 저장됩니다."})
	local function setFloating(id, value)
		local widget = assert(widgets[id], "기능 버튼을 찾지 못했습니다")
		layout.floating[id] = value == true
		widget.button.Visible = value == true
		if activeDrag and activeDrag.id == id then activeDrag = nil end
		if pinControls[id] then pinControls[id]:Set(value == true, true) end
		scheduleSave()
	end
	for index, feature in ipairs(features) do
		local id, featureApi = feature.id, feature.api
		if featureApi and featureBadges[id] then
			controls[id] = mainSection:Toggle({Id = "enabled-" .. id, Text = feature.title,
				Default = featureApi.isEnabled(), Persist = false,
				Callback = function(value) featureApi.setEnabled(value) scheduleSave() end})
			local button = featureBadges[id].button
			attachWidget(id, button, function() featureApi.setEnabled(not featureApi.isEnabled()) scheduleSave() end, index)
			pinControls[id] = pinsSection:Toggle({Id = "floating-" .. id, Text = feature.title .. " 버튼",
				Default = layout.floating[id] == true, Persist = false,
				Callback = function(value) setFloating(id, value) end})
			button.Visible = layout.floating[id] == true
		end
	end
	local settingsTab = window:Tab({Id = "settings", Title = "침대 설정"})
	local settings = settingsTab:Section({Title = "침대 전용 Nuker", Description = "파괴 도구를 든 동안 작동합니다. 노출된 침대를 우선하며 대상에 맞는 보유 도구를 자동 선택합니다."})
	local rangeControl
	if rootApi.nuker then
		rangeControl = settings:Slider({Id = "bed-range", Text = "타격 거리 · 스터드", Min = 1, Max = 30, Step = 1,
			Default = layout.nuker.range, Persist = false, Callback = function(value)
				rootApi.nuker.configure({range = value})
				scheduleSave()
			end})

	end
	local aimControls = {}
	local aimStatus
	if rootApi.projectileAimbot then
		local aimTab = window:Tab({Id = "projectile-settings", Title = "투척물 설정"})
		local aimSection = aimTab:Section({Title = "투척물 조준", Description = "FOV는 조준점 주변 반경이며 픽셀 단위입니다. 설정은 자동 저장됩니다."})
		local definitions = {
			{key = "part", method = "Dropdown", text = "대상 부위", options = {{Value = "RootPart", Label = "몸통"}, {Value = "Head", Label = "머리"}}},
			{key = "aimOrigin", method = "Dropdown", text = "조준 기준", options = {{Value = "Center", Label = "화면 중앙"}, {Value = "Pointer", Label = "마우스 위치"}}},
			{key = "fov", method = "Slider", text = "FOV 반경 · 픽셀", min = 20, max = 1000, step = 10},
			{key = "range", method = "Slider", text = "최대 거리 · 스터드", min = 10, max = 500, step = 5},
			{key = "players", method = "Toggle", text = "플레이어 대상"},
			{key = "npcs", method = "Toggle", text = "NPC 대상"},
			{key = "wallcheck", method = "Toggle", text = "벽과 탄도 장애물 검사"},
			{key = "prediction", method = "Toggle", text = "상대 이동 예측"},
			{key = "gravity", method = "Toggle", text = "투척물 낙차 보정"},
			{key = "otherProjectiles", method = "Toggle", text = "화살 외 투척물 포함"},
			{key = "highlight", method = "Toggle", text = "대상 테두리 표시"},
		}
		for _, definition in ipairs(definitions) do
			local key = definition.key
			aimControls[key] = aimSection[definition.method](aimSection, {
				Id = "projectile-" .. key, Text = definition.text, Default = layout.projectileAimbot[key], Persist = false,
				Options = definition.options, Min = definition.min, Max = definition.max, Step = definition.step,
				Callback = function(value)
					rootApi.projectileAimbot.configure({[key] = value})
					scheduleSave()
				end,
			})
		end
		aimStatus = aimSection:Label({Text = "투척물 조준 · 꺼짐"})
	end
	local nukerStatus = settings:Label({Text = "침대 파괴 · 꺼짐"})
	local speedStatus = settings:Label({Text = "타격 속도 · 게임 쿨다운 자동 적용"})
	local autoKitStatus = mainSection:Label({Text = "키트 자동 사용 · 대기"})
	local layoutSection = pinsTab:Section({Title = "배치"})
	saveLabel = layoutSection:Label({Text = saveError and "설정 읽기 오류 · " .. saveError or "위치 자동 저장"})
	layoutSection:Button({Text = "모든 설정 저장", ActionText = "저장", Callback = save})
	layoutSection:Button({Text = "버튼 위치 초기화", ActionText = "초기화", Callback = function()
		for index, id in ipairs({"launcher", "aura", "scaffold", "nameTags", "bedPlates", "autoKit", "nuker", "projectileAimbot"}) do
			if widgets[id] then setPosition(id, 0.04, math.min(0.9, 0.18 + (index - 1) * 0.09)) end
		end
	end})
	window:Give(UserInputService.InputChanged:Connect(function(input)
		local drag = activeDrag
		if not drag then return end
		local sameTouch = input == drag.input and input.UserInputType == Enum.UserInputType.Touch
		local mouseMove = drag.input.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement
		if not sameTouch and not mouseMove then return end
		local delta = input.Position - drag.start
		if math.abs(delta.X) + math.abs(delta.Y) >= 6 then drag.moved = true end
		if not drag.moved then return end
		local button = widgets[drag.id].button
		local minX, minY, maxX, maxY = bounds(button)
		button.Position = UDim2.fromOffset(math.clamp(drag.origin.X.Offset + delta.X, minX, maxX), math.clamp(drag.origin.Y.Offset + delta.Y, minY, maxY))
	end))
	window:Give(UserInputService.InputEnded:Connect(function(input)
		local drag = activeDrag
		if not drag or input ~= drag.input then return end
		activeDrag = nil
		if input.UserInputState == Enum.UserInputState.Cancel then return end
		if drag.moved then
			remember(drag.id)
			scheduleSave()
		else
			local button = widgets[drag.id].button
			local point = input.Position
			local position, size = button.AbsolutePosition, button.AbsoluteSize
			if button.Visible and point.X >= position.X and point.Y >= position.Y
				and point.X <= position.X + size.X and point.Y <= position.Y + size.Y then
				widgets[drag.id].action()
			end
		end
	end))
	window:Give(UserInputService.WindowFocusReleased:Connect(function()
		if activeDrag and activeDrag.moved then
			remember(activeDrag.id)
			scheduleSave()
		end
		activeDrag = nil
		if alive then save() end
	end))
	window:Give(LocalPlayer.OnTeleport:Connect(function()
		if alive then save() end
	end))
	window:Give(window.Frame:GetPropertyChangedSignal("Position"):Connect(scheduleSave))
	window:Give(window.Frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(scheduleSave))
	local lastViewport, nextSyncAt = nil, 0
	window:Give(RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now < nextSyncAt then return end
		nextSyncAt = now + 0.15
		local camera = Workspace.CurrentCamera
		local viewport = camera and camera.ViewportSize
		if viewport ~= lastViewport then
			lastViewport = viewport
			for id in pairs(widgets) do place(id) end
		end
		for _, feature in ipairs(features) do
			local control = controls[feature.id]
			if control then
				local value = feature.api.isEnabled()
				if control:Get() ~= value then control:Set(value, true) end
			end
		end
		if rootApi.nuker then
			local config = rootApi.nuker.getConfig()
			if rangeControl:Get() ~= config.range then rangeControl:Set(config.range, true) end
			local value = rootApi.nuker.getStatus()
			local text = "침대 파괴 · " .. value.text .. (value.targetCell and " · 고정 " .. value.targetCell or "")
			local speedText = value.cooldown and string.format("게임 타격 간격 · %.3f초", value.cooldown) or "타격 속도 · 게임 쿨다운 자동 적용"
			if speedStatus.Text ~= speedText then speedStatus:SetText(speedText) end
			if nukerStatus.Text ~= text then nukerStatus:SetText(text) end
		end
		if rootApi.projectileAimbot then
			local config = rootApi.projectileAimbot.getConfig()
			for key, control in pairs(aimControls) do
				if control:Get() ~= config[key] then control:Set(config[key], true) end
			end
			local value = rootApi.projectileAimbot.getStatus()
			local text = "투척물 조준 · " .. value.text .. (value.target and " · " .. value.target or "")
			if aimStatus.Text ~= text then aimStatus:SetText(text) end
		end
		if rootApi.autoKit then
			local value = rootApi.autoKit.getStatus()
			local text = "키트 자동 사용 · " .. (value.enabled and (value.kit ~= "" and value.kit or "키트 대기") or "꺼짐")
			if autoKitStatus.Text ~= text then autoKitStatus:SetText(text) end
		end
		local snapshot = settingsSnapshot()
		if not sameSettings(snapshot, observedSettings) then
			observedSettings = snapshot
			scheduleSave()
		end
	end))
	local uiApi = {window = window, launcher = launcher, version = AURA_VERSION}
	uiApi.setFloating = setFloating
	uiApi.setPosition = setPosition
	uiApi.save = save
	uiApi.getLayout = function() return HttpService:JSONDecode(HttpService:JSONEncode(layout)) end
	uiApi.getStatus = function()
		return {loaded = loaded, saves = saveCount, error = saveError, path = SETTINGS_FILE, minimized = layout.minimized}
	end
	uiApi.destroy = function()
		if not alive then return end
		alive = false
		if cancelSave then cancelSave() end
		save()
		activeDrag = nil
		launcherGui:Destroy()
		window:Destroy()
	end
	window:OnDestroy(function()
		if alive then
			alive = false
			save()
			launcherGui:Destroy()
			rootApi.destroy()
		end
	end)
	if requestedTab then
		for _, tab in ipairs(window.Tabs) do if tab.Id == requestedTab then window:SelectTab(tab) break end end
	end
	if layout.minimized then window:Minimize() else window:Show() end
	observedSettings = settingsSnapshot()
	restoring = false
	scheduleSave()
	return uiApi
end

local api = {}
local function cleanup()
  if destroyed then
    return
  end
  destroyed = true
  local panel = controlPanelApi or api.ui
  if panel then
    pcall(panel.destroy)
    controlPanelApi = nil
  end
  if projectileAimbotApi then
    pcall(projectileAimbotApi.destroy)
    projectileAimbotApi = nil
  end
  if nukerApi then
    pcall(nukerApi.destroy)
    nukerApi = nil
  end
  enabled = false
  pendingOffset = Vector2.zero
  clearTarget()
  unbindRender()
  removeAllCameraHooks()
  for _, connection in ipairs(uiConnections) do
    pcall(function()
      connection:Disconnect()
    end)
  end
  table.clear(uiConnections)
  if toggleGui then
    toggleGui:Destroy()
    toggleGui = nil
    toggleButton = nil
    toggleStroke = nil
  end
  if scaffoldApi then
    pcall(scaffoldApi.destroy)
    scaffoldApi = nil
  end
  if bedPlatesApi then
    pcall(bedPlatesApi.destroy)
    bedPlatesApi = nil
  end
  if nameTagsApi then
    pcall(nameTagsApi.destroy)
    nameTagsApi = nil
  end
  if autoKitApi then
    pcall(autoKitApi.destroy)
    autoKitApi = nil
  end
  if env[GLOBAL_KEY] == api then
    env[GLOBAL_KEY] = nil
  end
end
api.destroy = cleanup
api.setEnabled = function(value)
  setEnabled(value)
end
api.toggle = function()
  setEnabled(not enabled)
end
api.isEnabled = function()
  return enabled
end
api.version = AURA_VERSION
api.config = Config

createUi()
refreshButton()
do
  local okSetup, result = pcall(setupScaffold)
  if okSetup then
    scaffoldApi = result
  else
    warn("[Scaffold] setup failed: " .. tostring(result))
  end
end
api.scaffold = scaffoldApi
do
  local okSetup, result = pcall(setupNameTags)
  if okSetup then
    nameTagsApi = result
  else
    warn("이름표 초기화 오류 " .. tostring(result))
  end
end
api.nameTags = nameTagsApi
do
  local okSetup, result = pcall(setupBedPlates)
  if okSetup then
    bedPlatesApi = result
  else
    warn("침대 방어 표시 초기화 오류 " .. tostring(result))
  end
end
api.bedPlates = bedPlatesApi
do
  local okSetup, result = pcall(setupAutoKit)
  if okSetup then
    autoKitApi = result
  else
    warn("AutoKit 초기화 오류 " .. tostring(result))
  end
end
api.autoKit = autoKitApi
do
  local okSetup, result = pcall(setupNuker)
  if okSetup then
    nukerApi = result
  else
    warn("침대 파괴 초기화 오류 " .. tostring(result))
  end
end
api.nuker = nukerApi
do
  local okSetup, result = pcall(setupProjectileAimbot)
  if okSetup then
    projectileAimbotApi = result
  else
    warn("투척물 조준 초기화 오류 " .. tostring(result))
  end
end
api.projectileAimbot = projectileAimbotApi
env[GLOBAL_KEY] = api
local okMobile, mobileResult = pcall(setupMobileControls)
if okMobile then
  api.mobileControls = mobileResult
else
  warn("모바일 조작 복구 오류 " .. tostring(mobileResult))
end
local okPanel, resultPanel = pcall(setupControlPanel, api)
if not okPanel then
  warn("설정 창 초기화 오류 " .. tostring(resultPanel))
  cleanup()
  return
end
controlPanelApi = resultPanel
api.ui = controlPanelApi
print("오라 · 스캐폴드 · 이름표 · 침대 방어 표시 · 키트 자동 사용 · 침대 파괴 · 투척물 조준 v" .. AURA_VERSION .. " 적용")
