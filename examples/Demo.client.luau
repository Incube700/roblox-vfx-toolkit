--!nonstrict
-- Run in a new empty place using Play, not Run. R = effect, T = stress check, X = destroy.
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local Actions = game:GetService("ContextActionService")
local VFX = require(game:GetService("ReplicatedStorage"):WaitForChild("BurnHeartVFX"))
local manager = VFX.new({maxEffects = 16, maxParts = 64, maxParticles = 192})
local function origin()
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root and CFrame.new(root.Position - Vector3.new(0, 2.5, 0))
end
local function cast()
	local frame = origin()
	if not frame then return end
	manager:ring(frame, {color = Color3.fromRGB(60, 240, 180), endRadius = 8})
	manager:pulse(frame * CFrame.new(0, 1, 0), {color = Color3.fromRGB(80, 180, 255), endRadius = 3})
	-- Use Roblox's default ParticleEmitter texture; no third-party art assets required.
	local template = Instance.new("ParticleEmitter")
	template.Lifetime = NumberRange.new(0.25, 0.6)
	template.Speed = NumberRange.new(4, 10)
	template.SpreadAngle = Vector2.new(180, 180)
	template.Size = NumberSequence.new(0.2, 0)
	template.LightEmission = 1
	template.Enabled = false
	manager:burst(frame * CFrame.new(0, 1, 0), template, 32)
	template:Destroy()
end
Actions:BindAction("BurnHeartVFXCast", function(_, state)
	if state == Enum.UserInputState.Begin then cast() end
	return Enum.ContextActionResult.Sink
end, true, Enum.KeyCode.R)
Actions:SetTitle("BurnHeartVFXCast", "Cast")
Actions:SetPosition("BurnHeartVFXCast", UDim2.fromScale(0.7, 0.65))
Input.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.T then
		local frame = origin()
		if not frame then return end
		local kept = 0
		for _ = 1, 100 do
			local handle = manager:ring(frame, {segments = 8, duration = 0.3})
			if handle then kept += 1 end
		end
		print("Accepted rings:", kept, "budget:", manager:stats())
		assert(manager:stats().parts <= 64)
		task.delay(2, function()
			assert(manager:stats().effects == 0, "effects were not cleaned up")
			print("Cleanup OK")
		end)
	elseif input.KeyCode == Enum.KeyCode.X then
		Actions:UnbindAction("BurnHeartVFXCast")
		manager:destroy()
		assert(manager:stats().effects == 0)
	end
end)
print("BurnHeartVFX demo loaded. R: cast, T: stress check, X: destroy")
