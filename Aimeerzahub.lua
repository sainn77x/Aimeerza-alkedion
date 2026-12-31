if shared and shared.SilentAim then pcall(function() shared.SilentAim.detach() end) end
if not shared then return end

local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local TweenService=game:GetService("TweenService")
local CoreGui=game:GetService("CoreGui")
local LP=Players.LocalPlayer
local Camera=workspace.CurrentCamera

local PARTS={
	{id="Head",label="Head"},
	{id="HumanoidRootPart",label="Body"},
	{id="UpperTorso",label="Chest"},
	{id="LowerTorso",label="Waist"},
	{id="Torso",label="Torso"},
}
local COLORS={
	Color3.fromRGB(255,45,45),Color3.fromRGB(50,140,255),Color3.fromRGB(45,210,80),
	Color3.fromRGB(255,220,40),Color3.fromRGB(255,255,255),Color3.fromRGB(170,60,255),
	Color3.fromRGB(255,140,35),
}

local CFG={
	enabled=false,blatant=false,radius=180,accuracy=85,bodyPart="Head",
	teamCheck=true,chams=true,nameSpoof=false,
	spoofName="ULOLASAKA",
	enemyColor=Color3.fromRGB(255,45,45),
	teamColor=Color3.fromRGB(50,140,255),
}

local MC;pcall(function() MC=Font.new("rbxasset://fonts/families/PressStart2P.json") end)
local function font(o,s) if MC then o.FontFace=MC else o.Font=Enum.Font.Arcade end o.TextSize=s or 8 end

local SA={detached=false,minimized=false,conns={},target=nil,targetPart=nil,chams={},gui=nil,fov=nil,tracer=nil,nameBill=nil,nameLabel=nil,oldOrigin=nil,patched=false,holder=nil,skip=0,obj=nil,partBtns={}}

local C={bg=Color3.fromRGB(8,8,8),row=Color3.fromRGB(16,16,16),txt=Color3.fromRGB(240,240,240),dim=Color3.fromRGB(130,130,130),track=Color3.fromRGB(28,28,28),fill=Color3.fromRGB(220,220,220),knob=Color3.fromRGB(255,255,255),knobOff=Color3.fromRGB(100,100,100),off=Color3.fromRGB(170,40,40)}
local WW,HH,HD,FT=208,380,22,13

local function mid() local vs=Camera.ViewportSize return Vector2.new(vs.X*0.5,vs.Y*0.5) end
local function w2s(p) local v,on=Camera:WorldToViewportPoint(p) return Vector2.new(v.X,v.Y),on and v.Z>0 end
local function partOf(char,name)
	if not char then return nil end
	local p=char:FindFirstChild(name)
	if p and p:IsA("BasePart") then return p end
	if name=="UpperTorso" or name=="LowerTorso" then return char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart") end
	return char:FindFirstChild("HumanoidRootPart")
end
local function sameTeam(pl)
	if not LP.Team or not pl.Team or LP.Neutral or pl.Neutral then return false end
	return LP.Team==pl.Team
end
local function isEnemy(pl)
	if pl==LP then return false end
	if not CFG.teamCheck then return true end
	return not sameTeam(pl)
end
local function closest()
	local center=mid()
	local best,bp,bd=nil,nil,CFG.radius
	for _,pl in ipairs(Players:GetPlayers()) do
		if isEnemy(pl) then
			local char=pl.Character
			local hum=char and char:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health>0 then
				local part=partOf(char,CFG.bodyPart)
				if part then
					local sp,on=w2s(part.Position)
					if on then
						local d=(sp-center).Magnitude
						if d<=bd then bd=d best=pl bp=part end
					end
				end
			end
		end
	end
	return best,bp
end

local function ensureHolder()
	if SA.holder and SA.holder.Parent then return SA.holder end
	local h=Instance.new("Folder") h.Name="SA_Chams"
	if not pcall(function() h.Parent=CoreGui end) then h.Parent=LP:WaitForChild("PlayerGui") end
	SA.holder=h return h
end
local function clearCham(id) local e=SA.chams[id] if e and e.hl then pcall(function() e.hl:Destroy() end) end SA.chams[id]=nil end
local function clearChams() for id in pairs(SA.chams) do clearCham(id) end end
local function setCham(pl)
	if pl==LP then return end
	local char=pl.Character
	local hum=char and char:FindFirstChildOfClass("Humanoid")
	if not char or not hum or hum.Health<=0 then clearCham(pl.UserId) return end
	local col=sameTeam(pl) and CFG.teamColor or CFG.enemyColor
	local e=SA.chams[pl.UserId]
	if not e or not e.hl or not e.hl.Parent then
		local hl=Instance.new("Highlight")
		hl.Name="SA_"..tostring(pl.UserId)
		hl.FillTransparency=0.5 hl.OutlineTransparency=0
		hl.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
		hl.Adornee=char hl.Parent=ensureHolder()
		SA.chams[pl.UserId]={hl=hl} e=SA.chams[pl.UserId]
	end
	e.hl.Adornee=char e.hl.FillColor=col e.hl.OutlineColor=col
end
local function tickChams()
	if not CFG.chams then clearChams() return end
	local alive={}
	for _,pl in ipairs(Players:GetPlayers()) do if pl~=LP then alive[pl.UserId]=true setCham(pl) end end
	for id in pairs(SA.chams) do if not alive[id] then clearCham(id) end end
end

local function clearTV()
	if SA.nameBill then pcall(function() SA.nameBill:Destroy() end) SA.nameBill=nil SA.nameLabel=nil end
	if SA.tracer then SA.tracer.Visible=false end
end
local function updateTracer(part)
	if not SA.tracer then return end
	if not part then SA.tracer.Visible=false return end
	local sp,on=w2s(part.Position)
	if not on then SA.tracer.Visible=false return end
	local vs=Camera.ViewportSize
	local cx,cy=vs.X*0.5,vs.Y*0.5
	local dx,dy=sp.X-cx,sp.Y-cy
	local dist=math.sqrt(dx*dx+dy*dy)
	if dist<1 then SA.tracer.Visible=false return end
	SA.tracer.Size=UDim2.fromOffset(dist,1)
	SA.tracer.Position=UDim2.fromOffset(cx,cy)
	SA.tracer.Rotation=math.deg(math.atan2(dy,dx))
	SA.tracer.Visible=true
end
local function targetVis(pl,part)
	if not pl or not part then clearTV() return end
	if not SA.nameBill or not SA.nameBill.Parent then
		local bb=Instance.new("BillboardGui")
		bb.Size=UDim2.fromOffset(120,14) bb.StudsOffset=Vector3.new(0,2.4,0)
		bb.AlwaysOnTop=true bb.MaxDistance=1500 bb.Adornee=part bb.Parent=part
		local lb=Instance.new("TextLabel") lb.Size=UDim2.fromScale(1,1) lb.BackgroundTransparency=1
		lb.TextColor3=Color3.new(1,1,1) lb.TextStrokeTransparency=0.25 lb.Parent=bb font(lb,7)
		SA.nameBill=bb SA.nameLabel=lb
	end
	SA.nameBill.Adornee=part SA.nameBill.Parent=part
	if SA.nameLabel then SA.nameLabel.Text=pl.Name end
	updateTracer(part)
end

local function setupFov(parent)
	if SA.fov then pcall(function() SA.fov:Destroy() end) end
	local ring=Instance.new("Frame")
	ring.Name="FOV" ring.AnchorPoint=Vector2.new(0.5,0.5) ring.Position=UDim2.fromScale(0.5,0.5)
	ring.Size=UDim2.fromOffset(CFG.radius*2,CFG.radius*2) ring.BackgroundTransparency=1
	ring.BorderSizePixel=0 ring.Visible=false ring.ZIndex=1 ring.Parent=parent
	local st=Instance.new("UIStroke") st.Color=Color3.new(1,1,1) st.Thickness=1.5 st.Parent=ring
	Instance.new("UICorner",ring).CornerRadius=UDim.new(1,0)
	SA.fov=ring
	if SA.tracer then pcall(function() SA.tracer:Destroy() end) end
	local tr=Instance.new("Frame")
	tr.Name="Tracer" tr.AnchorPoint=Vector2.new(0,0.5) tr.BorderSizePixel=0
	tr.BackgroundColor3=Color3.new(1,1,1) tr.BackgroundTransparency=0.15
	tr.Size=UDim2.fromOffset(0,1) tr.Visible=false tr.ZIndex=2 tr.Parent=parent
	SA.tracer=tr
end
local function updateFov()
	if not SA.fov then return end
	local r=math.clamp(CFG.radius,10,800)
	SA.fov.Size=UDim2.fromOffset(r*2,r*2)
	SA.fov.Position=UDim2.fromScale(0.5,0.5)
	SA.fov.Visible=CFG.enabled==true
end

local function aimPoint(origin,part)
	local dest=part.Position
	local acc=math.clamp(CFG.accuracy,1,100)
	local hitChance=CFG.blatant and math.max(acc,70) or acc
	if math.random(1,100)>hitChance then
		local right=Camera.CFrame.RightVector
		local up=Camera.CFrame.UpVector
		return dest+(right*(math.random()*2.2-1.1)+up*(math.random()*1.6-0.4))*(CFG.blatant and 0.55 or 1.15)
	end
	local maxDeg=CFG.blatant and (3*(1-acc/100)+0.35) or (8*(1-acc/100)+1.2)
	local yaw=math.rad((math.random()*2-1)*maxDeg)
	local pitch=math.rad((math.random()*2-1)*maxDeg*0.7)
	local dir=(dest-origin)
	if dir.Magnitude<0.001 then return dest end
	dir=dir.Unit
	local cf=CFrame.lookAt(origin,origin+dir)
	return origin+(cf*CFrame.Angles(pitch,yaw,0)).LookVector*(dest-origin).Magnitude
end

local function install()
	if SA.patched then return end
	local ok,BC=pcall(require,game.ReplicatedStorage.Blaster.Scripts.BlasterController)
	if not ok or typeof(BC)~="table" or typeof(BC.getShotOrigin)~="function" then return end
	SA.oldOrigin=BC.getShotOrigin
	BC.getShotOrigin=function(self)
		local cf,range=SA.oldOrigin(self)
		if SA.detached or not CFG.enabled then return cf,range end
		local part=SA.targetPart
		if not part or not part.Parent then return cf,range end
		local origin=cf.Position
		local ok2,dest=pcall(aimPoint,origin,part)
		if not ok2 or typeof(dest)~="Vector3" then return cf,range end
		if (dest-origin).Magnitude<0.1 then return cf,range end
		local ok3,look=pcall(CFrame.lookAt,origin,dest)
		if not ok3 or typeof(look)~="CFrame" then return cf,range end
		return look,range
	end
	SA.patched=true
end

local function detach()
	if SA.detached then return end
	SA.detached=true CFG.enabled=false
	if SA.patched and SA.oldOrigin then
		pcall(function() local BC=require(game.ReplicatedStorage.Blaster.Scripts.BlasterController) BC.getShotOrigin=SA.oldOrigin end)
		SA.patched=false
	end
	for _,c in pairs(SA.conns) do pcall(function() c:Disconnect() end) end
	SA.conns={}
	clearTV() clearChams()
	if SA.holder then pcall(function() SA.holder:Destroy() end) SA.holder=nil end
	if SA.fov then pcall(function() SA.fov:Destroy() end) SA.fov=nil end
	if SA.tracer then pcall(function() SA.tracer:Destroy() end) SA.tracer=nil end
	if SA.obj then if SA.obj.drag then SA.obj.drag:Disconnect() end if SA.obj.dragEnd then SA.obj.dragEnd:Disconnect() end end
	if SA.gui then SA.gui:Destroy() SA.gui=nil end
end

local function spoofName()
	if not CFG.nameSpoof then return end
	local spoof=CFG.spoofName or "ULOLASAKA"
	local char=LP.Character
	if char then
		local hum=char:FindFirstChildOfClass("Humanoid")
		if hum then pcall(function() hum.DisplayName=spoof end) end
		for _,d in ipairs(char:GetDescendants()) do
			if d:IsA("TextLabel") or d:IsA("TextButton") then
				local tx=d.Text or ""
				if d.Name=="DisplayName" then d.Text=spoof
				elseif d.Name=="MetaText" or string.sub(tx,1,1)=="@" then d.Text="@"..spoof
				elseif tx==LP.Name then d.Text=spoof
				elseif string.find(tx,LP.Name,1,true) then d.Text=tx:gsub(LP.Name,spoof)
				end
			end
		end
	end
	for _,d in ipairs(LP.PlayerGui:GetDescendants()) do
		if d:IsA("TextLabel") or d:IsA("TextButton") then
			local tx=d.Text or ""
			if tx==LP.Name then d.Text=spoof
			elseif string.find(tx,LP.Name,1,true) then d.Text=tx:gsub(LP.Name,spoof)
			end
		end
	end
end

local function loop()
	if SA.conns.loop then SA.conns.loop:Disconnect() end
	SA.conns.loop=RunService.RenderStepped:Connect(function()
		if SA.detached then return end
		Camera=workspace.CurrentCamera
		updateFov()
		SA.skip+=1
		if CFG.chams and SA.skip%3==0 then tickChams() elseif not CFG.chams then clearChams() end
		if CFG.nameSpoof and SA.skip%5==0 then spoofName() end
		if not CFG.enabled then SA.target=nil SA.targetPart=nil clearTV() return end
		if SA.skip%2==0 then local pl,part=closest() SA.target=pl SA.targetPart=part end
		targetVis(SA.target,SA.targetPart)
	end)
end

local function mkToggle(parent,order,label,get,set)
	local row=Instance.new("Frame") row.LayoutOrder=order row.Size=UDim2.new(1,0,0,24) row.BackgroundColor3=C.row row.BorderSizePixel=0 row.Parent=parent
	local lb=Instance.new("TextLabel") lb.BackgroundTransparency=1 lb.Size=UDim2.new(1,-50,1,0) lb.Position=UDim2.fromOffset(6,0) lb.Text=label lb.TextColor3=C.txt lb.TextXAlignment=Enum.TextXAlignment.Left lb.Parent=row font(lb,8)
	local track=Instance.new("TextButton") track.Size=UDim2.fromOffset(38,16) track.Position=UDim2.new(1,-44,0.5,-8) track.BackgroundColor3=get() and Color3.fromRGB(50,50,50) or C.track track.BorderSizePixel=0 track.AutoButtonColor=false track.Text="" track.Parent=row
	local knob=Instance.new("Frame") knob.Size=UDim2.fromOffset(12,12) knob.AnchorPoint=Vector2.new(0,0.5) knob.Position=get() and UDim2.new(1,-14,0.5,0) or UDim2.new(0,2,0.5,0) knob.BackgroundColor3=get() and C.knob or C.knobOff knob.BorderSizePixel=0 knob.Parent=track
	track.MouseButton1Click:Connect(function()
		set(not get()) local on=get()
		local ti=TweenInfo.new(0.1,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
		TweenService:Create(track,ti,{BackgroundColor3=on and Color3.fromRGB(50,50,50) or C.track}):Play()
		TweenService:Create(knob,ti,{Position=on and UDim2.new(1,-14,0.5,0) or UDim2.new(0,2,0.5,0),BackgroundColor3=on and C.knob or C.knobOff}):Play()
	end)
end

local function mkSlider(parent,order,label,get,minV,maxV,set)
	local row=Instance.new("Frame") row.LayoutOrder=order row.Size=UDim2.new(1,0,0,36) row.BackgroundColor3=C.row row.BorderSizePixel=0 row.Parent=parent
	local lb=Instance.new("TextLabel") lb.BackgroundTransparency=1 lb.Size=UDim2.new(1,-70,0,12) lb.Position=UDim2.fromOffset(6,2) lb.Text=label lb.TextColor3=C.txt lb.TextXAlignment=Enum.TextXAlignment.Left lb.Parent=row font(lb,8)
	local box=Instance.new("TextBox") box.Size=UDim2.fromOffset(52,14) box.Position=UDim2.new(1,-56,0,2) box.BackgroundColor3=Color3.fromRGB(24,24,24) box.BorderSizePixel=0 box.Text=tostring(get()) box.TextColor3=C.txt box.ClearTextOnFocus=false box.Parent=row font(box,7)
	local track=Instance.new("Frame") track.Size=UDim2.new(1,-12,0,8) track.Position=UDim2.fromOffset(6,20) track.BackgroundColor3=C.track track.BorderSizePixel=0 track.Parent=row
	local fill=Instance.new("Frame") fill.BorderSizePixel=0 fill.BackgroundColor3=C.fill fill.Size=UDim2.new(math.clamp((get()-minV)/(maxV-minV),0,1),0,1,0) fill.Parent=track
	local knob=Instance.new("Frame") knob.Size=UDim2.fromOffset(10,12) knob.AnchorPoint=Vector2.new(0.5,0.5) knob.Position=UDim2.new(math.clamp((get()-minV)/(maxV-minV),0,1),0,0.5,0) knob.BackgroundColor3=C.knob knob.BorderSizePixel=0 knob.ZIndex=2 knob.Parent=track
	local function apply(v,fromBox)
		v=math.clamp(math.floor(v+0.5),minV,maxV) set(v)
		if not fromBox then box.Text=tostring(v) end
		local a=(v-minV)/(maxV-minV) fill.Size=UDim2.new(a,0,1,0) knob.Position=UDim2.new(a,0,0.5,0)
		if label=="Radius" then updateFov() end
	end
	box.FocusLost:Connect(function()
		local raw=box.Text:gsub("%s","")
		local n=tonumber(raw)
		if n then apply(n,true) box.Text=tostring(math.clamp(math.floor(n+0.5),minV,maxV)) else box.Text=tostring(get()) end
	end)
	local drag=false
	local function fromX(x) local ax,w=track.AbsolutePosition.X,track.AbsoluteSize.X if w<=0 then return end apply(minV+math.clamp((x-ax)/w,0,1)*(maxV-minV)) end
	track.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then drag=true fromX(i.Position.X) end end)
	knob.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then drag=true end end)
	UIS.InputChanged:Connect(function(i) if drag and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then fromX(i.Position.X) end end)
	UIS.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then drag=false end end)
end

local function mkPartScroll(parent,order)
	local wrap=Instance.new("Frame")
	wrap.Name="HitPartRow"
	wrap.LayoutOrder=order
	wrap.Size=UDim2.new(1,0,0,110)
	wrap.BackgroundColor3=C.row
	wrap.BorderSizePixel=0
	wrap.Parent=parent

	local lb=Instance.new("TextLabel")
	lb.BackgroundTransparency=1
	lb.Size=UDim2.new(1,-8,0,14)
	lb.Position=UDim2.fromOffset(6,2)
	lb.Text="Hit Part"
	lb.TextColor3=C.txt
	lb.TextXAlignment=Enum.TextXAlignment.Left
	lb.Parent=wrap
	font(lb,8)

	local scroll=Instance.new("ScrollingFrame")
	scroll.Name="PartScroll"
	scroll.Size=UDim2.new(1,-12,0,88)
	scroll.Position=UDim2.fromOffset(6,18)
	scroll.BackgroundColor3=Color3.fromRGB(12,12,12)
	scroll.BorderSizePixel=0
	scroll.ScrollBarThickness=4
	scroll.ScrollingDirection=Enum.ScrollingDirection.Y
	scroll.CanvasSize=UDim2.new(0,0,0,#PARTS*28)
	scroll.Parent=wrap

	local list=Instance.new("UIListLayout",scroll)
	list.SortOrder=Enum.SortOrder.LayoutOrder
	list.Padding=UDim.new(0,2)

	local function refresh()
		for id,b in pairs(SA.partBtns) do
			local on=id==CFG.bodyPart
			b.BackgroundColor3=on and Color3.fromRGB(255,255,255) or Color3.fromRGB(24,24,24)
			b.TextColor3=on and Color3.fromRGB(0,0,0) or C.dim
		end
	end

	for i,p in ipairs(PARTS) do
		local b=Instance.new("TextButton")
		b.LayoutOrder=i
		b.Size=UDim2.new(1,-6,0,26)
		b.BackgroundColor3=Color3.fromRGB(24,24,24)
		b.BorderSizePixel=0
		b.AutoButtonColor=false
		b.Text=p.label
		b.TextColor3=C.dim
		b.Parent=scroll
		font(b,8)
		SA.partBtns[p.id]=b
		b.MouseButton1Click:Connect(function()
			CFG.bodyPart=p.id
			refresh()
		end)
	end
	refresh()
end

local function mkColors(parent,order,label,set)
	local wrap=Instance.new("Frame") wrap.LayoutOrder=order wrap.Size=UDim2.new(1,0,0,40) wrap.BackgroundColor3=C.row wrap.BorderSizePixel=0 wrap.Parent=parent
	local lb=Instance.new("TextLabel") lb.BackgroundTransparency=1 lb.Size=UDim2.new(1,-8,0,12) lb.Position=UDim2.fromOffset(6,2) lb.Text=label lb.TextColor3=C.txt lb.TextXAlignment=Enum.TextXAlignment.Left lb.Parent=wrap font(lb,8)
	local row=Instance.new("Frame") row.BackgroundTransparency=1 row.Size=UDim2.new(1,-8,0,18) row.Position=UDim2.fromOffset(4,16) row.Parent=wrap
	local lay=Instance.new("UIListLayout",row) lay.FillDirection=Enum.FillDirection.Horizontal lay.Padding=UDim.new(0,3)
	for _,col in ipairs(COLORS) do
		local b=Instance.new("TextButton") b.Size=UDim2.fromOffset(18,18) b.BackgroundColor3=col b.BorderSizePixel=0 b.AutoButtonColor=false b.Text="" b.Parent=row
		b.MouseButton1Click:Connect(function() set(col) tickChams() end)
	end
end

local function build()
	local sg=Instance.new("ScreenGui") sg.Name="AimeerzaGui" sg.ResetOnSpawn=false sg.IgnoreGuiInset=true sg.DisplayOrder=1001 sg.ZIndexBehavior=Enum.ZIndexBehavior.Sibling sg.Parent=LP:WaitForChild("PlayerGui")
	setupFov(sg)
	local win=Instance.new("Frame") win.Name="Window" win.Size=UDim2.fromOffset(WW,HH) win.Position=UDim2.fromOffset(12,64) win.BackgroundColor3=C.bg win.BorderSizePixel=0 win.Active=true win.ClipsDescendants=true win.Parent=sg
	local header=Instance.new("Frame") header.Size=UDim2.new(1,0,0,HD) header.BackgroundColor3=Color3.fromRGB(12,12,12) header.BorderSizePixel=0 header.Parent=win
	local title=Instance.new("TextLabel") title.BackgroundTransparency=1 title.Size=UDim2.new(1,-50,1,0) title.Position=UDim2.fromOffset(7,0) title.Text="Aimeerza" title.TextColor3=C.txt title.TextXAlignment=Enum.TextXAlignment.Left title.Parent=header font(title,9)
	local minB=Instance.new("TextButton") minB.Size=UDim2.fromOffset(16,12) minB.Position=UDim2.new(1,-38,0.5,-6) minB.BackgroundColor3=C.row minB.BorderSizePixel=0 minB.AutoButtonColor=false minB.Text="-" minB.TextColor3=C.txt minB.Parent=header font(minB,9)
	local closeB=Instance.new("TextButton") closeB.Size=UDim2.fromOffset(16,12) closeB.Position=UDim2.new(1,-18,0.5,-6) closeB.BackgroundColor3=C.off closeB.BorderSizePixel=0 closeB.AutoButtonColor=false closeB.Text="x" closeB.TextColor3=Color3.new(1,1,1) closeB.Parent=header font(closeB,8)
	local body=Instance.new("ScrollingFrame") body.Size=UDim2.new(1,-8,1,-(HD+FT+2)) body.Position=UDim2.fromOffset(4,HD+1) body.BackgroundTransparency=1 body.BorderSizePixel=0 body.ScrollBarThickness=4 body.ScrollingDirection=Enum.ScrollingDirection.Y body.AutomaticCanvasSize=Enum.AutomaticSize.Y body.CanvasSize=UDim2.new() body.Parent=win
	local lay=Instance.new("UIListLayout",body) lay.Padding=UDim.new(0,3) lay.SortOrder=Enum.SortOrder.LayoutOrder
	local foot=Instance.new("TextLabel") foot.BackgroundTransparency=1 foot.Size=UDim2.new(1,0,0,FT) foot.Position=UDim2.new(0,0,1,-FT) foot.Text="by: sainn77x" foot.TextColor3=C.dim foot.Parent=win font(foot,6)

	mkToggle(body,1,"Silent Aim",function() return CFG.enabled end,function(v) CFG.enabled=v updateFov() end)
	mkToggle(body,2,"Blatant",function() return CFG.blatant end,function(v) CFG.blatant=v end)
	mkToggle(body,3,"Chams",function() return CFG.chams end,function(v) CFG.chams=v if not v then clearChams() else tickChams() end end)
	mkToggle(body,4,"Name Spoof",function() return CFG.nameSpoof end,function(v) CFG.nameSpoof=v if v then spoofName() end end)
	mkPartScroll(body,5)
	mkSlider(body,6,"Radius",function() return CFG.radius end,40,500,function(v) CFG.radius=v end)
	mkSlider(body,7,"Accuracy %",function() return CFG.accuracy end,10,100,function(v) CFG.accuracy=v end)
	mkToggle(body,8,"Team Check",function() return CFG.teamCheck end,function(v) CFG.teamCheck=v end)
	mkColors(body,9,"Enemy Cham",function(c) CFG.enemyColor=c end)
	mkColors(body,10,"Team Cham",function(c) CFG.teamColor=c end)

	minB.MouseButton1Click:Connect(function()
		SA.minimized=not SA.minimized
		if SA.minimized then body.Visible=false foot.Visible=false minB.Text="+" win.Size=UDim2.fromOffset(WW,HD)
		else win.Size=UDim2.fromOffset(WW,HH) body.Visible=true foot.Visible=true minB.Text="-" end
	end)
	closeB.MouseButton1Click:Connect(detach)
	local dragging,d0,p0=false,nil,nil
	header.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dragging=true d0=i.Position p0=win.Position end end)
	local drag=UIS.InputChanged:Connect(function(i) if dragging and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then local d=i.Position-d0 win.Position=UDim2.fromOffset(p0.X.Offset+d.X,p0.Y.Offset+d.Y) end end)
	local dragEnd=UIS.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dragging=false end end)
	return sg,{drag=drag,dragEnd=dragEnd}
end

install()
local sg,refs=build()
SA.gui=sg SA.obj=refs SA.detach=detach
shared.SilentAim=SA
loop()
updateFov()
tickChams()
