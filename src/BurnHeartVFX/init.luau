--!nonstrict
-- BurnHeart VFX: local-only, short-lived world effects; no gameplay authority.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Core = require(script.Core)

local Toolkit = {}
local Manager = {}
Manager.__index = Manager

local DEFAULT_COLOR = Color3.fromRGB(77, 200, 255)
local function number(options, key, default, minimum, maximum)
	local value = options[key]
	if value == nil then value = default end
	return Core.number(value, key, minimum, maximum)
end
local function checkedColor(options)
	local color = options.color
	if color == nil then color = DEFAULT_COLOR end
	assert(typeof(color) == "Color3", "color must be Color3")
	return color
end
local function checkedFrame(transform)
	assert(typeof(transform) == "CFrame", "transform must be CFrame")
	local components = { transform:GetComponents() }
	for _, component in ipairs(components) do
		assert(component == component and math.abs(component) < math.huge, "transform must be finite")
	end
	return transform
end
local function inertPart(parent, color)
	local p = Instance.new("Part")
	p.Name = "Visual"
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Parent = parent
	return p
end

function Toolkit.new(options)
	assert(RunService:IsClient(), "BurnHeartVFX.new must run on the client")
	options = options or {}
	local parent = options.parent or Workspace
	assert(typeof(parent) == "Instance" and (parent == Workspace or parent:IsDescendantOf(Workspace)), "parent must be in Workspace")
	local raw = Core.newBudget(options.maxEffects or 24, options.maxParts or 96, options.maxParticles or 256)
	local maxDistance = number(options, "maxDistance", 200, 0, 10000)
	local folder = Instance.new("Folder")
	folder.Name = "BurnHeartVFX"
	folder.Parent = parent
	return setmetatable({folder = folder, budget = raw, distance = maxDistance, effects = {}, connection = nil, dead = false}, Manager)
end

function Manager:_release(effect)
	if not effect.alive then return end
	effect.alive = false
	self.effects[effect] = nil
	self.budget:release(effect.partCount, effect.particleCount)
	effect.folder:Destroy()
	if next(self.effects) == nil and self.connection then
		self.connection:Disconnect()
		self.connection = nil
	end
end
function Manager:_tick(dt)
	-- Mutating existing keys during iteration is safe; no new effects are added here.
	for effect in pairs(self.effects) do
		effect.elapsed += dt
		if effect.elapsed >= effect.duration or not effect.folder:IsDescendantOf(self.folder) then
			self:_release(effect)
		elseif effect.update then
			effect.update(effect.elapsed / effect.duration)
		end
	end
end
function Manager:_start(frame, duration, parts, particles, builder)
	if self.dead or not self.folder:IsDescendantOf(Workspace) then return nil, "destroyed" end
	local camera = Workspace.CurrentCamera
	if self.distance > 0 and camera and (camera.CFrame.Position - frame.Position).Magnitude > self.distance then
		return nil, "distance"
	end
	if not self.budget:reserve(parts, particles) then return nil, "budget" end
	local folder = Instance.new("Folder")
	folder.Name = "Effect"
	folder.Parent = self.folder
	local effect = {folder = folder, duration = duration, elapsed = 0, partCount = parts, particleCount = particles, alive = true}
	-- Roll back capacity even if the Roblox engine rejects a property on a template.
	local ok, result = pcall(builder, folder)
	if not ok then
		self:_release(effect)
		error(result, 2)
	end
	effect.update = result
	self.effects[effect] = true
	if not self.connection then
		self.connection = RunService.Heartbeat:Connect(function(dt) self:_tick(dt) end)
	end
	local manager = self
	return {
		cancel = function() manager:_release(effect) end,
		isAlive = function() return effect.alive end,
	}
end

function Manager:pulse(transform, options)
	local frame = checkedFrame(transform)
	options = options or {}
	local duration = number(options, "duration", 0.35, 0.05, 10)
	local startRadius = number(options, "startRadius", 0.15, 0.025, 100)
	local endRadius = number(options, "endRadius", 4, startRadius, 200)
	local opacity = number(options, "opacity", 0.65, 0, 1)
	local color = checkedColor(options)
	return self:_start(frame, duration, 1, 0, function(folder)
		local p = inertPart(folder, color)
		p.Shape = Enum.PartType.Ball
		p.CFrame = frame
		local function update(t)
			local radius = startRadius + (endRadius - startRadius) * Core.easeOut(t)
			p.Size = Vector3.one * (radius * 2)
			p.Transparency = 1 - opacity * (1 - t)
		end
		update(0)
		return update
	end)
end

-- Ring expands in the local XZ plane of transform; tilt the CFrame to match a wall.
function Manager:ring(transform, options)
	local frame = checkedFrame(transform)
	options = options or {}
	local duration = number(options, "duration", 0.45, 0.05, 10)
	local startRadius = number(options, "startRadius", 0.5, 0.05, 100)
	local endRadius = number(options, "endRadius", 6, startRadius, 200)
	local width = number(options, "width", 0.15, 0.025, 5)
	local opacity = number(options, "opacity", 0.9, 0, 1)
	local segments = Core.integer(options.segments or 16, "segments", 8, 32)
	local color = checkedColor(options)
	return self:_start(frame, duration, segments, 0, function(folder)
		local parts = {}
		local frames = {}
		for i = 1, segments do
			local angle = (i - 1) * 2 * math.pi / segments
			parts[i] = inertPart(folder, color)
			frames[i] = frame * CFrame.Angles(0, angle, 0)
		end
		local function update(t)
			local radius = startRadius + (endRadius - startRadius) * Core.easeOut(t)
			local length = 2 * radius * math.tan(math.pi / segments) + width * 0.2
			for i, p in ipairs(parts) do
				p.CFrame = frames[i] * CFrame.new(0, 0, -radius)
				p.Size = Vector3.new(length, width, width)
				p.Transparency = 1 - opacity * (1 - t)
			end
		end
		update(0)
		return update
	end)
end

-- Clone a trusted local template (never mutate it). Burst budget remains reserved until particles expire.
function Manager:burst(transform, template, count)
	local frame = checkedFrame(transform)
	assert(typeof(template) == "Instance" and template:IsA("ParticleEmitter"), "template must be a ParticleEmitter")
	count = Core.integer(count or 16, "count", 1, 512)
	assert(template.TimeScale > 0, "template TimeScale must be positive")
	local duration = math.max(template.Lifetime.Max / template.TimeScale, 0.05) + 0.25
	assert(duration <= 20, "burst lifetime including TimeScale must be <= 19.75s")
	return self:_start(frame, duration, 1, count, function(folder)
		local p = inertPart(folder, DEFAULT_COLOR)
		p.Size = Vector3.one * 0.1
		p.Transparency = 1
		p.CFrame = frame
		local attach = Instance.new("Attachment")
		attach.Parent = p
		local emitter = template:Clone()
		assert(emitter, "template must be Archivable")
		-- Strip descendants so template scripts or unrelated instances cannot enter the effect folder.
		emitter:ClearAllChildren()
		emitter.Enabled = false
		emitter.Parent = attach
		emitter:Emit(count)
		return nil
	end)
end

function Manager:stats()
	return { effects = self.budget.effects, parts = self.budget.parts, particles = self.budget.particles }
end
function Manager:destroy()
	if self.dead then return end
	self.dead = true
	while next(self.effects) do self:_release(next(self.effects)) end
	self.folder:Destroy()
end

-- Configure a caller-owned emitter; texture upload and ownership remain the caller's responsibility.
function Toolkit.configureFlipbook(emitter, options)
	assert(typeof(emitter) == "Instance" and emitter:IsA("ParticleEmitter"), "emitter must be ParticleEmitter")
	assert(type(options) == "table", "options required")
	local mode = options.mode or "OneShot"
	local layout, fps, randomStart = Core.flipbook(options.grid or 4, mode, options.fps, options.randomStart)
	emitter.FlipbookLayout = Enum.ParticleFlipbookLayout[layout]
	emitter.FlipbookMode = Enum.ParticleFlipbookMode[mode]
	emitter.FlipbookFramerate = NumberRange.new(fps)
	emitter.FlipbookStartRandom = randomStart
	return emitter
end

return Toolkit
