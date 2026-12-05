--[[
	AUTO BLOCK v13 (Rayfield)
	Abas: Auto Block | Auto Block Alt | HDT | Visual Check | Auto Punch | ESP | Stamina | Creditos
	Novo v13: Auto Gerador (aba Auto Gerador) + ESP Gerador com % de progresso.
	v12: Azure Entangle Aim (aba Azure Aim) + modo Forsaken Combat (todo mundo e inimigo).
	v11: ESP Gears e ESP Candy (etiqueta com distancia).
	v10: modo Treinamento (jogo [UPD] Treinamento de Convidados Abandonados): detecta o jogo sozinho,
	acha o killer-NPC, entende o HUD em portugues (Bloco/Carga/Golpe) e o painel de efeitos traduzido.
	v9: aprende golpe SEM tomar dano (treino + block certo lido no painel de efeitos Resistance V),
	ESP Medkit refeito (etiqueta com distancia, acha Model/Part/Tool).
	v8: Block Reaction inteligente (detecta block certo -> Parry na hora), aprende golpes
	pelo dano, compensa ping, alcance menor + killer olhando (nao gasta o block de 24s a toa).
	v7: Killer Aimbot (aba propria + botao flutuante killer ON/OFF).
	v6: aba Jogo (Forsaken / Codename Redux), sapinho do John Doe nao bloqueia mais,
	Block Reaction (punch/parry logo depois do block) e stamina pelo modulo Sprinting do Forsaken.
	Feito por Pedro Bernardo, com ajuda do Claude (IA da Anthropic).
]]

local okR, Rayfield = pcall(function()
	return loadstring(game:HttpGet("https://sirius.menu/rayfield"))()
end)
if not okR or not Rayfield then
	warn("[AutoBlock v13] Nao consegui carregar o Rayfield")
	return
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local lp = Players.LocalPlayer
local VIM
pcall(function() VIM = game:GetService("VirtualInputManager") end)

if _G.AB4 and _G.AB4.destroy then pcall(_G.AB4.destroy) end
local A = {conns = {}, vivo = true}
_G.AB4 = A

local function conectar(sinal, fn)
	local c = sinal:Connect(fn)
	A.conns[#A.conns + 1] = c
	return c
end

A.pasta = Instance.new("Folder")
A.pasta.Name = "AB4Visual"
A.pasta.Parent = workspace.CurrentCamera or workspace

A.destroy = function()
	A.vivo = false
	for _, c in ipairs(A.conns) do pcall(function() c:Disconnect() end) end
	pcall(function() RunService:UnbindFromRenderStep("AB4Aim") end)
	pcall(function() RunService:UnbindFromRenderStep("AB4Kaim") end)
	pcall(function() RunService:UnbindFromRenderStep("AB4Eaim") end)
	pcall(function() if A.gui then A.gui:Destroy() end end)
	pcall(function() A.pasta:Destroy() end)
	pcall(function()
		for _, o in ipairs(workspace:GetDescendants()) do
			if o.Name == "AB4ESP" then o:Destroy() end
		end
	end)
	pcall(function() Rayfield:Destroy() end)
end

----------------------------------------------------------------
-- configuracoes
----------------------------------------------------------------
local S = {
	ab = false, ab_delay = 0, drag = true, drag_range = 18, drag_speed = 14,
	alt = false, alt_modo = "Guest 1337",
	custom = false, custom_modo = "Guest 1337", diamante = false, diamante_raio = 14,
	rect = false, rect_modo = "Guest 1337", rect_alvo = "Guest 1337",
	rect_dist = 3, rect_mult = 1, rect_w = 4, rect_h = 4, rect_l = 6,
	rect_borda = 0.2, rect_flash = 0.25, rect_show = false,
	hdt = false, hdt_speed = 40, hdt_delay = 0.05, hdt_dur = 0.6,
	vc = true, vc_dist = 150, vc_larg = 1, vc_cone = 6, vc_facing = true,
	ap = false, ap_prox = false, aimp = false, shift_para = true, char_lock = true, cam_lock = false,
	aim_delay = 0.3, aim_min = 15, aim_dur = 0.8, aim_pred = 4,
	npcs = false, npc_dist = 80, npc_max = 6, pu_key = "C", segurar = 0.06,
	esp_k = true, esp_s = true, esp_med = false, esp_spray = false, esp_gear = false, esp_candy = false, esp_gen = false,
	gen = false, gen_ir = "Andar rapido", gen_delay = 2.5, gen_vel = 38, gen_fuga = 35, gen_alcance = 14, gen_max = 45,
	st = false, st_modo = "SO ENCHER",
	kaim = false, kaim_range = 60, kaim_part = "HumanoidRootPart", kaim_suave = 0.35, kaim_pred = 4,
	kaim_cam = true, kaim_char = false, kaim_wall = false, kaim_btn = true,
	aprender = true, fallback = true, ping_comp = true, block_janela = 0.9, block_margem = 0.3,
	eaim = false, eaim_quando = "Segurando Entangle", eaim_range = 120, eaim_fov = 40, eaim_vel = 120,
	eaim_forca = 0.7, eaim_char = true, eaim_pos = 0.5, eaim_key = "", eaim_npc = false, todos = false,
	jogo = "Forsaken", mass = true, mass_delay = 0.9, cool = true,
	react = true, react_delay = 0.12, ignorar = "frog,sapo,sapinho",
}

local ST = {msg = "-", busy = false, ultimoPunch = 0, spawn = os.clock(), ensinando = nil, hdtOcupado = false, flash = 0}
conectar(lp.CharacterAdded, function() ST.spawn = os.clock() end)

local function notificar(titulo, texto)
	pcall(function() Rayfield:Notify({Title = titulo, Content = texto, Duration = 3}) end)
end

local function minhaRaiz()
	local c = lp.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

local function contem(n, lista)
	for _, w in ipairs(lista) do
		if string.find(n, w, 1, true) then return true end
	end
	return false
end

local function parse(txt)
	local t = {}
	for w in string.gmatch(string.lower(txt), "[^,%s]+") do t[#t + 1] = w end
	return t
end

-- coisas que NAO sao ataque nem killer (sapinho do John Doe, minions, armadilhas...)
local IGN_FIXO = parse("frog,sapo,sapinho,minion,zombie,pizza,trap,spike,clone,decoy,corrupt,retract,footprint,404,energy")
local IGN_USER = parse(S.ignorar)
local MASSW = {"mass", "infection"}
local COOLW = {"dash", "charge", "speed", "rush", "override"}

----------------------------------------------------------------
-- killers (jogadores da equipe killer + NPCs/dummies proximos)
----------------------------------------------------------------
local NPCSET = setmetatable({}, {__mode = "k"})
local function regHum(o)
	pcall(function()
		if o:IsA("Humanoid") and o.Parent and o.Parent:IsA("Model") then NPCSET[o.Parent] = true end
	end)
end
task.spawn(function()
	local todos = workspace:GetDescendants()
	for i, o in ipairs(todos) do
		if i % 3000 == 0 then task.wait() end
		regHum(o)
	end
end)
conectar(workspace.DescendantAdded, regHum)

local function killersRaw()
	local lista = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= lp and p.Character then
			local ok = S.todos == true
			if p.Team and string.find(string.lower(p.Team.Name), "killer", 1, true) then ok = true end
			if not ok and p.Character.Parent and string.find(string.lower(p.Character.Parent.Name), "killer", 1, true) then ok = true end
			if ok then lista[#lista + 1] = p.Character end
		end
	end
	local pasta = workspace:FindFirstChild("Players")
	local k = pasta and pasta:FindFirstChild("Killers")
	if k then
		for _, m in ipairs(k:GetChildren()) do
			if m:IsA("Model") and m ~= lp.Character then
				local ja = false
				for _, x in ipairs(lista) do
					if x == m then ja = true break end
				end
				if not ja then lista[#lista + 1] = m end
			end
		end
	end
	if S.npcs then
		local myr = minhaRaiz()
		if myr then
			local ja = {}
			for _, x in ipairs(lista) do ja[x] = true end
			local cand = {}
			for m in pairs(NPCSET) do
				if m.Parent and not ja[m] and m ~= lp.Character and not Players:GetPlayerFromCharacter(m)
					and not contem(string.lower(m.Name), IGN_FIXO) and not contem(string.lower(m.Name), IGN_USER) then
					local h = m:FindFirstChildOfClass("Humanoid")
					local r = m:FindFirstChild("HumanoidRootPart")
					if h and h.Health > 0 and r then
						local d = (r.Position - myr.Position).Magnitude
						if d <= S.npc_dist then cand[#cand + 1] = {m = m, d = d} end
					end
				end
			end
			table.sort(cand, function(a, b) return a.d < b.d end)
			for i = 1, math.min(#cand, S.npc_max) do lista[#lista + 1] = cand[i].m end
		end
	end
	return lista
end

local kCache, kT = {}, 0
local function killers()
	local agora = os.clock()
	if agora - kT > 0.05 then
		kCache = killersRaw()
		kT = agora
	end
	return kCache
end

local function killerMaisPerto(maxD)
	local myr = minhaRaiz()
	if not myr then return nil end
	local melhor, md
	for _, m in ipairs(killers()) do
		local r = m:FindFirstChild("HumanoidRootPart")
		if r then
			local d = (r.Position - myr.Position).Magnitude
			if d <= maxD and (not md or d < md) then melhor, md = m, d end
		end
	end
	return melhor, md
end

----------------------------------------------------------------
-- botoes do jogo
----------------------------------------------------------------
local MODOS = {
	["Guest 1337"] = {nomes = {"block", "bloco", "bloque"}, tecla = "Z"},
	["Two Time"] = {nomes = {"dagger", "sacrificial", "adaga"}, tecla = "Z"},
	["Shedletsky"] = {nomes = {"slash"}, tecla = "Z"},
	["Dusekkar"] = {nomes = {"spawn protection", "protection", "shield"}, tecla = "Z"},
}
local LISTA_MODOS = {"Guest 1337", "Two Time", "Shedletsky", "Dusekkar"}
local BTN_NOMES = {pu = {"punch", "golpe", "soco", "murro"}}
for modo, d in pairs(MODOS) do BTN_NOMES["m_" .. modo] = d.nomes end
BTN_NOMES.en = {"entangle", "enredar", "emaranh", "enlace"}
local BTN, semBotaoT = {}, {}

local function acharBotao(chave)
	local b = BTN[chave]
	if b and b.Parent then return b end
	BTN[chave] = nil
	if semBotaoT[chave] and os.clock() - semBotaoT[chave] < 1 then return nil end
	local pg = lp:FindFirstChild("PlayerGui")
	if not pg then return nil end
	local melhor, mscore = nil, -1
	for _, o in ipairs(pg:GetDescendants()) do
		local sg = o:FindFirstAncestorOfClass("ScreenGui")
		if sg and not string.find(string.lower(sg.Name), "rayfield", 1, true) then
			local ehTxt = o:IsA("TextLabel") or o:IsA("TextButton")
			if o:IsA("GuiButton") or ehTxt then
				local n = string.lower(o.Name) .. " " .. ((ehTxt and string.lower(o.Text or "")) or "")
				if contem(n, BTN_NOMES[chave]) then
					local alvo = o:IsA("GuiButton") and o or o:FindFirstAncestorWhichIsA("GuiButton")
					if not alvo and o.Parent and o.Parent:IsA("GuiObject") then alvo = o.Parent end
					alvo = alvo or o
					if alvo.Visible and alvo.AbsoluteSize.X > 4 and alvo.AbsoluteSize.Y > 4 then
						local score = (alvo:IsA("GuiButton") and 2 or 0) + (string.lower(o.Name) == BTN_NOMES[chave][1] and 1 or 0)
						if score > mscore then melhor, mscore = alvo, score end
					end
				end
			end
		end
	end
	if melhor then BTN[chave] = melhor else semBotaoT[chave] = os.clock() end
	return melhor
end

-- true = pronto, false = em cooldown, nil = nao sei
local prontoCache = {}
local function pronto(chave)
	local agora = os.clock()
	local c = prontoCache[chave]
	if c and agora - c.t < 0.05 then return c.v end
	local v
	local b = acharBotao(chave)
	if b then
		v = true
		for _, d in ipairs(b:GetDescendants()) do
			local pat = (chave == "pu") and "^%s*%d+%.%d+%s*s?%s*$" or "^%s*%d+%.?%d*%s*s?%s*$"
			if d:IsA("TextLabel") and d.Visible and string.match(d.Text or "", pat) then
				v = false
				break
			end
		end
	end
	prontoCache[chave] = {t = agora, v = v}
	return v
end

local function tocar(b, tempo)
	local sg = b:FindFirstAncestorOfClass("ScreenGui")
	local off = (sg and sg.IgnoreGuiInset) and 0 or GuiService:GetGuiInset().Y
	local pos = b.AbsolutePosition + b.AbsoluteSize / 2
	local x, y = pos.X, pos.Y + off
	local ok = false
	if VIM then
		ok = pcall(function()
			VIM:SendTouchEvent(7, 0, x, y)
			task.wait(tempo)
			VIM:SendTouchEvent(7, 2, x, y)
		end)
	end
	if not ok and type(firesignal) == "function" and b:IsA("GuiButton") then
		pcall(function() firesignal(b.MouseButton1Down) end)
		task.wait(tempo)
		pcall(function() firesignal(b.MouseButton1Up) end)
		pcall(function() firesignal(b.Activated) end)
		ok = true
	end
	return ok
end

local function apertar(chave)
	local b = acharBotao(chave)
	if b and tocar(b, S.segurar) then return "botao " .. b.Name end
	local tecla
	if chave == "pu" then tecla = S.pu_key
	else
		local d = MODOS[string.sub(chave, 3)]
		tecla = d and d.tecla
	end
	if not VIM or not tecla then return "nao achei botao" end
	local ok, kc = pcall(function() return Enum.KeyCode[string.upper(tecla)] end)
	if ok and kc then
		pcall(function()
			VIM:SendKeyEvent(true, kc, false, game)
			task.wait(S.segurar)
			VIM:SendKeyEvent(false, kc, false, game)
		end)
		return "tecla " .. string.upper(tecla)
	end
	return "nada acionou"
end

-- ENSINAR BOTAO: o proximo toque num botao do jogo vira o botao escolhido
local function ensinar(chave, rotulo)
	ST.ensinando = {chave = chave, rotulo = rotulo}
	notificar("Ensinar botao", "Toque agora no botao " .. rotulo .. " do jogo")
end
conectar(UIS.InputBegan, function(i)
	if not ST.ensinando then return end
	if i.UserInputType ~= Enum.UserInputType.Touch and i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
	local pg = lp:FindFirstChild("PlayerGui")
	if not pg then return end
	local inset = GuiService:GetGuiInset()
	for _, off in ipairs({Vector2.new(0, 0), inset}) do
		for _, o in ipairs(pg:GetGuiObjectsAtPosition(i.Position.X + off.X, i.Position.Y + off.Y)) do
			local sg = o:FindFirstAncestorOfClass("ScreenGui")
			if sg and not string.find(string.lower(sg.Name), "rayfield", 1, true) then
				local b = o:IsA("GuiButton") and o or o:FindFirstAncestorWhichIsA("GuiButton") or o
				BTN[ST.ensinando.chave] = b
				notificar("Botao salvo", ST.ensinando.rotulo .. " = " .. b.Name)
				ST.ensinando = nil
				return
			end
		end
	end
end)

----------------------------------------------------------------
-- deteccao do golpe do killer (animacao e atributo)
----------------------------------------------------------------
local MON = {}
local LEARN, IGN_ID, MISS = {}, {}, {}
local function idDe(tr)
	return tr.Animation and string.match(tostring(tr.Animation.AnimationId or ""), "%d+")
end
local PALAVRAS = parse("attack,slash,swing,punch,strike,stab,claw,bite,lunge,smack,hit,m1,combo,golpe,soco,kick")
local IGNORAR = parse("idle,walk,run,sprint,jump,fall,climb,swim,emote,spawn,death,stun,stagger,react")
local ATKW = {"attack", "swing", "slash", "punch", "strike", "stab", "claw", "bite", "lunge", "smack", "m1"}
local STUNW = {"stun", "stagger", "parried", "dizzy"}

local function ehTrackAtaque(tr)
	local n = string.lower(tr.Name .. " " .. (tr.Animation and tr.Animation.Name or ""))
	local id = idDe(tr)
	if id and IGN_ID[id] then return false end
	if id and LEARN[id] and not contem(n, IGN_USER) then return true end
	if contem(n, IGNORAR) or contem(n, IGN_FIXO) or contem(n, IGN_USER) then return false end
	if contem(n, PALAVRAS) then return true end
	if S.fallback then
		local h = not tr.Looped and tr.Length > 0.2 and tr.Length < 3
		return h, h -- h = achei por palpite (treino)
	end
	return false
end

local function animatorDe(m)
	local hum = m:FindFirstChildOfClass("Humanoid")
	return (hum and hum:FindFirstChildOfClass("Animator")) or m:FindFirstChildWhichIsA("Animator", true)
end

local ultimoSens = 0
conectar(RunService.Heartbeat, function()
	pcall(function()
		local agora = os.clock()
		local sens = agora - ultimoSens >= 0.05
		if sens then ultimoSens = agora end
		local vivos = {}
		for _, m in ipairs(killers()) do
			vivos[m] = true
			local st = MON[m]
			if not st then
				st = {desde = agora, tracks = setmetatable({}, {__mode = "k"})}
				MON[m] = st
			end
			local an = animatorDe(m)
			if an then
				local ok, tracks = pcall(function() return an:GetPlayingAnimationTracks() end)
				if ok then
					for _, tr in ipairs(tracks) do
						local t = tr.TimePosition
						local reg = st.tracks[tr]
						local novo = false
						if not reg then
							st.tracks[tr] = {ultimo = t}
							novo = t <= math.max(0.8, tr.Length * 0.7)
						else
							if t < reg.ultimo - 0.05 then novo = true end
							reg.ultimo = t
						end
						if novo then
							local nome = string.lower(tr.Name .. " " .. (tr.Animation and tr.Animation.Name or ""))
							local kn = string.lower(m.Name)
							local codename = S.jogo == "Codename Redux"
							ST.ultimaAnim = tr.Name .. " (" .. m.Name .. ")"
							st.lastId, st.lastT = idDe(tr), agora
							st.lastIgn = contem(nome, IGNORAR) or contem(nome, IGN_FIXO) or contem(nome, IGN_USER) or contem(nome, MASSW)
							if contem(string.lower(tr.Name), STUNW) then st.stunT, st.stunUsado = agora, false end
							if contem(nome, MASSW) then
								-- Mass Infection do 1x1x1x1: so no Codename (no Forsaken nao bloqueia)
								if codename and S.mass and string.find(kn, "1x", 1, true) then
									task.delay(S.mass_delay, function()
										if MON[m] == st then st.animT = os.clock(); st.largoT = os.clock() end
									end)
								end
							elseif codename and S.cool and (string.find(kn, "c00l", 1, true) or string.find(kn, "cool", 1, true)) and contem(nome, COOLW) then
								st.animT, st.largoT = agora, agora -- speed/dash do c00lkidd (so Codename)
							else
								local atk, heur = ehTrackAtaque(tr)
								if atk then
									st.animT = agora
									st.trigId, st.trigT, st.trigHeur = idDe(tr), agora, heur
								end
							end
						end
					end
				end
			end
			if sens then
				local atkAttr, stunAttr = false, false
				local hum = m:FindFirstChildOfClass("Humanoid")
				local r = m:FindFirstChild("HumanoidRootPart")
				for _, o in ipairs({m, hum, r}) do
					if o then
						for k, v in pairs(o:GetAttributes()) do
							if v == true then
								local kn = string.lower(k)
								if contem(kn, ATKW) then atkAttr = true end
								if contem(kn, STUNW) then stunAttr = true end
							end
						end
					end
				end
				if atkAttr and not st.attrPrev then st.attrT = agora end
				st.attrPrev = atkAttr
				if stunAttr and not st.stunPrev then st.stunT, st.stunUsado = agora, false end
				st.stunPrev = stunAttr
			end
		end
		for m in pairs(MON) do
			if not vivos[m] then MON[m] = nil end
		end
	end)
end)

----------------------------------------------------------------
-- zonas: Hitbox Drag, diamante, retangulo (Guest 1337 ou Killer) e Visual Check
----------------------------------------------------------------
local function dentroDrag(r, myr)
	local pos = r.Position
	if S.drag then
		local v = r.AssemblyLinearVelocity
		pos = pos + Vector3.new(v.X, 0, v.Z) * (S.drag_speed / 100)
	end
	local lim = S.drag and S.drag_range or 18
	return (pos - myr.Position).Magnitude <= lim
end

local function dentroDiamante(r, myr)
	local rel = myr.CFrame:PointToObjectSpace(r.Position)
	return math.abs(rel.X) + math.abs(rel.Z) <= S.diamante_raio and math.abs(rel.Y) <= 8
end

-- retangulo: rect_alvo = "Guest 1337" (na sua frente) ou "Killer" (na frente do killer)
local function retanguloCF(myr, kr)
	local m = S.rect_mult
	local dist, w, h, l = S.rect_dist * m, S.rect_w * m, S.rect_h * m, S.rect_l * m
	local base = (S.rect_alvo == "Killer" and kr) and kr.CFrame or myr.CFrame
	return base * CFrame.new(0, 0, -(dist + l / 2)), Vector3.new(w, h, l)
end

local function dentroRetangulo(r, myr)
	local cf, tam = retanguloCF(myr, r)
	-- Guest 1337: testa o killer dentro do retangulo; Killer: testa VOCE dentro do retangulo dele
	local alvo = (S.rect_alvo == "Killer") and myr.Position or r.Position
	local rel = cf:PointToObjectSpace(alvo)
	return math.abs(rel.X) <= tam.X / 2 and math.abs(rel.Y) <= tam.Y / 2 + 2 and math.abs(rel.Z) <= tam.Z / 2
end

local function killerOlhando(r, myr)
	local off = myr.Position - r.Position
	if off.Magnitude < 0.01 then return true end
	local minDot = 1 - (11 - S.vc_cone) * 0.06
	return r.CFrame.LookVector:Dot(off.Unit) >= minDot
end

----------------------------------------------------------------
-- HDT
----------------------------------------------------------------
local function hdtGolpe(m)
	if not S.hdt or ST.hdtOcupado then return end
	ST.hdtOcupado = true
	task.spawn(function()
		pcall(function()
			task.wait(S.hdt_delay)
			local t0 = os.clock()
			while os.clock() - t0 < S.hdt_dur do
				local myr = minhaRaiz()
				local kr = m and m:FindFirstChild("HumanoidRootPart")
				if not myr or not kr then break end
				local off = kr.Position - myr.Position
				local plano = Vector3.new(off.X, 0, off.Z)
				local d = plano.Magnitude
				if d > 3 then
					local dt = RunService.Heartbeat:Wait()
					local passo = math.min(S.hdt_speed * dt, d - 3)
					local novaPos = myr.Position + plano.Unit * passo
					myr.CFrame = CFrame.lookAt(novaPos, Vector3.new(kr.Position.X, novaPos.Y, kr.Position.Z))
					myr.AssemblyLinearVelocity = Vector3.zero
				else
					RunService.Heartbeat:Wait()
				end
			end
		end)
		ST.hdtOcupado = false
	end)
end

----------------------------------------------------------------
-- Auto Punch & Aim
----------------------------------------------------------------
local aimModelo, aimInicio, aimAte = nil, 0, 0

local function abrirAim(m)
	if not S.aimp then return end
	aimModelo = m
	aimInicio = os.clock() + S.aim_delay
	aimAte = aimInicio + S.aim_dur
end

RunService:BindToRenderStep("AB4Aim", Enum.RenderPriority.Camera.Value + 1, function()
	local agora = os.clock()
	if agora < aimInicio or agora >= aimAte or not aimModelo then return end
	if S.shift_para and UIS:IsKeyDown(Enum.KeyCode.LeftShift) then return end
	local r = aimModelo:FindFirstChild("HumanoidRootPart")
	local cam = workspace.CurrentCamera
	if not r or not cam then return end
	local pos = r.Position + r.AssemblyLinearVelocity * (S.aim_pred / 40)
	if S.cam_lock then
		cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(cam.CFrame.Position, pos), 0.85)
	end
	if S.char_lock then
		local myr = minhaRaiz()
		if myr then
			local plano = Vector3.new(pos.X, myr.Position.Y, pos.Z)
			if (plano - myr.Position).Magnitude > 0.5 then
				myr.CFrame = myr.CFrame:Lerp(CFrame.lookAt(myr.Position, plano), 0.85)
			end
		end
	end
end)

local function onPunch(m)
	if not m then return end
	abrirAim(m)
	hdtGolpe(m)
end

conectar(UIS.InputBegan, function(i, gp)
	if gp or i.UserInputType ~= Enum.UserInputType.Keyboard then return end
	if i.KeyCode.Name == string.upper(S.pu_key) then onPunch((killerMaisPerto(S.aim_min))) end
end)
local botaoPunchLigado
task.spawn(function()
	while A.vivo do
		task.wait(2)
		local b = acharBotao("pu")
		if b and b ~= botaoPunchLigado then
			botaoPunchLigado = b
			conectar(b.InputBegan, function(i)
				if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
					onPunch((killerMaisPerto(S.aim_min)))
				end
			end)
		end
	end
end)

local function socar(m, motivo, forcar)
	if not S.ap and not forcar then return end
	local myr = minhaRaiz()
	local kr = m:FindFirstChild("HumanoidRootPart")
	if not myr or not kr then return end
	if (kr.Position - myr.Position).Magnitude > S.aim_min then return end
	if os.clock() - ST.ultimoPunch < 0.3 then return end
	if not forcar and pronto("pu") == false then return end
	ST.ultimoPunch = os.clock()
	onPunch(m)
	ST.msg = "PUNCH (" .. motivo .. ") via " .. tostring(apertar("pu"))
end

local ultimoAP = 0
conectar(RunService.Heartbeat, function()
	if not S.ap then return end
	local agora = os.clock()
	if agora - ultimoAP < 0.1 then return end
	ultimoAP = agora
	for m, st in pairs(MON) do
		if st.stunT and agora - st.stunT < 2.5 and not st.stunUsado then
			local kr = m:FindFirstChild("HumanoidRootPart")
			local myr = minhaRaiz()
			if kr and myr and (kr.Position - myr.Position).Magnitude <= S.aim_min then
				st.stunUsado = true
				task.spawn(socar, m, "killer stunado")
			end
		end
	end
	if S.ap_prox then
		local m = killerMaisPerto(S.aim_min)
		if m and agora - ST.ultimoPunch > 1.5 then task.spawn(socar, m, "perto") end
	end
end)

----------------------------------------------------------------
-- AUTO BLOCK (decide quando bloquear)
----------------------------------------------------------------
-- aprende o ID da animacao quando eu levo dano logo depois dela comecar
local vidaAnt
conectar(RunService.Heartbeat, function()
	local c = lp.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if not h then vidaAnt = nil return end
	local v = h.Health
	if vidaAnt and v < vidaAnt - 1 and S.aprender then
		local agora, myr = os.clock(), minhaRaiz()
		for m, st in pairs(MON) do
			local r = m:FindFirstChild("HumanoidRootPart")
			if myr and r and st.lastId and not st.lastIgn and agora - st.lastT < 0.8
				and (r.Position - myr.Position).Magnitude <= 22 and not LEARN[st.lastId] then
				LEARN[st.lastId] = true
				notificar("Golpe aprendido", "anim " .. tostring(st.lastId))
			end
		end
	end
	vidaAnt = v
end)

local function ping()
	local ok, v = pcall(function()
		return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue() / 1000
	end)
	return (ok and v) or 0
end

-- Painel de efeitos do jogo (Speed I, Strength I, Resistance V ... com timer 00:01)
local painelEfeitos
local function acharPainel()
	if painelEfeitos and painelEfeitos.Parent then return painelEfeitos end
	painelEfeitos = nil
	local pg = lp:FindFirstChild("PlayerGui")
	if not pg then return nil end
	for _, o in ipairs(pg:GetDescendants()) do
		if o:IsA("TextLabel") and string.match(o.Text or "", "^[%a\128-\255]+%s+[IVX]+$") then
			painelEfeitos = o:FindFirstAncestorOfClass("ScreenGui")
			if painelEfeitos then return painelEfeitos end
		end
	end
	return nil
end

-- nil = painel nao achado | true/false = efeito ativo ou nao | 2o valor = segundos no timer
local function lerEfeito(nome)
	local pn = acharPainel()
	if not pn then return nil end
	for _, o in ipairs(pn:GetDescendants()) do
		if o:IsA("TextLabel") and o.Visible and string.find(string.lower(o.Text or ""), nome, 1, true) then
			local t
			if o.Parent then
				for _, d in ipairs(o.Parent:GetDescendants()) do
					if d:IsA("TextLabel") then
						local mm, ss = string.match(d.Text or "", "^%s*(%d+):(%d+)%s*$")
						if mm then t = tonumber(mm) * 60 + tonumber(ss) break end
					end
				end
			end
			return true, t
		end
	end
	return false
end

-- plano B (sem painel): lentidao do block some antes do fim
local function blockAcertouWS(ws0)
	local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
	if not hum then return nil end
	local t0, lento = os.clock(), false
	while os.clock() - t0 < S.block_janela do
		local ws = hum.WalkSpeed
		if not lento then
			if ws < ws0 * 0.85 then lento = true
			elseif os.clock() - t0 > 0.35 then return nil end
		elseif ws >= ws0 * 0.95 then
			return true, os.clock() - t0
		end
		RunService.Heartbeat:Wait()
	end
	return false
end

-- true = block acertou (Resistance V sumiu antes do tempo), false = expirou, nil = nao deu pra ler
local function blockAcertou(ws0)
	if lerEfeito("resist") == nil then return blockAcertouWS(ws0) end
	local t0, tAp, T0 = os.clock(), nil, 1
	while os.clock() - t0 < 2.2 do
		local on, t = lerEfeito("resist")
		if on then
			if not tAp then tAp, T0 = os.clock(), math.max(t or 1, 1) end
		elseif tAp then
			local dur = os.clock() - tAp
			if dur < T0 - S.block_margem then return true, dur end
			return false, dur
		elseif os.clock() - t0 > 0.6 then
			return nil
		end
		RunService.Heartbeat:Wait()
	end
	return false
end

local function bloquear(m, modo)
	if ST.busy then return end
	if pronto("m_" .. modo) == false then return end
	ST.busy = true
	local st = MON[m]
	local gid = (st and st.trigId and st.trigT and os.clock() - st.trigT < 0.8) and st.trigId or nil
	local heur = gid and st.trigHeur
	ST.ultimoGatilho = gid
	task.spawn(function()
		local espera = S.ab_delay - (S.ping_comp and ping() or 0)
		if espera > 0 then task.wait(espera) end
		local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
		local ws0 = hum and hum.WalkSpeed or 16
		ST.msg = "BLOCK " .. modo .. " via " .. tostring(apertar("m_" .. modo))
		ST.flash = os.clock()
		if S.react or S.aprender then
			local ok, t = blockAcertou(ws0)
			if ok == true then
				-- aprendeu sem tomar dano: esse golpe e de verdade
				if gid then LEARN[gid] = true; MISS[gid] = nil end
				ST.msg = "BLOCK CERTO (" .. string.format("%.2f", t) .. "s)"
				if S.react and modo == "Guest 1337" then
					ST.msg = ST.msg .. " -> PARRY"
					socar(m, "parry", true)
				end
			elseif ok == nil then
				if S.react and modo == "Guest 1337" then
					task.wait(S.react_delay)
					socar(m, "reacao do block", true)
				end
			else
				ST.msg = "BLOCK expirou sem acertar"
				-- palpite que falhou 3x sem nunca acertar = nao e golpe, para de bloquear nele
				if gid and heur and not LEARN[gid] then
					MISS[gid] = (MISS[gid] or 0) + 1
					if MISS[gid] >= 3 then
						IGN_ID[gid] = true
						notificar("Ignorado", "anim " .. gid .. " nao era golpe")
					end
				end
			end
		end
		task.wait(0.15)
		ST.busy = false
	end)
end

conectar(RunService.Heartbeat, function()
	if ST.busy then return end
	local myr = minhaRaiz()
	if not myr then return end
	local agora = os.clock()
	if agora - ST.spawn < 2 then return end
	for m, st in pairs(MON) do
		local r = m:FindFirstChild("HumanoidRootPart")
		if r then
			local ok = true
			if S.vc then
				local d = (r.Position - myr.Position).Magnitude
				ok = d <= S.vc_dist and (not S.vc_facing or killerOlhando(r, myr))
			end
			if ok then
				local anim = st.animT and agora - st.animT < 0.25 and st.animUsado ~= st.animT
				local attr = st.attrT and agora - st.attrT < 0.25 and st.attrUsado ~= st.attrT
				local perto = dentroDrag(r, myr) or (st.largoT and agora - st.largoT < 1.5 and (r.Position - myr.Position).Magnitude <= 70)
				local modo
				if S.ab and anim and perto then modo = S.alt_modo
				elseif S.alt and attr and perto then modo = S.alt_modo
				elseif S.custom and (anim or attr) and dentroDiamante(r, myr) then modo = S.custom_modo
				elseif S.rect and (anim or attr) and dentroRetangulo(r, myr) then modo = S.rect_modo end
				if modo then
					st.animUsado, st.attrUsado = st.animT, st.attrT
					bloquear(m, modo)
					return
				end
			end
		end
	end
end)

----------------------------------------------------------------
-- visuais: retangulo (Guest 1337 ou Killer), diamante e linha do Visual Check
----------------------------------------------------------------
local function parteVisual(nome, ligado, cf, tam, cor, borda)
	local p = A.pasta:FindFirstChild(nome)
	if not ligado or not cf then
		if p then p:Destroy() end
		return
	end
	if not p then
		p = Instance.new("Part")
		p.Name = nome
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Material = Enum.Material.Neon
		p.Transparency = 0.7
		p.Parent = A.pasta
		local sb = Instance.new("SelectionBox")
		sb.Adornee = p
		sb.Color3 = Color3.new(1, 1, 1)
		sb.Parent = p
	end
	p.Size, p.CFrame, p.Color = tam, cf, cor
	local sb = p:FindFirstChildOfClass("SelectionBox")
	if sb then sb.LineThickness = borda or 0.05 end
end

conectar(RunService.RenderStepped, function()
	pcall(function()
		local myr = minhaRaiz()
		if not myr then
			parteVisual("Rect", false)
			parteVisual("Diamante", false)
			parteVisual("VCLinha", false)
			return
		end
		local k = killerMaisPerto(S.npc_dist)
		local kr = k and k:FindFirstChild("HumanoidRootPart")
		local flash = os.clock() - ST.flash < S.rect_flash
		local cor = flash and Color3.fromRGB(60, 255, 90) or Color3.fromRGB(255, 50, 50)

		-- retangulo
		if S.rect_show and (S.rect_alvo ~= "Killer" or kr) then
			local cf, tam = retanguloCF(myr, kr)
			parteVisual("Rect", true, cf, tam, cor, S.rect_borda)
		else
			parteVisual("Rect", false)
		end

		-- diamante (em voce)
		if S.diamante then
			local lado = S.diamante_raio * 1.4142
			parteVisual("Diamante", true, myr.CFrame * CFrame.new(0, -2.9, 0) * CFrame.Angles(0, math.rad(45), 0), Vector3.new(lado, 0.2, lado), cor, 0.1)
		else
			parteVisual("Diamante", false)
		end

		-- linha do Visual Check (do killer ate voce)
		if S.vc and kr then
			local d = (kr.Position - myr.Position).Magnitude
			local meio = (kr.Position + myr.Position) / 2
			local larg = 0.2 * S.vc_larg
			parteVisual("VCLinha", true, CFrame.lookAt(meio, myr.Position), Vector3.new(larg, larg, d), Color3.fromRGB(255, 220, 40), 0.02)
		else
			parteVisual("VCLinha", false)
		end
	end)
end)

----------------------------------------------------------------
-- ESP
----------------------------------------------------------------
local function progressoGerador(g)
	local v = g:FindFirstChild("Progress", true)
	if v and (v:IsA("NumberValue") or v:IsA("IntValue")) then return v.Value end
	local a = g:GetAttribute("Progress")
	return type(a) == "number" and a or nil
end

local espHL = {}
local ITEMS = {}

local function marcar(obj, cor, vivos)
	if not obj or not obj.Parent then return end
	local h = obj:FindFirstChild("AB4ESP")
	if not h then
		h = Instance.new("Highlight")
		h.Name = "AB4ESP"
		h.FillTransparency = 0.6
		h.Parent = obj
	end
	h.FillColor, h.OutlineColor = cor, cor
	vivos[h] = true
end

-- Itens (Medkit, Spray): etiqueta com nome e distancia (Highlight so renderiza ~31 por vez)
local function adorneeDe(o)
	if o:IsA("BasePart") then return o end
	if o:IsA("Tool") then return o:FindFirstChild("Handle") or o:FindFirstChildWhichIsA("BasePart", true) end
	if o:IsA("Model") then return o.PrimaryPart or o:FindFirstChildWhichIsA("BasePart", true) end
end

local function tipoItem(o)
	if not (o:IsA("Model") or o:IsA("BasePart") or o:IsA("Tool")) then return nil end
	local n = string.lower(o.Name)
	local rot, cor
	if S.esp_med and string.find(n, "medkit", 1, true) then
		rot, cor = "Medkit", Color3.fromRGB(80, 255, 120)
	elseif S.esp_spray and (string.find(n, "spray", 1, true) or string.find(n, "graffiti", 1, true)) then
		rot, cor = "Spray", Color3.fromRGB(255, 80, 200)
	elseif S.esp_gear and (string.find(n, "gear", 1, true) or string.find(n, "engrenagem", 1, true)) then
		rot, cor = "Gear", Color3.fromRGB(255, 200, 60)
	elseif S.esp_candy and (string.find(n, "candy", 1, true) or string.find(n, "candies", 1, true) or string.find(n, "doce", 1, true)) then
		rot, cor = "Candy", Color3.fromRGB(255, 140, 40)
	elseif S.esp_gen and o:IsA("Model") and n == "generator" then
		rot, cor = "Gerador", Color3.fromRGB(255, 255, 80)
	end
	if not rot then return nil end
	if o:IsA("BasePart") and o.Parent then
		local pn = string.lower(o.Parent.Name)
		if string.find(pn, string.lower(rot), 1, true) then return nil end
	end
	if o:FindFirstAncestorOfClass("Backpack") then return nil end
	local c = o:FindFirstAncestorOfClass("Model")
	while c do
		if Players:GetPlayerFromCharacter(c) then return nil end
		c = c:FindFirstAncestorOfClass("Model")
	end
	return rot, cor
end

local function registrarItem(o)
	if ITEMS[o] then return end
	local rot, cor = tipoItem(o)
	if not rot then return end
	local alvo = adorneeDe(o)
	if not alvo then return end
	local bb = Instance.new("BillboardGui")
	bb.Name = "AB4ESP"
	bb.Adornee = alvo
	bb.AlwaysOnTop = true
	bb.Size = UDim2.fromOffset(120, 24)
	bb.StudsOffset = Vector3.new(0, 2, 0)
	bb.Parent = alvo
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = rot
	t.TextColor3 = cor
	t.Font = Enum.Font.GothamBold
	t.TextSize = 15
	t.TextStrokeTransparency = 0
	t.Parent = bb
	ITEMS[o] = {bb = bb, t = t, rot = rot, alvo = alvo}
end

conectar(workspace.DescendantAdded, function(o)
	if S.esp_med or S.esp_spray or S.esp_gear or S.esp_candy or S.esp_gen then
		task.delay(0.4, function() pcall(registrarItem, o) end)
	end
end)

local function escanearItens()
	for i, o in ipairs(workspace:GetDescendants()) do
		if i % 2500 == 0 then task.wait() end
		pcall(registrarItem, o)
	end
end

task.spawn(function()
	local ciclo, antes = 0, false
	while A.vivo do
		task.wait(0.5)
		pcall(function()
			ciclo += 1
			local ligado = S.esp_med or S.esp_spray or S.esp_gear or S.esp_candy or S.esp_gen
			if ligado and (not antes or ciclo % 10 == 0) then escanearItens() end
			antes = ligado
			local myr = minhaRaiz()
			for o, d in pairs(ITEMS) do
				local ok = ligado and o.Parent and d.alvo.Parent and tipoItem(o)
				if not ok then
					pcall(function() d.bb:Destroy() end)
					ITEMS[o] = nil
				elseif myr then
					local extra = ""
					if d.rot == "Gerador" then
						local pg = progressoGerador(o)
						if pg then extra = " " .. math.floor(pg) .. "%" end
					end
					d.t.Text = d.rot .. extra .. " [" .. math.floor((d.alvo.Position - myr.Position).Magnitude) .. "m]"
				end
			end
			-- killers e survivors (Highlight)
			local vivos, ks = {}, {}
			for _, m in ipairs(killers()) do
				ks[m] = true
				if S.esp_k then marcar(m, Color3.fromRGB(255, 40, 40), vivos) end
			end
			if S.esp_s then
				for _, p in ipairs(Players:GetPlayers()) do
					if p ~= lp and p.Character and not ks[p.Character] then
						marcar(p.Character, Color3.fromRGB(60, 255, 90), vivos)
					end
				end
			end
			for h in pairs(espHL) do
				if not vivos[h] then pcall(function() h:Destroy() end) espHL[h] = nil end
			end
			for h in pairs(vivos) do espHL[h] = true end
		end)
	end
end)

----------------------------------------------------------------
-- Stamina: usa o modulo Sprinting do Forsaken (ReplicatedStorage.Systems.Character.Game.Sprinting)
----------------------------------------------------------------
local sprintMod
task.spawn(function()
	while A.vivo do
		task.wait(0.1)
		pcall(function()
			if not sprintMod then
				sprintMod = require(game:GetService("ReplicatedStorage").Systems.Character.Game.Sprinting)
			end
		end)
		if sprintMod then
			pcall(function()
				local mx = sprintMod.MaxStamina or 100
				if not S.st then
					if sprintMod.StaminaLossDisabled then sprintMod.StaminaLossDisabled = false end
				elseif S.st_modo == "INFINITA" then
					sprintMod.StaminaLossDisabled = true
					if (sprintMod.Stamina or mx) < mx then
						sprintMod.Stamina = mx
						if sprintMod.StaminaChanged then sprintMod.StaminaChanged:Fire() end
					end
				else
					sprintMod.StaminaLossDisabled = false
					if (sprintMod.Stamina or mx) < mx * 0.3 then
						sprintMod.Stamina = mx
						if sprintMod.StaminaChanged then sprintMod.StaminaChanged:Fire() end
					end
				end
			end)
		elseif S.st then
			-- plano B (Codename ou jogo diferente): procura valores/atributos de stamina no personagem
			pcall(function()
				local c = lp.Character
				if not c then return end
				for _, root in ipairs({c, lp}) do
					local mx = root:GetAttribute("MaxStamina") or root:GetAttribute("StaminaMax") or 100
					for k, v in pairs(root:GetAttributes()) do
						local kn = string.lower(k)
						if type(v) == "number" and string.find(kn, "stamina", 1, true) and not string.find(kn, "max", 1, true) then
							if S.st_modo == "INFINITA" or v < mx * 0.3 then root:SetAttribute(k, mx) end
						end
					end
				end
				for _, o in ipairs(c:GetDescendants()) do
					if o:IsA("NumberValue") and string.find(string.lower(o.Name), "stamina", 1, true) and not string.find(string.lower(o.Name), "max", 1, true) then
						local mxv = c:FindFirstChild("MaxStamina", true)
						local mx = (mxv and mxv.Value) or 100
						if S.st_modo == "INFINITA" or o.Value < mx * 0.3 then o.Value = mx end
					end
				end
			end)
		end
	end
end)

----------------------------------------------------------------
-- KILLER AIMBOT: mira a camera (e/ou o personagem) no killer mais perto
----------------------------------------------------------------
local tgK, textoTag, caixaK
local function atualizarBotao()
	if not caixaK then return end
	textoTag.Text = (S.kaim and "ON" or "OFF") .. "★"
	caixaK.BackgroundColor3 = S.kaim and Color3.fromRGB(190, 255, 200) or Color3.new(1, 1, 1)
end

local function alternarKaim()
	S.kaim = not S.kaim
	atualizarBotao()
	if tgK then pcall(function() tgK:Set(S.kaim) end) end
end

local rayP = RaycastParams.new()
rayP.FilterType = Enum.RaycastFilterType.Exclude

RunService:BindToRenderStep("AB4Kaim", Enum.RenderPriority.Camera.Value + 2, function()
	if not S.kaim then return end
	if S.shift_para and UIS:IsKeyDown(Enum.KeyCode.LeftShift) then return end
	local cam = workspace.CurrentCamera
	local myr = minhaRaiz()
	if not cam or not myr then return end
	local m = killerMaisPerto(S.kaim_range)
	if not m then return end
	local p = m:FindFirstChild(S.kaim_part) or m:FindFirstChild("HumanoidRootPart")
	if not p then return end
	local pos = p.Position + p.AssemblyLinearVelocity * (S.kaim_pred / 40)
	if S.kaim_wall then
		rayP.FilterDescendantsInstances = {lp.Character, m}
		if workspace:Raycast(cam.CFrame.Position, pos - cam.CFrame.Position, rayP) then return end
	end
	if S.kaim_cam then
		cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(cam.CFrame.Position, pos), S.kaim_suave)
	end
	if S.kaim_char then
		local plano = Vector3.new(pos.X, myr.Position.Y, pos.Z)
		if (plano - myr.Position).Magnitude > 0.5 then
			myr.CFrame = myr.CFrame:Lerp(CFrame.lookAt(myr.Position, plano), S.kaim_suave)
		end
	end
end)

-- botao flutuante "killer ON/OFF" (toque = liga/desliga, arrastar = muda de lugar)
task.spawn(function()
	local gui = Instance.new("ScreenGui")
	gui.Name = "AB4Botao"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 50
	local ok = pcall(function()
		gui.Parent = (type(gethui) == "function" and gethui()) or game:GetService("CoreGui")
	end)
	if not ok or not gui.Parent then gui.Parent = lp:WaitForChild("PlayerGui") end
	gui.Enabled = S.kaim_btn
	A.gui = gui

	local function borda(o, esp)
		local st = Instance.new("UIStroke")
		st.Thickness = esp or 2.5
		st.Color = Color3.new(0, 0, 0)
		st.Parent = o
	end
	local function orelha(x)
		local o = Instance.new("Frame")
		o.Size = UDim2.fromOffset(20, 20)
		o.Position = UDim2.new(0, x, 0, -9)
		o.Rotation = 45
		o.BackgroundColor3 = Color3.new(1, 1, 1)
		o.BorderSizePixel = 0
		o.ZIndex = 1
		borda(o, 2)
		o.Parent = gui
		return o
	end

	caixaK = Instance.new("Frame")
	caixaK.Size = UDim2.fromOffset(120, 40)
	caixaK.Position = UDim2.new(0.04, 0, 0.35, 0)
	caixaK.BorderSizePixel = 0
	caixaK.ZIndex = 3
	borda(caixaK)
	caixaK.Parent = gui

	for _, x in ipairs({14, 86}) do
		local o = orelha(0)
		o.Parent = caixaK
		o.Position = UDim2.new(0, x, 0, -10)
		o.ZIndex = 2
	end

	local nome = Instance.new("TextLabel")
	nome.Size = UDim2.fromScale(1, 1)
	nome.BackgroundTransparency = 1
	nome.Text = "killer"
	nome.TextColor3 = Color3.new(0, 0, 0)
	nome.Font = Enum.Font.ComicNeue
	nome.TextSize = 26
	nome.ZIndex = 4
	nome.Parent = caixaK

	local tag = Instance.new("Frame")
	tag.Size = UDim2.fromOffset(58, 22)
	tag.Position = UDim2.new(1, -66, 1, -2)
	tag.BackgroundColor3 = Color3.new(1, 1, 1)
	tag.BorderSizePixel = 0
	tag.ZIndex = 3
	borda(tag, 2)
	tag.Parent = caixaK

	textoTag = Instance.new("TextLabel")
	textoTag.Size = UDim2.fromScale(1, 1)
	textoTag.BackgroundTransparency = 1
	textoTag.TextColor3 = Color3.new(0, 0, 0)
	textoTag.Font = Enum.Font.ComicNeue
	textoTag.TextSize = 20
	textoTag.ZIndex = 4
	textoTag.Parent = tag

	atualizarBotao()

	local arrastando, ini, posIni, moveu = false, nil, nil, false
	conectar(caixaK.InputBegan, function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			arrastando, ini, posIni, moveu = true, i.Position, caixaK.Position, false
			local c
			c = i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then
					arrastando = false
					if not moveu then alternarKaim() end
					c:Disconnect()
				end
			end)
		end
	end)
	conectar(UIS.InputChanged, function(i)
		if arrastando and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseMovement) then
			local d = i.Position - ini
			if d.Magnitude > 8 then moveu = true end
			if moveu then
				caixaK.Position = UDim2.new(posIni.X.Scale, posIni.X.Offset + d.X, posIni.Y.Scale, posIni.Y.Offset + d.Y)
			end
		end
	end)
end)

----------------------------------------------------------------
-- AZURE ENTANGLE AIM: mira no sobrevivente mais perto da mira enquanto voce carrega/solta o Entangle
----------------------------------------------------------------
local EA = {seg = false, ate = 0, alvo = nil, t = 0}
local pingC, pingT = 0, 0

local function inimigosEntangle()
	local ks = {}
	if not S.todos then
		for _, m in ipairs(killers()) do ks[m] = true end
	end
	local lista = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local c = p.Character
		if p ~= lp and c and not ks[c] then lista[#lista + 1] = c end
	end
	if S.eaim_npc then
		for m in pairs(NPCSET) do
			if m.Parent and m ~= lp.Character and not Players:GetPlayerFromCharacter(m) and not ks[m]
				and not contem(string.lower(m.Name), IGN_FIXO) then
				lista[#lista + 1] = m
			end
		end
	end
	return lista
end

local function escolherAlvo()
	local cam, myr = workspace.CurrentCamera, minhaRaiz()
	if not cam or not myr then return nil end
	local minDot = math.cos(math.rad(S.eaim_fov))
	local melhor, bd
	for _, c in ipairs(inimigosEntangle()) do
		local h, r = c:FindFirstChildOfClass("Humanoid"), c:FindFirstChild("HumanoidRootPart")
		if h and h.Health > 0 and r then
			local off = r.Position - cam.CFrame.Position
			local d = (r.Position - myr.Position).Magnitude
			if d <= S.eaim_range and off.Magnitude > 0.1 then
				local dot = cam.CFrame.LookVector:Dot(off.Unit)
				if dot >= minDot and (not bd or dot > bd) then melhor, bd = c, dot end
			end
		end
	end
	return melhor
end

RunService:BindToRenderStep("AB4Eaim", Enum.RenderPriority.Camera.Value + 3, function()
	if not S.eaim then return end
	local agora = os.clock()
	local ativo = S.eaim_quando == "Sempre" or EA.seg or agora < EA.ate
	if not ativo then EA.alvo = nil return end
	local cam, myr = workspace.CurrentCamera, minhaRaiz()
	if not cam or not myr then return end
	local h = EA.alvo and EA.alvo:FindFirstChildOfClass("Humanoid")
	if not EA.alvo or not EA.alvo.Parent or not h or h.Health <= 0
		or (S.eaim_quando == "Sempre" and agora - EA.t > 0.5) then
		EA.alvo, EA.t = escolherAlvo(), agora
	end
	local r = EA.alvo and EA.alvo:FindFirstChild("HumanoidRootPart")
	if not r then return end
	if agora - pingT > 0.5 then pingC, pingT = ping(), agora end
	local d = (r.Position - myr.Position).Magnitude
	local v = r.AssemblyLinearVelocity
	local t = d / math.max(S.eaim_vel, 1) + pingC
	local pos = r.Position + Vector3.new(v.X, 0, v.Z) * t
	cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(cam.CFrame.Position, pos), S.eaim_forca)
	if S.eaim_char then
		local plano = Vector3.new(pos.X, myr.Position.Y, pos.Z)
		if (plano - myr.Position).Magnitude > 0.5 then
			myr.CFrame = myr.CFrame:Lerp(CFrame.lookAt(myr.Position, plano), S.eaim_forca)
		end
	end
end)

local function eaimInicio() EA.seg = true; EA.alvo = nil end
local function eaimFim() EA.seg = false; EA.ate = os.clock() + S.eaim_pos end
conectar(UIS.InputBegan, function(i)
	if S.eaim_key ~= "" and i.UserInputType == Enum.UserInputType.Keyboard and i.KeyCode.Name == S.eaim_key then eaimInicio() end
end)
conectar(UIS.InputEnded, function(i)
	if S.eaim_key ~= "" and i.UserInputType == Enum.UserInputType.Keyboard and i.KeyCode.Name == S.eaim_key then eaimFim() end
end)
local botaoEn
task.spawn(function()
	while A.vivo do
		task.wait(2)
		local b = acharBotao("en")
		if b and b ~= botaoEn then
			botaoEn = b
			conectar(b.InputBegan, function(i)
				if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then eaimInicio() end
			end)
			conectar(b.InputEnded, function(i)
				if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then eaimFim() end
			end)
		end
	end
end)

----------------------------------------------------------------
-- AUTO GERADOR: vai ate o gerador mais perto, aperta o prompt e manda o reparo ate completar
----------------------------------------------------------------
local genCache, genT = {}, 0
local function geradores()
	if os.clock() - genT < 3 then return genCache end
	genT = os.clock()
	local m = workspace:FindFirstChild("Map")
	local base = (m and m:FindFirstChild("Ingame")) or workspace
	local l = {}
	for i, o in ipairs(base:GetDescendants()) do
		if i % 4000 == 0 then task.wait() end
		if o:IsA("Model") and string.lower(o.Name) == "generator" then l[#l + 1] = o end
	end
	genCache = l
	return l
end

local function geradorCompleto(g)
	if g:GetAttribute("Completed") == true or g:GetAttribute("Finished") == true then return true end
	local p = progressoGerador(g)
	return p ~= nil and p >= 100
end

local function remoteGerador(g)
	local r = g:FindFirstChild("Remotes")
	local re = r and r:FindFirstChild("RE")
	if re and re:IsA("RemoteEvent") then return re end
	for _, o in ipairs(g:GetDescendants()) do
		if o:IsA("RemoteEvent") then return o end
	end
end

local function irAte(pos)
	local t0 = os.clock()
	while S.gen and os.clock() - t0 < 10 do
		local myr = minhaRaiz()
		if not myr then return false end
		local off = Vector3.new(pos.X - myr.Position.X, 0, pos.Z - myr.Position.Z)
		local d = off.Magnitude
		if d <= 1.5 then return true end
		local dt = RunService.Heartbeat:Wait()
		local np = myr.Position + off.Unit * math.min(S.gen_vel * dt, d)
		myr.CFrame = CFrame.lookAt(np, np + off.Unit)
		myr.AssemblyLinearVelocity = Vector3.zero
	end
	return false
end

local function consertar(g)
	local myr = minhaRaiz()
	if not myr then return end
	local gp = g:GetPivot().Position
	if S.gen_ir ~= "Nao ir (so perto)" then
		local dir = Vector3.new(myr.Position.X - gp.X, 0, myr.Position.Z - gp.Z)
		dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(0, 0, 1)
		local perto = gp + dir * 4
		if S.gen_ir == "Teleportar" then
			myr.CFrame = CFrame.lookAt(Vector3.new(perto.X, myr.Position.Y, perto.Z), Vector3.new(gp.X, myr.Position.Y, gp.Z))
		else
			irAte(perto)
		end
	end
	myr = minhaRaiz()
	if not myr or (Vector3.new(gp.X, myr.Position.Y, gp.Z) - myr.Position).Magnitude > S.gen_alcance then return end
	local prompt = g:FindFirstChildWhichIsA("ProximityPrompt", true)
	if prompt and type(fireproximityprompt) == "function" then pcall(fireproximityprompt, prompt) end
	task.wait(0.4)
	local re = remoteGerador(g)
	local ultimo, tMudou, t0 = progressoGerador(g), os.clock(), os.clock()
	while S.gen and os.clock() - t0 < S.gen_max do
		if geradorCompleto(g) then ST.msg = "AUTO GEN: gerador completo" return end
		if killerMaisPerto(S.gen_fuga) then
			ST.msg = "AUTO GEN: killer perto, pausado"
			task.wait(0.5)
			tMudou = os.clock()
		else
			if re then pcall(function() re:FireServer() end) end
			ST.msg = "AUTO GEN: consertando " .. tostring(progressoGerador(g) and math.floor(progressoGerador(g)) or "?") .. "%"
			task.wait(S.gen_delay)
			local p = progressoGerador(g)
			if p and p ~= ultimo then ultimo, tMudou = p, os.clock() end
			if os.clock() - tMudou > 12 then
				ST.msg = "AUTO GEN: sem progresso (remote/prompt diferente, use o Debug)"
				return
			end
		end
	end
end

local genRodando = false
task.spawn(function()
	while A.vivo do
		task.wait(1)
		if S.gen and not genRodando then
			genRodando = true
			pcall(function()
				local myr = minhaRaiz()
				if not myr then return end
				local lista = {}
				for _, g in ipairs(geradores()) do
					if g.Parent and not geradorCompleto(g) then
						lista[#lista + 1] = {g, (g:GetPivot().Position - myr.Position).Magnitude}
					end
				end
				table.sort(lista, function(a, b) return a[2] < b[2] end)
				for _, it in ipairs(lista) do
					if not S.gen then break end
					consertar(it[1])
				end
			end)
			genRodando = false
		end
	end
end)

----------------------------------------------------------------
-- MENU (Rayfield)
----------------------------------------------------------------
local Win = Rayfield:CreateWindow({
	Name = "Auto Block v13",
	LoadingTitle = "Auto Block v13",
	LoadingSubtitle = "por Pedro Bernardo",
	ConfigurationSaving = {Enabled = false},
	KeySystem = false,
})

local function tg(t, nome, k)
	t:CreateToggle({Name = nome, CurrentValue = S[k], Callback = function(v) S[k] = v end})
end
local function sl(t, nome, k, a, b, inc)
	t:CreateSlider({Name = nome, Range = {a, b}, Increment = inc, CurrentValue = S[k], Callback = function(v) S[k] = v end})
end
local function dd(t, nome, k, ops)
	t:CreateDropdown({Name = nome, Options = ops, CurrentOption = {S[k]}, MultipleOptions = false,
		Callback = function(o) S[k] = type(o) == "table" and o[1] or o end})
end
local function ensinarBtns(t)
	for _, md in ipairs(LISTA_MODOS) do
		t:CreateButton({Name = "Ensinar botao: " .. md, Callback = function() ensinar("m_" .. md, "Block (" .. md .. ")") end})
	end
end

local function aplicarJogo(j, aviso)
	S.jogo = j
	S.todos = (j == "Forsaken Combat")
	if j == "Treinamento" then
		-- no treino o killer e um boneco/NPC: precisa pegar NPCs
		S.npcs, S.npc_dist, S.npc_max = true, 150, 8
		S.alt_modo, S.fallback = "Guest 1337", true
	end
	if j == "Forsaken Combat" then
		-- luta entre jogadores: todo mundo e alvo
		S.npcs, S.fallback = true, true
	end
	if aviso then notificar("Jogo", "Modo: " .. j) end
end

-- Jogo
local ddJogo
local TJ = Win:CreateTab("Jogo")
ddJogo = TJ:CreateDropdown({Name = "Jogo", Options = {"Forsaken", "Codename Redux", "Treinamento", "Forsaken Combat"}, CurrentOption = {S.jogo}, MultipleOptions = false,
	Callback = function(o) aplicarJogo(type(o) == "table" and o[1] or o, true) end})
TJ:CreateSection("Codename Redux (nao funciona no Forsaken)")
tg(TJ, "Bloquear Mass Infection do 1x1x1x1", "mass")
sl(TJ, "Delay do Mass Infection (s)", "mass_delay", 0, 2, 0.05)
tg(TJ, "Bloquear speed/dash do c00lkidd", "cool")
TJ:CreateSection("Block Reaction")
tg(TJ, "Punch logo depois do block (Parry)", "react")
sl(TJ, "Delay da reacao (se nao detectar) (s)", "react_delay", 0, 0.8, 0.02)
sl(TJ, "Janela do block certo (s)", "block_janela", 0.3, 2, 0.05)
tg(TJ, "Compensar ping", "ping_comp")
tg(TJ, "Aprender golpe (block certo ou dano)", "aprender")
sl(TJ, "Margem do block certo (s)", "block_margem", 0.05, 0.9, 0.05)
TJ:CreateButton({Name = "Esquecer golpes aprendidos", Callback = function()
	for k in pairs(LEARN) do LEARN[k] = nil end
	for k in pairs(IGN_ID) do IGN_ID[k] = nil end
	for k in pairs(MISS) do MISS[k] = nil end
	notificar("Golpes", "Lista limpa")
end})
TJ:CreateSection("Deteccao de golpe")
tg(TJ, "Treino: bloquear animacao desconhecida (aprende sem dano)", "fallback")
TJ:CreateButton({Name = "Nao era golpe (ignorar o ultimo que bloqueou)", Callback = function()
	local id = ST.ultimoGatilho
	if id then
		IGN_ID[id] = true
		LEARN[id] = nil
		notificar("Ignorado", "anim " .. id)
	else
		notificar("Ignorar", "Nada pra ignorar ainda")
	end
end})
TJ:CreateInput({Name = "Ignorar animacoes/nomes (virgula)", PlaceholderText = "frog,sapo", RemoveTextAfterFocusLost = false,
	Callback = function(t) S.ignorar = t or ""; IGN_USER = parse(S.ignorar) end})

-- Auto Block
local T1 = Win:CreateTab("Auto Block")
local status = T1:CreateLabel("Status: -")
tg(T1, "Auto Block (animacao)", "ab")
dd(T1, "Block usado", "alt_modo", LISTA_MODOS)
sl(T1, "Delay (s)", "ab_delay", 0, 1, 0.01)
tg(T1, "Hitbox Drag", "drag")
sl(T1, "Drag Range", "drag_range", 5, 60, 1)
sl(T1, "Drag Speed", "drag_speed", 0, 40, 1)
tg(T1, "Pegar NPCs/dummies como killer", "npcs")
sl(T1, "Distancia NPC", "npc_dist", 20, 200, 5)

-- Auto Block Alt
local T2 = Win:CreateTab("Auto Block Alt")
tg(T2, "Auto Block Alt (atributo)", "alt")
tg(T2, "Custom Zone (diamante)", "custom")
dd(T2, "Custom Zone - modo", "custom_modo", LISTA_MODOS)
tg(T2, "Mostrar diamante", "diamante")
sl(T2, "Raio do diamante", "diamante_raio", 4, 40, 1)
tg(T2, "Rectangle", "rect")
dd(T2, "Rectangle - modo", "rect_modo", LISTA_MODOS)
dd(T2, "Retangulo/linha fica em", "rect_alvo", {"Guest 1337", "Killer"})
tg(T2, "Mostrar retangulo", "rect_show")
sl(T2, "Distancia", "rect_dist", 0, 20, 0.5)
sl(T2, "Multiplicador", "rect_mult", 0.5, 4, 0.1)
sl(T2, "Largura", "rect_w", 1, 20, 0.5)
sl(T2, "Altura", "rect_h", 1, 20, 0.5)
sl(T2, "Comprimento", "rect_l", 1, 30, 0.5)
sl(T2, "Borda", "rect_borda", 0, 1, 0.05)
sl(T2, "Flash (s)", "rect_flash", 0, 1, 0.05)
ensinarBtns(T2)

-- HDT
local T3 = Win:CreateTab("HDT")
tg(T3, "HDT", "hdt")
sl(T3, "Velocidade", "hdt_speed", 10, 120, 1)
sl(T3, "Delay (s)", "hdt_delay", 0, 0.5, 0.01)
sl(T3, "Duracao (s)", "hdt_dur", 0.1, 2, 0.05)

-- Visual Check
local T4 = Win:CreateTab("Visual Check")
tg(T4, "Visual Check", "vc")
tg(T4, "So se o killer estiver olhando pra mim", "vc_facing")
sl(T4, "Distancia", "vc_dist", 10, 300, 5)
sl(T4, "Largura da linha", "vc_larg", 0.5, 5, 0.5)
sl(T4, "Cone", "vc_cone", 1, 10, 1)

-- Auto Punch
local T5 = Win:CreateTab("Auto Punch")
tg(T5, "Auto Punch", "ap")
tg(T5, "Punch por proximidade", "ap_prox")
tg(T5, "Auto Aim no punch", "aimp")
tg(T5, "Segurar Shift pausa o aim", "shift_para")
tg(T5, "Travar personagem", "char_lock")
tg(T5, "Travar camera", "cam_lock")
sl(T5, "Aim delay (s)", "aim_delay", 0, 1, 0.01)
sl(T5, "Distancia minima", "aim_min", 5, 40, 1)
sl(T5, "Aim duracao (s)", "aim_dur", 0.2, 2, 0.05)
sl(T5, "Previsao", "aim_pred", 0, 10, 0.5)
T5:CreateInput({Name = "Tecla do Punch", PlaceholderText = "C", RemoveTextAfterFocusLost = false,
	Callback = function(t) if t and #t > 0 then S.pu_key = string.upper(string.sub(t, 1, 1)) end end})
T5:CreateButton({Name = "Ensinar botao: Punch", Callback = function() ensinar("pu", "Punch") end})

-- Killer Aimbot
local TK = Win:CreateTab("Killer Aimbot")
tgK = TK:CreateToggle({Name = "Killer Aimbot", CurrentValue = S.kaim, Callback = function(v) S.kaim = v; atualizarBotao() end})
TK:CreateToggle({Name = "Mostrar botao killer ON/OFF", CurrentValue = S.kaim_btn, Callback = function(v)
	S.kaim_btn = v
	if A.gui then A.gui.Enabled = v end
end})
dd(TK, "Mirar em", "kaim_part", {"HumanoidRootPart", "Head"})
tg(TK, "Mover a camera", "kaim_cam")
tg(TK, "Virar o personagem", "kaim_char")
tg(TK, "Nao mirar atras de parede", "kaim_wall")
sl(TK, "Alcance", "kaim_range", 10, 200, 5)
sl(TK, "Suavidade (maior = mais rapido)", "kaim_suave", 0.05, 1, 0.05)
sl(TK, "Previsao", "kaim_pred", 0, 10, 0.5)

-- Auto Gerador
local TG = Win:CreateTab("Auto Gerador")
tg(TG, "Auto Gerador", "gen")
dd(TG, "Ir ate o gerador", "gen_ir", {"Andar rapido", "Teleportar", "Nao ir (so perto)"})
sl(TG, "Delay entre reparos (s)", "gen_delay", 0.5, 5, 0.1)
sl(TG, "Velocidade ao andar", "gen_vel", 15, 80, 1)
sl(TG, "Pausar se killer a menos de (studs)", "gen_fuga", 0, 100, 5)
sl(TG, "Alcance do prompt", "gen_alcance", 6, 30, 1)
tg(TG, "ESP Gerador (mostra %)", "esp_gen")
TG:CreateButton({Name = "Debug: listar geradores (console F9)", Callback = function()
	local n = 0
	for _, g in ipairs(geradores()) do
		n += 1
		local nomes = {}
		for _, c in ipairs(g:GetDescendants()) do
			if c:IsA("RemoteEvent") or c:IsA("RemoteFunction") or c:IsA("ProximityPrompt") or c:IsA("ValueBase") then
				nomes[#nomes + 1] = c.ClassName .. ":" .. c.Name
			end
		end
		print("[AB] gerador", g:GetFullName(), "progresso", progressoGerador(g), table.concat(nomes, ", "))
	end
	notificar("Debug", n .. " geradores achados (veja o console F9)")
end})

-- Azure Aim
local TA = Win:CreateTab("Azure Aim")
tg(TA, "Azure Entangle Aim", "eaim")
dd(TA, "Quando mirar", "eaim_quando", {"Segurando Entangle", "Sempre"})
TA:CreateButton({Name = "Ensinar botao: Entangle", Callback = function() ensinar("en", "Entangle") end})
TA:CreateInput({Name = "Tecla do Entangle (PC, opcional)", PlaceholderText = "ex: E", RemoveTextAfterFocusLost = false,
	Callback = function(t) S.eaim_key = (t and #t > 0) and string.upper(string.sub(t, 1, 1)) or "" end})
sl(TA, "Alcance", "eaim_range", 20, 300, 5)
sl(TA, "Campo de mira (graus)", "eaim_fov", 5, 90, 1)
sl(TA, "Velocidade do tentaculo", "eaim_vel", 40, 400, 5)
sl(TA, "Forca da mira", "eaim_forca", 0.1, 1, 0.05)
sl(TA, "Continuar mirando apos soltar (s)", "eaim_pos", 0, 1.5, 0.05)
tg(TA, "Virar o personagem", "eaim_char")
tg(TA, "Mirar tambem em NPCs", "eaim_npc")

-- ESP
local T6 = Win:CreateTab("ESP")
tg(T6, "ESP Killer", "esp_k")
tg(T6, "ESP Survivors", "esp_s")
tg(T6, "ESP Medkit", "esp_med")
tg(T6, "ESP Spray/Graffiti", "esp_spray")
tg(T6, "ESP Gears", "esp_gear")
tg(T6, "ESP Candy", "esp_candy")

-- Stamina
local T7 = Win:CreateTab("Stamina")
tg(T7, "Stamina", "st")
dd(T7, "Modo", "st_modo", {"SO ENCHER", "INFINITA"})

-- Creditos
local T8 = Win:CreateTab("Creditos")
T8:CreateLabel("Feito por Pedro Bernardo, com ajuda do Claude (IA da Anthropic).")
T8:CreateButton({Name = "Fechar script", Callback = function() A.destroy() end})

task.spawn(function()
	while A.vivo do
		task.wait(0.5)
		pcall(function() status:Set("Status: " .. ST.msg .. " | ultima anim: " .. tostring(ST.ultimaAnim or "-")) end)
	end
end)

task.spawn(function()
	local ok, info = pcall(function()
		return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
	end)
	local nome = (ok and info and string.lower(info.Name or "")) or ""
	if contem(nome, {"treinamento", "guest training", "convidados", "abandonados"}) then
		aplicarJogo("Treinamento", true)
		pcall(function() ddJogo:Set({"Treinamento"}) end)
	elseif string.find(nome, "combat", 1, true) then
		aplicarJogo("Forsaken Combat", true)
		pcall(function() ddJogo:Set({"Forsaken Combat"}) end)
	end
end)

notificar("Auto Block v13", "Carregado")
