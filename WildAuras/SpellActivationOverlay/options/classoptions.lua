local AddonName,WA=...
local SAO=WA.SAOCore
local OptionLinks={}
local function createOptionFor(classFile,optionType,auraID,id)
local default=true
if (SAO.defaults.classes[classFile] and SAO.defaults.classes[classFile][optionType] and SAO.defaults.classes[classFile][optionType][auraID])then
default=SAO.defaults.classes[classFile][optionType][auraID][id]
end
if (not WildAurasSAODB.classes)then
WildAurasSAODB.classes={[classFile]={[optionType]={[auraID]={[id]=default}}}}
elseif (not WildAurasSAODB.classes[classFile])then
WildAurasSAODB.classes[classFile]={[optionType]={[auraID]={[id]=default}}}
elseif (not WildAurasSAODB.classes[classFile][optionType])then
WildAurasSAODB.classes[classFile][optionType]={[auraID]={[id]=default}}
elseif (not WildAurasSAODB.classes[classFile][optionType][auraID])then
WildAurasSAODB.classes[classFile][optionType][auraID]={[id]=default}
elseif (type (WildAurasSAODB.classes[classFile][optionType][auraID][id])=="nil")then
WildAurasSAODB.classes[classFile][optionType][auraID][id]=default
end
end
local function setSelectBoxEnabled(sb,enabled)
if (sb)then
local currentText=UIDropDownMenu_GetText(sb)
if (enabled)then
UIDropDownMenu_EnableDropDown(sb)
if (currentText and currentText~="")then
UIDropDownMenu_SetText(sb,currentText:gsub(":127:127:127|t",":255:255:255|t"))
end
else
UIDropDownMenu_DisableDropDown(sb)
if (currentText and currentText~="")then
UIDropDownMenu_SetText(sb,currentText:gsub(":255:255:255|t",":127:127:127|t"))
end
end
end
end
local function setSelectBoxValue(sb,subValues,value)
if (sb)then
if (value)then
sb.currentValue=value
for _,obj in ipairs(subValues)do
if (obj.value==value)then
UIDropDownMenu_SetText(sb,obj.text)
break
end
end
else
local currentText=UIDropDownMenu_GetText(sb)
if not currentText or currentText=="" then
sb.currentValue=subValues[1].value
UIDropDownMenu_SetText(sb,subValues[1].text)
end
end
end
end
local function refreshOption(classFile,optionType,auraID,id)
local bucket=SAO:GetBucketBySpellID(auraID)
if bucket then
bucket:reset()
bucket.trigger:manualCheckAll()
bucket:checkOption()
end
end
local function createSelectBox(self,cb,classFile,optionType,auraID,id,subValues,onChange)
local sb=CreateFrame("Frame", "OptionSubValues_"..optionType.."_"..auraID.."_"..id,WildAurasSAOOptionsPanel, "UIDropDownMenuTemplate")
UIDropDownMenu_Initialize(sb,function()
local info=UIDropDownMenu_CreateInfo()
info.func=function(self,arg1)
setSelectBoxValue(sb,subValues,arg1)
WildAurasSAODB.classes[classFile][optionType][auraID][id]=arg1
if onChange and onChange(arg1)then
refreshOption(classFile,optionType,auraID,id)
end
CloseDropDownMenus()
end
for _,obj in ipairs(subValues)do
info.text=obj.text
info.arg1=obj.value
info.checked=WildAurasSAODB.classes[classFile][optionType][auraID][id]==obj.value
UIDropDownMenu_AddButton(info)
end
end)
local widestText=4
for _,obj in ipairs(subValues)do
if (obj.width > widestText)then
widestText=obj.width
end
end
UIDropDownMenu_SetWidth(sb,widestText*8+12)
setSelectBoxValue(sb,subValues,WildAurasSAODB.classes[classFile][optionType][auraID][id])
sb:SetPoint("TOP",cb, "TOP",0,4)
sb:SetPoint("LEFT",cb.Text, "RIGHT",-12,0)
return sb
end
function SAO.AddOption(self,optionType,auraID,id,subValues,applyTextFunc,testFunc,firstAnchor,infoTooltip,onChange)
local classFile=self.CurrentClass.Intrinsics[2]
local cb=CreateFrame("CheckButton",nil,WildAurasSAOOptionsPanel, "InterfaceOptionsCheckButtonTemplate")
local sb
if (type(subValues)=='table')then
sb=createSelectBox(self,cb,classFile,optionType,auraID,id,subValues,onChange)
end
cb.ApplyText=applyTextFunc
cb.ApplyParentEnabling=function()
local retryApplyText
if (WildAurasSAODB[optionType].enabled)then
cb:SetEnabled(true)
retryApplyText=cb:ApplyText()
setSelectBoxEnabled(sb,cb:GetChecked())
else
cb:SetEnabled(false)
retryApplyText=cb:ApplyText()
setSelectBoxEnabled(sb,false)
end
if type(retryApplyText)=='function' then
retryApplyText(function()
cb:ApplyText()
end)
end
end
cb.ApplyValue=function()
createOptionFor(classFile,optionType,auraID,id)
local value=WildAurasSAODB.classes[classFile][optionType][auraID][id]
cb:SetChecked(not not value)
setSelectBoxEnabled(sb,not not value and WildAurasSAODB[optionType].enabled)
setSelectBoxValue(sb,subValues,value)
if onChange and onChange(value)then
refreshOption(classFile,optionType,auraID,id)
end
end
cb:ApplyParentEnabling()
cb:ApplyValue()
cb:SetScript("PostClick",function()
local checked=cb:GetChecked()
if (sb)then
WildAurasSAODB.classes[classFile][optionType][auraID][id]=checked and sb.currentValue
setSelectBoxEnabled(sb,checked)
else
WildAurasSAODB.classes[classFile][optionType][auraID][id]=checked
end
if onChange then
onChange(WildAurasSAODB.classes[classFile][optionType][auraID][id])
end
refreshOption(classFile,optionType,auraID,id)
end)
cb:SetSize(20,20)
if (testFunc)then
cb.hoverFrame=CreateFrame("Frame",nil,cb)
cb.hoverFrame:SetAllPoints()
cb.hoverFrame:SetPoint("RIGHT",cb.Text, "RIGHT")
cb.hoverFrame:SetScript("OnEnter",function() testFunc(true,cb,sb) end)
cb.hoverFrame:SetScript("OnLeave",function() testFunc(false) end)
cb.hoverFrame:SetMouseClickEnabled(false)
end
if (type(WildAurasSAOOptionsPanel.additionalCheckboxes[optionType])=="nil")then
cb:SetPoint("TOPLEFT",firstAnchor.frame, "BOTTOMLEFT",firstAnchor.xOffset or 0,firstAnchor.yOffset or 0)
WildAurasSAOOptionsPanel.additionalCheckboxes[optionType]={cb}
else
local nbCheckboxes=#WildAurasSAOOptionsPanel.additionalCheckboxes[optionType]
local lastCheckBox=WildAurasSAOOptionsPanel.additionalCheckboxes[optionType][nbCheckboxes]
local superPackGlow=SAO.IsProject(SAO.MOP) and select(2,UnitClass("player"))=="PALADIN"
local maxNbGlowPerColumn=SAO:CanReport() and 13 or 14
if superPackGlow and optionType=="glow" then
maxNbGlowPerColumn=maxNbGlowPerColumn + 2
end
local yPackOffset=superPackGlow and optionType=="glow" and 3 or 0
if optionType~="glow" or nbCheckboxes~=maxNbGlowPerColumn then
cb:SetPoint("TOPLEFT",lastCheckBox, "BOTTOMLEFT",0,yPackOffset)
else
local firstCb=WildAurasSAOOptionsPanel.additionalCheckboxes[optionType][1]
firstCb:SetPoint("TOPLEFT",firstAnchor.frame, "BOTTOMLEFT",(firstAnchor.xOffset or 0) - 32,firstAnchor.yOffset or 0)
cb:SetPoint("TOPLEFT",firstAnchor.frame, "BOTTOMLEFT",(firstAnchor.xOffset or 0) + 320,firstAnchor.yOffset or 0)
end
table.insert(WildAurasSAOOptionsPanel.additionalCheckboxes[optionType],cb)
if optionType=="alert" and #WildAurasSAOOptionsPanel.additionalCheckboxes[optionType]==12 then
WildAurasSAOOptionsPanelSpellAlertVsGlowingButtonsDivider:SetWidth(256)
end
end
if (infoTooltip)then
local infoIcon=CreateFrame("Frame",nil,cb)
infoIcon:SetPoint("TOP",cb, "TOP",0,-2)
infoIcon:SetPoint("RIGHT",cb, "LEFT",-2,0)
infoIcon:SetSize(16,16)
local infoIconTexture=infoIcon:CreateTexture(nil, "OVERLAY")
infoIconTexture:SetAllPoints()
infoIconTexture:SetTexture(infoTooltip.icon)
infoIconTexture:SetTexCoord(0.08,0.92,0.08,0.92)
infoIcon:SetScript("OnEnter",function()
GameTooltip:SetOwner(infoIcon, "ANCHOR_RIGHT")
GameTooltip:SetText(infoTooltip.text,nil,nil,nil,nil,true)
GameTooltip:Show()
end)
infoIcon:SetScript("OnLeave",function()
GameTooltip:Hide()
end)
end
return cb,sb
end
function SAO:AddOptionLink(optionType,srcAuraID,dstAuraID)
if (not OptionLinks)then
OptionLinks={[optionType]={[dstAuraID]=srcAuraID}}
elseif (not OptionLinks[optionType])then
OptionLinks[optionType]={[dstAuraID]=srcAuraID}
else
OptionLinks[optionType][dstAuraID]=srcAuraID
end
end
function SAO:GetOptionsForAura(optionType,auraID)
if (self.CurrentClass)then
local classFile=self.CurrentClass.Intrinsics[2]
local classOptions=WildAurasSAODB and WildAurasSAODB.classes and WildAurasSAODB.classes[classFile]
if (classOptions and classOptions[optionType])then
if (OptionLinks and OptionLinks[optionType] and OptionLinks[optionType][auraID])then
return classOptions[optionType][OptionLinks[optionType][auraID]]
else
return classOptions[optionType][auraID]
end
end
end
end
