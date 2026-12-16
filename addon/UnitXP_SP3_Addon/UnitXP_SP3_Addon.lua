--[[
    UnitXP Service Pack 3 Lua Addon

    By allfox, and the thankful community
]]
-- These are SavedVariables declared by the addon's TOC.
-- Do not assign nil here, as that can overwrite saved values.
-- UnitXP_SP3_Addon and UnitXP_SP3_Icon are intentionally left untouched.

local function UnitXP_SP3_Print(msg)
    if not DEFAULT_CHAT_FRAME then
        return;
    end
    DEFAULT_CHAT_FRAME:AddMessage(tostring(msg));
end

-- Bindings
BINDING_HEADER_UNITXPSP3TARGETING = "UnitXP SP3";
BINDING_NAME_UNITXPSP3NEARESTENEMY = "Nearest Enemy";
BINDING_NAME_UNITXPSP3TARGETMOSTHP = "The enemy with most HP";
BINDING_NAME_UNITXPSP3WORLDBOSS = "World Boss";
BINDING_NAME_UNITXPSP3NEXTMARKER = "Next Target Marker";
BINDING_NAME_UNITXPSP3PREVIOUSMARKER = "Previous Target Marker";
BINDING_NAME_UNITXPSP3NEXTENEMY = "Next Enemy";
BINDING_NAME_UNITXPSP3PREVIOUSENEMY = "Previous Enemy";
BINDING_NAME_UNITXPSP3NEXTMELEE = "Next Enemy Prioritizing Melee";
BINDING_NAME_UNITXPSP3PREVIOUSMELEE = "Previous Enemy Prioritizing Melee";
BINDING_NAME_UNITXPSP3RAISECAMERA = "Raise Camera";
BINDING_NAME_UNITXPSP3LOWERCAMERA = "Lower Camera";
BINDING_NAME_UNITXPSP3LEFTCAMERA = "Left Camera";
BINDING_NAME_UNITXPSP3RIGHTCAMERA = "Right Camera";
BINDING_NAME_UNITXPSP3RESETCAMERA = "Reset Camera";
BINDING_NAME_UNITXPSP3TOGGLEMODERNNAMEPLATEDISTANCE = "Toggle Proper Nameplates Behavior";
BINDING_NAME_UNITXPSP3TOGGLEPRIORITIZETARGETNAMEPLATE = "Toggle Prioritize Target Nameplate";
BINDING_NAME_UNITXPSP3TOGGLEPRIORITIZEMARKEDNAMEPLATE = "Toggle Prioritize Marked Nameplate";

local UNITXPSP3TOOLTIP = "UnitXP SP3 is running";

local libIcon = LibStub("LibDBIcon-1.0");
local libData = LibStub("LibDataBroker-1.1");
local skipUpdateMessage = false;
local original_CombatText_AddMessage = nil;

function UnitXP_SP3_OnLoad()
    xpsp3Frame:RegisterEvent("ADDON_LOADED");
end

local function UnitXP_SP3_flashTaskbarIcon()
    local test, result = pcall(UnitXP, "notify", "taskbarIcon");

    if not test then
        if not skipUpdateMessage then
            skipUpdateMessage = true;
            UnitXP_SP3_Print(
                "UnitXP_SP3.dll failed to execute \"notify taskbarIcon\". You might need to update UnitXP_SP3.dll to support this method.");
        end
        return nil;
    end

    return result;
end

local function UnitXP_SP3_playSystemDefaultSound()
    local test, result = pcall(UnitXP, "notify", "systemSound", "SystemDefault");

    if not test then
        if not skipUpdateMessage then
            skipUpdateMessage = true;
            UnitXP_SP3_Print(
                "UnitXP_SP3.dll failed to execute \"notify systemSound\". You might need to update UnitXP_SP3.dll to support this method.");
        end
        return nil;
    end

    return result;
end

local function UnitXP_SP3_FPScap(cap)
    local test, result = pcall(UnitXP, "FPScap", cap);

    if not test then
        if not skipUpdateMessage then
            skipUpdateMessage = true;
            UnitXP_SP3_Print(
                "UnitXP_SP3.dll failed to execute \"FPScap\". You might need to update UnitXP_SP3.dll to support this method.");
        end
        return UnitXP_SP3_Addon["FPScap"];
    end

    UnitXP_SP3_Addon["FPScap"] = result;
    return UnitXP_SP3_Addon["FPScap"];
end

local function UnitXP_SP3_backgroundFPScap(cap)
    local test, result = pcall(UnitXP, "backgroundFPScap", cap);

    if not test then
        if not skipUpdateMessage then
            skipUpdateMessage = true;
            UnitXP_SP3_Print(
                "UnitXP_SP3.dll failed to execute \"backgroundFPScap\". You might need to update UnitXP_SP3.dll to support this method.");
        end
        return UnitXP_SP3_Addon["backgroundFPScap"];
    end

    UnitXP_SP3_Addon["backgroundFPScap"] = result;
    return UnitXP_SP3_Addon["backgroundFPScap"];
end

local function UnitXP_SP3_setTargetingRangeConeFactor(factor)
    local test, result = pcall(UnitXP, "target", "rangeCone", factor);

    if not test then
        if not skipUpdateMessage then
            skipUpdateMessage = true;
            UnitXP_SP3_Print(
                "UnitXP_SP3.dll failed to execute \"target rangeCone\". You might need to update UnitXP_SP3.dll to support this method.");
        end
        return UnitXP_SP3_Addon["targetingRangeConeFactor"];
    end

    UnitXP_SP3_Addon["targetingRangeConeFactor"] = result;
    return UnitXP_SP3_Addon["targetingRangeConeFactor"];
end

local function UnitXP_SP3_setModernNameplateDistance(enable)
    local test, result = pcall(UnitXP, "modernNameplateDistance", enable);

    if not test then
        if not skipUpdateMessage then
            skipUpdateMessage = true;
            UnitXP_SP3_Print(
                "UnitXP_SP3.dll failed to execute \"modernNameplateDistance\". You might need to update UnitXP_SP3.dll to support this method.");
        end
        return false;
    end
    return result;
end

local function UnitXP_SP3_setNameplateRange(yards)
    yards = tonumber(yards) or 20;
    if yards < 1 then yards = 1;
    elseif yards > 41 then yards = 41; end
    yards = math.floor(yards + 0.5);

    local test, result = pcall(UnitXP, "nameplateRange", yards);
    if not test then
        if not skipUpdateMessage then
            skipUpdateMessage = true;
            UnitXP_SP3_Print(
                'UnitXP_SP3.dll failed to execute "nameplateRange". Update UnitXP_SP3.dll to support custom nameplate range.');
        end
        return UnitXP_SP3_Addon["nameplateRange"] or 20;
    end

    UnitXP_SP3_Addon["nameplateRange"] = result;
    return result;
end

local function UnitXP_SP3_setHideEXPtext(enable)
    local test, result = pcall(UnitXP, "hideEXPtext", enable);

    if not test then
        if not skipUpdateMessage then
            skipUpdateMessage = true;
            UnitXP_SP3_Print(
                "UnitXP_SP3.dll failed to execute \"hideEXPtext\". You might need to update UnitXP_SP3.dll to support this method.");
        end
        return false;
    end
    return result;
end

function UnitXP_SP3_detoured_CombatText_AddMessage(message, scrollFunction, r, g, b, displayType, isStaggered)
    if UnitXP_SP3_Addon["combatTextSP3"] then
        -- Reported by Heallios
        -- Super WoW/API is also hooking CombatText_AddMessage to process the message doing a GUID to name conversion.
        -- However as UnitXP_SP3 would not call underlying function when using its own combat text facility, this conversion would be skipped.
        -- For now, we copy pasTA Super WoW/API conversion code.
        if SUPERWOW_VERSION then
            message = gsub(message, "(%s%[)(0x%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x)(%])", function(bracket1, hex, bracket2)
                if UnitIsUnit(hex, "player") then
                    return nil;
                else
                    return " [" .. UnitName(hex) .. "]";
                end
            end);
        end

        if displayType == "crit" then
            pcall(UnitXP, "addCombatText", "crit", message, r, g, b);
        else
            if COMBAT_TEXT_FLOAT_MODE == "1" then
                pcall(UnitXP, "addCombatText", "normal", message, r, g, b);
            elseif COMBAT_TEXT_FLOAT_MODE == "2" then
                pcall(UnitXP, "addCombatText", "downward", message, r, g, b);
            else
                pcall(UnitXP, "addCombatText", "arc", message, r, g, b);
            end
        end
        return nil;
    else
        if original_CombatText_AddMessage ~= nil then
            return original_CombatText_AddMessage(message, scrollFunction, r, g, b, displayType, isStaggered);
        end
    end
end

local function UnitXP_SP3_combatTextSP3_debugText()
    local test, result, scene_isEnabled = pcall(UnitXP, "combatTextSP3", "debugText");
    if not test then
        if not skipUpdateMessage then
            skipUpdateMessage = true;
            UnitXP_SP3_Print(
                "UnitXP_SP3.dll failed to execute \"combatTextSP3 debugText\". You might need to update UnitXP_SP3.dll to support this method.");
        end
        return false;
    end

    UnitXP_SP3_Print("UnitXP_SP3 floating combat text debug: " .. result);
end

local function UnitXP_SP3_combatTextSP3(enable)
    local test, result, scene_isEnabled = pcall(UnitXP, "combatTextSP3", enable);

    if not test then
        if not skipUpdateMessage then
            skipUpdateMessage = true;
            UnitXP_SP3_Print(
                "UnitXP_SP3.dll failed to execute \"combatTextSP3\". You might need to update UnitXP_SP3.dll to support this method.");
        end
        return false;
    end

    if type(result) ~= "boolean" then
        result = false;
        UnitXP_SP3_Print(
            "UnitXP_SP3.dll failed to execute \"combatTextSP3\". You might need to update UnitXP_SP3.dll to support this method.");
    end

    if type(scene_isEnabled) == "boolean" and scene_isEnabled == false then
        UnitXP_SP3_combatTextSP3_debugText();
    end

    return result;
end

local function UnitXP_SP3_combatTextSP3_fontSize(size)
    local test, result, scene_isEnabled = pcall(UnitXP, "combatTextSP3", "setFontSize", size);

    if not test then
        if not skipUpdateMessage then
            skipUpdateMessage = true;
            UnitXP_SP3_Print(
                "UnitXP_SP3.dll failed to execute \"combatTextSP3 setFontSize\". You might need to update UnitXP_SP3.dll to support this method.");
        end
        return UnitXP_SP3_Addon["combatTextSP3_fontSize"];
    end

    if type(result) ~= "number" then
        result = 40;
        UnitXP_SP3_Print(
            "UnitXP_SP3.dll failed to execute \"combatTextSP3 setFontSize\". You might need to update UnitXP_SP3.dll to support this method.");
    end

    if type(scene_isEnabled) == "boolean" and scene_isEnabled == false then
        UnitXP_SP3_combatTextSP3_debugText();
    end

    UnitXP_SP3_Addon["combatTextSP3_fontSize"] = result;
    return UnitXP_SP3_Addon["combatTextSP3_fontSize"];
end

-- wow_turbo picks a face by font file name, not family name. FRIZQT__ is the
-- client's own Friz Quadrata, which it reads from the game archives.
local UNITXP_SP3_DEFAULT_FONT = "FRIZQT__";
-- The family name earlier versions saved; it matches no file name.
local UNITXP_SP3_LEGACY_FONT = "Friz Quadrata TT";

local function UnitXP_SP3_combatTextSP3_fontName(name)
    if name == nil or string.find(tostring(name), "^%s*$") then
        name = UNITXP_SP3_DEFAULT_FONT;
    end
    local test, result, scene_isEnabled = pcall(UnitXP, "combatTextSP3", "setFontName", name);

    if not test then
        if not skipUpdateMessage then
            skipUpdateMessage = true;
            UnitXP_SP3_Print(
                "UnitXP_SP3.dll failed to execute \"combatTextSP3 setFontName\". You might need to update UnitXP_SP3.dll to support this method.");
        end
        return UnitXP_SP3_Addon["combatTextSP3_fontName"];
    end

    if type(result) ~= "string" then
        result = UNITXP_SP3_DEFAULT_FONT;
        UnitXP_SP3_Print(
            "UnitXP_SP3.dll failed to execute \"combatTextSP3 setFontName\". You might need to update UnitXP_SP3.dll to support this method.");
    end

    if type(scene_isEnabled) == "boolean" and scene_isEnabled == false then
        UnitXP_SP3_combatTextSP3_debugText();
    end

    UnitXP_SP3_Addon["combatTextSP3_fontName"] = result;
    return UnitXP_SP3_Addon["combatTextSP3_fontName"];
end

local function UnitXP_SP3_combatTextSP3_nameplateHeight(size)
    local test, result, scene_isEnabled = pcall(UnitXP, "combatTextSP3", "setNameplateHeight", size);

    if not test then
        if not skipUpdateMessage then
            skipUpdateMessage = true;
            UnitXP_SP3_Print(
                "UnitXP_SP3.dll failed to execute \"combatTextSP3 setNameplateHeight\". You might need to update UnitXP_SP3.dll to support this method.");
        end
        return UnitXP_SP3_Addon["combatTextSP3_nameplateHeight"];
    end

    if type(result) ~= "number" then
        result = 55;
        UnitXP_SP3_Print(
            "UnitXP_SP3.dll failed to execute \"combatTextSP3 setNameplateHeight\". You might need to update UnitXP_SP3.dll to support this method.");
    end

    if type(scene_isEnabled) == "boolean" and scene_isEnabled == false then
        UnitXP_SP3_combatTextSP3_debugText();
    end

    UnitXP_SP3_Addon["combatTextSP3_nameplateHeight"] = result;
    return UnitXP_SP3_Addon["combatTextSP3_nameplateHeight"];
end

local function UnitXP_SP3_setPrioritizeTargetNameplate(enable)
    local test, result = pcall(UnitXP, "prioritizeTargetNameplate", enable);

    if not test then
        if not skipUpdateMessage then
            skipUpdateMessage = true;
            UnitXP_SP3_Print(
                "UnitXP_SP3.dll failed to execute \"prioritizeTargetNameplate\". You might need to update UnitXP_SP3.dll to support this method.");
        end
        return false;
    end
    return result;
end

-- Hide/deprioritize the currently selected target's nameplate.
-- Requires a UnitXP SP3 DLL build that implements this command.
local function UnitXP_SP3_setDeprioritizeTargetNameplate(enable)
    local test, result = pcall(UnitXP, "deprioritizeTargetNameplate", enable);

    if not test then
        if not skipUpdateMessage then
            skipUpdateMessage = true;
            UnitXP_SP3_Print(
                'UnitXP_SP3.dll failed to execute "deprioritizeTargetNameplate". ' ..
                'The DLL must support this command.');
        end
        return false;
    end
    return result;
end

-- Configure the delay before hiding the selected target's nameplate.
local function UnitXP_SP3_setDeprioritizeTargetNameplateDelay(seconds)
    if type(seconds) ~= "number" then seconds = 3; end
    if seconds < 0 then seconds = 0;
    elseif seconds > 60 then seconds = 60; end
    local test, result = pcall(UnitXP, "deprioritizeTargetNameplateDelay", seconds);
    if not test or type(result) ~= "number" then
        if not skipUpdateMessage then
            skipUpdateMessage = true;
            UnitXP_SP3_Print(
                'UnitXP_SP3.dll failed to execute "deprioritizeTargetNameplateDelay". ' ..
                'The DLL must support this command.');
        end
        return UnitXP_SP3_Addon["deprioritizeTargetNameplateDelay"] or 3;
    end
    UnitXP_SP3_Addon["deprioritizeTargetNameplateDelay"] = result;
    return result;
end

local function UnitXP_SP3_setPrioritizeMarkedNameplate(enable)
    local test, result = pcall(UnitXP, "prioritizeMarkedNameplate", enable);

    if not test then
        if not skipUpdateMessage then
            skipUpdateMessage = true;
            UnitXP_SP3_Print(
                "UnitXP_SP3.dll failed to execute \"prioritizeMarkedNameplate\". You might need to update UnitXP_SP3.dll to support this method.");
        end
        return false;
    end
    return result;
end

local function UnitXP_SP3_setNameplateCombatFilter(enable)
    local test, result = pcall(UnitXP, "nameplateCombatFilter", enable);

    if not test then
        if not skipUpdateMessage then
            skipUpdateMessage = true;
            UnitXP_SP3_Print(
                "UnitXP_SP3.dll failed to execute \"nameplateCombatFilter\". You might need to update UnitXP_SP3.dll to support this method.");
        end
        return false;
    end
    return result;
end

local function UnitXP_SP3_setHideCritterNameplate(enable)
    local test, result = pcall(UnitXP, "hideCritterNameplate", enable);

    if not test then
        if not skipUpdateMessage then
            skipUpdateMessage = true;
            UnitXP_SP3_Print(
                "UnitXP_SP3.dll failed to execute \"hideCritterNameplate\". You might need to update UnitXP_SP3.dll to support this method.");
        end
        return false;
    end
    return result;
end

local function UnitXP_SP3_setShowInCombatNameplatesNearPlayer(enable)
    local test, result = pcall(UnitXP, "showInCombatNameplatesNearPlayer", enable);

    if not test then
        if not skipUpdateMessage then
            skipUpdateMessage = true;
            UnitXP_SP3_Print(
                "UnitXP_SP3.dll failed to execute \"showInCombatNameplatesNearPlayer\". You might need to update UnitXP_SP3.dll to support this method.");
        end
        return false;
    end
    return result;
end

local function UnitXP_SP3_setWeatherAlwaysClear(enable)
    local test, result;
    if enable then
        test, result = pcall(UnitXP, "weatherAlwaysClear", "disableRain");
    else
        test, result = pcall(UnitXP, "weatherAlwaysClear", "enableRain");
    end

    if not test then
        if not skipUpdateMessage then
            skipUpdateMessage = true;
            UnitXP_SP3_Print(
                "UnitXP_SP3.dll failed to execute \"weatherAlwaysClear\". You might need to update UnitXP_SP3.dll to support this method.");
        end
        return false;
    end
    return result;
end

local function UnitXP_SP3_screenshotQuality(perfect)
    local test, result = pcall(UnitXP, "screenshot", perfect);

    if not test then
        if not skipUpdateMessage then
            skipUpdateMessage = true;
            UnitXP_SP3_Print(
                "UnitXP_SP3.dll failed to execute \"screenshot\". You might need to update UnitXP_SP3.dll to support this method.");
        end
        return false;
    end
    return result;
end

local function UnitXP_SP3_setCameraPinHeight(enable)
    local test, result = pcall(UnitXP, "cameraPinHeight", enable);

    if not test then
        if not skipUpdateMessage then
            skipUpdateMessage = true;
            UnitXP_SP3_Print(
                "UnitXP_SP3.dll failed to execute \"cameraPinHeight\". You might need to update UnitXP_SP3.dll to support this method.");
        end
        return false;
    end
    return result;
end

local function UnitXP_SP3_setCameraHeight(value)
    local test, result = pcall(UnitXP, "cameraVerticalDisplacement", "set", value);

    if not test then
        if not skipUpdateMessage then
            skipUpdateMessage = true;
            UnitXP_SP3_Print(
                "UnitXP_SP3.dll failed to execute \"cameraVerticalDisplacement set\". You might need to update UnitXP_SP3.dll to support this method.");
        end
        return UnitXP_SP3_Addon["cameraHeight"];
    end

    UnitXP_SP3_Addon["cameraHeight"] = result;
    return UnitXP_SP3_Addon["cameraHeight"];
end

local function UnitXP_SP3_setCameraPitch(value)
    local test, result = pcall(UnitXP, "cameraPitch", "set", value);

    if not test then
        if not skipUpdateMessage then
            skipUpdateMessage = true;
            UnitXP_SP3_Print(
                "UnitXP_SP3.dll failed to execute \"cameraPitch set\". You might need to update UnitXP_SP3.dll to support this method.");
        end
        return UnitXP_SP3_Addon["cameraPitch"];
    end

    UnitXP_SP3_Addon["cameraPitch"] = result;
    return UnitXP_SP3_Addon["cameraPitch"];
end

local function UnitXP_SP3_setCameraHorizontalDisplacement(value)
    local test, result = pcall(UnitXP, "cameraHorizontalDisplacement", "set", value);

    if not test then
        if not skipUpdateMessage then
            skipUpdateMessage = true;
            UnitXP_SP3_Print(
                "UnitXP_SP3.dll failed to execute \"cameraHorizontalDisplacement set\". You might need to update UnitXP_SP3.dll to support this method.");
        end
        return UnitXP_SP3_Addon["cameraHorizontalDisplacement"];
    end

    UnitXP_SP3_Addon["cameraHorizontalDisplacement"] = result;
    return UnitXP_SP3_Addon["cameraHorizontalDisplacement"];
end

function UnitXP_SP3_resetCamera()
    UnitXP_SP3_setCameraHorizontalDisplacement(0);
    UnitXP_SP3_setCameraHeight(0);
    UnitXP_SP3_setCameraPitch(0);
    return 0;
end

function UnitXP_SP3_leftPlayer()
    return UnitXP_SP3_setCameraHorizontalDisplacement(UnitXP_SP3_Addon["cameraHorizontalDisplacement"] + 0.11);
end

function UnitXP_SP3_rightPlayer()
    return UnitXP_SP3_setCameraHorizontalDisplacement(UnitXP_SP3_Addon["cameraHorizontalDisplacement"] - 0.11);
end

function UnitXP_SP3_raiseCameraHeight()
    return UnitXP_SP3_setCameraHeight(UnitXP_SP3_Addon["cameraHeight"] + 0.11);
end

function UnitXP_SP3_lowerCameraHeight()
    return UnitXP_SP3_setCameraHeight(UnitXP_SP3_Addon["cameraHeight"] - 0.11);
end

function UnitXP_SP3_cameraPitchUp()
    return UnitXP_SP3_setCameraPitch(UnitXP_SP3_Addon["cameraPitch"] + 0.011);
end

function UnitXP_SP3_cameraPitchDown()
    return UnitXP_SP3_setCameraPitch(UnitXP_SP3_Addon["cameraPitch"] - 0.011);
end

-- Keep this global: the UI handlers and toggle functions call it.
function UnitXP_SP3_reloadConfig()
    UnitXP_SP3_FPScap(UnitXP_SP3_Addon["FPScap"]);
    xpsp3_editBox_FPScap:SetNumber(UnitXP_SP3_Addon["FPScap"]);

    UnitXP_SP3_backgroundFPScap(UnitXP_SP3_Addon["backgroundFPScap"]);
    xpsp3_editBox_backgroundFPScap:SetNumber(UnitXP_SP3_Addon["backgroundFPScap"]);

    UnitXP_SP3_setTargetingRangeConeFactor(UnitXP_SP3_Addon["targetingRangeConeFactor"]);

    UnitXP_SP3_setCameraHeight(UnitXP_SP3_Addon["cameraHeight"]);
    UnitXP_SP3_setCameraPitch(UnitXP_SP3_Addon["cameraPitch"]);
    UnitXP_SP3_setCameraHorizontalDisplacement(UnitXP_SP3_Addon["cameraHorizontalDisplacement"]);

    if UnitXP_SP3_Icon.hide then
        xpsp3_checkButton_minimapButton:SetChecked(false);
    else
        xpsp3_checkButton_minimapButton:SetChecked(true);
    end

    if UnitXP_SP3_Addon["modernNameplateDistance"] then
        UnitXP_SP3_setModernNameplateDistance("enable");
        xpsp3_checkButton_modernNameplate:SetChecked(true);
    else
        UnitXP_SP3_setModernNameplateDistance("disable");
        xpsp3_checkButton_modernNameplate:SetChecked(false);
    end

    local nameplateRange = UnitXP_SP3_setNameplateRange(UnitXP_SP3_Addon["nameplateRange"] or 20);
    xpsp3_editBox_nameplateRange:SetNumber(nameplateRange);

    if UnitXP_SP3_Addon["combatTextSP3"] then
        UnitXP_SP3_combatTextSP3("enable");
        xpsp3_checkButton_combatTextSP3:SetChecked(true);
        xpsp3_editBox_combatTextSP3_fontSize:Show();
        xpsp3_editBox_combatTextSP3_nameplateHeight:Show();
        xpsp3_editBox_combatTextSP3_fontName:Show();
        xpsp3_fontString_combatTextSP3_fontSize:Show();
        xpsp3_fontString_combatTextSP3_nameplateHeight:Show();
        xpsp3_fontString_combatTextSP3_fontName:Show();

        UnitXP_SP3_combatTextSP3_fontSize(UnitXP_SP3_Addon["combatTextSP3_fontSize"]);
        xpsp3_editBox_combatTextSP3_fontSize:SetNumber(UnitXP_SP3_Addon["combatTextSP3_fontSize"]);

        UnitXP_SP3_combatTextSP3_nameplateHeight(UnitXP_SP3_Addon["combatTextSP3_nameplateHeight"]);
        xpsp3_editBox_combatTextSP3_nameplateHeight:SetNumber(UnitXP_SP3_Addon["combatTextSP3_nameplateHeight"]);

        UnitXP_SP3_combatTextSP3_fontName(UnitXP_SP3_Addon["combatTextSP3_fontName"]);
        xpsp3_editBox_combatTextSP3_fontName:SetText(UnitXP_SP3_Addon["combatTextSP3_fontName"]);
    else
        UnitXP_SP3_combatTextSP3("disable");
        xpsp3_checkButton_combatTextSP3:SetChecked(false);
        xpsp3_editBox_combatTextSP3_fontSize:Hide();
        xpsp3_editBox_combatTextSP3_nameplateHeight:Hide();
        xpsp3_editBox_combatTextSP3_fontName:Hide();
        xpsp3_fontString_combatTextSP3_fontSize:Hide();
        xpsp3_fontString_combatTextSP3_nameplateHeight:Hide();
        xpsp3_fontString_combatTextSP3_fontName:Hide();
    end

    if UnitXP_SP3_Addon["hideEXPtext"] then
        UnitXP_SP3_setHideEXPtext("enable");
        xpsp3_checkButton_hideEXPtext:SetChecked(true);
    else
        UnitXP_SP3_setHideEXPtext("disable");
        xpsp3_checkButton_hideEXPtext:SetChecked(false);
    end

    if UnitXP_SP3_Addon["cameraPinHeight"] then
        UnitXP_SP3_setCameraPinHeight("enable");
        xpsp3_checkButton_cameraPinHeight:SetChecked(true);
    else
        UnitXP_SP3_setCameraPinHeight("disable");
        xpsp3_checkButton_cameraPinHeight:SetChecked(false);
    end

    if UnitXP_SP3_Addon["prioritizeTargetNameplate"] then
        UnitXP_SP3_setPrioritizeTargetNameplate("enable");
        xpsp3_checkButton_prioritizeTargetNameplate:SetChecked(true);
    else
        UnitXP_SP3_setPrioritizeTargetNameplate("disable");
        xpsp3_checkButton_prioritizeTargetNameplate:SetChecked(false);
    end

    if UnitXP_SP3_Addon["deprioritizeTargetNameplate"] then
        UnitXP_SP3_setDeprioritizeTargetNameplate("enable");
        if xpsp3_checkButton_deprioritizeTargetNameplate then
            xpsp3_checkButton_deprioritizeTargetNameplate:SetChecked(true);
        end
    else
        UnitXP_SP3_setDeprioritizeTargetNameplate("disable");
        if xpsp3_checkButton_deprioritizeTargetNameplate then
            xpsp3_checkButton_deprioritizeTargetNameplate:SetChecked(false);
        end
    end

    local targetHideDelay =
        UnitXP_SP3_Addon["deprioritizeTargetNameplateDelay"] or 3;
    targetHideDelay =
        UnitXP_SP3_setDeprioritizeTargetNameplateDelay(targetHideDelay);
    xpsp3_editBox_deprioritizeTargetNameplateDelay:SetNumber(targetHideDelay);

    if UnitXP_SP3_Addon["prioritizeMarkedNameplate"] then
        UnitXP_SP3_setPrioritizeMarkedNameplate("enable");
        xpsp3_checkButton_prioritizeMarkedNameplate:SetChecked(true);
    else
        UnitXP_SP3_setPrioritizeMarkedNameplate("disable");
        xpsp3_checkButton_prioritizeMarkedNameplate:SetChecked(false);
    end

    if UnitXP_SP3_Addon["nameplateCombatFilter"] then
        UnitXP_SP3_setNameplateCombatFilter("enable");
        xpsp3_checkButton_nameplateCombatFilter:SetChecked(true);
    else
        UnitXP_SP3_setNameplateCombatFilter("disable");
        xpsp3_checkButton_nameplateCombatFilter:SetChecked(false);
    end

    if UnitXP_SP3_Addon["hideCritterNameplate"] then
        UnitXP_SP3_setHideCritterNameplate("enable");
        xpsp3_checkButton_hideCritterNameplate:SetChecked(true);
    else
        UnitXP_SP3_setHideCritterNameplate("disable");
        xpsp3_checkButton_hideCritterNameplate:SetChecked(false);
    end

    if UnitXP_SP3_Addon["showInCombatNameplatesNearPlayer"] then
        UnitXP_SP3_setShowInCombatNameplatesNearPlayer("enable");
        xpsp3_checkButton_showInCombatNameplatesNearPlayer:SetChecked(true);
    else
        UnitXP_SP3_setShowInCombatNameplatesNearPlayer("disable");
        xpsp3_checkButton_showInCombatNameplatesNearPlayer:SetChecked(false);
    end

    if UnitXP_SP3_Addon["weatherAlwaysClear"] then
        UnitXP_SP3_setWeatherAlwaysClear("enable");
        xpsp3_checkButton_weatherAlwaysClear:SetChecked(true);
    else
        UnitXP_SP3_setWeatherAlwaysClear("disable");
        xpsp3_checkButton_weatherAlwaysClear:SetChecked(false);
    end

    if UnitXP_SP3_Addon["perfectScreenshot"] then
        UnitXP_SP3_screenshotQuality("perfect");
        xpsp3_checkButton_perfectScreenshot:SetChecked(true);
    else
        UnitXP_SP3_screenshotQuality("good");
        xpsp3_checkButton_perfectScreenshot:SetChecked(false);
    end

    for ev, v in pairs(UnitXP_SP3_Addon["notify_flashTaskbarIcon"]) do
        xpsp3Frame:UnregisterEvent(ev);
    end
    for ev, v in pairs(UnitXP_SP3_Addon["notify_playSystemDefaultSound"]) do
        xpsp3Frame:UnregisterEvent(ev);
    end

    for ev, v in pairs(UnitXP_SP3_Addon["notify_flashTaskbarIcon"]) do
        if v == true then
            xpsp3Frame:RegisterEvent(ev);
            xpsp3_checkButton_notify_flashTaskbarIcon:SetChecked(true);
        else
            xpsp3_checkButton_notify_flashTaskbarIcon:SetChecked(false);
        end
    end
    for ev, v in pairs(UnitXP_SP3_Addon["notify_playSystemDefaultSound"]) do
        if v == true then
            xpsp3Frame:RegisterEvent(ev);
            xpsp3_checkButton_notify_playSystemDefaultSound:SetChecked(true);
        else
            xpsp3_checkButton_notify_playSystemDefaultSound:SetChecked(false);
        end
    end
end

-- ===== Reset all settings to fresh-install defaults =====
-- Keep in sync with the fresh-install block in UnitXP_SP3_OnEvent (dataVersion 34).

local function UnitXP_SP3_freshDefaults()
    local t = {};
    t["dataVersion"] = 34;
    t["targetingRangeConeFactor"] = 2.2;
    t["cameraHeight"] = 0.0;
    t["cameraPitch"] = 0.0;
    t["cameraHorizontalDisplacement"] = 0.0;
    t["cameraPinHeight"] = false;
    t["modernNameplateDistance"] = true;
    t["nameplateRange"] = 20;
    t["prioritizeTargetNameplate"] = false;
    t["deprioritizeTargetNameplate"] = false;
    t["deprioritizeTargetNameplateDelay"] = 3;
    t["prioritizeMarkedNameplate"] = false;
    t["nameplateCombatFilter"] = false;
    t["showInCombatNameplatesNearPlayer"] = false;
    t["FPScap"] = 0;
    t["backgroundFPScap"] = 60;
    t["weatherAlwaysClear"] = false;
    t["hideCritterNameplate"] = true;
    t["combatTextSP3"] = false;
    t["combatTextSP3_fontSize"] = 40;
    t["combatTextSP3_nameplateHeight"] = 55;
    t["combatTextSP3_fontName"] = UNITXP_SP3_DEFAULT_FONT;
    t["hideEXPtext"] = false;
    t["perfectScreenshot"] = false;

    t["notify_flashTaskbarIcon"] = {};
    t["notify_playSystemDefaultSound"] = {};
    local events = {
        "PLAYER_REGEN_DISABLED", "CHAT_MSG_WHISPER", "CHAT_MSG_RAID_WARNING", "TRADE_SHOW",
        "PARTY_INVITE_REQUEST", "READY_CHECK", "GUILD_INVITE_REQUEST",
        "UPDATE_BATTLEFIELD_STATUS", "PARTY_MEMBERS_CHANGED", "CHAT_MSG_ADDON"
    };
    for i = 1, table.getn(events) do
        t["notify_flashTaskbarIcon"][events[i]] = true;
        t["notify_playSystemDefaultSound"][events[i]] = false;
    end
    return t;
end

function UnitXP_SP3_resetAll()
    skipUpdateMessage = false;

    UnitXP_SP3_Addon = UnitXP_SP3_freshDefaults();

    -- Minimap button: back to visible at its default position
    if UnitXP_SP3_Icon == nil then
        UnitXP_SP3_Icon = {};
    end
    for k in pairs(UnitXP_SP3_Icon) do
        UnitXP_SP3_Icon[k] = nil;
    end
    UnitXP_SP3_Icon.hide = false;
    libIcon:Refresh("UnitXP SP3 icon", UnitXP_SP3_Icon);

    -- DLL-side values that have no saved variable
    pcall(UnitXP, "target", "farRange", 41);
    pcall(UnitXP, "target", "enableInCombatFilter");
    pcall(UnitXP, "cameraFollowTarget", "disable");
    pcall(UnitXP, "cameraOrganicSmooth", "enable");
    pcall(UnitXP, "behindThreshold", "set", 1.5707963);
    pcall(UnitXP, "weatherAlwaysClear", "disable");

    -- Push every saved value to the DLL and refresh the widgets
    UnitXP_SP3_reloadConfig();

    -- reloadConfig only sends the combat text values while combat text is enabled.
    -- Send them anyway so the DLL does not keep stale values.
    UnitXP_SP3_combatTextSP3_fontSize(UnitXP_SP3_Addon["combatTextSP3_fontSize"]);
    UnitXP_SP3_combatTextSP3_nameplateHeight(UnitXP_SP3_Addon["combatTextSP3_nameplateHeight"]);
    UnitXP_SP3_combatTextSP3_fontName(UnitXP_SP3_Addon["combatTextSP3_fontName"]);
    xpsp3_editBox_combatTextSP3_fontSize:SetNumber(UnitXP_SP3_Addon["combatTextSP3_fontSize"]);
    xpsp3_editBox_combatTextSP3_nameplateHeight:SetNumber(UnitXP_SP3_Addon["combatTextSP3_nameplateHeight"]);
    xpsp3_editBox_combatTextSP3_fontName:SetText(UnitXP_SP3_Addon["combatTextSP3_fontName"]);

    UnitXP_SP3_Print("UnitXP SP3: all settings were reset to defaults.");
end

StaticPopupDialogs["UNITXPSP3_RESET_ALL"] = {
    text = "Reset ALL UnitXP SP3 settings to fresh-install defaults?",
    button1 = "Reset",
    button2 = "Cancel",
    OnAccept = function()
        UnitXP_SP3_resetAll();
    end,
    timeout = 0,
    whileDead = 1,
    hideOnEscape = 1
};

function UnitXP_SP3_UI_OnClick(widget)
    if widget == nil or string.find(widget:GetName(), "xpsp3") == nil then
        return
    end

    xpsp3_editBox_FPScap:ClearFocus();
    xpsp3_editBox_backgroundFPScap:ClearFocus();
    xpsp3_editBox_combatTextSP3_fontSize:ClearFocus();
    xpsp3_editBox_combatTextSP3_nameplateHeight:ClearFocus();
    xpsp3_editBox_combatTextSP3_fontName:ClearFocus();
    xpsp3_editBox_deprioritizeTargetNameplateDelay:ClearFocus();
    xpsp3_editBox_nameplateRange:ClearFocus();

    skipUpdateMessage = false;

    if string.find(widget:GetName(), "_editBox_") then
        PlaySound("igMainMenuContinue");
        if string.find(widget:GetName(), "_FPScap") then
            UnitXP_SP3_FPScap(widget:GetNumber());
        end
        if string.find(widget:GetName(), "_backgroundFPScap") then
            UnitXP_SP3_backgroundFPScap(widget:GetNumber());
        end
        if string.find(widget:GetName(), "_combatTextSP3_fontSize") then
            UnitXP_SP3_combatTextSP3_fontSize(widget:GetNumber());
        end
        if string.find(widget:GetName(), "_combatTextSP3_nameplateHeight") then
            UnitXP_SP3_combatTextSP3_nameplateHeight(widget:GetNumber());
        end
        if string.find(widget:GetName(), "_combatTextSP3_fontName") then
            UnitXP_SP3_combatTextSP3_fontName(widget:GetText());
        end
        if string.find(widget:GetName(), "_deprioritizeTargetNameplateDelay") then
            local seconds = widget:GetNumber();
            if seconds < 0 then seconds = 0;
            elseif seconds > 60 then seconds = 60; end
            UnitXP_SP3_Addon["deprioritizeTargetNameplateDelay"] =
                UnitXP_SP3_setDeprioritizeTargetNameplateDelay(seconds);
        end
        if string.find(widget:GetName(), "_nameplateRange") then
            local yards = widget:GetNumber();
            if yards < 1 then yards = 1;
            elseif yards > 41 then yards = 41; end
            yards = math.floor(yards + 0.5);
            UnitXP_SP3_Addon["nameplateRange"] = UnitXP_SP3_setNameplateRange(yards);
            widget:SetNumber(UnitXP_SP3_Addon["nameplateRange"]);
        end
    end

    if string.find(widget:GetName(), "_button_") then
        PlaySound("igMainMenuContinue");
        if string.find(widget:GetName(), "_cameraHeight_raise") then
            UnitXP_SP3_raiseCameraHeight();
        end
        if string.find(widget:GetName(), "_cameraHeight_lower") then
            UnitXP_SP3_lowerCameraHeight();
        end
        if string.find(widget:GetName(), "_cameraPitch_up") then
            UnitXP_SP3_cameraPitchUp();
        end
        if string.find(widget:GetName(), "_cameraPitch_down") then
            UnitXP_SP3_cameraPitchDown();
        end
        if string.find(widget:GetName(), "_cameraHorizontalDisplacement_leftPlayer") then
            UnitXP_SP3_leftPlayer();
        end
        if string.find(widget:GetName(), "_cameraHorizontalDisplacement_rightPlayer") then
            UnitXP_SP3_rightPlayer();
        end
    end

    if string.find(widget:GetName(), "_buttonCancel_") then
        PlaySound("gsTitleOptionExit");
        if string.find(widget:GetName(), "_close") then
            xpsp3Frame:Hide();
        end
        if string.find(widget:GetName(), "_resetAll") then
            StaticPopup_Show("UNITXPSP3_RESET_ALL");
        end
        if string.find(widget:GetName(), "_resetCamera") then
            UnitXP_SP3_resetCamera();
        end
    end

    if string.find(widget:GetName(), "_checkButton_") then
        if widget:GetChecked() then
            PlaySound("igMainMenuOptionCheckBoxOn");
        else
            PlaySound("igMainMenuOptionCheckBoxOff");
        end

        if string.find(widget:GetName(), "_minimapButton") then
            UnitXP_SP3_Icon.hide = not widget:GetChecked();
            libIcon:Refresh("UnitXP SP3 icon", UnitXP_SP3_Icon);
        end

        if string.find(widget:GetName(), "_modernNameplate") then
            UnitXP_SP3_Addon["modernNameplateDistance"] = widget:GetChecked() and true or false;
        end

        if string.find(widget:GetName(), "_combatTextSP3") then
            UnitXP_SP3_Addon["combatTextSP3"] = widget:GetChecked() and true or false;
        end

        if string.find(widget:GetName(), "_hideEXPtext") then
            UnitXP_SP3_Addon["hideEXPtext"] = widget:GetChecked() and true or false;
        end

        if string.find(widget:GetName(), "_cameraPinHeight") then
            UnitXP_SP3_Addon["cameraPinHeight"] = widget:GetChecked() and true or false;
        end

        if string.find(widget:GetName(), "_prioritizeTargetNameplate") then
            UnitXP_SP3_Addon["prioritizeTargetNameplate"] = widget:GetChecked() and true or false;
        end

        if string.find(widget:GetName(), "_deprioritizeTargetNameplate") then
            UnitXP_SP3_Addon["deprioritizeTargetNameplate"] = widget:GetChecked() and true or false;
        end

        if string.find(widget:GetName(), "_prioritizeMarkedNameplate") then
            UnitXP_SP3_Addon["prioritizeMarkedNameplate"] = widget:GetChecked() and true or false;
        end

        if string.find(widget:GetName(), "_nameplateCombatFilter") then
            UnitXP_SP3_Addon["nameplateCombatFilter"] = widget:GetChecked() and true or false;
        end

        if string.find(widget:GetName(), "_weatherAlwaysClear") then
            UnitXP_SP3_Addon["weatherAlwaysClear"] = widget:GetChecked() and true or false;
        end

        if string.find(widget:GetName(), "_perfectScreenshot") then
            UnitXP_SP3_Addon["perfectScreenshot"] = widget:GetChecked() and true or false;
        end

        if string.find(widget:GetName(), "_showInCombatNameplatesNearPlayer") then
            UnitXP_SP3_Addon["showInCombatNameplatesNearPlayer"] = widget:GetChecked() and true or false;
        end

        if string.find(widget:GetName(), "_hideCritterNameplate") then
            UnitXP_SP3_Addon["hideCritterNameplate"] = widget:GetChecked() and true or false;
        end

        if string.find(widget:GetName(), "_notify_flashTaskbarIcon") then
            for ev, v in pairs(UnitXP_SP3_Addon["notify_flashTaskbarIcon"]) do
                UnitXP_SP3_Addon["notify_flashTaskbarIcon"][ev] = widget:GetChecked() and true or false;
            end
        end

        if string.find(widget:GetName(), "_notify_playSystemDefaultSound") then
            for ev, v in pairs(UnitXP_SP3_Addon["notify_playSystemDefaultSound"]) do
                UnitXP_SP3_Addon["notify_playSystemDefaultSound"][ev] = widget:GetChecked() and true or false;
            end
        end
    end

    UnitXP_SP3_reloadConfig();
end

function UnitXP_SP3_toggleModernNameplateDistance()
    UnitXP_SP3_Addon["modernNameplateDistance"] = not UnitXP_SP3_Addon["modernNameplateDistance"];
    UnitXP_SP3_reloadConfig();
end

function UnitXP_SP3_togglePrioritizeTargetNameplate()
    UnitXP_SP3_Addon["prioritizeTargetNameplate"] = not UnitXP_SP3_Addon["prioritizeTargetNameplate"];
    UnitXP_SP3_reloadConfig();
end

function UnitXP_SP3_toggleDeprioritizeTargetNameplate()
    UnitXP_SP3_Addon["deprioritizeTargetNameplate"] = not UnitXP_SP3_Addon["deprioritizeTargetNameplate"];
    UnitXP_SP3_reloadConfig();
end

function UnitXP_SP3_togglePrioritizeMarkedNameplate()
    UnitXP_SP3_Addon["prioritizeMarkedNameplate"] = not UnitXP_SP3_Addon["prioritizeMarkedNameplate"];
    UnitXP_SP3_reloadConfig();
end

-- Recording party members from previous PARTY_MEMBERS_CHANGED events so that we can verify if the party just became full
local lastRecordedPartyMembers = 0

local function checkEvent(listenedEvents, actionFunction)
    if listenedEvents[event] then
        if event == "PARTY_MEMBERS_CHANGED" then
            -- Party full
            if GetNumRaidMembers() == 0 and GetNumPartyMembers() == 4 and lastRecordedPartyMembers ~= 4 then
                actionFunction();
            end
        elseif event == "UPDATE_BATTLEFIELD_STATUS" then
            for i = 1, MAX_BATTLEFIELD_QUEUES do
                local s = GetBattlefieldStatus(i);
                -- Battlefield is ready
                if s == "confirm" then
                    actionFunction();
                    break
                end
            end
        elseif event == "CHAT_MSG_ADDON" then
            if arg1 == (LFT_ADDON_PREFIX or "TW_LFG") then
                if string.find(arg2, "S2C_OFFER_NEW") or string.find(arg2, "S2C_ROLECHECK_START") or
                    string.find(arg2, "S2C_QUEUE_LEFT") then
                    -- LFT found group or role check start or somehow player left queue
                    actionFunction();
                end
            end
        else
            actionFunction();
        end
    end
end

local function UnitXP_SP3_AddGameMenuButton()
    if UnitXP_SP3_GameMenuButton then
        return;
    end

    local btn = CreateFrame("Button", "UnitXP_SP3_GameMenuButton", GameMenuFrame, "GameMenuButtonTemplate");
    btn:SetText("UnitXP SP3");

    -- Sit directly under the Macros button
    btn:SetPoint("TOP", GameMenuButtonMacros, "BOTTOM", 0, -1);

    -- Logout keeps its original gap, but is now measured from our button
    local point, relativeTo, relativePoint, x, y = GameMenuButtonLogout:GetPoint();
    GameMenuButtonLogout:ClearAllPoints();
    GameMenuButtonLogout:SetPoint(point, btn, relativePoint, x, y);

    -- Grow the frame so the bottom buttons still fit
    GameMenuFrame:SetHeight(GameMenuFrame:GetHeight() + btn:GetHeight() + 1);

    btn:SetScript("OnClick", function()
        PlaySound("igMainMenuOption");
        HideUIPanel(GameMenuFrame);
        xpsp3Frame:Show();
    end);
end

function UnitXP_SP3_OnEvent(event)
    if event == "ADDON_LOADED" and arg1 == "UnitXP_SP3_Addon" then
        local dataVersion = 34;
        if UnitXP_SP3_Addon == nil or UnitXP_SP3_Addon["dataVersion"] ~= dataVersion then
            UnitXP_SP3_Addon = {};
            UnitXP_SP3_Addon["dataVersion"] = dataVersion;
            UnitXP_SP3_Addon["targetingRangeConeFactor"] = 2.2;
            UnitXP_SP3_Addon["cameraHeight"] = 0.0;
            UnitXP_SP3_Addon["cameraPitch"] = 0.0;
            UnitXP_SP3_Addon["cameraHorizontalDisplacement"] = 0.0;
            UnitXP_SP3_Addon["cameraPinHeight"] = false;
            UnitXP_SP3_Addon["modernNameplateDistance"] = true;
            UnitXP_SP3_Addon["nameplateRange"] = 20;
            UnitXP_SP3_Addon["prioritizeTargetNameplate"] = false;
            UnitXP_SP3_Addon["deprioritizeTargetNameplate"] = false;
            UnitXP_SP3_Addon["deprioritizeTargetNameplateDelay"] = 3;
            UnitXP_SP3_Addon["prioritizeMarkedNameplate"] = false;
            UnitXP_SP3_Addon["nameplateCombatFilter"] = false;
            UnitXP_SP3_Addon["showInCombatNameplatesNearPlayer"] = false;
            UnitXP_SP3_Addon["FPScap"] = 0;
            UnitXP_SP3_Addon["backgroundFPScap"] = 60;
            UnitXP_SP3_Addon["weatherAlwaysClear"] = false;
            UnitXP_SP3_Addon["hideCritterNameplate"] = true;
            UnitXP_SP3_Addon["combatTextSP3"] = false;
            UnitXP_SP3_Addon["combatTextSP3_fontSize"] = 40;
            UnitXP_SP3_Addon["combatTextSP3_nameplateHeight"] = 55;
            UnitXP_SP3_Addon["combatTextSP3_fontName"] = UNITXP_SP3_DEFAULT_FONT;
            UnitXP_SP3_Addon["hideEXPtext"] = false;
            UnitXP_SP3_Addon["perfectScreenshot"] = false;

            UnitXP_SP3_Addon["notify_flashTaskbarIcon"] = {};
            UnitXP_SP3_Addon["notify_flashTaskbarIcon"]["PLAYER_REGEN_DISABLED"] = true;
            UnitXP_SP3_Addon["notify_flashTaskbarIcon"]["CHAT_MSG_WHISPER"] = true;
            UnitXP_SP3_Addon["notify_flashTaskbarIcon"]["CHAT_MSG_RAID_WARNING"] = true;
            UnitXP_SP3_Addon["notify_flashTaskbarIcon"]["TRADE_SHOW"] = true;
            UnitXP_SP3_Addon["notify_flashTaskbarIcon"]["PARTY_INVITE_REQUEST"] = true;
            UnitXP_SP3_Addon["notify_flashTaskbarIcon"]["READY_CHECK"] = true;
            UnitXP_SP3_Addon["notify_flashTaskbarIcon"]["GUILD_INVITE_REQUEST"] = true;
            UnitXP_SP3_Addon["notify_flashTaskbarIcon"]["UPDATE_BATTLEFIELD_STATUS"] = true;
            UnitXP_SP3_Addon["notify_flashTaskbarIcon"]["PARTY_MEMBERS_CHANGED"] = true;
            UnitXP_SP3_Addon["notify_flashTaskbarIcon"]["CHAT_MSG_ADDON"] = true; -- For LFT

            UnitXP_SP3_Addon["notify_playSystemDefaultSound"] = {};
            UnitXP_SP3_Addon["notify_playSystemDefaultSound"]["PLAYER_REGEN_DISABLED"] = false;
            UnitXP_SP3_Addon["notify_playSystemDefaultSound"]["CHAT_MSG_WHISPER"] = false;
            UnitXP_SP3_Addon["notify_playSystemDefaultSound"]["CHAT_MSG_RAID_WARNING"] = false;
            UnitXP_SP3_Addon["notify_playSystemDefaultSound"]["TRADE_SHOW"] = false;
            UnitXP_SP3_Addon["notify_playSystemDefaultSound"]["PARTY_INVITE_REQUEST"] = false;
            UnitXP_SP3_Addon["notify_playSystemDefaultSound"]["READY_CHECK"] = false;
            UnitXP_SP3_Addon["notify_playSystemDefaultSound"]["GUILD_INVITE_REQUEST"] = false;
            UnitXP_SP3_Addon["notify_playSystemDefaultSound"]["UPDATE_BATTLEFIELD_STATUS"] = false;
            UnitXP_SP3_Addon["notify_playSystemDefaultSound"]["PARTY_MEMBERS_CHANGED"] = false;
            UnitXP_SP3_Addon["notify_playSystemDefaultSound"]["CHAT_MSG_ADDON"] = false; -- For LFT
        else
            -- Add the new option without resetting existing saved settings.
            if UnitXP_SP3_Addon["deprioritizeTargetNameplate"] == nil then
                UnitXP_SP3_Addon["deprioritizeTargetNameplate"] = false;
            end
            if UnitXP_SP3_Addon["deprioritizeTargetNameplateDelay"] == nil then
                UnitXP_SP3_Addon["deprioritizeTargetNameplateDelay"] = 3;
            end
            if UnitXP_SP3_Addon["nameplateRange"] == nil then
                UnitXP_SP3_Addon["nameplateRange"] = 20;
            end
        -- Default combat text font is the client's own Friz Quadrata, read from the game archives.
        -- Saved family names from earlier versions are converted to the file name it answers to.
        if UnitXP_SP3_Addon["combatTextSP3_fontName"] == nil
            or UnitXP_SP3_Addon["combatTextSP3_fontName"] == "Cambria"
            or UnitXP_SP3_Addon["combatTextSP3_fontName"] == UNITXP_SP3_LEGACY_FONT then
            UnitXP_SP3_Addon["combatTextSP3_fontName"] = UNITXP_SP3_DEFAULT_FONT;
        end
        end

        if UnitXP_SP3_Icon == nil then
            UnitXP_SP3_Icon = {
                hide = false
            };
        end
        xpsp3Frame:UnregisterEvent("ADDON_LOADED");
        xpsp3Frame:RegisterEvent("PLAYER_LOGIN");
        return;
    elseif event == "PLAYER_LOGIN" then
        if pcall(UnitXP, "nop", "nop") == true then
            UnitXP_SP3_reloadConfig();
            UnitXP_SP3_AddGameMenuButton();
            xpsp3Frame:RegisterEvent("PLAYER_ENTERING_WORLD");
            xpsp3Frame:RegisterEvent("PLAYER_LEAVING_WORLD");
            original_CombatText_AddMessage = CombatText_AddMessage;
            CombatText_AddMessage = UnitXP_SP3_detoured_CombatText_AddMessage;

        else
            UnitXP_SP3_Print("UnitXP Service Pack 3 didn't load properly.");
            return;
        end

        -- Chat Command
        SLASH_UNITXP1 = "/unitxp";
        SlashCmdList["UNITXP"] = function()
            if pcall(UnitXP, "nop", "nop") == true then
                if xpsp3Frame:IsShown() then
                    PlaySound("igMainMenuContinue");
                    xpsp3Frame:Hide();
                else
                    PlaySound("igMainMenuOpen");
                    xpsp3Frame:Show();
                end
            else
                UnitXP_SP3_Print("UnitXP Service Pack 3 didn't load properly.");
            end
        end

        if UnitXP_SP3_Addon["notify_flashTaskbarIcon"] ~= nil and
            UnitXP_SP3_Addon["notify_flashTaskbarIcon"]["PLAYER_REGEN_DISABLED"] == true and
            UnitAffectingCombat("player") then
            UnitXP_SP3_flashTaskbarIcon();
        end

        if UnitXP_SP3_Addon["notify_playSystemDefaultSound"] ~= nil and
            UnitXP_SP3_Addon["notify_playSystemDefaultSound"]["PLAYER_REGEN_DISABLED"] == true and
            UnitAffectingCombat("player") then
            UnitXP_SP3_playSystemDefaultSound();
        end

        local iconData = libData:NewDataObject("UnitXP SP3 icon data", {
            OnClick = function()
                if pcall(UnitXP, "nop", "nop") == true then
                    if xpsp3Frame:IsShown() then
                        PlaySound("igMainMenuContinue");
                        xpsp3Frame:Hide();
                    else
                        PlaySound("igMainMenuOpen");
                        xpsp3Frame:Show();
                    end
                else
                    UnitXP_SP3_Print("UnitXP Service Pack 3 didn't load properly.");
                end
            end,
            OnTooltipShow = function(tooltip)
                tooltip:SetText(UNITXPSP3TOOLTIP);
            end,
            icon = "Interface\\Icons\\INV_Misc_Gem_Pearl_05"
        });

        libIcon:Register("UnitXP SP3 icon", iconData, UnitXP_SP3_Icon);

        return;
    elseif event == "PLAYER_ENTERING_WORLD" then
        pcall(UnitXP, "onEvent", event);
        return;
    elseif event == "PLAYER_LEAVING_WORLD" then
        pcall(UnitXP, "onEvent", event);
        return;
    end

    if UnitXP_SP3_Addon then
        if UnitXP_SP3_Addon["notify_flashTaskbarIcon"] then
            checkEvent(UnitXP_SP3_Addon["notify_flashTaskbarIcon"], UnitXP_SP3_flashTaskbarIcon)
        end

        if UnitXP_SP3_Addon["notify_playSystemDefaultSound"] then
            checkEvent(UnitXP_SP3_Addon["notify_playSystemDefaultSound"], UnitXP_SP3_playSystemDefaultSound)
        end

        if event == "PARTY_MEMBERS_CHANGED" then
            lastRecordedPartyMembers = GetNumPartyMembers()
        end
    end
end
