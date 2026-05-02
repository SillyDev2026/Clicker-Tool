print("SERVER SCRIPT LOADED")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local NetworkHandler = ReplicatedStorage.NetworkHandler
local EventBus = require(NetworkHandler.EventBus)
local NetStream = EventBus.ReliableEvent()

local SpawnPart = ReplicatedStorage:WaitForChild("SpawnPart")
local Bnum = require(ReplicatedStorage.Bnum)

_G.ZONES = {}
local ZONE_RADIUS = 20

function getGround(root, character)
	local origin = root.Position + root.CFrame.LookVector * 10 + Vector3.new(0, 50, 0)
	local dir = Vector3.new(0, -200, 0)

	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	params.FilterType = Enum.RaycastFilterType.Blacklist

	local result = workspace:Raycast(origin, dir, params)
	return result and result.Position or (root.Position + root.CFrame.LookVector * 10)
end

function getZone(pos)
	for i = #_G.ZONES, 1, -1 do
		local zone = _G.ZONES[i]

		if not zone or not zone.Parent then
			table.remove(_G.ZONES, i)
		else
			local origin = zone:GetAttribute("Origin")

			if typeof(origin) == "Vector3" then
				if (origin - pos).Magnitude <= ZONE_RADIUS then
					return zone
				end
			end
		end
	end

	return nil
end

function safeBnum(value)
	if typeof(value) == "string" then
		return value
	end

	if typeof(value) == "number" then
		return Bnum.toStr(Bnum.new(value, 0))
	end

	if value == nil then
		return Bnum.toStr(Bnum.new(0, 0))
	end

	return value
end

NetStream:Connect(8, function(player, clickPlus)
	local character = player.Character
	if not character then return end

	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then return end

	local groundPos = getGround(root, character)
	local zone = getZone(groundPos)

	if not zone then
		zone = SpawnPart:Clone()
		zone.Name = player.Name .. "_Zone_" .. tostring(os.clock())
		zone.Anchored = true
		zone.CanCollide = false
		zone.Parent = workspace

		zone:SetAttribute("Origin", groundPos)
		zone:SetAttribute("Clicks", Bnum.toStr(Bnum.new(0, 0)))
		zone:SetAttribute("ClickAmount", Bnum.toStr(Bnum.new(0, 0)))

		zone.Position = groundPos + Vector3.new(0, zone.Size.Y / 2, 0)

		table.insert(_G.ZONES, zone)
	end

	local clicks = safeBnum(zone:GetAttribute("Clicks"))
	clicks = Bnum.add(clicks, Bnum.new(1, 0))
	clicks = Bnum.toStr(clicks)

	zone:SetAttribute("Clicks", clicks)

	local clickAmount = safeBnum(zone:GetAttribute("ClickAmount"))
	clickAmount = Bnum.add(clickAmount, clickPlus or Bnum.new(0, 0))
	clickAmount = Bnum.toStr(clickAmount)

	zone:SetAttribute("ClickAmount", clickAmount)
	
	local scale = 1 + Bnum.toNumber(clicks) * 0.01
	zone.Size = Vector3.new(1, 1, 1) * scale
end)
