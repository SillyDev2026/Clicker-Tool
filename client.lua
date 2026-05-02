print(`Client Loaded`)
local Tool = script.Parent
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local NetworkHandler = ReplicatedStorage.NetworkHandler
local EventBus = require(NetworkHandler.EventBus)
local NetStream = EventBus.ReliableEvent()

local ClientHandler = require(ReplicatedStorage.ClientHandler)
local Bnum = require(ReplicatedStorage.Bnum)
local IsEquipped = false
local LocalPlayer = Players.LocalPlayer
local UserData = ClientHandler.get(LocalPlayer.UserId)

Tool.Equipped:Connect(function()
	IsEquipped = true
	print(`Equipped`)
end)

Tool.Unequipped:Connect(function()
	print(`Unequipped`)
	IsEquipped = false
end)

Tool.Activated:Connect(function()
	if not LocalPlayer then return end
	if not UserData then return end
	print('Tool Clicked')
	local clickPlus = UserData:GetData("PlusData.ClickPlus")
	NetStream:Fire(8, clickPlus)
end)

local CurrentZone = nil
local ClickConn = nil
local AmountConn = nil
local TouchConn = nil
local db = false
local db2 = false

function cleanup()
	if ClickConn then ClickConn:Disconnect() ClickConn = nil end
	if AmountConn then AmountConn:Disconnect() AmountConn = nil end
	if TouchConn then TouchConn:Disconnect() TouchConn = nil end
end

function getZone()
	local character = LocalPlayer.Character
	if not character then return nil end

	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then return nil end

	local closest = nil
	local closestDist = 20

	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("BasePart")
			and obj.Parent
			and obj:GetAttribute("Origin") then

			local origin = obj:GetAttribute("Origin")
			if typeof(origin) == "Vector3" then
				local dist = (origin - root.Position).Magnitude
				if dist <= closestDist then
					closestDist = dist
					closest = obj
				end
			end
		end
	end

	return closest
end

function bind(zone)
	cleanup()

	if not zone then return end

	local gui = zone:WaitForChild("Clicks")
	local labelClicks = gui:WaitForChild("AmountClicked")
	local labelAmount = gui:WaitForChild("ClickAmount")

	local function update()
		local clicks = zone:GetAttribute("Clicks") or 0
		local clickAmount = zone:GetAttribute("ClickAmount") or 0

		labelClicks.Text = "Clicked: " .. Bnum.format(clicks, 2)
		labelAmount.Text = "Clicks: " .. Bnum.format(clickAmount, 2)
	end

	update()

	ClickConn = zone:GetAttributeChangedSignal("Clicks"):Connect(update)
	AmountConn = zone:GetAttributeChangedSignal("ClickAmount"):Connect(update)

	TouchConn = zone.Touched:Connect(function(hit)
		if db then return end

		local character = LocalPlayer.Character
		if not character then return end

		if not hit:IsDescendantOf(character) then return end

		db = true

		UserData:RequestModule(
			"ClickGrab",
			"Touch",
			zone.Name,
			zone:GetAttribute("ClickAmount")
		)

		task.delay(2, function()
			db = false
		end)
	end)
end

NetStream:Connect(9, function(zoneName)
	if CurrentZone and CurrentZone.Name == zoneName then
		cleanup()
		CurrentZone = nil
	end
end)

RunService.RenderStepped:Connect(function()
	if not IsEquipped then return end

	local zone = getZone()

	if zone ~= CurrentZone then
		CurrentZone = zone
		bind(zone)
	end
end)
