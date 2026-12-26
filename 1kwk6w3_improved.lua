-- daydreamer.lua
-- f8 to open menu idk how to open on phone i gotta add a button for that
return {
 name="daydreamer ui", author="gpt 6.1 sol & hori", version="1.13",
 init=function(self, api)
  local Players=game:GetService("Players")
  local Tween=game:GetService("TweenService")
  local Input=game:GetService("UserInputService")
  local Lighting=game:GetService("Lighting")
  local RunService=game:GetService("RunService")
  local player=Players.LocalPlayer
  local connections, tweens={},{}
  local stopped=false
  local lastBindingInput
  local captureBinding
  local editOverlay
  local speed=tonumber(api.config:get("motion_speed",1)) or 1
  local accent=Color3.fromRGB(164,230,249)
  local text=Color3.fromRGB(231,231,231)
  local muted=Color3.fromRGB(151,151,151)
  local visible=true
  local blockedByNative=false
  local function nativeMenuOpen()
   local global=type(getgenv)=="function" and getgenv().lilac
   local native=global and global.app and global.app.window
   if native and type(native.ismenuopen)=="function" then
    local ok,result=pcall(function() return native:ismenuopen() end)
    if ok and type(result)=="boolean" then return result end
   end
   local library=global and global.app and global.app.savemanager and global.app.savemanager.library
   local frame=library and library.mainwindowframe
   if typeof(frame)=="Instance" and frame:IsA("GuiObject") then
    local ancestor=frame
    while ancestor do
     if ancestor:IsA("GuiObject") and not ancestor.Visible then return false end
     if ancestor:IsA("ScreenGui") and not ancestor.Enabled then return false end
     ancestor=ancestor.Parent
    end
    return true
   end
   return false
  end
  local blurEnabled=api.config:get("menu_blur",true)==true
  local blurAmount=tonumber(api.config:get("blur_amount",15)) or 15
  local function connect(signal,fn) local c=signal:Connect(fn) table.insert(connections,c) return c end
  local function make(class,props,parent)
   local o=Instance.new(class)
   for k,v in pairs(props or {}) do o[k]=v end
   if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
    o.Font=Enum.Font.Arial
    o.TextScaled=false
    o.TextStrokeTransparency=1
    o.RichText=false
    local requested=props and props.TextSize
    if requested and requested<=18 then o.TextSize=requested+1 end
   end
   o.Parent=parent return o
  end
  local function round(o,r) make("UICorner",{CornerRadius=UDim.new(0,r or 16)},o) end
  local function animate(o,props,duration)
   if stopped then return end
   if tweens[o] then tweens[o]:Cancel() end
   local t=Tween:Create(o,TweenInfo.new((duration or .22)/math.max(.25,speed),Enum.EasingStyle.Quart,Enum.EasingDirection.Out),props)
   tweens[o]=t t:Play() return t
  end
  local gui=make("ScreenGui",{Name="LilacAnimatedPillMenu",ResetOnSpawn=false,DisplayOrder=110,IgnoreGuiInset=true,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},player:WaitForChild("PlayerGui"))
  local blur=make("BlurEffect",{Name="LilacPillMenuBlur",Size=0},Lighting)
  local colorEffect=make("ColorCorrectionEffect",{Name="LilacPillMenuColor",Enabled=false},Lighting)
  local window=make("CanvasGroup",{Name="Menu",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(860,760),BackgroundTransparency=1,GroupTransparency=0},gui)
  local scale=make("UIScale",{Scale=1},window)
  local cameraConnection
  local function resize()
   local camera=workspace.CurrentCamera
   if camera then
    local viewport=camera.ViewportSize
    local available=math.min(1,(viewport.X-32)/860,(viewport.Y-48)/760)
    -- Keep the original proportions while using stable scale steps.
    local factor=math.max(.1,math.floor(available*20)/20)
    scale.Scale=factor
    local width,height=860*factor,760*factor
    window.Position=UDim2.fromOffset(math.floor((viewport.X-width)/2)+width/2,math.floor((viewport.Y-height)/2)+height/2)
   end
  end
  local function bindCamera()
   if cameraConnection then cameraConnection:Disconnect() cameraConnection=nil end
   local camera=workspace.CurrentCamera
   if camera then cameraConnection=camera:GetPropertyChangedSignal("ViewportSize"):Connect(resize) end
   resize()
  end
  connect(workspace:GetPropertyChangedSignal("CurrentCamera"),bindCamera)
  bindCamera()
  local function label(parent,value,x,y,w,h,size,color)
   return make("TextLabel",{BackgroundTransparency=1,Text=value,TextColor3=color or text,Font=Enum.Font.Gotham,TextSize=size or 15,TextXAlignment=Enum.TextXAlignment.Left,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h)},parent)
  end
  local brand=label(window,"LILAC / CUSTOM",12,0,650,30,12,muted)
  brand.Visible=false
  local close=make("TextButton",{Text="×",Font=Enum.Font.Gotham,TextSize=24,TextColor3=text,BackgroundTransparency=1,Position=UDim2.fromOffset(824,8),Size=UDim2.fromOffset(24,30),ZIndex=4},window)
  local nav=make("Frame",{Position=UDim2.fromOffset(0,0),Size=UDim2.fromOffset(860,52),BackgroundColor3=Color3.fromRGB(18,18,21),BorderSizePixel=0},window) round(nav,26)
  local pill=make("Frame",{Position=UDim2.fromOffset(7,7),Size=UDim2.fromOffset(116,38),BackgroundColor3=Color3.fromRGB(43,43,43),BorderSizePixel=0,ZIndex=2},nav) round(pill,22)
  local content=make("Frame",{BackgroundTransparency=1,Position=UDim2.fromOffset(8,66),Size=UDim2.fromOffset(844,670),ClipsDescendants=true},window)

  local searchBox=make("TextBox",{Name="SearchControls",PlaceholderText="Search modules or settings...",Text="",ClearTextOnFocus=false,Font=Enum.Font.Gotham,TextSize=14,TextColor3=text,PlaceholderColor3=muted,BackgroundColor3=Color3.fromRGB(23,23,26),BorderSizePixel=0,Position=UDim2.fromOffset(8,100),Size=UDim2.fromOffset(844,34)},window)
  local searchOpen=false
  searchBox.Visible=false
  round(searchBox,12)
  local searchButton=make("TextButton",{Name="SearchButton",Text="⌕",Font=Enum.Font.Gotham,TextSize=25,TextColor3=muted,BackgroundColor3=Color3.fromRGB(35,35,39),BorderSizePixel=0,Position=UDim2.fromOffset(773,8),Size=UDim2.fromOffset(34,34),ZIndex=5,AutoButtonColor=false},nav)
  round(searchButton,10)
  local searchPadding=make("UIPadding",{PaddingLeft=UDim.new(0,14),PaddingRight=UDim.new(0,14)},searchBox)
  local tabs={"Legit","Rage","Render","Cosmetics","World","Misc","Plugins","Interface","Configs"}
  -- Reserve room on the right for search and close controls.
  local tabWidth=(860-104)/#tabs
  pill.Size=UDim2.fromOffset(tabWidth-5,38)
  local pages, tabButtons={},{}
  connect(searchButton.Activated,function()
   searchOpen=not searchOpen
   searchBox.Visible=searchOpen
   content.Position=UDim2.fromOffset(8,searchOpen and 142 or 66)
   content.Size=UDim2.fromOffset(844,searchOpen and 594 or 670)
   animate(searchButton,{TextColor3=searchOpen and accent or muted,BackgroundColor3=searchOpen and Color3.fromRGB(48,48,54) or Color3.fromRGB(35,35,39)},.16)
   if searchOpen then searchBox:CaptureFocus() else searchBox:ReleaseFocus() end
  end)
  local selected, transition=1,0
  local function selectTab(index)
   if stopped or index==selected then return end
   local old=pages[selected]
   selected=index transition=transition+1 local token=transition
   animate(pill,{Position=UDim2.fromOffset(7+(index-1)*tabWidth,7)},.28)
   for i,b in ipairs(tabButtons) do animate(b,{TextColor3=i==index and Color3.new(1,1,1) or muted},.18) end
   animate(old,{GroupTransparency=1,Position=UDim2.fromOffset(0,-12)},.12)
   task.delay(.13/math.max(.25,speed),function()
    if stopped or token~=transition then return end
    for _,p in ipairs(pages) do p.Visible=false end
    local current=pages[index]
    current.Position=UDim2.fromOffset(0,16) current.GroupTransparency=1 current.Visible=true
    animate(current,{GroupTransparency=0,Position=UDim2.fromOffset(0,0)},.28)
   end)
  end
  for i,name in ipairs(tabs) do
   local b=make("TextButton",{Text=name,Font=Enum.Font.Gotham,TextSize=16,TextColor3=i==1 and text or muted,BackgroundTransparency=1,Position=UDim2.fromOffset(7+(i-1)*tabWidth,7),Size=UDim2.fromOffset(tabWidth-5,38),ZIndex=3,AutoButtonColor=false},nav)
   tabButtons[i]=b connect(b.Activated,function() selectTab(i) end)
   local page=make("CanvasGroup",{Name=name,BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Visible=i==1},content)
   local scroll=make("ScrollingFrame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=2,ScrollBarImageColor3=muted,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y},page)
   local columns={}
   for column=1,2 do
    columns[column]=make("Frame",{BackgroundTransparency=1,Position=UDim2.new((column-1)*.5,0,0,0),Size=UDim2.new(.5,-7,0,0),AutomaticSize=Enum.AutomaticSize.Y},scroll)
    make("UIListLayout",{Padding=UDim.new(0,10),SortOrder=Enum.SortOrder.LayoutOrder},columns[column])
   end
   pages[i]=page page:SetAttribute("TabIndex",i)
   page.Name=name
   -- Keep the two column instances in a separate Lua table.
   pages[name]=columns
  end
  local function action(parent,title,fn)
   local b=make("TextButton",{Text=title,Font=Enum.Font.Gotham,TextSize=13,TextColor3=text,BackgroundColor3=Color3.fromRGB(43,43,43),BorderSizePixel=0,Size=UDim2.new(1,0,0,29),AutoButtonColor=false},parent) round(b,14)
   connect(b.MouseEnter,function() animate(b,{BackgroundColor3=Color3.fromRGB(61,61,61)},.15) end)
   connect(b.MouseLeave,function() animate(b,{BackgroundColor3=Color3.fromRGB(43,43,43)},.15) end)
   connect(b.Activated,function()
    local ok,err=pcall(fn)
    if not ok then api.ui:notify({title="Menu",content=tostring(err),duration=6}) end
   end)
   return b
  end
  local function toggle(parent,title,default,callback)
   local row=make("Frame",{BackgroundTransparency=1,Size=UDim2.new(1,0,0,28)},parent)
   local caption=make("TextLabel",{BackgroundTransparency=1,Text=title,TextColor3=text,Font=Enum.Font.Gotham,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left,Size=UDim2.new(1,-55,1,0)},row)
   local state=default==true
   local switch=make("TextButton",{Text="",AutoButtonColor=false,BackgroundColor3=state and accent or Color3.fromRGB(41,41,41),BorderSizePixel=0,Position=UDim2.new(1,-44,.5,-10),Size=UDim2.fromOffset(44,20)},row) round(switch,10)
   local dot=make("Frame",{BackgroundColor3=Color3.fromRGB(231,231,231),BorderSizePixel=0,Position=UDim2.fromOffset(state and 25 or 2,2),Size=UDim2.fromOffset(16,16)},switch) round(dot,8)
   connect(switch.Activated,function()
    local nextState=not state
    local ok,err=pcall(callback,nextState)
    if not ok then api.ui:notify({title=title,content=tostring(err),duration=5}) return end
    state=nextState
    animate(switch,{BackgroundColor3=state and accent or Color3.fromRGB(41,41,41)},.18)
    animate(dot,{Position=UDim2.fromOffset(state and 25 or 2,2)},.22)
   end)
   return row,function(on)
    state=on==true
    animate(switch,{BackgroundColor3=state and accent or Color3.fromRGB(41,41,41)},.18)
    animate(dot,{Position=UDim2.fromOffset(state and 25 or 2,2)},.18)
   end
  end
  local function slider(parent,title,minimum,maximum,default,suffix,callback)
   local row=make("Frame",{BackgroundTransparency=1,Size=UDim2.new(1,0,0,43)},parent)
   local caption=make("TextLabel",{BackgroundTransparency=1,Text=title,TextColor3=text,Font=Enum.Font.Gotham,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,Size=UDim2.new(1,-70,0,20)},row)
   local value=make("TextLabel",{BackgroundTransparency=1,TextColor3=muted,Font=Enum.Font.Gotham,TextSize=11,TextXAlignment=Enum.TextXAlignment.Right,Position=UDim2.new(1,-70,0,0),Size=UDim2.fromOffset(70,20)},row)
   local track=make("TextButton",{Text="",AutoButtonColor=false,BackgroundColor3=Color3.fromRGB(54,54,54),BorderSizePixel=0,Position=UDim2.new(0,0,0,29),Size=UDim2.new(1,0,0,4)},row) round(track,3)
   local fill=make("Frame",{BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0,Size=UDim2.fromScale(0,1)},track) round(fill,3)
   make("UIGradient",{Rotation=0,Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(156,206,240)),ColorSequenceKeypoint.new(.55,Color3.fromRGB(199,231,246)),ColorSequenceKeypoint.new(1,Color3.fromRGB(246,249,250))})},fill)
   local dot=make("Frame",{AnchorPoint=Vector2.new(.5,.5),BackgroundColor3=text,BorderSizePixel=0,Size=UDim2.fromOffset(10,10),Position=UDim2.fromScale(0,.5)},track) round(dot,5)
   local hit=make("TextButton",{Text="",BackgroundTransparency=1,Position=UDim2.fromOffset(0,-9),Size=UDim2.new(1,0,0,22)},track)
   local function set(v,fire)
    v=math.clamp(math.floor(v+.5),minimum,maximum)
    local fraction=(v-minimum)/(maximum-minimum)
    value.Text=tostring(v)..(suffix or "")
    fill.Size=UDim2.fromScale(fraction,1) dot.Position=UDim2.fromScale(fraction,.5)
    if fire then callback(v) end
   end
   set(default,false)
   local drag,touch=false,nil
   local function move(x) if track.AbsoluteSize.X>0 then set(minimum+(maximum-minimum)*math.clamp((x-track.AbsolutePosition.X)/track.AbsoluteSize.X,0,1),true) end end
   connect(hit.InputBegan,function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then drag=true touch=input.UserInputType==Enum.UserInputType.Touch and input or nil move(input.Position.X) end
   end)
   connect(Input.InputChanged,function(input)
    if drag and ((touch and input==touch) or (not touch and input.UserInputType==Enum.UserInputType.MouseMovement)) then move(input.Position.X) end
   end)
   connect(Input.InputEnded,function(input)
    if (touch and input==touch) or (not touch and input.UserInputType==Enum.UserInputType.MouseButton1) then drag=false touch=nil end
   end)
   return row
  end
  local allCards={}
  local function card(tab,column,title,description,expanded,settingsOnly)
   local frame=make("Frame",{BackgroundColor3=Color3.fromRGB(22,22,26),BorderSizePixel=0,Size=UDim2.new(1,0,0,64),ClipsDescendants=true},pages[tab][column]) round(frame,18)
   local titleLabel=make("TextLabel",{Text=title,TextColor3=text,Font=Enum.Font.Gotham,TextSize=18,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,Position=UDim2.fromOffset(16,3),Size=UDim2.new(1,-124,0,27)},frame)
   local expand=make("TextButton",{Text=expanded and "−" or "+",Font=Enum.Font.Gotham,TextSize=17,TextColor3=muted,BackgroundColor3=Color3.fromRGB(41,41,41),BorderSizePixel=0,Position=UDim2.fromOffset(17,34),Size=UDim2.fromOffset(20,20)},frame) round(expand,7)
   local desc=make("TextLabel",{Text=description,TextColor3=muted,Font=Enum.Font.Gotham,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,BackgroundTransparency=1,Position=UDim2.fromOffset(45,32),Size=UDim2.new(1,-63,0,24)},frame)
   local dots=make("TextButton",{Text="···",Font=Enum.Font.GothamBold,TextSize=22,TextColor3=muted,BackgroundTransparency=1,Position=UDim2.new(1,-100,0,2),Size=UDim2.fromOffset(30,25)},frame)
   local body=make("Frame",{BackgroundTransparency=1,Position=UDim2.fromOffset(17,65),Size=UDim2.new(1,-34,0,0),AutomaticSize=Enum.AutomaticSize.Y},frame)
   local layout=make("UIListLayout",{Padding=UDim.new(0,2),SortOrder=Enum.SortOrder.LayoutOrder},body)
   local function resizeCard() animate(frame,{Size=UDim2.new(1,0,0,expanded and (76+layout.AbsoluteContentSize.Y) or 64)},.28) end
   connect(layout:GetPropertyChangedSignal("AbsoluteContentSize"),resizeCard)
   local function flip() expanded=not expanded expand.Text=expanded and "−" or "+" resizeCard() end
   connect(expand.Activated,flip) if not settingsOnly then connect(dots.Activated,flip) end
   task.defer(function() if not stopped then resizeCard() end end)
   table.insert(allCards,{frame=frame,body=body,title=title,expanded=function(value)
    if value~=nil then expanded=value expand.Text=expanded and "−" or "+" resizeCard() end
    return expanded
   end})
   return body,dots
  end
  local function note(parent,message)
   local l=make("TextLabel",{Text=message,TextColor3=muted,Font=Enum.Font.Gotham,TextSize=13,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,BackgroundTransparency=1,Size=UDim2.new(1,0,0,64)},parent) return l
  end
  local function notify(s) api.ui:notify({title="Lilac / Custom",content=s,duration=5}) end
  local function updateBlur() animate(blur,{Size=visible and not blockedByNative and blurEnabled and blurAmount or 0},.35) end
  local refreshers={}
  local function liveToggle(parent,title,getter,setter)
   local ok,current=pcall(getter)
   local lastValue=ok and current or false
   local _,paint=toggle(parent,title,lastValue,setter)
   table.insert(refreshers,function()
    local success,value=pcall(getter)
    if success and value~=lastValue then lastValue=value paint(value) end
   end)
  end
  local Http=game:GetService("HttpService")
  local registered,groups={},{}
  local nativeCount=0
  local counts={}
  local function words(value)
   local aliases={fov="FOV",esp="ESP",ads="ADS",rgb="RGB",fps="FPS",hud="HUD",ui="UI",cc="Color Correction",endcolor="End Color",expanddamper="Expansion Damping",expandspeed="Expansion Speed",fadetime="Fade Time",keybind="Keybind",autorespawn="Auto Respawn",autocollect="Auto Collect",aimassist="Aim Assist",silentaim="Silent Aim",ragebot="Ragebot",colorcorrection="Color Correction"}
   local result={}
   for word in value:gmatch("[^_ ]+") do table.insert(result,aliases[word:lower()] or (word:sub(1,1):upper()..word:sub(2))) end
   return table.concat(result," ")
  end
  local modulePrefixes={"bullet_tracers","bullet_impacts","bullet_beams","camera_aspect","camera_fov","esp_ammo","esp_health","esp_box","esp_names","esp_weapon","esp_flags","esp_skeleton","esp_distance","chams_visible","chams_occluded","aimassist_fov","silent_fov","silentaim_fov","ragebot_hud","cosmetics_primary","cosmetics_secondary","cosmetics_melee","cosmetics_utility","viewmodel_position","viewmodel_rotation"}
  local moduleTitles={camera_aspect="Aspect Ratio",camera_fov="Field of View",aimassist_fov="Aim Assist FOV",esp_ammo="Ammo Display",esp_health="Health Display",esp_box="Player Boxes",esp_names="Player Names",esp_weapon="Weapon Display",cc="Color Correction"}
  local function moduleFor(flag)
   -- Keep aim settings, FOV settings, and their display settings together.
   if flag:match("^aimassist_") then return "aimassist","Aim Assist" end
   if flag:match("^silentaim_") or flag:match("^silent_aim_") or flag:match("^silent_") then return "silentaim","Silent Aim" end
   for _,prefix in ipairs(modulePrefixes) do
    if flag==prefix or flag:sub(1,#prefix+1)==prefix.."_" then return prefix,moduleTitles[prefix] or words(prefix) end
   end
   local prefix=flag:match("^([^_]+)") or flag
   return prefix,moduleTitles[prefix] or words(prefix)
  end
  local function classify(flag)
   local f=flag:lower()
   if f:match("^aimassist_") or f:match("^silent_") or f:match("^silentaim_") or f:match("^trigger") then return "Legit" end
   if f:match("^rage") or f:match("^jarvis") or f:match("^autocollect") or f:match("^auto_collect") or f:match("^ffa_") then return "Rage" end
   if f:match("^cosmetic") or f:match("^skin") or f:match("^spoof") or f:match("^weapon_sound") then return "Cosmetics" end
   if f:match("^atmosphere") or f:match("^cc_") or f:match("^colorcorrection") or f:match("^lighting") or f:match("^sky") or f:match("^bloom") or f:match("^blur") or f:match("^sunray") or f:match("^depth") or f:match("^fog") then return "World" end
   if f:match("^cfg_") or f:match("^config") or f=="auto_load" then return "Configs" end
   if f:match("^esp") or f:match("^chams") or f:match("^bullet") or f:match("^tracer") or f:match("^camera") or f:match("^crosshair") or f:match("^viewmodel") or f:match("^render") then return "Render" end
   if f:match("^interface") or f:match("^menu") or f:match("^ui_") or f:match("^theme") or f:match("^watermark") or f:match("^arraylist") or f:match("^cursor") or f:match("^keybind") or f:match("^notification") or f:match("^mobile") then return "Interface" end
   return "Misc"
  end
  local function nativeUI()
   local root=type(getgenv)=="function" and getgenv().lilac
   return root and root.core and root.core.ui
  end
  local function writeFlag(flag,value)
   local ui=nativeUI()
   local setter=ui and ui.configflags and ui.configflags[flag]
   if type(setter)~="function" then error("Original control is no longer registered: "..flag) end
   -- These are the actual per-flag functions used by Lilac's config system.
   local ok,why=pcall(setter,value)
   if not ok then error("Lilac rejected "..flag..": "..tostring(why)) end
  end
  local function serialize(value)
   if typeof(value)=="Color3" then return "#"..value:ToHex() end
   if typeof(value)=="EnumItem" then return tostring(value) end
   if type(value)=="table" then
    if typeof(value.Color)=="Color3" then return "#"..value.Color:ToHex()..", "..tostring(value.Transparency or 0) end
    local ok,json=pcall(function() return Http:JSONEncode(value) end)
    return ok and json or nil
   end
   if type(value)=="number" or type(value)=="string" then return tostring(value) end
   return nil
  end
  local function parse(textValue,previous)
   local kind=typeof(previous)
   if kind=="number" then
    local n=tonumber(textValue)
    if not n or n~=n or math.abs(n)==math.huge then error("Enter a finite number") end
    return n
   elseif kind=="string" then return textValue
   elseif kind=="Color3" then return Color3.fromHex(textValue:gsub("#",""))
   elseif kind=="EnumItem" then
    local enumName,itemName=textValue:match("^Enum%.([%w_]+)%.([%w_]+)$")
    if not enumName then enumName=tostring(previous.EnumType):match("Enum%.(.+)") itemName=textValue end
    local item=Enum[enumName][itemName]
    if not item or item.EnumType~=previous.EnumType then error("Choose a valid "..enumName.." value") end
    return item
   elseif kind=="table" then
    if typeof(previous.Color)=="Color3" then
     local hex,opacity=textValue:match("^%s*#?(%x+)%s*,%s*([%d%.]+)%s*$")
     local n=tonumber(opacity)
     if not hex or #hex~=6 or not n or n<0 or n>1 then error("Use #RRGGBB, transparency from 0 to 1") end
     local result=table.clone(previous)
     result.Color=Color3.fromHex(hex) result.Transparency=n
     return result
    end
    local result=Http:JSONDecode(textValue)
    if type(result)~="table" then error("Selections must be a JSON array or object") end
    return result
   end
   error("Unsupported original value type")
  end
  local function editWindow(title)
   if editOverlay then editOverlay:Destroy() end
   local overlay=make("TextButton",{Text="",AutoButtonColor=false,BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=.35,Size=UDim2.fromScale(1,1),ZIndex=40},window)
   editOverlay=overlay
   local panel=make("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(460,350),BackgroundColor3=Color3.fromRGB(18,18,21),BorderSizePixel=0,ZIndex=41},overlay)
   round(panel,18)
   make("TextLabel",{Text=title,Font=Enum.Font.GothamMedium,TextSize=17,TextColor3=text,BackgroundTransparency=1,Position=UDim2.fromOffset(20,12),Size=UDim2.fromOffset(370,28),TextXAlignment=Enum.TextXAlignment.Left,ZIndex=42},panel)
   local closeButton=make("TextButton",{Text="×",TextSize=23,TextColor3=muted,BackgroundTransparency=1,Position=UDim2.new(1,-45,0,12),Size=UDim2.fromOffset(28,28),ZIndex=42},panel)
   local function closeEditor() overlay:Destroy() if editOverlay==overlay then editOverlay=nil end end
   connect(closeButton.Activated,closeEditor)
   local save=make("TextButton",{Text="Save",Font=Enum.Font.GothamMedium,TextSize=14,TextColor3=accent,BackgroundColor3=Color3.fromRGB(34,34,39),BorderSizePixel=0,Position=UDim2.new(1,-110,1,-49),Size=UDim2.fromOffset(90,32),ZIndex=42},panel)
   round(save,10)
   return panel,save,closeEditor
  end
  local function typedRow(parent,flag,title)
   local row=make("Frame",{BackgroundTransparency=1,Size=UDim2.new(1,0,0,34)},parent)
   row:SetAttribute("SearchText",flag.." "..title)
   make("TextLabel",{Text=title,TextColor3=text,Font=Enum.Font.Gotham,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,BackgroundTransparency=1,Size=UDim2.new(.48,-6,1,0)},row)
   local button=make("TextButton",{Text="Edit",TextColor3=text,Font=Enum.Font.Gotham,TextSize=12,BackgroundColor3=Color3.fromRGB(28,28,30),BorderSizePixel=0,Position=UDim2.new(.48,0,0,3),Size=UDim2.new(.52,0,0,28)},row)
   round(button,8)
   return row,button
  end
  local function bindingField(parent,flag,current,title)
   local row,button=typedRow(parent,flag,title)
   local function paint()
    if captureBinding and captureBinding.flag==flag then button.Text="Press a key...  Esc cancels" return end
    local value=nativeUI().flags[flag]
    local key=type(value)=="table" and (value.key or value.Key) or value
    local mode=type(value)=="table" and (value.mode or value.Mode) or nil
    local name=typeof(key)=="EnumItem" and key.Name or tostring(key or "Unbound")
    if name=="Unknown" or name=="nil" then name="Unbound" end
    button.Text=name..(mode and ("  ·  "..tostring(mode)) or "")
   end
   paint()
   connect(button.Activated,function()
    captureBinding={flag=flag,button=button,tableValue=type(current)=="table"}
    paint()
   end)
   table.insert(refreshers,paint)
   return true
  end
  connect(Input.InputBegan,function(input)
   local capture=captureBinding
   if capture then lastBindingInput=input end
   if not capture or Input:GetFocusedTextBox() then return end
   if input.KeyCode==Enum.KeyCode.Escape then captureBinding=nil return end
   local key
   if input.UserInputType==Enum.UserInputType.Keyboard then key=input.KeyCode
   elseif input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.MouseButton2 or input.UserInputType==Enum.UserInputType.MouseButton3 then key=input.UserInputType
   else return end
   if key==Enum.KeyCode.Backspace or key==Enum.KeyCode.Delete then key=Enum.KeyCode.Unknown end
   captureBinding=nil
   local ok,why=pcall(function()
    local previous=nativeUI().flags[capture.flag]
    if type(previous)=="table" then
     local changed=table.clone(previous)
     if previous.Key~=nil then changed.Key=key else changed.key=key end
     if previous.active~=nil then changed.active=false end
     writeFlag(capture.flag,changed)
    else writeFlag(capture.flag,key) end
   end)
   if not ok then notify(tostring(why)) end
  end)
  local function curveField(parent,flag,current,title)
   local row,button=typedRow(parent,flag,title)
   button.Text="Edit curve  ·  "..#current.." points"
   connect(button.Activated,function()
    local value=nativeUI().flags[flag]
    if type(value)~="table" then return end
    local working=table.clone(value)
    local panel,save,closeEditor=editWindow(title)
    local graph=make("Frame",{Position=UDim2.fromOffset(20,55),Size=UDim2.fromOffset(420,215),BackgroundColor3=Color3.fromRGB(27,27,31),BorderSizePixel=0,Active=true,ZIndex=42},panel)
    round(graph,10)
    local low,high=0,1
    for _,v in ipairs(working) do low=math.min(low,v) high=math.max(high,v) end
    local dots,segments={},{}
    local count=math.min(#working,128)
    local function point(i)
     local index=math.floor((i-1)*(#working-1)/math.max(1,count-1))+1
     return Vector2.new((index-1)/math.max(1,#working-1)*420,(1-(working[index]-low)/(high-low))*215)
    end
    for i=1,count do
     if i<count then segments[i]=make("Frame",{BackgroundColor3=accent,BorderSizePixel=0,AnchorPoint=Vector2.new(0,.5),ZIndex=43},graph) end
     dots[i]=make("Frame",{BackgroundColor3=accent,BorderSizePixel=0,AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(5,5),ZIndex=44},graph) round(dots[i],3)
    end
    local function draw()
     for i=1,count do
      local p=point(i) dots[i].Position=UDim2.fromOffset(p.X,p.Y)
      if i<count then local q=point(i+1) local delta=q-p segments[i].Position=UDim2.fromOffset(p.X,p.Y) segments[i].Size=UDim2.fromOffset(delta.Magnitude,2) segments[i].Rotation=math.deg(math.atan2(delta.Y,delta.X)) end
     end
    end
    draw()
    make("TextLabel",{Text="Drag to reshape. Changes apply only when you save.",BackgroundTransparency=1,TextColor3=muted,Font=Enum.Font.Gotham,TextSize=12,Position=UDim2.fromOffset(20,275),Size=UDim2.fromOffset(400,20),ZIndex=42},panel)
    local dragging,touch=false,nil
    local localConnections={}
    local function move(position)
     if not graph.Parent then return end
     local x=math.clamp((position.X-graph.AbsolutePosition.X)/graph.AbsoluteSize.X,0,1)
     local y=math.clamp((position.Y-graph.AbsolutePosition.Y)/graph.AbsoluteSize.Y,0,1)
     local index=math.floor(x*math.max(1,#working-1)+1.5)
     index=math.clamp(index,1,#working)
     working[index]=low+(1-y)*(high-low)
     draw()
    end
    table.insert(localConnections,connect(graph.InputBegan,function(input)
     if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then dragging=true touch=input.UserInputType==Enum.UserInputType.Touch and input or nil move(input.Position) end
    end))
    table.insert(localConnections,connect(Input.InputChanged,function(input)
     if dragging and graph.Parent and ((touch and input==touch) or (not touch and input.UserInputType==Enum.UserInputType.MouseMovement)) then move(input.Position) end
    end))
    table.insert(localConnections,connect(Input.InputEnded,function(input) if input==touch or input.UserInputType==Enum.UserInputType.MouseButton1 then dragging=false end end))
    connect(panel.Destroying,function() for _,c in ipairs(localConnections) do c:Disconnect() end end)
    connect(save.Activated,function() local ok,why=pcall(writeFlag,flag,working) if ok then closeEditor() else notify(tostring(why)) end end)
   end)
   return true
  end
  local function listField(parent,flag,current,title)
   local row,button=typedRow(parent,flag,title)
   local function paint()
    local value=nativeUI().flags[flag]
    local names={}
    for _,v in ipairs(value) do if type(v)=="string" then table.insert(names,v) end end
    button.Text=#names>0 and table.concat(names,", ") or "None selected"
    button.TextTruncate=Enum.TextTruncate.AtEnd
   end
   paint() table.insert(refreshers,paint)
   connect(button.Activated,function()
    local working=table.clone(nativeUI().flags[flag])
    local panel,save,closeEditor=editWindow(title)
    make("TextLabel",{Text="One selection per line",BackgroundTransparency=1,TextColor3=muted,Font=Enum.Font.Gotham,TextSize=12,Position=UDim2.fromOffset(20,47),Size=UDim2.fromOffset(400,22),TextXAlignment=Enum.TextXAlignment.Left,ZIndex=42},panel)
    local box=make("TextBox",{Text=table.concat(working,"\n"),ClearTextOnFocus=false,MultiLine=true,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,TextColor3=text,Font=Enum.Font.Gotham,TextSize=14,BackgroundColor3=Color3.fromRGB(27,27,31),BorderSizePixel=0,Position=UDim2.fromOffset(20,77),Size=UDim2.fromOffset(420,205),ZIndex=42},panel)
    connect(save.Activated,function()
     local choices={}
     for line in box.Text:gmatch("[^\r\n,]+") do local clean=line:match("^%s*(.-)%s*$") if clean~="" then table.insert(choices,clean) end end
     local ok,why=pcall(writeFlag,flag,choices) if ok then closeEditor() else notify(tostring(why)) end
    end)
   end)
   return true
  end
  local function enumField(parent,flag,current,title)
   local row,button=typedRow(parent,flag,title)
   local function paint() local value=nativeUI().flags[flag] button.Text=value.Name end
   paint() table.insert(refreshers,paint)
   connect(button.Activated,function()
    local panel,save,closeEditor=editWindow(title)
    save.Visible=false
    local scroll=make("ScrollingFrame",{Position=UDim2.fromOffset(20,55),Size=UDim2.fromOffset(420,270),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=3,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ZIndex=42},panel)
    make("UIListLayout",{Padding=UDim.new(0,5)},scroll)
    for _,option in ipairs(current.EnumType:GetEnumItems()) do
     local choice=make("TextButton",{Text=option.Name,Font=Enum.Font.Gotham,TextSize=13,TextColor3=text,BackgroundColor3=Color3.fromRGB(30,30,35),BorderSizePixel=0,Size=UDim2.new(1,-8,0,29),ZIndex=43},scroll)
     round(choice,8)
     connect(choice.Activated,function() local ok,why=pcall(writeFlag,flag,option) if ok then closeEditor() else notify(tostring(why)) end end)
    end
   end)
   return true
  end
  local function colorField(parent,flag,current,title)
   local row,button=typedRow(parent,flag,title)
   local swatch=make("Frame",{Size=UDim2.fromOffset(16,16),Position=UDim2.new(.48,8,0,9),BorderSizePixel=0},row) round(swatch,5)
   local function paint()
    local value=nativeUI().flags[flag]
    local c=typeof(value)=="Color3" and value or value.Color
    swatch.BackgroundColor3=c button.Text="#"..c:ToHex()
   end
   paint() table.insert(refreshers,paint)
   connect(button.Activated,function()
    local previous=nativeUI().flags[flag]
    local c=typeof(previous)=="Color3" and previous or previous.Color
    local panel,save,closeEditor=editWindow(title)
    local content=make("Frame",{Position=UDim2.fromOffset(20,60),Size=UDim2.fromOffset(420,215),BackgroundTransparency=1,ZIndex=42},panel)
    make("UIListLayout",{Padding=UDim.new(0,10)},content)
    local r,g,b=math.floor(c.R*255+.5),math.floor(c.G*255+.5),math.floor(c.B*255+.5)
    local opacity=type(previous)=="table" and (previous.Transparency or 0) or 0
    slider(content,"Red",0,255,r,"",function(v) r=v end)
    slider(content,"Green",0,255,g,"",function(v) g=v end)
    slider(content,"Blue",0,255,b,"",function(v) b=v end)
    if type(previous)=="table" then slider(content,"Transparency",0,100,opacity*100,"%",function(v) opacity=v/100 end) end
    connect(save.Activated,function()
     local value=Color3.fromRGB(r,g,b)
     if type(previous)=="table" then value=table.clone(previous) value.Color=Color3.fromRGB(r,g,b) value.Transparency=opacity end
     local ok,why=pcall(writeFlag,flag,value) if ok then closeEditor() else notify(tostring(why)) end
    end)
   end)
   return true
  end
  local function numberField(parent,flag,current,title)
   local row=make("Frame",{BackgroundTransparency=1,Size=UDim2.new(1,0,0,39)},parent)
   row:SetAttribute("SearchText",flag.." "..title)
   make("TextLabel",{Text=title,TextColor3=text,Font=Enum.Font.Gotham,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,BackgroundTransparency=1,Size=UDim2.new(1,-85,0,20)},row)
   local valueBox=make("TextBox",{Text=tostring(current),ClearTextOnFocus=false,TextColor3=muted,Font=Enum.Font.Gotham,TextSize=11,TextXAlignment=Enum.TextXAlignment.Right,BackgroundTransparency=1,Position=UDim2.new(1,-80,0,0),Size=UDim2.fromOffset(80,20)},row)
   -- Bounds are presentation ranges, not asserted game limits. Typed values can
   -- extend them; the original registered setter remains authoritative.
   local fractional=current%1~=0
   local step=fractional and .01 or 1
   local low=0
   local magnitude=math.max(math.abs(current),1)
   local high=10^math.ceil(math.log10(magnitude*2))
   if current<0 or flag:find("offset",1,true) or flag:find("rotation",1,true) then low=-high end
   if flag:find("transparency",1,true) or flag:find("opacity",1,true) then
    if current>=0 and current<=1 then low=0 high=1 step=.01 end
   elseif flag:find("chance",1,true) then low=0 high=math.max(100,current)
   elseif flag:match("_fov$") or flag:match("_fov_deg$") then low=1 high=math.max(120,current) end
   if high==1 then step=.01 end
   local track=make("Frame",{BackgroundColor3=Color3.fromRGB(55,55,55),BorderSizePixel=0,Position=UDim2.new(0,0,0,28),Size=UDim2.new(1,0,0,3)},row)
   round(track,2)
   local fill=make("Frame",{BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0,Size=UDim2.new()},track) round(fill,2)
   make("UIGradient",{Rotation=0,Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(156,206,240)),ColorSequenceKeypoint.new(.55,Color3.fromRGB(199,231,246)),ColorSequenceKeypoint.new(1,Color3.fromRGB(246,249,250))})},fill)
   local thumb=make("Frame",{AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(9,9),BackgroundColor3=text,BorderSizePixel=0,Position=UDim2.fromScale(0,.5)},track) round(thumb,5)
   local hit=make("TextButton",{Text="",BackgroundTransparency=1,Position=UDim2.fromOffset(0,-9),Size=UDim2.new(1,0,0,21)},track)
   local value=current
   local dragging,touch=false,nil
   local pending,lastSent,lastValueText=nil,0,tostring(current)
   local function clean(n)
    if step<1 then return tonumber(string.format("%.3f",n)) end
    return math.floor(n+.5)
   end
   local function paint(n)
    value=n
    if n<low then low=n end
    if n>high then high=n end
    local fraction=math.clamp((n-low)/math.max(.000001,high-low),0,1)
    fill.Size=UDim2.fromScale(fraction,1) thumb.Position=UDim2.fromScale(fraction,.5)
    if not valueBox:IsFocused() then
     lastValueText=tostring(tonumber(string.format("%.4f",n)))
     valueBox.Text=lastValueText
    end
   end
   local function send(n)
    local ok,why=pcall(writeFlag,flag,n)
    if not ok then notify(tostring(why)) return end
    lastSent=os.clock()
   end
   local function move(x)
    if track.AbsoluteSize.X<=0 then return end
    local fraction=math.clamp((x-track.AbsolutePosition.X)/track.AbsoluteSize.X,0,1)
    local n=clean(math.floor((low+fraction*(high-low))/step+.5)*step)
    paint(n) pending=n
    if os.clock()-lastSent>=.06 then send(n) pending=nil end
   end
   paint(current)
   connect(hit.InputBegan,function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
     dragging=true touch=input.UserInputType==Enum.UserInputType.Touch and input or nil move(input.Position.X)
    end
   end)
   connect(Input.InputChanged,function(input)
    if dragging and ((touch and input==touch) or (not touch and input.UserInputType==Enum.UserInputType.MouseMovement)) then move(input.Position.X) end
   end)
   connect(Input.InputEnded,function(input)
    if dragging and ((touch and input==touch) or (not touch and input.UserInputType==Enum.UserInputType.MouseButton1)) then
     dragging=false touch=nil
     if pending~=nil then send(pending) pending=nil end
     local ui=nativeUI() if ui and type(ui.flags[flag])=="number" then paint(ui.flags[flag]) end
    end
   end)
   connect(valueBox.FocusLost,function()
    if valueBox.Text==lastValueText then return end
    local n=tonumber(valueBox.Text)
    if not n or n~=n or math.abs(n)==math.huge then paint(value) return end
    if n%1~=0 then step=.01 end
    send(n)
    local ui=nativeUI() paint(ui and tonumber(ui.flags[flag]) or value)
   end)
   table.insert(refreshers,function()
    if not dragging and not valueBox:IsFocused() then
     local ui=nativeUI()
     local n=ui and ui.flags[flag]
     if type(n)=="number" then paint(n) end
    end
   end)
   return true
  end
  local choiceCache={}
  local function dropdownChoices(flag,current)
   if choiceCache[flag] then return choiceCache[flag] end
   local ui=nativeUI()
   local setter=ui and ui.configflags and ui.configflags[flag]
   if type(setter)~="function" then return nil end
   local found,seen=nil,{}
   local inspectionBudget=160
   local function candidate(value)
    if type(value)~="table" then return end
    local options,contains={},false
    for index,item in ipairs(value) do
     if index>150 then return end
     local option=item
     if type(item)=="table" then option=item.value or item.Value or item.name or item.Name end
     if type(option)~="string" then return end
     table.insert(options,option)
     if option==current then contains=true end
    end
    if #options>1 and contains then found=options end
   end
   local optionKeys={"options","Options","values","Values","items","Items","choices","Choices","list","List","buttons","optionbuttons"}
   local getMany=getupvalues or (debug and debug.getupvalues)
   local getOne=getupvalue or (debug and debug.getupvalue)
   local function upvalues(fn)
    if type(getMany)=="function" then
     local ok,values=pcall(getMany,fn)
     if ok and type(values)=="table" then return values end
    end
    local values={}
    if type(getOne)=="function" then
     for index=1,32 do
      local ok,a,b=pcall(getOne,fn,index)
      if not ok or (a==nil and b==nil) then break end
      table.insert(values,b~=nil and b or a)
     end
    end
    return values
   end
   local inspect
   inspect=function(value,depth)
    if found or inspectionBudget<=0 or seen[value] or depth>5 then return end
    local kind=type(value)
    if kind~="table" and kind~="function" then return end
    inspectionBudget=inspectionBudget-1 seen[value]=true
    if kind=="function" then
     for _,item in pairs(upvalues(value)) do inspect(item,depth+1) if found then return end end
     return
    end
    for _,key in ipairs(optionKeys) do candidate(rawget(value,key)) if found then return end end
    candidate(value)
    if found then return end
    local count=0
    for key,item in pairs(value) do
     count=count+1 if count>100 then break end
     if key~="library" and key~="connections" and key~="instances" and key~="flags" and key~="configflags" and key~="__index" then inspect(item,depth+1) end
     if found then return end
    end
   end
   -- Follow per-control setter functions as well as captured tables.
   inspect(setter,0)
   if not found and type(ui.instances)=="table" then
    local count=0
    for _,entry in pairs(ui.instances) do
     count=count+1 if count>3000 then break end
     if type(entry)=="table" and (entry.flag==flag or entry.Flag==flag) then inspect(entry,0) end
     if found then break end
    end
   end
   if not found and type(getconnections)=="function" and typeof(ui.gui)=="Instance" then
    inspectionBudget=160
    local wanted=flag:gsub("^aimassist_",""):gsub("^silentaim_",""):gsub("^silent_aim_",""):gsub("^silent_",""):gsub("_",""):lower()
    for _,object in ipairs(ui.gui:GetDescendants()) do
     if object:IsA("Frame") and object.Name:lower():gsub("_anim_wrapper$",""):gsub("[^%w]","")==wanted then
      for _,child in ipairs(object:GetDescendants()) do
       if child:IsA("TextButton") and child.Text==current then
        for _,signal in ipairs({child.Activated,child.MouseButton1Click}) do
         local ok,entries=pcall(getconnections,signal)
         if ok and type(entries)=="table" then
          for _,entry in ipairs(entries) do
           local read,fn=pcall(function() return entry.Function end)
           if read and type(fn)=="function" then inspect(fn,0) end
           if found then break end
          end
         end
         if found then break end
        end
       end
       if found then break end
      end
     end
     if found then break end
    end
   end
   if found then choiceCache[flag]=found end
   return found
  end
  local function dropdownField(parent,flag,current,title)
   local row,button=typedRow(parent,flag,title)
   button.TextXAlignment=Enum.TextXAlignment.Center
   button.TextTruncate=Enum.TextTruncate.AtEnd
   local leftLine=make("Frame",{BackgroundColor3=muted,BorderSizePixel=0,Size=UDim2.fromOffset(6,2),Position=UDim2.new(1,-17,.5,-1),Rotation=45},button)
   local rightLine=make("Frame",{BackgroundColor3=muted,BorderSizePixel=0,Size=UDim2.fromOffset(6,2),Position=UDim2.new(1,-13,.5,-1),Rotation=-45},button)
   make("UIPadding",{PaddingRight=UDim.new(0,20),PaddingLeft=UDim.new(0,6)},button)
   local function paint() local ui=nativeUI() button.Text=tostring(ui.flags[flag]) end
   paint() table.insert(refreshers,paint)
   connect(button.Activated,function()
    if editOverlay then editOverlay:Destroy() editOverlay=nil end
    local currentValue=nativeUI().flags[flag]
    local options=dropdownChoices(flag,currentValue)
    if not options then
     notify("The original choices for "..title.." are not exposed by this control. No value was changed.")
     return
    end
    -- Use an anchored menu directly beneath the choice button, not text entry.
    local blocker=make("TextButton",{Text="",AutoButtonColor=false,BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=40},window)
    editOverlay=blocker
    local menu=make("ScrollingFrame",{BackgroundColor3=Color3.fromRGB(25,25,28),BorderSizePixel=0,ScrollBarThickness=3,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,Size=UDim2.fromOffset(230,math.min(230,#options*33+12)),ZIndex=41},blocker)
    round(menu,10)
    local x=(button.AbsolutePosition.X-window.AbsolutePosition.X)/scale.Scale
    local y=(button.AbsolutePosition.Y+button.AbsoluteSize.Y-window.AbsolutePosition.Y)/scale.Scale+5
    x=math.clamp(x,0,630)
    y=math.clamp(y,0,760-menu.Size.Y.Offset-8)
    menu.Position=UDim2.fromOffset(x,y)
    make("UIPadding",{PaddingTop=UDim.new(0,6),PaddingLeft=UDim.new(0,6),PaddingRight=UDim.new(0,6),PaddingBottom=UDim.new(0,6)},menu)
    make("UIListLayout",{Padding=UDim.new(0,3)},menu)
    local function dismiss() blocker:Destroy() if editOverlay==blocker then editOverlay=nil end end
    connect(blocker.Activated,dismiss)
    for _,option in ipairs(options) do
     local selected=option==currentValue
     local item=make("TextButton",{Text=option,Font=Enum.Font.Arial,TextSize=13,TextColor3=selected and accent or text,BackgroundColor3=selected and Color3.fromRGB(46,46,50) or Color3.fromRGB(25,25,28),BorderSizePixel=0,Size=UDim2.new(1,0,0,30),AutoButtonColor=true,ZIndex=42},menu)
     round(item,7)
     connect(item.Activated,function()
      local ok,why=pcall(writeFlag,flag,option)
      if ok then paint() dismiss() else notify(tostring(why)) end
     end)
    end
   end)
   return true
  end
  local function field(parent,flag,current,title)
   if type(current)=="string" then
    local looksLikeChoice=flag:match("_position$") or flag:match("_mode$") or flag:match("_preset$") or flag:match("_part$") or flag:match("_material$") or flag:match("_font$") or flag:match("_style$") or flag:match("_targeting$") or flag:match("_positioning$") or flag:match("_expansion$")
    if looksLikeChoice or dropdownChoices(flag,current) then return dropdownField(parent,flag,current,title) end
   end
   if type(current)=="number" then return numberField(parent,flag,current,title) end
   if typeof(current)=="Color3" or (type(current)=="table" and typeof(current.Color)=="Color3") then return colorField(parent,flag,current,title) end
   if typeof(current)=="EnumItem" and current.EnumType~=Enum.KeyCode and current.EnumType~=Enum.UserInputType then return enumField(parent,flag,current,title) end
   if typeof(current)=="EnumItem" or (type(current)=="table" and (current.mode~=nil or current.Mode~=nil) and (current.active~=nil or current.key~=nil or current.Key~=nil)) then
    return bindingField(parent,flag,current,title)
   end
   if type(current)=="table" and next(current)==nil then return listField(parent,flag,current,title) end
   if type(current)=="table" and #current>0 then
    local allNumbers,allStrings=true,true
    for _,v in ipairs(current) do allNumbers=allNumbers and type(v)=="number" allStrings=allStrings and type(v)=="string" end
    if allNumbers then return curveField(parent,flag,current,title) end
    if allStrings then return listField(parent,flag,current,title) end
   end
   local encoded=serialize(current)
   if not encoded then return false end
   local row=make("Frame",{BackgroundTransparency=1,Size=UDim2.new(1,0,0,34)},parent)
   row:SetAttribute("SearchText",flag.." "..title)
   local caption=make("TextLabel",{Text=title,TextColor3=text,Font=Enum.Font.Gotham,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,BackgroundTransparency=1,Size=UDim2.new(.48,-6,1,0)},row)
   local box=make("TextBox",{Text=encoded,ClearTextOnFocus=false,TextColor3=text,Font=Enum.Font.Gotham,TextSize=12,BackgroundColor3=Color3.fromRGB(28,28,30),BorderSizePixel=0,Position=UDim2.new(.48,0,0,3),Size=UDim2.new(.52,-32,0,28)},row)
   round(box,8)
   local apply=make("TextButton",{Visible=false,Text="✓",TextColor3=accent,Font=Enum.Font.Gotham,TextSize=16,BackgroundColor3=Color3.fromRGB(37,37,40),BorderSizePixel=0,Position=UDim2.new(1,-27,0,3),Size=UDim2.fromOffset(27,28)},row)
   round(apply,8)
   box.Size=UDim2.new(.52,0,0,28)
   local lastCommitted=encoded
   local swatch
   local color=typeof(current)=="Color3" and current or type(current)=="table" and current.Color
   if typeof(color)=="Color3" then
    swatch=make("Frame",{BackgroundColor3=color,BorderSizePixel=0,Position=UDim2.new(.48,5,0,9),Size=UDim2.fromOffset(16,16)},row)
    round(swatch,5)
    box.Position=UDim2.new(.48,26,0,3) box.Size=UDim2.new(.52,-26,0,28)
   end
   local function commit()
    local ui=nativeUI()
    local previous=ui and ui.flags and ui.flags[flag]
    local ok,why=pcall(function() writeFlag(flag,parse(box.Text,previous)) end)
    if not ok then
     notify(tostring(why))
     local original=serialize(previous)
     if original then box.Text=original end
     animate(box,{BackgroundColor3=Color3.fromRGB(75,30,35)},.15)
    else lastCommitted=box.Text animate(box,{BackgroundColor3=Color3.fromRGB(28,28,30)},.15) end
   end
   connect(apply.Activated,commit)
   connect(box.FocusLost,function() if box.Text~=lastCommitted then commit() end end)
   table.insert(refreshers,function()
    if not box:IsFocused() then
     local ui=nativeUI()
     local value=ui and ui.flags and ui.flags[flag]
     local updated=serialize(value)
     if updated and box.Text~=updated then box.Text=updated lastCommitted=updated end
     if swatch then
      local c=typeof(value)=="Color3" and value or type(value)=="table" and value.Color
      if typeof(c)=="Color3" then swatch.BackgroundColor3=c end
     end
    end
   end)
   return true
  end
  local function applySearch()
   local query=searchBox.Text:lower()
   for _,item in ipairs(allCards) do
    if item.frame.Parent then
     local whole=query=="" or item.title:lower():find(query,1,true)~=nil
     local matches=0
     for _,row in ipairs(item.body:GetChildren()) do
      if row:IsA("GuiObject") then
       local searchable=row:GetAttribute("SearchText") or ""
       for _,child in ipairs(row:GetDescendants()) do
        if child:IsA("TextLabel") or child:IsA("TextButton") then searchable=searchable.." "..child.Text end
       end
       local show=whole or searchable:lower():find(query,1,true)~=nil
       row.Visible=show
       if show then matches=matches+1 end
      end
     end
     item.frame.Visible=whole or matches>0
     if query~="" then
      if item.beforeSearch==nil then item.beforeSearch=item.expanded() end
      if item.frame.Visible then item.expanded(true) end
     elseif item.beforeSearch~=nil then
      item.expanded(item.beforeSearch) item.beforeSearch=nil
     end
    end
   end
  end
  connect(searchBox:GetPropertyChangedSignal("Text"),applySearch)
  local descriptions={
   aimassist="adjusts aim assistance",silentaim="silent aim settings",triggerbot="fires when a target is in range",
   bullet_tracers="draws a tracer for fired bullets",bullet_impacts="shows bullet impact effects",camera_aspect="adjusts your aspect ratio",camera_fov="adjusts your camera field of view",
   esp="draws player information",esp_health="shows numeric health and health bars",esp_ammo="shows player ammunition",esp_box="draws boxes around players",esp_names="shows player names",esp_weapon="shows equipped weapon information",
   chams="highlights player models",atmosphere="controls atmosphere effects",cc="saturation, contrast, brightness and tint",bloom="controls the bloom effect",blur="controls background blur"
  }
  local function mainFlag(ui,prefix)
   local names={prefix.."_enabled"}
   if prefix=="silentaim" then names={"silentaim_enabled","silent_aim_enabled","silent_enabled"} end
   for _,flag in ipairs(names) do if type(ui.flags[flag])=="boolean" and type(ui.configflags[flag])=="function" then return flag end end
  end
  local function attachHeaderSwitch(body,flag)
   local holder=make("Frame",{Name="ModuleSwitch",BackgroundTransparency=1,Position=UDim2.new(1,-62,0,5),Size=UDim2.fromOffset(44,28)},body.Parent)
   liveToggle(holder,"",function() return nativeUI().flags[flag] end,function(on) writeFlag(flag,on) end)
   body:SetAttribute("MainFlag",flag)
  end
  local legitModules={}
  local legitSpecs={
   {id="silentaim",title="Silent Aim",column=1,order=1,description="curves your bullets to enemies",enabled={"silentaim_enabled","silent_aim_enabled","silent_enabled"},rows={
    {"fov",{"silentaim_fov","silent_aim_fov","silent_fov"}},
    {"draw fov",{"silentaim_draw_fov","silent_draw_fov"}},
    {"hit chance",{"silentaim_hitchance","silentaim_hit_chance","silent_hitchance"}},
    {"visible check",{"silentaim_visible_check","silentaim_visibility_check","silentaim_visiblecheck","silent_visible_check","silentaim_wall_check"}},
    {"manipulation",{"silentaim_manipulation","silent_manipulation"}},
    {"hit part",{"silentaim_part","silent_aim_part","silent_part"}},
   }},
   {id="aimassist",title="Aim Assist",column=2,order=1,description="fixes your bad aim",enabled={"aimassist_enabled"},rows={
    {"fov",{"aimassist_fov_deg","aimassist_fov"}},
    {"draw fov",{"aimassist_draw_fov"}},
    {"smoothness",{"aimassist_smoothness"}},
    {"reaction time",{"aimassist_reaction_time"}},
    {"target switch delay",{"aimassist_switch_delay","aimassist_target_switch_delay"}},
    {"sticky target",{"aimassist_sticky_target"}},
    {"aim method",{"aimassist_aim_method","aimassist_method","aimassist_pull_curve_preset"}},
    {"aim part",{"aimassist_part"}},
    {"visibility check",{"aimassist_visible_check"}},
    {"prediction",{"aimassist_prediction"}},
   }},
   {id="triggerbot",title="Triggerbot",column=1,order=2,description="shoots your gun for you",enabled={"triggerbot_enabled"},rows={
    {"reaction time",{"triggerbot_reaction_time"}},
    {"flashbang check",{"triggerbot_flashbang_check"}},
    {"scope check",{"triggerbot_scope_check"}},
   }},
  }
  local function availableFlag(ui,names)
   for _,flag in ipairs(names) do
    if ui.flags[flag]~=nil and type(ui.configflags[flag])=="function" then return flag end
   end
  end
  local function controlSlot(parent,flag,label,order)
   local slot=make("Frame",{Name=flag,BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=order or 0},parent)
   slot:SetAttribute("SearchText",flag.." "..label)
   local current=nativeUI().flags[flag]
   if type(current)=="boolean" then
    liveToggle(slot,label,function() return nativeUI().flags[flag] end,function(on) writeFlag(flag,on) end)
   else field(slot,flag,current,label) end
   return slot
  end
  local function buildLegit(ui)
   for _,spec in ipairs(legitSpecs) do
    local module=legitModules[spec.id]
    if not module then
     local body,dots=card("Legit",spec.column,spec.title,spec.description,true,true)
     body.Parent.LayoutOrder=spec.order
     make("Frame",{Name="HeaderDivider",BackgroundColor3=Color3.fromRGB(35,35,35),BorderSizePixel=0,Position=UDim2.fromOffset(16,60),Size=UDim2.new(1,-32,0,1)},body.Parent)
     local advanced=make("Frame",{Name="AdvancedSettings",Visible=false,BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=1000},body)
     make("UIListLayout",{Padding=UDim.new(0,2),SortOrder=Enum.SortOrder.LayoutOrder},advanced)
     local heading=make("TextLabel",{Text="additional settings",BackgroundTransparency=1,TextColor3=muted,Font=Enum.Font.Arial,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,Size=UDim2.new(1,0,0,27),LayoutOrder=-1},advanced)
     connect(dots.Activated,function() advanced.Visible=not advanced.Visible end)
     module={body=body,advanced=advanced,rows={},primary=nil,extraCount=0}
     legitModules[spec.id]=module
    end
    if not module.primary then
     local enabled=availableFlag(ui,spec.enabled)
     if enabled then
      attachHeaderSwitch(module.body,enabled)
      module.primary=enabled
      if not registered[enabled] then registered[enabled]=true nativeCount=nativeCount+1 end
     end
    end
    for order,row in ipairs(spec.rows) do
     if not module.rows[order] then
      local flag=availableFlag(ui,row[2])
      if flag then
       controlSlot(module.body,flag,row[1],order)
       module.rows[order]=flag
       if not registered[flag] then registered[flag]=true nativeCount=nativeCount+1 end
      end
     end
    end
   end
  end
  local function scanNative()
   local ui=nativeUI()
   if not ui or type(ui.flags)~="table" or type(ui.configflags)~="table" then return end
   buildLegit(ui)
   local flags={}
   for flag,setter in pairs(ui.configflags) do
    if type(flag)=="string" and type(setter)=="function" and not registered[flag] and not flag:match("^%d+$") and ui.flags[flag]~=nil then
     if not flag:match("^avoid_") and not flag:match("^ffa_") and not flag:match("^weapons_hud_") then table.insert(flags,flag) end
    end
   end
   table.sort(flags)
   local batch=0
   for _,flag in ipairs(flags) do
    if stopped then return end
    local current=ui.flags[flag]
    if type(current)=="boolean" or serialize(current) then
     local tab=classify(flag)
     local prefix,moduleTitle=moduleFor(flag)
     if tab=="Legit" then
      local module=legitModules[prefix] or legitModules.aimassist
      module.extraCount=module.extraCount+1
      local title=words(flag:gsub("^"..prefix.."_?",""))
      if prefix~="aimassist" and prefix~="silentaim" and prefix~="triggerbot" then title=moduleTitle.." / "..title end
      controlSlot(module.advanced,flag,title,module.extraCount)
     else
      local key=tab..":"..prefix
      local body=groups[key]
      if not body then
       counts[tab]=(counts[tab] or 0)+1
       local primary=mainFlag(ui,prefix)
       local enabled=primary and ui.flags[primary]==true or false
       body=card(tab,counts[tab]%2==1 and 1 or 2,moduleTitle,descriptions[prefix] or "module settings",enabled)
       groups[key]=body
       if primary then attachHeaderSwitch(body,primary) end
      end
      local localName=flag:gsub("^"..prefix.."_?","")
      local title=words(localName)
      if title=="" then title=words(flag) end
      if flag==body:GetAttribute("MainFlag") then
      elseif type(current)=="boolean" then
       liveToggle(body,title,function() return nativeUI().flags[flag] end,function(on) writeFlag(flag,on) end)
      else field(body,flag,current,title) end
     end
     registered[flag]=true nativeCount=nativeCount+1
     batch=batch+1 if batch%20==0 then task.wait() end
    end
   end
   brand.Text="LILAC / CUSTOM  ·  "..nativeCount.." controls"
   if searchBox.Text~="" then applySearch() end
  end
  local built={}
  local function bridge(key)
   local store=getgenv().__lilac_custom_menu_bridge
   local module=type(store)=="table" and store[key]
   if not module or not module.alive() then error("Plugin is not loaded: "..key) end
   return module
  end
  local function buildPlugin(key,module)
   if built[key] and built[key].module==module then return end
   if built[key] then built[key].body.Parent:Destroy() end
   local body
   if key=="hopper" then
    body=card("Plugins",1,"FFA Server Hopper","controls your installed hopper",true)
    liveToggle(body,"Auto hop",function() return bridge(key).getEnabled() end,function(on) bridge(key).setEnabled(on) end)
    slider(body,"Hop below players",2,50,module.getMinimum(),"",function(v) bridge(key).setMinimum(v) end)
    action(body,"Bind current FFA place",function() bridge(key).bind() notify("Current place bound to hopper") end)
    action(body,"Server Hop",function() bridge(key).hop() end)
    action(body,"Rejoin Same Server",function() bridge(key).rejoin() end)
   elseif key=="avoid" then
    body=card("Plugins",2,"Ragebot Avoid Players","controls your installed avoid list",true)
    liveToggle(body,"Enable avoid list",function() return bridge(key).getEnabled() end,function(on) bridge(key).setEnabled(on) end)
    local seen={}
    local function add(p)
     if p==player or seen[p.UserId] or stopped or not body.Parent then return end
     seen[p.UserId]=true
     liveToggle(body,"Avoid @"..p.Name,function() return bridge(key).getAvoided(p.UserId) end,function(on) bridge(key).setAvoided(p,on) end)
    end
    for _,p in ipairs(Players:GetPlayers()) do add(p) end
    connect(Players.PlayerAdded,add)
   elseif key=="hud" then
    body=card("Plugins",1,"Target Weapons HUD","controls your installed weapons HUD",true)
    liveToggle(body,"Show weapons HUD",function() return bridge(key).getEnabled() end,function(on) bridge(key).setEnabled(on) end)
    action(body,"Next Player",function() bridge(key).nextPlayer() end)
    action(body,"Copy Report",function() bridge(key).copy() end)
   end
   if body then built[key]={module=module,body=body} end
  end
  local function syncNativeVisibility()
   local blocked=nativeMenuOpen()
   if blocked~=blockedByNative then
    blockedByNative=blocked
    gui.Enabled=not blocked
    if blocked then
     if tweens[blur] then tweens[blur]:Cancel() end
     blur.Size=0
    else updateBlur() end
   end
  end
  blockedByNative=nativeMenuOpen()
  gui.Enabled=not blockedByNative
  connect(RunService.RenderStepped,syncNativeVisibility)
  local mobileToggle
  local function setVisible(on)
   visible=on
   if mobileToggle then mobileToggle.Text=on and "HIDE MENU" or "OPEN MENU" end
   syncNativeVisibility() updateBlur()
   if on and blockedByNative then notify("Custom menu is queued. Close Lilac's native menu to show it.") end
   if on then window.Visible=true end
   animate(window,{GroupTransparency=on and 0 or 1},.24)
   task.delay(.26/math.max(.25,speed),function() if not stopped and not visible then window.Visible=false end end)
  end
  connect(close.Activated,function() setVisible(false) end)
  mobileToggle=make("TextButton",{Name="MobileMenuToggle",Text=visible and "HIDE MENU" or "OPEN MENU",Font=Enum.Font.GothamSemibold,TextSize=12,TextColor3=text,BackgroundColor3=Color3.fromRGB(23,23,27),BorderSizePixel=0,AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,10),Size=UDim2.fromOffset(142,34),ZIndex=30,AutoButtonColor=false,Visible=Input.TouchEnabled},gui)
  round(mobileToggle,17)
  local mobileStroke=make("UIStroke",{Color=accent,Thickness=1,Transparency=.42},mobileToggle)
  connect(mobileToggle.MouseEnter,function() animate(mobileToggle,{BackgroundColor3=Color3.fromRGB(39,39,45)},.14) end)
  connect(mobileToggle.MouseLeave,function() animate(mobileToggle,{BackgroundColor3=Color3.fromRGB(23,23,27)},.14) end)
  connect(mobileToggle.Activated,function() setVisible(not visible) end)
  connect(Input.InputBegan,function(input,processed)
   if input~=lastBindingInput and not captureBinding and not processed and not Input:GetFocusedTextBox() and input.KeyCode==Enum.KeyCode.F8 then setVisible(not visible) end
  end)
  local dragging,dragStart,startPosition,touch
  nav.Active=true
  connect(nav.InputBegan,function(input)
   if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
    dragging=true dragStart=input.Position startPosition=window.Position touch=input.UserInputType==Enum.UserInputType.Touch and input or nil
   end
  end)
  connect(Input.InputChanged,function(input)
   if dragging and ((touch and input==touch) or (not touch and input.UserInputType==Enum.UserInputType.MouseMovement)) then
    local delta=input.Position-dragStart
    local camera=workspace.CurrentCamera
    if camera then
     local viewport=camera.ViewportSize
     local half=window.AbsoluteSize/2
     local x=startPosition.X.Scale*viewport.X+startPosition.X.Offset+delta.X
     local y=startPosition.Y.Scale*viewport.Y+startPosition.Y.Offset+delta.Y
     window.Position=UDim2.fromOffset(math.clamp(x,half.X+12,math.max(half.X+12,viewport.X-half.X-12)),math.clamp(y,half.Y+12,math.max(half.Y+12,viewport.Y-half.Y-12)))
    end
   end
  end)
  connect(Input.InputEnded,function(input) if (touch and input==touch) or (not touch and input.UserInputType==Enum.UserInputType.MouseButton1) then dragging=false touch=nil end end)
  local section=api.ui:addsection({name="Animated Pill Menu",side="right"})
  section:toggle({name="Show custom menu (F8)",default=true,callback=setVisible})
  local originalUnload=api.unload
  api.unload=function(...)
   stopped=true
   for _,c in ipairs(connections) do c:Disconnect() end
   for _,t in pairs(tweens) do t:Cancel() end
   if cameraConnection then cameraConnection:Disconnect() end
   gui:Destroy() blur:Destroy() colorEffect:Destroy()
   return originalUnload(...)
  end
  task.spawn(function()
   local builtNative=false
   while not stopped do
    if not builtNative then
     local root=type(getgenv)=="function" and getgenv().lilac
     local tabsList=root and root.app and root.app.window and root.app.window.tabs
     if type(tabsList)=="table" then
      for _,tab in ipairs(tabsList) do
       if type(tab.buildifneeded)=="function" then pcall(function() tab:buildifneeded() end) end
       task.wait()
       if stopped then return end
      end
      builtNative=true
     end
    end
    local scanOk,scanError=pcall(scanNative)
    if not scanOk then warn("[Native control bridge] "..tostring(scanError)) end
    local store=getgenv().__lilac_custom_menu_bridge
    if type(store)=="table" then
     for _,key in ipairs({"hopper","avoid","hud"}) do
      local module=store[key]
      if module and module.alive() then
       local ok,why=pcall(buildPlugin,key,module)
       if not ok and not built[key] then warn("[Custom Menu plugin bridge] "..tostring(why)) end
      end
     end
    end
    for _,refresh in ipairs(refreshers) do pcall(refresh) end
    task.wait(.6)
   end
  end)
  window.GroupTransparency=1 animate(window,{GroupTransparency=0},.4) updateBlur()
  notify(Input.TouchEnabled and "Custom menu loaded. Use the top button or F8 to toggle it." or "Custom menu loaded. F8 toggles it. It hides while Lilac's native menu is open.")
 end,
}









