local total, failed = 0, 0
function test(name, body)
    total = total + 1
    local ok, message = pcall(body)
    if ok then
        print("PASS " .. name)
    else
        failed = failed + 1
        print("FAIL " .. name .. ": " .. tostring(message))
    end
end
function loadAddon(path, namespace)
    local chunk = assert(loadfile("ForeverUI/" .. path))
    chunk("ForeverUI", namespace)
end
function withGlobals(overrides, body)
    local saved = {}
    for name, value in pairs(overrides) do
        saved[name] = _G[name]
        _G[name] = value
    end
    local ok, message = pcall(body)
    for name in pairs(overrides) do _G[name] = saved[name] end
    if not ok then error(message, 0) end
end
for _, path in ipairs({
    "tests/settings_test.lua",
    "tests/settings_window_test.lua",
    "tests/layout_test.lua",
    "tests/profiles_test.lua",
    "tests/read_test.lua",
    "tests/hunter_test.lua",
    "tests/hunter_actions_test.lua",
    "tests/paladin_test.lua",
    "tests/paladin_controller_test.lua",
    "tests/warlock_test.lua",
    "tests/warlock_controller_test.lua",
    "tests/class_views_test.lua",
    "tests/target_test.lua",
    "tests/party_test.lua",
    "tests/talents_test.lua",
    "tests/player_castbar_test.lua",
    "tests/companion_test.lua",
    "tests/inventory_appearance_test.lua",
    "tests/merchant_test.lua",
    "tests/gold_stats_test.lua",
    "tests/level_stats_test.lua",
    "tests/session_stats_ui_test.lua",
    "tests/item_tooltip_test.lua",
    "tests/minimap_menu_test.lua",
    "tests/minimap_button_test.lua",
    "tests/minimap_skin_test.lua",
    "tests/action_bar_appearance_test.lua",
    "tests/unit_frame_appearance_test.lua",
    "tests/combat_queue_test.lua",
    "tests/modules_test.lua",
    "tests/format_test.lua",
    "tests/food_test.lua",
    "tests/reagents_test.lua",
    "tests/durability_test.lua",
    "tests/xp_test.lua",
    "tests/quest_xp_test.lua",
    "tests/xp_controller_test.lua",
    "tests/crafting_store_test.lua",
    "tests/crafting_weights_test.lua",
    "tests/crafting_rules_test.lua",
    "tests/crafting_materials_test.lua",
    "tests/crafting_list_test.lua",
    "tests/crafting_coverage_test.lua",
    "tests/crafting_items_test.lua",
    "tests/crafting_controller_test.lua",
    "tests/crafting_tooltip_test.lua",
    "tests/crafting_view_test.lua",
    "tests/overview_test.lua",
    "tests/overview_view_test.lua",
    "tests/mail_model_test.lua",
    "tests/mail_disenchant_test.lua",
    "tests/mail_controller_test.lua",
    "tests/player_click_test.lua",
    "tests/raid_test.lua",
    "tests/rested_test.lua",
    "tests/rested_controller_test.lua",
    "tests/healing_test.lua",
    "tests/shared_keys_test.lua",
    "tests/journey_test.lua",
    "tests/journey_controller_test.lua",
    "tests/journey_view_test.lua",
    "tests/cheat_sheet_test.lua",
    "tests/cheat_sheet_controller_test.lua",
    "tests/cheat_sheet_view_test.lua",
}) do
    dofile(path)
end
print(string.format("%d tests, %d failures", total, failed))
os.exit(failed == 0 and 0 or 1)
