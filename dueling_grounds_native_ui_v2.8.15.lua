local __DUEL_SOURCE = [====[local factories = {}
factories.ui = (function()
return function()
    local UI = {windows = {}}
    local player = game:GetService("Players").LocalPlayer
    local parent = player:WaitForChild("PlayerGui")
    local http = game:GetService("HttpService")
    local input = game:GetService("UserInputService")
    local C = {bg=Color3.fromRGB(19,23,32), panel=Color3.fromRGB(31,37,49), text=Color3.fromRGB(241,245,249), muted=Color3.fromRGB(159,173,192), accent=Color3.fromRGB(46,118,210), green=Color3.fromRGB(27,133,96), danger=Color3.fromRGB(160,49,59)}
    local function new(class, p, props)
        local o = Instance.new(class)
        for k,v in pairs(props or {}) do o[k]=v end
        o.Parent=p
        return o
    end
    local function round(o,n) new("UICorner",o,{CornerRadius=UDim.new(0,n or 8)}) end
    local function pad(o,n) new("UIPadding",o,{PaddingLeft=UDim.new(0,n),PaddingRight=UDim.new(0,n),PaddingTop=UDim.new(0,n),PaddingBottom=UDim.new(0,n)}) end
    local function text(p,s,size,muted)
        return new("TextLabel",p,{BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,Text=tostring(s or ""),TextWrapped=true,TextSize=size or 15,Font=Enum.Font.Gotham,TextColor3=muted and C.muted or C.text,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center})
    end
    local function button(p,s,color)
        local b=new("TextButton",p,{Size=UDim2.new(1,0,0,36),BackgroundColor3=color or C.panel,BorderSizePixel=0,Text=tostring(s),TextColor3=C.text,TextSize=15,Font=Enum.Font.GothamMedium,TextWrapped=true,AutoButtonColor=true})
        round(b,7) return b
    end
    function UI:GetWindow(id) return self.windows[id] end
    function UI:CreateWindow(opt)
        local id=opt.Id
        local old=parent:FindFirstChild("DuelNativeUI") if old then old:Destroy() end
        local diag=parent:FindFirstChild("DuelStartupStatus") if diag then diag:Destroy() end
        local w={Alive=true,controls={},resources={},destroyers={},tabs={},id=id}
        UI.windows[id]=w
        local gui=new("ScreenGui",parent,{Name="DuelNativeUI",ResetOnSpawn=false,DisplayOrder=1100,IgnoreGuiInset=false,Enabled=true,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
        local root=new("Frame",gui,{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.new(0.92,0,0.83,0),BackgroundColor3=C.bg,BorderSizePixel=0,ClipsDescendants=true})
        round(root,12) new("UISizeConstraint",root,{MaxSize=Vector2.new(520,590)})
        local head=new("Frame",root,{Size=UDim2.new(1,0,0,58),BackgroundColor3=C.panel,BorderSizePixel=0,Active=true})
        local heading=text(head,opt.Title,20) heading.Position=UDim2.fromOffset(12,7) heading.Size=UDim2.new(1,-65,0,0)
        local sub=text(head,"NATIVE UI  ·  "..tostring(opt.Subtitle or ""),11,true) sub.Position=UDim2.fromOffset(12,33) sub.Size=UDim2.new(1,-65,0,0)
        local close=button(head,"X",C.danger) close.Size=UDim2.fromOffset(38,38) close.Position=UDim2.new(1,-48,0,10)
        local tabs=new("ScrollingFrame",root,{Position=UDim2.fromOffset(8,64),Size=UDim2.new(1,-16,0,43),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.X,ScrollingDirection=Enum.ScrollingDirection.X,ScrollBarThickness=3})
        new("UIListLayout",tabs,{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.LayoutOrder})
        local area=new("Frame",root,{Position=UDim2.fromOffset(8,113),Size=UDim2.new(1,-16,1,-151),BackgroundTransparency=1,ClipsDescendants=true})
        local notice=text(root,"준비 중",12,true) notice.Position=UDim2.new(0,10,1,-34) notice.Size=UDim2.new(1,-20,0,30) notice.AutomaticSize=Enum.AutomaticSize.None
        function w:Notify(o) if self.Alive then notice.Text=tostring(o.Title or "").." · "..tostring(o.Content or "") end end
        function w:Give(resource) table.insert(self.resources,resource) return resource end
        function w:OnDestroy(fn) table.insert(self.destroyers,fn) end
        function w:Destroy()
            if not self.Alive then return end
            self.Alive=false
            for _,fn in ipairs(self.destroyers) do pcall(fn) end
            for _,r in ipairs(self.resources) do pcall(function() if type(r)=="function" then r() elseif typeof(r)=="RBXScriptConnection" then r:Disconnect() elseif r.Destroy then r:Destroy() end end) end
            gui:Destroy() if UI.windows[id]==self then UI.windows[id]=nil end
        end
        close.Activated:Connect(function() w:Destroy() end)
        local start,origin,drag
        head.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then drag=i start=i.Position origin=root.Position end end)
        w:Give(input.InputChanged:Connect(function(i) if drag and (i==drag or (drag.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement)) then local d=i.Position-start root.Position=UDim2.new(origin.X.Scale,origin.X.Offset+d.X,origin.Y.Scale,origin.Y.Offset+d.Y) end end))
        w:Give(input.InputEnded:Connect(function(i) if i==drag then drag=nil end end))
        function w:GetTheme() return "NativeDark" end
        function w:ExportConfig()
            local a={} for k,c in pairs(self.controls) do if c.persist~=false then a[#a+1]={id=k,value=c:Get()} end end
            table.sort(a,function(x,y) return x.id<y.id end)
            return http:JSONEncode({native=1,controls=a})
        end
        function w:ImportConfig(raw)
            local ok,problem=pcall(function()
                local d=http:JSONDecode(raw) assert(d.native==1 and type(d.controls)=="table","이전 UI 설정 형식과 호환되지 않습니다")
                for _,v in ipairs(d.controls) do local c=self.controls[v.id] if c and c.persist~=false then c:Set(v.value,true) end end
            end) return ok,ok and "적용 완료" or tostring(problem)
        end
        local function path(name) return "duel_native_"..tostring(name)..".json" end
        function w:SaveConfig(name)
            local p=path(name) local ok,e=pcall(function() assert(type(writefile)=="function","파일 저장 미지원") writefile(p,self:ExportConfig()) end) return ok,ok and p or tostring(e)
        end
        function w:LoadConfig(name)
            local p=path(name) local ok,e=pcall(function() assert(type(readfile)=="function","파일 읽기 미지원") return readfile(p) end)
            if not ok then return false,tostring(e) end return self:ImportConfig(e)
        end
        local function activate(tab)
            for _,t in ipairs(w.tabs) do t.page.Visible=t==tab t.button.BackgroundColor3=t==tab and C.accent or C.panel end
        end
        function w:Tab(o)
            local t={}
            t.button=button(tabs,o.Title) t.button.Size=UDim2.fromOffset(78,36)
            t.page=new("ScrollingFrame",area,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=5,ScrollingDirection=Enum.ScrollingDirection.Y,Visible=false})
            pad(t.page,5) new("UIListLayout",t.page,{Padding=UDim.new(0,10),SortOrder=Enum.SortOrder.LayoutOrder})
            table.insert(w.tabs,t) t.button.Activated:Connect(function() activate(t) end) if #w.tabs==1 then activate(t) end
            function t:Section(s)
                local section={}
                local f=new("Frame",t.page,{Size=UDim2.new(1,-4,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundColor3=C.panel,BorderSizePixel=0})
                round(f,8) pad(f,10) new("UIListLayout",f,{Padding=UDim.new(0,7),SortOrder=Enum.SortOrder.LayoutOrder})
                text(f,s.Title,17)
                function section:Label(o) local l=text(f,o.Text,14,true) return {SetText=function(_,v) l.Text=tostring(v) end} end
                function section:Paragraph(o) text(f,o.Text,15) text(f,o.Content,13,true) end
                local function callback(o,v) if o.Callback then local ok,e=pcall(o.Callback,v) if not ok then w:Notify({Title="오류",Content=e}) warn(e) end end end
                function section:Button(o) local b=button(f,(o.Text or "").."  ·  "..(o.ActionText or "실행"),o.Style=="Danger" and C.danger or C.accent) b.Activated:Connect(function() callback(o) end) end
                local function base(o,default)
                    local c={value=default,disabled=o.Disabled==true,persist=o.Persist~=false} if o.Id then w.controls[o.Id]=c end
                    function c:Get() return self.value end
                    function c:Set(v,silent) self.value=v self:Render() if not silent then callback(o,v) end end
                    function c:SetDisabled(v) self.disabled=v==true self:Render() end
                    return c
                end
                function section:TextInput(o)
					text(f,o.Text,14)
					local c=base(o,tostring(o.Default or ""))
					local box=new("TextBox",f,{Size=UDim2.new(1,0,0,38),BackgroundColor3=C.bg,BorderSizePixel=0,Text="",TextColor3=C.text,TextSize=14,Font=Enum.Font.Gotham,ClearTextOnFocus=false,MultiLine=false,PlaceholderText=o.Placeholder or "",PlaceholderColor3=C.muted,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd})
					round(box,7) pad(box,8)
					local focused=false
					function c:Render()
						box.TextEditable=not self.disabled
						box.Text=o.Secret and not focused and self.value~="" and "저장된 주소 · 눌러서 수정" or tostring(self.value or "")
					end
					box.Focused:Connect(function() focused=true c:Render() end)
					box.FocusLost:Connect(function()
						local value=box.Text
						focused=false c:Set(value)
					end)
					c:Render()
					if o.Description then text(f,o.Description,12,true) end
					return c
                end
                function section:Toggle(o)
                    local c=base(o,o.Default==true) local b=button(f,"")
                    function c:Render() b.Text=o.Text..(self.value and "  ·  ON" or "  ·  OFF") b.BackgroundColor3=self.disabled and C.bg or (self.value and C.green or C.bg) end
                    b.Activated:Connect(function() if not c.disabled then c:Set(not c.value) end end) c:Render() if o.Description then text(f,o.Description,12,true) end return c
                end
                function section:Dropdown(o)
                    local c=base(o,o.Default) c.options=o.Options or {} local b=button(f,"",C.bg)
                    local function val(item) return type(item)=="table" and item.Value or item end
                    function c:Render() local label=tostring(self.value) for _,item in ipairs(self.options) do if val(item)==self.value then label=type(item)=="table" and (item.Label or label) or label break end end b.Text=o.Text.."  ·  "..label.."  ›" end
                    function c:SetOptions(items,silent) self.options=items or {} local found=false for _,item in ipairs(self.options) do if val(item)==self.value then found=true break end end if not found and #self.options>0 then self:Set(val(self.options[1]),silent) else self:Render() end end
                    b.Activated:Connect(function() if c.disabled or #c.options==0 then return end local n=0 for i,item in ipairs(c.options) do if val(item)==c.value then n=i break end end c:Set(val(c.options[n%#c.options+1])) end) c:Render() return c
                end
                function section:Slider(o)
                    local c=base(o,tonumber(o.Default) or o.Min) local r=new("Frame",f,{Size=UDim2.new(1,0,0,42),BackgroundTransparency=1})
                    local minus=button(r,"−",C.bg) minus.Size=UDim2.fromOffset(42,38)
                    local plus=button(r,"+",C.bg) plus.Size=UDim2.fromOffset(42,38) plus.Position=UDim2.new(1,-42,0,0)
                    local l=text(r,"",14) l.AutomaticSize=Enum.AutomaticSize.None l.Position=UDim2.fromOffset(46,0) l.Size=UDim2.new(1,-92,0,38) l.TextXAlignment=Enum.TextXAlignment.Center
                    function c:Render() l.Text=o.Text.."\n"..string.format("%.3g",self.value) end
                    local function change(sign) if not c.disabled then c:Set(math.clamp(c.value+sign*(o.Step or 1),o.Min,o.Max)) end end
                    minus.Activated:Connect(function() change(-1) end) plus.Activated:Connect(function() change(1) end) c:Render() return c
                end
                return section
            end
            return t
        end
        return w
    end
    return UI
end

end)()
factories.scope = (function()
return function(env)
	local M = {}
	function M.new()
		local scope = {alive = true, resources = {}, count = 0}
		function scope:Give(resource)
			local active = true
			local function release()
				if not active then return end
				active = false
				if self.resources[release] then self.resources[release] = nil self.count = self.count - 1 end
				pcall(function()
					if type(resource) == "function" then resource()
					elseif resource.Disconnect then resource:Disconnect()
					elseif resource.Destroy then resource:Destroy() end
				end)
			end
			if self.alive then self.resources[release] = true self.count = self.count + 1 else release() end
			return release
		end
		function scope:Destroy()
			if not self.alive then return end
			self.alive = false
			local pending = {}
			for release in pairs(self.resources) do pending[#pending + 1] = release end
			for _, release in ipairs(pending) do release() end
		end
		return scope
	end
	return M
end

end)()
factories.policy = (function()
return function(env)
	local M = {}
	function M.enemy(own, candidate, inMatch, sameMatch, enemyTeam, lobby)
		if candidate.self or candidate.dead or candidate.untargetable then return false end
		if own.group and candidate.group == own.group then return false end
		if inMatch then return sameMatch and enemyTeam end
		return lobby == true
	end
	function M.plan(s, options)
		if not s.ready or not s.target then return {state = "IDLE", move = "stop", reason = "상대 대기"} end
		if s.dodging then
			if s.dashFollowup and not s.threat and options.attack and options.dashAttack and not s.postureRecovery then
				return {state = "ATTACK", move = "stop", attack = s.dashFollowup, reason = "대시 후 사거리 확인 공격"}
			end
			return {state = "DODGE", move = "dodge", reason = "회피 동작 유지"}
		end
		local threat = s.threat
		if threat then
			local guardable = threat.blockable == true and threat.guardShatter ~= true and threat.unblockable ~= true
			local parryable = threat.parryable ~= false and threat.guardShatter ~= true and threat.unparryable ~= true
			if s.parrySafe and parryable and options.guard and s.canBlock then
				return {state = "BLOCK", move = "stop", reason = "진행 중 패링 창 유지"}
			end
			local blockSafe = guardable and threat.postureCost < s.posture * 0.8
			if s.skillNoticeWaiting then
				if s.blocking and blockSafe and options.guard and s.canBlock then return {state = "BLOCK", move = "stop", reason = "공격 관찰 중 기존 방어 유지"} end
				return {state = "RECOVER", move = s.skillMode == "Beginner" and "stop" or "away", reason = "공격 동작 확인 중"}
			end
			local lead = options.blockLead + s.latency + s.timingBias + (threat.preparing and 0.08 or 0)
			if s.skillParry == false then lead = math.max(lead, (s.skillGuardLead or 0) + s.latency)
			elseif s.parryLead and not s.blocking and not threat.preparing then lead = s.parryLead + math.max(0, s.timingBias) end
			if s.blocking then lead = math.max(lead, 0.3 + s.latency) end
			if blockSafe and options.guard and s.canBlock then
				if threat.eta <= lead then return {state = "BLOCK", move = "stop", reason = threat.preparing and "점프 공격 준비 동작 선제 방어" or "예상 타격 방어"} end
				return {state = "RECOVER", move = "space", reason = "방어 시점 대기"}
			end
			if threat.preparing then
				return {state = "RETREAT", move = "away", reason = "점프 공격 착지 전 이탈"}
			end
			if options.dodge and s.canDodge and s.safeDodge then
				if threat.eta <= math.max(0.12 + s.latency, options.dodgeLead) then
					return {state = "DODGE", move = "dodge", action = "dodge", reason = blockSafe and "방어 불가 상태 회피" or "위험 타격 회피"}
				end
				return {state = "RETREAT", move = "away", reason = "위험 타격 범위 이탈"}
			end
			if options.guard and s.canBlock and guardable and threat.eta <= lead then
				return {state = "BLOCK", move = "stop", reason = "회피 불가 · 최후 방어"}
			end
			return {state = "RETREAT", move = "away", reason = "방어·회피 재사용 대기"}
		end
		if s.skillOpeningWaiting then return {state = "RECOVER", move = "stop", reason = "빈틈 확인 중"} end
		if options.attack and options.ultimate ~= false and s.stunUltimate then
			return {state = "COUNTER", move = "stop", action = "StunUltimate", attack = s.stunUltimate, reason = s.stunUltimate.reason or "방어 파괴 후 궁극기 반격"}
		end
		if s.stunUltimatePending then
			return {state = "RECOVER", move = "stop", reason = "스턴 궁극기 발동 확인 대기"}
		end
		if options.attack and options.ultimate ~= false and options.movement ~= false and s.stunUltimateApproach then
			return {state = "APPROACH", move = "toward", reason = s.stunUltimateApproach.reason or "궁극기 사거리까지 접근"}
		end
		if s.stunUltimateWaiting then
			return {state = "RECOVER", move = "stop", reason = s.stunUltimateWaitReason or "X 스턴 동작 정보 확인"}
		end
		if options.attack and s.criticalReady and s.canCritical ~= false and not s.enemyDodging then
			if s.criticalApproach then return {state = "APPROACH", move = "toward", reason = "찌르기 사거리까지 접근"} end
			return {state = "COUNTER", move = "stop", action = "Critical", reason = "X 표시 상대 찌르기"}
		end
		if s.criticalWaiting then
			return {state = "RECOVER", move = s.criticalApproach and "toward" or "stop",
				reason = s.criticalApproach and "찌르기 거리 확보" or "찌르기 가능 상태·응답 대기"}
		end
		if s.dashWaiting then return {state = "DODGE", move = "dodge", reason = "추격 대시 동작 확인"} end
		if s.ownJumping then
			return {state = "RECOVER", move = "stop", attack = s.jumpFollowup, reason = s.jumpFollowup and "착지 공격 예약" or "점프 착지 대기"}
		end
		if s.feedbackWaiting then return {state = "RECOVER", move = "space", reason = "서버 공격 확인 대기"} end
		if s.postureRecovery and not s.safeCounter then
			return {state = "RETREAT", move = "away", reason = "자세 파괴를 피하기 위한 회복 거리 확보"}
		end
		if s.queueWaiting then return {state = "RECOVER", move = "space", reason = "방어 전환을 위한 공격 예약 대기"} end
		if s.blockRecovering or s.pending or not s.canAttack then
			return {state = "RECOVER", move = "space", reason = "행동 후딜레이 대기"}
		end
		if s.healthRatio < options.retreatHealth and s.postureRatio < 0.3 and not s.counter then
			return {state = "RETREAT", move = "away", reason = "체력·자세 회복 거리 확보"}
		end
		if s.enemyDodging then return {state = "RECOVER", move = "space", reason = "상대 무적 구간 대기"} end
		if s.enemyJumping and s.distance <= options.range then return {state = "RECOVER", move = "space", reason = "근거리 점프 공격에 대비"} end
		if not options.attack then return {state = "IDLE", move = "stop", reason = "방어·회피만 사용"} end
		if s.skillAttackWaiting then return {state = "RECOVER", move = "stop", reason = "공격 기회 판단 중"} end
		if s.pressureWaiting then return {state = "RECOVER", move = "stop", reason = "우세 상황 · 공격 압박 잠깐 완화"} end
		if s.dashOpportunity and options.dashAttack and options.dodge and options.movement then
			return {state = "APPROACH", move = "dodge", action = "Dash", reason = s.dashOpportunity.reason}
		end
		if options.antiParry ~= false and s.parryWait then return {state = "RECOVER", move = "space", reason = "상대 패링 직후 공격 간격 조절"} end
		if s.cadenceWaiting then return {state = "RECOVER", move = "space", reason = "반복 공격 간격에 대비"} end
		if s.ultimateSetup and (not s.predictedNext or s.predictedNext > 0.35) then
			return {state = "APPROACH", move = s.ultimateSetup, reason = "궁극기 타격 거리 확보"}
		end
		if s.jumpOpportunity then return {state = "ATTACK", move = "stop", action = "Jump", reason = s.jumpOpportunity.reason} end
		local attack = s.bestAttack
		if not attack then
			return {state = "APPROACH", move = s.obstructed and "side" or "toward", reason = s.obstructed and "장애물 우회" or "예측 공격 범위 진입"}
		end
		local exposure = attack.commit or attack.windup
		if s.predictedNext and s.predictedNext < exposure + options.blockLead and not s.counter then
			return {state = "RECOVER", move = "space", reason = "반복 공격 간격에 대비"}
		end
		return {state = s.counter and "COUNTER" or "ATTACK", move = "stop", action = attack.kind,
			attack = attack, reason = attack.reason or (s.counter and "상대 후딜레이 반격" or "예측 범위 안 공격")}
	end
	return M
end

end)()
factories.catalog = (function()
return function(env)
	local M = {weapons = {}, animations = {}, universal = {}, count = 0, knownCount = 0, cinematicCount = 0, errors = {}}
	local function idOf(animation) return animation and string.match(animation.AnimationId, "%d+") end
	local function equal(a, b)
		if a == b then return true end
		if type(a) ~= "table" or type(b) ~= "table" then return false end
		for key, value in pairs(a) do if not equal(value, b[key]) then return false end end
		for key in pairs(b) do if a[key] == nil then return false end end
		return true
	end
	local function sameAttack(a, b)
		return a.speed == b.speed and a.commit == b.commit and a.complete == b.complete and equal(a.impacts, b.impacts)
			and equal(a.raw.moveSpeedMarkers, b.raw.moveSpeedMarkers) and equal(a.raw.invincibilityMarkers, b.raw.invincibilityMarkers)
	end
	local function register(weapon, animation, meta)
		local id = idOf(animation)
		if not id then return end
		local old = weapon.animations[id]
		if not old then M.knownCount = M.knownCount + 1 end
		if old and old.kind == "attack" and meta.kind == "attack" then
			if sameAttack(old, meta) then
				meta = old.name < meta.name and old or meta
			else meta = {kind = "ambiguous", weapon = meta.weapon, name = "공유 공격", candidates = {old, meta}} end
		elseif old and old.kind == "ambiguous" and meta.kind == "attack" then
			old.candidates[#old.candidates + 1] = meta meta = old
		elseif old and (old.kind == "attack" or old.kind == "ambiguous") then return end
		weapon.animations[id] = meta
		local global = M.animations[id]
		if global == nil then M.animations[id] = meta
		elseif global and global.weapon == meta.weapon then M.animations[id] = meta
		else M.animations[id] = false end
	end
	local function cinematics(weapon, module, source)
		if typeof(module) ~= "Instance" or not module:IsA("ModuleScript") then return end
		for _, animation in ipairs(module:GetDescendants()) do
			if animation:IsA("Animation") then
				local id = idOf(animation)
				local meta = {kind = "cinematic", weapon = weapon.name, name = source}
				if id and not M.universal[id] then M.cinematicCount = M.cinematicCount + 1 M.universal[id] = meta end
				register(weapon, animation, meta)
			end
		end
	end
	local function actionSet(weapon, set, source)
		for name, pair in pairs(set or {}) do
			if type(pair) == "table" then
				cinematics(weapon, pair.action, source .. ":" .. name)
				cinematics(weapon, pair.reaction, source .. ":" .. name .. ":reaction")
			end
		end
	end
	local function reactions(weapon, name, data)
		if type(data) ~= "table" or type(data.timeMarkers) ~= "table" then return end
		local meta = {kind = "stagger", name = name, weapon = weapon and weapon.name, raw = data}
		local animations = data.animations or {data.animation}
		for _, animation in pairs(animations) do
			local id = idOf(animation)
			if id then
				if weapon then register(weapon, animation, meta)
				else M.universal[id] = meta end
			end
		end
	end
	function M:AddWeapon(name, info)
		if type(info) ~= "table" or type(info.BasicAttackTypes) ~= "table" then return end
		local weapon = {name = name, info = info, attacks = {}, animations = {}}
		self.weapons[name] = weapon
		for attackName, data in pairs(info.BasicAttackTypes) do
			if type(data) == "table" and data.animation and type(data.impacts) == "table" then
				local markers = data.timeMarkers or {}
				local meta = {name = attackName, weapon = name, raw = data, impacts = data.impacts,
					speed = data.attackSpeedMultiplier or 1, complete = markers.complete or 1,
					commit = markers.canCancel or markers.complete or 1, kind = "attack"}
				if attackName == "JumpAttack" and type(info.RootColliderRadius) == "number" and info.RootColliderRadius > 0 then
					meta.defenseImpacts = {}
					for index, impact in ipairs(data.impacts) do
						local source = impact.impactInfo
						if source and (not source.hitboxCFrame or not source.hitboxSize) then

							local copy, geometry = {}, {}
							for key, value in pairs(impact) do copy[key] = value end
							for key, value in pairs(source) do geometry[key] = value end
							local reach = math.min(8, info.RootColliderRadius * 2)
							geometry.hitboxCFrame = CFrame.new(0, 0, -reach / 2)
							geometry.hitboxSize = Vector3.new(reach * 2, reach + 1, reach * 2)
							copy.impactInfo, copy.estimated = geometry, true
							meta.defenseImpacts[index] = copy
						else meta.defenseImpacts[index] = impact end
					end
				end
				weapon.attacks[attackName] = meta
				register(weapon, data.animation, meta)
				if idOf(data.animation) then self.count = self.count + 1 end
			end
		end
		local function add(animation, kind)
			local id = idOf(animation)
			if id then
				local meta = {kind = kind, weapon = name, name = kind, complete = kind == "dodge" and 0.47 or 10}
				register(weapon, animation, meta)
			end
		end
		add(info.BlockAnimation, "block")
		add(info.DodgeForwardAnimation, "dodge")
		add(info.DodgeBackwardAnimation, "dodge")
		add(info.JumpPrepareAttackAnimation, "jumpPrepare")
		add(info.JumpAnimation, "jump")
		for reaction, module in pairs(info.StaggerTypes or {}) do
			local data = module
			if typeof(module) == "Instance" then
				local ok, value = pcall(env.requireGame, module)
				data = ok and value or nil
			end
			reactions(weapon, reaction, data)
		end
		for _, key in ipairs({"IdleAnimation", "EquipAnimation", "UnequipAnimation", "JumpCrouchAnimation"}) do add(info[key], "passive") end
		if info.RunAnimationSet then
			for _, animation in ipairs(info.RunAnimationSet:GetChildren()) do if animation:IsA("Animation") then add(animation, "passive") end end
		end
		actionSet(weapon, info.CriticalStrikes, "CriticalStrike")
		actionSet(weapon, info.UltimateAbilities, "Ultimate")
		local folder = info.WeaponModuleReference and info.WeaponModuleReference:FindFirstChild("Cosmetics")
		if folder then
			for _, module in ipairs(folder:GetChildren()) do
				if module:IsA("ModuleScript") then
					local ok, cosmetic = pcall(env.requireGame, module)
					if ok and type(cosmetic) == "table" then
						actionSet(weapon, {CriticalStrike = cosmetic.CriticalStrike, Ultimate = cosmetic.UltimateAbility}, module.Name)
					else self.errors[#self.errors + 1] = name .. "/" .. module.Name end
				end
			end
		end
	end
	function M:Track(animation, weaponName)
		local id = idOf(animation)
		if not id then return nil end
		local weapon = self.weapons[weaponName or ""]
		if weapon then return weapon.animations[id] or self.universal[id] end
		return self.universal[id] or self.animations[id] or nil
	end
	function M:Attack(weaponName, attackName)
		local weapon = self.weapons[weaponName or ""]
		return weapon and weapon.attacks[attackName]
	end
	function M:Load()
		for _, module in ipairs(env.weapons:GetChildren()) do
			if module:IsA("ModuleScript") and module:FindFirstChild("BasicAttackTypes") then
				local ok, value = pcall(env.requireGame, module)
				if ok and type(value) == "table" then self:AddWeapon(module.Name, value.WeaponInfo)
				else self.errors[#self.errors + 1] = module.Name end
			end
		end
		for _, animation in ipairs(env.defaultAnimations:GetChildren()) do
			if animation:IsA("Animation") and string.find(animation.Name, "Dodge", 1, true) then
				local id = idOf(animation)
				if id then self.universal[id] = {kind = "dodge", name = animation.Name, complete = 0.47} end
			end
			if animation:IsA("Animation") and animation.Name == "Jump" then
				local id = idOf(animation)
				if id then self.universal[id] = {kind = "jump", name = "Jump", complete = 0.6} end
			end
			if animation:IsA("Animation") and (animation.Name == "Idle" or animation.Name == "DefaultPose" or animation.Name == "JumpCrouch") then
				local id = idOf(animation)
				if id then self.universal[id] = {kind = "passive", name = animation.Name} end
			end
		end
		if env.staggerAnimations then
			for _, animation in ipairs(env.staggerAnimations:GetDescendants()) do
				if animation:IsA("Animation") then
					local id = idOf(animation)
					if id and not self.universal[id] then self.universal[id] = {kind = "stagger", name = animation.Name} end
				end
			end
			for _, module in ipairs(env.staggerAnimations:GetChildren()) do
				if module:IsA("ModuleScript") then
					local ok, data = pcall(env.requireGame, module)
					if ok then reactions(nil, module.Name, data) end
				end
			end
		end
	end
	return M
end

end)()
factories.geometry = (function()
return function(env)
	local M = {}
	function M.flat(v) return Vector3.new(v.X, 0, v.Z) end
	function M.unit(v)
		local flat = M.flat(v)
		return flat.Magnitude > 0.01 and flat.Unit or Vector3.zero
	end
	function M.predict(position, velocity, seconds)
		local dt = math.max(0, math.min(0.32, seconds))
		local speed = velocity.Magnitude
		if speed > 65 then velocity = velocity * (65 / speed) end
		return position + velocity * dt
	end
	function M.dodgeTravel(scale, seconds)
		local dt = math.max(0, math.min(7 / 15, seconds))
		return (40 * dt - 30 * dt * dt) * (scale or 1)
	end
	function M.inside(frame, size, point, radius, height)
		local p = frame:PointToObjectSpace(point)
		return math.abs(p.X) <= size.X / 2 + radius and math.abs(p.Z) <= size.Z / 2 + radius
			and math.abs(p.Y) <= size.Y / 2 + height
	end
	function M.hit(impact, attackerFrame, attackerVelocity, victimPosition, victimVelocity, seconds, radius)
		local info = impact.impactInfo
		if not info or not info.hitboxCFrame or not info.hitboxSize then return false end
		local position = M.predict(attackerFrame.Position, attackerVelocity, seconds)
		local frame = (attackerFrame + (position - attackerFrame.Position)) * info.hitboxCFrame
		local victim = M.predict(victimPosition, victimVelocity, seconds)
		return M.inside(frame, info.hitboxSize, victim, radius or 1.4, 2), frame, info.hitboxSize, victim
	end
	function M.hitRadius(info)
		if not info or not info.hitboxCFrame or not info.hitboxSize then return nil end
		local size = info.hitboxSize
		local best = 0
		for _, x in ipairs({-size.X / 2, size.X / 2}) do
			for _, y in ipairs({-size.Y / 2, size.Y / 2}) do
				for _, z in ipairs({-size.Z / 2, size.Z / 2}) do
					local corner = info.hitboxCFrame * Vector3.new(x, y, z)
					best = math.max(best, corner.Magnitude)
				end
			end
		end
		return best
	end
	function M.near(impact, attackerFrame, attackerVelocity, victimPosition, victimVelocity, seconds, radius)
		local info = impact.impactInfo
		local reach = M.hitRadius(info)
		if not reach then return false end
		local position = M.predict(attackerFrame.Position, attackerVelocity, seconds)
		local victim = M.predict(victimPosition, victimVelocity, seconds)
		local frame = attackerFrame + (position - attackerFrame.Position)
		local localVictim = info.hitboxCFrame:PointToObjectSpace(frame:PointToObjectSpace(victim))
		local margin = (radius or 1.4) + 1
		if math.abs(localVictim.Z) > info.hitboxSize.Z / 2 + margin then return false end
		return (victim - position).Magnitude <= reach + (radius or 1.4)
	end
	function M.speedAt(meta, marker)
		local speed, last = 0, -math.huge
		for time, value in pairs(meta.raw.moveSpeedMarkers or {}) do
			if type(time) == "number" and time <= marker and time > last then speed, last = value, time end
		end
		return speed
	end
	function M.lunge(meta, untilMarker, fromMarker, playbackSpeed, maximum)
		fromMarker = math.max(0, fromMarker or 0)
		if untilMarker <= fromMarker then return 0 end
		local times = {fromMarker, untilMarker}
		for time in pairs(meta.raw.moveSpeedMarkers or {}) do
			if type(time) == "number" and time > fromMarker and time < untilMarker then times[#times + 1] = time end
		end
		table.sort(times)
		local distance = 0
		for index = 1, #times - 1 do distance = distance + math.max(0, M.speedAt(meta, times[index])) * (times[index + 1] - times[index]) / (playbackSpeed or meta.speed) end
		return math.min(maximum or 6, distance)
	end
	return M
end

end)()
factories.timing = (function()
return function(env)
	local M = {}
	local function finite(value)
		return type(value) == "number" and value == value and math.abs(value) < math.huge
	end
	function M:QueueDelay(h)
		local action = h.ActionManager.CurrentAction
		if not action or action.CanCancel or action.CanChainBasicAttack then return 0 end
		if action.IsPaused then return nil end
		local time = action.ActionTime
		if action.ActionType == "Dodge" and finite(time) then return math.max(0, 4 / 15 - time) end
		local info = action.AttackInfo
		if info and info.timeMarkers then
			local cancel = info.timeMarkers.canCancel or info.timeMarkers.complete
			local speed = action.AttackSpeedMultiplier or info.attackSpeedMultiplier or 1
			if not finite(cancel) or not finite(speed) or speed <= 0 then return nil end
			if action.IsConfirmed and finite(time) and finite(action._confirmTime) and finite(action._animPredictionLength) then
				return math.max(0, action._confirmTime + cancel / speed - action._animPredictionLength - time)
			end
			if action.IsImpactPaused then return nil end
			local position = action.AnimationTrack and action.AnimationTrack.TimePosition
			if finite(position) then return math.max(0, (cancel - position) / speed) end
		end
		local stagger = action.StaggerInfo
		if stagger and not action.RequiresServerComplete and finite(time) then
			local cancel = stagger.timeMarkers and stagger.timeMarkers.canCancel
			local duration = action.Properties and action.Properties.staggerDuration or 1
			if finite(cancel) and finite(duration) then
				local remaining = cancel * math.max(0.05, math.min(2, duration)) - time
				if finite(stagger.canChainBasicAttackIn) then remaining = math.min(remaining, stagger.canChainBasicAttackIn - time) end
				return math.max(0, remaining)
			end
		end
	end
	function M:CanPreserveParry(h, threats, latency)
		local block = h.ActionManager.BlockAction
		if not h.IsParrying or not block or block._isReleasing
			or not finite(block._parryDuration) or not finite(block.ActionTime) then return false, 0 end
		local remaining = math.max(0, block._parryDuration - block.ActionTime)
		local first = threats[1]
		if not first then return false, remaining end
		for _, threat in ipairs(threats) do
			if threat.eta <= first.eta + 0.07 then
				if not threat.parryable or threat.unparryable or threat.guardShatter or threat.eta + latency + 0.02 >= remaining then return false, remaining end
			end
		end
		return true, remaining
	end
	return M
end

end)()
factories.memory = (function()
return function(env)
	local M = {profiles = {}, order = {}}
	local function blend(old, value, alpha) return old and old + (value - old) * alpha or value end
	function M:Profile(key)
		key = tostring(key)
		if not self.profiles[key] then
			if #self.order >= 64 then self.profiles[table.remove(self.order, 1)] = nil end
			self.order[#self.order + 1] = key
			self.profiles[key] = {attacks = 0, frequencies = {}, timingBias = 0, missRate = 0, blockRate = 0,
				contacts = 0, misses = 0, defense = 0, hitsTaken = 0, radiusMargin = 0}
		end
		return self.profiles[key]
	end
	function M:ObserveAttack(key, name, now)
		local p = self:Profile(key)
		local interval = p.lastAttack and now - p.lastAttack
		if interval and interval >= 0.15 and interval <= 5 then
			local old = p.interval or interval
			p.interval = blend(p.interval, interval, 0.25)
			p.variance = blend(p.variance, (interval - old) ^ 2, 0.25)
			p.samples = (p.samples or 0) + 1
		end
		p.lastAttack, p.attacks = now, p.attacks + 1
		p.frequencies[name] = (p.frequencies[name] or 0) + 1
		if p.attacks % 100 == 0 then for k, v in pairs(p.frequencies) do p.frequencies[k] = math.ceil(v / 2) end end
	end
	function M:ResetTiming(key)
		local p = self.profiles[tostring(key)]
		if p then p.lastAttack, p.interval, p.variance, p.samples = nil, nil, nil, 0 end
	end
	function M:PredictNext(key, now)
		local p = self:Profile(key)
		if (p.samples or 0) < 3 or not p.interval or (p.variance or 0) > p.interval * p.interval * 0.2 then return nil end
		local remaining = p.lastAttack + p.interval - now
		return remaining > 0 and remaining < 1 and remaining or nil
	end
	function M:AttackProfile(key, attack)
		local p = self:Profile(key)
		p.attackResults, p.attackOrder = p.attackResults or {}, p.attackOrder or {}
		if not p.attackResults[attack] then
			if #p.attackOrder >= 16 then p.attackResults[table.remove(p.attackOrder, 1)] = nil end
			p.attackOrder[#p.attackOrder + 1] = attack
			p.attackResults[attack] = {samples = 0, missRate = 0, defenseSamples = 0, parryRate = 0}
		end
		return p.attackResults[attack]
	end
	function M:OffenseDefense(key, result, attack, now)
		local p, a = self:Profile(key), self:AttackProfile(key, attack)
		local parried = result:find("Parry", 1, true) ~= nil
		p.defenseSamples = (p.defenseSamples or 0) + 1
		p.parryRate = blend(p.defenseSamples > 1 and p.parryRate or nil, parried and 1 or 0, 0.3)
		a.defenseSamples = a.defenseSamples + 1
		a.parryRate = blend(a.defenseSamples > 1 and a.parryRate or nil, parried and 1 or 0, 0.3)
		if parried then
			p.parryStreak = math.min(4, p.lastParried and now - p.lastParried < 3 and (p.parryStreak or 0) + 1 or 1)
			p.lastParried, p.lastParriedAttack = now, attack
			a.avoidUntil = now + math.min(1.2, 0.25 + p.parryStreak * 0.2)
		elseif result == "GetHit" then p.parryStreak = 0 a.avoidUntil = nil end
	end
	function M:AttackResult(key, contact, reason, attack)
		local p = self:Profile(key)
		p.missRate = blend(p.missRate, contact and 0 or 1, 0.22)
		if contact then p.contacts = p.contacts + 1 p.radiusMargin = math.max(0, p.radiusMargin - 0.1)
		else
			p.misses = p.misses + 1
			if reason == "거리 이탈" or reason == "범위 이탈" then p.radiusMargin = math.min(1.4, p.radiusMargin + 0.2) end
		end
		if attack then
			local result = self:AttackProfile(key, attack)
			result.samples = result.samples + 1
			result.missRate = blend(result.samples > 1 and result.missRate or nil, contact and 0 or 1, 0.3)
		end
		if contact then p.lastFailure = nil else p.lastFailure = reason end
	end
	function M:DefenseResult(key, result, requested)
		local p = self:Profile(key)
		if result == "GetHit" then
			p.hitsTaken = p.hitsTaken + 1
			if requested then p.timingBias = math.min(0.1, p.timingBias + 0.012) end
		elseif result == "Block" or result == "Parry" or result == "Dodge" then
			p.defense = p.defense + 1
			if result == "Parry" then p.timingBias = math.max(-0.03, p.timingBias - 0.003) end
		end
	end
	return M
end

end)()
factories.katana = (function()
return function(env)
	local memory = env.memory
	local M = {}
	local function guardBreak(s)
		if not s.record.blocking or (s.record.parryRemaining or 0) > 0 then return false end
		local posture = s.h.OriginalModel:GetAttribute("Posture") or 0
		local maximum = s.h.OriginalModel:GetAttribute("MaxPosture") or 125
		local enemy = s.record.character and s.record.character:GetAttribute("Posture") or math.huge
		local history = memory:AttackProfile(s.record.key, s.meta.weapon .. ":" .. s.meta.name)
		local parryRisk = history.defenseSamples >= 2 and history.parryRate >= 0.5
		return posture > maximum * 0.55 and s.posture >= enemy and not parryRisk
	end
	function M:Evaluate(s)
		local window = math.max(s.record.recovery or 0, s.record.criticalRemaining or 0)
		local opening = not s.record.blocking and window > s.windup + 0.08
		if s.kind == "Ultimate" then
			return s.trigger and opening and window > s.windup + s.latency + 0.08, 1.1, "카타나 궁극기 반격 기회"
		end
		if s.kind == "Heavy" then
			local pressure = guardBreak(s)
			return opening or pressure, opening and 0.9 or 0.15,
				pressure and "카타나 가드 파괴 강공격 기회" or "카타나 강공격 반격"
		end
		local bonus = 0.35 - math.max(0, s.commit - s.windup) * 0.3
		if s.meta.name == "Light02" then bonus = bonus + 0.12 end
		if s.meta.name == "Light03" and not opening then bonus = bonus - 0.2 end
		if s.record.blocking then bonus = bonus - 0.2 end
		return true, bonus, opening and "카타나 약공격 반격" or "카타나 사거리 공격"
	end
	function M:Spacing(h, target, options)
		local meta = env.catalog:Attack("Katana", h.ActionManager._nextLightAttackName or "Light01")
		local info = meta and meta.impacts[1] and meta.impacts[1].impactInfo
		if not info or not info.hitboxCFrame or not info.hitboxSize then return nil end
		local reach = -info.hitboxCFrame.Position.Z + info.hitboxSize.Z / 2
		local edge = math.max(2.5, math.min(options.range - 0.3, reach - 0.6))
		local profile = memory:Profile(target.key)
		local now = env.now and env.now() or 0
		if options.dashAttack ~= true and (profile.defenseSamples or 0) >= 4 and (profile.parryRate or 0) >= 0.55
			and profile.lastParried and now - profile.lastParried < 6 and (target.recovery or 0) <= 0 then
			local enemy = env.catalog:Attack(target.weapon, "Light01")
			local box = enemy and enemy.impacts[1] and enemy.impacts[1].impactInfo
			if box and box.hitboxCFrame and box.hitboxSize then
				edge = math.max(edge, math.min(14, -box.hitboxCFrame.Position.Z + box.hitboxSize.Z / 2 + 2.2))
			end
		end
		return {minimum = math.max(2, edge - 0.55), maximum = edge + 0.2,
			side = (profile.parryStreak or 0) % 2 == 0 and 1 or -1}
	end
	function M:ParryLead(h, latency, options)
		if latency > 0.1 then return nil end
		local strength = math.max(0, math.min(1, h.ActionManager._blockStrength or 1))
		local duration = 2 / 15 + 0.1 * strength
		return math.max(0.065, math.min(options.blockLead + latency, duration - latency - 0.025))
	end
	return M
end

end)()
factories.weaponModes = (function()
return function(env)
	local catalog, memory = env.catalog, env.memory
	local profiles = {
		Katana = {label = "카타나", margin = 0.6, band = 0.55},
		Daggers = {label = "단검", margin = 1.05, band = 0.45, light = 0.55, commitment = 0.5, heavy = -0.15},
		Naginata = {label = "나기나타", margin = 0.75, band = 0.65, light = 0.28, commitment = 0.55, heavy = 0.3},
		Gauntlets = {label = "건틀릿", margin = 1.2, band = 0.5, light = 0.48, commitment = 0.4, heavy = 0.45},
		Kusarigama = {label = "사슬낫", margin = 0.8, band = 0.65, light = 0.25, commitment = 0.55, heavy = 0.55},
		Warhammer = {label = "전쟁 망치", margin = 0.85, band = 0.6, light = 0.15, commitment = 0.8, heavy = 0.65},
		CurvedBlades = {label = "쌍곡검", margin = 0.9, band = 0.5, light = 0.48, commitment = 0.5, heavy = 0.1},
		BoStaff = {label = "봉", margin = 0.75, band = 0.6, light = 0.38, commitment = 0.45, heavy = 0.25},
	}
	for name, profile in pairs(profiles) do profile.name = name end
	local M = {profiles = profiles}
	function M:Resolve(h)
		local name = h and h.EquippedWeapon
		if type(name) ~= "string" or not catalog.weapons[name] then return nil end
		if not profiles[name] then
			profiles[name] = {name = name, label = name, margin = 0.8, band = 0.6,
				light = 0.3, commitment = 0.5, heavy = 0.1}
		end
		return profiles[name]
	end
	function M:Reach(meta)
		local reach
		for _, impact in ipairs(meta and meta.impacts or {}) do
			local info = impact.impactInfo
			if info and info.hitboxCFrame and info.hitboxSize then
				local value = -info.hitboxCFrame.Position.Z + info.hitboxSize.Z / 2
				if value == value and value > 0 and value < math.huge then reach = math.min(reach or value, value) end
			end
		end
		return reach
	end
	function M:Options(h, options)
		if options.autoWeaponRange == false or not self:Resolve(h) then return options end
		local reach
		for name, meta in pairs(catalog.weapons[h.EquippedWeapon].attacks) do
			if name:match("^Light") or options.heavy and name:match("^Heavy") or options.ultimate and name == "Ultimate" then
				local value = self:Reach(meta)
				if value then reach = math.max(reach or value, value) end
			end
		end
		if not reach then return options end
		local result = {}
		for key, value in pairs(options) do result[key] = value end
		result.range = math.max(3, math.min(18, reach + 0.75))
		return result
	end
	function M:Evaluate(s)
		local mode = s.mode or self:Resolve(s.h)
		if not mode then return true, 0 end
		if mode.name == "Katana" then return env.katana:Evaluate(s) end
		local window = math.max(s.record.recovery or 0, s.record.criticalRemaining or 0)
		local opening = not s.record.blocking and window > s.windup + 0.08
		local committedOpening = opening and window > s.commit + 0.08
		local enemyPosture = s.record.character and s.record.character:GetAttribute("Posture") or math.huge
		local posture = s.h.OriginalModel:GetAttribute("Posture") or 0
		local maximum = s.h.OriginalModel:GetAttribute("MaxPosture") or 125
		local guard = s.record.blocking and (s.record.parryRemaining or 0) <= 0
		local guardBreak = guard and s.posture >= enemyPosture
		local history = memory:Profile(s.record.key)
		local pressure = guard and posture > maximum * 0.6 and (history.defenseSamples or 0) < 2
		local enemyReach = self:Reach(catalog:Attack(s.record.weapon, "Light01"))
		local outside = enemyReach and s.record.distance > enemyReach + 1 and not s.record.attackEta
			and not s.record.dodging and not s.record.jumping
		if s.kind == "Ultimate" then
			local catch = not s.record.dodging and (s.record.dodgeRecovery or 0) > s.windup + 0.08
			return s.trigger and (opening and window > s.windup + s.latency + 0.08 or guardBreak or catch),
				1, mode.label .. " 궁극기 반격"
		end
		if s.kind == "Heavy" then
			local allowed = committedOpening or guardBreak and posture > maximum * 0.55
			if mode.name == "Daggers" or mode.name == "CurvedBlades" then
				allowed = allowed or opening and window > (s.lastHit or s.windup) + 0.1
			elseif mode.name == "Gauntlets" then allowed = allowed or pressure
			elseif mode.name == "Kusarigama" then
				local lightReach = self:Reach(catalog:Attack(mode.name, "Light01"))
				allowed = allowed or outside and lightReach and s.record.distance > lightReach + 0.35
			elseif mode.name == "Naginata" or mode.name == "BoStaff" then
				allowed = allowed or outside and opening
			elseif mode.name == "Warhammer" then allowed = allowed or pressure and window > s.windup + 0.1 end
			return allowed == true, (mode.heavy or 0) + (committedOpening and 0.55 or 0), mode.label .. " 강공격 기회"
		end
		local bonus = (mode.light or 0.3) - math.max(0, s.commit - s.windup) * (mode.commitment or 0.5)
		if mode.name == "Daggers" or mode.name == "CurvedBlades" then
			local multi = #(s.meta.impacts or {}) > 1
			if multi then
				local full = window > (s.lastHit or s.windup) + 0.08 and not s.record.blocking
				bonus = bonus + (full and 0.45 or -0.3)
				if (s.contacts or 0) < #s.meta.impacts then bonus = bonus - 0.35 end
			elseif mode.name == "Daggers" then bonus = bonus + 0.12 end
		elseif mode.name == "Gauntlets" and guard then bonus = bonus + math.min(0.35, s.posture / 100)
		elseif mode.name == "Warhammer" then bonus = bonus + (committedOpening and 0.65 or -0.15)
		elseif mode.name == "Naginata" or mode.name == "BoStaff" or mode.name == "Kusarigama" then
			if outside then bonus = bonus + 0.25 end
			if s.meta.name == "Light03" and not committedOpening then bonus = bonus - 0.2 end
		end
		if s.record.blocking then bonus = bonus - 0.2 end
		return true, bonus, mode.label .. (opening and " 약공격 반격" or " 사거리 공격")
	end
	function M:Spacing(h, target, options)
		local mode = self:Resolve(h)
		if not mode then return nil end
		if mode.name == "Katana" then return env.katana:Spacing(h, target, options) end
		local manager = h.ActionManager
		local meta = catalog:Attack(mode.name, manager._nextLightAttackName or "Light01") or catalog:Attack(mode.name, "Light01")
		local reach = self:Reach(meta)
		if not reach then return nil end
		local edge = math.max(2.5, math.min(options.range - 0.3, reach - mode.margin))
		local profile = memory:Profile(target.key)
		local now = env.now and env.now() or 0
		if options.dashAttack ~= true and (profile.defenseSamples or 0) >= 4 and (profile.parryRate or 0) >= 0.55
			and profile.lastParried and now - profile.lastParried < 6 and (target.recovery or 0) <= 0 then
			local enemy = self:Reach(catalog:Attack(target.weapon, "Light01"))
			if enemy then edge = math.max(edge, math.min(options.range - 0.3, enemy + 2.2)) end
		end
		return {minimum = math.max(2, edge - mode.band), maximum = edge + 0.2,
			side = (profile.parryStreak or 0) % 2 == 0 and 1 or -1}
	end
	function M:ParryLead(h, latency, options)
		if not self:Resolve(h) then return nil end
		return env.katana:ParryLead(h, latency, options)
	end
	return M
end

end)()

factories.perception = (function()
return function(env)
	local G, catalog, memory = env.geometry, env.catalog, env.memory
	local scope = env.scope.new()
	local M = {records = {}, count = 0, omitted = 0, scope = scope, sequence = 0, revision = 0}
	local unknown, unknownOrder = {}, {}
	M.observed, M.cinematics = 0, 0
	local function wake(record)
		record.reconcileAt = 0 M.revision = M.revision + 1
	end
	local function keyOf(character)
		return tostring(character:GetAttribute("UserId") or character:GetAttribute("UniqueCharacterId") or character)
	end
	function M:Remove(part)
		local record = self.records[part]
		if not record then return end
		record.scope:Destroy()
		self.records[part], self.count = nil, self.count - 1
	end
	function M:Add(part)
		if self.records[part] or not part:IsA("BasePart") then return end
		if self.count >= 96 then self.omitted = self.omitted + 1 return end
		local character = part:FindFirstAncestorWhichIsA("Model")
		if not character then return end
		self.records[part] = {part = part, character = character, key = keyOf(character),
			scope = env.scope.new(), tracks = {}, velocity = Vector3.zero, reconcileAt = 0}
		local record = self.records[part]
		record.scope:Give(part:GetAttributeChangedSignal("OpenForCritical"):Connect(function()
			record.criticalSince = part:GetAttribute("OpenForCritical") == true and env.now() or nil
			wake(record)
		end))
		record.scope:Give(character:GetAttributeChangedSignal("EquippedWeapon"):Connect(function() wake(record) end))
		record.scope:Give(character:GetAttributeChangedSignal("IsBlocking"):Connect(function()
			if character:GetAttribute("IsBlocking") == true then record.guardStarted, record.guardReleased = env.now(), nil
			else record.guardReleased = env.now() end
			wake(record)
		end))
		self.count = self.count + 1
	end
	local function classify(record, track)
		local meta = catalog:Track(track.Animation, record.weapon)
		return meta, meta and (meta.candidates or {meta})
	end
	local function identity(record)
		local handler = env.characters and env.characters:GetCharacterHandler(record.character)
		record.handler = handler
		local raw = record.character:GetAttribute("EquippedWeapon")
		local name = type(raw) == "string" and raw:gsub("^%*", "") or nil
		if not catalog.weapons[name or ""] then name = handler and handler.EquippedWeapon or nil end
		local weapon = handler and handler.WeaponToHandler and handler.WeaponToHandler[name or ""]
		local source = weapon and weapon.WeaponInstance
		local cosmetic = source and source:GetAttribute("CurrentCosmetic") or weapon and weapon.CurrentCosmetic
		if source ~= record.cosmeticSource then
			if record.releaseCosmetic then record.releaseCosmetic() end
			record.cosmeticSource = source
			record.releaseCosmetic = source and record.scope:Give(source:GetAttributeChangedSignal("CurrentCosmetic"):Connect(function() wake(record) end)) or nil
		end
		if record.weapon ~= name or record.cosmetic ~= cosmetic then
			if record.weapon and record.weapon ~= name then memory:ResetTiming(record.key) end
			record.weapon, record.cosmetic = name, cosmetic
			for track, entry in pairs(record.tracks) do
				entry.meta, entry.metas = classify(record, track)
				if not entry.meta then record.tracks[track] = nil end
			end
			wake(record)
		end
	end
	local function noteUnknown(record, track)
		if not track.Priority or track.Priority.Value < Enum.AnimationPriority.Action.Value or track.Priority.Value > Enum.AnimationPriority.Action4.Value then return end
		local id = track.Animation and track.Animation.AnimationId
		if type(id) ~= "string" then return end
		local key = tostring(record.weapon) .. ":" .. tostring(record.cosmetic) .. ":" .. id
		if unknown[key] then return end
		if #unknownOrder >= 32 then unknown[table.remove(unknownOrder, 1)] = nil end
		unknownOrder[#unknownOrder + 1] = key unknown[key] = true
	end
	local function addTrack(record, track, now, played)
		identity(record)
		local meta, metas = classify(record, track)
		if not meta then noteUnknown(record, track) if played then wake(record) end return end
		if record.tracks[track] and not played then return end
		M.sequence = M.sequence + 1
		M.revision = M.revision + 1
		record.tracks[track] = {track = track, meta = meta, metas = metas, sequence = M.sequence, observed = now}
		local began = now - track.TimePosition / math.max(0.01, track.Speed)
		if meta.kind == "block" then record.guardStarted = record.guardStarted or began
		elseif meta.kind == "dodge" then record.dodgeStarted = began
		elseif meta.kind == "stagger" and (meta.name == "GetHit" or meta.name == "Block" or meta.name:find("Parry", 1, true)) then
			record.lastReaction = {name = meta.name, at = now, sequence = M.sequence}
		end
		M.observed = M.observed + 1
		if meta.kind == "cinematic" then M.cinematics = M.cinematics + 1 end
		if meta.kind == "attack" or meta.kind == "ambiguous" then memory:ObserveAttack(record.key, meta.name, now) end
	end
	local function attach(record, now)
		local animator = record.handler and record.handler.Animator or record.character:FindFirstChildWhichIsA("Animator", true)
		if animator == record.animator then return end
		if record.releaseAnimator then record.releaseAnimator() record.releaseAnimator = nil end
		record.animator, record.tracks = animator, {}
		if animator then
			record.releaseAnimator = record.scope:Give(animator.AnimationPlayed:Connect(function(track)
				if scope.alive then addTrack(record, track, env.now(), true) end
			end))
			for _, track in ipairs(animator:GetPlayingAnimationTracks()) do addTrack(record, track, now, false) end
		end
	end
	function M:Sample(h, match, options, now)
		local values = {}
		for part, record in pairs(self.records) do
			local character = record.character
			if not part.Parent or not character.Parent then self:Remove(part)
			elseif part:IsDescendantOf(workspace) then
				local allowed = env.policy.enemy({group = h.OriginalModel:GetAttribute("TeamGroup")}, {
					self = character == h.OriginalModel or character == h.Model or character:GetAttribute("UserId") == env.player.UserId,
					dead = character:GetAttribute("IsDead") == true or (character:GetAttribute("Health") or 1) <= 0,
					untargetable = character:GetAttribute("IsUntargetable") == true,
					group = character:GetAttribute("TeamGroup"),
				}, match ~= nil, match and env.matches:IsCharacterInLocalMatch(character),
					match and env.matches:IsCharacterEnemyOfLocalPlayer(character), options.lobby)
				local position = part.Position
				if record.lastTime and now > record.lastTime then
					local dt, delta = now - record.lastTime, position - record.position
					if delta.Magnitude < 25 and dt < 0.5 then
						local velocity = delta / dt
						if velocity.Magnitude <= 65 then
							local blended = record.velocity:Lerp(velocity, 0.5)
							record.velocity = Vector3.new(blended.X, velocity.Y, blended.Z)
						else record.velocity = Vector3.zero end
					else record.velocity = Vector3.zero end
				end
				record.position, record.lastTime = position, now
				record.distance = (position - h.Root.Position).Magnitude
				if allowed and record.distance <= options.targetRange then
					identity(record) attach(record, now)
					if record.animator and now >= record.reconcileAt then
						for _, track in ipairs(record.animator:GetPlayingAnimationTracks()) do addTrack(record, track, now, false) end
						record.reconcileAt = now + (record.distance <= 18 and 0.1 or 0.75)
					end
					record.blocking = character:GetAttribute("IsBlocking") == true
					record.dodging, record.recovery, record.jumping, record.attackEta = false, 0, false, nil
					local parryReaction = false
					record.criticalRemaining = nil
					local open = part:GetAttribute("OpenForCritical") == true
					for track, entry in pairs(record.tracks) do
						if not track.IsPlaying then record.tracks[track] = nil
						else
							local pos, speed = track.TimePosition, math.max(0.01, track.Speed)
							local recovery, recovering = math.huge, true
							for _, meta in ipairs(entry.metas) do
								if open and meta.kind == "stagger" and meta.raw and meta.raw.openForCritical
									and meta.raw.timeMarkers and type(meta.raw.timeMarkers.canCancel) == "number"
									and meta.raw.timeMarkers.canCancel < math.huge
									and track.Speed > 0.49 and track.Speed < 1.49 and track.WeightCurrent > 0.2 then
									local remaining = math.max(0, (meta.raw.timeMarkers.canCancel - pos) / speed)
									record.criticalRemaining = math.min(record.criticalRemaining or math.huge, remaining)
								end
								if meta.kind == "dodge" and pos < 0.3 then record.dodging = true end
								if meta.kind == "jump" or meta.kind == "jumpPrepare" then record.jumping = true end
								if meta.kind == "block" and track.WeightCurrent > 0.4 and not record.guardReleased then record.blocking = true end
								if meta.kind == "attack" then
									local lastImpact = 0
									for _, impact in ipairs(meta.impacts) do lastImpact = math.max(lastImpact, impact.markerTime or 0) end
									if record.part.CFrame.LookVector:Dot(G.unit(h.Root.Position - position)) > 0.25 then
										local playback = track.Speed < meta.speed * 0.4 and meta.speed or speed
										for _, impact in ipairs(meta.impacts) do
											local eta = ((impact.markerTime or 0) - pos) / playback
											if eta >= -0.03 and eta <= options.lookahead then record.attackEta = math.min(record.attackEta or math.huge, math.max(0, eta)) end
										end
									end
									if pos > lastImpact + 0.03 then recovery = math.min(recovery, (meta.commit - pos) / math.max(speed, meta.speed)) else recovering = false end
									local invincible = false
									local lastMarker = -1
									for marker, value in pairs(meta.raw.invincibilityMarkers or {}) do
										if marker <= pos and marker > lastMarker then lastMarker, invincible = marker, value end
									end
									if invincible then record.dodging = true end
								end
								if open and meta.kind == "stagger" and meta.raw and meta.raw.openForCritical and meta.raw.timeMarkers
									and type(meta.raw.timeMarkers.canCancel) == "number" and meta.raw.timeMarkers.canCancel < math.huge
									and track.Speed > 0.49 and track.Speed < 1.49 and track.WeightCurrent > 0.2 then
									local cancel = math.min(meta.raw.timeMarkers.canCancel, meta.raw.canChainBasicAttackIn or math.huge)
									recovery = math.min(recovery, math.max(0, (cancel - pos) / speed))
								end
								if meta.kind == "stagger" and meta.name:find("Parry", 1, true) and track.WeightCurrent > 0.2 then parryReaction = true end
							end
							if recovering and recovery < math.huge then record.recovery = math.max(record.recovery, recovery) end
						end
					end
					if record.blocking and not record.guardStarted then record.guardStarted = now end
					if parryReaction and not open then record.recovery = 0 end
					if open then record.blocking, record.dodging, record.jumping, record.attackEta = false, false, false, nil end
					record.parryRemaining = record.blocking and math.max(0, (record.guardStarted or now) + 7 / 30 - now) or 0
					record.dodgeRecovery = math.max(0, (record.dodgeStarted or -math.huge) + 13 / 15 - now)
					if not record.blocking and not record.guardReleased then record.guardStarted = nil end
					values[#values + 1] = record
				elseif record.animator then
					if record.releaseAnimator then record.releaseAnimator() record.releaseAnimator = nil end
					record.animator, record.tracks = nil, {}
				end
			end
		end
		table.sort(values, function(a, b) return a.distance < b.distance end)
		return values
	end
	local function addThreat(threats, record, entry, meta, variant, impact, impactIndex, eta, box, size, speed, preparing)
		local info = impact.impactInfo
		local results = info.impactResults
		local block = results and results.Block
		local parry = results and results.Parry
		local guardShatter = info.guardShatter == true
		local unblockable = info.unblockable == true or guardShatter
		local unparryable = info.unparryable == true or guardShatter
		threats[#threats + 1] = {eta = math.max(0, eta), record = record,
			key = tostring(entry.sequence) .. ":" .. variant .. ":" .. impactIndex,
			blockable = block ~= nil and (block.healthDamage or 0) <= 0 and not unblockable,
			parryable = type(parry) == "table" and not unparryable,
			unblockable = unblockable, unparryable = unparryable,
			undodgeable = info.undodgeable == true, guardShatter = guardShatter,
			group = entry.sequence, variant = variant,
			postureCost = block and (block.postureDamage or 0) or math.huge,
			box = box, size = size, meta = meta, impact = impact, speed = speed,
			preparing = preparing == true, estimated = impact.estimated == true, followups = #meta.impacts - impactIndex}
	end
	function M:Threats(h, ownVelocity, records, latency, options)
		local threats = {}
		for index = 1, math.min(4, #records) do
			local record = records[index]
			if record.distance <= 30 and record.part:GetAttribute("OpenForCritical") ~= true then
				for track, entry in pairs(record.tracks) do
					for variant, meta in ipairs(entry.metas) do
						if meta.kind == "attack" and track.IsPlaying and track.Speed > 0.02 then
							local pos = track.TimePosition
							local speed = track.Speed < meta.speed * 0.4 and meta.speed or track.Speed
							for impactIndex, impact in ipairs(meta.defenseImpacts or meta.impacts) do
								local eta = ((impact.markerTime or 0) - pos) / speed
								if eta >= -0.07 and eta <= options.lookahead and #threats < 32 then
									local seconds = math.max(0, eta) + latency * 0.5
									local forward = G.unit(record.part.CFrame.LookVector)
									local measured = G.predict(Vector3.zero, record.velocity, seconds):Dot(forward)
									local lunge = G.lunge(meta, impact.markerTime or 0, pos, speed, 18)
									local frame = record.part.CFrame + forward * math.max(0, lunge - math.max(0, measured))
									local hit, box, size = G.hit(impact, frame, record.velocity, h.Root.Position,
										ownVelocity, seconds, 1.6)
									if not hit and meta.name == "JumpAttack" then
										hit = G.near(impact, frame, record.velocity, h.Root.Position, ownVelocity, seconds, 1.6)
									end
									if hit then
										addThreat(threats, record, entry, meta, variant, impact, impactIndex, eta, box, size, speed)
									end
								end
							end
						end
					end
				end
				local jump = catalog:Attack(record.weapon, "JumpAttack")
				local actualJump = false
				for track, entry in pairs(record.tracks) do
					for _, meta in ipairs(entry.metas) do if track.IsPlaying and meta == jump then actualJump = true break end end
				end
				if jump and not actualJump then
					for track, entry in pairs(record.tracks) do
						if entry.meta.kind == "jumpPrepare" and track.IsPlaying and track.Speed > 0.02 then
							local impact = (jump.defenseImpacts or jump.impacts)[1]
							if impact and #threats < 32 then
								local eta = (impact.markerTime or 0) / jump.speed
								local seconds = math.min(0.22, eta + latency)
								local drop = math.min(5, 0.5 * workspace.Gravity * seconds * seconds)
								local frame = record.part.CFrame + Vector3.new(0, -drop, 0)
								local hit, box, size = G.hit(impact, frame, record.velocity, h.Root.Position, ownVelocity, seconds, 1.6)
								if hit then addThreat(threats, record, entry, jump, 1, impact, 1, eta, box, size, jump.speed, true) end
							end
						end
					end
				end
			end
		end
		table.sort(threats, function(a, b) return a.eta < b.eta end)
		if threats[1] then
			local groups = {}
			for _, threat in ipairs(threats) do
				if threat.eta - threats[1].eta < 0.22 then
					local group = groups[threat.group] or {} groups[threat.group] = group
					group[threat.variant] = (group[threat.variant] or 0) + threat.postureCost
					if not threat.blockable then threats[1].blockable = false end
					if not threat.parryable then threats[1].parryable = false end
					if threat.unblockable then threats[1].unblockable = true end
					if threat.unparryable then threats[1].unparryable = true end
					if threat.undodgeable then threats[1].undodgeable = true end
					if threat.guardShatter then threats[1].guardShatter = true end
				end
			end
			local cost = 0
			for _, group in pairs(groups) do
				local worst = 0 for _, value in pairs(group) do worst = math.max(worst, value) end cost = cost + worst
			end
			threats[1].postureCost = cost
		end
		return threats
	end
	function M:AnimationSummary()
		return {observed = self.observed, cinematics = self.cinematics, unknown = #unknownOrder, known = catalog.knownCount}
	end
	function M:UnknownAnimations()
		local values = {} for index, key in ipairs(unknownOrder) do values[index] = key end
		return values
	end
	function M:Destroy()
		scope:Destroy()
		local parts = {}
		for part in pairs(self.records) do parts[#parts + 1] = part end
		for _, part in ipairs(parts) do self:Remove(part) end
	end
	for _, part in ipairs(env.tags:GetTagged("LockAvailableTarget")) do M:Add(part) end
	scope:Give(env.tags:GetInstanceAddedSignal("LockAvailableTarget"):Connect(function(part) M:Add(part) end))
	scope:Give(env.tags:GetInstanceRemovedSignal("LockAvailableTarget"):Connect(function(part) M:Remove(part) end))
	return M
end

end)()
factories.navigation = (function()
return function(env)
	local G = env.geometry
	local M = {}
	local params = RaycastParams.new()
	local sight = RaycastParams.new()
	local sightCache = {}
	sight.FilterType = Enum.RaycastFilterType.Exclude
	sight.RespectCanCollide = true
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	function M:Prepare(h)
		sightCache = {}
		params.FilterDescendantsInstances = {h.Model, h.OriginalModel}
	end
	function M:LineOfSight(h, target)
		local cached = sightCache[target.character]
		if cached ~= nil then return cached end
		local ignore = {h.Model, h.OriginalModel, target.character}
		local handler = env.characters:GetCharacterHandler(target.character)
		if handler and handler.RemoteCollider then ignore[#ignore + 1] = handler.RemoteCollider end
		sight.FilterDescendantsInstances = ignore
		local clear = workspace:Raycast(h.Root.Position, target.position - h.Root.Position, sight) == nil
		sightCache[target.character] = clear
		return clear
	end
	function M:ClearPath(h, direction, distance, ignoreGround)
		if direction.Magnitude < 0.01 then return true end
		local origin = h.Root.Position
		if workspace:Raycast(origin, direction * distance, params) then return false end
		if ignoreGround then return true end
		for _, fraction in ipairs({0.5, 1}) do
			local point = origin + direction * distance * fraction + Vector3.new(0, 2, 0)
			local ground = workspace:Raycast(point, Vector3.new(0, -12, 0), params)
			if not ground or ground.Normal.Y < 0.45 then return false end
		end
		return true
	end
	function M:DodgePath(h, target, direction)
		local toward = G.unit(target.position - h.Root.Position)
		if toward.Magnitude < 0.01 then toward = G.unit(h.Root.CFrame.LookVector) end
		local side = Vector3.new(-toward.Z, 0, toward.X)
		local weapon = env.catalog.weapons[h.EquippedWeapon or ""]
		local scale = weapon and weapon.info.DodgeDistance or 1
		local points = {h.Root.Position}
		local locked = target.part ~= nil and h.TargetLock == target.part
		local forwardPart, sidePart = direction:Dot(toward), direction:Dot(side)
		for index = 1, 7 do
			local previous = points[#points]
			local t = index / 15
			if locked then
				local aim = G.unit(G.predict(target.position, target.velocity or Vector3.zero, t) - previous)
				if aim.Magnitude > 0 then direction = aim * forwardPart + Vector3.new(-aim.Z, 0, aim.X) * sidePart end
			end
			local delta = direction * (G.dodgeTravel(scale, t) - G.dodgeTravel(scale, (index - 1) / 15))
			if workspace:Raycast(previous, delta, params) then return nil end
			points[#points + 1] = previous + delta
		end
		for _, index in ipairs({5, 8}) do
			local ground = workspace:Raycast(points[index] + Vector3.new(0, 2, 0), Vector3.new(0, -12, 0), params)
			if not ground or ground.Normal.Y < 0.45 then return nil end
		end
		return points
	end
	function M:SafeDodge(h, target, threats, records, latency, rangeLimit)
		local toward = G.unit(target.position - h.Root.Position)
		if toward.Magnitude < 0.01 then toward = G.unit(h.Root.CFrame.LookVector) end
		local side = Vector3.new(-toward.Z, 0, toward.X)
		local weapon = env.catalog.weapons[h.EquippedWeapon or ""]
		local wanted = rangeLimit or 8
		local light = weapon and weapon.attacks and weapon.attacks.Light01
		if light then
			local info = light.impacts[1] and light.impacts[1].impactInfo
			if info and info.hitboxCFrame and info.hitboxSize then wanted = math.min(wanted, -info.hitboxCFrame.Position.Z + info.hitboxSize.Z / 2) * 0.8 end
		end
		wanted = math.max(3, wanted)
		local function at(points, seconds)
			local t = math.max(0, math.min(7, seconds * 15))
			local index = math.min(7, math.floor(t) + 1)
			return points[index]:Lerp(points[index + 1], math.min(1, t - index + 1))
		end
		local best, bestScore
		local choices = {side, -side, -toward, G.unit(side - toward), G.unit(-side - toward), toward}
		for _, direction in ipairs(choices) do
			local points = self:DodgePath(h, target, direction)
			if points then
				local endpoint = points[#points]
				local score, unsafe = 0, false
				for _, threat in ipairs(threats) do
					local atImpact = at(points, math.max(0, threat.eta - (latency or 0)))
					if G.inside(threat.box, threat.size, atImpact, 1.6, 2) then
						score = score - 12
						if threat.undodgeable or threat.eta > 0.3 then unsafe = true end
					end
					if G.inside(threat.box, threat.size, endpoint, 1.6, 2) then score = score - 5 end
				end
				for index = 1, math.min(4, #records) do
					local other = records[index]
					if (endpoint - other.position).Magnitude < 5 then score = score - 4 end
				end
				local range = (endpoint - target.position).Magnitude
				score = score - math.abs(range - wanted) * 0.1
				if not unsafe and (not bestScore or score > bestScore) then best, bestScore = direction, score end
			end
		end
		return best
	end
	function M:Move(h, target, kind, dodgeDirection, range, spacing)
		if kind == "stop" or not target then return Vector3.zero end
		if kind == "dodge" then return dodgeDirection or Vector3.zero end
		local toward = G.unit(target.position - h.Root.Position)
		local side = Vector3.new(-toward.Z, 0, toward.X)
		local direction = toward
		if kind == "away" then direction = -toward
		elseif kind == "side" then direction = side
		elseif kind == "weapon" and spacing then
			if target.distance < spacing.minimum then direction = -toward
			elseif target.distance > spacing.maximum then direction = toward
			else direction = side * spacing.side end
		elseif kind == "space" then
			if target.distance < 3.5 then direction = -toward
			elseif target.distance > range then return Vector3.zero
			else return Vector3.zero end
		end
		if self:ClearPath(h, direction, 3) then return direction end
		if self:ClearPath(h, side, 3) then return side end
		if self:ClearPath(h, -side, 3) then return -side end
		return Vector3.zero
	end
	return M
end

end)()
factories.footwork = (function()
return function(env)
	local G = env.geometry
	local M = {}
	local function sample(low, high)
		local value = env.styleRandom and env.styleRandom() or math.random()
		if type(value) ~= "number" or value ~= value then value = 0.5 end
		return low + (high - low) * math.max(0, math.min(1, value))
	end
	function M:Reset()
		self.key, self.weapon, self.lastKind, self.streak, self.radial = nil, nil, nil, 0, nil
		self.phase, self.untilTime, self.reason, self.updatedAt = "hold", 0, "거리 판단 대기", nil
		self.origin, self.side = nil, nil
	end
	function M:Touch(h, target, now)
		if self.key ~= target.key or self.weapon ~= h.EquippedWeapon then
			self:Reset() self.key, self.weapon = target.key, h.EquippedWeapon
			self.untilTime, self.side = now + sample(0.45, 0.8), sample(0, 1) < 0.5 and -1 or 1
		end
	end
	function M:Committed(h, target, attack, now)
		self:Touch(h, target, now)
		if attack.kind == self.lastKind then self.streak = math.min(99, self.streak + 1)
		else self.lastKind, self.streak = attack.kind, 1 end
	end
	function M:Pick(h, target, best, candidates, options, now)
		if not best or options.humanStyle == false then return best end
		self:Touch(h, target, now)
		if best.kind == "Ultimate" or best.kind == "JumpAttack" or best.dashFollowup or target.blocking or target.dodging or target.jumping
			or target.attackEta or target.part and target.part:GetAttribute("OpenForCritical") == true
			or math.max(target.recovery or 0, target.criticalRemaining or 0) > best.windup + 0.04
			or self.lastKind ~= best.kind or self.streak < 2 then return best end
		local picked
		for _, candidate in ipairs(candidates) do
			if (candidate.kind == "Light" or candidate.kind == "Heavy") and candidate.kind ~= best.kind
				and candidate.score >= best.score - 0.1 and candidate.commit <= best.commit + 0.06
				and candidate.windup <= best.windup + 0.05 and (not picked or candidate.score > picked.score) then picked = candidate end
		end
		if picked then picked.styleReason = "비슷한 평가의 공격으로 반복 패턴 전환" end
		return picked or best
	end
	function M:Move(h, target, kind, spacing, urgent, now)
		self:Touch(h, target, now)
		self.updatedAt = now
		if urgent or kind ~= "weapon" or not spacing then
			self.phase, self.untilTime, self.radial, self.origin = "priority", 0, nil, nil
			self.reason = "공격·위협 대응 이동 우선" return nil
		end
		local toward = G.unit(target.position - h.Root.Position)
		local side = Vector3.new(-toward.Z, 0, toward.X)
		local low, high = spacing.minimum, spacing.maximum
		local margin = math.min(0.16, math.max(0.02, (high - low) * 0.2))
		local distance = target.distance
		if self.radial == "out" and distance >= low + margin or self.radial == "in" and distance <= high - margin then self.radial = nil end
		if distance < low - margin then self.radial = "out" elseif distance > high + margin then self.radial = "in" end
		if self.radial then
			self.phase, self.origin = "adjust", nil
			self.untilTime, self.reason = now + 0.55, self.radial == "in" and "사거리로 접근" or "밀착 거리 확보"
			local direction = self.radial == "in" and toward or -toward
			if env.navigation:ClearPath(h, direction, 3) then return direction end
			self.radial, self.reason = nil, "이동 경로 확인 대기" return Vector3.zero
		end
		if self.phase == "adjust" or self.phase == "priority" then
			self.phase, self.untilTime, self.origin = "hold", now + sample(0.45, 0.8), nil
		end
		if self.phase == "step" and (now >= self.untilTime or self.origin and (h.Root.Position - self.origin).Magnitude >= 1.25) then
			self.phase, self.untilTime, self.origin = "hold", now + sample(0.65, 1.1), nil
		elseif self.phase ~= "step" and now >= self.untilTime then
			if sample(0, 1) < 0.25 then self.side = -self.side end
			local direction = side * self.side
			if not env.navigation:ClearPath(h, direction, 3) then
				self.side = -self.side direction = side * self.side
			end
			if env.navigation:ClearPath(h, direction, 3) then
				self.phase, self.untilTime, self.origin = "step", now + sample(0.12, 0.22), h.Root.Position
			else self.phase, self.untilTime = "hold", now + 0.6 end
		end
		if self.phase == "step" then
			local direction = side * self.side
			if env.navigation:ClearPath(h, direction, 3) then self.reason = "짧게 각도 바꾸기" return direction * 0.8 end
			self.phase, self.untilTime, self.origin = "hold", now + 0.6, nil
		end
		self.reason = "유효 거리에서 자리 유지" return Vector3.zero
	end
	function M:Snapshot()
		return {phase = self.phase, reason = self.reason, updatedAt = self.updatedAt, lastKind = self.lastKind, streak = self.streak}
	end
	M:Reset()
	return M
end

end)()

factories.offense = (function()
return function(env)
	local G, catalog, memory, navigation = env.geometry, env.catalog, env.memory, env.navigation
	local M = {}
	local function amount(value)
		return type(value) == "number" and value == value and math.max(0, math.min(1000, value)) or 0
	end
	function M:PostureRecovery(h, recovering)
		local current = h.OriginalModel:GetAttribute("Posture")
		local maximum = h.OriginalModel:GetAttribute("MaxPosture") or 125
		if type(current) ~= "number" or current ~= current or maximum <= 0 then return false end
		local loss = 0
		local weapon = catalog.weapons[h.EquippedWeapon or ""]
		for _, name in ipairs({h.ActionManager._nextLightAttackName or "Light01", h.ActionManager._nextHeavyAttackName or "Heavy01"}) do
			local meta = weapon and weapon.attacks[name]
			local cost = 0
			for _, impact in ipairs(meta and meta.impacts or {}) do
				local parry = impact.impactInfo.impactResults and impact.impactInfo.impactResults.Parry
				cost = cost + amount(parry and parry.postureDamageAttacker)
			end
			loss = math.max(loss, cost)
		end
		local threshold = recovering and math.max(maximum * 0.72, loss * 3) or math.max(maximum * 0.36, loss * 2)
		return current < math.min(maximum * 0.9, threshold)
	end
	function M:UltimateContact(h, record, meta, latency, options, queueDelay)
		if not meta or not meta.speed or meta.speed <= 0 or not h.Root then return nil, "궁극기 데이터 대기" end
		local position = record.position
		if typeof(record.part) == "Instance" and record.part:IsA("BasePart") then position = record.part.Position end
		if not position then return nil, "상대 위치 대기" end
		local origin = h.Root.Position
		local distance = (position - origin).Magnitude
		local direction = G.unit(position - origin)
		if distance > options.range or direction.Magnitude < 0.01 then return nil, "궁극기 타격 거리 밖" end
		local frame = CFrame.lookAt(origin, origin + direction)
		local velocity = options.prediction ~= false and record.velocity or Vector3.zero
		velocity = velocity or Vector3.zero
		if velocity.Magnitude > 65 then velocity = velocity.Unit * 65 end
		for index, impact in ipairs(meta.impacts or {}) do
			local info = impact.impactInfo
			local results = info and info.impactResults or {}
			if results.GetHit and results.GetHit.triggerUltimate and info.hitboxCFrame and info.hitboxSize then
				local eta = math.max(0, queueDelay or 0) + (impact.markerTime or 0) / meta.speed + math.max(0, latency or 0)
				local projected = position + velocity * math.min(1.25, eta)
				-- 전진 예상치로 사거리를 늘리지 않고 발동타 안에 들어온 뒤 사용한다.
				if G.hit(impact, frame, Vector3.zero, position, Vector3.zero, 0, 0.35)
					and G.hit(impact, frame, Vector3.zero, projected, Vector3.zero, 0, 0.35) then
					return {impactIndex = index, windup = eta, distance = distance,
						reach = -info.hitboxCFrame.Position.Z + info.hitboxSize.Z / 2 + 0.35}
				end
			end
		end
		return nil, "궁극기 타격 거리 밖 · 찌르기 우선"
	end
	function M:StunUltimateApproach(h, record, latency, options, queueDelay)
		if not options.attack or not options.ultimate or options.movement == false
			or not record.part or record.part:GetAttribute("OpenForCritical") ~= true
			or (h.OriginalModel:GetAttribute("UltimateEnergy") or 0) < 100
			or type(h.CanPerformUltimate) == "function" and not h:CanPerformUltimate()
			or not navigation:LineOfSight(h, record) then return nil end
		local meta = catalog:Attack(h.EquippedWeapon, "Ultimate")
		if not meta or not meta.speed or meta.speed <= 0 or not h.Root then return nil end
		if self:UltimateContact(h, record, meta, latency, options, queueDelay) then return nil end
		local position = record.position
		if typeof(record.part) == "Instance" and record.part:IsA("BasePart") then position = record.part.Position end
		if not position then return nil end
		local direction = G.unit(position - h.Root.Position)
		if direction.Magnitude < 0.01 then return nil end
		for _, impact in ipairs(meta.impacts or {}) do
			local info = impact.impactInfo
			local results = info and info.impactResults or {}
			if results.GetHit and results.GetHit.triggerUltimate and info.hitboxCFrame and info.hitboxSize then
				local reach = -info.hitboxCFrame.Position.Z + info.hitboxSize.Z / 2
				if reach > 0 and reach < math.huge then
					local near = position - direction * math.max(1, math.min(4, reach * 0.6))
					near = Vector3.new(near.X, h.Root.Position.Y, near.Z)
					local frame = CFrame.lookAt(near, near + direction)
					if G.hit(impact, frame, Vector3.zero, position, Vector3.zero, 0, 0.35) then
						return {distance = (position - h.Root.Position).Magnitude, reach = reach + 0.35,
							reason = "방어 파괴 · 궁극기 사거리까지 접근"}
					end
				end
			end
		end
	end
	function M:UltimatePosition(h, record, latency, options)
		local action = h.ActionManager.CurrentAction
		if not options.ultimate or not options.movement or (h.OriginalModel:GetAttribute("UltimateEnergy") or 0) < 100
			or not record.blocking or (record.parryRemaining or 0) > 0 or record.dodging or record.jumping
			or action and not action.CanCancel then return nil end
		local meta = catalog:Attack(h.EquippedWeapon, "Ultimate")
		if not meta then return nil end
		local toward = G.unit(record.position - h.Root.Position)
		local distance = G.flat(record.position - h.Root.Position).Magnitude
		local function reaches(step)
			if distance + step < 3 or distance + step > options.range then return false end
			local origin = h.Root.Position - toward * step
			for _, impact in ipairs(meta.impacts) do
				local eta = (impact.markerTime or 0) / meta.speed + latency
				local frame = CFrame.lookAt(origin, origin + toward) + toward * G.lunge(meta, impact.markerTime or 0)
				if G.hit(impact, frame, Vector3.zero, record.position, record.velocity, eta, 0.8) then return true end
			end
			return false
		end
		if reaches(0) then return nil end
		for _, step in ipairs({1.5, -1.5, 2.5, -2.5}) do
			if reaches(step) then return step > 0 and "away" or "toward" end
		end
	end
	function M:Choose(h, record, latency, options, queueDelay, onlyKind, predictedNext)
		local manager = h.ActionManager
		local profile = memory:Profile(record.key)
		local weapon = catalog.weapons[h.EquippedWeapon or ""]
		if not weapon or record.distance > options.range - profile.radiusMargin or not navigation:LineOfSight(h, record) then return nil end
		local choices = {{kind = "Light", name = manager._nextLightAttackName or "Light01"}}
		if options.heavy then choices[#choices + 1] = {kind = "Heavy", name = manager._nextHeavyAttackName or "Heavy01"} end
		if options.ultimate and (h.OriginalModel:GetAttribute("UltimateEnergy") or 0) >= 100 then choices[#choices + 1] = {kind = "Ultimate", name = "Ultimate"} end
		local velocity = options.prediction and not options.skillSimpleAim and record.velocity or Vector3.zero
		local best, bestScore, cadenceWaiting
		local candidates = {}
		local now = env.now and env.now() or 0
		local mode = env.weaponModes:Resolve(h)
		local postureRecovery = self:PostureRecovery(h, false)
		local reactiveParry = options.antiParry ~= false and (profile.defenseSamples or 0) >= 4
			and (profile.parryRate or 0) >= 0.55 and profile.lastParried and now - profile.lastParried < 6
		local parryWindow = options.antiParry ~= false and (record.parryRemaining or 0) + latency or 0
		for _, choice in ipairs(choices) do
			local meta = weapon.attacks[choice.name]
			if meta and (not onlyKind or choice.kind == onlyKind)
				and (choice.kind ~= "Ultimate" or self:UltimateContact(h, record, meta, latency, options, queueDelay)) then
				local firstHit, windup, damage, posture, contacts, trigger, lastHit = nil, nil, 0, 0, 0, false, nil
				for index, impact in ipairs(meta.impacts) do
					local eta = (queueDelay or 0) + (impact.markerTime or 0) / meta.speed + latency
					local origin = h.Root.Position
					local aim = G.predict(record.position, velocity, eta)
					local direction = G.unit(aim - origin)
					if h.Root.CFrame.LookVector:Dot(direction) > 0.85 then
						local frame = CFrame.lookAt(origin, origin + direction)
						frame = frame + direction * G.lunge(meta, impact.markerTime or 0)
						if G.hit(impact, frame, Vector3.zero, record.position, velocity, eta, math.max(0.3, 1.1 - profile.radiusMargin * 0.3)) then
							if not windup or eta < windup then firstHit, windup = index, eta end
							lastHit = math.max(lastHit or eta, eta)
							local results = impact.impactInfo.impactResults or {}
							damage = damage + amount(results.GetHit and results.GetHit.healthDamage)
							posture = posture + amount(results.Block and results.Block.postureDamage)
							trigger = trigger or results.GetHit and results.GetHit.triggerUltimate == true
							contacts = contacts + 1
						end
					end
				end
				local commit = (queueDelay or 0) + meta.commit / meta.speed + latency
				local window = math.max(record.recovery or 0, record.criticalRemaining or 0)
				local queueSafe = (queueDelay or 0) <= 0 or window > (trigger and windup or commit or math.huge) + 0.08
				local opening = not record.blocking and windup and window > windup + 0.04
				local cadenceSafe = not predictedNext or opening or predictedNext >= commit + (options.blockLead or 0.12)
				if windup and queueSafe and not cadenceSafe then cadenceWaiting = true end
				if windup and queueSafe and cadenceSafe and (not record.blocking or windup > parryWindow) then
					local key = meta.weapon .. ":" .. meta.name
					local history = memory:AttackProfile(record.key, key)
					local allowed = options.antiParry == false or not history.avoidUntil or now >= history.avoidUntil or opening
					if (postureRecovery or reactiveParry) and not opening then allowed = false end
					if record.attackEta and record.attackEta <= commit + latency and not opening then allowed = false end
					local bonus, reason = 0, nil
					if mode then
						local accepted
						accepted, bonus, reason = env.weaponModes:Evaluate({h = h, record = record, kind = choice.kind, meta = meta,
							windup = windup, commit = commit, posture = posture, trigger = trigger, latency = latency,
							mode = mode, contacts = contacts, lastHit = lastHit})
						allowed = allowed and accepted
					end
					if not allowed then cadenceWaiting = true end
					if allowed then
						local misses = history.samples >= 2 and history.missRate or profile.missRate
						local pressure = record.blocking and posture or damage
						local utility = trigger and not record.blocking and 0.9 or 0
						local score = 1 - windup * 0.9 - commit * 0.25 - misses * (0.5 + commit)
							+ math.min(0.9, pressure / 90) + utility + math.min(0.15, (contacts - 1) * 0.04)
						if options.antiParry ~= false and history.defenseSamples >= 2 then
							score = score - history.parryRate * (1.2 + commit)
						end
						if choice.kind == "Heavy" then score = score + (record.blocking and 0.25 or -0.2) end
						if choice.kind == "Ultimate" then
							local enemyPosture = record.character and record.character:GetAttribute("Posture") or math.huge
							local guardBreak = record.blocking and (record.parryRemaining or 0) <= 0 and posture >= enemyPosture
							local dodgeCatch = (record.dodgeRecovery or 0) > windup + 0.04 and not record.dodging
							local opening = record.recovery > windup + 0.04
							score = score + (opening and 0.9 or guardBreak and 0.55 or dodgeCatch and 0.35 or -0.9)
						end
						if record.recovery > windup + 0.04 then score = score + 0.4 end
						score = score + bonus
						local candidate = {kind = choice.kind, meta = meta, commit = commit, windup = windup, impactIndex = firstHit,
							trigger = trigger, posture = posture, reason = reason, mode = mode and mode.name or "Default", score = score}
						candidates[#candidates + 1] = candidate
						if not bestScore or score > bestScore then bestScore, best = score, candidate end
					end
				end
			end
		end
		if env.footwork and options.humanStyle ~= false then best = env.footwork:Pick(h, record, best, candidates, options, now) end
		return best, not best and cadenceWaiting == true
	end
	function M:StunUltimate(h, record, latency, options, queueDelay)
		if not record.part or record.part:GetAttribute("OpenForCritical") ~= true then return nil, "방어 파괴 표시 대기" end
		if not options.attack or not options.ultimate or (h.OriginalModel:GetAttribute("UltimateEnergy") or 0) < 100 then
			return nil, "궁극기 준비 전 · 찌르기 우선"
		end
		local meta = catalog:Attack(h.EquippedWeapon, "Ultimate")
		if not meta or not meta.speed or meta.speed <= 0 or record.distance > options.range
			or not navigation:LineOfSight(h, record) then return nil, "궁극기 타격 조건 부족 · 찌르기 우선" end
		queueDelay = queueDelay or 0
		local contact, contactReason = self:UltimateContact(h, record, meta, latency, options, queueDelay)
		if not contact then return nil, contactReason end
		local impactIndex, windup = contact.impactIndex, contact.windup
		local ready = type(h.CanPerformUltimate) ~= "function" or h:CanPerformUltimate()
		local reason = ready and "방어 파괴 후 궁극기 사용" or "궁극기 사용 가능 상태 대기"
		return {kind = "Ultimate", meta = meta, commit = queueDelay + meta.commit / meta.speed + latency,
			windup = windup, impactIndex = impactIndex, trigger = true, mode = h.EquippedWeapon,
			ready = ready == true, distance = contact.distance, reach = contact.reach, reason = reason}, reason
	end
	return M
end

end)()
factories.jump = (function()
return function(env)
	local G, catalog, memory, navigation = env.geometry, env.catalog, env.memory, env.navigation
	local M = {nextAt = 0}
	local function projected(h, record, meta, seconds)
		local impact = (meta.defenseImpacts or meta.impacts)[1]
		if not impact then return false end
		local origin = h.Root.Position
		local victim = record.position + record.velocity * math.max(0, math.min(1, seconds))
		local forward = G.unit(victim - origin)
		if h.Root.CFrame.LookVector:Dot(forward) < 0.85 then return false end
		local frame = CFrame.lookAt(origin, origin + forward)
		return G.hit(impact, frame, Vector3.zero, victim, Vector3.zero, 0, 0.3)
	end
	function M:Opportunity(h, record, records, latency, options, now)
		local manager = h.ActionManager
		if self.pending or now < self.nextAt or options.jumpAttack ~= true or not options.attack or not options.movement
			or type(manager.CanQueueJump) ~= "function" or type(manager.TryQueueJump) ~= "function"
			or (manager._jumpStamina or 0) < 0.9 or (manager._dodgeStamina or 0) < 1
			or manager.CurrentMiniStun or manager.IsSwappingWeapon or manager._queuedActionType or manager.BlockAction
			or record.dodging or record.jumping or (record.parryRemaining or 0) > 0
			or record.distance > math.min(5, options.range) or math.abs(record.position.Y - h.Root.Position.Y) > 2
			or G.flat(record.velocity).Magnitude > 8 then return nil end
		local hp = h.OriginalModel:GetAttribute("Health") or 0
		if hp / math.max(1, h.OriginalModel:GetAttribute("MaxHealth") or 1) < 0.35 then return nil end
		for _, other in ipairs(records) do if other ~= record and other.distance < 14 then return nil end end
		if not manager:CanQueueJump() or not navigation:LineOfSight(h, record)
			or not navigation:ClearPath(h, G.unit(record.position - h.Root.Position), 2) then return nil end
		local meta = catalog:Attack(h.EquippedWeapon, "JumpAttack")
		if not meta or not meta.impacts[1] or workspace.Gravity <= 0 then return nil end
		local flight = 120 / workspace.Gravity + 0.05 + latency
		local windup = flight + (meta.impacts[1].markerTime or 0) / meta.speed
		local profile = memory:AttackProfile(record.key, meta.weapon .. ":" .. meta.name)
		if profile.samples >= 3 and profile.missRate > 0.6 or profile.defenseSamples >= 2 and profile.parryRate > 0.5 then return nil end
		local block = meta.impacts[1].impactInfo.impactResults and meta.impacts[1].impactInfo.impactResults.Block
		local posture = record.character:GetAttribute("Posture") or math.huge
		local pressure = record.blocking and block and (block.postureDamage or 0) >= posture
		local punish = record.recovery > windup + 0.04
		local nextAttack = memory:PredictNext(record.key, now)
		if not pressure and not punish or nextAttack and nextAttack < windup + 0.1 then return nil end
		if not projected(h, record, meta, windup) then return nil end
		return {meta = meta, windup = windup, flight = flight, reason = pressure and "착지 타격으로 자세 압박" or "긴 후딜레이에 점프 반격"}
	end
	function M:Begin(h, record, opportunity, now)
		if self.pending or not h.ActionManager:TryQueueJump(Vector3.zero) then return false end
		local properties = h.ActionManager._queuedActionProperties
		self.pending = {key = record.key, weapon = h.EquippedWeapon, meta = opportunity.meta, flight = opportunity.flight,
			originY = h.Root.Position.Y, sent = now, expires = now + math.min(2.5, opportunity.flight * 3 + 0.5), id = properties and tostring(properties.uniqueId)}
		self.nextAt = now + 4
		return true
	end
	function M:Followup(h, record, latency, options, now)
		local p, action = self.pending, h.ActionManager.CurrentAction
		if not p then return nil end
		if now > p.expires or not options.attack or not options.jumpAttack or record.key ~= p.key
			or h.EquippedWeapon ~= p.weapon or record.character:GetAttribute("IsDead") == true
			or action and action.ActionType ~= "Jump" then self.pending = nil return nil end
		if not action then
			if p.started then self.pending = nil end
			return nil
		end
		p.started = true
		if not action.PerformedJump or not action.CanQueueBasicAttacks or h.ActionManager._queuedActionType
			or record.dodging or not navigation:LineOfSight(h, record) then return nil end
		local remaining = math.max(0, p.flight - ((action.ActionTime or 0) - (action.PerformActionTime or 0)))
		if G.flat(record.position - h.Root.Position).Magnitude > math.min(5, options.range)
			or (record.parryRemaining or 0) > remaining + p.meta.impacts[1].markerTime / p.meta.speed then return nil end

		local ground = {Root = {Position = Vector3.new(h.Root.Position.X, p.originY or record.position.Y, h.Root.Position.Z), CFrame = h.Root.CFrame}}
		if not projected(ground, record, p.meta, remaining + latency) then return nil end
		return {kind = "JumpAttack", meta = p.meta, windup = remaining + p.meta.impacts[1].markerTime / p.meta.speed,
			commit = remaining + p.meta.commit / p.meta.speed, impactIndex = 1}
	end
	function M:Committed() self.pending = nil end
	function M:Reject(id)
		if self.pending and self.pending.id == tostring(id) then self.pending = nil end
	end
	function M:Reset() self.pending = nil end
	return M
end

end)()
factories.dash = (function()
return function(env)
	local G, navigation = env.geometry, env.navigation
	local M = {nextAt = 0}
	function M:Opportunity(h, record, records, latency, options, now)
		local manager, action = h.ActionManager, h.ActionManager.CurrentAction
		if self.pending or now < self.nextAt or options.dashAttack ~= true or not options.attack or not options.movement or not options.dodge
			or h.IsDodging or h.IsBlocking or manager.BlockAction or manager.CurrentMiniStun or manager.IsSwappingWeapon
			or manager._queuedActionType or h._desiredQueuedAction or action and not action.CanCancel
			or (manager._dodgeStamina or 0) < 1 or not manager:CanStartDodge()
			or record.dodging or record.jumping or record.attackEta or record.part:GetAttribute("OpenForCritical") == true
			or math.abs(record.position.Y - h.Root.Position.Y) > 2.5 then return nil end
		local original = h.OriginalModel
		if (original:GetAttribute("Health") or 0) / math.max(1, original:GetAttribute("MaxHealth") or 1) < 0.4
			or (original:GetAttribute("Posture") or 0) / math.max(1, original:GetAttribute("MaxPosture") or 125) < 0.6
			or env.offense:PostureRecovery(h, false) then return nil end
		local toward = G.unit(record.position - h.Root.Position)
		local retreatSpeed = G.flat(record.velocity):Dot(toward)
		local minimum = math.max(7.5, math.min(options.range, 8) + 0.5)
		if record.distance < minimum or record.distance > 22 or retreatSpeed < -2
			or record.distance < 10 and retreatSpeed < 1.5 and (record.recovery or 0) <= 0 then return nil end
		if not navigation:LineOfSight(h, record) then return nil end
		for _, other in ipairs(records) do if other ~= record and other.distance < 16 then return nil end end
		local predicted = env.memory:PredictNext(record.key, now)
		if predicted and predicted < 0.55 + latency then return nil end
		local weapon = env.catalog.weapons[h.EquippedWeapon or ""]
		local meta = weapon and weapon.attacks[manager._nextLightAttackName or "Light01"]
		local info = meta and meta.impacts[1] and meta.impacts[1].impactInfo
		if not info or not info.hitboxCFrame or not info.hitboxSize then return nil end
		local wanted = math.max(3, math.min(options.range - 0.5, -info.hitboxCFrame.Position.Z + info.hitboxSize.Z / 2 - 1))
		local side = Vector3.new(-toward.Z, 0, toward.X)
		local best, score
		for _, direction in ipairs({G.unit(toward + side), G.unit(toward - side), toward}) do
			local points = navigation:DodgePath(h, record, direction)
			if points then
				local endpoint = points[#points]
				local victim = G.predict(record.position, record.velocity, 7 / 15 + latency)
				local distance = G.flat(victim - endpoint).Magnitude
				local gain = record.distance - distance
				local value = math.abs(distance - wanted) + (direction == toward and 0.4 or 0)
				if distance >= 2.5 and distance <= options.range + 1 and gain >= 2.5 and (not score or value < score) then
					best, score = {direction = direction, endpoint = endpoint, distance = distance,
						cooldown = options.skillDashGap, reason = retreatSpeed >= 1.5 and "물러나는 상대 대시 추격" or "측면 대시로 전투 거리 확보"}, value
				end
			end
		end
		return best
	end
	function M:StyleOpportunity(h, record, records, latency, options, now, spacing)
		local manager, action = h.ActionManager, h.ActionManager.CurrentAction
		if options.dashStyle ~= true or options.dashAttack ~= true or not options.attack or not options.movement or not options.dodge
			or self.pending or now < self.nextAt or h.IsDodging or h.IsBlocking or manager.BlockAction
			or manager.CurrentMiniStun or manager.IsSwappingWeapon or manager._queuedActionType or h._desiredQueuedAction
			or action and (not action.CanCancel or action.IsServerLocked)
			or (manager._dodgeStamina or 0) < 1 or not manager:CanStartDodge() or not manager:CanStartBlock()
			or record.distance < 5 or record.distance > 14 or record.dodging or record.jumping or record.attackEta
			or (record.recovery or 0) > 0.1 or record.part:GetAttribute("OpenForCritical") == true
			or math.abs(record.position.Y - h.Root.Position.Y) > 2.5
			or G.flat(record.velocity or Vector3.zero).Magnitude > 12 then return nil end
		local original = h.OriginalModel
		if (original:GetAttribute("Health") or 0) / math.max(1, original:GetAttribute("MaxHealth") or 1) < 0.55
			or (original:GetAttribute("Posture") or 0) / math.max(1, original:GetAttribute("MaxPosture") or 125) < 0.72
			or env.offense:PostureRecovery(h, false) or not navigation:LineOfSight(h, record) then return nil end
		for _, other in ipairs(records) do if other ~= record and other.distance < 16 then return nil end end
		local predicted = env.memory:PredictNext(record.key, now)
		if predicted and predicted < 0.65 + latency then return nil end
		local toward = G.unit(record.position - h.Root.Position)
		if toward.Magnitude < 0.01 then return nil end
		local side = Vector3.new(-toward.Z, 0, toward.X)
		local preferred = self.lastStyleSide and -self.lastStyleSide or 1
		local wanted = spacing and (spacing.minimum + spacing.maximum) / 2 or math.max(4, math.min(8, options.range - 0.75))
		local upper = math.min(14, math.max(options.range + 2.5, wanted + 4))
		local best, score
		for _, sign in ipairs({preferred, -preferred}) do
			for _, radial in ipairs({0.8, 1.2}) do
				local direction = G.unit(toward * radial + side * sign)
				local points = navigation:DodgePath(h, record, direction)
				if points and #points >= 2 then
					local safe = true
					for index, point in ipairs(points) do
						local victim = G.predict(record.position, record.velocity or Vector3.zero, (index - 1) / 15 + latency)
						if G.flat(victim - point).Magnitude < 3.1 then safe = false break end
					end
					local endpoint = points[#points]
					local victim = G.predict(record.position, record.velocity or Vector3.zero, 7 / 15 + latency)
					local distance = G.flat(victim - endpoint).Magnitude
					local travel = G.flat(endpoint - h.Root.Position).Magnitude
					local value = math.abs(distance - wanted) + (sign ~= preferred and 0.35 or 0)
					if safe and travel >= 2.5 and distance >= 3.5 and distance <= upper and (not score or value < score) then
						local style = distance > record.distance + 1 and "exit" or "angle"
						best, score = {direction = direction, endpoint = endpoint, distance = distance, style = style, styleSide = sign,
							cooldown = math.max(4, options.skillDashGap or 0), reason = style == "exit" and "측면 이탈 대시로 거리 재정비" or "옆각 대시로 진입"}, value
					end
				end
			end
		end
		return best
	end
	function M:Begin(h, record, opportunity, now, latency)
		if self.pending then return false end
		self.pending = {key = record.key, weapon = h.EquippedWeapon, sent = now, expires = now + 0.7 + latency,
			ackDeadline = now + 0.18 + latency * 2, direction = opportunity.direction, style = opportunity.style}
		self.nextAt = now + (opportunity.cooldown or 2.5)
		if opportunity.style then self.lastStyleSide = opportunity.styleSide end
		return true
	end
	function M:Started(action)
		if not self.pending then return false end
		if action.ActionType ~= "Dodge" then self:Reset() return false end
		self.pending.action = action
		return true
	end
	function M:Followup(h, record, latency, options, now, threatened)
		local p, manager = self.pending, h.ActionManager
		if not p then return nil end
		local action = manager.CurrentAction
		if now > p.expires or not options.dashAttack or not options.attack or not options.movement or not options.dodge
			or p.style and options.dashStyle == false
			or record.key ~= p.key or h.EquippedWeapon ~= p.weapon or record.character:GetAttribute("IsDead") == true
			or threatened or manager.CurrentMiniStun or manager.BlockAction or h.IsBlocking or manager.IsSwappingWeapon or h._desiredQueuedAction
			or action and action.ActionType ~= "Dodge" or not action and (p.action or now > p.ackDeadline) then
			self:Reset() return nil
		end
		if p.style == "exit" then return nil end
		if not action or p.action ~= action or not action.CanChainBasicAttack or (action.ActionTime or 1) >= 0.3
			or manager._queuedActionType or record.dodging or record.jumping or record.blocking
			or (record.parryRemaining or 0) > 0 or record.part:GetAttribute("OpenForCritical") == true
			or env.offense:PostureRecovery(h, false) then return nil end
		local nextName = manager._nextLightAttackName
		if nextName ~= "DashLight" then return nil end
		local attack = env.offense:Choose(h, record, latency, options, 0, "Light", env.memory:PredictNext(record.key, now))
		if attack and attack.meta.name == "DashLight" then
			attack.reason, attack.dashFollowup, attack.dashStyle = "대시 후 사거리 확인 공격", true, p.style
			return attack
		end
	end
	function M:Committed() self.pending = nil end
	function M:Reset() self.pending = nil end
	return M
end

end)()
factories.settings = (function()
return function(env)
	local M = {ready = false, alive = true, dirty = false, lastSavedAt = -math.huge}
	local window, snapshot, theme, warned
	local function report(problem)
		M.lastError = tostring(problem)
		if not warned and window and window.Alive then
			warned = true
			window:Notify({Title = "설정 자동 저장 실패", Content = M.lastError, Kind = "Danger"})
		end
	end
	function M:Flush()
		if not self.dirty then return true, self.path end
		local called, saved, result
		if window and window.Alive then
			called, saved, result = pcall(window.SaveConfig, window, "dueling-combat")
		elseif self.path and type(env.fileWrite) == "function" then
			called, result = pcall(function()
				env.fileWrite(self.path, snapshot)
				if type(env.fileRead) == "function" then assert(env.fileRead(self.path) == snapshot, "설정 파일 재읽기 검증 실패") end
				return self.path
			end)
			saved = called
		else
			report("설정 저장에 사용할 파일 접근 기능이 없습니다")
			return false, self.lastError
		end
		if not called or not saved then report(called and result or saved) return false, self.lastError end
		self.path, self.dirty, self.lastSavedAt, self.lastError, warned = result, false, env.now(), nil, false
		return true, result
	end
	function M:Changed()
		if not self.ready or not self.alive or not window.Alive then return end
		local ok, value = pcall(window.ExportConfig, window)
		if not ok then report(value) return end
		if value == snapshot then return end
		snapshot, self.dirty = value, true
		if env.now() - self.lastSavedAt >= 0.5 then self:Flush() end
	end
	function M:Attach(target, apply)
		assert(not window and self.alive, "설정 저장 연결이 이미 생성되었습니다")
		window = target
		local resume = type(env.resumeConfig) == "string"
		if not resume or env.preferDiskConfig then
			local called, loaded, result = pcall(window.LoadConfig, window, "dueling-combat")
			self.restored = called and loaded == true
			if self.restored then self.restoredFrom = "disk"
			else self.loadError = tostring(called and result or loaded) end
		end
		if resume and not self.restored then
			local called, loaded, result = pcall(window.ImportConfig, window, env.resumeConfig)
			self.restored = called and loaded == true
			if self.restored then self.restoredFrom = "resume"
			else
				self.loadError = tostring(called and result or loaded)
				window:Notify({Title = "이동 설정 복원 실패", Content = self.loadError, Kind = "Danger"})
			end
		end
		local beforeApply = window:ExportConfig()
		apply()
		snapshot, theme = window:ExportConfig(), window:GetTheme()
		self.ready = true
		if snapshot ~= beforeApply then self.dirty = true self:Flush() end
		local nextCheck = env.now() + 0.5
		window:Give(env.heartbeat:Connect(function()
			if not self.alive or not window.Alive or env.now() < nextCheck then return end
			nextCheck = env.now() + 0.5
			local current = window:GetTheme()
			if current ~= theme then theme = current self:Changed() end
			if self.dirty and env.now() - self.lastSavedAt >= 0.5 then self:Flush() end
		end))
		window:OnDestroy(function() self:Destroy() end)
	end
	function M:Destroy()
		if not self.alive then return end
		self.alive, self.ready = false, false
		self:Flush()
	end
	return M
end

end)()
factories.anticipation = (function()
return function(env)
	local M = {nextAt = 0, sequence = 0}
	function M:Reset()
		self.key, self.weapon, self.enemyWeapon, self.previous, self.lastAt, self.armed = nil, nil, nil, nil, nil, false
		self.active, self.last, self.lastJumping = nil, nil, nil
	end
	function M:Observe(h, target, now, ownRange)
		local meta = env.catalog:Attack(target.weapon, "Light01")
		local reach = env.weaponModes:Reach(meta)
		if not reach or reach <= 0 then self.armed, self.previous, self.lastAt = false, nil, nil return nil end
		local same = self.key == target.key and self.weapon == h.EquippedWeapon and self.enemyWeapon == target.weapon
		local gap = self.lastAt and now - self.lastAt
		local jumped = self.previous and math.abs(self.previous - target.distance) >= 4
		local jump = target.jumping == true and (not same or self.lastJumping ~= true) and target.distance <= (ownRange or reach)
		local crossed = same and self.armed and gap and gap > 0 and gap <= 0.35 and self.previous
			and math.abs(self.previous - target.distance) < 4 and target.distance <= reach + 0.1
		self.key, self.weapon, self.enemyWeapon = target.key, h.EquippedWeapon, target.weapon
		self.previous, self.lastAt, self.lastJumping = target.distance, now, target.jumping == true
		if not same or not gap or gap > 0.35 or gap < 0 or jumped then self.armed = false end
		if target.distance > reach + 0.7 then self.armed = true end
		if jump or crossed then
			self.armed = false
			return {reach = jump and (ownRange or reach) or reach, enemyReach = reach, distance = target.distance, reason = jump and "jump_in_range" or "range_entry"}
		end
	end
	function M:Eligible(target, entry, s, options, now)
		if not entry or self.active or now < self.nextAt or options.preGuard == false or options.humanStyle == false or not options.guard
			or not s.canBlock or s.held or s.busy or s.threat or s.critical or s.counter or s.attack or s.action
			or s.state ~= "APPROACH" and s.state ~= "RECOVER" or s.postureRatio < 0.65 or s.healthRatio < 0.35
			or s.postureRecovery or not target.animator or type(target.tracks) ~= "table"
			or target.blocking or target.dodging or target.jumping and entry.reason ~= "jump_in_range" or target.attackEta or (target.recovery or 0) > 0
			or target.part:GetAttribute("OpenForCritical") == true then return false end
		for track, record in pairs(target.tracks) do
			if track.IsPlaying then
				if not record.metas and not record.meta then return false end
				for _, meta in ipairs(record.metas or {record.meta}) do
					if meta.kind ~= "passive" and not (entry.reason == "jump_in_range" and (meta.kind == "jump" or meta.kind == "jumpPrepare")) then return false end
				end
			end
		end
		return true
	end
	function M:Begin(target, entry, now)
		self.sequence = self.sequence + 1
		self.active = {id = tostring(env.sessionId or "session") .. ":pre-guard:" .. self.sequence, target = target.key,
			sent = now, untilTime = now + 0.12, distance = entry.distance, reach = entry.reach, enemyReach = entry.enemyReach, reason = entry.reason, acknowledged = false}
		self.last, self.nextAt = self.active, now + 2.4
		return self.active
	end
	function M:ReleaseReason(h, target, options, now, threatened)
		local a = self.active
		if not a then return nil end
		if options.preGuard == false or options.humanStyle == false or not options.guard then return "disabled" end
		if a.target ~= target.key or self.weapon ~= h.EquippedWeapon or self.enemyWeapon ~= target.weapon then return "target_changed" end
		if target.part:GetAttribute("OpenForCritical") == true or (target.recovery or 0) > 0.05 then return "opening_priority" end
		if h.ActionManager.CurrentAction or h.ActionManager.CurrentMiniStun then return "action_priority" end
		if now >= a.untilTime and not threatened then return "pulse_expired" end
		if target.distance > a.reach + 0.8 then return "out_of_range" end
	end
	function M:End(reason)
		local a = self.active
		self.active = nil
		if a then a.endReason = reason end
		return a
	end
	M:Reset()
	return M
end

end)()

factories.feedback = (function()
return function(env)
	local M = {}
	function M:Reset(now)
		self.cutoff, self.streak, self.level, self.untilTime, self.lastUnknown, self.probe = now, 0, 0, 0, nil, nil
	end
	function M:Ready(now)
		if now < self.untilTime then return false end
		if self.probe and self.probe.done then self.probe = nil end
		return self.probe == nil
	end
	function M:Sent(request)
		if self.level > 0 then self.probe = request end
	end
	function M:Observed(request, accepted, now, impact)
		if impact then request.serverImpact = true else request.serverAck = accepted end
		if request.sent < self.cutoff then return false end
		local recovering = self.level > 0
		self:Reset(now)
		return recovering
	end
	function M:Expired(request, now)
		if request.feedbackExpired then return false end
		request.feedbackExpired = true
		local unconfirmed = request.started == true and request.serverAck == nil and request.serverImpact ~= true
		if not unconfirmed or request.sent < self.cutoff then return unconfirmed end
		if self.lastUnknown and now - self.lastUnknown > 10 then self.streak = 0 end
		self.lastUnknown, self.streak = now, self.streak + 1
		if request ~= self.probe and self.streak < 3 then return true end
		self.level = math.min(3, self.level + 1)
		local seconds = self.level == 1 and 1.5 or self.level == 2 and 3 or 5
		self.cutoff, self.untilTime, self.streak, self.probe = now, now + seconds, 0, nil
		return true, {seconds = seconds, level = self.level, evidence = "client_started_without_server_ack_or_impact"}
	end
	function M:Snapshot(now)
		local ready = self:Ready(now)
		return {level = self.level, streak = self.streak, remaining = math.max(0, self.untilTime - now), probing = self.probe ~= nil, ready = ready}
	end
	M:Reset(env.now())
	return M
end

end)()

factories.skill = (function()
return function(env)
	local profiles = {
		Beginner = {label = "초보자", low = 0.24, high = 0.34, unseen = 0.14, attention = 0.06, guardLead = 0.34,
			parryAfter = 99, readAfter = math.huge, attackDelay = 0.24, attackGap = 0.55, dashGap = 6, openingDelay = 0.24, parryGap = 0, guardHold = 0.85},
		Intermediate = {label = "중수", low = 0.09, high = 0.15, unseen = 0.09, attention = 0.035, guardLead = 0.25,
			parryAfter = 3, readAfter = 4, attackDelay = 0.08, attackGap = 0.28, dashGap = 4.5, parryGap = 5, guardHold = 0.75},
		Advanced = {label = "고수", low = 0.035, high = 0.075, unseen = 0.05, attention = 0.02, guardLead = 0.18,
			parryAfter = 2, readAfter = 0, attackDelay = 0, attackGap = 0.2, dashGap = 2.5, parryGap = 3.5, guardHold = 0.65},
	}
	local M = {mode = "Advanced", requested = "Advanced", profiles = profiles,
		nextParryAt = 0, guardHoldUntil = 0, precisionPlans = 0, normalStarts = 0, precisionStarts = 0, parryWindow = 7 / 30}
	local function random()
		local value = env.skillRandom and env.skillRandom() or math.random()
		return type(value) == "number" and value == value and math.max(0, math.min(1, value)) or 0.5
	end
	function M:Reset(learning)
		self.notices, self.noticeOrder, self.intent, self.last, self.opening = {}, {}, nil, nil, nil
		self.guardHoldUntil = 0
		if learning or not self.familiar then self.familiar, self.learnOrder, self.foes, self.foeOrder = {}, {}, {}, {} end
	end
	function M:Select(value, busy)
		local mode = profiles[value] and value or "Advanced"
		self.requested = mode
		if mode ~= self.mode and not busy then self.mode = mode self:Reset(false) end
		self.pending = mode ~= self.mode and mode or nil
		return self.mode
	end
	function M:Options(base)
		local result = {} for key, value in pairs(base) do result[key] = value end
		if self.mode == "Beginner" then result.heavy, result.jumpAttack, result.dashStyle, result.preGuard, result.dashAttack = false, false, false, false, false
		elseif self.mode == "Intermediate" then result.jumpAttack = false end
		result.skillDashGap = profiles[self.mode].dashGap
		result.skillMode = self.mode
		result.skillSimpleAim = self.mode == "Beginner"
		return result
	end
	local function visible(h, record)
		if type(env.skillVisibility) == "function" then return env.skillVisibility(h, record) == true end
		if not h.Root or not record.position then return false end
		local delta = record.position - h.Root.Position
		if delta.Magnitude > 0.01 and h.Root.CFrame.LookVector:Dot(delta.Unit) < 0.1 then return false end
		local camera = env.getCamera and env.getCamera() or workspace.CurrentCamera
		if not camera then return true end
		local ok, point, shown = pcall(camera.WorldToViewportPoint, camera, record.position)
		return not ok or shown == true and point.Z > 0
	end
	function M:Defense(h, threat, threats, latency, now, healthRatio, posture)
		if not threat or not threat.record then self.last = nil return nil end
		local p, record = profiles[self.mode], threat.record
		local block = h.ActionManager and h.ActionManager.BlockAction
		local window = block and block._parryDuration
		if type(window) == "number" and window == window and window >= 0.05 and window <= 0.6 then self.parryWindow = window end
		local maximum = h.OriginalModel and h.OriginalModel:GetAttribute("MaxPosture") or 125
		local guardable = threat.blockable == true and not threat.guardShatter and not threat.unblockable
		local key = tostring(record.key) .. ":" .. tostring(threat.group or threat.key or threat.meta and threat.meta.name or "attack")
		local entry = self.notices[key]
		if not entry or now - entry.seen > 4 then
			local pattern = tostring(record.key) .. ":" .. tostring(record.weapon or "") .. ":" .. tostring(threat.meta and threat.meta.name or "attack")
			if not self.familiar[pattern] then
				if #self.learnOrder >= 96 then self.familiar[table.remove(self.learnOrder, 1)] = nil end
				self.learnOrder[#self.learnOrder + 1] = pattern
			end
			local learned = math.min(8, (self.familiar[pattern] or 0) + 1) self.familiar[pattern] = learned
			local foe = tostring(record.key)
			if not self.foes[foe] then
				if #self.foeOrder >= 16 then self.foes[table.remove(self.foeOrder, 1)] = nil end
				self.foeOrder[#self.foeOrder + 1] = foe
			end
			self.foes[foe] = math.min(99, (self.foes[foe] or 0) + 1)
			local seen = visible(h, record)
			local opponents = {} for _, item in ipairs(threats or {}) do opponents[tostring(item.record and item.record.key)] = true end
			local count = 0 for _ in pairs(opponents) do count = count + 1 end
			local delay = p.low + (p.high - p.low) * random() - math.min(0.06, (learned - 1) * 0.015)
			delay = math.max(0.02, delay) + (seen and 0 or p.unseen) + math.min(3, math.max(0, count - 1)) * p.attention
			if not entry then
				if #self.noticeOrder >= 96 then self.notices[table.remove(self.noticeOrder, 1)] = nil end
				self.noticeOrder[#self.noticeOrder + 1] = key
			end
			local precision = learned >= p.parryAfter and p.parryGap > 0 and seen and threat.parryable == true
				and not threat.unparryable and not threat.guardShatter and not threat.unblockable
				and not h.IsBlocking and not block and now >= self.guardHoldUntil and now >= self.nextParryAt
				and healthRatio > 0.45 and posture >= maximum * 0.65 and (threat.eta or 0) >= (latency or 0) + 0.12
			if precision then self.nextParryAt = now + p.parryGap self.precisionPlans = self.precisionPlans + 1 end
			entry = {seen = now, due = now + delay, reaction = delay, learned = learned, visible = seen,
				parry = precision, mode = self.mode}
			self.notices[key] = entry
		end
		local emergency = self.mode ~= "Beginner" and (threat.guardShatter == true or threat.unblockable == true or threat.unparryable == true
			or (threat.postureCost or 0) >= posture * 0.8 or (threat.eta or 0) <= (latency or 0) + 0.04 or healthRatio <= 0.3)
		local response = {mode = self.mode, label = p.label, waiting = now < entry.due and not emergency, reaction = entry.reaction,
			learned = entry.learned, visible = entry.visible, parry = entry.parry and not emergency,
			guardLead = math.max(p.guardLead, self.parryWindow + 0.1), emergency = emergency,
			hold = guardable and (threat.postureCost or 0) < posture * 0.8 and posture >= maximum * 0.65 and healthRatio > 0.35 and p.guardHold or 0}
		self.last = response
		return response
	end
	function M:GuardPressed(now)
		local response = self.last
		if not response then return 0 end
		if response.parry then self.precisionStarts = self.precisionStarts + 1 return 0 end
		self.normalStarts = self.normalStarts + 1
		if response.hold > 0 then self.guardHoldUntil = math.max(self.guardHoldUntil, now + response.hold) end
		return self.guardHoldUntil
	end
	function M:CancelHold() self.guardHoldUntil = 0 end
	function M:Prediction(record, value)
		if (self.foes[tostring(record.key)] or 0) < profiles[self.mode].readAfter then return nil end
		return value
	end
	function M:AllowAttack(attack, record, now)
		if not attack then return true end
		if attack.kind == "Ultimate" or attack.dashFollowup or attack.kind == "JumpAttack"
			or self.mode ~= "Beginner" and (record.recovery or 0) > (attack.windup or 0) + 0.08
			or record.part and record.part:GetAttribute("OpenForCritical") == true then return true end
		local weapon = attack.meta and attack.meta.weapon
		if not self.intent or self.intent.target ~= record.key or self.intent.weapon ~= weapon or now > self.intent.expires then
			local delay = profiles[self.mode].attackDelay * (0.8 + random() * 0.4)
			self.intent = {target = record.key, weapon = weapon, due = now + delay, expires = now + 1}
		end
		return now >= self.intent.due
	end
	function M:Opening(record, visible, now)
		if not visible then self.opening = nil return false end
		if self.mode ~= "Beginner" then return true end
		if not self.opening or self.opening.target ~= record.key or self.opening.since ~= record.criticalSince then
			self.opening = {target = record.key, since = record.criticalSince, due = now + profiles.Beginner.openingDelay * (0.9 + random() * 0.2)}
		end
		return now >= self.opening.due
	end
	function M:Committed() self.intent = nil end
	function M:Interval(base, attack)
		if attack.kind == "Ultimate" or attack.dashFollowup then return base end
		return math.max(base, profiles[self.mode].attackGap)
	end
	function M:Snapshot()
		return {mode = self.mode, requested = self.requested, label = profiles[self.mode].label,
			pending = self.pending, pendingLabel = self.pending and profiles[self.pending].label, response = self.last,
			guardBalance = {parryGap = profiles[self.mode].parryGap, precisionPlans = self.precisionPlans,
				normalStarts = self.normalStarts, precisionStarts = self.precisionStarts, parryWindow = self.parryWindow,
				parryReadyAt = self.nextParryAt, holdUntil = self.guardHoldUntil}}
	end
	M:Reset(true)
	return M
end

end)()

factories.pressure = (function()
return function(env)
	local M = {}
	local function finite(value) return type(value) == "number" and value == value and value > -math.huge and value < math.huge end
	local function ratio(character)
		if not character or type(character.GetAttribute) ~= "function" then return nil end
		local health, maximum = character:GetAttribute("Health"), character:GetAttribute("MaxHealth")
		if not finite(health) or not finite(maximum) or maximum <= 0 or health < 0 then return nil end
		return math.max(0, math.min(1, health / maximum))
	end
	function M:Drop(reason)
		self.stage, self.healthStage, self.amount, self.roundFloor, self.reason, self.source = 0, 0, 0, 0, reason, "none"
	end
	function M:Reset(reason)
		self:Drop(reason or "체력 관측 대기")
		self.key, self.ownRatio, self.enemyRatio, self.gap, self.lastTime = nil, nil, nil, nil, nil
		self.match, self.matchId, self.ownScore, self.enemyScore, self.roundLead, self.roundKnown = nil, nil, nil, nil, nil, false
		self.lastOrdinaryAt, self.lastHeavyAt, self.lastHit, self.dangerUntil = nil, nil, nil, 0
	end
	function M:Hurt(now)
		if self.lastHit and now >= self.lastHit and now - self.lastHit <= 1.25 then
			self.dangerUntil = math.max(self.dangerUntil, now + 1.5)
			self:Drop("연속 피격 · 압박 조절 해제")
		end
		self.lastHit = now
	end
	local function score(value) return finite(value) and value >= 0 and value % 1 == 0 end
	function M:ReadRound(match)
		if not match or match.IsFinished or match.RoundState ~= "Active" or type(match.GetLocalCombatant) ~= "function"
			or type(match.Teams) ~= "table" then return nil end
		local own = match:GetLocalCombatant()
		local index = own and own.teamIndex
		local team = index and match.Teams[index]
		if type(team) ~= "table" or not score(team.score) then return nil end
		local enemyScore, count
		for otherIndex, other in pairs(match.Teams) do
			if otherIndex ~= index then
				if type(other) ~= "table" or not score(other.score) then return nil end
				enemyScore, count = math.max(enemyScore or 0, other.score), (count or 0) + 1
			end
		end
		if not count then return nil end
		return {own = team.score, enemy = enemyScore, lead = team.score - enemyScore}
	end
	function M:Update(own, enemy, key, now, enabled, risk, match)
		local matchChanged = self.match ~= match
		if matchChanged or self.key ~= key then
			local lastHit, dangerUntil = self.lastHit, self.dangerUntil
			self:Reset(matchChanged and "경기 변경" or "상대 변경")
			self.match, self.key = match, key
			if not matchChanged then self.lastHit, self.dangerUntil = lastHit, dangerUntil end
		end
		local round = self:ReadRound(match)
		self.matchId = match and type(match.MatchId) == "string" and match.MatchId or nil
		self.roundKnown, self.ownScore, self.enemyScore, self.roundLead = round ~= nil, round and round.own, round and round.enemy, round and round.lead
		local dt = self.lastTime and math.max(0, math.min(1, now - self.lastTime)) or 0
		self.lastTime, self.enabled = now, enabled ~= false
		self.ownRatio, self.enemyRatio = ratio(own), ratio(enemy)
		self.gap = self.ownRatio and self.enemyRatio and self.ownRatio - self.enemyRatio or nil
		if not self.enabled then self:Drop("체력 기반 압박 조절 꺼짐")
		elseif self.gap == nil then self:Drop("체력 데이터 미확인 · 기존 강도 유지")
		elseif self.ownRatio <= 0.4 then self:Drop("내 체력 40% 이하 · 압박 조절 해제")
		elseif risk then self:Drop(risk)
		elseif now < self.dangerUntil then self:Drop("연속 피격 · 압박 조절 해제")
		else
			local stage = self.healthStage
			if self.gap >= 0.3 and self.ownRatio >= 0.6 then stage = 2
			elseif stage == 2 and self.gap >= 0.24 and self.ownRatio >= 0.55 then stage = 2
			elseif self.gap >= 0.15 or stage > 0 and self.gap >= 0.1 then stage = 1
			else stage = 0 end
			self.healthStage = stage
			self.roundFloor = round and round.lead > 0 and 0.5 or 0
			self.stage = math.max(stage, self.roundFloor > 0 and 1 or 0)
			local desired = math.max(stage * 0.5, self.roundFloor)
			self.source = self.roundFloor > 0 and (stage > 0 and "health_and_round" or "round") or stage > 0 and "health" or "none"
			if self.amount < desired then self.amount = math.min(desired, self.amount + dt)
			else self.amount = math.max(desired, self.amount - dt) end
			self.reason = stage == 2 and "큰 체력 우세 · 공격·추격 압박 완화"
				or self.roundFloor > 0 and "라운드 우세 · 공격·추격 압박 완화"
				or stage == 1 and "체력 우세 · 공격 압박 완화" or "우세 보정 해소 · 기존 강도로 복귀"
		end
		return self:Snapshot()
	end
	function M:Options(base, now)
		local result = {} for key, value in pairs(base) do result[key] = value end
		if self.amount > 0 then
			if self.lastHeavyAt and now - self.lastHeavyAt < 3 * self.amount then result.heavy = false end
			result.skillDashGap = (base.skillDashGap or 0) * (1 + self.amount)
		end
		return result
	end
	local function ordinary(attack)
		return attack and attack.kind ~= "Ultimate" and attack.kind ~= "JumpAttack" and not attack.dashFollowup
	end
	function M:AllowAttack(attack, now, baseInterval)
		if not ordinary(attack) or self.amount <= 0 or not self.lastOrdinaryAt then return true end
		return now + 0.000001 >= self.lastOrdinaryAt + baseInterval * (1 + 0.3 * self.amount)
	end
	function M:Committed(attack, now)
		if ordinary(attack) then
			self.lastOrdinaryAt = now
			if attack.kind == "Heavy" then self.lastHeavyAt = now end
		end
	end
	function M:Snapshot()
		return {enabled = self.enabled, target = self.key, stage = self.stage, amount = self.amount, ownHealthRatio = self.ownRatio,
			enemyHealthRatio = self.enemyRatio, healthLead = self.gap, intervalMultiplier = 1 + 0.3 * self.amount,
			chaseGapMultiplier = 1 + self.amount, heavyMinimumGap = 3 * self.amount, reason = self.reason,
			source = self.source, healthStage = self.healthStage, roundFloor = self.roundFloor, roundKnown = self.roundKnown,
			ownScore = self.ownScore, enemyScore = self.enemyScore, roundLead = self.roundLead, matchId = self.matchId}
	end
	M:Reset()
	return M
end

end)()

factories.controller = (function()
return function(env)
	local G, catalog, memory, sensor, navigation = env.geometry, env.catalog, env.memory, env.sensor, env.navigation
	local input, characters, matches, lock = env.input, env.characters, env.matches, env.lock
	local scope, characterScope, criticalScope = env.scope.new(), env.scope.new(), env.scope.new()
	local context = input.InputActions.CharacterGameplayContext
	local weaponContext = context.EquippedWeaponContext
	local actions = {guard = weaponContext.GuardAction, dodge = context.DodgeAction, equip = context.EquipWeaponAction}
	local criticalRemote = assert(env.characterRemotes.Request.CriticalStrike, "찌르기 요청을 찾지 못했습니다")
	local model = {
		alive = true, running = false, state = "IDLE", message = "대기 중", targetName = "없음", distance = 0,
		attacks = 0, guards = 0, dodges = 0, elapsed = 0, lastFailure = "없음", latency = 0, defenseEvents = {},
		stats = {styleDashRequests = 0, styleDashStarted = 0, styleDashFollowups = 0, feedbackPauses = 0, unconfirmedRequests = 0, criticalRangeSkipped = 0, preGuardRequests = 0, preGuardStarted = 0, requests = 0, started = 0, contacts = 0, misses = 0, rejected = 0, unknown = 0, cancelled = 0, criticalRequests = 0, criticalStarted = 0, criticalRetries = 0, guardRetries = 0,
			ultimateRequests = 0, ultimateStarted = 0, jumpRequests = 0, jumpStarted = 0, dashRequests = 0, dashStarted = 0, dashFollowups = 0, opponentParries = 0,
			blocks = 0, parries = 0, avoided = 0, hitsTaken = 0, damageTaken = 0, errors = 0, decisions = 0},
		options = {skillMode = "Advanced", easePressure = true, attack = true, guard = true, dodge = true, ultimate = true, heavy = true, movement = true, humanStyle = true, preGuard = true, jumpAttack = true, dashAttack = true, dashStyle = true, antiParry = true, autoWeaponRange = true,
			lobby = false, range = 8, interval = 0.2, blockLead = 0.12, dodgeLead = 0.16, lookahead = 0.85,
			retreatHealth = 0.2, targetRange = 80, decisionRate = 25, prediction = true},
	}
	local skill = factories.skill(env)
	local feedback = factories.feedback(env)
	local pressure = factories.pressure(env)
	local combatOptions = model.options
	local listeners, held, nextInput, requests = {}, {}, {}, {}
	local target, currentHandler, boundManager, ownedTarget, previousTarget, wroteMove
	local move, dodgeDirection, driving = Vector3.zero, nil, false
	local nextDecision, nextPublish, nextAttack, nextUrgent = 0, 0, 0, 0
	local sensorRevision = 0
	local lastSamplePosition, lastSampleTime, ownVelocity = nil, nil, Vector3.zero
	local startedAt, activeTime, dodgeUntil, defenseUntil, counterUntil = 0, 0, 0, 0, 0
	local lastDefense, lastBlockKey, attackPending, tickBusy = nil, nil, nil, false
	local guardAttempt
	local criticalPart, criticalSent, criticalAttempt, criticalUltimate
	local function recordEvent(kind, value)
		if value and value.id and (kind == "attack_request" or kind == "attack_result" or kind == "attack_ack" or kind == "attack_impact" or kind == "offense_defense" or kind == "action_start") then local request = requests[tostring(value.id)] value.requestKey = request and request.traceId end
		if env.records then pcall(env.records.Event, env.records, kind, value) end
	end
	local function publish()
		model.elapsed = activeTime + (model.running and env.now() - startedAt or 0)
		for fn in pairs(listeners) do pcall(fn, model) end
	end
	local function release(kind)
		if held[kind] then
			held[kind] = nil
			if kind == "guard" then skill:CancelHold() end
			pcall(function() actions[kind]:Fire(false) end)
		end
	end
	local function releaseTarget()
		if ownedTarget and lock.Target == ownedTarget then
			local restore = previousTarget
			if restore and not restore:IsDescendantOf(workspace) then restore = nil end
			pcall(function() lock:SetTarget(restore) end)
		end
		ownedTarget, previousTarget = nil, nil
	end
	local function releaseMove()
		if wroteMove and input.CurrentInput.MoveDirection == wroteMove then input.CurrentInput.MoveDirection = Vector3.zero end
		wroteMove, move, driving = nil, Vector3.zero, false
	end
	local function endPreGuard(reason, retain)
		local a = env.anticipation and env.anticipation:End(reason)
		if not a then return end
		if not retain then release("guard") defenseUntil, guardAttempt = 0, nil end
		recordEvent("pre_guard_end", {id = a.id, reason = reason, acknowledged = a.acknowledged, observedResult = a.result,
			duration = math.max(0, env.now() - a.sent), evidence = "prediction_not_guaranteed_attack"})
	end
	local function releaseControls()
		pressure:Reset("전투 상태 초기화")
		endPreGuard("reset")
		if env.anticipation then env.anticipation:Reset() end
		if env.footwork then env.footwork:Reset() end
		if env.dash then env.dash:Reset() end
		if env.jump then env.jump:Reset() end
		release("guard") release("dodge") release("equip") releaseMove() releaseTarget()
		criticalScope:Destroy()
		criticalPart, criticalSent, criticalAttempt, criticalUltimate = nil, false, nil, nil
		defenseUntil, dodgeUntil, dodgeDirection = 0, 0, nil
		guardAttempt = nil
	end
	local function fire(kind, now, seconds)
		local action = actions[kind]
		if held[kind] or now < (nextInput[kind] or 0) or action:GetAttribute("AbsoluteEnabled") ~= true then return false end
		held[kind] = now + seconds
		nextInput[kind] = now + (kind == "equip" and 2 or kind == "dodge" and 0.3 or 0.08)
		action:Fire(true)
		if kind == "guard" then
			local untilTime = skill:GuardPressed(now)
			if untilTime > now then held.guard = math.max(held.guard, untilTime) defenseUntil = math.max(defenseUntil, untilTime) end
		end
		recordEvent("input", {action = kind})
		return true
	end
	local function living(h)
		return h and h.IsBaseLoaded and h.Root and h.Root.Parent and h.OriginalModel and h.OriginalModel.Parent
			and h.OriginalModel:GetAttribute("IsDead") ~= true and (h.OriginalModel:GetAttribute("Health") or 1) > 0
	end
	local function keyOf(character)
		return tostring(character:GetAttribute("UserId") or character:GetAttribute("UniqueCharacterId") or character)
	end
	local function setTarget(record)
		if lock.ForcedPlayerLock or lock.ForcedTargetLock or not record then return end
		if lock.Target ~= record.part then
			if not ownedTarget then previousTarget = lock.Target end
			lock:SetTarget(record.part)
			ownedTarget = record.part
		end
	end
	local function safe(callback)
		return function(...)
			if not model.alive then return end
			local ok, problem = pcall(callback, ...)
			if not ok then model:Fail(problem) end
		end
	end
	local function watchCritical(part)
		if criticalPart == part then return end
		criticalScope:Destroy()
		criticalScope = env.scope.new()
		criticalPart, criticalSent, criticalAttempt, criticalUltimate = part, false, nil, nil
		criticalScope:Give(part:GetAttributeChangedSignal("OpenForCritical"):Connect(safe(function()
			criticalSent, criticalAttempt, criticalUltimate, nextDecision = false, nil, nil, 0
		end)))
	end
	local function onHandler(h)
		releaseControls()
		characterScope:Destroy()
		characterScope = env.scope.new()
		currentHandler, target, requests, attackPending = h, nil, {}, nil
		feedback:Reset(env.now()) skill:Reset(true)
		boundManager = h and h.ActionManager
		model.postureRecovery = false
		lastSamplePosition, lastSampleTime, ownVelocity = nil, nil, Vector3.zero
		lastBlockKey, lastDefense = nil, nil
		if not h or not h.ActionManager then return end
		local manager = h.ActionManager
		characterScope:Give(manager.ActionStarted:Connect(safe(function(action)
			nextDecision = 0
			if env.dash and env.dash:Started(action) then
				model.stats.dashStarted = model.stats.dashStarted + 1
				if env.dash.pending.style then model.stats.styleDashStarted = model.stats.styleDashStarted + 1 end
				recordEvent("dash_start", {target = env.dash.pending.key, style = env.dash.pending.style})
			end
			local dropsQueue = action.ActionType == "Dodge" or action.ActionType == "Stagger"
				and not (action.StaggerInfo and action.StaggerInfo.keepQueuedAction)
			if attackPending and dropsQueue then
				local request = attackPending
				attackPending = nil
				if not request.started and not request.done then
					request.done, request.cancelled = true, true
					model.stats.cancelled = model.stats.cancelled + 1
					recordEvent("attack_result", {id = request.id, weapon = request.meta.weapon, attack = request.meta.name,
						result = "cancelled", reason = "게임의 회피·경직으로 예약 취소"})
				end
			end
			if model.running then recordEvent("action_start", {action = action.ActionType, id = action.Properties and action.Properties.uniqueId and tostring(action.Properties.uniqueId), attack = action.Properties and action.Properties.attackName}) end
			if model.running and action.ActionType == "Jump" then model.stats.jumpStarted = model.stats.jumpStarted + 1
			elseif model.running and (action.ActionType == "Ultimate" or action.ActionType == "UltimateAbility") then model.stats.ultimateStarted = model.stats.ultimateStarted + 1
			elseif model.running and action.ActionType == "CriticalStrike" then
				model.stats.criticalStarted = model.stats.criticalStarted + 1
				if criticalAttempt then criticalAttempt.acknowledged = true end
			end
			if action.ActionType == "BasicAttack" and action.Properties then
				local request = requests[tostring(action.Properties.uniqueId)]
				if request and not request.started then
					request.started = true
					model.stats.started = model.stats.started + 1
					if attackPending == request then attackPending = nil end
				end
			end
		end)))
		if manager.ActionEnded then characterScope:Give(manager.ActionEnded:Connect(safe(function() nextDecision = 0 end))) end
		if manager.BlockActionStarted then
			characterScope:Give(manager.BlockActionStarted:Connect(safe(function()
				if guardAttempt then guardAttempt.acknowledged = true end
				local a = env.anticipation and env.anticipation.active
				if a and not a.acknowledged then
					a.acknowledged = true model.stats.preGuardStarted = model.stats.preGuardStarted + 1
					recordEvent("pre_guard_started", {id = a.id, evidence = "client_BlockActionStarted"})
				end
				if model.running then recordEvent("block_start", {}) end
			end)))
		end
		local lastHealth = h.OriginalModel:GetAttribute("Health")
		characterScope:Give(h.OriginalModel:GetAttributeChangedSignal("Health"):Connect(safe(function()
			local health = h.OriginalModel:GetAttribute("Health")
			if model.running and type(health) == "number" and type(lastHealth) == "number" and health < lastHealth then
				model.stats.damageTaken = model.stats.damageTaken + lastHealth - health
				pressure:Hurt(env.now()) nextDecision = 0
				recordEvent("health_loss", {amount = lastHealth - health, health = health})
			end
			lastHealth = health
		end)))
	end
	function model:Subscribe(fn)
		listeners[fn] = true fn(self)
		return function() listeners[fn] = nil end
	end
	function model:Snapshot()
		local result = {running = self.running, state = self.state, message = self.message, lastFailure = self.lastFailure,
			target = self.targetName, distance = self.distance, attacks = self.attacks, guards = self.guards, dodges = self.dodges,
			latency = self.latency, stats = {}, sensorCount = sensor.count, attackAnimations = catalog.count,
			connections = scope.count + characterScope.count + criticalScope.count, threat = self.lastThreat, transitions = self.transitions,
			defenseEvents = self.defenseEvents, weaponName = self.weaponName, combatMode = self.combatMode,
			combatModeLabel = self.combatModeLabel, effectiveRange = self.effectiveRange, feedback = feedback:Snapshot(env.now()), skill = skill:Snapshot(), pressure = pressure:Snapshot()}
		for key, value in pairs(self.stats) do result.stats[key] = value end
		return result
	end
	function model:SyncWeaponMode(h)
		local mode = env.weaponModes:Resolve(h)
		local name = h and h.EquippedWeapon or nil
		local id = mode and mode.name or "Default"
		local manager = h and h.ActionManager
		local busy = manager and (manager.CurrentAction ~= nil or manager.BlockAction ~= nil) or h and h.IsDodging or attackPending ~= nil or held.guard ~= nil
			or env.jump and env.jump.pending ~= nil or env.dash and env.dash.pending ~= nil
		skill:Select(self.options.skillMode, busy == true)
		combatOptions = skill:Options(env.weaponModes:Options(h, self.options))
		if self.weaponName ~= name or self.combatMode ~= id then
			local previous = self.combatMode
			releaseControls()
			attackPending = nil
			self.postureRecovery = false
			recordEvent("mode_change", {from = previous, to = id, weapon = name, reason = "장착 무기 자동 감지"})
		end
		self.weaponName, self.combatMode = name, id
		self.combatModeLabel = mode and mode.label or name and "무기 데이터 대기" or "무기 장착 대기"
		self.effectiveRange = combatOptions.range
		return combatOptions
	end
	function model:Start()
		if not self.alive or self.running then return end
		self:SyncWeaponMode(characters:GetLocalCharacterHandler())
		self.running, startedAt = true, env.now()
		nextDecision, nextPublish = 0, 0
		self.message = "자동 전투 시작"
		publish()
	end
	function model:Stop(reason)
		if self.running then activeTime = activeTime + env.now() - startedAt end
		self.running, self.state = false, "IDLE"
		feedback:Reset(env.now()) skill:Reset(true)
		releaseControls()
		self.message = reason or "중지됨"
		publish()
	end
	function model:Fail(problem)
		self.stats.errors = self.stats.errors + 1
		self.lastFailure = tostring(problem)
		recordEvent("error", {message = self.lastFailure})
		self:Stop("오류로 중지 · 안내 탭에서 원인 확인")
	end
	function model:Destroy()
		if not self.alive then return end
		if self.unbind then pcall(self.unbind) self.unbind = nil end
		if env.monitor then env.monitor:Destroy() end
		if env.records then env.records:Destroy() end
		if env.farm then env.farm:Destroy() end
		if env.skins then env.skins:Destroy() end
		self:Stop("종료됨") self.alive = false
		characterScope:Destroy() scope:Destroy() sensor:Destroy()
		if env.teleport then env.teleport:Destroy() end
		if env.settings then env.settings:Destroy() end
		listeners, requests = {}, {}
	end
	function model:ApplyOptions(options)
		if options.easePressure == false then pressure:Drop("체력 기반 압박 조절 꺼짐") end
		if options.humanStyle ~= nil and self.options.humanStyle ~= options.humanStyle and env.footwork then env.footwork:Reset() end
		for key, value in pairs(options) do if self.options[key] ~= nil then self.options[key] = value end end
		self:SyncWeaponMode(characters:GetLocalCharacterHandler())
		if not self.options.guard or self.options.preGuard == false or self.options.humanStyle == false then endPreGuard("disabled") end
		if env.dash and (not self.options.dashAttack or not self.options.attack or not self.options.movement or not self.options.dodge) then env.dash:Reset() end
		if not self.options.guard then release("guard") end
		if not self.options.movement then releaseMove() end
		nextDecision = 0
	end
	local function pickTarget(records)
		local best, score
		for _, record in ipairs(records) do
			if record.part:GetAttribute("OpenForCritical") == true
				and record.distance <= combatOptions.range then
				return record
			end
			local value = record.distance - (target == record and 3 or 0)
			if not score or value < score then best, score = record, value end
		end
		return best
	end
	local function chooseAttack(h, record, latency, delay, predictedNext)
		if delay == nil then return nil end
		return env.offense:Choose(h, record, latency, combatOptions, delay, nil, predictedNext)
	end
	local function requestAttack(h, record, attack, now)
		if now < nextAttack or attackPending or not feedback:Ready(now) then return false end
		local manager = h.ActionManager
		if attack.kind == "Ultimate" then
			local delay = env.timing:QueueDelay(h)
			local contact, reason
			if delay ~= nil then contact, reason = env.offense:UltimateContact(h, record, attack.meta, model.latency, combatOptions or model.options, delay) end
			if not contact then
				recordEvent("ultimate_range_skip", {target = record.key, reason = reason or "현재 행동에서 타격 거리 재확인 대기"})
				return false
			end
			attack.distance, attack.reach = contact.distance, contact.reach
		end
		if not manager:TryQueueBasicAttack(attack.kind) then
			nextAttack = now + 0.15
			return false
		end
		local properties = manager._queuedActionProperties
		if not properties or properties.uniqueId == nil then error("게임 공격 요청 식별자를 확인하지 못했습니다") end
		local request = {traceId = tostring(env.sessionId or "session") .. ":request:" .. tostring(model.stats.requests + 1), id = tostring(properties.uniqueId), key = record.key, target = record.character, record = record,
			meta = attack.meta, range = model.effectiveRange, sent = now, expires = now + attack.meta.complete / attack.meta.speed + model.latency * 3 + 1,
			seen = {}, contact = false, enemyDodging = record.dodging, enemyBlocking = record.blocking,
			postureBefore = h.OriginalModel:GetAttribute("Posture"), targetHealthBefore = record.character:GetAttribute("Health")}
		requests[request.id], attackPending = request, request
		feedback:Sent(request)
		if env.footwork and model.options.humanStyle ~= false then env.footwork:Committed(h, record, attack, now) end
		nextAttack = now + skill:Interval(model.options.interval, attack)
		skill:Committed() pressure:Committed(attack, now)
		model.attacks, model.stats.requests = model.attacks + 1, model.stats.requests + 1
		if attack.kind == "Ultimate" then model.stats.ultimateRequests = model.stats.ultimateRequests + 1 end
		recordEvent("attack_request", {id = request.id, weapon = attack.meta.weapon, attack = attack.meta.name, target = record.key,
			windup = attack.windup, commit = attack.commit, trigger = attack.trigger, mode = attack.mode,
			reason = attack.reason, styleReason = attack.styleReason, deadlineSeconds = request.expires - now, opening = math.max(record.recovery or 0, record.criticalRemaining or 0)})
		return true
	end
	local function observeReactions(records, now, latency)
		for _, record in ipairs(records) do
			local reaction = record.lastReaction
			if reaction and reaction.sequence ~= record.usedReaction then
				local best, gap, ambiguous
				for _, request in pairs(requests) do
					local compatible = (reaction.name ~= "UltimateParry" or request.meta.name == "Ultimate")
						and (reaction.name ~= "Parry" or request.meta.name ~= "Ultimate")
					if compatible and request.target == record.character and request.contact and request.lastImpactAt and not request.defenseObserved then
						local distance = math.abs(reaction.at - request.lastImpactAt)
						if reaction.at >= request.sent and distance <= math.max(0.2, latency * 2 + 0.05) then
							if gap and math.abs(distance - gap) < 0.05 then ambiguous = true
							elseif not gap or distance < gap then best, gap, ambiguous = request, distance, false end
						end
					end
				end
				if best and not ambiguous then
					local own = characters:GetLocalCharacterHandler()
					local posture = own and own.OriginalModel:GetAttribute("Posture")
					record.usedReaction, best.defenseObserved = reaction.sequence, true
					memory:OffenseDefense(record.key, reaction.name, best.meta.weapon .. ":" .. best.meta.name, now)
					if reaction.name:find("Parry", 1, true) then model.stats.opponentParries = model.stats.opponentParries + 1 end
					recordEvent("offense_defense", {id = best.id, weapon = best.meta.weapon, attack = best.meta.name,
						outcome = reaction.name, target = record.key, correlated = true, observationGap = gap,
						postureBefore = best.postureBefore, postureAfter = posture,
						targetHealthBefore = best.targetHealthBefore, targetHealthAfter = record.character:GetAttribute("Health")})
				elseif now - reaction.at > 0.6 then record.usedReaction = reaction.sequence end
			end
		end
	end
	local function traceDecision(now, decision)
		if env.records and env.records.Decision then
			local ok, problem = pcall(env.records.Decision, env.records, decision, now)
			if not ok and env.records.DiagnosticError then pcall(env.records.DiagnosticError, env.records, problem) end
		end
	end
	local function traceWait(now, reason)
		model.lastThreat = nil
		model.lastDecision = {time = now, state = model.state, reason = reason, chosenAction = "None", ready = false}
		traceDecision(now, model.lastDecision)
	end
	local function decide(now)
		driving = false
		local h, match = characters:GetLocalCharacterHandler(), matches.ActiveLocalPlayerMatch
		if h ~= currentHandler or (h and h.ActionManager ~= boundManager) then onHandler(h) end
		local options = model:SyncWeaponMode(h)
		local ready = living(h) and h.ActionManager and not h:GetIgnoreInput() and not env.spectate.IsSpectating
			and not env.cinematics.ActiveCinematic and not env.player:GetAttribute("SpectatingMatch")
		if match then ready = ready and match:GetLocalCombatant() ~= nil and not match.IsFinished and match.RoundState == "Active"
		else ready = ready and options.lobby and not env.player:GetAttribute("LobbyPvPOff") end
		if not ready then
			releaseControls() target = nil model.state = "IDLE" model.targetName = "없음" model.distance = 0
			model.message = match and "라운드 시작·부활 대기" or options.lobby and "로비 PvP 설정·생존 상태 확인" or "경기 참가·준비 대기"
			traceWait(now, model.message)
			return
		end
		if lastSampleTime and now > lastSampleTime then
			local delta, dt = h.Root.Position - lastSamplePosition, now - lastSampleTime
			if delta.Magnitude < 25 and dt < 0.5 then ownVelocity = ownVelocity:Lerp(delta / dt, 0.5) else ownVelocity = Vector3.zero end
		end
		lastSamplePosition, lastSampleTime = h.Root.Position, now
		local ping = env.ping:GetPing()
		if type(ping) ~= "number" or ping ~= ping then ping = 0.12 end
		local latency = math.max(0.015, math.min(0.25, ping * 0.5))
		model.latency = latency
		navigation:Prepare(h)
		local records = sensor:Sample(h, match, options, now)
		observeReactions(records, now, latency)
		target = pickTarget(records)
		if not target then
			releaseControls() model.state, model.message, model.targetName, model.distance = "IDLE", "공격 가능한 상대 대기", "없음", 0
			traceWait(now, model.message)
			return
		end
		local threats = sensor:Threats(h, ownVelocity, records, latency, options)
		local threat = threats[1]
		model.lastThreat = threat and {key = threat.record.key, name = threat.meta.name, eta = threat.eta, blockable = threat.blockable,
			parryable = threat.parryable, unblockable = threat.unblockable, unparryable = threat.unparryable,
			undodgeable = threat.undodgeable, guardShatter = threat.guardShatter,
			postureCost = threat.postureCost, preparing = threat.preparing, estimated = threat.estimated} or nil
		if threat then target = threat.record end
		setTarget(target)
		watchCritical(target.part)
		local enemyPlayer = env.players:GetPlayerByUserId(target.character:GetAttribute("UserId") or 0)
		model.targetName, model.distance = enemyPlayer and enemyPlayer.DisplayName or "상대", target.distance
		local entry
		if env.anticipation then
			local reason = env.anticipation:ReleaseReason(h, target, options, now, threat ~= nil)
			if reason then endPreGuard(reason) end
			entry = env.anticipation:Observe(h, target, now, options.range)
		end
		local manager, original = h.ActionManager, h.OriginalModel
		local spacing = env.weaponModes:Spacing(h, target, options)
		local action = manager.CurrentAction
		local blockReleasing = manager.BlockAction and manager.BlockAction._isReleasing == true
		local canBlock = not blockReleasing and (h.IsBlocking or manager.BlockAction ~= nil or manager:CanStartBlock())
		local canDodge = manager:CanStartDodge()
		local canAttack = not manager._queuedActionType and not manager.CurrentMiniStun and not manager.IsSwappingWeapon
			and not manager.BlockAction and not h._desiredQueuedAction
			and (not action or action.CanCancel or action.CanQueueActions or action.CanQueueBasicAttacks or action.CanChainBasicAttack)
		if not h.EquippedWeapon then
			release("guard") move = Vector3.zero
			if options.attack then fire("equip", now, 0.06) end
			model.state, model.message = "RECOVER", "무기 장착 대기"
			traceWait(now, model.message)
			return
		end
		if not catalog.weapons[h.EquippedWeapon] then
			releaseControls() model.state, model.message = "IDLE", "현재 무기의 공격 데이터를 읽지 못했습니다"
			traceWait(now, model.message)
			return
		end
		for id, request in pairs(requests) do
			if request.record and request.record.dodging then request.enemyDodging = true end
			if now >= request.expires then
				if not request.done then
					model.stats.unknown = model.stats.unknown + 1 model.lastFailure = "공격 결과 미수신"
					local unconfirmed, pause = feedback:Expired(request, now)
					if unconfirmed then model.stats.unconfirmedRequests = model.stats.unconfirmedRequests + 1 end
					recordEvent("attack_result", {id = request.id, weapon = request.meta.weapon, attack = request.meta.name, result = "unknown",
						unconfirmed = unconfirmed == true, serverAck = request.serverAck, impactObserved = request.serverImpact == true})
					if pause then model.stats.feedbackPauses = model.stats.feedbackPauses + 1 recordEvent("feedback_pause", pause) end
				end
				if attackPending == request then attackPending = nil end
				requests[id] = nil
			end
		end
		local feedbackReady = feedback:Ready(now)
		local profile = memory:Profile(target.key)
		local health, maxHealth = original:GetAttribute("Health") or 1, original:GetAttribute("MaxHealth") or 1
		local posture, maxPosture = original:GetAttribute("Posture") or 0, original:GetAttribute("MaxPosture") or 125
		if env.offense.PostureRecovery then model.postureRecovery = env.offense:PostureRecovery(h, model.postureRecovery) end
		local broken = posture <= 0 or original:GetAttribute("OpenForCritical") == true
			or h.Root and type(h.Root.GetAttribute) == "function" and h.Root:GetAttribute("OpenForCritical") == true
		local pressureRisk = broken and "방어막 파괴 · 압박 조절 해제"
			or (manager.CurrentMiniStun or action and action.ActionType == "Stagger") and "경직 중 · 압박 조절 해제" or nil
		local pressureState = pressure:Update(original, target.character, target.key, now, options.easePressure, pressureRisk, match)
		options = pressure:Options(options, now) combatOptions = options
		local skillResponse = skill:Defense(h, threat, threats, latency, now, health / math.max(1, maxHealth), posture)
		local parrySafe, parryRemaining = env.timing:CanPreserveParry(h, threats, latency)
		local blockSafe = threat and threat.unblockable ~= true and not threat.guardShatter and (parrySafe or threat.blockable and threat.postureCost < posture * 0.8)
		if threat and not blockSafe and held.guard and manager.BlockAction then
			release("guard")
			if guardAttempt then guardAttempt.escape = true end
		end
		if guardAttempt and guardAttempt.escape and manager.BlockAction then canBlock = false end
		local needDodge = threat and not (options.guard and canBlock and blockSafe)
		local dodge = needDodge and threat and not threat.preparing and canDodge and options.dodge
			and navigation:SafeDodge(h, target, threats, records, latency, options.range) or nil
		local criticalVisible = target.part:GetAttribute("OpenForCritical") == true and navigation:LineOfSight(h, target)
		local criticalOpportunity = criticalVisible and target.distance <= options.range
		local skillOpeningReady = skill:Opening(target, criticalVisible, now)
		if criticalVisible and options.attack and not threat then
			release("guard") defenseUntil = 0
		end
		local criticalClass = manager.LoadedActions and manager.LoadedActions.CriticalStrike
		local criticalRange = criticalClass and criticalClass.AlignSnapDistance or options.range
		criticalRange = math.min(options.range, type(criticalRange) == "number" and criticalRange or options.range)
		local canCritical = not manager.CurrentMiniStun and not manager.IsSwappingWeapon
			and (not action or action.ActionType ~= "CriticalStrike" and not action.IsServerLocked and (action.CanCancel or action.CriticalStrikeAllowed))
			and not manager.BlockAction and not h.IsBlocking
		local criticalChanged = criticalAttempt and (criticalAttempt.action ~= action
			or criticalAttempt.canCancel ~= (action and action.CanCancel)
			or criticalAttempt.allowed ~= (action and action.CriticalStrikeAllowed)
			or criticalAttempt.queued ~= manager._queuedActionProperties
			or math.abs(criticalAttempt.distance - target.distance) >= 0.75)
		local criticalRetry = criticalAttempt and not criticalAttempt.acknowledged and criticalAttempt.tries < 3
			and (criticalAttempt.tries < 2 or criticalChanged)
			and now - criticalAttempt.sent >= math.max(0.35, latency * 3 + 0.15)
		local criticalReady = criticalOpportunity and skillOpeningReady and canCritical and (not criticalSent or criticalRetry)
		if criticalUltimate and not criticalUltimate.failed then
			local request = criticalUltimate.request
			if request and (request.rejected or request.done and not request.contact or now >= request.expires and not request.contact) then
				criticalUltimate.failed = true
				recordEvent("stun_ultimate_fallback", {target = target.key, reason = request.rejected and "서버 거절" or "타격 미확인"})
			end
		end
		local stunUltimatePending = criticalOpportunity and criticalUltimate and not criticalUltimate.failed
		local delay = env.timing:QueueDelay(h)
		local stunUltimate, stunUltimateReason, reservingUltimate
		if criticalOpportunity and skillOpeningReady and not threat and not criticalSent and not criticalUltimate and delay ~= nil then
			local wait = math.max(delay, nextAttack - now, 0)
			local candidate
			candidate, stunUltimateReason = env.offense:StunUltimate(h, target, latency, options, wait)
			if candidate then
				if candidate.ready and canAttack and not attackPending and feedbackReady and now >= nextAttack then
					stunUltimate = candidate
				else
					reservingUltimate = true
					stunUltimateReason = not feedbackReady and "서버 공격 확인 대기" or candidate.ready and "찌르기 기회 궁극기 사용 대기" or "궁극기 사용 가능 상태 대기"
				end
			end
		end
		local stunUltimateApproach
		if criticalVisible and skillOpeningReady and not threat and not criticalSent and not criticalUltimate and not stunUltimate
			and not reservingUltimate and canAttack and not attackPending and delay ~= nil and not h.IsDodging
			and not (action and action.ActionType == "Jump") then
			stunUltimateApproach = env.offense:StunUltimateApproach(h, target, latency, options, math.max(delay, nextAttack - now, 0))
		end
		local stunUltimateWaiting = reservingUltimate or (criticalOpportunity and not criticalSent and not criticalUltimate and not stunUltimate
			and options.attack and options.ultimate and canAttack and not attackPending
			and (original:GetAttribute("UltimateEnergy") or 0) >= 100 and target.criticalRemaining == nil
			and target.criticalSince and now >= target.criticalSince and now - target.criticalSince < math.min(0.18, latency + 0.06)
			and (type(h.CanPerformUltimate) ~= "function" or h:CanPerformUltimate()))
		local ownJumping = action and action.ActionType == "Jump"
		local jumpFollowup = env.jump and env.jump:Followup(h, target, latency, options, now)
		local jumpWaiting = env.jump and env.jump.pending ~= nil
		local predictedNext = skill:Prediction(target, memory:PredictNext(target.key, now))
		local dashFollowup = env.dash and env.dash:Followup(h, target, latency, options, now, threat ~= nil)
		local dashWaiting = env.dash and env.dash.pending ~= nil
		local bestAttack, cadenceWaiting
		if not ownJumping and not jumpWaiting and not dashWaiting and not criticalOpportunity and not stunUltimateApproach and not threat and canAttack and not attackPending and feedbackReady and options.attack then
			bestAttack, cadenceWaiting = chooseAttack(h, target, latency, delay, predictedNext)
		end
		local skillAttackWaiting = bestAttack and not skill:AllowAttack(bestAttack, target, now)
		if skillAttackWaiting then bestAttack = nil end
		local pressureWaiting = bestAttack and not pressure:AllowAttack(bestAttack, now, skill:Interval(model.options.interval, bestAttack))
		if pressureWaiting then bestAttack = nil end
		local dashOpportunity = not pressureWaiting and not skillAttackWaiting and env.dash and feedbackReady and not threat and not criticalOpportunity and not stunUltimateApproach and not attackPending and now >= nextAttack
			and not held.guard and not ownJumping and not jumpWaiting and not model.postureRecovery
			and not bestAttack and env.dash:Opportunity(h, target, records, latency, options, now)
		local queueWaiting = not dashFollowup and not bestAttack and delay and delay > 0 and not criticalOpportunity
		local jumpOpportunity = not pressureWaiting and not skillAttackWaiting and env.jump and feedbackReady and not threat and not dashWaiting and not dashOpportunity and not criticalOpportunity and not stunUltimateApproach and not attackPending and not held.guard
			and not (bestAttack and bestAttack.kind == "Ultimate") and env.jump:Opportunity(h, target, records, latency, options, now)
		local ultimateSetup = not threat and not criticalOpportunity and not stunUltimateApproach and not attackPending and canAttack
			and not (bestAttack and bestAttack.kind == "Ultimate") and env.offense.UltimatePosition
			and env.offense:UltimatePosition(h, target, latency, options)
		local counter = now < counterUntil or (bestAttack and target.recovery > bestAttack.windup + 0.04)
		local plan = env.policy.plan({ready = true, target = true, distance = target.distance, threat = threat,
			latency = latency, timingBias = profile.timingBias, posture = posture, postureRatio = posture / math.max(1, maxPosture),
			blocking = held.guard ~= nil and not blockReleasing,
			healthRatio = health / math.max(1, maxHealth), canBlock = canBlock, canDodge = canDodge,
			safeDodge = dodge ~= nil, dodging = not ownJumping and h.IsDodging or now < dodgeUntil, canAttack = canAttack,
			blockRecovering = manager.BlockAction ~= nil, pending = jumpWaiting or attackPending ~= nil or now < nextAttack
				or (criticalSent and target.part:GetAttribute("OpenForCritical") == true),
			ownJumping = ownJumping, jumpFollowup = jumpFollowup, jumpOpportunity = jumpOpportunity,
			dashOpportunity = dashOpportunity, dashFollowup = dashFollowup, dashWaiting = dashWaiting,
			parryWait = profile.lastParried and now - profile.lastParried < math.min(0.75,
				0.1 + (profile.parryRate or 0) * 0.12 + math.max(0, (profile.parryStreak or 1) - 1) * 0.16),
			enemyDodging = target.dodging, enemyBlocking = target.blocking, enemyJumping = target.jumping,
			bestAttack = bestAttack, counter = counter, criticalReady = criticalReady,
			canCritical = canCritical == true, criticalWaiting = options.attack and criticalOpportunity,
			parrySafe = parrySafe, queueWaiting = queueWaiting, cadenceWaiting = cadenceWaiting,
			postureRecovery = model.postureRecovery,
			safeCounter = bestAttack and not target.blocking and target.recovery > bestAttack.windup + 0.08,
			parryLead = env.weaponModes:ParryLead(h, latency, options),
			skillNoticeWaiting = skillResponse and skillResponse.waiting, skillParry = skillResponse and skillResponse.parry,
			skillMode = options.skillMode, skillOpeningWaiting = criticalVisible and not skillOpeningReady and not criticalSent and not criticalUltimate,
			skillGuardLead = skillResponse and skillResponse.guardLead, skillAttackWaiting = skillAttackWaiting == true, pressureWaiting = pressureWaiting == true,
			criticalApproach = criticalOpportunity and target.distance > criticalRange, feedbackWaiting = not feedbackReady,
			stunUltimate = stunUltimate, stunUltimatePending = stunUltimatePending, stunUltimateWaiting = stunUltimateWaiting,
			stunUltimateApproach = stunUltimateApproach,
			stunUltimateWaitReason = stunUltimateReason,
			ultimateSetup = ultimateSetup,
			predictedNext = predictedNext}, options)
		if not pressureWaiting and not skillAttackWaiting and env.dash and options.dashStyle == true and feedbackReady and canAttack and not attackPending and not held.guard
			and not criticalVisible and not threat and not ownJumping and not jumpWaiting and not dashWaiting
			and not queueWaiting and not model.postureRecovery and now >= nextAttack and now >= counterUntil
			and not plan.action and not plan.attack and (plan.state == "APPROACH" or plan.state == "RECOVER")
			and not (env.anticipation and env.anticipation.active) then
			local opportunity = env.dash:StyleOpportunity(h, target, records, latency, options, now, spacing)
			if opportunity then
				dashOpportunity = opportunity
				plan = {state = "APPROACH", move = "dodge", action = "Dash", reason = opportunity.reason}
			end
		end
		local preGuard = env.anticipation and env.anticipation:Eligible(target, entry, {
			canBlock = canBlock, held = held.guard ~= nil or h.IsBlocking or manager.BlockAction ~= nil,
			busy = action ~= nil or attackPending ~= nil or manager._queuedActionType ~= nil or h._desiredQueuedAction ~= nil
				or manager.IsSwappingWeapon or manager.CurrentMiniStun or jumpWaiting or dashWaiting or now < dodgeUntil or ultimateSetup or skillAttackWaiting or pressureWaiting,
			threat = threat ~= nil, critical = criticalVisible or stunUltimateApproach ~= nil, counter = counter, attack = bestAttack or plan.attack,
			action = plan.action, state = plan.state, postureRatio = posture / math.max(1, maxPosture), healthRatio = health / math.max(1, maxHealth),
			postureRecovery = model.postureRecovery}, options, now)
		if env.anticipation and env.anticipation.active and (threat or plan.attack or plan.action) then
			endPreGuard(threat and "reactive_defense" or "action_priority", threat ~= nil and plan.state == "BLOCK")
		end
		if preGuard or env.anticipation and env.anticipation.active then plan.state, plan.move, plan.reason = "BLOCK", "stop", "공격 예상 선가드" end
		if plan.action == "Critical" and stunUltimateReason then plan.reason = stunUltimateReason end
		model.transitions = model.transitions or {}
		if model.state ~= plan.state then
			if #model.transitions >= 128 then table.remove(model.transitions, 1) end
			model.transitions[#model.transitions + 1] = {time = now, state = plan.state, reason = plan.reason}
		end
		model.state, model.message = plan.state, plan.reason
		model.stats.decisions = model.stats.decisions + 1
		model.lastDecision = {time = now, canBlock = canBlock == true, canDodge = canDodge == true,
			blockReleasing = blockReleasing, action = action and action.ActionType, canCritical = canCritical == true,
			criticalOpportunity = criticalOpportunity == true, criticalRange = criticalRange, criticalAttempts = criticalAttempt and criticalAttempt.tries or 0,
			criticalAcknowledged = criticalAttempt and criticalAttempt.acknowledged == true or false,
			criticalBlockWaiting = criticalOpportunity and (manager.BlockAction ~= nil or h.IsBlocking == true) or false,
			attackCommit = bestAttack and bestAttack.commit, attackWindup = bestAttack and bestAttack.windup,
			predictedNext = predictedNext, counterOpportunity = counter == true,
			criticalRemaining = target.criticalRemaining, stunUltimateReady = stunUltimate ~= nil, stunUltimateReason = stunUltimateReason,
			stunUltimatePending = stunUltimatePending == true, stunUltimateWaiting = stunUltimateWaiting == true,
			queueDelay = delay, queueWaiting = queueWaiting == true, cadenceWaiting = cadenceWaiting == true,
			parrySafe = parrySafe, parryRemaining = parryRemaining, combatMode = model.combatMode,
			spacingMin = spacing and spacing.minimum, spacingMax = spacing and spacing.maximum,
			parryStreak = profile.parryStreak or 0}
		model.lastDecision.pressure, model.lastDecision.pressureWaiting = pressureState, pressureWaiting == true
		model.lastDecision.guardStyle = skillResponse and (skillResponse.parry and "precision" or "normal")
		model.lastDecision.dashWaiting, model.lastDecision.dashReady = dashWaiting == true, dashOpportunity ~= nil
		model.lastDecision.postureRecovery, model.lastDecision.enemyAttackEta = model.postureRecovery == true, target.attackEta
		local observation = {
			time = now, state = plan.state, reason = plan.reason, ready = true, target = target.key, distance = target.distance,
			chosenAction = plan.action or plan.attack and plan.attack.kind or "None", move = plan.move,
			attack = plan.attack and plan.attack.meta and plan.attack.meta.name, canAttack = canAttack == true,
			canBlock = canBlock == true, canDodge = canDodge == true, guardHeld = held.guard ~= nil,
			currentAction = action and action.ActionType, queuedAction = manager._queuedActionType,
			attackPending = attackPending ~= nil, nextAttackIn = math.max(0, nextAttack - now), queueDelay = delay,
			criticalOpportunity = criticalOpportunity == true, criticalRemaining = target.criticalRemaining,
			stunUltimateReady = stunUltimate ~= nil, stunUltimateWaiting = stunUltimateWaiting == true, stunUltimateReason = stunUltimateReason,
			ownEnergy = original:GetAttribute("UltimateEnergy"), ownHealth = health, ownPosture = posture,
			enemyHealth = target.character:GetAttribute("Health"), enemyPosture = target.character:GetAttribute("Posture"),
			threat = model.lastThreat, latency = latency, postureRecovery = model.postureRecovery == true,
			combatMode = model.combatMode, range = options.range, spacingMin = spacing and spacing.minimum, spacingMax = spacing and spacing.maximum,
		}
		observation.footwork = options.humanStyle ~= false and env.footwork and env.footwork:Snapshot() or nil
		observation.criticalVisible, observation.criticalRange = criticalVisible == true, criticalRange
		observation.stunUltimateApproach = stunUltimateApproach ~= nil
		observation.ultimateReach = stunUltimate and stunUltimate.reach or stunUltimateApproach and stunUltimateApproach.reach
		observation.feedbackWaiting, observation.feedback = not feedbackReady, feedback:Snapshot(now)
		observation.guardStyle = model.lastDecision.guardStyle
		observation.skill = skill:Snapshot()
		observation.pressure, observation.pressureWaiting = pressureState, pressureWaiting == true
		observation.skillAttackWaiting = skillAttackWaiting == true
		observation.skillOpeningWaiting = criticalVisible and not skillOpeningReady
		observation.dashStyle = dashOpportunity and dashOpportunity.style
		observation.predictedNext, observation.enemyWeapon = predictedNext, target.weapon
		observation.queueWaiting, observation.cadenceWaiting = queueWaiting == true, cadenceWaiting == true
		observation.preGuard = preGuard == true or env.anticipation and env.anticipation.active ~= nil or false
		traceDecision(now, observation)
		if plan.state == "BLOCK" and threat then
			local untilTime = now + math.min(0.9, threat.eta + 0.09 + latency)
			if held.guard and guardAttempt and guardAttempt.key ~= threat.key then
				guardAttempt = {key = threat.key, sent = now, tries = 1, acknowledged = h.IsBlocking == true}
			end
			local retry = guardAttempt and guardAttempt.key == threat.key and not guardAttempt.resolved
				and guardAttempt.tries < 2 and now - guardAttempt.sent >= 0.1
				and not h.IsBlocking and not manager.BlockAction and type(h._blockInputQueue) == "table"
			local queued = false
			for _, value in ipairs(h._blockInputQueue or {}) do if value.state == true and not value.clearedByAction then queued = true break end end
			if retry and not queued then
				release("guard")
				if fire("guard", now, math.max(0.1, untilTime - now)) then
					guardAttempt.sent, guardAttempt.tries = now, guardAttempt.tries + 1
					guardAttempt.acknowledged = false
					model.guards, model.stats.guardRetries = model.guards + 1, model.stats.guardRetries + 1
					lastDefense = {key = target.key, sent = now, kind = "Block"}
				end
			end
			if held.guard then held.guard = math.max(held.guard, untilTime)
			elseif not h.IsBlocking and not manager.BlockAction and lastBlockKey ~= threat.key and fire("guard", now, math.max(0.1, untilTime - now)) then
				lastBlockKey, lastDefense = threat.key, {key = target.key, sent = now, kind = "Block"}
				guardAttempt = {key = threat.key, sent = now, tries = 1}
				model.guards = model.guards + 1
			end
			defenseUntil = math.max(defenseUntil, untilTime)
		elseif preGuard then
			local a = env.anticipation:Begin(target, entry, now)
			if fire("guard", now, 0.12) then
				model.guards, model.stats.preGuardRequests = model.guards + 1, model.stats.preGuardRequests + 1
				guardAttempt = {key = a.id, sent = now, tries = 1, acknowledged = a.acknowledged}
				lastDefense = {key = target.key, sent = now, kind = "Block", preGuardId = a.id}
				recordEvent("pre_guard_request", {id = a.id, target = target.key, distance = a.distance, enemyReach = a.enemyReach, range = a.reach, hold = 0.12, reason = a.reason})
			else endPreGuard("input_not_sent") end
		elseif env.anticipation and env.anticipation.active then
			model.state, model.message = "BLOCK", "예상 선가드 잠깐 유지"
		else
			if now >= defenseUntil or (threat and plan.state ~= "RECOVER") then release("guard") end
		end
		if plan.action == "Dash" and dashOpportunity and not held.guard then
			dodgeDirection = dashOpportunity.direction
			move = dodgeDirection input.CurrentInput.MoveDirection = move wroteMove = move
			if env.dash:Begin(h, target, dashOpportunity, now, latency) then
				if fire("dodge", now, 0.065) then
					dodgeUntil = now + 0.32
					model.stats.dashRequests = model.stats.dashRequests + 1
					if dashOpportunity.style then model.stats.styleDashRequests = model.stats.styleDashRequests + 1 end
					recordEvent("dash_request", {target = target.key, distance = target.distance, predictedDistance = dashOpportunity.distance,
						reason = dashOpportunity.reason, style = dashOpportunity.style, side = dashOpportunity.styleSide})
				else env.dash:Reset() end
			end
		end
		if plan.action == "dodge" and dodge and now >= dodgeUntil then
			release("guard")
			dodgeDirection = dodge

			move = dodgeDirection input.CurrentInput.MoveDirection = move wroteMove = move
			if fire("dodge", now, 0.065) then
				dodgeUntil = now + 0.32
				lastDefense = {key = target.key, sent = now, kind = "Dodge"}
				model.dodges = model.dodges + 1
			end
		end
		if plan.action == "StunUltimate" and stunUltimate and target.part:GetAttribute("OpenForCritical") == true then
			release("guard") defenseUntil = 0
			if env.jump then env.jump:Reset() end
			if requestAttack(h, target, stunUltimate, now) then
				criticalUltimate = {request = attackPending}
				recordEvent("stun_ultimate_request", {target = target.key, remaining = target.criticalRemaining, windup = stunUltimate.windup, distance = stunUltimate.distance, reach = stunUltimate.reach})
			else recordEvent("stun_ultimate_fallback", {target = target.key, reason = "궁극기 예약 불가"}) end
		elseif plan.action == "Critical" and target.part:GetAttribute("OpenForCritical") == true then
			local actualPosition = target.position
			if typeof(target.part) == "Instance" and target.part:IsA("BasePart") then actualPosition = target.part.Position end
			local actualDistance = (actualPosition - h.Root.Position).Magnitude
			if actualDistance <= criticalRange and navigation:LineOfSight(h, target) then
				release("guard") defenseUntil = 0
				if env.jump then env.jump:Reset() end
				criticalAttempt = criticalAttempt or {tries = 0}
				criticalAttempt.tries, criticalAttempt.sent = criticalAttempt.tries + 1, now
				criticalAttempt.action, criticalAttempt.canCancel = action, action and action.CanCancel
				criticalAttempt.allowed, criticalAttempt.queued = action and action.CriticalStrikeAllowed, manager._queuedActionProperties
				criticalAttempt.distance = target.distance
				criticalSent = true
				nextAttack = now + options.interval
				criticalRemote:FireServer(target.part.Parent)
				model.stats.criticalRequests = model.stats.criticalRequests + 1
				if criticalAttempt.tries > 1 then model.stats.criticalRetries = model.stats.criticalRetries + 1 end
				recordEvent("critical_request", {target = target.key, attempt = criticalAttempt.tries, transport = "CriticalStrike", distance = actualDistance, range = criticalRange})
			else
				model.stats.criticalRangeSkipped = model.stats.criticalRangeSkipped + 1
				model.state, model.message, plan.move = "APPROACH", "찌르기 사거리까지 접근", "toward"
				recordEvent("critical_range_skip", {distance = actualDistance, range = criticalRange, target = target.key})
			end
		elseif plan.action == "Jump" and jumpOpportunity and not held.guard then
			if env.jump:Begin(h, target, jumpOpportunity, now) then
				model.stats.jumpRequests = model.stats.jumpRequests + 1
				recordEvent("jump_request", {target = target.key, windup = jumpOpportunity.windup, reason = jumpOpportunity.reason})
			end
		elseif plan.attack and not held.guard then
			if requestAttack(h, target, plan.attack, now) then
				if plan.attack.kind == "JumpAttack" and env.jump then env.jump:Committed() end
				if plan.attack.dashFollowup and env.dash then
					env.dash:Committed()
					dodgeUntil = 0
					model.stats.dashFollowups = model.stats.dashFollowups + 1
					if plan.attack.dashStyle then model.stats.styleDashFollowups = model.stats.styleDashFollowups + 1 end
					recordEvent("dash_followup", {target = target.key, attack = plan.attack.meta.name})
				end
			end
		end
		if options.movement or now < dodgeUntil then
			local kind = plan.move
			if spacing and not threat and not plan.attack and not criticalOpportunity and not stunUltimateApproach and not ownJumping
				and (kind == "space" or kind == "toward") then kind = "weapon" end
			local styled
			if env.footwork and options.humanStyle ~= false then
				styled = env.footwork:Move(h, target, kind, spacing, threat ~= nil or target.attackEta ~= nil or criticalOpportunity or stunUltimateApproach ~= nil
					or plan.attack ~= nil or ownJumping or now < dodgeUntil
					or env.jump and env.jump.pending ~= nil or env.dash and env.dash.pending ~= nil, now)
				model.lastDecision.footwork = env.footwork:Snapshot()
			end
			move = styled or navigation:Move(h, target, kind, dodgeDirection, options.range - profile.radiusMargin, spacing)
			driving = true
		else move = Vector3.zero releaseMove() end
	end
	function model:Step(now)
		if not self.alive or tickBusy then return end
		tickBusy = true
		local ok, problem = pcall(function()
			for kind, untilTime in pairs(held) do if kind ~= "guard" and now >= untilTime then release(kind) end end
			if not self.running then return end
			if game.GameId ~= 9051406594 then self:Stop("체험이 바뀌었습니다") return end
			local urgent = target and target.distance <= 18 and now >= nextUrgent
			if now >= nextDecision or sensor.revision ~= sensorRevision or urgent then
				sensorRevision = sensor.revision
				nextDecision, nextUrgent = now + 1 / self.options.decisionRate, now + 1 / 60 - 0.001
				decide(now)
			end
			if held.guard and now >= held.guard then release("guard") end
			if self.running and driving and currentHandler and living(currentHandler) then
				input.CurrentInput.MoveDirection = move wroteMove = move
			else releaseMove() end
			if now >= nextPublish then nextPublish = now + 0.35 publish() end
		end)
		tickBusy = false
		if not ok then self:Fail(problem) end
	end
	scope:Give(env.combat.LocalImpactResolved:Connect(safe(function(attacker, result)
		if not model.running or not attacker then return end
		local key, now = keyOf(attacker), env.now()
		memory:DefenseResult(key, result, lastDefense and lastDefense.key == key and now - lastDefense.sent < 0.7)
		if guardAttempt and lastDefense and lastDefense.key == key and now - lastDefense.sent < 0.7
			and (result == "Block" or result == "Parry" or result == "Dodge") then guardAttempt.resolved = true end
		local decision, threat = model.lastDecision or {}, model.lastThreat or {}
		local age = decision.time and now - decision.time
		local matched = threat.key == key and age and age < 0.25
		if #model.defenseEvents >= 24 then table.remove(model.defenseEvents, 1) end
		model.defenseEvents[#model.defenseEvents + 1] = {time = now, result = result, state = model.state,
			attack = matched and threat.name or nil, eta = matched and threat.eta or nil, observationAge = age,
			canBlock = decision.canBlock, canDodge = decision.canDodge,
			blockReleasing = decision.blockReleasing, action = decision.action,
			guardHeld = held.guard ~= nil, blockStarted = guardAttempt and guardAttempt.acknowledged == true, guardStyle = decision.guardStyle}
		if result == "Block" then model.stats.blocks = model.stats.blocks + 1
		elseif result == "Parry" then model.stats.parries = model.stats.parries + 1 counterUntil = now + 0.5
		elseif result == "Dodge" then model.stats.avoided = model.stats.avoided + 1 counterUntil = now + 0.25
		elseif result == "GetHit" then model.stats.hitsTaken = model.stats.hitsTaken + 1 end
		local a = env.anticipation and env.anticipation.last
		if a and not a.result and lastDefense and lastDefense.preGuardId == a.id and lastDefense.key == key and now - a.sent < 0.7 then
			a.result = result model.defenseEvents[#model.defenseEvents].preGuardId = a.id
		end
		recordEvent("defense", model.defenseEvents[#model.defenseEvents])
	end)))
	scope:Give(env.characterRemotes.Update.BasicAttackImpact.OnClientEvent:Connect(safe(function(id, impactIndex, hitCharacters)
		local request = requests[tostring(id)]
		if not request or request.done or request.seen[impactIndex] then return end
		request.seen[impactIndex] = true
		if feedback:Observed(request, nil, env.now(), true) then recordEvent("feedback_resumed", {evidence = "server_impact"}) end
		local targetListed = false
		for _, character in pairs(hitCharacters or {}) do
			if character == request.target then request.contact, request.lastImpactAt, targetListed = true, env.now(), true end
		end
		recordEvent("attack_impact", {id = request.id, index = impactIndex, targetListed = targetListed})
		if type(impactIndex) == "number" and impactIndex >= #request.meta.impacts then
			request.done = true
			local outside = request.record and request.record.distance > (request.range or model.options.range)
			local reason
			if not request.contact then reason = request.enemyDodging and "상대 회피" or outside and "거리 이탈" or "서버 타격 대상에 상대 없음" end
			memory:AttackResult(request.key, request.contact, reason, request.meta.weapon .. ":" .. request.meta.name)
			if request.contact then model.stats.contacts = model.stats.contacts + 1
			else model.stats.misses = model.stats.misses + 1 model.lastFailure = reason end
			recordEvent("attack_result", {id = request.id, weapon = request.meta.weapon, attack = request.meta.name,
				result = request.contact and "contacts" or "misses", reason = reason})
		end
	end)))
	if lock.CriticalStrikeTargetChanged then
		scope:Give(lock.CriticalStrikeTargetChanged:Connect(safe(function() nextDecision = 0 end)))
	end
	if env.characterRemotes.Update.StartCriticalStrike then
		scope:Give(env.characterRemotes.Update.StartCriticalStrike.OnClientEvent:Connect(safe(function()
			if criticalAttempt then criticalAttempt.acknowledged = true end
			if model.running then recordEvent("critical_ack", {}) end
		end)))
	end
	if env.jump and env.characterRemotes.Request.QueueJump then
		scope:Give(env.characterRemotes.Request.QueueJump.OnClientEvent:Connect(safe(function(id, accepted)
			if accepted == false then env.jump:Reject(id) recordEvent("jump_rejected", {id = tostring(id)}) end
		end)))
	end
	scope:Give(env.characterRemotes.Request.QueueBasicAttack.OnClientEvent:Connect(safe(function(id, accepted)
		local request = requests[tostring(id)]
		if request and type(accepted) == "boolean" then
			if feedback:Observed(request, accepted, env.now()) then recordEvent("feedback_resumed", {evidence = "server_queue_ack"}) end
			recordEvent("attack_ack", {id = request.id, accepted = accepted})
		end
		if request and accepted == false and not request.done then
			request.done, request.rejected = true, true model.stats.rejected = model.stats.rejected + 1
			model.lastFailure = "서버 공격 요청 거절 · 상태 재확인"
			recordEvent("attack_result", {id = request.id, weapon = request.meta.weapon, attack = request.meta.name, result = "rejected"})
			if attackPending == request then attackPending = nil end
			nextAttack = env.now() + 0.25
		end
	end)))
	onHandler(characters:GetLocalCharacterHandler())
	return model
end

end)()
factories.teleport = (function()
return function(env)
	local scope = env.scope.new()
	local supported = type(env.queueOnTeleport) == "function"
	local M = {enabled = supported, supported = supported, queued = false, accepted = false,
		message = supported and "서버 이동 감지 시 재실행 예약" or "현재 실행기에 queue_on_teleport 함수가 없습니다"}
	local function publish()
		if M.onChanged then pcall(M.onChanged, M) end
	end
	function M:SetEnabled(value)
		local enabled = value == true and supported
		if self.enabled == enabled then return end
		self.enabled = enabled
		if self.queued then
			self.message = "이미 실행기에 예약을 전달했습니다 · 현재 예약은 자동 취소하지 않습니다"
		else
			self.message = self.enabled and "서버 이동 감지 시 재실행 예약" or "이동 후 재실행 꺼짐"
		end
		publish()
	end
	function M:Queue()
		if env.records then pcall(function() env.records:Checkpoint() env.records:Flush(true) end) end
		if not scope.alive or not self.enabled or not supported then return false end
		if not env.window or not env.window.Alive then return false end
		if env.settings then
			local saved, problem = env.settings:Flush()
			self.configReady = saved == true
			if not self.configReady then
				self.message = "이동 전 최신 설정 저장 실패: " .. tostring(problem)
				publish() return false, problem
			end
		end
		if self.queued then return self.accepted end
		local config = env.window:ExportConfig()
		local code = "local __DUEL_SOURCE = " .. string.format("%q", env.selfSource)
			.. "\nlocal __DUEL_RESUME_CONFIG = " .. string.format("%q", config)
			.. "\nlocal __DUEL_RESUME_ACTIVE = " .. tostring(env.model.running == true)
			.. "\nlocal __DUEL_RESUME_PREFER_DISK = true"
			.. "\n" .. env.selfSource

		self.queued = true
		local ok, problem = pcall(env.queueOnTeleport, code)
		self.accepted = ok
		self.message = ok and "서버 이동 후 설정·전투 상태 복원 예약 전달됨" or "재실행 예약 오류: " .. tostring(problem)
		publish()
		return ok, problem
	end
	if supported then scope:Give(env.player.OnTeleport:Connect(function(state)
		if state == Enum.TeleportState.Started then
			local ok, problem = pcall(function() M:Queue() end)
			if not ok then M.message = "재실행 예약 준비 오류: " .. tostring(problem) publish() end
		elseif state == Enum.TeleportState.Failed then
			M.message = "서버 이동 실패 · 재실행 예약 처리는 실행기 상태를 확인하세요"
			publish()
		end
	end)) end
	function M:Destroy()
		scope:Destroy()
		self.onChanged = nil
	end
	return M
end

end)()
factories.counterpick = (function()
return function(env)
	local M, cache = {}, {}
	local function finite(v) return type(v) == "number" and v == v and math.abs(v) < math.huge end
	local function clamp(v, low, high) return math.max(low, math.min(high, v)) end
	local function label(name)
		local p = env.weaponModes.profiles and env.weaponModes.profiles[name]
		return p and p.label or name == "Scythe" and "대낫" or tostring(name)
	end
	local function metrics(name)
		if cache[name] then return cache[name] end
		local weapon = env.catalog.weapons[name]
		local light = weapon and weapon.attacks.Light01
		if not light or not finite(light.speed) or light.speed <= 0 or not light.impacts[1] then return nil end
		local reach = env.weaponModes:Reach(light)
		if not finite(reach) or not finite(light.impacts[1].markerTime) or not finite(light.commit) then return nil end
		local heavy, damage, armorDamage = reach, 0, 0
		for _, name in ipairs({"Heavy01", "Heavy02", "Heavy03"}) do heavy = math.max(heavy, env.weaponModes:Reach(weapon.attacks[name]) or reach) end
		for _, hit in ipairs(light.impacts) do
			local info = hit.impactInfo or {}
			local normal = info.impactResults and info.impactResults.GetHit or {}
			local blade = info.sweetSpot and info.sweetSpot.impactResults and info.sweetSpot.impactResults.GetHit or {}
			damage = damage + math.max(normal.healthDamage or 0, blade.healthDamage or 0)
			armorDamage = math.max(armorDamage, info.superArmorDamage or 0)
		end
		local invincible = false
		for _, attack in pairs(weapon.attacks) do if attack.raw.invincibilityMarkers then invincible = true break end end
		local result = {range = reach, heavy = heavy, first = light.impacts[1].markerTime / light.speed,
			cancel = light.commit / light.speed, run = weapon.info.RunSpeed or 17,
			armor = light.raw.superArmor or 0, armorDamage = armorDamage, damage = damage, invincible = invincible}
		cache[name] = result return result
	end
	local function score(a, b)
		local value = clamp(a.range - b.range, -4, 4) * 0.10 + clamp(a.heavy - b.heavy, -6, 6) * 0.04
		value = value + clamp(b.first - a.first, -0.3, 0.3) * 2.5 + (a.run - b.run) * 0.04
		value = value + clamp(b.cancel - a.cancel, -0.5, 0.5) * 0.2 + clamp(a.damage - b.damage, -20, 20) * 0.002
		value = value + clamp(a.armor - b.armorDamage, 0, 12) * 0.035
		if b.armor > a.armorDamage then value = value - 0.35 end
		value = value + (a.invincible and 0.12 or 0) - (b.invincible and 0.12 or 0)
		if a.invincible and b.range <= 7 then value = value + 0.12 end
		return value
	end
	function M:Owned()
		local result = {}
		if env.inventory.IsStateLoaded ~= true then return result end
		for name in pairs(env.catalog.weapons) do
			local ok, owned = pcall(env.inventory.IsWeaponUnlocked, env.inventory, name)
			if name ~= "Scythe" and ok and owned == true and metrics(name) then result[#result + 1] = name end
		end
		table.sort(result) return result
	end
	function M:Rank(enemies, current)
		local ranked = {}
		for _, name in ipairs(self:Owned()) do
			local own, total, worst, known = metrics(name), 0, nil, 0
			for _, enemy in ipairs(enemies) do
				local other = metrics(enemy.weapon)
				if other then local value = score(own, other) total, known = total + value, known + 1 worst = math.min(worst or value, value) end
			end
			local value = known > 0 and (worst * 0.65 + total / known * 0.35) or name == "Katana" and 0.01 or 0
			ranked[#ranked + 1] = {weapon = name, score = value, known = known}
		end
		table.sort(ranked, function(a, b) if math.abs(a.score - b.score) > 0.000001 then return a.score > b.score end return a.weapon < b.weapon end)
		local best = ranked[1]
		if best then for _, row in ipairs(ranked) do if row.weapon == current and row.score >= best.score - 0.06 then best = row break end end end
		return best, ranked
	end
	function M:Reset()
		self.signature, self.due, self.seen, self.decision, self.wait = nil, nil, false, nil, nil
	end
	function M:Update(match, selection, current, now)
		local own = match:GetLocalCombatant()
		if not own or own.teamIndex == nil then return nil, "참가 팀 정보 대기" end
		local enemies, keys, labels = {}, {}, {}
		local picks = selection.weaponPicks or {}
		for id, actor in pairs(match.Combatants or {}) do
			local weapon = picks[tostring(id)]
			if actor.teamIndex ~= nil and actor.teamIndex ~= own.teamIndex and actor.isRegistered ~= false and type(weapon) == "string" and weapon ~= "" then
				enemies[#enemies + 1] = {id = tostring(id), weapon = weapon}
			end
		end
		table.sort(enemies, function(a, b) return a.id < b.id end)
		for _, enemy in ipairs(enemies) do keys[#keys + 1] = enemy.id .. ":" .. enemy.weapon labels[#labels + 1] = label(enemy.weapon) end
		local signature = table.concat(keys, ";")
		if #enemies == 0 then self.signature, self.due, self.decision = signature, nil, nil return nil, "무기 미선택 · 상대 선택 대기" end
		if signature ~= self.signature then
			self.wait, self.signature = self.seen and 0.2 or 0.4, signature
			self.seen, self.due, self.decision = true, now + self.wait, nil
		end
		local remaining
		if finite(selection.endsAt) and type(env.serverNow) == "function" then remaining = selection.endsAt - env.serverNow() end
		if remaining and remaining <= 0 then return nil, "무기 선택 시간 종료 대기" end
		if remaining then self.due = math.min(self.due, now + math.max(0, remaining - 0.06)) end
		if now + 0.000001 < self.due then return nil, string.format("상대 %s · %.2f초 후 대응", table.concat(labels, "·"), self.due - now) end
		local best, ranked = self:Rank(enemies, current)
		if not best then return nil, "선택 가능한 보유 무기 대기" end
		local choices = {} for i = 1, math.min(3, #ranked) do choices[i] = ranked[i] end
		self.decision = {weapon = best.weapon, score = best.score, enemies = enemies, signature = signature,
			delay = self.wait, policy = "거리·속도·아머·3타 대응의 추정 점수", choices = choices}
		return best.weapon, "상대 " .. table.concat(labels, "·") .. " → " .. label(best.weapon) .. " · 상성 추정", self.decision
	end
	M:Reset()
	return M
end

end)()

factories.farm = (function()
return function(env)
	local scope, matchScope = env.scope.new(), env.scope.new()
	local M = {alive = true, enabled = false, initialized = false, state = "OFF", message = "오토팜 꺼짐",
		options = {mode = "Auto", map = "Auto", weapon = "Auto"},
		stats = {queues = 0, maps = 0, weapons = 0, completed = 0, returns = 0}}
	local listeners, match, pending = {}, nil, {}
	local nextStep, queueSent, returning, finishedSeen, teleporting = 0, false, false, false, false
	local selectionRevision, mapChoice, weaponChoice = 0, nil, nil
	local counter, selecting = factories.counterpick(env), false
	local key = "u_" .. env.player.UserId
	local function publish()
		for fn in pairs(listeners) do pcall(fn, M) end
	end
	local function status(state, message)
		if M.state ~= state or M.message ~= message then M.state, M.message = state, message publish() end
	end
	local function wake() nextStep = 0 end
	function M:Subscribe(fn)
		listeners[fn] = true fn(self)
		return function() listeners[fn] = nil end
	end
	function M:Configure(options)
		for _, name in ipairs({"mode", "map", "weapon"}) do
			if options[name] ~= nil and self.options[name] ~= options[name] then
				self.options[name] = options[name]
				if name == "map" then mapChoice, pending.Map = nil, nil end
				if name == "weapon" then weaponChoice, pending.Weapon = nil, nil counter:Reset() end
			end
		end
		wake()
	end
	function M:SetEnabled(value)
		local enabled = value == true
		self.initialized = true
		if enabled and self.failedTeleport then
			self.enabled = false
			status("ERROR", "서버 이동 실패 후에는 스크립트를 다시 실행하세요") publish()
			return false
		end
		if enabled and not env.teleport.supported then
			self.enabled = false
			status("ERROR", "현재 실행기는 서버 이동 이어하기를 지원하지 않습니다")
			publish()
			return false
		end
		if self.enabled == enabled then return enabled end
		self.enabled = enabled
		counter:Reset() selecting, weaponChoice, pending.Weapon = false, nil, nil
		if enabled then
			env.teleport:SetEnabled(true)
			status("WAIT", "매치 상태 확인")
		else
			status("OFF", "오토팜 중지")
		end
		publish() wake()
		return enabled
	end
	function M:WeaponOptions()
		local names, values = {}, {{Value = "Auto", Label = "상성 자동 · 상대 선택 후"}, {Value = "Current", Label = "현재 무기 우선 · 즉시"}}
		for name in pairs(env.catalog.weapons) do if env.inventory:IsWeaponUnlocked(name) then names[#names + 1] = name end end
		table.sort(names)
		for _, name in ipairs(names) do local profile = env.weaponModes.profiles[name] values[#values + 1] = {Value = name, Label = profile and profile.label or name == "Scythe" and "대낫" or name} end
		return values
	end
	function M:MapOptions()
		local values = {{Value = "Auto", Label = "자동 선택"}, {Value = "Random", Label = "무작위"}}
		for _, name in ipairs(env.mapNames) do values[#values + 1] = {Value = name, Label = name} end
		return values
	end
	local function bindMatch(current)
		if current == match then return end
		matchScope:Destroy() matchScope = env.scope.new()
		match, pending, selectionRevision, mapChoice, weaponChoice = current, {}, 0, nil, nil
		counter:Reset() selecting = false
		finishedSeen, returning, M.returnConfirmed = false, false, false
		if current then
			queueSent = false
			matchScope:Give(current.SelectionUpdated:Connect(function() selectionRevision = selectionRevision + 1 wake() end))
			if current.RosterChanged then matchScope:Give(current.RosterChanged:Connect(wake)) end
			if current.CombatantChanged then matchScope:Give(current.CombatantChanged:Connect(wake)) end
			for _, signal in ipairs({current.PhaseChanged, current.RoundStateChanged, current.Finished, current.PostMatchCountdownChanged}) do
				matchScope:Give(signal:Connect(wake))
			end
		end
	end
	local function modeForQueue()
		local party = env.party:GetParty()
		local mode = M.options.mode
		if mode == "Auto" then mode = party and "casual2v2" or "casual1v1" end
		if mode ~= "casual1v1" and mode ~= "casual2v2" and mode ~= "ranked1v1" then return nil, "매치 종류를 다시 선택하세요" end
		if party then
			if mode ~= "casual2v2" then return nil, "1대1은 파티를 나간 뒤 참가할 수 있습니다" end
			if not env.party:IsLeader() then return nil, "파티장의 매치 참가를 기다립니다" end
		end
		local gate = mode == "casual2v2" and "Casual2v2Mode" or mode == "ranked1v1" and "RankedMode" or nil
		if gate and not env.progression:IsGateUnlocked(gate) then return nil, "선택한 매치 종류가 아직 잠겨 있습니다" end
		return mode
	end
	local function pickMap(selection)
		local available = selection.availableMaps or {}
		local preferred = M.options.map
		if preferred == "Random" or (preferred ~= "Auto" and available[preferred]) then return preferred end
		if available.Classic then return "Classic" end
		for _, name in ipairs(env.mapNames) do if available[name] then return name end end
		return "Random"
	end
	local function prepareTransfer()
		local transfer = env.teleport
		transfer:Queue()
		assert(transfer.accepted and transfer.configReady ~= false, "서버 이동 이어하기 예약 실패: " .. tostring(transfer.message))
	end
	local function pickWeapon()
		local function allowed(name) return type(name) == "string" and env.catalog.weapons[name] and env.inventory:IsWeaponUnlocked(name) end
		if allowed(M.options.weapon) then return M.options.weapon end
		local h = env.characters:GetLocalCharacterHandler()
		if h and allowed(h.EquippedWeapon) then return h.EquippedWeapon end
		if allowed("Katana") then return "Katana" end
		local values = M:WeaponOptions()
		for _, item in ipairs(values) do if allowed(item.Value) then return item.Value end end
		return nil
	end
	local function returnFromMatch(now)
		local request = pending.Return
		if M.returnConfirmed then status("RETURN", "복귀 승인됨 · 서버 이동 대기") return end
		if request then
			local ready = match.Phase == "PostMatch" and type(match.PostMatchCountdown) == "number"
			if not ready or now - request.sent < 1.5 then return end
			if request.attempts >= 3 then status("RETURN", "복귀 응답 없음 · 이동 상태 확인 필요") return end
		else request = {attempts = 0} pending.Return = request end
		prepareTransfer()
		request.sent, request.attempts = now, request.attempts + 1
		returning, M.stats.returns = true, M.stats.returns + 1
		env.matchRemotes.RequestReturnToLobby:FireServer(match.MatchId)
		status("RETURN", string.format("로비 복귀 요청 %d/3 · 서버 응답 대기", request.attempts))
	end
	local function select(kind, value, acknowledged, now)
		if not value or acknowledged == value then pending[kind] = nil return false end
		if kind == "Weapon" and (not env.catalog.weapons[value] or not env.inventory:IsWeaponUnlocked(value)) then
			weaponChoice, pending.Weapon = nil, nil return false
		end
		local request = pending[kind]
		if request and request.value == value then
			if now - request.sent < 1.5 or selectionRevision <= request.revision or request.attempts >= 3 then return end
		else request = {value = value, attempts = 0} pending[kind] = request end
		request.sent, request.revision, request.attempts = now, selectionRevision, request.attempts + 1
		env.matchRemotes.RequestSelection:FireServer(match.MatchId, kind, value)
		if kind == "Map" then M.stats.maps = M.stats.maps + 1 else M.stats.weapons = M.stats.weapons + 1 end
		return true
	end
	function M:Step(now)
		if not self.alive or not self.enabled or not env.window or not env.window.Alive then return end
		bindMatch(env.matches.ActiveLocalPlayerMatch)
		if teleporting then status("TELEPORT", "다음 서버로 이동 중") return end
		if env.spectate.IsSpectating or env.player:GetAttribute("SpectatingMatch") then status("WAIT", "관전 종료 대기") return end
		if env.player:GetAttribute("InCustomLobby") then status("WAIT", "사용자 지정 방을 나간 뒤 매치를 찾습니다") return end
		if match then
			if match.IsFinished then
				if not finishedSeen then finishedSeen = true self.stats.completed = self.stats.completed + 1 end
				returnFromMatch(now) return
			end
			if not match:GetLocalCombatant() then status("WAIT", "참가자 정보 대기") return end
			if match.Phase == "Selection" then
				local selection = match.SelectionState
				if type(selection) ~= "table" or not env.inventory.IsStateLoaded then status("SELECT", "선택 정보와 보유 무기 대기") return end
				if mapChoice and mapChoice ~= "Random" and not (selection.availableMaps or {})[mapChoice] then mapChoice, pending.Map = nil, nil end
				if not selecting then counter:Reset() selecting, weaponChoice, pending.Weapon = true, nil, nil end
				mapChoice = mapChoice or pickMap(selection)
				select("Map", mapChoice, (selection.mapVotes or {})[key], now)
				local acknowledged = (selection.weaponPicks or {})[key]
				if self.options.weapon == "Auto" then
					local value, message, decision = counter:Update(match, selection, acknowledged or weaponChoice, now)
					if not value then status("SELECT", message) return end
					weaponChoice = value
					if select("Weapon", value, acknowledged, now) and env.records then
						pcall(env.records.Event, env.records, "weapon_counterpick_request", decision)
					end
					status("SELECT", message .. (acknowledged == value and " · 선택 확인" or " · 반영 대기")) return
				end
				if not weaponChoice or not env.inventory:IsWeaponUnlocked(weaponChoice) then weaponChoice = pickWeapon() end
				select("Weapon", weaponChoice, acknowledged, now)
				status("SELECT", "맵 " .. tostring(mapChoice) .. " · 무기 " .. tostring(weaponChoice or "보유 무기 대기")) return
			end
			if selecting then counter:Reset() selecting, pending.Weapon = false, nil end
			status(match.RoundState == "Active" and "FIGHT" or "WAIT", match.RoundState == "Active" and "자동 전투 진행" or "다음 라운드 대기")
			return
		end
		if env.player:GetAttribute("IsClientLoaded") ~= true then status("WAIT", "게임 준비 대기") return end
		if env.isReserved then
			local state = env.replicated:GetAttribute("MM_State")
			if state == "Failed" and not returning then
				prepareTransfer()
				returning = true self.stats.returns = self.stats.returns + 1
				env.queueRemotes.RequestReturnToLobby:FireServer()
			end
			status(returning and "RETURN" or "QUEUE", returning and "매칭 실패 후 로비 복귀" or "서버에서 상대를 찾는 중") return
		end
		if not env.isLobby then status("WAIT", "로비 또는 경기 서버 대기") return end
		if env.player:GetAttribute("InMatch") then status("WAIT", "경기 정보 동기화 대기") return end
		if queueSent then status("QUEUE", "매치 참가 요청 확인 대기") return end
		local mode, reason = modeForQueue()
		if not mode then status("WAIT", reason) return end
		prepareTransfer()
		queueSent, self.stats.queues = true, self.stats.queues + 1
		env.queueRemotes.RequestEnterQueue:FireServer(mode)
		status("QUEUE", "매치 참가 요청 전송")
	end
	function M:Attach(window)
		assert(not self.attached, "오토팜 연결이 이미 생성되었습니다") self.attached = true
		scope:Give(env.matches.MatchStartedForLocalPlayer:Connect(wake))
		scope:Give(env.matches.MatchEndedForLocalPlayer:Connect(wake))
		scope:Give(env.player:GetAttributeChangedSignal("IsClientLoaded"):Connect(wake))
		scope:Give(env.player:GetAttributeChangedSignal("InMatch"):Connect(wake))
		scope:Give(env.inventory.StateLoaded:Connect(function() publish() wake() end))
		scope:Give(env.inventory.WeaponUnlocked:Connect(function() publish() wake() end))
		scope:Give(env.queueRemotes.RequestReturnToLobby.OnClientEvent:Connect(function()
			if returning then self.returnConfirmed = true wake() end
		end))
		scope:Give(env.player.OnTeleport:Connect(function(state)
			if state == Enum.TeleportState.Started then teleporting = true
			elseif state == Enum.TeleportState.Failed then
				teleporting = false self.enabled, self.failedTeleport = false, true
				status("ERROR", "서버 이동 실패 · 스크립트를 다시 실행하세요") publish()
			end
			wake()
		end))
		scope:Give(env.heartbeat:Connect(function()
			local now = env.now()
			if not self.alive or now < nextStep then return end
			nextStep = now + (self.enabled and match and match.Phase == "Selection" and self.options.weapon == "Auto" and 0.025 or 0.25)
			local ok, problem = pcall(self.Step, self, now)
			if not ok then
				self.enabled = false self.lastError = tostring(problem)
				status("ERROR", "오토팜 오류: " .. self.lastError) publish()
			end
		end))
		window:OnDestroy(function() self:Destroy() end)
	end
	function M:Destroy()
		if not self.alive then return end
		self.alive, self.enabled = false, false
		counter:Reset()
		scope:Destroy() matchScope:Destroy() listeners = {}
	end
	return M
end

end)()
factories.skins = (function()
return function(env)
	local scope = env.scope.new()
	local M = {alive = true, enabled = false, choices = {}, records = {}, catalog = {}, count = 0, applied = 0,
		message = "로컬 스킨 꺼짐", errors = {}}
	local listeners, dirty, nextCheck = {}, true, 0
	local function publish()
		for fn in pairs(listeners) do pcall(fn, M) end
	end
	local function instance(value, class)
		return typeof(value) == "Instance" and value:IsA(class)
	end
	local function pathFrom(root, value)
		local path = {}
		while value ~= root do
			if not value then return nil end
			table.insert(path, 1, value.Name) value = value.Parent
		end
		return path
	end
	local function atPath(root, path)
		for _, name in ipairs(path) do root = root and root:FindFirstChild(name) end
		return root
	end
	local function release(record)
		if not record.alive then return end
		record.alive = false
		for name, hook in pairs(record.hooks) do
			if record.weapon[name] == hook.wrapper then record.weapon[name] = hook.raw end
		end
		record.scope:Destroy()
		for object, fields in pairs(record.hidden) do
			pcall(function() for key, value in pairs(fields) do object[key] = value end end)
		end
		pcall(function() record.janitor:Destroy() end)
	end
	local function hide(record, object, property, value)
		local fields = record.hidden[object] or {} record.hidden[object] = fields
		fields[property] = object[property]
		record.scope:Give(object:GetPropertyChangedSignal(property):Connect(function()
			if record.alive and object[property] ~= value then fields[property] = object[property] object[property] = value end
		end))
		object[property] = value
	end
	local function build(weapon, cosmetic)
		local record = {weapon = weapon, cosmetic = cosmetic, roots = {}, clones = {}, hidden = {}, hooks = {},
			scope = env.scope.new(), janitor = env.makeJanitor(), alive = true}
		local ok, problem = pcall(function()
			local proxy = {} record.proxy = proxy
			for key, value in pairs(weapon) do proxy[key] = value end
			setmetatable(proxy, {__index = function(_, key) return weapon[key] end})
			proxy._janitor, proxy.CosmeticInfo, proxy.CurrentCosmetic = record.janitor, cosmetic.info, cosmetic.id
			for key, template in pairs(cosmetic.models) do
				local original = weapon[key]
				assert(instance(original, "Model"), "현재 무기의 외형 연결을 찾지 못했습니다: " .. key)
				local clone = template:Clone()
				record.janitor:Add(clone)
				weapon._setupWeaponVisualModel(proxy, clone)
				record.roots[key], record.clones[key], proxy[key] = original, clone, clone
				for _, object in ipairs(clone:GetDescendants()) do
					if object:IsA("Trail") then
						object:SetAttribute("WidthScale", object.WidthScale)
						object:SetAttribute("MaxLength", object.MaxLength)
						object.Enabled = false
					end
				end
			end
			for key, value in pairs(weapon) do
				if typeof(value) == "Instance" then
					for rootKey, original in pairs(record.roots) do
						local path = pathFrom(original, value)
						if path then proxy[key] = atPath(record.clones[rootKey], path) break end
					end
				end
			end
			if cosmetic.info.LoadCosmetic then cosmetic.info.LoadCosmetic(proxy) end
			weapon._setWeaponHolding(proxy, weapon.IsHolding == true)
			for _, name in ipairs({"_setWeaponHolding", "_startTrail", "_stopTrail", "_killTrail", "_flare", "_ultimateFlare"}) do
				local base = weapon[name]
				if type(base) == "function" then
					local hook = {raw = rawget(weapon, name)}
					hook.wrapper = function(self, ...)
						if self ~= weapon or not record.alive then return base(self, ...) end
						if name == "_setWeaponHolding" then
							base(weapon, ...) proxy.IsHolding = weapon.IsHolding
						end
						local success, why = pcall(base, proxy, ...)
						if not success then
							M.lastError = tostring(why) M.errors[cosmetic.id] = M.lastError
							release(record) dirty = true publish()
						end
					end
					record.hooks[name] = hook weapon[name] = hook.wrapper
				end
			end
			for _, root in pairs(record.roots) do
				for _, object in ipairs(root:GetDescendants()) do
					if object:IsA("BasePart") then hide(record, object, "LocalTransparencyModifier", 1)
					elseif object:IsA("ParticleEmitter") or object:IsA("Trail") or object:IsA("Beam") or object:IsA("Light") then
						hide(record, object, "Enabled", false)
					end
				end
			end
		end)
		if not ok then release(record) return nil, tostring(problem) end
		return record
	end
	function M:Load()
		assert(not self.loaded, "스킨 목록을 이미 읽었습니다") self.loaded = true
		for name, weapon in pairs(env.catalog.weapons) do
			local reference = weapon.info.WeaponModuleReference
			local folder = reference and reference:FindFirstChild("Cosmetics")
			if folder then
				local items = {} self.catalog[name] = items
				for _, module in ipairs(folder:GetChildren()) do
					if module:IsA("ModuleScript") then
						local ok, info = pcall(env.requireGame, module)
						if ok and type(info) == "table" then
							local models = {}
							for key, value in pairs(info) do if instance(value, "Model") then models[key] = value end end
							if next(models) then
								items[module.Name] = {id = module.Name, label = tostring(info.DisplayName or module.Name), info = info, models = models}
								self.count = self.count + 1
							end
						else self.errors[name .. "/" .. module.Name] = tostring(info) end
					end
				end
			end
		end
	end
	function M:WeaponNames()
		local names = {} for name in pairs(self.catalog) do names[#names + 1] = name end table.sort(names) return names
	end
	function M:Options(name)
		local values, choices = {{Value = "Original", Label = "원래 스킨"}}, {}
		for _, cosmetic in pairs(self.catalog[name] or {}) do choices[#choices + 1] = cosmetic end
		table.sort(choices, function(a, b) return a.label == b.label and a.id < b.id or a.label < b.label end)
		for _, cosmetic in ipairs(choices) do values[#values + 1] = {Value = cosmetic.id, Label = cosmetic.label} end
		return values
	end
	function M:Subscribe(fn)
		listeners[fn] = true fn(self) return function() listeners[fn] = nil end
	end
	function M:Configure(enabled, choices)
		self.lastError = nil
		self.enabled = enabled == true
		for _, name in ipairs(self:WeaponNames()) do
			local id = choices[name]
			self.choices[name] = self.catalog[name][id or ""] and id or "Original"
		end
		dirty = true
	end
	function M:Step()
		if not self.alive then return end
		local h = self.enabled and env.characters:GetLocalCharacterHandler() or nil
		local handlers = h and h.WeaponToHandler or {}
		for name, record in pairs(self.records) do
			local valid = self.enabled and handlers[name] == record.weapon and self.choices[name] == record.cosmetic.id and record.alive
			if valid then for key, root in pairs(record.roots) do if record.weapon[key] ~= root or not root.Parent then valid = false break end end end
			if not valid then release(record) self.records[name] = nil end
		end
		local applied = 0
		if self.enabled then
			for name, id in pairs(self.choices) do
				local weapon = handlers[name]
				local cosmetic = (self.catalog[name] or {})[id]
				if cosmetic and weapon and not self.records[name] and not self.errors[id] then
					local record, problem = build(weapon, cosmetic)
					self.records[name] = record
					if not record then self.errors[id], self.lastError = problem, problem end
				end
			end
		end
		for _ in pairs(self.records) do applied = applied + 1 end
		local message = not self.enabled and "로컬 스킨 꺼짐" or applied > 0 and string.format("내 화면에 %d개 무기 스킨 적용", applied) or "스킨을 고르면 해당 무기가 로드될 때 적용합니다"
		if self.lastError then message = "스킨 적용 오류: " .. self.lastError end
		if self.applied ~= applied or self.message ~= message or dirty then
			self.applied, self.message, dirty = applied, message, false publish()
		end
	end
	function M:Attach(window)
		assert(not self.attached, "스킨 연결이 이미 생성되었습니다") self.attached = true
		scope:Give(env.characters.LocalCharacterLoaded:Connect(function() dirty = true nextCheck = 0 end))
		scope:Give(env.heartbeat:Connect(function()
			if not self.alive or (not dirty and env.now() < nextCheck) then return end
			nextCheck = env.now() + 0.5
			local ok, problem = pcall(self.Step, self)
			if not ok then self.lastError = tostring(problem) self.enabled = false self:Step() end
		end))
		window:OnDestroy(function() self:Destroy() end)
	end
	function M:Destroy()
		if not self.alive then return end
		self.alive, self.enabled = false, false
		scope:Destroy()
		for name, record in pairs(self.records) do release(record) self.records[name] = nil end
		listeners = {}
	end
	return M
end

end)()
factories.records = (function()
return function(env)
	local scope, matchScope = env.scope.new(), env.scope.new()
	local M = {alive = true, dirty = false, revision = 0, message = "기록 준비", paths = env.recordPaths or {
		"dueling_grounds_records_" .. env.player.UserId .. "_a.json", "dueling_grounds_records_" .. env.player.UserId .. "_b.json"}}
	local kind, limit = "dueling-combat-records", 786432
	local current, active, lastStats, lastSample, nextFlush = nil, nil, {}, env.now(), env.now() + 5
	local busy, warned, frameTime, frames, maxFrame = false, false, 0, 0, 0
	local listeners = {}
	local function finite(value) return type(value) == "number" and value == value and math.abs(value) < math.huge end
	local function copy(value, depth)
		local t = type(value)
		if t == "number" then return finite(value) and value or nil end
		if t == "boolean" then return value end
		if t == "string" then
			local stop = math.min(512, #value)
			while stop > 0 and value:byte(stop + 1) and value:byte(stop + 1) >= 128 and value:byte(stop + 1) < 192 do stop = stop - 1 end
			return string.sub(value, 1, stop)
		end
		if t ~= "table" or depth <= 0 then return nil end
		local result, count = {}, 0
		for key, item in pairs(value) do
			if (type(key) == "string" or finite(key)) and count < 64 then
				local saved = copy(item, depth - 1)
				if saved ~= nil then result[key], count = saved, count + 1 end
			end
		end
		return result
	end
	local function push(list, value, maximum)
		if #list >= maximum then table.remove(list, 1) end
		list[#list + 1] = value
	end
	local function publish()
		for fn in pairs(listeners) do pcall(fn, M) end
	end
	local function report(problem)
		M.lastError, M.message = tostring(problem), "전투 기록 저장 실패"
		if not warned and env.window and env.window.Alive then
			warned = true env.window:Notify({Title = "전투 기록 저장 실패", Content = M.lastError, Kind = "Danger"})
		end
		publish()
	end
	local function changed() M.dirty, M.revision = true, M.revision + 1 end
	local function totalStats()
		local result = {}
		for key, value in pairs(env.model.stats) do if finite(value) then result[key] = value end end
		return result
	end
	local function syncStats()
		local values = totalStats()
		if active then
			for key, value in pairs(values) do
				local delta = value - (lastStats[key] or 0)
				if delta > 0 then
					active.stats[key] = (active.stats[key] or 0) + delta
					M.data.totals.stats[key] = (M.data.totals.stats[key] or 0) + delta changed()
				end
			end
		end
		lastStats = values
	end
	local function find(id)
		for _, record in ipairs(M.data.matches) do if record.id == id then return record end end
	end
	local function actor(character)
		if not character then return nil end
		local h = env.characters:GetCharacterHandler(character)
		local raw = character:GetAttribute("EquippedWeapon")
		local weapon = type(raw) == "string" and raw:gsub("^%*", "") or h and h.EquippedWeapon
		local handler = h and h.WeaponToHandler and h.WeaponToHandler[weapon or ""]
		local source = handler and handler.WeaponInstance
		return {weapon = weapon, cosmetic = source and source:GetAttribute("CurrentCosmetic") or handler and handler.CurrentCosmetic,
			health = character:GetAttribute("Health"), posture = character:GetAttribute("Posture"), ultimateEnergy = character:GetAttribute("UltimateEnergy"),
			dead = character:GetAttribute("IsDead") == true}
	end
	local function context()
		local h = env.characters:GetLocalCharacterHandler()
		local state = {state = env.model.state, distance = env.model.distance, latency = env.model.latency,
			threat = copy(env.model.lastThreat, 2), decision = copy(env.model.lastDecision, 3), decisionAge = env.model.lastDecision and env.model.lastDecision.time and math.max(0, env.now() - env.model.lastDecision.time)}
		if h then
			state.own = actor(h.OriginalModel)
			if h.Root then local p = h.Root.Position state.position = {x = p.X, y = p.Y, z = p.Z} end
			local manager = h.ActionManager
			if manager then state.cooldowns = {block = manager._blockCooldown, dodgeStamina = manager._dodgeStamina, jumpStamina = manager._jumpStamina} end
		end
		state.opponents = {}
		for _, record in pairs(env.sensor.records or {}) do
			if record.animator and record.distance and record.distance <= 30 then
				local tracks = {}
				for track, entry in pairs(record.tracks) do
					if #tracks < 3 and track.IsPlaying and (entry.meta.kind == "attack" or entry.meta.kind == "ambiguous") then
						tracks[#tracks + 1] = {animation = track.Animation.AnimationId, attack = entry.meta.name, position = track.TimePosition, speed = track.Speed}
					end
				end
				local opponent = {id = record.key, weapon = record.weapon, cosmetic = record.cosmetic, distance = record.distance,
					health = record.character:GetAttribute("Health"), posture = record.character:GetAttribute("Posture"), tracks = tracks,
					parryRemaining = record.parryRemaining, dodgeRecovery = record.dodgeRecovery, recovery = record.recovery}
				if state.threat and record.key == state.threat.key then table.insert(state.opponents, 1, opponent)
				else state.opponents[#state.opponents + 1] = opponent end
				if #state.opponents > 4 then table.remove(state.opponents) end
			end
		end
		return state
	end
	local function metadata()
		if not active or not current or not current.GetLocalCombatant then return end
		local combatant = current:GetLocalCombatant()
		if combatant then active.localTeam = combatant.teamIndex end
		active.phase, active.round, active.roundState = current.Phase, current.CurrentRound, current.RoundState
		active.arena, active.teams = copy(current.ArenaInfo, 3), copy(current.Teams, 3)
		local selection = current.SelectionState
		if selection then active.selection = {maps = copy(selection.mapVotes, 2), weapons = copy(selection.weaponPicks, 2)} end
		local participants, count = {}, 0
		for key, value in pairs(current.Combatants or {}) do
			if count < 16 then
				participants[tostring(key)] = {userId = value.userId, team = value.teamIndex, state = actor(value.character)}
				count = count + 1
			end
		end
		active.participants = participants
		active.options, active.farm = copy(env.model.options, 2), env.farm and copy(env.farm.options, 2)
		if (not env.settings or env.settings.ready) and not active.initialOptions then active.initialOptions = copy(active.options, 2) end
		active.localSkins = env.skins and {enabled = env.skins.enabled, choices = copy(env.skins.choices, 2)}
	end
	local function diagnostics(record)
		if not record.analysis then
			record.analysis = {revision = 1, since = env.utc(), sessionId = env.sessionId, version = env.version,
				legacyPrefix = (record.eventCount or 0) > 0 or (record.sampleCount or 0) > 0,
				decisions = 0, sampled = 0, suppressed = 0, timelineDropped = 0, clipDropped = 0, requestDropped = 0,
				states = {}, reasons = {}, timeline = {}, clips = {}, requests = {}, windows = {}, unlinkedStarts = {},
				frameBins = {under17ms = 0, under34ms = 0, under67ms = 0, under100ms = 0, over100ms = 0},
				maxDecisionGap = 0, unobservedSeconds = 0, measuredSeconds = 0, traceErrors = 0}
		end
		local a = record.analysis
		a.feedback = a.feedback or {revision = 1, since = env.utc(), partial = (a.decisions or 0) > 0,
			requests = 0, ackEvents = 0, acceptedEvents = 0, rejectedEvents = 0, impactEvents = 0, unknownResults = 0,
			unconfirmed = 0, pauses = 0, resumes = 0, criticalRequests = 0, criticalOutsideRange = 0, criticalRangeSkips = 0}
		return a
	end
	local tracePrevious, traceNext, traceSignature, openWindow = nil, 0, nil, nil
	local function traceReset(reason)
		if openWindow then openWindow.closedAt, openWindow.closeReason = env.utc(), reason end
		tracePrevious, traceNext, traceSignature, openWindow = nil, 0, nil, nil
	end
	local function tally(map, key, seconds)
		key = copy(tostring(key or "unknown"), 0)
		if not map[key] then
			local size = 0 for _ in pairs(map) do size = size + 1 end
			if size >= 48 then key = "other" end
		end
		local bucket = map[key] or {count = 0, seconds = 0}
		map[key] = bucket
		bucket.count, bucket.seconds = bucket.count + 1, bucket.seconds + (seconds or 0)
	end
	local function clip(reason, event)
		if not active or active.counted then return end
		local a = diagnostics(active)
		local last = a.clips[#a.clips]
		if last and last.sessionId == env.sessionId and env.now() - last.mono < 0.4 then
			last.related = math.min(999, (last.related or 0) + 1) return
		end
		local before = {}
		for i = math.max(1, #a.timeline - 5), #a.timeline do before[#before + 1] = copy(a.timeline[i], 4) end
		if #a.clips >= 8 then a.clipDropped = a.clipDropped + 1 end
		push(a.clips, {reason = reason, eventSequence = event and event.sequence, at = env.utc(), mono = env.now(),
			sessionId = env.sessionId, event = event and {name = event.event, data = copy(event.data, 3)}, before = before, after = {}}, 8)
	end
	local function requestEntry(a, id, requestKey)
		if not id then return nil end
		for i = #a.requests, 1, -1 do
			local request = a.requests[i]
			if requestKey and request.key == requestKey or not requestKey and request.sessionId == env.sessionId and request.id == tostring(id) then return request end
		end
	end
	local function traceEvent(name, value, event)
		if not active or active.counted then return end
		local a = diagnostics(active)
		local f = a.feedback
		if name == "attack_request" then f.requests = f.requests + 1
		elseif name == "attack_ack" then
			f.ackEvents = f.ackEvents + 1
			if value.accepted then f.acceptedEvents = f.acceptedEvents + 1 else f.rejectedEvents = f.rejectedEvents + 1 end
		elseif name == "attack_impact" then f.impactEvents = f.impactEvents + 1
		elseif name == "attack_result" and value.result == "unknown" then
			f.unknownResults = f.unknownResults + 1
			if value.unconfirmed then f.unconfirmed = f.unconfirmed + 1 end
		elseif name == "feedback_pause" then f.pauses = f.pauses + 1 f.lastPause = copy(value, 2)
		elseif name == "feedback_resumed" then f.resumes = f.resumes + 1
		elseif name == "critical_request" then
			f.criticalRequests = f.criticalRequests + 1
			if finite(value.distance) and finite(value.range) and value.distance > value.range then f.criticalOutsideRange = f.criticalOutsideRange + 1 end
		elseif name == "critical_range_skip" then f.criticalRangeSkips = f.criticalRangeSkips + 1 end
		local entry = requestEntry(a, value.id, value.requestKey)
		if name == "attack_request" and not value.requestKey then entry = nil end
		local now, at = env.now(), env.utc()
		if name == "attack_request" then
			if not entry then
				if #a.requests >= 96 then
					local remove = 1
					for i, request in ipairs(a.requests) do if request.result then remove = i break end end
					table.remove(a.requests, remove) a.requestDropped = a.requestDropped + 1
				end
				entry = {key = value.requestKey or env.sessionId .. ":" .. tostring(value.id) .. ":" .. event.sequence, id = tostring(value.id), sessionId = env.sessionId,
					requestedAt = at, requestedMono = now, target = value.target, weapon = value.weapon, attack = value.attack,
					decisionSequence = a.decisions, eventSequence = event.sequence, reason = value.reason, styleReason = value.styleReason, windup = value.windup,
					commit = value.commit, deadlineSeconds = value.deadlineSeconds, impacts = {}, startEvidence = "unobserved"}
				a.requests[#a.requests + 1] = entry
				for i = #a.unlinkedStarts, 1, -1 do
					local start = a.unlinkedStarts[i]
					if not start.linked and start.sessionId == env.sessionId and start.id == entry.id and start.mono and now >= start.mono and now - start.mono < 1 then
						entry.startedAt, entry.startDelay, entry.startEvidence = start.at, 0, "client_ActionStarted_before_request_record_exact_id"
						start.linked, a.unlinkedStartCount = true, math.max(0, (a.unlinkedStartCount or 0) - 1) break
					end
				end
			end
			if openWindow then openWindow.ultimateRequests = (openWindow.ultimateRequests or 0) + (value.attack == "Ultimate" and 1 or 0) end
		elseif name == "attack_ack" and entry then
			entry.accepted, entry.ackAt, entry.ackDelay = value.accepted, at, math.max(0, now - entry.requestedMono)
		elseif name == "attack_impact" and entry then
			if #entry.impacts < 8 then entry.impacts[#entry.impacts + 1] = {index = value.index, at = at, delay = math.max(0, now - entry.requestedMono), targetListed = value.targetListed} end
		elseif name == "action_start" and (value.action == "BasicAttack" or value.action == "Ultimate" or value.action == "UltimateAbility") then
			if entry then
				entry.startedAt, entry.startDelay, entry.startEvidence = at, math.max(0, now - entry.requestedMono), value.requestKey and "client_ActionStarted_exact_request_key" or "client_ActionStarted_engine_id_only"
			else
				push(a.unlinkedStarts, {at = at, mono = now, action = value.action, attack = value.attack, id = value.id and tostring(value.id),
					sessionId = env.sessionId, evidence = "client_start_without_matching_request"}, 16)
				a.unlinkedStartCount = (a.unlinkedStartCount or 0) + 1
			end
		elseif name == "attack_result" then
			if entry then
				if entry.result and entry.result ~= value.result then a.conflictingResults = (a.conflictingResults or 0) + 1 end
				entry.result, entry.resultReason, entry.resolvedAt = value.result, value.reason, at
				entry.resultDelay = math.max(0, now - entry.requestedMono)
				entry.evidence = value.result == "contacts" and "server_target_list_not_damage" or value.result == "misses" and "server_target_list_absent"
					or value.result == "rejected" and "server_queue_rejected" or value.result == "cancelled" and "client_action_cancelled" or "result_not_received"
			else a.unlinkedResults = (a.unlinkedResults or 0) + 1 end
		elseif name == "offense_defense" and entry then
			entry.opponentReaction, entry.reactionGap, entry.reactionEvidence = value.outcome, value.observationGap, "correlated_client_animation"
		elseif name == "critical_request" and openWindow then openWindow.criticalRequests = (openWindow.criticalRequests or 0) + 1
		elseif name == "critical_ack" and openWindow then openWindow.criticalAck = (openWindow.criticalAck or 0) + 1 end
		if name == "health_loss" or name == "error" or name == "stun_ultimate_fallback"
			or name == "attack_result" and (value.result == "unknown" or value.result == "rejected")
			or name == "offense_defense" and type(value.outcome) == "string" and value.outcome:find("Parry", 1, true) then clip(name, event) end
	end
	function M:DiagnosticError(problem)
		self.traceErrors, self.lastTraceError = (self.traceErrors or 0) + 1, copy(tostring(problem), 0)
		if active then local a = diagnostics(active) a.traceErrors = a.traceErrors + 1 end
	end
	function M:Decision(value, now)
		if not self.alive then return end
		if current ~= env.matches.ActiveLocalPlayerMatch then self:Bind(env.matches.ActiveLocalPlayerMatch) end
		if not active or active.counted then return end
		local a = diagnostics(active)
		a.decisions = a.decisions + 1
		local dt = tracePrevious and now >= tracePrevious.mono and now - tracePrevious.mono or 0
		a.maxDecisionGap = math.max(a.maxDecisionGap, dt)
		local measured = math.min(0.25, dt)
		a.measuredSeconds, a.unobservedSeconds = a.measuredSeconds + measured, a.unobservedSeconds + math.max(0, dt - measured)
		if tracePrevious then
			tally(a.states, tracePrevious.state, measured)
			tally(a.reasons, tracePrevious.reason, measured)
		end
		if value.criticalVisible or value.criticalOpportunity then
			if not openWindow or openWindow.target ~= value.target then
				if openWindow then openWindow.closedAt, openWindow.closeReason = env.utc(), "target_changed" end
				openWindow = {target = value.target, openedAt = env.utc(), sessionId = env.sessionId, energy = value.ownEnergy,
					distance = value.distance, remaining = value.criticalRemaining, decisions = 0, reasons = {}, ultimateRequests = 0, criticalRequests = 0}
				if #a.windows >= 24 then a.windowDropped = (a.windowDropped or 0) + 1 end
				push(a.windows, openWindow, 24)
			end
			openWindow.decisions, openWindow.lastObservedAt = openWindow.decisions + 1, env.utc()
			openWindow.lastDistance, openWindow.criticalRange, openWindow.ultimateRange = value.distance, value.criticalRange, value.ultimateReach
			if value.stunUltimateApproach then openWindow.approachDecisions = (openWindow.approachDecisions or 0) + 1 end
			openWindow.lastPlan, openWindow.lastReason = value.chosenAction, value.stunUltimateReason or value.reason
			tally(openWindow.reasons, value.stunUltimateReason or value.reason)
		elseif openWindow then openWindow.closedAt, openWindow.closeReason, openWindow = env.utc(), "opportunity_no_longer_observed", nil end
		local signature = table.concat({value.state or "", value.chosenAction or "", value.reason or "", value.target or "", tostring(value.criticalOpportunity)}, "|")
		local important = signature ~= traceSignature
		tracePrevious = {mono = now, state = value.state, reason = value.reason}
		if now < traceNext and not important then a.suppressed = a.suppressed + 1 changed() return end
		traceNext, traceSignature = now + 0.2, signature
		local point = copy(value, 3)
		point.pressure, point.pressureWaiting = copy(value.pressure, 2), value.pressureWaiting == true
		point.at, point.mono, point.sessionId, point.sequence, point.round = env.utc(), now, env.sessionId, a.decisions, current.CurrentRound
		a.sampled = a.sampled + 1
		if #a.timeline >= 96 then a.timelineDropped = a.timelineDropped + 1 end
		push(a.timeline, point, 96)
		for _, incident in ipairs(a.clips) do
			if incident.sessionId == env.sessionId and now >= incident.mono and now - incident.mono <= 2 and #incident.after < 6 then
				incident.after[#incident.after + 1] = copy(point, 4)
			end
		end
		local passive = value.state == "BLOCK" or value.state == "RECOVER" or value.state == "APPROACH"
		if passive and value.target and value.distance and value.distance <= 15 then
			if not a.passiveSince or a.passiveTarget ~= value.target or a.passiveSession ~= env.sessionId then a.passiveSince, a.passiveTarget, a.passiveSession = now, value.target, env.sessionId end
			if now - a.passiveSince >= 4 and (not a.lastPassiveClip or now - a.lastPassiveClip >= 8) then
				a.lastPassiveClip = now clip("prolonged_passive_state_observation", {sequence = active.eventCount, event = "passive_state", data = {seconds = now - a.passiveSince, reason = value.reason}})
			end
		else a.passiveSince, a.passiveTarget, a.passiveSession = nil, nil, nil end
		changed()
	end

	function M:Archive(record)
		if not self.canSave or not record then return false end
		local slot = type(record.archive) == "table" and record.archive.slot
		local assigned = false
		self.data.detailSlots = self.data.detailSlots or {}
		if not finite(slot) or slot % 1 ~= 0 or slot < 1 or slot > 20 or type(self.data.detailSlots[tostring(slot)]) ~= "table" or self.data.detailSlots[tostring(slot)].matchId ~= record.id then
			slot = ((self.data.detailCursor or 0) % 20) + 1
			assigned = true
		end
		local path = string.format("dueling_grounds_detail_%s_%02d.json", tostring(env.player.UserId), slot)
		local ok, problem = pcall(function()
			local raw = env.encode({kind = "dueling-combat-detail", schema = 1, userId = env.player.UserId,
				matchId = record.id, at = env.utc(), version = env.version, record = record})
			assert(#raw <= limit, "경기 상세 기록 용량 초과")
			env.fileWrite(path, raw)
			assert(env.fileRead(path) == raw, "경기 상세 기록 재읽기 실패")
		end)
		if not ok then
			self.archiveError, self.archiveErrors = tostring(problem), (self.archiveErrors or 0) + 1
			record.archiveError = "상세 저장 실패" return false
		end
		if assigned then self.data.detailCursor = slot end
		self.data.detailSlots[tostring(slot)] = {matchId = record.id, path = path, at = env.utc()}
		record.archive, record.archiveError = {slot = slot, path = path, matchId = record.id, at = env.utc()}, nil
		self.archiveError = nil changed() return true
	end

	function M:Subscribe(fn)
		listeners[fn] = true fn(self)
		return function() listeners[fn] = nil end
	end
	function M:Summary()
		local t = self.data.totals
		return {completed = t.completed, wins = t.WIN, losses = t.LOSS, unknown = t.UNKNOWN, interrupted = t.interrupted,
			retained = #self.data.matches, generation = self.data.generation, active = active and active.id, path = self.path, error = self.lastError, traceErrors = self.traceErrors or 0, traceError = self.lastTraceError, diagnosticRevision = 1, archiveError = self.archiveError, archiveErrors = self.archiveErrors or 0}
	end
	function M:Load()
		self.data = {kind = kind, schema = 1, userId = env.player.UserId, generation = 0, createdAt = env.utc(),
			totals = {completed = 0, WIN = 0, LOSS = 0, UNKNOWN = 0, interrupted = 0, stats = {}}, matches = {}, outcomes = {}, outcomeOrder = {}}
		self.canSave = type(env.fileRead) == "function" and type(env.fileWrite) == "function" and type(env.fileExists) == "function"
		if not self.canSave then report("readfile·writefile·isfile을 지원하는 실행기가 필요합니다") return end
		local function valid(data)
			if type(data) ~= "table" or data.kind ~= kind or data.schema ~= 1 or data.userId ~= env.player.UserId
				or not finite(data.generation) or data.generation < 0 or data.generation % 1 ~= 0
				or type(data.matches) ~= "table" or #data.matches > 60 or type(data.totals) ~= "table"
				or type(data.totals.stats) ~= "table" or type(data.outcomes) ~= "table" or type(data.outcomeOrder) ~= "table" or #data.outcomeOrder > 256 then return false end
			for _, key in ipairs({"completed", "WIN", "LOSS", "UNKNOWN", "interrupted"}) do
				if not finite(data.totals[key]) or data.totals[key] < 0 then return false end
			end
			if data.totals.completed ~= data.totals.WIN + data.totals.LOSS + data.totals.UNKNOWN then return false end
			for _, record in ipairs(data.matches) do
				if type(record) ~= "table" or type(record.id) ~= "string" or type(record.stats) ~= "table"
					or type(record.events) ~= "table" or #record.events > 192 or type(record.samples) ~= "table" or #record.samples > 60
					or type(record.rounds) ~= "table" or #record.rounds > 32 or type(record.sessions) ~= "table" or #record.sessions > 12
					or type(record.attackResults) ~= "table" or type(record.defenseResults) ~= "table" then return false end
				if record.incidents ~= nil and (type(record.incidents) ~= "table" or #record.incidents > 64) then return false end
				if record.analysis ~= nil then
					local t = record.analysis
					if type(t) ~= "table" or t.revision ~= 1 or type(t.timeline) ~= "table" or #t.timeline > 96
						or type(t.clips) ~= "table" or #t.clips > 8 or type(t.requests) ~= "table" or #t.requests > 96
						or type(t.windows) ~= "table" or #t.windows > 24 or type(t.unlinkedStarts) ~= "table" or #t.unlinkedStarts > 16 then return false end
				end
				for _, value in pairs(record.stats) do if not finite(value) or value < 0 then return false end end
			end
			for _, id in ipairs(data.outcomeOrder) do
				if type(id) ~= "string" or (data.outcomes[id] ~= "WIN" and data.outcomes[id] ~= "LOSS" and data.outcomes[id] ~= "UNKNOWN") then return false end
			end
			return true
		end
		local found, invalid = nil, 0
		for _, path in ipairs(self.paths) do
			local ok, exists = pcall(env.fileExists, path)
			if not ok then self.canSave = false report(exists) return end
			if exists then
				local read, raw = pcall(env.fileRead, path)
				local parsed, data = false, nil
				if read and type(raw) == "string" and #raw <= limit then parsed, data = pcall(env.decode, raw) end
				if parsed and valid(data) then
					if not found or data.generation > found.generation then found, self.path = data, path end
				else invalid = invalid + 1 end
			end
		end
		if found then self.data, self.restored = found, true
		elseif invalid > 0 then self.canSave = false report("기존 기록을 해석할 수 없어 원본을 보존했습니다") return end
		self.data.formatRevision = 2
		self.data.detailSlots = type(self.data.detailSlots) == "table" and self.data.detailSlots or {}
		if not finite(self.data.detailCursor) or self.data.detailCursor < 0 or self.data.detailCursor > 20 or self.data.detailCursor % 1 ~= 0 then self.data.detailCursor = 0 end
		self.data.recording = {revision = 1, version = env.version, sessionId = env.sessionId,
			sources = {decision = "client_policy_observation", start = "client_ActionManager", result = "server_event_when_received", reaction = "correlated_client_animation"},
			limits = {bytes = limit, matches = 60, events = 192, samples = 60, timeline = 96, requestSpans = 96, clips = 8, clipBefore = 6, clipAfter = 6, detailFiles = 20},
			warning = "contacts는 서버 타격 대상 목록 포함이며 체력 피해 확정과 다름; 미관측은 실패로 단정하지 않음"}
		self.message = self.restored and "이전 서버 기록 복원됨" or "전투 기록 자동 저장 준비"
		self.recovered = invalid > 0 and found ~= nil
		if not found then changed() end
	end
	function M:Flush(force)
		if not self.dirty then return true, self.path end
		if not self.canSave then return false, self.lastError end
		if busy then self.forcePending = self.forcePending or force return false, "기록 저장 중" end
		for _, record in ipairs(self.data.matches) do
			record.retention = {eventsDropped = math.max(0, (record.eventCount or 0) - #record.events),
				samplesDropped = math.max(0, (record.sampleCount or 0) - #record.samples), detailTrimmed = record.detailTrimmed == true}
		end
		busy = true
		local saveStarted = env.now()
		local revision, previousGeneration = self.revision, self.data.generation
		local ok, result = pcall(function()
			local nextGeneration = self.data.generation + 1
			self.data.generation = nextGeneration
			local raw = env.encode(self.data)
			if #raw > limit then
				for _, record in ipairs(self.data.matches) do
					if record ~= active then
						if not record.archive then self:Archive(record) end
						record.events, record.samples, record.incidents, record.detailTrimmed = {}, {}, {}, true
						record.retention = {eventsDropped = record.eventCount or 0, samplesDropped = record.sampleCount or 0, detailTrimmed = true}
						if record.analysis then
							local t = record.analysis
							t.timelineDropped, t.clipDropped, t.requestDropped = t.timelineDropped + #t.timeline, t.clipDropped + #t.clips, t.requestDropped + #t.requests
							t.timeline, t.clips, t.requests, t.unlinkedStarts, t.detailTrimmed = {}, {}, {}, {}, true
						end
						raw = env.encode(self.data) if #raw <= limit then break end
					end
				end
			end
			while #raw > limit and #self.data.matches > 1 do
				local index = self.data.matches[1] == active and 2 or 1
				table.remove(self.data.matches, index)
				self.data.retentionDropped = (self.data.retentionDropped or 0) + 1
				raw = env.encode(self.data)
			end
			if #raw > limit and active then
				local t = active.analysis
				while #raw > limit and (#active.events > 24 or #active.samples > 12 or t and (#t.timeline > 24 or #t.clips > 2 or #t.requests > 24)) do
					if #active.events > 24 then table.remove(active.events, 1) end
					if #active.samples > 12 then table.remove(active.samples, 1) end
					if t then
						if #t.timeline > 24 then table.remove(t.timeline, 1) t.timelineDropped = t.timelineDropped + 1 end
						if #t.clips > 2 then table.remove(t.clips, 1) t.clipDropped = t.clipDropped + 1 end
						if #t.requests > 24 then table.remove(t.requests, 1) t.requestDropped = t.requestDropped + 1 end
					end
					active.retention.eventsDropped = math.max(0, (active.eventCount or 0) - #active.events)
					active.retention.samplesDropped = math.max(0, (active.sampleCount or 0) - #active.samples)
					active.retention.capacityTrimmed = true
					raw = env.encode(self.data)
				end
			end
			assert(#raw <= limit, "기록 용량 상한을 초과했습니다")
			local path = self.paths[nextGeneration % 2 + 1]
			env.fileWrite(path, raw)
			assert(env.fileRead(path) == raw, "기록 파일 재읽기 검증 실패")
			return path
		end)
		busy = false
		self.lastSaveSeconds = math.max(0, env.now() - saveStarted)
		if not ok then self.data.generation = previousGeneration report(result) nextFlush = env.now() + 5 return false, self.lastError end
		self.path, self.dirty, self.lastSavedAt, self.lastError, warned = result, revision ~= self.revision, env.utc(), nil, false
		self.message = "전투 기록 저장됨" publish()
		if self.forcePending and self.dirty then self.forcePending = false return self:Flush(false) end
		self.forcePending = false
		return true, result
	end
	local function interrupted(reason)
		if not active or active.counted or active.status == "INTERRUPTED" then return end
		syncStats()
		traceReset("interrupted")
		active.status, active.endReason, active.endedAt = "INTERRUPTED", reason, env.utc()
		M.data.totals.interrupted = M.data.totals.interrupted + 1 changed() M:Archive(active)
	end
	function M:Bind(match)
		local id = match and tostring(match.MatchId)
		if current == match and ((match and active) or (not match and not active)) then return end
		if active then syncStats() end
		if active and active.id ~= id then interrupted("경기 종료 결과를 받지 못한 채 이동 또는 경기 전환") end
		traceReset("match_changed")
		matchScope:Destroy() matchScope = env.scope.new()
		current, active = match, nil
		if not match or not match.GetLocalCombatant or not match:GetLocalCombatant() then self.data.activeId = nil lastStats = totalStats() return end
		active = find(id)
		if not active then
			active = {id = id, status = "ACTIVE", startedAt = env.utc(), mode = match.MatchType, partialStart = match.Phase ~= "Selection",
				stats = {}, events = {}, samples = {}, rounds = {}, sessions = {}, attackResults = {}, defenseResults = {}, pendingAttacks = {}}
			push(self.data.matches, active, 60)
		end
		if active.status == "INTERRUPTED" then self.data.totals.interrupted = math.max(0, self.data.totals.interrupted - 1) active.status = "ACTIVE" end
		push(active.sessions, {id = env.sessionId, version = env.version, jobId = env.jobId, placeId = env.placeId, at = env.utc()}, 12)
		self.data.activeId = id
		lastSample = env.now()
		metadata() changed()
		local function hook(signal, fn)
			if signal then matchScope:Give(signal:Connect(function(...)
				local ok, problem = pcall(fn, ...) if not ok then report(problem) end
			end)) end
		end
		hook(match.Finished, function(result, winner) self:Finish(match, result, winner) end)
		hook(match.AnnounceRoundResult, function(result)
			metadata() self:Event("round_result", {result = copy(result, 3)})
			local record = {round = match.CurrentRound, at = env.utc(), result = copy(result, 3), teams = copy(match.Teams, 3)}
			local replaced = false
			for index, item in ipairs(active.rounds) do if item.round == record.round then active.rounds[index], replaced = record, true break end end
			if not replaced then push(active.rounds, record, 32) end
			changed() self:Checkpoint() self:Flush(true)
		end)
		for _, signal in ipairs({match.PhaseChanged, match.RoundStateChanged, match.CurrentRoundChanged, match.TeamScoreChanged}) do
			hook(signal, function() metadata() changed() end)
		end
		if match.IsFinished then self:Finish(match, match.Result, match.WinnerTeamIndex) end
	end
	function M:Finish(match, result, winner)
		if current ~= match then self:Bind(match) end
		if not active then return end
		syncStats() metadata()
		local outcome = "UNKNOWN"
		if winner ~= nil and active.localTeam ~= nil and match.Teams and match.Teams[winner] then outcome = winner == active.localTeam and "WIN" or "LOSS" end
		local old = self.data.outcomes[active.id]
		if old and outcome == "UNKNOWN" then outcome = old end
		if active.counted and old == outcome then self:Flush(true) return end
		if not active.counted then self:Checkpoint() end
		if not old then
			self.data.totals.completed = self.data.totals.completed + 1
			if #self.data.outcomeOrder >= 256 then self.data.outcomes[table.remove(self.data.outcomeOrder, 1)] = nil end
			self.data.outcomeOrder[#self.data.outcomeOrder + 1] = active.id
		elseif old ~= outcome then self.data.totals[old] = math.max(0, self.data.totals[old] - 1) end
		if not old or old ~= outcome then self.data.totals[outcome] = self.data.totals[outcome] + 1 end
		self.data.outcomes[active.id], active.outcome, active.counted = outcome, outcome, true
		traceReset("match_finished")
		active.status, active.endedAt, active.rawResult, active.winnerTeam = "FINISHED", active.endedAt or env.utc(), copy(result, 3), winner
		self.data.activeId = nil
		self:Archive(active)
		changed() self:Flush(true)
	end
	function M:Event(name, value)
		if not self.alive then return end
		local ok, problem = pcall(function()
			self:Bind(env.matches.ActiveLocalPlayerMatch)
			if not active then return end
			syncStats()
			active.eventCount = (active.eventCount or 0) + 1
			local event = {sequence = active.eventCount, at = env.utc(), mono = env.now(), sessionId = env.sessionId,
				event = name, decisionSequence = active.analysis and active.analysis.decisions, data = copy(value, 3), context = context()}
			local traced, traceError = pcall(traceEvent, name, value, event)
			if not traced then self:DiagnosticError(traceError) end
			push(active.events, event, 192)
			if name == "health_loss" or name == "error" or name == "mode_change" or name == "critical_request" or name == "critical_ack"
				or name == "stun_ultimate_request" or name == "stun_ultimate_fallback" or name == "feedback_pause" or name == "feedback_resumed" or name == "critical_range_skip"
				or name == "defense" and value.result == "GetHit"
				or name == "attack_request" and value.attack == "Ultimate"
				or name == "attack_result" and value.attack == "Ultimate"
				or name == "action_start" and (value.action == "Ultimate" or value.action == "UltimateAbility" or value.action == "CriticalStrike")
				or name == "offense_defense" and value.outcome == "UltimateParry" then
				active.incidents = active.incidents or {}
				push(active.incidents, event, 64)
			end
			if name == "attack_result" or name == "attack_request" or name == "offense_defense" then
				local key = tostring(value.weapon) .. ":" .. tostring(value.attack)
				local count = 0 for _ in pairs(active.attackResults) do count = count + 1 end
				if not active.attackResults[key] and count >= 64 then key = "기타" end
				local item = active.attackResults[key] or {requests = 0, contacts = 0, misses = 0, rejected = 0, unknown = 0}
				item.cancelled = item.cancelled or 0
				active.attackResults[key] = item
				local field = name == "attack_request" and "requests" or value.result
				if field and item[field] ~= nil then item[field] = item[field] + 1 end
				if name == "offense_defense" then
					item.observedDefenses = item.observedDefenses or {}
					local outcome = value.outcome
					if outcome == "GetHit" or outcome == "Block" or outcome == "Parry" or outcome == "PostureParry" or outcome == "UltimateParry" then
						item.observedDefenses[outcome] = (item.observedDefenses[outcome] or 0) + 1
					end
				end
				local requestKey = value.id and (value.requestKey or env.sessionId .. ":" .. tostring(value.id))
				active.pendingAttacks = active.pendingAttacks or {}
				if requestKey and name ~= "offense_defense" then
					if name == "attack_result" then active.pendingAttacks[requestKey] = nil
					else
						local size = 0 for _ in pairs(active.pendingAttacks) do size = size + 1 end
						if size < 8 then active.pendingAttacks[requestKey] = copy(value, 2) end
					end
				end
			elseif name == "defense" then
				local key = tostring(value.attack or "미분류") .. ":" .. tostring(value.result)
				local count = 0 for _ in pairs(active.defenseResults) do count = count + 1 end
				if not active.defenseResults[key] and count >= 64 then key = "기타" end
				active.defenseResults[key] = (active.defenseResults[key] or 0) + 1
			end
			changed()
		end)
		if not ok then report(problem) end
	end
	function M:Checkpoint()
		if not self.alive then return end
		self.data.runtime = {at = env.utc(), version = env.version, jobId = env.jobId, state = env.model.state, running = env.model.running,
			recording = {traceErrors = self.traceErrors or 0, lastTraceError = self.lastTraceError, lastSaveSeconds = self.lastSaveSeconds},
			farm = env.farm and {enabled = env.farm.enabled, state = env.farm.state, message = env.farm.message, error = env.farm.lastError},
			teleport = env.teleport and {queued = env.teleport.queued, accepted = env.teleport.accepted}}
		changed()
		self:Bind(env.matches.ActiveLocalPlayerMatch)
		syncStats()
		if not active or active.counted then return end
		metadata()
		local sample = context()
		sample.at, sample.round, sample.running = env.utc(), current.CurrentRound, env.model.running
		sample.fps, sample.maxFrame = frameTime > 0 and frames / frameTime or nil, maxFrame
		frameTime, frames, maxFrame = 0, 0, 0
		sample.animations = env.sensor:AnimationSummary()
		if env.sensor.UnknownAnimations then active.unknownAnimations = env.sensor:UnknownAnimations() end
		active.observedSeconds = (active.observedSeconds or 0) + math.max(0, math.min(2, env.now() - lastSample))
		active.sampleCount = (active.sampleCount or 0) + 1 push(active.samples, sample, 60)
		lastSample = env.now() changed()
	end
	function M:Destroy()
		if not self.alive then return end
		local ok, problem = pcall(self.Checkpoint, self)
		if not ok then report(problem) end
		traceReset("recorder_destroyed")
		if active then self:Archive(active) end
		self:Flush(true) self.alive = false
		scope:Destroy() matchScope:Destroy() listeners = {}
	end
	M:Load()
	local saved = M.data.activeId and find(M.data.activeId)
	if saved then active = saved end
	if env.matches.ActiveLocalPlayerMatch then lastStats = {} else lastStats = totalStats() end
	local bound, bindError = pcall(M.Bind, M, env.matches.ActiveLocalPlayerMatch)
	if not bound then report(bindError) end
	local function safe(fn)
		return function(...)
			if not M.alive then return end
			local ok, problem = pcall(fn, ...)
			if not ok then report(problem) end
		end
	end
	scope:Give(env.matches.MatchStartedForLocalPlayer:Connect(safe(function(_, match) M:Bind(match) end)))
	scope:Give(env.matches.MatchFinishedForLocalPlayer:Connect(safe(function(_, match, result, winner) M:Finish(match, result, winner) end)))
	scope:Give(env.matches.MatchEndedForLocalPlayer:Connect(safe(function(id)
		if active and active.id == tostring(id) then interrupted("경기 결과 미수신") current, active, M.data.activeId = nil, nil, nil changed() M:Flush(true) end
	end)))
	local nextSample = env.now() + 1
	scope:Give(env.heartbeat:Connect(safe(function(dt)
		if finite(dt) and dt > 0 then
			frameTime, frames, maxFrame = frameTime + dt, frames + 1, math.max(maxFrame, dt)
			if active and not active.counted then
				local bins = diagnostics(active).frameBins
				local key = dt <= 1 / 60 + 0.001 and "under17ms" or dt <= 1 / 30 + 0.001 and "under34ms"
					or dt <= 1 / 15 + 0.001 and "under67ms" or dt <= 0.1 and "under100ms" or "over100ms"
				bins[key] = bins[key] + 1
			end
		end
		local now = env.now()
		if now >= nextSample then nextSample = now + 1 M:Checkpoint() end
		if now >= nextFlush then nextFlush = now + 5 M:Flush() end
	end)))
	scope:Give(env.player.OnTeleport:Connect(safe(function(state)
		if state == Enum.TeleportState.Started then M:Checkpoint() M:Flush(true) end
	end)))
	return M
end

end)()
factories.discordMonitor = (function()
return function(env)
	local path = "dueling_grounds_discord_monitor.json"
	local M = {alive = true, busy = false, nextAt = 0, blockedUntil = 0, status = "웹훅 주소를 입력하세요", updates = 0}
	local function finite(value) return type(value) == "number" and value == value and math.abs(value) < math.huge end
	local function trim(value) return tostring(value or ""):match("^%s*(.-)%s*$") end
	local function messageId(value)
		local text = trim(value)
		local id = text:match("^(%d+)$") or text:match("^https://discord%.com/channels/%d+/%d+/(%d+)$")
		return id and #id <= 32 and id or nil
	end
	local function webhook(value)
		local text = trim(value)
		local host, id, token, tail = text:match("^https://([%w%.]+)/api/webhooks/(%d+)/([%w_%-]+)(.*)$")
		if not host then host, id, token, tail = text:match("^https://([%w%.]+)/api/v%d+/webhooks/(%d+)/([%w_%-]+)(.*)$") end
		if not host or not ({["discord.com"] = true, ["discordapp.com"] = true, ["canary.discord.com"] = true, ["ptb.discord.com"] = true})[host]
			or #id > 32 or #token > 256 then return nil end
		if tail == "/" then tail = "" end
		if tail ~= "" and tail:sub(1, 1) ~= "?" then return nil end
		local thread = tail:match("[?&]thread_id=(%d+)")
		local base = "https://discord.com/api/v10/webhooks/" .. id .. "/" .. token
		return {base = base, thread = thread, url = base .. (thread and "?thread_id=" .. thread or "")}
	end
	local function defaults() return {schema = 1, url = "", enabled = false, interval = 30, confirmed = false} end
	local function clean(value)
		if type(value) ~= "table" or value.schema ~= 1 then return nil end
		local link = value.url == "" and nil or webhook(value.url)
		if value.url ~= "" and not link then return nil end
		local interval = finite(value.interval) and math.max(15, math.min(120, value.interval)) or 30
		return {schema = 1, url = link and link.url or "", enabled = link ~= nil and value.enabled == true,
			interval = interval, messageId = link and messageId(value.messageId) or nil,
			pending = link and type(value.pending) == "string" and value.pending or nil, confirmed = value.confirmed == true}
	end
	local function read()
		local ok, exists = pcall(env.fileExists, path)
		if not ok then return nil end
		if not exists then return defaults() end
		local loaded, raw = pcall(env.fileRead, path)
		if not loaded then return nil end
		local decoded, data = pcall(env.decode, raw)
		return decoded and clean(data) or nil
	end
	local function save(config)
		local ok = pcall(function()
			local raw = env.encode(config)
			env.fileWrite(path, raw)
			assert(env.fileRead(path) == raw, "상태 재읽기 실패")
		end)
		return ok
	end
	local function publish()
		if M.alive and M.onChanged then pcall(M.onChanged, M:Public()) end
	end
	local function status(text)
		M.status = text publish()
	end
	local function text(value, limit)
		local valueText = tostring(value == nil and "확인 대기" or value)
		valueText = valueText:gsub("https?://%S+", "[주소]")
		local cutoff = math.min(#valueText, limit or 400)
		while cutoff > 0 do
			local byte = valueText:byte(cutoff + 1)
			if not byte or byte < 128 or byte >= 192 then break end
			cutoff = cutoff - 1
		end
		return valueText:sub(1, cutoff)
	end
	function M:Public()
		return {enabled = self.config.enabled, interval = self.config.interval, messageId = self.config.messageId,
			pending = self.config.pending ~= nil, status = self.status, updates = self.updates, supported = self.supported, busy = self.busy}
	end
	function M:GetWebhook() return self.config.url end
	function M:Configure(url, enabled, interval, existingId)
		local link = webhook(url)
		if not link then status("Discord 웹훅 주소를 확인하세요") return false end
		local id = existingId and messageId(existingId) or nil
		if existingId and not id then status("메시지 ID 또는 Discord 메시지 링크를 확인하세요") return false end
		if self.storageFault and not id then status("저장 상태 확인 실패 · 기존 메시지 ID를 연결하거나 연결 정보를 초기화하세요") return false end
		local same = self.config.url == link.url
		local config = {schema = 1, url = link.url, enabled = enabled == true,
			interval = finite(interval) and math.max(15, math.min(120, interval)) or 30,
			messageId = id or same and self.config.messageId or nil,
			pending = not id and same and self.config.pending or nil,
			confirmed = not id and same and self.config.confirmed or false}
		if not self.supported then status("HTTP 요청과 로컬 상태 저장 기능을 확인하세요") return false end
		if not save(config) then status("모니터링 설정 저장 실패") return false end
		self.config, self.storageFault, self.nextAt = config, false, env.now()
		status(config.enabled and "다음 갱신 준비" or "모니터링 꺼짐")
		return true
	end
	function M:SetEnabled(value)
		if value ~= false then return self:Configure(self.config.url, true, self.config.interval) end
		self.config.enabled = false
		if self.config.url == "" or save(self.config) then status("모니터링 꺼짐")
		else status("모니터링 중지 · 설정 저장 확인 필요") end
		return true
	end
	function M:Clear()
		if self.busy then status("현재 요청이 끝난 뒤 연결 정보를 지우세요") return false end
		local config = defaults()
		if not save(config) then status("연결 정보 초기화 실패") return false end
		self.config, self.storageFault = config, false
		status("연결 정보 삭제됨") return true
	end
	function M:Payload()
		local model = env.model
		local stats = model.stats or {}
		local player = env.player
		local rating, placements = player:GetAttribute("EloRating"), player:GetAttribute("RankedPlacements")
		local rank = "확인 대기"
		if finite(rating) then
			rank = tostring(rating) .. "점"
			if env.rankDivisions then
				local ok, division = pcall(env.rankDivisions.GetDivision, env.rankDivisions, rating)
				if ok and type(division) == "table" and type(division.displayName) == "string" then rank = division.displayName .. " · " .. rank end
			end
		end
		local required = env.rankPlacementDuels
		if finite(placements) and finite(required) and placements < required then
			rank = string.format("배치 %d/%d · %s", placements, required, finite(rating) and tostring(rating) .. "점" or "점수 확인 대기")
		end
		local summary = env.records and env.records:Summary() or {}
		local farm = env.farm
		local states = {IDLE = "대기", APPROACH = "접근", ATTACK = "공격", BLOCK = "방어", DODGE = "회피", COUNTER = "반격", RECOVER = "회복", RETREAT = "거리 확보"}
		local elapsed = math.max(0, model.elapsed or 0)
		local fields = {
			{name = "플레이어", value = text(player.DisplayName .. " (@" .. player.Name .. ")\nID " .. tostring(player.UserId)), inline = false},
			{name = "랭크", value = text(rank), inline = true},
			{name = "전체 승리", value = text(player:GetAttribute("TotalWins")), inline = true},
			{name = "코인 · 젬", value = text(player:GetAttribute("Coins")) .. " · " .. text(player:GetAttribute("Gems")), inline = true},
			{name = "현재 상태", value = text((model.running and "자동 전투 켜짐 · " or "자동 전투 꺼짐 · ") .. (states[model.state] or model.state or "대기")
				.. "\n" .. (farm and farm.message or "오토팜 꺼짐")), inline = false},
			{name = "현재 무기", value = text(model.weaponName or "미장착"), inline = true},
			{name = "이번 실행", value = string.format("%d분 %02d초", math.floor(elapsed / 60), math.floor(elapsed % 60)), inline = true},
			{name = "기록된 전적", value = string.format("승 %s · 패 %s\n미확인 %s", text(summary.wins), text(summary.losses), text(summary.unknown)), inline = true},
			{name = "공격 · 궁극기", value = string.format("공격 시작 %d · 서버 접촉 %d\n궁극기 요청 %d · 발동 %d", stats.started or 0, stats.contacts or 0, stats.ultimateRequests or 0, stats.ultimateStarted or 0), inline = true},
			{name = "방어 · 피격", value = string.format("패링 %d · 회피 %d\n피격 %d · 체력 손실 %.0f", stats.parries or 0, stats.avoided or 0, stats.hitsTaken or 0, stats.damageTaken or 0), inline = true},
		}
		if model.lastFailure and model.lastFailure ~= "없음" then fields[#fields + 1] = {name = "최근 전투 안내", value = text(model.lastFailure, 300), inline = false} end
		return {content = "", allowed_mentions = {parse = {}}, attachments = {}, embeds = {{title = "오토팜 모니터링", color = model.running and 3066993 or 9807270,
			fields = fields, timestamp = env.isoNow(), footer = {text = string.format("%s · %.0f초 간격 · 마지막 갱신 시각을 확인하세요", env.version, self.config.interval)}}}}
	end
	local function persistResult(url, pending, id, confirmed, pause, expectedId)
		local latest = read()
		if not latest or latest.url ~= url or pending and latest.pending ~= pending or expectedId and latest.messageId ~= expectedId then return nil end
		latest.messageId, latest.pending = id, nil
		latest.confirmed = confirmed == true
		if pause then latest.enabled = false end
		return save(latest) and latest or nil
	end
	function M:Tick(force)
		local now = env.now()
		if not self.alive or self.busy or not self.supported or self.config.url == ""
			or not self.config.enabled and not force or now < self.blockedUntil or not force and now < self.nextAt then return false end
		self.nextAt = now + self.config.interval
		if not self.config.enabled and not self.config.messageId then status("모니터링을 켜거나 기존 메시지를 연결하세요") return false end
		if self.config.pending and not self.config.messageId then
			local latest = read()
			if latest and latest.url == self.config.url and latest.messageId then self.config = latest
			else status("전송 결과 확인 대기 · 기존 메시지 ID로 연결하세요") return false end
		end
		local link = webhook(self.config.url)
		if not link then status("웹훅 주소 확인 실패") return false end
		local payloadOk, payload = pcall(self.Payload, self)
		if not payloadOk then status("플레이어 상태 읽기 실패") return false end
		local encoded, body = pcall(env.encode, payload)
		if not encoded then status("모니터링 메시지 생성 실패") return false end
		local id, pending = self.config.messageId, nil
		if not id then
			pending = env.newId()
			self.config.pending = pending
			if not save(self.config) then self.config.pending = nil status("메시지 생성 상태 저장 실패") return false end
		end
		local url = self.config.url
		local endpoint = link.base .. (id and "/messages/" .. id or "")
		endpoint = endpoint .. (id and (link.thread and "?thread_id=" .. link.thread or "") or "?wait=true" .. (link.thread and "&thread_id=" .. link.thread or ""))
		self.busy = true
		local started = false
		local spawned = pcall(env.spawn, function()
			started = true
			local ok, response = pcall(env.httpRequest, {Url = endpoint, Method = id and "PATCH" or "POST", Headers = {["Content-Type"] = "application/json"}, Body = body})
			local code = ok and type(response) == "table" and tonumber(response.StatusCode or response.Status) or nil
			local data = {}
			if ok and type(response) == "table" and type(response.Body) == "string" then
				local decoded, value = pcall(env.decode, response.Body)
				if decoded and type(value) == "table" then data = value end
			end
			local headers = {}
			for key, value in pairs(ok and type(response) == "table" and type(response.Headers) == "table" and response.Headers or {}) do headers[tostring(key):lower()] = value end
			local same = self.config.url == url and (pending and self.config.pending == pending or id and self.config.messageId == id)
			if code and code >= 200 and code < 300 then
				local returnedId = id or messageId(data.id)
				if returnedId then
					local saved = persistResult(url, pending, returnedId, true, false, id)
					if same then
						self.config.messageId, self.config.pending, self.config.confirmed = returnedId, nil, true
						if saved then self.config = saved end
						self.updates = self.updates + 1
						status(saved and "같은 메시지 갱신 완료" or "갱신 완료 · 메시지 ID 저장 확인 필요")
					end
				elseif same then status("메시지 생성 결과 미확인 · ID로 연결하세요") end
			elseif code == 429 then
				if pending then local saved = persistResult(url, pending, nil, false) if same and saved then self.config = saved end end
				if same then
					local retry = tonumber(data.retry_after) or tonumber(headers["retry-after"]) or 60
					self.blockedUntil = env.now() + (finite(retry) and math.max(1, retry) or 60)
					status("Discord 요청 제한 · 안내된 시간 후 재시도")
				end
			elseif id and code == 404 and data.code == 10008 and self.config.confirmed then
				local saved = persistResult(url, nil, nil, false, false, id)
				if same and saved then self.config = saved status("메시지가 삭제됨 · 다음 갱신에 다시 연결") end
			elseif code and code >= 400 and code < 500 then
				local saved = persistResult(url, pending, id, self.config.confirmed, true, id)
				if same then if saved then self.config = saved else self.config.enabled = false end status("Discord 전송 중지 · HTTP " .. tostring(code)) end
			elseif same then
				status(id and "갱신 실패 · 기존 메시지로 재시도" or "전송 결과 미확인 · 기존 메시지 ID로 연결하세요")
			end
			if same and tonumber(headers["x-ratelimit-remaining"]) == 0 then
				local reset = tonumber(headers["x-ratelimit-reset-after"])
				if finite(reset) then self.blockedUntil = math.max(self.blockedUntil, env.now() + math.max(0, reset)) end
			end
			self.busy = false publish()
		end)
		if not spawned then
			self.busy = false
			if pending and not started then local saved = persistResult(url, pending, nil, false) if saved then self.config = saved end end
			status("모니터링 작업 시작 실패") return false
		end
		publish() return true
	end
	function M:Attach(window)
		self.connection = env.heartbeat:Connect(function() self:Tick() end)
		window:Give(function() self:Destroy() end)
	end
	function M:Destroy()
		if not self.alive then return end
		self.alive, self.onChanged = false, nil
		if self.connection then self.connection:Disconnect() self.connection = nil end
	end
	M.supported = type(env.httpRequest) == "function" and type(env.fileRead) == "function" and type(env.fileWrite) == "function"
		and type(env.fileExists) == "function" and type(env.spawn) == "function"
	local loaded
	if M.supported then loaded = read() else loaded = defaults() end
	M.config, M.storageFault = loaded or defaults(), loaded == nil
	if M.storageFault then M.status = "저장 상태 확인 실패 · 기존 메시지 ID 연결 필요"
	elseif not M.supported then M.status = "HTTP 요청 또는 로컬 상태 저장 기능 미지원"
	elseif M.config.pending then M.status = "이전 전송 결과 확인 대기"
	elseif M.config.enabled then M.status = "저장된 메시지 연결 준비" end
	return M
end

end)()

factories.view = (function()
return function(env)
	local model = env.model
	local window = env.UI:CreateWindow({
		Id = "dueling-grounds-mobile-auto", Title = "결투장 자동 전투",
		Subtitle = tostring(env.version or "2.8.15") .. " · 전투 기록 · 자동 전투와 매칭", GameName = "결투장", Theme = "CodexDark", Locale = "ko",
		Width = 470, Height = 480, TextScale = 1.1, ReducedMotion = true,
		CloseBehavior = "Destroy", ToggleKey = false,
	})
	window:OnDestroy(function() model:Destroy() end)
	local stateNames = {IDLE = "대기", APPROACH = "접근", ATTACK = "공격", BLOCK = "방어",
		DODGE = "회피", COUNTER = "반격", RECOVER = "회복", RETREAT = "거리 확보"}
	local controls, enabled, farmEnabled = {}, nil, nil
	local skinEnabled, skinChoices = nil, {}
	local function apply()
		local options = {}
		for key, control in pairs(controls) do options[key] = control:Get() end
		if env.farm then
			env.farm:Configure({mode = options.farmMode, map = options.farmMap, weapon = options.farmWeapon})
			local farming = farmEnabled and farmEnabled:Get() == true
			if farming then farming = env.farm:SetEnabled(true) else env.farm:SetEnabled(false) end
			if farmEnabled then farmEnabled:Set(farming == true, true) end
			if farming then
				enabled:Set(true, true)
				if controls.teleport then controls.teleport:Set(true, true) options.teleport = true end
				if controls.lobby then controls.lobby:Set(false, true) options.lobby = false end
			end
			if controls.teleport then controls.teleport:SetDisabled(farming or not env.teleport.supported) end
			if controls.lobby then controls.lobby:SetDisabled(farming) end
		end
		model:ApplyOptions(options)
		if controls.range then controls.range:SetDisabled(options.autoWeaponRange ~= false) end
		if env.teleport then env.teleport:SetEnabled(options.teleport ~= false) end
		if env.skins and skinEnabled then
			local choices = {} for name, control in pairs(skinChoices) do choices[name] = control:Get() end
			env.skins:Configure(skinEnabled:Get(), choices)
		end
		if enabled and enabled:Get() ~= model.running then
			if enabled:Get() then model:Start() else model:Stop() end
		end
		if env.settings then env.settings:Changed() end
	end
	env.applyForm = apply
	local main = window:Tab({Id = "play", Title = "전투"})
	local section = main:Section({Title = "자동 전투"})
	local status = section:Label({Id = "status", Text = "대기 중"})
	enabled = section:Toggle({Id = "enabled", Text = "자동 전투 켜기", Default = false, Persist = true,
		Description = "마지막 켜짐 상태를 자동 복원합니다. 끄면 오토팜도 함께 중지합니다.",
		Callback = function(value)
			if not value and farmEnabled then farmEnabled:Set(false, true) end
			apply()
		end,
	})
	section:Paragraph({Id = "weapon-mode-guide", Text = "무기별 전용 모드 자동 적용",
		Content = "카타나·단검·나기나타·건틀릿·사슬낫·전쟁 망치·쌍곡검·봉을 자동 감지합니다. 자동 전투를 켜거나 무기를 교체하면 사거리·콤보·강공격·반격 전략을 맞춥니다.",
	})
	local weaponStatus = section:Label({Id = "weapon-mode-status", Text = "무기 장착 대기"})
	if env.farm then
		farmEnabled = section:Toggle({Id = "farm-enabled", Text = "오토팜 켜기", Default = false, Persist = true,
			Description = "매치 참가·맵과 무기 선택·전투·다음 경기까지 자동 진행합니다.", Callback = apply,
		})
		local farmStatus = section:Label({Id = "farm-status", Text = "오토팜 준비"})
		local farming = window:Tab({Id = "farm", Title = "오토팜"}):Section({Title = "매치와 선택"})
		controls.farmMode = farming:Dropdown({Id = "farm-mode", Text = "매치 종류", Default = "Auto", Callback = apply,
			Options = {{Value = "Auto", Label = "자동 일반전"}, {Value = "casual1v1", Label = "일반 1대1"},
				{Value = "casual2v2", Label = "일반 2대2"}, {Value = "ranked1v1", Label = "랭크 1대1"}},
		})
		controls.farmMap = farming:Dropdown({Id = "farm-map", Text = "맵 선택", Default = "Auto", Callback = apply, Options = env.farm:MapOptions()})
		controls.farmWeapon = farming:Dropdown({Id = "farm-weapon", Text = "무기 선택", Default = "Auto", Callback = apply, Options = env.farm:WeaponOptions()})
		farming:Paragraph({Id = "farm-guide", Text = "자동 선택 기준",
			Content = "상성 자동은 상대 첫 선택 뒤 약 0.4초, 변경 뒤 약 0.2초 후 마지막 선택을 보고 대응합니다. 보유 무기 중 추정 상성이 좋은 후보를 고르며 대낫은 자동 후보에서 제외합니다. 상대가 안 고르면 무기 선택을 기다리고, 마감이 임박하면 대기 시간을 줄입니다. 직접 지정한 무기는 즉시 선택합니다. 경기 종료를 감지하면 연출 대기 없이 복귀하고 다음 매치를 찾습니다.",
		})
		local weaponChoices
		window:Give(env.farm:Subscribe(function(state)
			farmStatus:SetText(state.message .. string.format("\n매치 요청 %d · 완료 %d", state.stats.queues, state.stats.completed))
			if state.initialized then farmEnabled:Set(state.enabled, true) end
			local choices = env.farm:WeaponOptions()
			local signature = ""
			for _, item in ipairs(choices) do signature = signature .. item.Value .. ";" end
			if signature ~= weaponChoices then weaponChoices = signature controls.farmWeapon:SetOptions(choices, true) end
			if env.settings then env.settings:Changed() end
		end))
		env.farm:Attach(window)
	end
	section:Button({Id = "stop", Text = "자동 입력 중지", ActionText = "즉시 중지", Style = "Danger",
		Callback = function()
			if farmEnabled then farmEnabled:Set(false, true) env.farm:SetEnabled(false) end
			model:Stop() enabled:Set(false, true)
			if env.settings then env.settings:Changed() end
		end,
	})
	local details = section:Label({Id = "details", Text = "상대 없음"})
	if env.skins then
		local skins = window:Tab({Id = "skins", Title = "스킨"}):Section({Title = "내 화면 전용 스킨 체인저"})
		skinEnabled = skins:Toggle({Id = "skin-enabled", Text = "로컬 스킨 켜기", Default = false, Persist = true, Callback = apply,
			Description = "보유 여부와 관계없이 선택한 외형을 내 화면에만 적용합니다.",
		})
		local skinStatus = skins:Label({Id = "skin-status", Text = "스킨 목록 준비"})
		skins:Paragraph({Id = "skin-guide", Text = "무기별 외형 선택",
			Content = "외형과 트레일을 미리 봅니다. 스킨을 고른 무기가 로드되면 적용하고, 무기 교체·리스폰·다음 실행에도 선택을 복원합니다. 원래 스킨을 고르거나 기능을 끄면 원상 복구합니다.",
		})
		for _, name in ipairs(env.skins:WeaponNames()) do
			skinChoices[name] = skins:Dropdown({Id = "skin-" .. name, Text = name .. " 스킨", Default = "Original",
				Options = env.skins:Options(name), Searchable = true, Callback = apply,
			})
		end
		skins:Button({Id = "skin-reset", Text = "모든 무기 외형 복원", ActionText = "원래 스킨으로", Callback = function()
			for _, control in pairs(skinChoices) do control:Set("Original", true) end
			skinEnabled:Set(false, true) apply()
		end})
		window:Give(env.skins:Subscribe(function(state)
			skinStatus:SetText(string.format("스킨 %d개 · %s", state.count, state.message))
		end))
		env.skins:Attach(window)
	end
	local settings = window:Tab({Id = "settings", Title = "설정"})
	local combat = settings:Section({Title = "기능별 활성화"})
	local function toggle(parent, key, id, text, description)
		controls[key] = parent:Toggle({Id = id, Text = text, Description = description,
			Default = model.options[key], Callback = apply})
	end
	local function slider(parent, key, id, text, minimum, maximum, step)
		controls[key] = parent:Slider({Id = id, Text = text, Min = minimum, Max = maximum, Step = step,
			Default = model.options[key], Callback = apply})
	end
	toggle(combat, "attack", "attack", "자동 공격", "현재 행동·쿨다운·예측 범위가 허용할 때만 요청합니다.")
	toggle(combat, "easePressure", "ease-pressure", "우세할 때 압박 낮추기", "라운드 점수가 앞서면 체력이 비슷해도 일반 공격 간격을 최대 15% 늘립니다. 체력 비율이 15%p 앞서면 최대 15%, 30%p 이상 앞서고 내 체력이 60% 이상이면 최대 30% 늘리며 두 보정은 더하지 않고 큰 값만 적용합니다. 동점·열세가 되면 라운드 보정을 풉니다. 강공격·추격 대시 간격도 늘립니다. 내 체력 40% 이하·방어막 파괴·경직·연속 피격에서는 즉시 해제하며 방어와 궁극기·찌르기 기회는 유지합니다.")
	local pressureStatus = combat:Label({Id = "pressure-status", Text = "체력 관측 대기"})
	window:Give(model:Subscribe(function(state)
		local value = state:Snapshot().pressure
		local health = value.ownHealthRatio and value.enemyHealthRatio
			and string.format("내 체력 %.0f%% · 상대 %.0f%% · 일반 공격 간격 +%.0f%%\n", value.ownHealthRatio * 100, value.enemyHealthRatio * 100, (value.intervalMultiplier - 1) * 100) or ""
		local round = value.roundKnown and string.format("라운드 %d : %d · ", value.ownScore, value.enemyScore) or ""
		pressureStatus:SetText(round .. health .. value.reason)
	end))
	toggle(combat, "guard", "guard", "자동 막기", "타격 시점과 방어 시 자세 손실을 함께 판단합니다.")
	toggle(combat, "preGuard", "pre-guard", "공격 예상 선가드", "사거리 진입·상대 행동 가능 추정 또는 내 사거리 안의 새 점프에 짧게 한 번 막습니다. 실제 위협·확정 공격을 우선하며 같은 진입·점프에서는 반복하지 않습니다.")
	toggle(combat, "dodge", "dodge", "자동 피하기", "방어 불가·위험 타격에서 쿨다운과 안전한 방향을 확인합니다.")
	controls.skillMode = combat:Dropdown({Id = "skill-mode", Text = "플레이 실력", Default = "Advanced", Callback = apply,
		Options = {{Value = "Beginner", Label = "초보자"}, {Value = "Intermediate", Label = "중수"}, {Value = "Advanced", Label = "고수"}}})
	local skillStatus = combat:Label({Id = "skill-status", Text = "활성 모드: 고수"})
	window:Give(model:Subscribe(function(state)
		local mode = state:Snapshot().skill
		skillStatus:SetText("활성 모드: " .. mode.label .. (mode.pendingLabel and " · " .. mode.pendingLabel .. " 전환 대기" or ""))
		for _, name in ipairs({"heavy", "dashStyle", "preGuard", "dashAttack"}) do if controls[name] then controls[name]:SetDisabled(mode.mode == "Beginner") end end
		if controls.jumpAttack then controls.jumpAttack:SetDisabled(mode.mode ~= "Advanced") end
	end))
	combat:Paragraph({Id = "skill-guide", Text = "실력 모드 동작",
		Content = "모든 모드는 일반 방어를 우선하고, 정밀 패링 선택에 간격을 둡니다. 초보자는 정밀 패링을 선택하지 않고 중수는 5초, 고수는 3.5초 간격으로 익숙한 공격에만 선택합니다. 일반 방어는 잠깐 유지하며 실제 판정에 따라 패링이 발생할 수도 있습니다. 초보자는 긴급 순간 보정을 쓰지 않고 동작과 빈틈을 확인한 뒤 대응합니다. 일반 공격은 현재 위치 위주이며 대시 연계·강공격·점프는 쓰지 않습니다. 중수와 고수의 공격 판단은 기존대로 유지합니다. 같은 공격의 반응 판단은 유지하고 익숙한 동작에 점차 적응합니다. 진행 중인 행동이 끝나면 모드가 바뀌며, 매칭·무기 선택·기록 설정은 공통입니다. 초보자는 빠른 공격을 놓칠 수 있고, 궁극기·찌르기도 빈틈을 알아차린 뒤 사용합니다. 방어 불가 판정과 사거리 검사는 공통으로 유지합니다."})
	toggle(combat, "movement", "movement", "자동 접근·거리 조절")
	toggle(combat, "humanStyle", "human-style", "거리 싸움·공격 패턴 변화", "유효 거리에서는 자리를 잡고 짧게 각도를 바꿉니다. 비슷한 평가의 공격 사이에서 반복 패턴을 바꾸며 방어·확정 반격·찌르기 기회 궁극기는 지연하지 않습니다.")
	toggle(combat, "heavy", "heavy", "상황에 맞는 강공격")
	toggle(combat, "ultimate", "ultimate", "찌르기 기회에 궁극기 사용", "찌르기 표시가 뜨고 궁극기를 쓸 수 있으면 사거리 밖에서는 먼저 접근하고, 고유 발동타 범위 안에서 바로 사용합니다. 접근 중에는 찌르기를 보내지 않으며 표시·게이지·위협을 다시 확인합니다. 사거리와 이탈 예측·요청 직전 재검사는 유지합니다. 게이지가 100이고 궁극기 사용이 가능하면 경직 시간이나 주변 상황을 따지지 않고 궁극기를 우선하며, 쓸 수 없을 때만 찌르기로 전환합니다.")
	toggle(combat, "dashAttack", "dash-attack", "상황에 맞는 대시 추격", "물러나는 상대에게 안전한 경로로 접근하고, 연계 가능 시점에 사거리를 다시 확인합니다.")
	toggle(combat, "dashStyle", "dash-style", "옆각·이탈 대시 섞기", "공격·방어·궁극기 기회를 우선하고, 여유 있을 때 좌우 각도와 거리 재정비 대시를 섞습니다. 대시 추격·자동 이동·회피가 켜져 있어야 하며 최소 4초 간격으로 사용합니다.")
	toggle(combat, "jumpAttack", "jump-attack", "유리할 때 점프 공격", "자세가 약한 방어 상대나 긴 빈틈에서만 사용합니다.")
	toggle(combat, "antiParry", "anti-parry", "상대 패링에 대응", "방어 시작 시점과 관측된 패링을 보고 공격 종류와 간격을 조절합니다.")
	toggle(combat, "prediction", "prediction", "상대 이동 예측")
	toggle(combat, "autoWeaponRange", "auto-weapon-range", "무기 사거리 자동 조절", "무기의 실제 공격 데이터로 거리를 조절합니다. 끄면 아래 공격 거리 상한을 사용합니다.")
	local timing = settings:Section({Title = "판단과 타이밍"})
	slider(timing, "range", "range", "공격 거리 상한", 3, 18, 0.5)
	slider(timing, "interval", "interval", "공격 요청 최소 간격", 0.15, 0.8, 0.05)
	slider(timing, "blockLead", "block-lead", "방어 선행 시간", 0.06, 0.2, 0.01)
	slider(timing, "dodgeLead", "dodge-lead", "회피 선행 시간", 0.1, 0.24, 0.01)
	slider(timing, "lookahead", "lookahead", "위협 예측 시간", 0.3, 1.2, 0.05)
	slider(timing, "retreatHealth", "retreat-health", "거리 확보 체력 비율", 0.05, 0.5, 0.05)
	slider(timing, "decisionRate", "decision-rate", "초당 판단 횟수", 15, 35, 5)
	local scope = settings:Section({Title = "대상 범위"})
	toggle(scope, "lobby", "lobby", "로비 전투 허용", "게임에서 로비 PvP를 켠 경우에만 사용합니다. 아군·관전·사망 대상은 제외합니다.")
	if env.teleport then
		local transfer = settings:Section({Title = "서버 이동"})
		controls.teleport = transfer:Toggle({Id = "teleport", Text = "이동 후 자동 전투 이어하기",
			Default = env.teleport.enabled, Disabled = not env.teleport.supported,
			Description = "queue_on_teleport로 같은 체험의 다음 서버에서 설정과 켜짐 상태를 복원합니다.", Callback = apply,
		})
		local transferStatus = transfer:Label({Id = "teleport-status", Text = env.teleport.message})
		env.teleport.onChanged = function(value) transferStatus:SetText(value.message) end
	end
	local profiles = settings:Section({Title = "기존 설정 형식"})
	profiles:Button({Id = "save-config", Text = "전투 설정과 테마", ActionText = "설정 저장",
		Callback = function()
			local ok, result = window:SaveConfig("dueling-combat")
			window:Notify({Title = ok and "설정 저장 완료" or "설정 저장 실패", Content = tostring(result), Kind = ok and "Success" or "Danger"})
		end,
	})
	profiles:Button({Id = "load-config", Text = "저장된 설정 적용", ActionText = "설정 불러오기",
		Callback = function()
			local ok, result = window:LoadConfig("dueling-combat")
			if ok then apply() end
			window:Notify({Title = ok and "설정 적용 완료" or "설정 불러오기 실패", Content = ok and "저장된 설정을 적용했습니다." or tostring(result), Kind = ok and "Success" or "Danger"})
		end,
	})
	local report = window:Tab({Id = "report", Title = "관측"}):Section({Title = "실제 이벤트 집계"})
	local metrics = report:Label({Id = "metrics", Text = "전투 관측 대기"})
	local animations = report:Label({Id = "animation-status", Text = "애니메이션 관측 대기"})
	local defenseReport = report:Label({Id = "defense-status", Text = "방어 판정 관측 대기"})
	if env.records then
		local recordStatus = report:Label({Id = "record-status", Text = "전투 기록 준비"})
		window:Give(env.records:Subscribe(function(value)
			local s = value:Summary()
			recordStatus:SetText(string.format("기록 %d경기 · 승 %d · 패 %d · 결과 미확인 %d\n중단 %d · 최근 %d경기 보관\n%s\n%s", s.completed, s.wins, s.losses,
				s.unknown, s.interrupted, s.retained, s.error or s.traceError or s.archiveError or value.message, (s.path or table.concat(value.paths, "\n")) .. string.format("\n진단 오류 %d · 상세 저장 오류 %d", s.traceErrors or 0, s.archiveErrors or 0)))
		end))
		report:Button({Id = "flush-records", Text = "현재 기록 파일 확인", ActionText = "지금 저장", Callback = function()
			local ok, result = pcall(function() env.records:Checkpoint() return env.records:Flush(true) end)
			window:Notify({Title = ok and result and "전투 기록 저장 완료" or "전투 기록 저장 실패",
				Content = env.records.path or env.records.lastError or tostring(result), Kind = ok and result and "Success" or "Danger"})
		end})
		report:Paragraph({Id = "record-guide", Text = "기기 내 자동 기록",
			Content = "서버의 결과·승리 팀으로 승패를 집계합니다. 결과가 없으면 미확인 또는 중단으로 남깁니다. 최근 60경기 요약과 누적 집계는 A/B 파일, 종료·중단된 최근 20경기 상세는 detail 파일에 저장합니다. 판단 사유·요청별 결과·피격 전후·누락 건수를 포함합니다. 5초마다, 경기·라운드 종료와 서버 이동 직전 저장하며 다음 서버에서 자동 복원합니다. 저장 오류가 있어도 전투는 계속됩니다.",
		})
	end
	report:Paragraph({Id = "metric-guide", Text = "수치 해석",
		Content = "접촉은 서버 타격 대상에 상대가 포함된 횟수이며 피해·승리를 뜻하지 않습니다. 자신의 방어·패링·회피는 실제 판정 이벤트로 집계합니다. 상대 패링 관측은 내 접촉과 상대 반응 애니메이션을 시간으로 대조한 추정이며 다인전에서는 오차가 생길 수 있습니다. 결과가 오지 않은 공격은 미확인으로 남깁니다.",
	})
	if env.monitor then
		local monitoring = window:Tab({Id = "monitor", Title = "모니터링"}):Section({Title = "디스코드 상태 메시지"})
		local monitor = env.monitor
		local public = monitor:Public()
		monitoring:Paragraph({Id = "monitor-guide", Text = "한 메시지로 오토팜 확인",
			Content = "랭크·승리·코인·젬·현재 상태와 전투 기록을 같은 메시지에 갱신합니다. 주소와 메시지 ID는 기기에 저장하며 전투 기록에는 넣지 않습니다.",
		})
		local address = monitoring:TextInput({Id = "monitor-url", Text = "디스코드 웹훅 주소", Default = monitor:GetWebhook(), Secret = true, Persist = false,
			Placeholder = "https://discord.com/api/webhooks/..."})
		local monitorEnabled, refresh
		local function configure(value, existingId)
			local ok = monitor:Configure(address:Get(), value, refresh and refresh:Get() or public.interval, existingId)
			if monitorEnabled then monitorEnabled:Set(monitor:Public().enabled, true) end
			if not ok then window:Notify({Title = "모니터링 연결 확인", Content = monitor:Public().status, Kind = "Danger"}) end
		end
		monitorEnabled = monitoring:Toggle({Id = "monitor-enabled", Text = "디스코드 모니터링 켜기", Default = public.enabled, Persist = false,
			Disabled = not public.supported, Callback = function(value)
				if value then configure(true) else monitor:SetEnabled(false) end
			end})
		refresh = monitoring:Slider({Id = "monitor-interval", Text = "갱신 간격(초)", Default = public.interval, Min = 15, Max = 120, Step = 15, Persist = false,
			Callback = function(value)
				if monitor:GetWebhook() ~= "" then monitor:Configure(monitor:GetWebhook(), monitor:Public().enabled, value) end
			end})
		monitoring:Button({Id = "monitor-connect", Text = "웹훅 주소 적용·기기 저장", ActionText = "연결·시작", Callback = function() configure(true) end})
		local monitorStatus = monitoring:Label({Id = "monitor-status", Text = public.status})
		local linkedId = monitoring:Label({Id = "monitor-linked-id", Text = "연결된 메시지: " .. tostring(public.messageId or "아직 없음")})
		monitoring:Button({Id = "monitor-now", Text = "현재 상태 갱신", ActionText = "지금 갱신", Callback = function() monitor:Tick(true) end})
		local recoveryId = monitoring:TextInput({Id = "monitor-message-id", Text = "기존 메시지 ID 또는 메시지 링크", Default = "", Persist = false,
			Description = "이전 전송 결과가 불확실하거나 다른 기기에서 이어 쓸 때 입력합니다."})
		monitoring:Button({Id = "monitor-reconnect", Text = "기존 메시지 이어 쓰기", ActionText = "ID 연결·시작", Callback = function() configure(true, recoveryId:Get()) end})
		monitoring:Button({Id = "monitor-clear", Text = "저장한 연결 정보", ActionText = "지우기", Style = "Danger", Callback = function()
			if monitor:Clear() then address:Set("", true) recoveryId:Set("", true) monitorEnabled:Set(false, true) end
		end})
		monitor.onChanged = function(value)
			monitorStatus:SetText(value.status .. string.format(" · 갱신 %d회", value.updates))
			linkedId:SetText("연결된 메시지: " .. tostring(value.messageId or "아직 없음"))
			monitorEnabled:Set(value.enabled, true)
		end
		monitor:Attach(window)
	end
	local help = window:Tab({Id = "help", Title = "안내"}):Section({Title = "사용 방법"})
	help:Paragraph({Id = "guide", Text = "독립 실행",
		Content = "오토팜과 전투 옵션·테마·켜짐 상태를 자동 저장하고 다음 실행에 복원합니다. 오토팜을 켜면 매치와 선택 단계를 자동 진행합니다. 사망·관전·연출 중에는 전투 입력을 해제하고 대기합니다.",
	})
	local failure = help:Label({Id = "failure", Text = "최근 실패: 없음"})
	help:Paragraph({Id = "limits", Text = "예측의 한계",
		Content = "상대 쿨다운·이동·타격 시점은 클라이언트 관측에 따른 추정입니다. 게임이 허용하지 않는 공격 취소나 재사용은 강제하지 않습니다. 서버 지연·급격한 방향 전환·알 수 없는 공격은 예측이 빗나갈 수 있습니다.",
	})
	help:Button({Id = "destroy", Text = "입력과 연결 정리", ActionText = "완전히 종료", Style = "Danger", Callback = function() window:Destroy() end})
	local previousRunning
	window:Give(model:Subscribe(function(state)
		local modeText = state.combatMode and state.combatMode ~= "Default"
			and ((state.combatModeLabel or state.combatMode) .. (state.running and " 전용 모드 적용 중" or " 전용 모드 준비"))
			or state.combatModeLabel or "무기 장착 대기"
		weaponStatus:SetText(modeText .. (state.effectiveRange and string.format(" · 공격 거리 %.1f", state.effectiveRange) or ""))
		status:SetText((stateNames[state.state] or state.state) .. " · " .. state.message)
		enabled:Set(state.running, true)
		if previousRunning == true and not state.running and env.farm and env.farm.enabled then
			farmEnabled:Set(false, true) env.farm:SetEnabled(false)
		end
		if previousRunning ~= state.running then
			previousRunning = state.running
			if env.settings then env.settings:Changed() end
		end
		details:SetText(string.format("상대: %s · %.1f 거리\n공격 요청 %d · 방어 입력 %d · 회피 입력 %d\n예측 지연 %.0fms · %d분 %02d초",
			state.targetName, state.distance, state.attacks, state.guards, state.dodges, state.latency * 1000,
			math.floor(state.elapsed / 60), math.floor(state.elapsed % 60)))
		local s = state.stats
		metrics:SetText(string.format("공격 시작 %d · 서버 접촉 %d · 빗나감 %d\n서버 거절 %d · 결과 미확인 %d\n막기 %d · 패링 %d · 회피 판정 %d\n궁극기 요청 %d · 발동 관측 %d\n점프 요청 %d · 상대 패링 관측 %d\n추격 대시 %d · 발동 %d · 연계 %d\n찌르기 요청 %d · 발동 관측 %d · 재시도 %d\n피격 %d · 관측 체력 손실 %.0f\n판단 %d회 · 오류 %d회", s.started, s.contacts, s.misses,
			s.rejected, s.unknown, s.blocks, s.parries, s.avoided, s.ultimateRequests or 0, s.ultimateStarted or 0,
			s.jumpRequests or 0, s.opponentParries or 0, s.dashRequests or 0, s.dashStarted or 0, s.dashFollowups or 0, s.criticalRequests or 0, s.criticalStarted or 0, s.criticalRetries or 0,
			s.hitsTaken, s.damageTaken, s.decisions, s.errors))
		if env.sensor and env.sensor.AnimationSummary then
			local a = env.sensor:AnimationSummary()
			animations:SetText(string.format("등록 동작 %d · 관측 %d\n확정 연출 %d · 최근 미분류 동작 %d\n미분류 동작을 방어 가능한 공격으로 단정하지 않습니다.", a.known, a.observed, a.cinematics, a.unknown))
		end
		local events = state.defenseEvents or {}
		local event = events[#events]
		local resultNames = {GetHit = "피격", Block = "막기", Parry = "패링", Dodge = "회피"}
		defenseReport:SetText(string.format("누락된 방어 입력 재시도 %d회\n최근 판정: %s · 당시 상태: %s", s.guardRetries or 0,
			event and (resultNames[event.result] or event.result) or "없음", event and (stateNames[event.state] or event.state) or "없음"))
		failure:SetText("최근 실패: " .. state.lastFailure)
	end))
	if env.settings then env.settings:Attach(window, apply) else apply() end
	return window
end

end)()

if not game:IsLoaded() then game.Loaded:Wait() end
assert(game.GameId == 9051406594, "결투장 체험에서 실행하세요")
local rs = game:GetService("ReplicatedStorage")
local gameModule = assert(rs:WaitForChild("GameManager", 45), "게임 모듈 로드 대기 시간이 초과되었습니다")
local deadline = os.clock() + 45
while rs:GetAttribute("ControllersStarted") ~= true do
	assert(os.clock() < deadline, "게임 컨트롤러 시작 대기 시간이 초과되었습니다")
	task.wait(0.1)
end
local manager = require(gameModule)
local run = game:GetService("RunService")
local http = game:GetService("HttpService")
local UI = factories.ui()
local previous = UI:GetWindow("dueling-grounds-mobile-auto")
if previous then previous:Destroy() end
local prior = (type(getgenv) == "function" and getgenv() or _G).__DUELING_COMBAT_V2
if prior and prior.window and prior.window.Alive then pcall(function() prior.window:Destroy() end) end
local executorGlobals = type(getgenv) == "function" and getgenv() or _G
local executorHttp = executorGlobals.http
local requestFunction = type(request) == "function" and request or type(http_request) == "function" and http_request
	or type(syn) == "table" and type(syn.request) == "function" and syn.request
	or type(executorHttp) == "table" and type(executorHttp.request) == "function" and executorHttp.request
local env = {
	UI = UI, now = os.clock, requireGame = require,
	httpRequest = requestFunction, spawn = task.spawn,
	newId = function() return http:GenerateGUID(false) end,
	isoNow = function() return os.date("!%Y-%m-%dT%H:%M:%SZ") end,
	version = "2.8.15", sessionId = http:GenerateGUID(false), jobId = game.JobId, placeId = game.PlaceId,
	utc = function() return DateTime.now().UnixTimestampMillis end,
	encode = function(value) return http:JSONEncode(value) end, decode = function(value) return http:JSONDecode(value) end,
	makeJanitor = function() return require(manager.SharedModules.Janitor).new() end,
	player = game:GetService("Players").LocalPlayer, players = game:GetService("Players"),
	tags = game:GetService("CollectionService"),
	input = manager:GetController("PlayerInputController"),
	characters = manager:GetController("CharacterController"),
	matches = manager:GetController("MatchController"),
	lock = manager:GetController("TargetLockController"),
	spectate = manager:GetController("SpectateController"),
	cinematics = manager:GetController("CinematicsController"),
	ping = manager:GetController("PingController"),
	combat = manager:GetController("CombatController"),
	inventory = manager:GetController("WeaponInventoryController"),
	party = manager:GetController("PartyController"), progression = manager:GetController("ProgressionController"),
	replicated = rs, queueRemotes = rs.Remotes.Matchmaking, matchRemotes = rs.Remotes.Match,
	isLobby = manager.Globals.IS_LOBBY_PLACE, isReserved = manager.Globals.IS_DUEL_RESERVED_SERVER,
	mapNames = {},
	weapons = rs.WeaponModulesShared, defaultAnimations = rs.Animations.Character.Default,
	staggerAnimations = rs.Modules.BaseActionManager.StaggerStandard.CommonStaggers,
	characterRemotes = rs.Remotes.PlayerCharacter,
	selfSource = __DUEL_SOURCE,
	serverNow = function() return workspace:GetServerTimeNow() end,
	resumeConfig = __DUEL_RESUME_CONFIG, preferDiskConfig = __DUEL_RESUME_PREFER_DISK == true, heartbeat = run.Heartbeat,
	fileWrite = (type(getgenv) == "function" and getgenv().writefile) or writefile,
	fileRead = (type(getgenv) == "function" and getgenv().readfile) or readfile,
	fileExists = (type(getgenv) == "function" and getgenv().isfile) or isfile,
	queueOnTeleport = (type(getgenv) == "function" and getgenv().queue_on_teleport) or queue_on_teleport,
}
for _, module in ipairs(rs.MapModules:GetChildren()) do
	if module:IsA("ModuleScript") then env.mapNames[#env.mapNames + 1] = module.Name end
end
table.sort(env.mapNames)
for _, name in ipairs({"scope", "policy", "catalog", "geometry", "timing", "memory", "katana", "weaponModes"}) do env[name] = factories[name](env) end
env.catalog:Load()
assert(env.catalog.count > 0, "게임의 공격 데이터를 읽지 못했습니다")
env.sensor = factories.perception(env)
env.navigation = factories.navigation(env)
env.footwork = factories.footwork(env)
env.offense = factories.offense(env)
env.jump = factories.jump(env)
env.dash = factories.dash(env)
env.settings = factories.settings(env)
env.anticipation = factories.anticipation(env)
local ok, model = pcall(factories.controller, env)
if not ok then env.sensor:Destroy() error(model) end
env.model = model
env.teleport = factories.teleport(env)
env.farm = factories.farm(env)
env.skins = factories.skins(env)
env.skins:Load()
env.records = factories.records(env)
local divisionModule = rs.Modules:FindFirstChild("RankedDivisions")
local statsModule = rs.Modules:FindFirstChild("RankedStats")
local divisionOk, divisions = pcall(require, divisionModule)
local statsOk, rankStats = pcall(require, statsModule)
env.rankDivisions = divisionOk and type(divisions) == "table" and divisions or nil
env.rankPlacementDuels = statsOk and type(rankStats) == "table" and rankStats.PLACEMENT_DUELS or nil
env.monitor = factories.discordMonitor(env)
local created, window = pcall(factories.view, env)
if not created then model:Destroy() local partial = UI:GetWindow("dueling-grounds-mobile-auto") if partial then partial:Destroy() end error(window) end
env.window = window
if __DUEL_RESUME_ACTIVE == true and not env.preferDiskConfig then model:Start() end
local binding = "DuelingGrounds_MobileAuto_V2"
model.unbind = function() run:UnbindFromRenderStep(binding) end
run:BindToRenderStep(binding, Enum.RenderPriority.Input.Value + 2, function() model:Step(os.clock()) end)
local globals = type(getgenv) == "function" and getgenv() or _G
local handle = {version = "2.8.15", window = window, model = model, catalog = env.catalog, sensor = env.sensor, teleport = env.teleport, settings = env.settings, farm = env.farm, skins = env.skins, records = env.records, monitor = env.monitor}
globals.__DUELING_COMBAT_V2 = handle
window:OnDestroy(function() if globals.__DUELING_COMBAT_V2 == handle then globals.__DUELING_COMBAT_V2 = nil end end)
window:Notify({Title = "전투 준비 완료", Content = env.farm.enabled and "오토팜이 매치와 선택 단계를 진행합니다." or "설정이 복원되었습니다.", Kind = "Success"})
return window

]====]
local previous = (type(getgenv) == "function" and getgenv() or _G).__DUELING_COMBAT_V2
local config
if previous and previous.window and previous.window.Alive then pcall(function() config = previous.window:ExportConfig() end) end
local active = false
local prefix = "local __DUEL_SOURCE = " .. string.format("%q", __DUEL_SOURCE) .. "\n"
if config then prefix = prefix .. "local __DUEL_RESUME_CONFIG = " .. string.format("%q", config) .. "\nlocal __DUEL_RESUME_ACTIVE = " .. tostring(active) .. "\n" end
local compiler = loadstring
assert(type(compiler) == "function", "실행기가 loadstring을 지원하지 않습니다")
local chunk, compileError = compiler(prefix .. __DUEL_SOURCE, "@dueling-combat-v2")
assert(type(chunk) == "function", "자동 전투 소스 컴파일 실패: " .. tostring(compileError))
return chunk()
