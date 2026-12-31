--!strict
-- Engine-independent validation and capacity accounting.
local Core = {}
function Core.number(value: any, label: string, minimum: number, maximum: number): number
	assert(type(value) == "number" and value == value and value > -math.huge and value < math.huge, label .. " must be finite")
	assert(value >= minimum and value <= maximum, label .. " outside supported range")
	return value
end
function Core.integer(value: any, label: string, minimum: number, maximum: number): number
	local n = Core.number(value, label, minimum, maximum)
	assert(n % 1 == 0, label .. " must be an integer")
	return n
end
local layouts = { [2] = "Grid2x2", [4] = "Grid4x4", [8] = "Grid8x8" }
local modes = { Loop = true, OneShot = true, PingPong = true }
function Core.flipbook(grid: number, mode: string, fps: number?, randomStart: boolean?): (string, number, boolean)
	assert(layouts[grid] ~= nil, "grid must be 2, 4 or 8")
	assert(modes[mode] ~= nil, "mode must be Loop, OneShot or PingPong")
	local rate = Core.number(fps or 24, "fps", 1, 60)
	assert(randomStart == nil or type(randomStart) == "boolean", "randomStart must be boolean")
	assert(mode ~= "OneShot" or not randomStart, "OneShot requires a deterministic first frame")
	return layouts[grid], rate, randomStart == true
end
function Core.easeOut(t: number): number
	local p = math.clamp(t, 0, 1)
	return 1 - (1 - p) * (1 - p)
end
export type Budget = {
	maxEffects: number, maxParts: number, maxParticles: number,
	effects: number, parts: number, particles: number,
	reserve: (self: Budget, parts: number, particles: number) -> boolean,
	release: (self: Budget, parts: number, particles: number) -> (),
}
function Core.newBudget(maxEffects: number, maxParts: number, maxParticles: number): Budget
	Core.integer(maxEffects, "maxEffects", 1, 128)
	Core.integer(maxParts, "maxParts", 1, 1024)
	Core.integer(maxParticles, "maxParticles", 1, 4096)
	local function reserve(self: Budget, parts: number, particles: number): boolean
		Core.integer(parts, "parts", 0, self.maxParts + 1024)
		Core.integer(particles, "particles", 0, self.maxParticles + 4096)
		if self.effects + 1 > self.maxEffects or self.parts + parts > self.maxParts or self.particles + particles > self.maxParticles then
			return false
		end
		self.effects += 1
		self.parts += parts
		self.particles += particles
		return true
	end
	local function release(self: Budget, parts: number, particles: number)
		Core.integer(parts, "parts", 0, self.parts)
		Core.integer(particles, "particles", 0, self.particles)
		assert(self.effects > 0, "unbalanced budget release")
		self.effects -= 1
		self.parts -= parts
		self.particles -= particles
	end
	return {
		maxEffects = maxEffects, maxParts = maxParts, maxParticles = maxParticles,
		effects = 0, parts = 0, particles = 0,
		reserve = reserve, release = release,
	}
end
return Core
