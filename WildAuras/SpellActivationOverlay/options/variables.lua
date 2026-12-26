local AddonName,WA=...
local SAO=WA.SAOCore
function SAO.ApplyAllVariables(self)
self:ApplySpellAlertOpacity(true)
self:ApplySpellAlertGeometry()
self:ApplySpellAlertTimer()
self:ApplySpellAlertSound()
self:ApplyGlowingButtonsToggle()
end
function SAO.ApplySpellAlertOpacity(self,enableChanged)
WildAurasSAOContainerFrame:SetShown(WildAurasSAODB.alert.enabled)
WildAurasSAOContainerFrame:SetAlpha(WildAurasSAODB.alert.opacity)
if enableChanged then
SAO:ForEachBucket(function(bucket) bucket:checkOption() end)
end
end
function SAO.ApplySpellAlertGeometry(self)
WildAurasSAOAddonFrame.scale=WildAurasSAODB.alert.scale
WildAurasSAOAddonFrame.offset=WildAurasSAODB.alert.offset
WildAurasSAOAddonFrame.center=WildAurasSAODB.alert.center
WildAurasSAO_OnChangeGeometry(WildAurasSAOAddonFrame)
end
function SAO.ApplySpellAlertTimer(self)
local countdown=WildAurasSAODB.alert.countdown
WildAurasSAOAddonFrame.useVisualCountdown=countdown.visual~=0
WildAurasSAOAddonFrame.textCountdownScale=countdown.text
WildAurasSAOAddonFrame.useTimer=countdown.visual~=0 or countdown.text > 0
WildAurasSAO_OnChangeTimerVisibility(WildAurasSAOAddonFrame)
SAO.AuraContainer:setCountdown({visualEnabled=countdown.visual~=0,textScale=countdown.text})
end
function SAO.ApplySpellAlertSound(self)
local useSound=WildAurasSAODB.alert.sound~=0
WildAurasSAOAddonFrame.useSound=useSound
WildAurasSAO_OnChangeSoundToggle(WildAurasSAOAddonFrame)
SAO.AuraSoundLibrary:setGlobalEnabled(useSound)
end
function SAO.ApplyGlowingButtonsToggle(self)
self:ForEachBucket(function(bucket)
bucket:reset()
bucket.trigger:manualCheckAll()
bucket:checkOption()
end)
end
