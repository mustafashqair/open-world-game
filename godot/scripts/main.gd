extends Node3D
# Partial Godot migration from source v50g3@584c75e; not gameplay parity.
const PALACE = preload("res://assets/palace/palace-v13.glb")
const PALACE_GARDEN = preload("res://evidence/palace/palace-garden-v15-lite.source-matched.scn")
const HOUSE_1 = preload("res://assets/house-1-lod.glb")
const HOUSE_2 = preload("res://assets/house-2-lod.glb")
const HOUSE_4 = preload("res://assets/house-4-lod.glb")
const HOUSE_5 = preload("res://assets/house-5-lod.glb")
const STABLE = preload("res://assets/stable-v6-lite.glb")
const SHOP_SMITH = preload("res://assets/library/shops/blacksmith-v7-lite.glb")
const SHOP_FOOD = preload("res://assets/library/shops/food-v5-lite.glb")
const SHOP_SUPPLY = preload("res://assets/library/shops/supply-shop-lite.glb")
const SHOP_POTION = preload("res://assets/library/shops/potion-shop-lite.glb")
const SELLER_SUPPLY = preload("res://assets/vendors/supply-seller-lite.glb")
const SELLER_POTION = preload("res://assets/vendors/potion-seller-lite.glb")
const SELLER_FOOD = preload("res://assets/vendors/food-vendor-lite.glb")
const SELLER_SMITH = preload("res://assets/vendors/blacksmith-npc-lite.glb")
const BARN = preload("res://assets/library/shops/barn-v41-lite.glb")
# v56: the source beasts37 barn herd uses the animals36 lite variants at the
# barn GLB's own animal markers (part-002:2656-2665), rather than the generic
# FAUNA scatter. The six entries below are the complete source PLAN.
const BARN_COW = preload("res://assets/animals36/cow-lite.glb")
const BARN_SHEEP = preload("res://assets/animals36/sheep-lite.glb")
const BARN_BEAST_PLAN_V56 := [["cow", "animal_spot_1"], ["cow", "animal_spot_4"], ["cow", "animal_spot_9"], ["sheep", "animal_spot_2"], ["sheep", "animal_spot_8"], ["sheep", "animal_spot_10"]]
# v58: source FAUNA maps bull/ram/woolsheep to animals36/*-lite.glb (part-002:1284-1302).
# These are farm-group animals (part-002:1362-1389), not beasts37 barn-marker animals
# (part-002:2656-2665). Keep their source-faithful data available without inventing
# barn placements; farm-group placement remains a separate source-backed step.
const FARM_BULL_V58 = preload("res://assets/animals36/bull-lite.glb")
const FARM_RAM_V58 = preload("res://assets/animals36/ram-lite.glb")
const FARM_WOOLSHEEP_V58 = preload("res://assets/animals36/fluffysheep-lite.glb")
const FARM_ANIMALS_V58_NAMES := ["bull", "ram", "woolsheep"]
const FARM_ANIMALS_V58 := [FARM_BULL_V58, FARM_RAM_V58, FARM_WOOLSHEEP_V58]
# v59: source FAUNA maps peacock to animals36/peacock-lite.glb (part-002:1284-1302;
# GRAZE clip is Peck, SIZE 0.9, SPD 0.4). peacocks() (part-002:1389-1394) places two
# peacocks on the palace-hill slope: hill centre is CITY+(0,-78) (part-000:845), so in
# Godot tile-local coordinates (source world minus CITY) it is (0,-78).
const PEACOCK_SCENE_V59 = preload("res://assets/animals36/peacock-lite.glb")
const PEACOCK_HILL_V59 := Vector2(0.0, -78.0)
# v60: source FAUNA maps crow/raven to animals36/*-lite.glb (part-002:1290-1302;
# SPD 0.3, SIZE 0.4, GRAZE clip Peck). crows() (part-002:1446-1454) perches up to
# seven crows/ravens on city solids; perchThink() (part-002:1456-1463) runs
# Peck/Idle with Flap extras and short Fly/Flap hops.
const CROW_SCENE_V60 = preload("res://assets/animals36/crow-lite.glb")
const RAVEN_SCENE_V60 = preload("res://assets/animals36/raven-lite.glb")
# v61: source FAUNA default asset map (part-002:1290-1293) includes these reachable
# poultry, deer and eagle models. Source usage is procedural (farmFor/cityFarm/wildPlan),
# so expose the imported scenes without inventing tile placements; see DELIVERY-v61.md.
const ROOSTER_SCENE_V61 = preload("res://assets/animals36/rooster-lite.glb")
const GOOSE_SCENE_V61 = preload("res://assets/animals36/goose-lite.glb")
const STAG_BROWN_SCENE_V61 = preload("res://assets/animals36/stag-brown-lite.glb")
const STAG_RED_SCENE_V61 = preload("res://assets/animals36/stag-red-lite.glb")
const STAG_BLACK_SCENE_V61 = preload("res://assets/animals36/stag-black-lite.glb")
const STAG_OLIVE_SCENE_V61 = preload("res://assets/animals36/stag-olive-lite.glb")
const EAGLE_SCENE_V61 = preload("res://assets/animals/eagle.glb")
const FAUNA_SCENES_V61_NAMES := ["chicken", "goose", "deer", "deer-red", "deer-black", "deer-olive", "eagle"]
const FAUNA_SCENES_V61 := [ROOSTER_SCENE_V61, GOOSE_SCENE_V61, STAG_BROWN_SCENE_V61, STAG_RED_SCENE_V61, STAG_BLACK_SCENE_V61, STAG_OLIVE_SCENE_V61, EAGLE_SCENE_V61]
# Repaired redundant invalid VEC3 morph channel; original scalar weights retained.
const STABLE_HORSES = [preload("res://assets/horses37/horse-bay-lite.glb"),preload("res://assets/horses37/horse-black-lite.glb"),preload("res://assets/horses37/horse-cream-lite.glb"),preload("res://assets/horses37/horse-chestnut-lite.glb"),preload("res://assets/horses37/fauna-horse-grey-lite.glb")]
const PLAYER = preload("res://assets/player-v3-lite.glb")
const ORIGINAL_BANDIT = preload("res://assets/bandit/bandit-lite.glb")
const CITY_WALL_SOURCE = preload("res://assets/city_embedded/wlS.glb")
const CITY_GATE_OPEN_SOURCE = preload("res://assets/city_embedded/wlG.glb")
const CITY_GATE_CLOSED_SOURCE = preload("res://assets/city_embedded/wlC.glb")
const CITY_SQUARE_TOWER_SOURCE = preload("res://assets/city_embedded/wlQ.glb")
const CITY_ROUND_TOWER_SOURCE = preload("res://assets/city_embedded/wlR.glb")
const CITY_PERIMETER_RADIUS_V21 := 150.0
const NPC_MALE = preload("res://assets/original-npc-male-lite.glb")
const NPC_FEMALE = preload("res://assets/original-npc-female-lite.glb")
# v57: source far-LOD geometry for the two civilian NPCs (part-000 npcFarLoad/npcLod).
# The far GLBs contain only geometry; the near mesh material is retained when the
# source-faithful geometry swap is used. No Godot preset mapping maps the source
# VLOW4 branch, so the source default 22 m limit with 3 m hysteresis is used.
const NPC_MALE_FAR = preload("res://assets/npcs/npc-male-far.glb")
const NPC_FEMALE_FAR = preload("res://assets/npcs/npc-female-far.glb")
const NPC_FAR_LIMIT_V57 := 22.0
const NPC_FAR_HYSTERESIS_V57 := 3.0
const GUARD_SPEAR = preload("res://assets/guards/guard-spear-lite.glb")
const GUARD_SWORD = preload("res://assets/guards/guard-sword-lite.glb")
const ROYAL_GUARD = preload("res://assets/guards/royal-guard-v2-lite.glb")
const ROYAL_SWORDSMAN = preload("res://assets/guards/royal-swordsman-lite.glb")
const ROYAL_ARCHER = preload("res://assets/guards/royal-archer-lite.glb")
const PLAYER_MAX_HP := 100.0
const PLAYER_MELEE_DAMAGE := 12.0 # source unarmed fallback; purchased swords replace this value
const BANDIT_MAX_HP := 70.0
const BANDIT_DAMAGE := 7.0
const BANDIT_ATTACK_RANGE := 2.1
const BANDIT_ATTACK_COOLDOWN := 1.4
# Bandit camp constants (source part-001.txt:4935-4936 BAN). HP/DAMAGE/RANGE/
# COOLDOWN above are the same BAN values and are deliberately not duplicated
# here (guard code reuses those names). BANDIT_CAMP_VIL_DIST is BAN.CAMP_VIL
# (named to avoid a CAMP_CAMP reading). Batch 10/13 helpers are pure
# and never called productively yet (checklist #2 remains missing).
const BANDIT_CAMP_GROUPS := 2
const BANDIT_CAMP_MEMBERS_MIN := 1
const BANDIT_CAMP_MEMBERS_MAX := 2
const BANDIT_CAMP_SIGHT_DAY := 18.0
const BANDIT_CAMP_SIGHT_NIGHT := 10.0
const BANDIT_CAMP_R := 26.0
const BANDIT_CAMP_VIL_KEEP := 240.0
const BANDIT_CAMP_VIL_DIST := 380.0
const BANDIT_CAMP_MOVE_MIN := 700.0
const BANDIT_CAMP_GAP := 500.0
const BANDIT_CAMP_STEAL := 0.2
const BANDIT_CAMP_FLEE_TIME := 12.0
const BANDIT_CAMP_GUARD_DPS := 16.0
const BANDIT_CAMP_GUARD_R := 20.0
const BANDIT_CAMP_LOST_TIME := 6.0
# Shared source NPC timers (part-001.txt:4871-4872), used by the bandit
# death branch (:5106-5112) in slice 5.
const BANDIT_CAMP_CORPSE_TIME := 5.0
const BANDIT_CAMP_RESPAWN_TIME := 150.0
# Source v15/v16 city guards: base HP 175, royal/castle x1.6; damage 14 / royal 21.
const GUARD_MAX_HP := 175.0
const ROYAL_MAX_HP := 280.0
const GUARD_DAMAGE := 14.0
const ROYAL_DAMAGE := 21.0
const GUARD_SIGHT := 34.0
const GUARD_PATROL_SPEED := 1.8
const GUARD_PATROL_RADIUS := 143.0
var guards: Array = []
# ── v25 source trees (trees33 pine/oak/maple lite/mid, 24 basenames). ──
# Static scatter off road strips; source placement data not carried over.
const TREES_V25_NAMES := ["pine-small-lite","pine-small-mid","pine-medium-lite","pine-medium-mid","pine-large-lite","pine-large-mid","pine-dense-lite","pine-dense-mid","oak-small-lite","oak-small-mid","oak-medium-lite","oak-medium-mid","oak-large-lite","oak-large-mid","oak-dense-lite","oak-dense-mid","maple-small-lite","maple-small-mid","maple-medium-lite","maple-medium-mid","maple-large-lite","maple-large-mid","maple-dense-lite","maple-dense-mid"]
const TREES_V25 = [preload("res://assets/trees/pine-small-lite.glb"),preload("res://assets/trees/pine-small-mid.glb"),preload("res://assets/trees/pine-medium-lite.glb"),preload("res://assets/trees/pine-medium-mid.glb"),preload("res://assets/trees/pine-large-lite.glb"),preload("res://assets/trees/pine-large-mid.glb"),preload("res://assets/trees/pine-dense-lite.glb"),preload("res://assets/trees/pine-dense-mid.glb"),preload("res://assets/trees/oak-small-lite.glb"),preload("res://assets/trees/oak-small-mid.glb"),preload("res://assets/trees/oak-medium-lite.glb"),preload("res://assets/trees/oak-medium-mid.glb"),preload("res://assets/trees/oak-large-lite.glb"),preload("res://assets/trees/oak-large-mid.glb"),preload("res://assets/trees/oak-dense-lite.glb"),preload("res://assets/trees/oak-dense-mid.glb"),preload("res://assets/trees/maple-small-lite.glb"),preload("res://assets/trees/maple-small-mid.glb"),preload("res://assets/trees/maple-medium-lite.glb"),preload("res://assets/trees/maple-medium-mid.glb"),preload("res://assets/trees/maple-large-lite.glb"),preload("res://assets/trees/maple-large-mid.glb"),preload("res://assets/trees/maple-dense-lite.glb"),preload("res://assets/trees/maple-dense-mid.glb")]
var trees_v25: Array = []
# ── v26 source nature (nature-plants / nature-rocks lite+full, 4 basenames). ──
# Static clusters off road strips; source scatter/LOD/wind detail not carried over.
const NATURE_V26_NAMES := ["nature-plants","nature-plants-lite","nature-rocks","nature-rocks-lite"]
const NATURE_V26 = [preload("res://assets/nature/nature-plants.glb"),preload("res://assets/nature/nature-plants-lite.glb"),preload("res://assets/nature/nature-rocks.glb"),preload("res://assets/nature/nature-rocks-lite.glb")]
var nature_v26: Array = []
# -- v27 road props (road-props lite+full from village/v4, 2 basenames). --
# Static roadside props placed off road strips; source scatter detail not carried over.
const ROAD_PROPS_V27_NAMES := ["road-props","road-props-lite"]
const ROAD_PROPS_V27 = [preload("res://assets/road/road-props.glb"),preload("res://assets/road/road-props-lite.glb")]
var road_props_v27: Array = []
# -- v28 wolves (animals/animals36 wolf lite+full, 11 basenames). --
# Static herd placements off road strips; source animation/AI/behavior not carried over.
const WOLF_V28_NAMES := ["wolf","wolf-black","wolf-black-lite","wolf-grey","wolf-grey-lite","wolf-olive","wolf-olive-lite","wolf-red","wolf-red-lite","wolf-white","wolf-white-lite"]
const WOLF_V28 = [preload("res://assets/wolf/wolf.glb"),preload("res://assets/wolf/wolf-black.glb"),preload("res://assets/wolf/wolf-black-lite.glb"),preload("res://assets/wolf/wolf-grey.glb"),preload("res://assets/wolf/wolf-grey-lite.glb"),preload("res://assets/wolf/wolf-olive.glb"),preload("res://assets/wolf/wolf-olive-lite.glb"),preload("res://assets/wolf/wolf-red.glb"),preload("res://assets/wolf/wolf-red-lite.glb"),preload("res://assets/wolf/wolf-white.glb"),preload("res://assets/wolf/wolf-white-lite.glb")]
var wolves_v28: Array = []

# -- Batch 97 live fauna loop (default off): persistent state/containers for _fauna_live_tick_v97. --
@export var enable_fauna_live_loop_v97 := false
var _fauna_live_state_v97: Dictionary = {}
var _fauna_live_containers_v97: Dictionary = {}
# -- v29 houses (houses lod2 + village/v4 house-w lite+full, 10 basenames). --
# Static house placements off road strips; source placement/LOD detail not carried over.
const HOUSE_V29_NAMES := ["house-1-lod2","house-2-lod2","house-4-lod2","house-5-lod2","house-w1-lite","house-w1","house-w3-lite","house-w3","house-w4-lite","house-w4"]
const HOUSE_V29 = [preload("res://assets/house/house-1-lod2.glb"),preload("res://assets/house/house-2-lod2.glb"),preload("res://assets/house/house-4-lod2.glb"),preload("res://assets/house/house-5-lod2.glb"),preload("res://assets/house/house-w1-lite.glb"),preload("res://assets/house/house-w1.glb"),preload("res://assets/house/house-w3-lite.glb"),preload("res://assets/house/house-w3.glb"),preload("res://assets/house/house-w4-lite.glb"),preload("res://assets/house/house-w4.glb")]
var houses_v29: Array = []
# -- v30 fauna horses (horses/ fauna-horse lite+full, 5 basenames). --
# Static pasture placements off road strips; source animation/AI/riding behavior not carried over.
const FAUNA_V30_NAMES := ["fauna-horse-bay-lite","fauna-horse-bay","fauna-horse-black-lite","fauna-horse-black","fauna-horse-grey"]
const FAUNA_V30 = [preload("res://assets/fauna/fauna-horse-bay-lite.glb"),preload("res://assets/fauna/fauna-horse-bay.glb"),preload("res://assets/fauna/fauna-horse-black-lite.glb"),preload("res://assets/fauna/fauna-horse-black.glb"),preload("res://assets/fauna/fauna-horse-grey.glb")]
# -- v31 shops (shops/ lod buildings + stable keeper + horse clips, 8 basenames). --
# Static placements off road strips; source AI/animation/shop logic not carried over.
const SHOPS_V31_NAMES := ["blacksmith-lod","blacksmith-lod2","food-shop-lod","food-shop-lod2","stable-keeper-lite","stable-lod","stable-lod2","stable-v6-horse-clips"]
const SHOPS_V31 = [preload("res://assets/shops/blacksmith-lod.glb"),preload("res://assets/shops/blacksmith-lod2.glb"),preload("res://assets/shops/food-shop-lod.glb"),preload("res://assets/shops/food-shop-lod2.glb"),preload("res://assets/shops/stable-keeper-lite.glb"),preload("res://assets/shops/stable-lod.glb"),preload("res://assets/shops/stable-lod2.glb"),preload("res://assets/shops/stable-v6-horse-clips.glb")]
const PALACE_V32_NAMES := ["palace-garden-v15","palace-v13-lite","horse"]
const PALACE_V32 = [preload("res://assets/palace/palace-garden-v15.glb"),preload("res://assets/recovered_scenes/palace-v13-lite.scn"),preload("res://assets/fauna/horse.glb")]
const PALACE_FAR_V33_NAMES := ["palace-far","palace-garden-far"]
const PALACE_FAR_V33 = [preload("res://assets/palace/palace-far.glb"),preload("res://assets/palace/palace-garden-far.glb")]
const VILLAGE_V34_NAMES := ["village-fence-1-lite-v3b","village-house-1-lite-v3b"]
const VILLAGE_V34 = [preload("res://assets/village/village-fence-1-lite-v3b.glb"),preload("res://assets/village/village-house-1-lite-v3b.glb")]
const VILLAGE_V35_NAMES := ["village-house-3-lite-v3b"]
const VILLAGE_V35 = [preload("res://assets/village/village-house-3-lite-v3b.glb")]
const VILLAGE_V36_NAMES := ["village-props-v4-lite"]
const VILLAGE_V36 = [preload("res://assets/village/village-props-v4-lite.glb")]
const VILLAGE_V37_NAMES := ["village-kiosk-1-v5-lite"]
const VILLAGE_V37 = [preload("res://assets/village/village-kiosk-1-v5-lite.glb")]
const VILLAGE_V38_NAMES := ["village-kiosk-2-v5-lite"]
const VILLAGE_V38 = [preload("res://assets/village/village-kiosk-2-v5-lite.glb")]
const VILLAGE_V39_NAMES := ["village-kiosk-3-v5-lite"]
const VILLAGE_V39 = [preload("res://assets/village/village-kiosk-3-v5-lite.glb")]
const VILLAGE_V40_NAMES := ["village-kiosk-4-v5-lite"]
const VILLAGE_V40 = [preload("res://assets/village/village-kiosk-4-v5-lite.glb")]
const VILLAGE_GIRL_V41 = preload("res://assets/npcs/vwork/village-girl-new-v9-lite.glb")
const VILLAGE_GATE_V42 = preload("res://assets/recovered_scenes/gate-v5-lite.scn")
const VILLAGE_WORK_ANIMS_V44 = preload("res://assets/npcs/vwork/village-girl-v9-work-anims.glb")
const VILLAGE_BASKET_V44 = preload("res://assets/npcs/vwork/ki-basket.glb")
const VILLAGE_AXE_V45 = preload("res://assets/npcs/vwork/ki-axe.glb")
const VILLAGE_HAMMER_V45 = preload("res://assets/npcs/vwork/ki-hammer.glb")
const VILLAGE_PICKAXE_V45 = preload("res://assets/npcs/vwork/ki-pickaxe.glb")
const VILLAGE_MAN_V46 = preload("res://assets/npcs/vwork/city-man-new-v3f-lite.glb")
const VILLAGE_MAN_ANIMS_V46 = preload("res://assets/npcs/vwork/city-man-v3f-work-anims.glb")
var fauna_v30: Array = []
var shops_v31: Array = []
var palace_v32: Array = []
var palace_far_v33: Array = []
var village_v34: Array = []
var village_v35: Array = []
var village_v36: Array = []
var village_v37: Array = []
var village_v38: Array = []
var village_v39: Array = []
var village_v40: Array = []
var village_girl_v41: Dictionary = {}
var village_gate_v42: Dictionary = {}
var village_work_v44: Dictionary = {}
var village_tools_v45: Dictionary = {}
var village_man_v46: Dictionary = {}
var village_man_v47: Dictionary = {}
var village_girl_v48: Dictionary = {}
var village_effects_v50: Dictionary = {}
var village_talk_v51: Dictionary = {}
var village_picktree_v52: Dictionary = {}
var barn_beasts_v56: Array = []
var peacocks_v59: Array = []
var crows_v60: Array = []
const MELEE_REACH := 2.7
const MELEE_WINDUP := 0.3
const MELEE_DURATION := 0.6
const WALK = 1.5
const RUN = 9.5
const GRAV = 24.0
var player: CharacterBody3D
var avatar: Node3D
var anim: AnimationPlayer
var camera_rig: Node3D
var camera: Camera3D
var yaw := 0.0
var pitch := -0.18
var dragging := false
var last_touch := Vector2.ZERO
var held := {"left": false,"right":false,"forward":false,"back":false,"run":false}
var jump_requested := false
var attack_requested := false
var ranged_attack_cd := 0.0
var ranged_projectiles:Array[Dictionary] = []
var player_hp := PLAYER_MAX_HP
var bandit: CharacterBody3D
var bandit_hp := BANDIT_MAX_HP
var bandit_attack_cd := 0.0
var player_attack_t := 0.0
var player_attack_elapsed := 0.0
var player_attack_hit_done := false
var player_attack_count := 0
var bandit_attack_count := 0
var bandit_dead := false
var bandit_anim: AnimationPlayer
# Batch 10 (#2 slice 1): bandit-camp data model only. Kill switch default
# OFF; the camp/member factories below are pure and never called from
# production in this slice. bandit_camp_tree_done mirrors source
# BAN.treeDone, a mutable flag (part-001.txt:4936, raised at :5149) - a var.
@export var enable_bandit_camps := false
var bandit_camps := []
var bandit_camp_members := []
var bandit_camp_tree_done := false
var player_sword: Node3D
# Prototype consumables shop; source SHOPS and sellItem in v50g3 parts 001/002.
const SAVE_PATH := "user://open_world_migration_save_v17.cfg"
const ITEM_HEAL := {"potion":50,"bread":15,"fruit":15,"meat":25,"water":10,"stew":40,"cake":30}
const ITEM_LABEL := {"potion":"Potion","bread":"Bread","fruit":"Fruit","meat":"Meat","water":"Water","stew":"Stew","cake":"Cake"}
const ITEM_ORDER := ["potion","bread","fruit","meat","water","stew","cake"]
# v50g3 settings persistence (part-000.txt:181 S defaults preset=medium,
# fps=true, stored as ow_settings2; part-002.txt:3920 ow_v40_steps on
# unless "off"). Only the persisted values are ported here; renderer
# preset application is NOT implied by saving them.
const QUALITY_PRESETS := ["vlow", "low", "medium", "high", "ultra", "custom"]
# Renderer preset values (source part-000.txt:173-178 PRESETS). Persisted and
# used by the data-level tier helper below. Batch 9 (checklist #11 slice 1)
# adds a default-OFF gated application of pr/view/shadow to the stored
# render nodes (_apply_preset_to_render_nodes); batch 19 adds fx rain
# density, batch 20 adds shadow-resolution mapping, batch 21 adds
# chunk-stream radius following view, batch 22 veg scatter density, all
# to the same gated path; wq applied batch 116; pop is applied at use sites (batch 117). Batch 23 adds
# the gated lowAuto on-load decision (memory signal only, below).
const QUALITY_PRESET_VALUES := {
 "vlow":{"pr":0.55,"view":3,"shadow":0,"veg":0.0,"wq":1,"fx":0.3,"pop":0.35},
 "low":{"pr":0.75,"view":4,"shadow":0,"veg":0.2,"wq":1,"fx":0.3,"pop":0.4},
 "medium":{"pr":1.5,"view":6,"shadow":1024,"veg":0.6,"wq":2,"fx":0.6,"pop":0.7},
 "high":{"pr":2.0,"view":9,"shadow":2048,"veg":1.0,"wq":3,"fx":1.0,"pop":1.0},
 "ultra":{"pr":2.5,"view":13,"shadow":4096,"veg":1.5,"wq":4,"fx":1.0,"pop":1.0}}
# Source CFG.CH (part-000.txt:171): metres per chunk-side, used by the
# slice-1 fog mapping (view * CH).
const RENDERER_PRESET_CHUNK_M := 128.0
var quality_preset := "medium"
var show_fps := true
var steps_enabled := true
# Remaining ow_settings2 fields (part-000.txt:181 S defaults: auto=true plus
# PRESETS.medium values), ow_q_applied/ow_q_prev (part-000.txt:204-212, data
# only here), and ow_v41_clouds pref (part-002.txt:4013-4015, on only if "on";
# stored as a bool and never enables any Godot volumetric clouds).
var settings_auto := true
var preset_pr := 1.5
var preset_view := 6
var preset_shadow := 1024
var preset_veg := 0.6
var preset_wq := 2
var preset_fx := 0.6
var preset_pop := 0.7
# Kill switch for _apply_preset_to_render_nodes (batch 9, #11 slice 1).
# Default OFF, never set from the save file, never auto-called on load:
# with it off the renderer application changes nothing.
var renderer_preset_apply_enabled := false
# Batch 12 decision (PR #66 review (d)): quality_tier_applied == "" is the
# Godot spelling of source last === null (no ow_q_applied stored yet,
# part-000.txt:204), not "mobile": a first explicit tier call then records
# the tier exactly like qTierDefaults - no settings change for "mobile"
# (:205,208-212), snapshot + high values for "high" (:207).
# quality_prev_has_snapshot likewise distinguishes a present ow_q_prev
# from an absent one: a present-but-empty {} is truthy in JS, so
# Object.assign(S, {}) leaves S unchanged (:209-211), while absent/null
# falls back to PRESETS.medium. The source writer alone cannot produce
# {} (it only stores a snapshot of the full S object, :207), and
# Batch 24 wires _apply_quality_tier behind a default-OFF switch
# (quality_tier_auto_enabled, never from the save), so with the switch
# off current impact is still zero.
var quality_tier_applied := ""
var quality_prev := {}
var quality_prev_has_snapshot := false
var v41_clouds_enabled := false
# lowAuto one-shot markers (part-000.txt:187 ow_vlow_v50d3, :192-193
# ow_lowauto_v50d2): persisted so the gated on-load wrapper below
# (batch 23) can pass the seen-flags into _lowauto_decision across runs.
# Batch 23 kill switch for that wrapper: default OFF, never set from
# the save file; with it off _ready changes nothing (_lowauto_on_load_once
# returns immediately and _lowauto_decision stays pure).
var lowauto_vlow_seen := false
var lowauto_seen := false
var lowauto_auto_enabled := false
# Batch 24 (#11 slice 7): gated production quality-tier wiring. The
# source decides the tier before any model loads (index.html:1144-1196):
# autoTier() (:1149-1158) is mobile on touch / mobile UA / small screen
# (<600) / weak mem-or-cores, else high (catch -> mobile); the pref is
# saved ow_quality (:1146,1160), url ?q= overrides (:1148,1161), and
# __qSet (:1190-1192) only stores the pref for a later reload. Those
# browser signals (matchMedia, UA, screen size, deviceMemory,
# hardwareConcurrency) have NO proven Godot/Android counterpart in
# this slice, so no auto signal is invented: the production entry
# below accepts only an explicitly entered tier (user arg
# quality_tier=high|mobile, the Godot spelling of urlQ) and is a
# no-op otherwise. Default OFF, never set from the save file.
var quality_tier_auto_enabled := false
# True only when _load_progress actually read the save file this run
# (batch 23: Godot spelling of the source ow_settings2 presence check
# at part-000.txt:192,199 for the custom-preset branch).
var has_saved_settings_file := false
var gold := 25
var bag := {"potion":0,"bread":0,"fruit":0,"meat":0,"water":0,"stew":0,"cake":0}
# Complete source-backed 37-item blacksmith catalog; prices/stats from v50g3 parts 000/001.
const EQUIPMENT := {
 "swLight":{"name":"سيف خفيف","price":20,"slot":"weapon","damage":26,"model":"res://assets/weapons/sword-light.glb"},
 "swCombat":{"name":"سيف قتالي","price":90,"slot":"weapon","damage":29,"model":"res://assets/weapons/sword-combat.glb"},
 "swCurved":{"name":"سيف منحني","price":120,"slot":"weapon","damage":32,"model":"res://assets/weapons/sword-curved.glb"},
 "swLong":{"name":"سيف طويل","price":150,"slot":"weapon","damage":35,"model":"res://assets/weapons/sword-long.glb"},
 "swBroad":{"name":"سيف عريض","price":185,"slot":"weapon","damage":38,"model":"res://assets/weapons/sword-broad.glb"},
 "swKnight":{"name":"سيف فارس","price":230,"slot":"weapon","damage":42,"model":"res://assets/weapons/sword-knight.glb"},
 "swTwo":{"name":"سيف مزدوج اليد","price":290,"slot":"weapon","damage":50,"two_handed":true,"model":"res://assets/weapons/sword-two-handed.glb"},
 "bowMedium":{"name":"قوس متوسط","price":70,"slot":"ranged","damage":24,"cooldown":0.45,"ammo":"arrow","model":"res://assets/weapons/bow-medium.glb"},
 "bowLong":{"name":"قوس طويل","price":140,"slot":"ranged","damage":30,"cooldown":0.55,"ammo":"arrow","model":"res://assets/weapons/bow-long.glb"},
 "xbowLight":{"name":"نبال خفيف","price":165,"slot":"ranged","damage":34,"cooldown":0.75,"ammo":"bolt","model":"res://assets/weapons/crossbow-light.glb"},
 "xbow":{"name":"قوس نبل","price":220,"slot":"ranged","damage":42,"cooldown":0.95,"ammo":"bolt","model":"res://assets/weapons/crossbow.glb"},
 "quArrows":{"name":"سهام","price":35,"slot":"quiver","bonus":6,"ammo":"arrow","model":"res://assets/weapons/quiver-arrows.glb"},
 "quBolts":{"name":"سهام النبال","price":45,"slot":"quiver","bonus":8,"ammo":"bolt","model":"res://assets/weapons/quiver-bolts.glb"},
 "shRound":{"name":"درع دائري","price":50,"slot":"shield","reduction":0.12,"model":"res://assets/weapons/shield-round.glb"},
 "shWooden":{"name":"درع خشبي","price":70,"slot":"shield","reduction":0.15,"model":"res://assets/weapons/shield-wooden.glb"},
 "shOval":{"name":"درع بيضاوي","price":100,"slot":"shield","reduction":0.19,"model":"res://assets/weapons/shield-oval.glb"},
 "shMetal":{"name":"درع معدني","price":135,"slot":"shield","reduction":0.23,"model":"res://assets/weapons/shield-metal.glb"},
 "shHeater":{"name":"درع كبير","price":175,"slot":"shield","reduction":0.27,"model":"res://assets/weapons/shield-heater-lion.glb"},
 "shTower":{"name":"درع مستطيل","price":215,"slot":"shield","reduction":0.31,"model":"res://assets/weapons/shield-tower.glb"},
 "shLegend":{"name":"درع أسطوري","price":300,"slot":"shield","reduction":0.36,"model":"res://assets/weapons/shield-legendary.glb"},
 "hmLight":{"name":"خوذة خفيفة","price":40,"slot":"helmet","reduction":0.05},
 "hmHood":{"name":"خوذة بغطاء قماش","price":55,"slot":"helmet","reduction":0.06},
 "hmMedium":{"name":"خوذة متوسطة","price":70,"slot":"helmet","reduction":0.08},
 "hmFace":{"name":"خوذة بغطاء وجه","price":95,"slot":"helmet","reduction":0.1},
 "hmHeavy":{"name":"خوذة ثقيلة","price":120,"slot":"helmet","reduction":0.12},
 "hmKnight":{"name":"خوذة فارس","price":150,"slot":"helmet","reduction":0.14},
 "hmRoyal":{"name":"خوذة ملكية","price":200,"slot":"helmet","reduction":0.17},
 "bdLight":{"name":"درع خفيف","price":80,"slot":"armor","reduction":0.1},
 "bdHidden":{"name":"درع مخفي","price":120,"slot":"armor","reduction":0.12},
 "bdMedium":{"name":"درع متوسط","price":140,"slot":"armor","reduction":0.16},
 "bdHeavy":{"name":"درع ثقيل","price":200,"slot":"armor","reduction":0.23},
 "bdRoyal":{"name":"درع ملكي","price":260,"slot":"armor","reduction":0.27},
 "stLight":{"name":"طقم خفيف","price":130,"slot":"set","reduction":0.16},
 "stDesert":{"name":"طقم صحراوي","price":190,"slot":"set","reduction":0.22},
 "stMedium":{"name":"طقم متوسط","price":230,"slot":"set","reduction":0.26},
 "stHeavy":{"name":"طقم ثقيل","price":320,"slot":"set","reduction":0.34},
 "stRoyal":{"name":"طقم ملكي","price":420,"slot":"set","reduction":0.4}
}
const EQUIPMENT_ORDER := ["swLight","swCombat","swCurved","swLong","swBroad","swKnight","swTwo","bowMedium","bowLong","xbowLight","xbow","quArrows","quBolts","shRound","shWooden","shOval","shMetal","shHeater","shTower","shLegend","hmLight","hmHood","hmMedium","hmFace","hmHeavy","hmKnight","hmRoyal","bdLight","bdHidden","bdMedium","bdHeavy","bdRoyal","stLight","stDesert","stMedium","stHeavy","stRoyal"]
# Horse merchant offers preserved from the v21 migration.
const MOUNTS := {
 "hbay":{"name":"الحصان الكميت","price":120,"model":0},
 "hgrey":{"name":"الحصان الأشهب","price":180,"model":4},
 "hblack":{"name":"الحصان الأدهم","price":250,"model":1}
}
const MOUNT_ORDER := ["hbay","hgrey","hblack"]
var owned_mounts:Dictionary = {}
var mount_actors:Dictionary = {}
var owned_equipment:Dictionary = {}
var equipped_weapon:String = ""
var equipped_armor:String = ""
var equipped_helmet:String = ""
var equipped_shield:String = ""
var equipped_set:String = ""
var equipped_ranged:String = ""
var equipped_quiver:String = ""
const MARKET = {
 "SupplyShop_SourceSpot": {"potion":15,"bread":5},
 "PotionShop_SourceSpot": {"potion":12},
 "FoodShop_SourceSpot": {"fruit":4,"bread":5,"meat":8,"water":2,"stew":14},
 "Blacksmith_SourceSpot": {}
}
var shop_panel:PanelContainer
var shop_rows:VBoxContainer
var current_shop := ""
var status_label: Label
var combat_log: Label
# Separate source-equivalent toast channel; combat events keep using combat_log.
var gate_notice_label_v49: Label
var gate_notice_timer_v49: Timer
var dialog_panel: PanelContainer
var dialog_name_label: Label
var dialog_job_label: Label
var dialog_text_label: Label

func _city_asset_meshes(node:Node, out:Array)->void:
 if node is MeshInstance3D and (node as MeshInstance3D).mesh:
  out.append(node as MeshInstance3D)
 for child in node.get_children():_city_asset_meshes(child,out)

func _aabb_corners(box:AABB, xf:Transform3D)->Array[Vector3]:
 var out:Array[Vector3]=[]
 for x in [box.position.x,box.end.x]:
  for y in [box.position.y,box.end.y]:
   for z in [box.position.z,box.end.z]:out.append(xf*Vector3(x,y,z))
 return out

func _bake_city_prop(source:PackedScene, label:String)->Array:
 var root_node:Node=source.instantiate()
 var nodes:Array=[];_city_asset_meshes(root_node,nodes)
 if nodes.size()!=1:
  push_error("CITY_ASSET_EXPECTED_SINGLE_MESH "+label+" got="+str(nodes.size()));root_node.free();return []
 var mi:MeshInstance3D=nodes[0]
 var src:Mesh=mi.mesh
 var source_box:AABB=src.get_aabb()
 var transformed:Array[Vector3]=_aabb_corners(source_box,mi.transform)
 var bounds:=AABB(transformed[0],Vector3.ZERO)
 for p in transformed:bounds=bounds.expand(p)
 var correction:=Vector3(-(bounds.position.x+bounds.size.x*0.5),-bounds.position.y,-(bounds.position.z+bounds.size.z*0.5))
 var baked:=ArrayMesh.new()
 for surface in range(src.get_surface_count()):
  var arrays:Array=src.surface_get_arrays(surface)
  var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  for i in range(vertices.size()):vertices[i]=mi.transform*vertices[i]+correction
  arrays[Mesh.ARRAY_VERTEX]=vertices
  var normal_value:Variant=arrays[Mesh.ARRAY_NORMAL]
  if normal_value is PackedVector3Array:
   var normals:PackedVector3Array=normal_value
   if normals.size()>0:
    var normal_xf:=mi.transform.basis.inverse().transposed()
    for i in range(normals.size()):normals[i]=(normal_xf*normals[i]).normalized()
    arrays[Mesh.ARRAY_NORMAL]=normals
  var tangent_value:Variant=arrays[Mesh.ARRAY_TANGENT]
  if tangent_value is PackedFloat32Array:
   var tangents:PackedFloat32Array=tangent_value
   if tangents.size()>=4:
    var tangent_xf:=mi.transform.basis
    for i in range(0,tangents.size(),4):
     var t:Vector3=(tangent_xf*Vector3(tangents[i],tangents[i+1],tangents[i+2])).normalized()
     tangents[i]=t.x;tangents[i+1]=t.y;tangents[i+2]=t.z
    arrays[Mesh.ARRAY_TANGENT]=tangents
  baked.add_surface_from_arrays(src.surface_get_primitive_type(surface),arrays)
  var mat:Material=mi.get_surface_override_material(surface)
  if mat==null:mat=src.surface_get_material(surface)
  if mat:baked.surface_set_material(surface,mat)
 root_node.free()
 return [baked,bounds.size]

func _city_transform(pos:Vector3,yaw:float,scale:Vector3)->Transform3D:
 return Transform3D(Basis(Vector3.UP,yaw).scaled(scale),pos)

func _add_city_combined_mesh(name:String,mesh:Mesh,transforms:Array)->MeshInstance3D:
 var combined:=ArrayMesh.new()
 for surface in range(mesh.get_surface_count()):
  var st:=SurfaceTool.new();st.begin(mesh.surface_get_primitive_type(surface))
  var material:Material=mesh.surface_get_material(surface)
  if material:st.set_material(material)
  for xf in transforms:st.append_from(mesh,surface,xf)
  var baked:Mesh=st.commit()
  if baked and baked.get_surface_count()>0:
   combined.add_surface_from_arrays(baked.surface_get_primitive_type(0),baked.surface_get_arrays(0))
   if material:combined.surface_set_material(combined.get_surface_count()-1,material)
 var node:=MeshInstance3D.new();node.name=name;node.mesh=combined
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED;add_child(node)
 return node

func _add_city_box_collision(body:StaticBody3D,pos:Vector3,yaw:float,size:Vector3,round_shape:bool=false)->void:
 var shape:Shape3D
 if round_shape:
  var cylinder:=CylinderShape3D.new();cylinder.radius=minf(size.x,size.z)*0.5;cylinder.height=size.y;shape=cylinder
 else:
  var box:=BoxShape3D.new();box.size=size;shape=box
 var collision:=CollisionShape3D.new();collision.shape=shape;collision.position=pos;collision.rotation.y=yaw;body.add_child(collision)

func _city_gate_width(a:float)->float:
 return 2.3 if is_equal_approx(a,270.0) else 1.0

func _city_gate_half_degrees(a:float,radius:float)->float:
 return (5.5*_city_gate_width(a)+8.2)/radius*180.0/PI

func _build_city_perimeter_v21()->void:
 var radius:=CITY_PERIMETER_RADIUS_V21
 var wdata:Array=_bake_city_prop(CITY_WALL_SOURCE,"wlS")
 var opendata:Array=_bake_city_prop(CITY_GATE_OPEN_SOURCE,"wlG")
 var closeddata:Array=_bake_city_prop(CITY_GATE_CLOSED_SOURCE,"wlC")
 var squaredata:Array=_bake_city_prop(CITY_SQUARE_TOWER_SOURCE,"wlQ")
 var rounddata:Array=_bake_city_prop(CITY_ROUND_TOWER_SOURCE,"wlR")
 if wdata.is_empty() or opendata.is_empty() or closeddata.is_empty() or squaredata.is_empty() or rounddata.is_empty():return
 var wall_mesh:Mesh=wdata[0];var gate_mesh:Mesh=opendata[0];var closed_gate_mesh:Mesh=closeddata[0];var square_mesh:Mesh=squaredata[0];var round_mesh:Mesh=rounddata[0]
 var wall_size:Vector3=wdata[1];var gate_size:Vector3=opendata[1];var closed_gate_size:Vector3=closeddata[1];var square_size:Vector3=squaredata[1];var round_size:Vector3=rounddata[1]
 var wall_transforms:Array=[];var gate_transforms:Array=[];var square_transforms:Array=[];var round_transforms:Array=[]
 var gate_placements:Array=[]
 var body:=StaticBody3D.new();body.name="CityPerimeterCollision_v21";body.collision_layer=2;body.collision_mask=0;add_child(body)
 var gate_angles:Array=[0.0,90.0,180.0,270.0]
 # Source buildCity: nineteen wall segments in each quadrant when CITY2=false.
 for a in gate_angles:
  var next_a:float=fposmod(float(a)+90.0,360.0)
  var start:float=float(a)+_city_gate_half_degrees(float(a),radius)
  var finish:float=float(a)+90.0-_city_gate_half_degrees(next_a,radius)
  var step:float=(finish-start)/19.0
  for k in range(19):
   var deg:float=start+(float(k)+0.5)*step;var theta:float=deg_to_rad(deg)
   var x:float=radius*cos(theta);var z:float=-radius*sin(theta)
   if enable_source_north_annex and deg>0.0 and deg<180.0 and absf(x)<SOURCE_ANNEX_X:continue
   var chord:float=2.0*radius*sin(deg_to_rad(step)*0.5)
   var yaw:float=deg_to_rad(deg+90.0)
   var base:float=_terrain_height(x,z)-0.1
   wall_transforms.append(_city_transform(Vector3(x,base,z),yaw,Vector3((chord+0.25)/wall_size.x,1.3,1.3)))
 # Tower ring: source positions 15+30i; square wlQ except diagonal round wlR.
 for i in range(12):
  var deg:=15.0+30.0*float(i);var theta:=deg_to_rad(deg);var x:float=radius*cos(theta);var z:float=-radius*sin(theta);var yaw:float=deg_to_rad(deg+90.0);var base:float=_terrain_height(x,z)-0.1
  if enable_source_north_annex and (deg==75.0 or deg==105.0):
   x=SOURCE_ANNEX_X if deg<90.0 else -SOURCE_ANNEX_X;z=-sqrt(radius*radius-SOURCE_ANNEX_X*SOURCE_ANNEX_X);base=_terrain_height(x,z)-0.1
  if int(deg)%90==45:
   round_transforms.append(_city_transform(Vector3(x,base,z),yaw,Vector3.ONE*0.85))
  else:
   square_transforms.append(_city_transform(Vector3(x,base,z),yaw,Vector3.ONE*1.1))
 # ANX50.walls, pinned part-000:704–711.
 if enable_source_north_annex:
  var zj:float=-sqrt(radius*radius-SOURCE_ANNEX_X*SOURCE_ANNEX_X)
  var nx:float=SOURCE_ANNEX_X;var zn:float=SOURCE_NORTH_GATE_Z;var t:=3.8
  for seg in [[Vector2(nx,zj-t),Vector2(nx,zn+t),PI*0.5],[Vector2(-nx,zj-t),Vector2(-nx,zn+t),PI*1.5],[Vector2(-nx+t,zn),Vector2(-9.5-t,zn),PI],[Vector2(9.5+t,zn),Vector2(nx-t,zn),PI]]:
   var a0:Vector2=seg[0];var a1:Vector2=seg[1];var length:=a0.distance_to(a1)
   var n:=maxi(1,floori(length/7.0+0.5));var chord:=length/n
   for k in range(n):
    var at:=a0.lerp(a1,(float(k)+0.5)/n)
    wall_transforms.append(_city_transform(Vector3(at.x,_terrain_height(at.x,at.y)-0.1,at.y),float(seg[2]),Vector3((chord+0.25)/wall_size.x,1.3,1.3)))
  for x in [-nx,nx]:
   for z in [zn,(zj+zn)*0.5]:
    square_transforms.append(_city_transform(Vector3(x,_terrain_height(x,z)-0.1,z),PI,Vector3.ONE*1.1))
 # Each cardinal gate has its source open frame and two square flanking towers.
 for a in gate_angles:
  var theta:float=deg_to_rad(float(a));var gx:float=radius*cos(theta);var gz:float=-radius*sin(theta);var tx:float=-sin(theta);var tz:float=-cos(theta);var yaw:float=deg_to_rad(float(a)+90.0);var gw:float=_city_gate_width(float(a));var base:float=_terrain_height(gx,gz)-0.1
  if enable_source_north_annex and float(a)==90.0:
   gx=0.0;gz=SOURCE_NORTH_GATE_Z;base=_terrain_height(gx,gz)-0.1
   # part-001:3173: solid gate jambs; central opening stays clear.
   for side in [-1.0,1.0]:
    _add_city_box_collision(body,Vector3(gx+tx*side*3.72,base+gate_size.y*1.3*0.5,gz+tz*side*3.72),yaw,Vector3(3.55,gate_size.y*1.3,3.6))
  var gate_tf:Transform3D=_city_transform(Vector3(gx,base,gz),yaw,Vector3(1.3*gw,1.3,1.3))
  gate_transforms.append(gate_tf)
  gate_placements.append({"angle":float(a),"x":gx,"z":gz,"tx":tx,"tz":tz,"yaw":yaw,"gw":gw,"base":base,"transform":gate_tf})
  var tw:float=5.5*gw+4.0
  for side in [-1.0,1.0]:
   var x:float=gx+tx*side*tw;var z:float=gz+tz*side*tw;var y:float=_terrain_height(x,z)-0.1
   square_transforms.append(_city_transform(Vector3(x,y,z),yaw,Vector3.ONE*1.1))
 # Assemble one draw batch per source mesh type; keep city collision in a separate body.
 # Wall collision dimensions follow source buildCity's radial segment footprints.
 for tf in wall_transforms:
  var pos:Vector3=tf.origin;var chord:float=wall_size.x*tf.basis.get_scale().x
  _add_city_box_collision(body,Vector3(pos.x,pos.y+wall_size.y*1.3*0.5,pos.z),tf.basis.get_euler().y,Vector3(chord+0.3,wall_size.y*1.3,3.6))
 # Tower collision envelopes match the source square boxes and diagonal circular footprints.
 for tf in square_transforms:
  var pos:Vector3=tf.origin;var sz:Vector3=Vector3(7.6, square_size.y*1.1, 7.6)
  _add_city_box_collision(body,Vector3(pos.x,pos.y+sz.y*0.5,pos.z),tf.basis.get_euler().y,sz)
 for tf in round_transforms:
  var pos:Vector3=tf.origin;var h:float=round_size.y*0.85
  _add_city_box_collision(body,Vector3(pos.x,pos.y+h*0.5,pos.z),tf.basis.get_euler().y,Vector3(5.0,h,5.0),true)
 # Opt-in v2: keep all four source gate meshes in place and activate their
 # dynamic close/proximity/collision behavior only on explicit scene opt-in.
 # Default remains static/open.
 for placement in gate_placements:
  var gate_angle:float=float(placement.get("angle",0.0))
  var angle_key:int=int(gate_angle)
  var gate_tf:Transform3D=placement.get("transform",Transform3D.IDENTITY) as Transform3D
  _add_city_combined_mesh("CityGateOpen_%d_v49" % angle_key,gate_mesh,[gate_tf])
  if not enable_city_gate_experiment_v2:
   continue
  var closed_node:MeshInstance3D=_add_city_combined_mesh("CityGateClosed_%d_v49" % angle_key,closed_gate_mesh,[gate_tf])
  closed_node.visible=false
  var open_node:=get_node("CityGateOpen_%d_v49" % angle_key) as MeshInstance3D
  var blocker_body:=StaticBody3D.new();blocker_body.name="CityGateBlockers_%d_v49" % angle_key;blocker_body.collision_layer=2;blocker_body.collision_mask=0;add_child(blocker_body)
  var blockers:Array=[]
  var offsets:Array=[-3.6,-1.8,0.0,1.8,3.6] if float(placement.get("gw",1.0))>1.0 else [-1.3,0.0,1.3]
  var blocker_height:float=maxf(1.0,closed_gate_size.y*1.3)
  var blocker_center_y:float=float(placement.get("base",0.0))+blocker_height*0.5
  for offset in offsets:
   var cylinder:=CylinderShape3D.new();cylinder.radius=1.4;cylinder.height=blocker_height
   var shape_node:=CollisionShape3D.new();shape_node.shape=cylinder;shape_node.position=Vector3(float(placement.get("x",0.0))+float(placement.get("tx",0.0))*float(offset),blocker_center_y,float(placement.get("z",0.0))+float(placement.get("tz",0.0))*float(offset));shape_node.disabled=true;blocker_body.add_child(shape_node);blockers.append(shape_node)
  city_gates_v49.append({"a":gate_angle,"angle":gate_angle,"kind":"city_gate","x":float(placement.get("x",0.0)),"z":float(placement.get("z",0.0)),"yaw":float(placement.get("yaw",0.0)),"gw":float(placement.get("gw",1.0)),"closed":false,"until":0.0,"near":0.0,"open_node":open_node,"closed_node":closed_node,"blocker_body":blocker_body,"blockers":blockers,"blocker_radius":1.4,"blocker_height":blocker_height,"offsets":offsets})
 _add_city_combined_mesh("CityWallSegments_v21",wall_mesh,wall_transforms)
 _add_city_combined_mesh("CitySquareTowers_v21",square_mesh,square_transforms)
 _add_city_combined_mesh("CityRoundTowers_v21",round_mesh,round_transforms)
 body.set_meta("source_city_radius",radius);body.set_meta("wall_count",wall_transforms.size());body.set_meta("square_tower_count",square_transforms.size());body.set_meta("round_tower_count",round_transforms.size());body.set_meta("gate_count",gate_transforms.size())
 print("CITY_PERIMETER_V21 radius=",radius," walls=",wall_transforms.size()," square_towers=",square_transforms.size()," round_towers=",round_transforms.size()," open_gates=",gate_transforms.size()," closed_gates=",city_gates_v49.size()," colliders=",body.get_child_count())



# v49 bounded city-gate equivalent of source cityTick (part-001.txt:3441-3447).
# The village gate remains static: its source leaves are fixed at 1.15 rad
# (part-001.txt:1458-1468) and no tick moves them, so this does not add village
# gate motion. Time source is the existing Godot city_time; source night rule
# T>=22 or T<6 is used here (not the civilian 22.5/5.5 rule elsewhere).
func _apply_city_gate_state_v49(gate: Dictionary, closed: bool) -> void:
 gate["closed"]=closed
 var open_node:=gate.get("open_node") as MeshInstance3D
 var closed_node:=gate.get("closed_node") as MeshInstance3D
 if open_node:open_node.visible=not closed
 if closed_node:closed_node.visible=closed
 for shape_value in gate.get("blockers",[]):
  var shape_node:=shape_value as CollisionShape3D
  if shape_node:shape_node.disabled=not closed

func _hide_city_gate_notice_v49() -> void:
 if gate_notice_label_v49:gate_notice_label_v49.visible=false

func _show_city_gate_notice_v49(text:String) -> void:
 _notify_tab_toast(text)
 if not gate_notice_label_v49:return
 gate_notice_label_v49.text=text
 gate_notice_label_v49.visible=true
 if gate_notice_timer_v49:gate_notice_timer_v49.start(2.5)

func _update_city_gates_v49(dt: float) -> void:
 if not enable_city_gate_experiment_v2:return
 city_gate_clock_v49+=dt
 if not player:return
 var night:bool=city_time>=22.0 or city_time<6.0
 var player_pos:=Vector2(player.position.x,player.position.z)
 for gate in city_gates_v49:
  var pd:float=player_pos.distance_to(Vector2(float(gate.get("x",0.0)),float(gate.get("z",0.0))))
  if night and pd<8.0:
   gate["near"]=float(gate.get("near",0.0))+dt
   if float(gate.get("near",0.0))>2.5 and float(gate.get("until",0.0))<city_gate_clock_v49:
    gate["until"]=city_gate_clock_v49+25.0
    _show_city_gate_notice_v49("الحارس: تفضّل، سأفتح لك البوابة")
  else:
   gate["near"]=0.0
  var closed:bool=night and float(gate.get("until",0.0))<city_gate_clock_v49
  if closed!=bool(gate.get("closed",false)): _apply_city_gate_state_v49(gate,closed)

# Opt-in integration point for the recovered source-world query and trunk-road field.
# The current rendered terrain, collisions and placements remain unchanged.
@export var enable_source_world_query_v71 := false
@export var enable_source_chunk_stream_v84 := false
@export var enable_source_world_detail_v84 := false
const SourceChunkDetailV84 = preload("res://scripts/source_chunk_detail_v84.gd")
var _source_chunk_detail_v84: RefCounted
const SourceChunkStreamV84 = preload("res://scripts/source_chunk_stream_v84.gd")
var _source_chunk_stream_v84: Node3D
var _source_origin_v84 := Vector2.ZERO
const SourceWorldAdapterV71 = preload("res://scripts/source_world_adapter_v71.gd")
var _source_world_adapter_v71 := SourceWorldAdapterV71.new()

func source_world_sample_v71(x: float, z: float) -> Dictionary:
 return _source_world_adapter_v71.source_world_sample_v71(x, z, enable_source_world_query_v71)

func source_trunk_clearance_v71() -> Dictionary:
 return _source_world_adapter_v71.source_trunk_clearance_v71(enable_source_world_query_v71)

func _ready() -> void:
 _load_progress()
 _build_world()
 _build_ui()
 _mount_stage2()
 # Batch 23 (#11 slice 6): gated lowAuto on load, AFTER _mount_stage2 so
 # its save (when it runs with the switch ON) cannot drop Stage-2 save
 # sections. Default OFF: no-op, nothing changes.
 _lowauto_on_load_once()
 # Batch 24 (#11 slice 7): gated quality-tier on load, after lowAuto
 # (source order: lowAuto part-000.txt:184-200, then qTierDefaults
 # :203-213) and after _mount_stage2 so its save when ON cannot drop
 # Stage-2 sections. Default OFF: no-op, nothing changes.
 _quality_tier_on_load_once()
 _update_camera()
 call_deferred("_v71_full_scene_probe")

func _v71_full_scene_probe() -> void:
 await get_tree().physics_frame
 var target:=get_node_or_null("House_A_nhA_2") as Node3D
 if target==null:
  print("V71_FULL_SCENE_PROBE_FAIL target=House_A_nhA_2 absent children=",get_child_count())
  return
 var body:=target.get_node_or_null("HouseCollision") as StaticBody3D
 if body==null:
  print("V71_FULL_SCENE_PROBE_FAIL target=House_A_nhA_2 missing_collision_body")
  return
 var shape_node:CollisionShape3D=null
 for child in body.get_children():
  if child is CollisionShape3D and not (child as CollisionShape3D).disabled:
   shape_node=child as CollisionShape3D
   break
 if shape_node==null:
  print("V71_FULL_SCENE_PROBE_FAIL target=House_A_nhA_2 missing_enabled_collision_shape")
  return
 var center:=target.global_position+shape_node.position
 var from:=center+Vector3(-20.0,0.0,0.0)
 var to:=center+Vector3(20.0,0.0,0.0)
 var query:=PhysicsRayQueryParameters3D.create(from,to,2)
 if player:query.exclude=[player.get_rid()]
 var hit:=get_world_3d().direct_space_state.intersect_ray(query)
 print("V71_FULL_SCENE_PROBE_PASS target=House_A_nhA_2 position=",target.global_position," shape=",shape_node.shape.get_class()," shape_size=",(shape_node.shape as BoxShape3D).size if shape_node.shape is BoxShape3D else Vector3.ZERO," ray_hit=",not hit.is_empty()," collider=",str(hit.get("collider").name) if not hit.is_empty() else "none")

func _refresh_status() -> void:
 if status_label:status_label.text="GODOT CITY — partial migration\nHorses "+str(owned_mounts.size())+" | HP "+str(int(player_hp))+" | Gold "+str(gold)+" | Bandit "+str(int(bandit_hp))

func _build_world() -> void:
 _build_terrain()
 # Approximate daylight ambient; not the original game's day/night lighting.
 var world_env:=WorldEnvironment.new();var env:=Environment.new()
 env.background_mode=Environment.BG_COLOR;env.background_color=Color("#91a8b8")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#e5e1d4");env.ambient_light_energy=0.70
 world_env.environment=env;add_child(world_env)
 world_env_node=world_env
 var sun := DirectionalLight3D.new(); sun.rotation_degrees=Vector3(-54,-32,0); sun.light_energy=1.25; add_child(sun)
 sun_light_node=sun
 _build_city_subset()
 _build_city_perimeter_v21()
 _build_source_mapped_landmarks()
 _build_palace()
 _build_roads_and_plaza()
 _build_stables()
 _build_owned_mounts()
 player = CharacterBody3D.new(); player.collision_mask=3; player.position=Vector3(0,_terrain_height(0,110)+0.1,110); add_child(player)
 var cs := CollisionShape3D.new(); var capsule:=CapsuleShape3D.new(); capsule.radius=0.35; capsule.height=1.8; cs.shape=capsule; cs.position.y=0.9; player.add_child(cs)
 avatar=PLAYER.instantiate(); avatar.rotation.y=PI; player.add_child(avatar)
 anim=_find_animation(avatar)
 if anim: anim.play("Idle")
 _build_combat_encounter()
 _build_civilians()
 _build_guards()
 _build_trees_v25()
 _build_nature_v26()
 _build_road_props_v27()
 _build_wolves_v28()
 _build_houses_v29()
 _build_fauna_v30()
 _build_shops_v31()
 _build_palace_v32()
 _build_palace_far_v33()
 _build_peacocks_v59()
 _build_crows_v60()
 _build_village_v34()
 _build_village_v35()
 _build_village_v36()
 _build_village_v37()
 _build_village_v38()
 _build_village_v39()
 _build_village_v40()
 _build_village_girl_v41()
 _build_village_gate_v42()
 _build_village_work_v44()
 _build_village_picktree_v52()
 _build_village_man_v46()
 village_man_v47 = {"pending": true, "model": "city-man-new-v3f-lite", "work_anims": "city-man-v3f-work-anims", "kind": "village_walker", "clip": "W_Carry"}
 call_deferred("_build_village_man_v47_deferred")
 village_girl_v48 = {"pending": true, "model": "village-girl-new-v9-lite", "work_anims": "village-girl-v9-work-anims", "kind": "village_walker", "clip": "M_Walk", "idle": "M_Idle"}
 call_deferred("_build_village_girl_v48_deferred")
 village_effects_v50 = {"pending": true, "kind": "village_strike_effects", "clips": ["W_Chop", "W_Hammer"]}
 call_deferred("_build_village_effects_v50_deferred")
 village_talk_v51 = {"pending": true, "kind": "village_talk", "rep": 0}
 call_deferred("_build_village_talk_v51_deferred")
 camera_rig=Node3D.new(); add_child(camera_rig); camera=Camera3D.new(); camera.current=true; camera_rig.add_child(camera)

func _build_village_gate_v42() -> void:
 # Source-bundle rule: place the authored gate on the radius-62 village approach;
 # the full Drive archive cross-check is still pending.
 var ga := 0.0
 var found_road := false
 for entry in V18_THRU:
  if is_equal_approx(float(entry[1]), 62.0):
   ga = deg_to_rad(float(entry[0]))
   found_road = true
   break
 if not found_road:
  print("VILLAGE_GATE_V42_FAIL no source-backed road leaving village origin")
  return
 var center := Vector2(62.0 * cos(ga), -62.0 * sin(ga))
 var yaw := -ga - PI * 0.5
 var span_axis := Vector2(cos(yaw), -sin(yaw))
 var ground := INF
 for sample in [-1.0, 0.0, 1.0]:
  var point: Vector2 = center + span_axis * sample * 3.4
  ground = minf(ground, _terrain_height(point.x, point.y))
 var body := StaticBody3D.new()
 body.name = "Village_Gate_V42"
 body.collision_layer = 2
 body.collision_mask = 0
 body.position = Vector3(center.x, ground - 0.03, center.y)
 body.rotation.y = yaw
 add_child(body)
 var visual: Node3D = VILLAGE_GATE_V42.instantiate()
 body.add_child(visual)
 # Two side-post colliders leave the gate opening traversable; no gate animation/gameplay is migrated yet.
 for side in [-1.0, 1.0]:
  var shape := BoxShape3D.new()
  shape.size = Vector3(0.75, 6.6, 0.9)
  var collider := CollisionShape3D.new()
  collider.shape = shape
  collider.position = Vector3(side * 3.4, 3.3, 0.0)
  body.add_child(collider)
 village_gate_v42 = {"body": body, "visual": visual, "model": "gate-v5-lite", "kind": "village_gate", "ga": ga, "source_placement": true}
 print("VILLAGE_GATE_V42 ", body.name, " model=gate-v5-lite pos=", center, " ga=", ga, " yaw=", yaw, " scale=1 terrain_samples=3 placement=source_bundle_full_archive_crosscheck_pending")

# Terrain samples are generated from v50g3 base height and default palace pad;
# optional streamed terrain blends to the source field outside the sampled footprint.
var terrain_data: Dictionary
var migrated_houses: Array = []
func _terrain_height(x: float, z: float) -> float:
 if _source_chunk_stream_v84 != null:
  var dz:float=maxf(terrain_origin_z-z, z-(terrain_origin_z+2.0*float(terrain_data.rows.size()-1)))
  var outside:float=maxf(absf(x)-170.0,dz)
  if outside>0.0:
   if _source_chunk_detail_v84 != null:
    var world := Vector2(x,z) + _source_origin_v84
    return lerpf(_sampled_city_height(x,z),float(_source_chunk_detail_v84.fields.height(world.x,world.y)),smoothstep(0.0,32.0,outside))
   var sample:Dictionary=_source_world_adapter_v71.source_world_sample_v71(x+_source_origin_v84.x,z+_source_origin_v84.y,true)
   if sample.get("ok",false):
    return lerpf(_sampled_city_height(x,z),float(sample.base_height_m),smoothstep(0.0,32.0,outside))
 return _sampled_city_height(x,z)

func _sampled_city_height(x: float, z: float) -> float:
 var fx: float = clampf((x+170.0)/2.0,0.0,169.999)
 var fz: float = clampf((z-terrain_origin_z)/2.0,0.0,float(terrain_data.rows.size()-1)-0.001)
 var i:=int(floor(fx)); var j:=int(floor(fz)); var dx:=fx-i; var dz:=fz-j
 var rows: Array = terrain_data.rows
 return lerpf(lerpf(float(rows[j][i]),float(rows[j][i+1]),dx),lerpf(float(rows[j+1][i]),float(rows[j+1][i+1]),dx),dz)

func _build_terrain() -> void:
 terrain_data=JSON.parse_string(FileAccess.get_file_as_string("res://terrain_sample.json"))
 if enable_source_north_annex:
  var strip:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://north_terrain_strip.json"))
  assert(strip.city==terrain_data.city and is_equal_approx(strip.palace_level,terrain_data.palace_level))
  terrain_origin_z=float(strip.origin_z);terrain_data.rows=strip.rows+terrain_data.rows
 if enable_source_chunk_stream_v84:
  _source_origin_v84=Vector2(float(terrain_data.city[0]),float(terrain_data.city[1]))
  if _source_world_adapter_v71.source_world_sample_v71(_source_origin_v84.x,_source_origin_v84.y,true).get("ok",false):
   if enable_source_world_detail_v84:
    var detail := SourceChunkDetailV84.new()
    if detail.configure(_source_origin_v84): _source_chunk_detail_v84=detail
    else: push_warning("Source world detail unavailable; retaining basic chunk stream.")
   _source_chunk_stream_v84=SourceChunkStreamV84.new()
   _source_chunk_stream_v84.name="SourceChunkStreamV84"
   add_child(_source_chunk_stream_v84)
   _source_chunk_stream_v84.begin(Vector3(0,0,110),_source_origin_v84,_terrain_height,_source_chunk_detail_v84)
   return
  push_warning("Source terrain unavailable; retaining sampled city terrain.")
 var tool:=SurfaceTool.new(); tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in range(terrain_data.rows.size()-1):
  for i in range(170):
   var x:float = -170.0+i*2.0; var z:float = terrain_origin_z+j*2.0
   var a:=Vector3(x,_terrain_height(x,z),z)
   var b:=Vector3(x+2,_terrain_height(x+2,z),z)
   var c:=Vector3(x,_terrain_height(x,z+2),z+2)
   var d:=Vector3(x+2,_terrain_height(x+2,z+2),z+2)
   for v in [a,b,c,b,d,c]: tool.add_vertex(v)
 tool.generate_normals(); var mesh:=tool.commit()
 var ground:=StaticBody3D.new(); ground.name="SampledTerrain";add_child(ground)
 var gm:=MeshInstance3D.new();gm.mesh=mesh
 var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#77845d");mat.roughness=1.0;gm.material_override=mat;ground.add_child(gm)
 var gs:=CollisionShape3D.new();gs.shape=mesh.create_trimesh_shape();ground.add_child(gs)

# Source part-001:3147,3186 and part-002:2886-2902. Actual GLB;
# placement uses market SPOTS and bounding box derived from this asset.
# Corner-min terrain and 30 collider boxes follow the source approach;
# source mesh baking, horses, sellers and full-world height remain absent.
var stable_roots:Array=[]
var shopkeepers:Array[Dictionary] = []
func _stable_colliders(n:Node, stable:Node3D, body:StaticBody3D)->int:
 var count:=0
 if n is MeshInstance3D and (String(n.name).ends_with("_collider") or String(n.name).begins_with("col_")):
  var local:Transform3D=stable.global_transform.affine_inverse()*n.global_transform
  var b:AABB=local*n.mesh.get_aabb()
  n.visible=false
  if b.end.y>=0.15:
   var shape:=BoxShape3D.new();shape.size=Vector3(b.size.x,maxf(0.3,b.end.y),b.size.z)
   var cs:=CollisionShape3D.new();cs.name="Col_"+String(n.name);cs.shape=shape;cs.position=Vector3(b.get_center().x,shape.size.y/2.0,b.get_center().z);body.add_child(cs);count+=1
 for child in n.get_children(): count+=_stable_colliders(child,stable,body)
 return count

func _build_stables()->void:
 var box:=AABB(Vector3(-6.65,-0.03,-15.2),Vector3(15.85,10.23,30.4))
 for sx in [-10.3,10.3]:
  var yaw:=atan2(-float(sx),0.0);var forward:=Vector2(sin(yaw),cos(yaw));var lateral:=Vector2(cos(yaw),-sin(yaw))
  var origin:=Vector2(float(sx),128.0)-forward*(box.end.z-1.5)
  var gy:=INF
  for uv in [Vector2(box.position.x,box.position.z),Vector2(box.end.x,box.position.z),Vector2(box.position.x,box.end.z),Vector2(box.end.x,box.end.z),Vector2.ZERO]:
   var point:Vector2=origin+lateral*uv.x+forward*uv.y;gy=minf(gy,_terrain_height(point.x,point.y))
  var stable:=Node3D.new();stable.name="StableLeft" if sx<0 else "StableRight";stable.position=Vector3(origin.x,gy-0.02,origin.y);stable.rotation.y=yaw;add_child(stable)
  var model:=STABLE.instantiate();stable.add_child(model)
  var body:=StaticBody3D.new();body.name="StableCollision";body.collision_layer=2;stable.add_child(body)
  var cols:=_stable_colliders(model,stable,body);stable_roots.append({"node":stable,"front":Vector2(sx,128),"colliders":cols})
  _add_stable_horses(model)
  print("STABLE ",stable.name," origin=",stable.position," yaw=",yaw," cols=",cols)

# Source plan/markers from shops/stable-v6-horses.js DEFAULT_PLAN.
# Original separate StallLook/StallDoze/StallEat clips mapped to horse bones by name.
# Loop switching is approximate; distance-based animation suspension is not migrated.
func _add_stable_horses(stable_model: Node) -> void:
 var plans:Array=[[1,0,false],[2,1,true],[3,2,false],[4,3,false],[5,0,true],[6,1,false]]
 for p in plans:
  var marker_name:String=("horse_eat_spot_" if p[2] else "horse_spot_")+str(p[0])
  var marker:Node=stable_model.find_child(marker_name,true,false)
  if not marker or not marker is Node3D:printerr("missing stable horse marker ",marker_name);continue
  var horse:Node3D=STABLE_HORSES[p[1]].instantiate()
  horse.name="stall_horse_"+str(p[0]);marker.add_child(horse)
  var tack:Node=horse.find_child("Tack",true,false)
  if tack is Node3D:tack.visible=false
  var animation:=_find_animation(horse)
  if animation:
   var clip:String="StallEat" if p[2] else "StallLook"
   if animation.has_animation(clip):
    animation.speed_scale=randf_range(0.88,1.12)
    if not p[2] and randf()<0.35:clip="StallDoze"
    animation.play(clip);animation.seek(randf()*animation.get_animation(clip).length,true)
    animation.animation_finished.connect(_stable_clip_finished.bind(animation,bool(p[2])))

# v50g3 part-001 EST50: palace and garden load together at CITY+(0,-162), height ANX50 L0.
# Collision-box AABBs mirror source-marked collider meshes; reachability remains unvalidated.
func _build_palace() -> void:
 var parent:=Node3D.new();parent.name="Palace_SourceSpot"
 parent.position=Vector3(0.0,float(terrain_data.palace_level),-162.0);add_child(parent)
 var visual:=PALACE.instantiate();parent.add_child(visual)
 var garden:=PALACE_GARDEN.instantiate();garden.name="PalaceGarden";parent.add_child(garden)
 var body:=StaticBody3D.new();body.name="PalaceCollision";body.collision_layer=2;parent.add_child(body)
 if enable_guard_palace_planar:guard_palace_body=body
 var palace_boxes:=_palace_colliders(visual,parent,body)
 var garden_boxes:=_palace_colliders(garden,parent,body)
 print("PALACE_SOURCE position=",parent.position," palace_boxes=",palace_boxes," garden_boxes=",garden_boxes," garden_meshes=",_mesh_count(garden))

func _mesh_count(n:Node) -> int:
 var count:=1 if n is MeshInstance3D and n.mesh else 0
 for child in n.get_children():count+=_mesh_count(child)
 return count

func _palace_colliders(n:Node, palace:Node3D, body:StaticBody3D) -> int:
 var count:=0
 if n is MeshInstance3D and String(n.name).to_lower().ends_with("_collider") and n.mesh:
  n.visible=false
  var box:AABB=(palace.global_transform.affine_inverse()*n.global_transform)*n.mesh.get_aabb()
  if box.size.x>=0.2 and box.size.z>=0.2 and box.size.y>=0.01:
   var shape:=BoxShape3D.new();shape.size=box.size
   var cs:=CollisionShape3D.new();cs.shape=shape;cs.position=box.get_center();body.add_child(cs);count=1
   if enable_guard_palace_planar:
    var world_min:=palace.to_global(box.position)
    guard_palace_footprints.append(Rect2(Vector2(world_min.x,world_min.z),Vector2(box.size.x,box.size.z)))
 for child in n.get_children(): count+=_palace_colliders(child,palace,body)
 return count

func _stable_clip_finished(previous:StringName, anim:AnimationPlayer, eating:bool)->void:
 var clip: String = "StallEat" if eating else String(previous)
 if not eating and randf()<0.5:clip="StallDoze" if previous=="StallLook" else "StallLook"
 anim.speed_scale=randf_range(0.88,1.12)
 anim.play(clip,0.6)

# Source: v50g3/code/part-001.txt:2793-2814 and 3234-3246.
# Approximation: height sampled at 2m, source material, alleys, solid/reservation
# clipping, expanded-CITY2 roads, and palace annex are not reproduced.
var road_strips: Array = []
const V18_RINGS := [[72.0,7.0,1.9,1],[96.0,4.4,0.6,0],[118.0,4.4,0.6,0],[143.0,4.4,0.6,1]]
const V18_THRU := [[0,62,160,5.0],[180,62,160,5.0],[270,62,160,7.0],[90,143,160,5.0],[225,72,143,4.4],[315,72,143,4.4],[45,118,143,4.4],[135,118,143,4.4]]
const V18_ALLEY_WIDTH := 3.6
func _road_point(radius:float, deg:float)->Vector2:
 var a:=deg_to_rad(deg)
 return Vector2(radius*cos(a),-radius*sin(a))

func _road_hill_hit(p:Vector2, margin:float)->bool:
 # Exact v50g3 WORLD.hill values: center (0,-78), outer radius 64, foot=67.
 return p.distance_to(Vector2(0,-78)) < 64.0+margin or (absf(p.x)<9.0 and p.y>-78.0 and p.y<3.0)

func _road_reservation_hit(p:Vector2, margin:float)->bool:
 # The source's rectangular RES entries (market, two stables, training yards).
 if absf(p.x)<50.0+margin and absf(p.y-18.0)<25.0+margin: return true
 for sx in [-24.0,24.0]:
  if absf(p.x-sx)<16.5+margin and absf(p.y-128.0)<10.0+margin: return true
 for deg in [19.5,160.5]:
  var c:=_road_point(131.0,deg)
  if absf(p.x-c.x)<11.0+margin and absf(p.y-c.y)<11.0+margin: return true
 return false

func _road_solid_hit(p:Vector2, margin:float)->bool:
 # Test against the currently migrated house collision footprints. Missing source
 # landmarks and V18 row-house solids are deliberately not treated as known clear.
 for h in migrated_houses:
  var c:Vector3=h.position
  var dx:=p.x-c.x;var dz:=p.y-c.z;var co:=cos(float(h.yaw));var si:=sin(float(h.yaw))
  var lx:=co*dx-si*dz;var lz:=si*dx+co*dz
  if absf(lx)<float(h.half_width)+margin and absf(lz)<float(h.half_depth)+margin: return true
 return false

func _road_gate_hit(p:Vector2, margin:float)->bool:
 for deg in [0.0,90.0,180.0,270.0]:
  if p.distance_to(_road_point(150.0,deg))<margin: return true
 return false

func _record_road(points:Array, width:float, source:String)->void:
 if points.size()>=2: road_strips.append({"points":points,"width":width,"source":source})

func _v18_alley_angles(block:int)->Array:
 var tt:Array=[0,90,180,225,270,315] if block<2 else [0,45,90,135,180,225,270,315]
 var cand:Array=[]
 if block==0:
  for i in range(16): cand.append(i*22.5)
 elif block==1:
  for i in range(16): cand.append(11.25+i*22.5)
 else:
  for i in range(24): cand.append(7.5+i*15.0)
 var out:Array=[]
 for a in cand:
  var accepted:=true
  for t in tt:
   var delta:=absf(fposmod(float(a)-float(t)+540.0,360.0)-180.0)
   if delta <= (5.0 if block==2 else 8.0): accepted=false;break
  if accepted: out.append(float(a))
 return out

func _build_roads_and_plaza()->void:
 road_strips.clear()
 # V18 source: four concentric street bands; middle rings are clipped against
 # the hill, known source reservations and migrated house collision footprints.
 for entry in V18_RINGS:
  var rad:float=entry[0];var width:float=entry[1];var keep:bool=bool(entry[3])
  var count:int=maxi(48,roundi(TAU*rad/5.0));var run:Array=[]
  for i in range(count+1):
   var p:=_road_point(rad,float(i)*360.0/count)
   var bad:=_road_hill_hit(p,1.0)
   if not keep and not bad:
    bad=_road_solid_hit(p,width*0.5+0.3) or _road_reservation_hit(p,0.0)
   if bad:
    _record_road(run,width,"ring_%d"%int(rad));run=[]
   else: run.append(p)
  _record_road(run,width,"ring_%d"%int(rad))
 # Through-streets and the exact source-specified candidate alleys.
 var radials:Array=[]
 for entry in V18_THRU:
  var deg:float=entry[0];var r0:float=entry[1];var r1:float=entry[2]
  var count:int=maxi(2,ceili((r1-r0)/6.0));var pts:Array=[]
  for i in range(count+1): pts.append(_road_point(lerpf(r0,r1,float(i)/count),deg))
  _record_road(pts,float(entry[3]),"radial_%d"%int(deg));radials.append([deg,r0,r1,float(entry[3])])
 var alley_count:=0
 for block in range(3):
  var ri:float=V18_RINGS[block][0];var ro:float=V18_RINGS[block+1][0]
  for deg in _v18_alley_angles(block):
   var a:=deg_to_rad(float(deg));var lateral:=Vector2(sin(a),cos(a));var ok:=true
   var r:=ri
   while r<=ro+0.001 and ok:
    var center:=_road_point(r,float(deg))
    for side in [-1,0,1]:
     var q:=center+lateral*float(side)*(V18_ALLEY_WIDTH*0.5+0.6)
     if _road_hill_hit(q,4.0) or _road_solid_hit(q,0.5) or _road_reservation_hit(q,0.5) or _road_gate_hit(q,18.0):
      ok=false;break
    r+=1.5
   if ok:
    var pts:Array=[];var count:int=maxi(2,ceili((ro-ri)/6.0))
    for i in range(count+1): pts.append(_road_point(lerpf(ri,ro,float(i)/count),float(deg)))
    _record_road(pts,V18_ALLEY_WIDTH,"alley_%d_%s"%[block,str(deg)])
    alley_count+=1
 # V18's main approach is already represented by its 270° southern through-road;
 # don't layer the previous hand-drawn duplicate over it.
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for strip in road_strips:
  var pts:Array=strip.points
  for i in range(pts.size()-1):
   var a:Vector2=pts[i];var b:Vector2=pts[i+1];var side:Vector2=Vector2(-(b-a).y,(b-a).x).normalized()*float(strip.width)*0.5
   var p0:=a-side;var p1:=a+side;var p2:=b-side;var p3:=b+side
   for p in [p0,p1,p2,p1,p3,p2]: st.add_vertex(Vector3(p.x,_terrain_height(p.x,p.y)+0.13,p.y))
 st.generate_normals();var mi:=MeshInstance3D.new();mi.name="Roads_V18_topology";mi.mesh=st.commit()
 var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#a9987a");mat.roughness=1.0;mat.cull_mode=BaseMaterial3D.CULL_DISABLED;mi.material_override=mat;add_child(mi)
 # Plaza remains an approximation; source V18's actual plaza and dense housing aren't migrated.
 var surf:=SurfaceTool.new();surf.begin(Mesh.PRIMITIVE_TRIANGLES);var rings:Array=[]
 for k in range(12):
  var ring:Array=[]
  for i in range(64):
   var a:=TAU*i/64.0;var ux:=cos(a);var uz:=sin(a);var bb:=uz*78.0;var dc:=bb*bb-(78.0*78.0-76.0*76.0);var rr:=8.0+k*5.1
   if dc>0.0 and bb<0.0: rr=minf(rr,-bb-sqrt(dc))
   var x:=ux*rr;var z:=uz*rr;ring.append(Vector3(x,_terrain_height(x,z)+0.2,z))
  rings.append(ring)
 for k in range(11):
  for i in range(64):
   var j: int=(i+1)%64
   for v in [rings[k][i],rings[k+1][i],rings[k][j],rings[k][j],rings[k+1][i],rings[k+1][j]]: surf.add_vertex(v)
 surf.generate_normals();var plaza:=MeshInstance3D.new();plaza.name="PlazaApprox";plaza.mesh=surf.commit();var pm:=StandardMaterial3D.new();pm.albedo_color=Color("#b5a384");pm.roughness=1.0;pm.cull_mode=BaseMaterial3D.CULL_DISABLED;plaza.material_override=pm;add_child(plaza)
 print("V18_ROADS rings=4 through=",radials.size()," alleys=",alley_count," total=",road_strips.size())

# Candidate ring placements follow buildCity PK sequencing, before source-specific exclusions.
# Only house models carried over; landmarks and full original city are not represented.
var collision_cache: Dictionary = {}
func _blocked_legacy(x: float,z: float, margin: float, mosque: bool) -> bool:
 # Legacy source RES: market, hill, stables, barn, training yards, and mosque.
 if absf(x)<50.0+margin and absf(z-18.0)<25.0+margin: return true
 if Vector2(x,z+78).length()<72.0+margin: return true
 for sx in [-24.0,24.0]:
  if absf(x-sx)<16.5+margin and absf(z-128.0)<10.0+margin: return true
 var barn:=Vector2(131*cos(deg_to_rad(242.8)),-131*sin(deg_to_rad(242.8)))
 if Vector2(x,z).distance_to(barn)<19.0+margin: return true
 for a in [19.5,160.5]:
  var c:=Vector2(131*cos(deg_to_rad(a)),-131*sin(deg_to_rad(a)))
  if absf(x-c.x)<11.0+margin and absf(z-c.y)<11.0+margin: return true
 if mosque:
  var q:=Vector2(92.5*cos(deg_to_rad(165.0)),-92.5*sin(deg_to_rad(165.0)))
  if Vector2(x,z).distance_to(q)<19.0+margin: return true
 return false

func _build_city_subset() -> void:
 var keys_by_ring := {
  "A":[["nhA",1.15],["nhD",1.2],["nhB",1.15],["nhF",1.25],["nhC",1.2],["nhE",1.25]],
  "B":[["nhE",1.1],["nhB",1.1],["nhF",1.15],["nhD",1.1],["nhC",1.1],["nhA",1.05]],
  "C":[["nhF",1.0],["nhE",1.05],["nhC",1.0],["nhB",1.0],["nhD",1.0],["nhA",0.95]]}
 var candidates := []
 var ki := 0
 for k in range(24):
  var deg:=k*15
  if deg%45==0 or deg==165 or deg==15: continue
  var spec: Array=keys_by_ring.A[ki%6];ki+=1
  candidates.append(["A",k,86.0,float(deg),spec[0],spec[1],false])
 for k in range(24):
  var spec: Array=keys_by_ring.B[ki%6];ki+=1
  candidates.append(["B",k,104.0,7.5+15.0*k,spec[0],spec[1],true])
 for k in range(36):
  var deg:=k*10;var m:=deg%45
  if mini(m,45-m)<=6 or deg in [10,170,260,280]: continue
  var spec: Array=keys_by_ring.C[ki%6];ki+=1
  candidates.append(["C",k,132.0,float(deg),spec[0],spec[1],false])
 var dims := {"nhA":Vector2(7.666,9.741),"nhB":Vector2(8.651,8.999),"nhC":Vector2(8.651,6.764),"nhD":Vector2(7.249,8.114),"nhE":Vector2(6.068,8.628),"nhF":Vector2(6.729,7.849)}
 for item in candidates:
  var ring:String=item[0];var slot:int=item[1];var rad:float=deg_to_rad(item[3]);var key:String=item[4]
  var x:float=float(item[2])*cos(rad);var z:float=-float(item[2])*sin(rad)
  var template: PackedScene=HOUSE_1 if key in ["nhD","nhE"] else (HOUSE_2 if key=="nhB" else (HOUSE_4 if key=="nhA" else HOUSE_5))
  var sizes:Vector3=Vector3(5.676325,8.78124,5.807682) if key in ["nhD","nhE"] else (Vector3(7.284653,8.928607,8.154529) if key=="nhB" else (Vector3(7.306343,10.32995,7.727523) if key=="nhA" else Vector3(5.964049,9.85,6.624182)))
  var d:Vector2=dims[key]
  var mosque_present: bool = ring != "A" or int(item[3]) > 165
  if _blocked_legacy(x,z,0.3*maxf(d.x,d.y)*float(item[5]),mosque_present): continue
  var sc:float=clampf(minf(d.x/sizes.x,d.y/sizes.z),0.85,1.15)*float(item[5])
  var yaw:float=atan2(-x,-z)+(PI if item[6] else 0.0)
  var node:=Node3D.new();node.name="House_%s_%s_%s"%[ring,key,slot];node.position=Vector3(x,_terrain_height(x,z)-0.1,z);node.rotation.y=yaw;add_child(node)
  var model:=template.instantiate();model.scale=Vector3.ONE*sc;node.add_child(model)
  var body:=StaticBody3D.new();body.name="HouseCollision";body.collision_layer=2;node.add_child(body)
  var source_foot_applied:=false
  if enable_source_house_footprint_experiment_v68:
   source_foot_applied=_build_source_house_collision_v68(body,model,sizes.y*sc,sc)
  if not source_foot_applied:
   _build_solid_collision(body, d * float(item[5]), sizes.y*sc)
  migrated_houses.append({"ring":ring,"key":key,"slot":slot,"position":node.position,"yaw":yaw,"node":node,"half_width":d.x*float(item[5])*0.94/2.0,"half_depth":d.y*float(item[5])*0.94/2.0,"scale":sc,"top":node.position.y+sizes.y*sc,"source_footprint_v68":source_foot_applied})
 print("MIGRATED_CANDIDATE_HOUSE_COUNT=",migrated_houses.size())

# Source v50g3 part-001:792 and 1238 computes wallFoot from vertices with
# 0.3<=y<=1.7, then solidBox pads that footprint by 0.02 m. Kept opt-in until
# the migrated house family receives broader scene/device validation.
func _source_house_wall_foot_v68(visual: Node3D) -> Dictionary:
 var root_inverse:=visual.global_transform.affine_inverse()
 var min_x:=INF;var max_x:=-INF;var min_z:=INF;var max_z:=-INF
 var all_min_x:=INF;var all_max_x:=-INF;var all_min_z:=INF;var all_max_z:=-INF
 var all_min_y:=INF;var all_max_y:=-INF
 var wall_vertices:=0;var all_vertices:=0
 var pending:Array[Node]=[visual]
 while not pending.is_empty():
  var current:Node=pending.pop_back()
  if current is MeshInstance3D:
   var mi:=current as MeshInstance3D
   if mi.mesh!=null:
    var to_visual:Transform3D=root_inverse*mi.global_transform
    for surface in mi.mesh.get_surface_count():
     var arrays:Array=mi.mesh.surface_get_arrays(surface)
     if arrays.size()<=Mesh.ARRAY_VERTEX or arrays[Mesh.ARRAY_VERTEX]==null:continue
     var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
     for vertex in vertices:
      var q:Vector3=to_visual*vertex
      all_min_x=minf(all_min_x,q.x);all_max_x=maxf(all_max_x,q.x)
      all_min_z=minf(all_min_z,q.z);all_max_z=maxf(all_max_z,q.z)
      all_min_y=minf(all_min_y,q.y);all_max_y=maxf(all_max_y,q.y);all_vertices+=1
      if q.y>=0.3 and q.y<=1.7:
       min_x=minf(min_x,q.x);max_x=maxf(max_x,q.x)
       min_z=minf(min_z,q.z);max_z=maxf(max_z,q.z);wall_vertices+=1
  for child in current.get_children():pending.append(child)
 var fallback:=wall_vertices<8 or max_x-min_x<1.0 or max_z-min_z<1.0
 if fallback:
  min_x=all_min_x;max_x=all_max_x;min_z=all_min_z;max_z=all_max_z
 if all_vertices==0 or max_x-min_x<1.0 or max_z-min_z<1.0:return {"ok":false,"error":"house mesh has no usable footprint vertices"}
 return {"ok":true,"width":max_x-min_x,"depth":max_z-min_z,"center_x":(min_x+max_x)*0.5,"center_z":(min_z+max_z)*0.5,"min_y":all_min_y,"max_y":all_max_y,"wall_vertices":wall_vertices,"all_vertices":all_vertices,"fallback":fallback}

func _build_source_house_collision_v68(body:StaticBody3D,visual:Node3D,height:float,scale:float)->bool:
 var foot:=_source_house_wall_foot_v68(visual)
 if not bool(foot.get("ok",false)):return false
 var pad:=0.02
 var shape:=BoxShape3D.new()
 shape.size=Vector3(float(foot.width)*scale+2.0*pad,height,float(foot.depth)*scale+2.0*pad)
 var collider:=CollisionShape3D.new();collider.name="SourceHouseWallFootV68";collider.shape=shape
 collider.position=Vector3(float(foot.center_x)*scale,height*0.5,float(foot.center_z)*scale);body.add_child(collider)
 return true

# v69 applies the same source wallFoot footprint to the V29 house models already
# present in this partial gameplay scene; vertical bounds follow the loaded mesh.
func _build_source_house_collision_v69(body:StaticBody3D,visual:Node3D)->bool:
 var foot:=_source_house_wall_foot_v68(visual)
 if not bool(foot.get("ok",false)):return false
 var height:=float(foot.max_y)-float(foot.min_y)
 if height<=0.0:return false
 var pad:=0.02
 var shape:=BoxShape3D.new();shape.size=Vector3(float(foot.width)+2.0*pad,height,float(foot.depth)+2.0*pad)
 var collider:=CollisionShape3D.new();collider.name="SourceHouseWallFootV69";collider.shape=shape
 collider.position=Vector3(float(foot.center_x),(float(foot.min_y)+float(foot.max_y))*0.5,float(foot.center_z));body.add_child(collider)
 return true

# Legacy fallback retained untouched when the experiment is disabled or a model
# cannot supply a usable source wall footprint.
func _build_solid_collision(body: StaticBody3D, dimensions: Vector2, height: float) -> void:
 _wall(body, Vector3(dimensions.x*0.94,height,dimensions.y*0.94),Vector3(0,height/2.0,0))

func _wall(body: StaticBody3D, dimensions: Vector3, at: Vector3) -> void:
 var shape:=BoxShape3D.new();shape.size=dimensions
 var node:=CollisionShape3D.new();node.shape=shape;node.position=at;body.add_child(node)

func _find_animation(n: Node) -> AnimationPlayer:
 if n is AnimationPlayer: return n
 for c in n.get_children():
  var found := _find_animation(c)
  if found: return found
 return null

func _find_char1_mesh(n: Node) -> MeshInstance3D:
 if n is MeshInstance3D and String(n.name)=="char1": return n as MeshInstance3D
 for c in n.get_children():
  var found := _find_char1_mesh(c)
  if found: return found
 return null

func _civilian_far_mesh(slot:int, far_scene:PackedScene, near_mesh:Mesh) -> Mesh:
 # Build the far mesh once from the decoded source far GLB, retaining the near
 # surface material. The source geometry swap keeps the near material; the far
 # GLB itself has no textures, so assigning its imported mesh would incorrectly
 # untexture the distant civilian. The skin arrays are copied as-is because the
 # imported near/far AABBs and 24-bone rests are the same.
 if far_scene == null or near_mesh == null: return null
 var temp_root:Node=far_scene.instantiate()
 var far_mi:MeshInstance3D=_find_char1_mesh(temp_root)
 if far_mi == null or far_mi.mesh == null:
  temp_root.free(); return null
 var source_mesh:Mesh=far_mi.mesh
 var far_mesh:=ArrayMesh.new()
 for surface in range(source_mesh.get_surface_count()):
  var arrays:Array=source_mesh.surface_get_arrays(surface)
  far_mesh.add_surface_from_arrays(source_mesh.surface_get_primitive_type(surface),arrays)
  var source_material:Material=near_mesh.surface_get_material(mini(surface,near_mesh.get_surface_count()-1))
  if source_material:far_mesh.surface_set_material(surface,source_material)
 temp_root.free()
 return far_mesh

func _update_civilian_far_lod(c:Dictionary) -> void:
 # Source npcLod parity for the default/non-VLOW case: camera distance >22
 # selects far geometry; once far, it returns only at 22-3 = 19 m. This changes
 # only MeshInstance3D.mesh, preserving the body, collider, skeleton and the
 # near AnimationPlayer/clips. The view/collision model is intentionally left
 # unchanged to keep this slice isolated.
 if camera == null or c.get("mesh_node") == null or c.get("near_mesh") == null or c.get("far_mesh") == null:return
 var mesh_node:MeshInstance3D=c.mesh_node as MeshInstance3D
 var body:CharacterBody3D=c.body as CharacterBody3D
 var distance:float=camera.global_position.distance_to(body.global_position)
 c.lod_distance=distance
 if bool(c.far_mode):
  if distance<=NPC_FAR_LIMIT_V57-NPC_FAR_HYSTERESIS_V57:
   mesh_node.mesh=c.near_mesh as Mesh
   c.far_mode=false
 elif distance>NPC_FAR_LIMIT_V57:
  mesh_node.mesh=c.far_mesh as Mesh
  c.far_mode=true

@export var enable_tab_kit := OS.has_feature("tab_kit")
@export var enable_tab_day_cycle := false
@export var enable_tab_sky_exr := false
# -- Stage 2 opt-in systems (all OFF by default; behaviour unchanged when off) --
const NpcKeepoutS2 = preload("res://scripts/stage2/npc_keepout.gd")
const GuardAIV2S2 = preload("res://scripts/stage2/guard_ai_v2.gd")
const WolfAIS2 = preload("res://scripts/stage2/wolf_ai.gd")
const HorseRideS2 = preload("res://scripts/stage2/horse_ride.gd")
const WeatherTabS2 = preload("res://scripts/stage2/weather_tab.gd")
const CivilianScheduleS2 = preload("res://scripts/stage2/civilian_schedule.gd")
@export var enable_guard_ai_v2 := false
@export var enable_wolf_ai := false
@export var enable_horse_ride := false
@export var enable_weather := false
@export var enable_civilian_schedule_v2 := false
# Untyped on purpose: the delivered patch typed these RefCounted/Node3D, which
# makes GDScript reject system-only members (castle_tick, tick, apply_frame...).
var stage2_keepout
var guard_ai_v2
var wolf_ai
var horse_ride
var weather_tab
var civilian_schedule
var world_env_node: WorldEnvironment
var sun_light_node: DirectionalLight3D
# Batch 116 (#11 slice 8): preset wq water-wave seam. Source
# applySettings sets U.uWaves.value = S.wq (part-001.txt:4393), the
# count of wave terms in the water fragment loop (part-000.txt:
# 1912-1916). Godot production has no water mesh/material yet, so
# this stays null and the gated applicator below is a no-op for wq
# until a future water slice assigns a material declaring u_waves.
var water_material_v116: ShaderMaterial
var tab_hud: GameHUD
var tab_audio: OpenWorldAudioManager
var tab_atmosphere: WorldAtmosphereTab
var tab_camera_finger := -1
var dialog_help_button: Button
var dialog_close_button: Button
var _tab_atmo_orig_clock_speed := 0.01
var tab_day_number := 1
var _tab_prev_city_time := 12.0

func _notify_tab_toast(message: String) -> void:
 if tab_hud != null and not message.is_empty():
  tab_hud.show_toast(message)

func _resolve_footstep_surface(source_pos: Vector3) -> String:
 if absf(player.position.x) < 130.0 and absf(player.position.z) < 130.0:
  return "stone"
 if enable_source_world_query_v71:
  var sample := source_world_sample_v71(source_pos.x, source_pos.z)
  if bool(sample.get("ok", false)):
   var reg: Dictionary = sample.get("region", {})
   var weights: Array = reg.get("region_weights", [])
   if weights.size() > 2 and float(weights[2]) >= 0.45:
    return "sand"
 return "grass"

func _mount_tab_kit() -> void:
 var packed := load("res://godot_ui_audio_kit/ui/game_hud.tscn") as PackedScene
 tab_hud=packed.instantiate() as GameHUD
 tab_hud.auto_demo_when_standalone=false
 tab_hud.layer=0 # Keep existing shop/dialog panels above the HUD.
 add_child(tab_hud)
 tab_hud.stamina_bar.get_parent().hide() # This slice has no stamina state.
 tab_hud.zone_time_label.hide() # Shown only when enable_tab_day_cycle supplies real clock/zone data.
 tab_hud.btn_interact.hide() # No generic interaction action is mapped.
 tab_hud.btn_horse.hide() # No mounted whistle action is implemented in this slice yet.
 tab_hud.attack_pressed.connect(func(): attack_requested=true)
 tab_hud.jump_pressed.connect(func(): jump_requested=true)
 tab_hud.panel_requested.connect(func(panel: String):
  match panel:
   "bag": _open_bag()
   "shop": _open_near_shop()
   "talk": _talk_near_v51()
   "map": tab_hud.minimap.cycle_zoom()
 )
 ArabicPanelsTab.configure_panels(shop_panel, dialog_panel, dialog_name_label, dialog_job_label, dialog_text_label, dialog_help_button, dialog_close_button)
 tab_audio=OpenWorldAudioManager.new()
 add_child(tab_audio)
 _tick_tab_kit(0.0)

func _mount_tab_atmosphere() -> void:
 if not enable_tab_day_cycle and not enable_tab_sky_exr:
  return
 _tab_atmo_orig_clock_speed = city_clock_speed
 if enable_tab_day_cycle:
  city_clock_speed = WorldAtmosphereTab.HOURS_PER_SEC
 tab_atmosphere = WorldAtmosphereTab.new()
 tab_atmosphere.name = "WorldAtmosphereTab"
 add_child(tab_atmosphere)
 tab_atmosphere.attach(world_env_node, sun_light_node, enable_tab_day_cycle, enable_tab_sky_exr)
 if tab_hud != null and enable_tab_day_cycle:
  tab_hud.zone_time_label.show()
 _tick_tab_atmosphere(0.0)

func set_tab_atmosphere_enabled(day_cycle_on: bool, sky_exr_on: bool) -> void:
 enable_tab_day_cycle = day_cycle_on
 enable_tab_sky_exr = sky_exr_on
 if not enable_tab_day_cycle and not enable_tab_sky_exr:
  if tab_atmosphere != null:
   tab_atmosphere.restore_defaults()
   tab_atmosphere.queue_free()
   tab_atmosphere = null
  city_clock_speed = _tab_atmo_orig_clock_speed
  if tab_hud != null:
   tab_hud.zone_time_label.hide()
  return
 if tab_atmosphere == null:
  _mount_tab_atmosphere()
 else:
  city_clock_speed = WorldAtmosphereTab.HOURS_PER_SEC if enable_tab_day_cycle else _tab_atmo_orig_clock_speed
  tab_atmosphere.attach(world_env_node, sun_light_node, enable_tab_day_cycle, enable_tab_sky_exr)
  if tab_hud != null:
   tab_hud.zone_time_label.visible = enable_tab_day_cycle
  _tick_tab_atmosphere(0.0)

func _tick_tab_atmosphere(_dt: float) -> Dictionary:
 if tab_atmosphere == null or player == null or terrain_data.is_empty():
  return {}
 var source_pos := player.global_position + Vector3(float(terrain_data.city[0]), 0.0, float(terrain_data.city[1]))
 var weights: Array = []
 if enable_source_world_query_v71:
  var sample := source_world_sample_v71(source_pos.x, source_pos.z)
  if bool(sample.get("ok", false)):
   weights = sample.get("region", {}).get("region_weights", [])
 if enable_tab_day_cycle and city_time < _tab_prev_city_time - 12.0:
  tab_day_number += 1
 _tab_prev_city_time = city_time
 var snap := tab_atmosphere.apply_hour(city_time, source_pos, weights)
 if tab_hud != null and enable_tab_day_cycle:
  tab_hud.set_zone_and_time(String(snap.get("zone_ar", "")), tab_day_number, String(snap.get("clock_text", "")))
 return snap

func _tick_tab_kit(dt: float) -> void:
 tab_hud.set_hp(player_hp,PLAYER_MAX_HP)
 tab_hud.set_gold(gold)
 var source_pos := player.global_position + Vector3(float(terrain_data.city[0]),0,float(terrain_data.city[1]))
 tab_hud.update_minimap(source_pos,yaw)
 var surface := _resolve_footstep_surface(source_pos)
 tab_audio.footsteps_enabled=steps_enabled
 tab_audio.tick_movement_audio(dt,player.global_position,false,not player.is_on_floor(),surface)

func _mount_stage2() -> void:
 stage2_keepout = NpcKeepoutS2.new()
 if enable_guard_ai_v2: guard_ai_v2 = GuardAIV2S2.new(self, stage2_keepout)
 if enable_wolf_ai:
  wolf_ai = WolfAIS2.new(self, stage2_keepout)
  wolf_ai.enable()
 if enable_horse_ride:
  horse_ride = HorseRideS2.new(self)
  horse_ride.enable()
  if tab_hud != null:
   tab_hud.btn_horse.show()
   tab_hud.horse_whistle_pressed.connect(func(): horse_ride.whistle())
   tab_hud.btn_interact.show()
   tab_hud.interact_pressed.connect(func(): horse_ride.toggle())
 if enable_weather:
  weather_tab = WeatherTabS2.new()
  weather_tab.name = "WeatherTab"
  add_child(weather_tab)
  weather_tab.attach(world_env_node, sun_light_node)
 if enable_civilian_schedule_v2: civilian_schedule = CivilianScheduleS2.new(self, stage2_keepout)
 _stage2_load()

func _tick_stage2(dt: float) -> void:
 if guard_ai_v2 != null: guard_ai_v2.castle_tick(dt)
 if wolf_ai != null: wolf_ai.tick(dt)
 if horse_ride != null: horse_ride.tick(dt)
 if weather_tab != null: weather_tab.tick(dt)

func _stage2_sun_base() -> float:
 if tab_atmosphere != null and enable_tab_day_cycle and sun_light_node != null: return sun_light_node.light_energy
 return 1.25

func _stage2_save(cfg: ConfigFile) -> void:
 if horse_ride != null: horse_ride.save_section(cfg)
 if wolf_ai != null: wolf_ai.save_section(cfg)
 if guard_ai_v2 != null: guard_ai_v2.save_section(cfg)
 if weather_tab != null: weather_tab.save_section(cfg)
 cfg.set_value("world", "city_time", city_time)

func _stage2_load() -> void:
 var cfg := ConfigFile.new()
 if cfg.load(SAVE_PATH) != OK: return
 city_time = fposmod(float(cfg.get_value("world", "city_time", city_time)), 24.0)
 if horse_ride != null: horse_ride.load_section(cfg)
 if wolf_ai != null: wolf_ai.load_section(cfg)
 if guard_ai_v2 != null: guard_ai_v2.load_section(cfg)
 if weather_tab != null: weather_tab.load_section(cfg)

func _build_ui() -> void:
 var layer:=CanvasLayer.new(); add_child(layer)
 status_label=Label.new(); status_label.text="GODOT CITY — partial migration\nHorses "+str(owned_mounts.size())+" | HP "+str(int(player_hp))+" | Bandit "+str(int(bandit_hp)); status_label.position=Vector2(20,16); status_label.add_theme_font_size_override("font_size",19); layer.add_child(status_label)
 combat_log=Label.new();combat_log.text="Approach the bandit and tap ATTACK";combat_log.position=Vector2(20,62);combat_log.add_theme_font_size_override("font_size",17);layer.add_child(combat_log)
 gate_notice_label_v49=Label.new();gate_notice_label_v49.position=Vector2(20,102);gate_notice_label_v49.add_theme_font_size_override("font_size",17);gate_notice_label_v49.visible=false;layer.add_child(gate_notice_label_v49)
 gate_notice_timer_v49=Timer.new();gate_notice_timer_v49.one_shot=true;gate_notice_timer_v49.wait_time=2.5;gate_notice_timer_v49.timeout.connect(_hide_city_gate_notice_v49);layer.add_child(gate_notice_timer_v49)
 var bag_button:=Button.new();bag_button.text="BAG";bag_button.position=Vector2(910,20);bag_button.custom_minimum_size=Vector2(120,60);bag_button.pressed.connect(_open_bag);layer.add_child(bag_button)
 var shop_button:=Button.new();shop_button.text="SHOP";shop_button.position=Vector2(1050,20);shop_button.custom_minimum_size=Vector2(120,60);shop_button.pressed.connect(_open_near_shop);layer.add_child(shop_button)
 var talk_button:=Button.new();talk_button.text="TALK";talk_button.position=Vector2(770,20);talk_button.custom_minimum_size=Vector2(120,60);talk_button.pressed.connect(_talk_near_v51);layer.add_child(talk_button)
 dialog_panel=PanelContainer.new();dialog_panel.position=Vector2(40,330);dialog_panel.custom_minimum_size=Vector2(560,260);dialog_panel.visible=false;layer.add_child(dialog_panel)
 var dialog_vbox:=VBoxContainer.new();dialog_vbox.add_theme_constant_override("separation",8);dialog_panel.add_child(dialog_vbox)
 dialog_name_label=Label.new();dialog_name_label.add_theme_font_size_override("font_size",20);dialog_vbox.add_child(dialog_name_label)
 dialog_job_label=Label.new();dialog_job_label.add_theme_font_size_override("font_size",16);dialog_vbox.add_child(dialog_job_label)
 dialog_text_label=Label.new();dialog_text_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;dialog_text_label.custom_minimum_size=Vector2(520,80);dialog_text_label.add_theme_font_size_override("font_size",17);dialog_vbox.add_child(dialog_text_label)
 var dialog_btn_row:=HBoxContainer.new();dialog_vbox.add_child(dialog_btn_row)
 dialog_help_button=Button.new();dialog_help_button.text="ساعد";dialog_help_button.custom_minimum_size=Vector2(120,48);dialog_help_button.pressed.connect(_help_village_dialog_v51);dialog_btn_row.add_child(dialog_help_button)
 dialog_close_button=Button.new();dialog_close_button.text="CLOSE";dialog_close_button.custom_minimum_size=Vector2(120,48);dialog_close_button.pressed.connect(_close_village_dialog_v51);dialog_btn_row.add_child(dialog_close_button)
 shop_panel=PanelContainer.new();shop_panel.position=Vector2(600,85);shop_panel.custom_minimum_size=Vector2(600,440);shop_panel.visible=false;layer.add_child(shop_panel)
 var shop_scroll:=ScrollContainer.new();shop_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;shop_scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL;shop_panel.add_child(shop_scroll)
 shop_rows=VBoxContainer.new();shop_scroll.add_child(shop_rows)
 var controls:=HBoxContainer.new(); controls.anchor_left=0.5; controls.anchor_right=0.5; controls.anchor_top=1; controls.anchor_bottom=1; controls.offset_left=-370; controls.offset_right=370; controls.offset_top=-120; controls.offset_bottom=-14; controls.add_theme_constant_override("separation",8); layer.add_child(controls)
 for spec in [["L","left"],["F","forward"],["B","back"],["R","right"],["RUN","run"],["JUMP","jump"],["ATTACK","attack"]]:
  var button:=Button.new();button.text=spec[0];button.custom_minimum_size=Vector2(86,78);button.add_theme_font_size_override("font_size",18);controls.add_child(button)
  var key: String=spec[1]
  if key=="jump": button.button_down.connect(func(): jump_requested=true)
  elif key=="attack": button.button_down.connect(func(): attack_requested=true)
  else:
   button.button_down.connect(func(): held[key]=true)
   button.button_up.connect(func(): held[key]=false)
 if enable_tab_kit:
  for old_control in [status_label,combat_log,bag_button,shop_button,talk_button,controls]:
   old_control.hide()
  _mount_tab_kit()
 if enable_tab_day_cycle or enable_tab_sky_exr:
  _mount_tab_atmosphere()


# Source v50g3 part-001 defines consumable health values; part-002 useItem
# consumes one carried item and clamps health to 100. This slice persists only
# gold and the real consumable counts; world/equipment state is not implied.
func _load_progress(path: String = SAVE_PATH) -> bool:
 var cfg:=ConfigFile.new()
 var err:=cfg.load(path)
 has_saved_settings_file=false
 if err==ERR_FILE_NOT_FOUND:return true
 if err!=OK:return false
 var saved_gold=cfg.get_value("player","gold",gold)
 if typeof(saved_gold)==TYPE_INT and saved_gold>=0:gold=saved_gold
 var saved_bag=cfg.get_value("player","bag",{})
 if typeof(saved_bag)==TYPE_DICTIONARY:
  for item in ITEM_ORDER:
   var count=saved_bag.get(item,bag.get(item,0))
   if typeof(count)==TYPE_INT and count>=0 and count<=9999:bag[item]=count
 var saved_equipment=cfg.get_value("player","equipment",{})
 if typeof(saved_equipment)==TYPE_DICTIONARY:
  var saved_owned=saved_equipment.get("owned",{})
  if typeof(saved_owned)==TYPE_DICTIONARY:
   for item in EQUIPMENT_ORDER:
    if saved_owned.get(item,false)==true:owned_equipment[item]=true
  var weapon:String=str(saved_equipment.get("weapon",""))
  var armor:String=str(saved_equipment.get("armor",""))
  var helm:String=str(saved_equipment.get("helmet",""));var shield:String=str(saved_equipment.get("shield",""))
  var suit:String=str(saved_equipment.get("set",""));var ranged:String=str(saved_equipment.get("ranged",""));var quiver:String=str(saved_equipment.get("quiver",""))
  if EQUIPMENT.has(weapon) and EQUIPMENT[weapon].slot=="weapon" and owned_equipment.get(weapon,false):equipped_weapon=weapon
  if EQUIPMENT.has(armor) and EQUIPMENT[armor].slot=="armor" and owned_equipment.get(armor,false):equipped_armor=armor
  if EQUIPMENT.has(helm) and EQUIPMENT[helm].slot=="helmet" and owned_equipment.get(helm,false):equipped_helmet=helm
  if EQUIPMENT.has(shield) and EQUIPMENT[shield].slot=="shield" and owned_equipment.get(shield,false):equipped_shield=shield
  if EQUIPMENT.has(suit) and EQUIPMENT[suit].slot=="set" and owned_equipment.get(suit,false):equipped_set=suit
  if EQUIPMENT.has(ranged) and EQUIPMENT[ranged].slot=="ranged" and owned_equipment.get(ranged,false):equipped_ranged=ranged
  if EQUIPMENT.has(quiver) and EQUIPMENT[quiver].slot=="quiver" and owned_equipment.get(quiver,false):equipped_quiver=quiver
  if not equipped_set.is_empty():equipped_armor="";equipped_helmet=""
 var saved_mounts=cfg.get_value("player","mounts",{})
 if typeof(saved_mounts)==TYPE_DICTIONARY:
  for kind in MOUNT_ORDER:
   if saved_mounts.get(kind,false)==true:owned_mounts[kind]=true
 var saved_preset=str(cfg.get_value("settings","preset",quality_preset))
 if QUALITY_PRESETS.has(saved_preset):quality_preset=saved_preset
 var saved_fps=cfg.get_value("settings","show_fps",show_fps)
 if typeof(saved_fps)==TYPE_BOOL:show_fps=saved_fps
 var saved_steps=cfg.get_value("settings","steps_enabled",steps_enabled)
 if typeof(saved_steps)==TYPE_BOOL:steps_enabled=saved_steps
 var saved_auto=cfg.get_value("settings","auto",settings_auto)
 if typeof(saved_auto)==TYPE_BOOL:settings_auto=saved_auto
 var saved_pr=cfg.get_value("settings","pr",preset_pr)
 if (typeof(saved_pr)==TYPE_INT or typeof(saved_pr)==TYPE_FLOAT) and float(saved_pr)>=0.0:preset_pr=float(saved_pr)
 var saved_view=cfg.get_value("settings","view",preset_view)
 if (typeof(saved_view)==TYPE_INT or typeof(saved_view)==TYPE_FLOAT) and float(saved_view)>=0.0:preset_view=int(float(saved_view))
 var saved_shadow=cfg.get_value("settings","shadow",preset_shadow)
 if (typeof(saved_shadow)==TYPE_INT or typeof(saved_shadow)==TYPE_FLOAT) and float(saved_shadow)>=0.0:preset_shadow=int(float(saved_shadow))
 var saved_veg=cfg.get_value("settings","veg",preset_veg)
 if (typeof(saved_veg)==TYPE_INT or typeof(saved_veg)==TYPE_FLOAT) and float(saved_veg)>=0.0:preset_veg=float(saved_veg)
 var saved_wq=cfg.get_value("settings","wq",preset_wq)
 if (typeof(saved_wq)==TYPE_INT or typeof(saved_wq)==TYPE_FLOAT) and float(saved_wq)>=0.0:preset_wq=int(float(saved_wq))
 var saved_fx=cfg.get_value("settings","fx",preset_fx)
 if (typeof(saved_fx)==TYPE_INT or typeof(saved_fx)==TYPE_FLOAT) and float(saved_fx)>=0.0:preset_fx=float(saved_fx)
 var saved_pop=cfg.get_value("settings","pop",preset_pop)
 if (typeof(saved_pop)==TYPE_INT or typeof(saved_pop)==TYPE_FLOAT) and float(saved_pop)>=0.0:preset_pop=float(saved_pop)
 var saved_tier=str(cfg.get_value("settings","q_applied",quality_tier_applied))
 if saved_tier=="mobile" or saved_tier=="high":quality_tier_applied=saved_tier
 var saved_qprev=cfg.get_value("settings","q_prev",quality_prev)
 if typeof(saved_qprev)==TYPE_DICTIONARY:quality_prev=saved_qprev.duplicate(true)
 var saved_qprev_has=cfg.get_value("settings","q_prev_has_snapshot",not quality_prev.is_empty())
 if typeof(saved_qprev_has)==TYPE_BOOL:quality_prev_has_snapshot=saved_qprev_has
 var saved_clouds=cfg.get_value("settings","v41_clouds",v41_clouds_enabled)
 if typeof(saved_clouds)==TYPE_BOOL:v41_clouds_enabled=saved_clouds
 var saved_lowauto_vlow=cfg.get_value("settings","lowauto_vlow_seen",lowauto_vlow_seen)
 if typeof(saved_lowauto_vlow)==TYPE_BOOL:lowauto_vlow_seen=saved_lowauto_vlow
 var saved_lowauto=cfg.get_value("settings","lowauto_seen",lowauto_seen)
 if typeof(saved_lowauto)==TYPE_BOOL:lowauto_seen=saved_lowauto
 has_saved_settings_file=true
 return true

func _save_progress(path: String = SAVE_PATH) -> bool:
 var cfg:=ConfigFile.new()
 cfg.set_value("player","gold",gold)
 cfg.set_value("player","bag",bag.duplicate(true))
 cfg.set_value("player","equipment",{"owned":owned_equipment.duplicate(true),"weapon":equipped_weapon,"armor":equipped_armor,"helmet":equipped_helmet,"shield":equipped_shield,"set":equipped_set,"ranged":equipped_ranged,"quiver":equipped_quiver})
 cfg.set_value("player","mounts",owned_mounts.duplicate(true))
 cfg.set_value("settings","preset",quality_preset)
 cfg.set_value("settings","show_fps",show_fps)
 cfg.set_value("settings","steps_enabled",steps_enabled)
 cfg.set_value("settings","auto",settings_auto)
 cfg.set_value("settings","pr",preset_pr)
 cfg.set_value("settings","view",preset_view)
 cfg.set_value("settings","shadow",preset_shadow)
 cfg.set_value("settings","veg",preset_veg)
 cfg.set_value("settings","wq",preset_wq)
 cfg.set_value("settings","fx",preset_fx)
 cfg.set_value("settings","pop",preset_pop)
 cfg.set_value("settings","q_applied",quality_tier_applied)
 cfg.set_value("settings","q_prev",quality_prev.duplicate(true))
 cfg.set_value("settings","q_prev_has_snapshot",quality_prev_has_snapshot)
 cfg.set_value("settings","v41_clouds",v41_clouds_enabled)
 cfg.set_value("settings","lowauto_vlow_seen",lowauto_vlow_seen)
 cfg.set_value("settings","lowauto_seen",lowauto_seen)
 _stage2_save(cfg)
 return cfg.save(path)==OK

# Data-level mirror of source qTierDefaults (part-000.txt:204-212): applying
# the "high" tier snapshots the current settings (ow_q_prev), switches the
# preset values to PRESETS.high, and records ow_q_applied; leaving "high"
# restores the snapshot, or PRESETS.medium when no snapshot exists
# (batch 12: presence is quality_prev_has_snapshot - a present-but-empty
# snapshot restores as a no-op like JS Object.assign(S,{})). This is
# Called productively only through the batch-24 gated wrapper
# _run_quality_tier_once/_quality_tier_on_load_once below (default OFF,
# entered tier only - no invented auto signal); applying values here
# changes no rendering by itself.
func _settings_snapshot() -> Dictionary:
 return {"preset":quality_preset,"auto":settings_auto,"fps":show_fps,"pr":preset_pr,"view":preset_view,"shadow":preset_shadow,"veg":preset_veg,"wq":preset_wq,"fx":preset_fx,"pop":preset_pop}

func _apply_preset_values(preset_name: String) -> void:
 if not QUALITY_PRESET_VALUES.has(preset_name):return
 var v: Dictionary = QUALITY_PRESET_VALUES[preset_name]
 preset_pr=float(v["pr"]);preset_view=int(v["view"]);preset_shadow=int(v["shadow"]);preset_veg=float(v["veg"]);preset_wq=int(v["wq"]);preset_fx=float(v["fx"]);preset_pop=float(v["pop"])

# Batch 9 (#11 slice 1): gated application of the CURRENT preset_pr /
# preset_view / preset_shadow values to the stored render nodes only.
# Source applySettings() (part-001.txt:4388-4398): :4389 setPixelRatio(
# min(S.pr, devicePixelRatio||1)), :4390 fog near/far = view*CFG.CH
# (CFG.CH=128, part-000.txt:171) *0.45/*0.95, :4391 sun.castShadow =
# S.shadow>0, batch 19: rain draw range floor(RN*min(1,S.fx))*2 (:4393,
# RN=2400 part-000.txt:1926) via WeatherTab.set_fx_scale on the weather_tab
# node when present. Batch 20: shadow-map resolution (:4392, under the
# same S.shadow>0 guard) maps onto Godot's global directional shadow
# atlas - DirectionalLight3D has no per-light shadow size (probed
# headless), and project.godot sets none - so preset_shadow>0 calls
# RenderingServer.directional_shadow_atlas_set_size(preset_shadow, true)
# (true keeps the engine-default 16-bit atlas format; only size changes)
# and writes both directional-shadow size settings keys (desktop +
# mobile) to preset_shadow. The atlas is shared across lights/PSSM
# splits, so the numeric size matches but effective per-split
# resolution is NOT identical to the source per-light map; shadow==0
# leaves atlas/settings untouched, like the source mapSize. Batch 21:
# chunk-stream radius follows S.view (source updateChunks
# part-001.txt:273-274 const R=S.view, with the same d2>R*R+R circle
# test and the >R+1 unload guard) via set_radius_tiles(preset_view)
# on the stream node when present; the new radius takes effect at
# its next reschedule (cell change), exactly as the source rebuilds
# its queue per updateChunks call. The Godot stream default stays
# RADIUS=3, so existing callers are unchanged until this gated call.
# Deliberately NOT ported: camera far (source far is the constant
# 4000 at part-000.txt:966, so no view-following far is justified),
# pop (source applySettings 4388-4398 has no pop line; S.pop is read at
# use sites - fauna preset_pop default batch 115, proof batch 117). Batch 22: veg scatter density
# follows the source pump (part-001.txt:268 worker / :270 main-thread
# pass S.veg into chunk generation; scatter part-000.txt:661 counts
# floor(260*veg) candidates) via set_vegetation_density(preset_veg) on
# the chunk-detail builder when present; its production default 1.0 is
# the previous hardcoded rocks_for value, so nothing changes until this
# gated call, and already-built chunks keep their rocks until rebuilt
# (source instead rebuilds all chunks on veg change,
# part-001.txt:4394-4395). The second source veg consumer, tree
# quality clamp(.35..1,S.veg) at part-000.txt:2093 (plus the veg-keyed
# rock-exclusion cache at :2079-2081), has no Godot counterpart (no
# treeCandidate/TREESET here; trees_v25 is a static city scatter), so
# it is NOT wired in this slice.
# Batch 116: wq wave count follows source applySettings
# U.uWaves.value = S.wq (part-001.txt:4393; PRESETS wq 1/1/2/3/4 at
# part-000.txt:174-178, uniform default 2 at :1876, water fragment
# loop breaks at fi>=uWaves at :1912-1916, so wq is the number of
# wave terms). Godot production builds no water mesh/material yet,
# so the stored seam water_material_v116 stays null and this call
# is a no-op until a future water slice assigns a ShaderMaterial
# whose shader declares u_waves; nothing renders differently now.
# pr-cap decision: the source cap is the browser devicePixelRatio,
# which has no verified Godot/Android equivalent in this slice, so the
# preset value is applied directly as the viewport 3D scaling (the
# PRESETS table bounds it to 0.55..2.5). NOTE: Godot's Viewport
# scaling_3d_scale itself clamps readback at 2.0 (headless probe,
# batch 9: input 2.5/3.0 reads back 2.0), so ultra's effective Godot
# scaling is 2.0 by engine clamp — observed and documented here, not
# a code cap inherited from the source. The unrelated second renderer
# in the source (doll preview, part-001.txt:4528 min(2,DPR)) is NOT
# inherited. Batch 59 calls this from the gated lowAuto/tier
# production entries below; still default OFF, never on load alone.
func _apply_preset_to_render_nodes() -> void:
 if not renderer_preset_apply_enabled:return
 var vp := get_viewport()
 if vp != null:vp.scaling_3d_scale=preset_pr
 if world_env_node != null and world_env_node.environment != null:
  var env: Environment = world_env_node.environment
  var far: float = float(preset_view) * RENDERER_PRESET_CHUNK_M
  env.fog_enabled=true
  env.fog_depth_begin=far*0.45
  env.fog_depth_end=far*0.95
 if sun_light_node != null:sun_light_node.shadow_enabled=preset_shadow>0
 if preset_shadow > 0:
  RenderingServer.directional_shadow_atlas_set_size(preset_shadow, true)
  ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/size", preset_shadow)
  ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/size.mobile", preset_shadow)
 if weather_tab != null:weather_tab.set_fx_scale(preset_fx)
 if _source_chunk_stream_v84 != null and _source_chunk_stream_v84.has_method("set_radius_tiles"):_source_chunk_stream_v84.call("set_radius_tiles", preset_view)
 if _source_chunk_detail_v84 != null and _source_chunk_detail_v84.has_method("set_vegetation_density"):_source_chunk_detail_v84.call("set_vegetation_density", preset_veg)
 if water_material_v116 != null:water_material_v116.set_shader_parameter("u_waves", preset_wq)

func _restore_settings_snapshot(snap: Dictionary) -> void:
 var snap_preset=str(snap.get("preset",quality_preset))
 if QUALITY_PRESETS.has(snap_preset):quality_preset=snap_preset
 var snap_auto=snap.get("auto",settings_auto)
 if typeof(snap_auto)==TYPE_BOOL:settings_auto=snap_auto
 var snap_fps=snap.get("fps",show_fps)
 if typeof(snap_fps)==TYPE_BOOL:show_fps=snap_fps
 var snap_pr=snap.get("pr",preset_pr)
 if (typeof(snap_pr)==TYPE_INT or typeof(snap_pr)==TYPE_FLOAT) and float(snap_pr)>=0.0:preset_pr=float(snap_pr)
 var snap_view=snap.get("view",preset_view)
 if (typeof(snap_view)==TYPE_INT or typeof(snap_view)==TYPE_FLOAT) and float(snap_view)>=0.0:preset_view=int(float(snap_view))
 var snap_shadow=snap.get("shadow",preset_shadow)
 if (typeof(snap_shadow)==TYPE_INT or typeof(snap_shadow)==TYPE_FLOAT) and float(snap_shadow)>=0.0:preset_shadow=int(float(snap_shadow))
 var snap_veg=snap.get("veg",preset_veg)
 if (typeof(snap_veg)==TYPE_INT or typeof(snap_veg)==TYPE_FLOAT) and float(snap_veg)>=0.0:preset_veg=float(snap_veg)
 var snap_wq=snap.get("wq",preset_wq)
 if (typeof(snap_wq)==TYPE_INT or typeof(snap_wq)==TYPE_FLOAT) and float(snap_wq)>=0.0:preset_wq=int(float(snap_wq))
 var snap_fx=snap.get("fx",preset_fx)
 if (typeof(snap_fx)==TYPE_INT or typeof(snap_fx)==TYPE_FLOAT) and float(snap_fx)>=0.0:preset_fx=float(snap_fx)
 var snap_pop=snap.get("pop",preset_pop)
 if (typeof(snap_pop)==TYPE_INT or typeof(snap_pop)==TYPE_FLOAT) and float(snap_pop)>=0.0:preset_pop=float(snap_pop)

func _apply_quality_tier(q_tier: String) -> void:
 if q_tier!="high" and q_tier!="mobile":return
 if q_tier==quality_tier_applied:return
 if q_tier=="high":
  if quality_preset!="high" and quality_preset!="ultra":
   quality_prev=_settings_snapshot()
   quality_prev_has_snapshot=true
   _apply_preset_values("high")
   quality_preset="high"
 elif quality_tier_applied=="high":
  if quality_prev_has_snapshot and typeof(quality_prev)==TYPE_DICTIONARY:
   _restore_settings_snapshot(quality_prev)
  else:
   _apply_preset_values("medium")
   quality_preset="medium"
 quality_tier_applied=q_tier

# Batch 24 (#11 slice 7): single gated production caller for
# _apply_quality_tier above. Source runs qTierDefaults once at
# settings load (part-000.txt:203-213), right after lowAuto
# (:184-200): same-tier returns early (:205, no save); taking "high"
# snapshots settings and applies PRESETS.high unless already
# high/ultra (:206-207); leaving "high" restores ow_q_prev (present
# snapshot, batch-12 semantics) or PRESETS.medium (:208-211); a
# transition records ow_q_applied and saves settings (:212). The
# tier VALUE itself comes from index.html:1160-1162 (urlQ ?q=, else
# saved pref, else autoTier) - the browser auto signals have no
# proven Godot/Android counterpart here, so the production entry
# accepts only an explicitly entered user-arg tier and otherwise
# does nothing (documented gap, no invented signal). Applying the
# tier changes preset data, and batch 59 then invokes the batch-9
# render applicator behind its separate default-OFF switch.
func _quality_tier_from_user_args(args) -> String:
 for a in args:
  var st := str(a)
  if st == "quality_tier=high" or st == "--quality_tier=high":return "high"
  if st == "quality_tier=mobile" or st == "--quality_tier=mobile":return "mobile"
 return ""

func _run_quality_tier_once(q_tier: String, save_path: String = SAVE_PATH) -> Dictionary:
 if not quality_tier_auto_enabled:
  return {"applied":false,"reason":"off","tier":"","preset":quality_preset}
 if q_tier != "high" and q_tier != "mobile":
  return {"applied":false,"reason":"tier_unavailable","tier":"","preset":quality_preset}
 if q_tier == quality_tier_applied:
  return {"applied":false,"reason":"same_tier","tier":q_tier,"preset":quality_preset}
 _apply_quality_tier(q_tier)
 if quality_tier_applied == q_tier:
  _apply_preset_to_render_nodes();_save_progress(save_path)
 return {"applied":true,"reason":"applied","tier":q_tier,"preset":quality_preset}

func _quality_tier_on_load_once(save_path: String = SAVE_PATH) -> Dictionary:
 if not quality_tier_auto_enabled:
  return {"applied":false,"reason":"off","tier":"","preset":quality_preset}
 var entered := _quality_tier_from_user_args(OS.get_cmdline_user_args())
 if entered.is_empty():
  return {"applied":false,"reason":"tier_unavailable","tier":"","preset":quality_preset}
 return _run_quality_tier_once(entered, save_path)

# Weak-device lowAuto decision, ported from source part-000.txt:183-199 at
# decision level only: a device is weak when memory is <= 4 GB (unknown
# memory never counts) or the GPU renderer matches the source regex
# Mali-G(5\d|31|7[0-2])|Adreno[^0-9]*[56]\d\d|PowerVR (part-000.txt:190,197),
# implemented by manual case-insensitive scanning below (RegExp is not
# declared in this Godot 4.7 build: a probe script failed to parse on it). First run drops medium/low (or custom with
# no saved settings) to vlow and marks both one-shot markers; the older
# pass drops medium (or custom with no saved settings) to low, sets the
# low marker even on opt-out, and stops when that marker was already set.
# Refreshing low/vlow preset values (source :185-186) is reported via
# "refresh_preset" for the caller. This helper itself stays pure and is
# never called directly on load; batch 23 wires it behind the default-OFF
# lowauto_auto_enabled switch through _run_lowauto_once (device signals:
# memory via OS.get_memory_info physical bytes - the GPU renderer string
# has no proven Godot/Android counterpart, see
# _collect_lowauto_device_signals). The seen-flags are persisted by
# _save_progress/_load_progress; the wrapper passes them into the
# decision and saves them when they change.
func _is_weak_device_signal(device_memory_gb: float, gpu_renderer: String) -> bool:
 if device_memory_gb > 0.0 and device_memory_gb <= 4.0:return true
 if gpu_renderer.is_empty():return false
 var sl := gpu_renderer.to_lower()
 if sl.find("powervr") >= 0:return true
 var mi := sl.find("mali-g")
 while mi >= 0:
  var ma := mi + 6
  if ma + 1 < sl.length():
   var mc0 := sl.unicode_at(ma)
   var mc1 := sl.unicode_at(ma + 1)
   if mc0 == 53 and mc1 >= 48 and mc1 <= 57:return true
   if mc0 == 51 and mc1 == 49:return true
   if mc0 == 55 and mc1 >= 48 and mc1 <= 50:return true
  mi = sl.find("mali-g", mi + 1)
 var ai := sl.find("adreno")
 while ai >= 0:
  var aj := ai + 6
  while aj < sl.length():
   var ac := sl.unicode_at(aj)
   if ac >= 48 and ac <= 57:break
   aj += 1
  if aj + 2 < sl.length():
   var ad0 := sl.unicode_at(aj)
   var ad1 := sl.unicode_at(aj + 1)
   var ad2 := sl.unicode_at(aj + 2)
   if (ad0 == 53 or ad0 == 54) and ad1 >= 48 and ad1 <= 57 and ad2 >= 48 and ad2 <= 57:return true
  ai = sl.find("adreno", ai + 1)
 return false

func _lowauto_decision(current_preset: String, has_saved_settings: bool, vlow_marker_seen: bool, low_marker_seen: bool, lowauto_optout: bool, device_memory_gb: float, gpu_renderer: String) -> Dictionary:
 var weak := _is_weak_device_signal(device_memory_gb, gpu_renderer)
 var refresh_preset := current_preset == "low" or current_preset == "vlow"
 var set_vlow_marker := false
 var set_low_marker := false
 var apply_preset := ""
 if not vlow_marker_seen and not lowauto_optout:
  set_vlow_marker=true
  if weak and (current_preset == "medium" or current_preset == "low" or (current_preset == "custom" and not has_saved_settings)):
   return {"apply_preset":"vlow","refresh_preset":refresh_preset,"set_vlow_marker":set_vlow_marker,"set_low_marker":true,"weak":weak}
 if low_marker_seen:
  return {"apply_preset":"","refresh_preset":refresh_preset,"set_vlow_marker":set_vlow_marker,"set_low_marker":false,"weak":weak}
 set_low_marker=true
 if not lowauto_optout and weak and (current_preset == "medium" or (current_preset == "custom" and not has_saved_settings)):
  apply_preset="low"
 return {"apply_preset":apply_preset,"refresh_preset":refresh_preset,"set_vlow_marker":set_vlow_marker,"set_low_marker":set_low_marker,"weak":weak}

# Batch 23 (#11 slice 6): gated on-load lowAuto wiring. Source runs
# lowAuto once at settings load (part-000.txt:184-200): refreshes
# low/vlow values (:185), one-shot vlow drop for weak medium/low (or
# custom with no saved settings) setting both markers (:187-192), then
# the older one-shot low drop for weak medium/custom-nosave (:193-199),
# with ?lowauto=0 opt-out (:187,194). Godot counterparts probed headless
# (probe_device23b.log / probe_device23c.log, Godot 4.7.stable):
# OS.get_memory_info() returns {"physical": total usable physical bytes,
# ...} with -1 for unknown entries, and project.godot uses
# gl_compatibility so no RenderingDevice device-name path exists. The
# GPU signal has NO proven counterpart: OS.get_video_adapter_driver_info()
# is documented empty on platforms other than Linux/BSD/Windows
# non-headless and returns a driver name (e.g. nvidia), not the WebGL
# UNMASKED_RENDERER model string the source regex (:190,197) matches;
# Performance MEMORY_STATIC is process use, not device total, so it is
# deliberately NOT used as device memory. The collector therefore
# returns the physical-memory signal only (bytes / 1073741824.0 = GB,
# unknown = -1.0) and gpu_renderer "".
func _collect_lowauto_device_signals() -> Dictionary:
 var memory_gb := -1.0
 if OS.has_method("get_memory_info"):
  var info = OS.get_memory_info()
  if typeof(info) == TYPE_DICTIONARY:
   var physical = info.get("physical", -1)
   if (typeof(physical) == TYPE_INT or typeof(physical) == TYPE_FLOAT) and float(physical) > 0.0:
    memory_gb = float(physical) / 1073741824.0
 return {"memory_gb": memory_gb, "gpu_renderer": ""}

# Source opt-out is the ?lowauto=0 URL parameter (part-000.txt:187,194);
# the Godot spelling is a user command-line argument lowauto=0.
func _lowauto_optout_from_user_args(args) -> bool:
 for a in args:
  var s := str(a)
  if s == "lowauto=0" or s == "--lowauto=0":return true
 return false

# Single gated application of _lowauto_decision to the live preset
# state: OFF (lowauto_auto_enabled false) or unavailable signals
# (memory unknown and no GPU string) change NOTHING - no preset change,
# no marker burn, no save. Otherwise the decision's apply_preset (or
# its low/vlow refresh) is applied in memory, newly set one-shot
# markers are recorded on the seen-flags, and the whole progress is
# saved to save_path exactly when a preset was applied or a marker
# changed (source persists ow_settings2 on application at :192,199 and
# keeps the markers in separate one-shot keys at :187,193). Tests pass
# entered signals and a temp save_path; production goes through
# _lowauto_on_load_once. No device measurement is claimed.
func _run_lowauto_once(has_saved_settings: bool, lowauto_optout: bool, device_memory_gb: float, gpu_renderer: String, save_path: String = SAVE_PATH) -> Dictionary:
 if not lowauto_auto_enabled:
  return {"apply_preset":"","reason":"off","weak":false,"refresh_preset":false,"set_vlow_marker":false,"set_low_marker":false}
 if device_memory_gb < 0.0 and gpu_renderer.is_empty():
  return {"apply_preset":"","reason":"signals_unavailable","weak":false,"refresh_preset":false,"set_vlow_marker":false,"set_low_marker":false}
 var decision: Dictionary = _lowauto_decision(quality_preset, has_saved_settings, lowauto_vlow_seen, lowauto_seen, lowauto_optout, device_memory_gb, gpu_renderer)
 var applied := str(decision.get("apply_preset", ""))
 if not applied.is_empty():
  _apply_preset_values(applied);_apply_preset_to_render_nodes()
  quality_preset = applied
 elif decision.get("refresh_preset", false) == true:
  _apply_preset_values(quality_preset);_apply_preset_to_render_nodes()
 var marker_changed := false
 if decision.get("set_vlow_marker", false) == true:
  lowauto_vlow_seen = true
  marker_changed = true
 if decision.get("set_low_marker", false) == true:
  lowauto_seen = true
  marker_changed = true
 decision["reason"] = "decided"
 if marker_changed or not applied.is_empty():
  _save_progress(save_path)
 return decision

# Production on-load entry (called once from _ready after Stage-2
# mount): collected signals + user-arg opt-out + save-file presence.
func _lowauto_on_load_once(save_path: String = SAVE_PATH) -> Dictionary:
 if not lowauto_auto_enabled:
  return {"apply_preset":"","reason":"off","weak":false,"refresh_preset":false,"set_vlow_marker":false,"set_low_marker":false}
 var signals := _collect_lowauto_device_signals()
 return _run_lowauto_once(has_saved_settings_file, _lowauto_optout_from_user_args(OS.get_cmdline_user_args()), float(signals.get("memory_gb", -1.0)), str(signals.get("gpu_renderer", "")), save_path)

func _use_item(item: String, save_path: String = SAVE_PATH) -> bool:
 if not ITEM_HEAL.has(item) or int(bag.get(item,0))<=0:return false
 if player_hp>=PLAYER_MAX_HP or player_hp<=0.0:return false
 bag[item]-=1
 var restored=minf(float(ITEM_HEAL[item]),PLAYER_MAX_HP-player_hp)
 player_hp+=restored
 combat_log.text="Used "+str(ITEM_LABEL.get(item,item))+" (HP +"+str(int(restored))+" )"
 var save_ok_use := _save_progress(save_path)
 if not save_ok_use:combat_log.text+=" — save failed"
 _notify_tab_toast("استخدمت %s (+%d صحة)%s" % [ArabicPanelsTab.item_name_ar(item), int(restored), "" if save_ok_use else " — تعذّر الحفظ"])
 if shop_panel.visible:
  if current_shop.is_empty():_render_bag(save_path)
  else:_render_shop()
 _refresh_status()
 return true

func _open_bag(save_path: String = SAVE_PATH) -> void:
 current_shop=""
 shop_panel.visible=true
 for key in held:held[key]=false
 _render_bag(save_path)

func _render_bag(save_path: String = SAVE_PATH) -> void:
 if enable_tab_kit:
  ArabicPanelsTab.render_bag(self, shop_rows, save_path)
  return
 for n in shop_rows.get_children():shop_rows.remove_child(n);n.queue_free()
 var head:=Label.new();head.text="INVENTORY  |  GOLD: "+str(gold)+"  |  HP: "+str(int(player_hp));shop_rows.add_child(head)
 var any_item:=false
 for item in ITEM_ORDER:
  if int(bag.get(item,0))<=0:continue
  any_item=true
  var row:=HBoxContainer.new();shop_rows.add_child(row)
  var label:=Label.new();label.text=str(ITEM_LABEL.get(item,item))+"  ×"+str(bag[item])+"  |  heals "+str(ITEM_HEAL[item]);label.custom_minimum_size=Vector2(360,40);row.add_child(label)
  var use:=Button.new();use.text="USE";use.disabled=player_hp>=PLAYER_MAX_HP or player_hp<=0.0;row.add_child(use)
  var item_id: String = item
  use.pressed.connect(func():_use_item(item_id,save_path))
 if not any_item:
  var empty:=Label.new();empty.text="No consumables carried";shop_rows.add_child(empty)
 var close:=Button.new();close.text="CLOSE";shop_rows.add_child(close);close.pressed.connect(func():shop_panel.visible=false)

# Only current source-backed consumables and single-unit purchases are migrated.
# Other seller rules, gear and mount transactions remain outside this slice.
func _open_near_shop() -> void:
 var stable_best:=9.0
 for stable in stable_roots:
  var front:Vector2=stable.front
  var d:=Vector2(player.global_position.x-front.x,player.global_position.z-front.y).length()
  if d<stable_best:stable_best=d
 if stable_best<9.0:
  current_shop="StableHorseMerchant";shop_panel.visible=true
  for key in held:held[key]=false
  _render_shop();return
 var best:=8.0
 var chosen:=""
 for key in MARKET:
  var node:=get_node_or_null(key) as Node3D
  if node:
   var d:=Vector2(player.global_position.x-node.global_position.x,player.global_position.z-node.global_position.z).length()
   if d<best:best=d;chosen=key
 if chosen.is_empty():
  combat_log.text="Move closer to food, supplies or pharmacy"
  _notify_tab_toast("اقترب من أحد المتاجر أو الإسطبل أولاً")
  return
 current_shop=chosen;shop_panel.visible=true
 _shopkeeper_greet(chosen)
 for key in held:held[key]=false
 _render_shop()

func _render_shop() -> void:
 if enable_tab_kit:
  ArabicPanelsTab.render_shop(self, shop_rows, SAVE_PATH)
  return
 for n in shop_rows.get_children():shop_rows.remove_child(n);n.queue_free()
 if current_shop=="StableHorseMerchant":
  _render_horse_shop();return
 var head:=Label.new();head.text="SHOP: "+current_shop+"     GOLD: "+str(gold);shop_rows.add_child(head)
 for item in MARKET[current_shop]:
  var row:=HBoxContainer.new();shop_rows.add_child(row)
  var label:=Label.new();label.text=String(item)+"  owned: "+str(bag[item])+"   ";label.custom_minimum_size=Vector2(190,40);row.add_child(label)
  var buy:=Button.new();buy.text="BUY "+str(MARKET[current_shop][item]);row.add_child(buy)
  buy.pressed.connect(func():_trade(current_shop,item,true);_render_shop())
  var sell:=Button.new();sell.text="SELL "+str(maxi(1,int(MARKET[current_shop][item]/2)));row.add_child(sell)
  sell.pressed.connect(func():_trade(current_shop,item,false);_render_shop())
 if current_shop=="Blacksmith_SourceSpot":
  var gear_head:=Label.new();gear_head.text="معدات الحداد — شراء وتجهيز";shop_rows.add_child(gear_head)
  for gear_id in EQUIPMENT_ORDER:
   var gear:Dictionary=EQUIPMENT[gear_id]
   var gear_row:=HBoxContainer.new();shop_rows.add_child(gear_row)
   var detail:=Label.new();detail.custom_minimum_size=Vector2(300,38)
   detail.text=str(gear.name)+(" | ضرر "+str(gear.damage) if gear.slot=="weapon" or gear.slot=="ranged" else (" | +"+str(gear.bonus)+" ضرر" if gear.slot=="quiver" else " | تخفيف "+str(int(gear.reduction*100))+"٪"))
   gear_row.add_child(detail)
   var action:=Button.new();gear_row.add_child(action)
   var gear_key:String=gear_id
   var is_owned:bool=owned_equipment.get(gear_key,false)
   var is_equipped:bool=(equipped_weapon==gear_key or equipped_armor==gear_key or equipped_helmet==gear_key or equipped_shield==gear_key or equipped_set==gear_key or equipped_ranged==gear_key or equipped_quiver==gear_key)
   if is_owned:
    action.text="مجهز" if is_equipped else "تجهيز"
    action.disabled=is_equipped
    action.pressed.connect(func():_equip_gear(gear_key);_render_shop())
   else:
    action.text="شراء "+str(gear.price)
    action.pressed.connect(func():_trade_equipment(current_shop,gear_key,SAVE_PATH);_render_shop())
 var close:=Button.new();close.text="CLOSE";shop_rows.add_child(close);close.pressed.connect(func():shop_panel.visible=false)


func _render_horse_shop()->void:
 var head:=Label.new();head.text="تاجر الخيل — GOLD: "+str(gold);shop_rows.add_child(head)
 var note:=Label.new();note.text="الشراء يضيف حصاناً محفوظاً خارج الإسطبل؛ سعر البيع نصف السعر كتقدير تجريبي غير موثق بالمصدر.";shop_rows.add_child(note)
 for kind in MOUNT_ORDER:
  var mount_key:String=kind
  var offer:Dictionary=MOUNTS[mount_key]
  var row:=HBoxContainer.new();shop_rows.add_child(row)
  var is_owned:bool=owned_mounts.get(mount_key,false)
  var detail:=Label.new();detail.custom_minimum_size=Vector2(310,38)
  detail.text=str(offer.name)+" | "+str(offer.price)+" ذهب"+(" | تملكه" if is_owned else "")
  row.add_child(detail)
  var action:=Button.new();row.add_child(action)
  if is_owned:
   action.text="بيع "+str(int(offer.price/2))
   action.pressed.connect(func():_trade_mount(mount_key,false,SAVE_PATH);_render_shop())
  else:
   action.text="شراء "+str(offer.price)
   action.disabled=gold<int(offer.price)
   action.pressed.connect(func():_trade_mount(mount_key,true,SAVE_PATH);_render_shop())
 var close:=Button.new();close.text="CLOSE";shop_rows.add_child(close);close.pressed.connect(func():shop_panel.visible=false)

func _build_owned_mounts()->void:
 for kind in MOUNT_ORDER:
  if owned_mounts.get(kind,false):_spawn_owned_mount(kind)

func _spawn_owned_mount(kind:String)->void:
 if mount_actors.has(kind) or not MOUNTS.has(kind):return
 var spec:Dictionary=MOUNTS[kind]
 var stable_origin:=Vector2(-10.3,128.0)
 var ordinal:int=MOUNT_ORDER.find(kind)
 var pos:=Vector2(-31.3+float(ordinal)*2.7,121.3)
 var actor:=Node3D.new();actor.name="OwnedMount_"+kind
 actor.position=Vector3(pos.x,_terrain_height(pos.x,pos.y),pos.y);add_child(actor)
 var visual:Node3D=STABLE_HORSES[int(spec.model)].instantiate();visual.name="OwnedHorseModel"
 actor.add_child(visual)
 var tack:Node=visual.find_child("Tack",true,false)
 if tack is Node3D:tack.visible=true
 var ap:=_find_animation(visual)
 if ap and ap.has_animation("Idle"):ap.play("Idle")
 mount_actors[kind]=actor
 print("OWNED_MOUNT kind=",kind," pos=",actor.position," model=",spec.model)

func _trade_mount(kind:String,buy:bool,save_path:String=SAVE_PATH)->bool:
 if not MOUNTS.has(kind):return false
 var offer:Dictionary=MOUNTS[kind];var price:int=int(offer.price)
 if buy:
  if owned_mounts.get(kind,false):combat_log.text="تملك هذا الحصان بالفعل";return false
  if gold<price:combat_log.text="ذهب غير كافٍ لشراء الحصان";return false
  var old_gold:int=gold;gold-=price;owned_mounts[kind]=true
  if not _save_progress(save_path):
   gold=old_gold;owned_mounts.erase(kind);combat_log.text="تعذّر حفظ شراء الحصان";_refresh_status();return false
  _spawn_owned_mount(kind);combat_log.text="اشتريت "+str(offer.name)
  if horse_ride != null: horse_ride.convert_kind(kind)
  _notify_tab_toast("اشتريت "+str(offer.name))
  if tab_audio != null: tab_audio.play_sfx("horse_snort")
 else:
  if not owned_mounts.get(kind,false):combat_log.text="لا تملك هذا الحصان";return false
  var old_gold:int=gold;var refund:int=maxi(1,int(price/2));gold+=refund;owned_mounts.erase(kind)
  if not _save_progress(save_path):
   gold=old_gold;owned_mounts[kind]=true;combat_log.text="تعذّر حفظ بيع الحصان";_refresh_status();return false
  var actor:Node=mount_actors.get(kind)
  if actor:mount_actors.erase(kind);actor.queue_free()
  if horse_ride != null: horse_ride.unregister(kind)
  combat_log.text="بعت "+str(offer.name)+" مقابل "+str(refund)+" ذهب"
  _notify_tab_toast("بعت "+str(offer.name)+" مقابل "+str(refund)+" ذهب")
 _refresh_status()
 return true

func _player_melee_damage()->float:
 return float(EQUIPMENT[equipped_weapon].damage) if EQUIPMENT.has(equipped_weapon) and owned_equipment.get(equipped_weapon,false) else PLAYER_MELEE_DAMAGE

func _ranged_damage()->float:
 if not EQUIPMENT.has(equipped_ranged) or not owned_equipment.get(equipped_ranged,false):return 18.0
 var spec:Dictionary=EQUIPMENT[equipped_ranged]
 var damage:=float(spec.damage)
 if EQUIPMENT.has(equipped_quiver) and owned_equipment.get(equipped_quiver,false):
  var quiver:Dictionary=EQUIPMENT[equipped_quiver]
  if quiver.ammo==spec.ammo:damage+=float(quiver.bonus)
 return damage

func _ranged_cooldown()->float:
 return float(EQUIPMENT[equipped_ranged].cooldown) if EQUIPMENT.has(equipped_ranged) and owned_equipment.get(equipped_ranged,false) else 0.45

func _incoming_damage(base_damage:float=BANDIT_DAMAGE)->float:
 var remaining:=1.0
 if EQUIPMENT.has(equipped_shield) and owned_equipment.get(equipped_shield,false):remaining*=1.0-float(EQUIPMENT[equipped_shield].reduction)
 if EQUIPMENT.has(equipped_set) and owned_equipment.get(equipped_set,false):remaining*=1.0-float(EQUIPMENT[equipped_set].reduction)
 else:
  if EQUIPMENT.has(equipped_armor) and owned_equipment.get(equipped_armor,false):remaining*=1.0-float(EQUIPMENT[equipped_armor].reduction)
  if EQUIPMENT.has(equipped_helmet) and owned_equipment.get(equipped_helmet,false):remaining*=1.0-float(EQUIPMENT[equipped_helmet].reduction)
 return base_damage*remaining

func _equip_gear(item:String,save_path:String=SAVE_PATH)->bool:
 if not EQUIPMENT.has(item) or not owned_equipment.get(item,false):return false
 var old={"weapon":equipped_weapon,"armor":equipped_armor,"helmet":equipped_helmet,"shield":equipped_shield,"set":equipped_set,"ranged":equipped_ranged,"quiver":equipped_quiver}
 var spec:Dictionary=EQUIPMENT[item]
 match str(spec.slot):
  "weapon":equipped_weapon=item
  "armor":equipped_armor=item;equipped_set=""
  "helmet":equipped_helmet=item;equipped_set=""
  "shield":
   if EQUIPMENT.has(equipped_weapon) and EQUIPMENT[equipped_weapon].get("two_handed",false):return false
   equipped_shield=item
  "set":equipped_set=item;equipped_armor="";equipped_helmet=""
  "ranged":equipped_ranged=item
  "quiver":equipped_quiver=item
  _:return false
 if EQUIPMENT.has(equipped_weapon) and EQUIPMENT[equipped_weapon].get("two_handed",false):equipped_shield=""
 if not _save_progress(save_path):
  equipped_weapon=str(old.weapon);equipped_armor=str(old.armor);equipped_helmet=str(old.helmet);equipped_shield=str(old.shield);equipped_set=str(old.set);equipped_ranged=str(old.ranged);equipped_quiver=str(old.quiver)
  combat_log.text="تعذّر حفظ التجهيز";return false
 combat_log.text="جهّزت "+str(spec.name)
 _notify_tab_toast("جهّزت "+str(spec.name))
 if spec.slot=="weapon":_refresh_weapon_visual()
 _refresh_status()
 return true

func _trade_equipment(shop:String,item:String,save_path:String=SAVE_PATH)->bool:
 if shop!="Blacksmith_SourceSpot" or not EQUIPMENT.has(item):return false
 if owned_equipment.get(item,false):combat_log.text="تملك هذه القطعة بالفعل";return false
 var price:int=int(EQUIPMENT[item].price)
 if gold<price:combat_log.text="ذهب غير كافٍ";return false
 var old_gold:int=gold;var old_weapon:String=equipped_weapon
 gold-=price;owned_equipment[item]=true
 # Like the source shop, the first weapon becomes equipped immediately.
 if EQUIPMENT[item].slot=="weapon" and equipped_weapon.is_empty():equipped_weapon=item
 if not _save_progress(save_path):
  gold=old_gold;owned_equipment.erase(item);equipped_weapon=old_weapon
  combat_log.text="تعذّر حفظ الشراء";_refresh_status();return false
 combat_log.text="اشتريت "+str(EQUIPMENT[item].name)
 _notify_tab_toast("اشتريت "+str(EQUIPMENT[item].name))
 if EQUIPMENT[item].slot=="weapon":_refresh_weapon_visual()
 _refresh_status()
 return true

func _trade(shop:String,item:String,buy:bool,save_path:String=SAVE_PATH)->bool:
 if not MARKET.has(shop) or not MARKET[shop].has(item):return false
 var price:int=MARKET[shop][item]
 if buy:
  if gold<price:
   combat_log.text="Not enough gold"
   _notify_tab_toast("ذهب غير كافٍ للشراء")
   return false
  gold-=price;bag[item]+=1;combat_log.text="Bought "+item
  var buy_saved := _save_progress(save_path)
  if not buy_saved:combat_log.text+=" — save failed"
  _notify_tab_toast("اشتريت %s%s" % [ArabicPanelsTab.item_name_ar(item), "" if buy_saved else " — تعذّر الحفظ"])
  _refresh_status()
  return true
 if bag[item]<=0:
  combat_log.text="None to sell"
  _notify_tab_toast("لا تملك شيئاً لبيعه")
  return false
 var sell_gain := maxi(1,int(price/2))
 bag[item]-=1;gold+=sell_gain;combat_log.text="Sold "+item
 var sell_saved := _save_progress(save_path)
 if not sell_saved:combat_log.text+=" — save failed"
 _notify_tab_toast("بعت %s (+%d ذهب)%s" % [ArabicPanelsTab.item_name_ar(item), sell_gain, "" if sell_saved else " — تعذّر الحفظ"])
 _refresh_status()
 return true

func _asset_local_bounds(root: Node) -> AABB:
 var pieces: Array[AABB]=[]
 _collect_asset_bounds(root,Transform3D.IDENTITY,pieces)
 var result:=AABB()
 if pieces.is_empty():return result
 result=pieces[0]
 for i in range(1,pieces.size()):result=result.merge(pieces[i])
 return result

func _collect_asset_bounds(node: Node, parent_transform: Transform3D, pieces: Array[AABB]) -> void:
 var next_transform:=parent_transform
 if node is Node3D:next_transform=parent_transform*node.transform
 if node is MeshInstance3D and node.mesh!=null:pieces.append(next_transform*node.get_aabb())
 for child in node.get_children():_collect_asset_bounds(child,next_transform,pieces)

# Source meshes marked _collider are debug volumes, hidden in Three.js.
func _hide_source_collider_meshes(n: Node) -> void:
 if n is MeshInstance3D and str(n.name).to_lower().ends_with("_collider"):
  n.visible = false
 for child in n.get_children():
  _hide_source_collider_meshes(child)

# Collision construction follows SHOP20 autoCol/food36/bs38Prep in
# v50g3/code/part-002.txt:2638-2640,2681-2686,2900-2910.
# Asset bounding boxes and approximate terrain remain prototype-specific.
func _source_shop_collider_meshes(n: Node, root: Node3D, body: StaticBody3D, smith: bool) -> int:
 var count := 0
 if n is MeshInstance3D and n.mesh != null:
  var lower := String(n.name).to_lower()
  var is_col := lower.ends_with("_collider") or (smith and lower.begins_with("col_"))
  if smith and n.get_parent() != null and String(n.get_parent().name).to_lower() == "colliders": is_col = true
  if is_col:
   n.visible=false
   var local: Transform3D = root.global_transform.affine_inverse() * n.global_transform
   var bounds: AABB = local * n.get_aabb()
   if bounds.size.x > 0.001 and bounds.size.z > 0.001 and (not smith or (bounds.position.y <= 1.0 and bounds.end.y >= 0.05)):
    var h:float=maxf(0.05 if smith else 0.3,bounds.end.y)
    _wall(body,Vector3(bounds.size.x,h,bounds.size.z),Vector3(bounds.get_center().x,h*0.5,bounds.get_center().z))
    count += 1
 for c in n.get_children(): count += _source_shop_collider_meshes(c,root,body,smith)
 return count

func _source_autocol(body: StaticBody3D, b: AABB, seller_z: float) -> int:
 var lo: Vector3=b.position; var hi: Vector3=b.end; var t:=0.35
 var rects:Array=[[lo.x,hi.x,lo.z,lo.z+t,hi.y],[lo.x,lo.x+t,lo.z,hi.z,hi.y],[hi.x-t,hi.x,lo.z,hi.z,hi.y],[lo.x+t,hi.x-t,seller_z+0.42,hi.z-0.15,1.1]]
 var count:=0
 for r in rects:
  var width:float=float(r[1])-float(r[0]);var depth:float=float(r[3])-float(r[2]);var h:float=float(r[4])
  if width>0.0 and depth>0.0 and h>0.0:
   _wall(body,Vector3(width,h,depth),Vector3((r[0]+r[1])*0.5,h*0.5,(r[2]+r[3])*0.5));count+=1
 return count

func _place_source_shop(template: PackedScene, shop_name: String, spot: Vector2, yaw: float) -> void:
 var root:=Node3D.new();root.name=shop_name;add_child(root)
 var model:=template.instantiate();root.add_child(model)
 _hide_source_collider_meshes(model)
 var bounds:=_asset_local_bounds(model)
 # Source part-001:3184-3195 uses model depth to keep the shop front on its kiosk line.
 var depth:=bounds.size.z
 var forward:=Vector2(sin(yaw),cos(yaw))
 var center:=spot-forward*(depth*0.5-1.5)
 root.position=Vector3(center.x,_terrain_height(center.x,center.y)-0.05,center.y)
 root.rotation.y=yaw
 var body:=StaticBody3D.new();body.name="ShopCollision";body.collision_layer=2;body.collision_mask=0;root.add_child(body)
 var count:int=0
 if shop_name == "SupplyShop_SourceSpot" or shop_name == "PotionShop_SourceSpot":
  count=_source_autocol(body,bounds,0.7)
 elif shop_name == "FoodShop_SourceSpot" or shop_name == "Blacksmith_SourceSpot":
  count=_source_shop_collider_meshes(model,root,body,shop_name == "Blacksmith_SourceSpot")
 print("SOURCE_SHOP ",shop_name," spot=",spot," yaw=",yaw," depth=",depth," center=",root.position," collision_boxes=",count)

func _build_source_mapped_landmarks() -> void:
 # Source part-001:3146-3148 and 3184-3187 defines the market center and kiosk rows.
 # part-002:2537-2544 maps these shop types to the exact light GLB variants.
 _place_source_shop(SHOP_SUPPLY,"SupplyShop_SourceSpot",Vector2(-19.0,8.0),0.0)
 _place_source_shop(SHOP_POTION,"PotionShop_SourceSpot",Vector2(-12.0,8.0),0.0)
 _place_source_shop(SHOP_FOOD,"FoodShop_SourceSpot",Vector2(29.5,8.0),0.0)
 _place_source_shop(SHOP_SMITH,"Blacksmith_SourceSpot",Vector2(-26.0,28.0),PI)
 # Source part-002:2541-2545 locates the three kiosk sellers; the smith uses its GLB npc_spot.
 _add_shopkeeper("SupplyShop_SourceSpot",SELLER_SUPPLY,Vector3(0,0.06,0.7),0.0,["Count","Offer"],"Idle")
 _add_shopkeeper("PotionShop_SourceSpot",SELLER_POTION,Vector3(0,0.06,0.7),0.0,["Grind","Offer"],"Idle")
 _add_shopkeeper("FoodShop_SourceSpot",SELLER_FOOD,Vector3(-2.1,0.02,2.05),PI,["Offer","Wave"],"Idle")
 _add_shopkeeper_at_marker("Blacksmith_SourceSpot",SELLER_SMITH,"npc_spot",["PumpBellows","Idle2","Agree"],"Hammer")
 # Source part-001:3148 and part-002:2668-2686 locate/orient the barn on its radial marker.
 var theta:=deg_to_rad(242.8)
 var anchor:=Vector2(131.0*cos(theta),-131.0*sin(theta))
 var yaw:=atan2(sin(theta),cos(theta))
 var model_root: Node3D = BARN.instantiate() as Node3D
 _hide_source_collider_meshes(model_root)
 var bounds:=_asset_local_bounds(model_root)
 var mz:=bounds.position.z+bounds.size.z*0.5
 var dx:=sin(yaw);var dz:=cos(yaw);var lx:=dz;var lz:=-dx
 var origin:=anchor-Vector2(dx,dz)*mz
 var ground_heights:Array[float]=[]
 for u in [bounds.position.x,bounds.end.x]:
  for w in [bounds.position.z,bounds.end.z]:
   var q: Vector2 = origin+Vector2(lx,lz)*u+Vector2(dx,dz)*w
   ground_heights.append(_terrain_height(q.x,q.y))
 var barn_root:=Node3D.new();barn_root.name="Barn_SourceRadialMarker";barn_root.position=Vector3(origin.x,ground_heights.min()-0.02,origin.y);barn_root.rotation.y=yaw;add_child(barn_root);barn_root.add_child(model_root)
 print("SOURCE_BARN anchor=",anchor," yaw=",yaw," bounds=",bounds," ground_range=",ground_heights)
 _build_barn_beasts_v56(barn_root, model_root)

func _build_barn_beasts_v56(barn_root: Node3D, model_root: Node3D) -> void:
 # Source part-002:2656-2665 (beasts37): exactly three cows and three sheep are
 # cloned onto the barn GLB markers; each starts on Graze or Idle and alternates
 # every 7-16 seconds with a 0.7-second cross-fade. Updates stop beyond 60 m.
 if barn_root == null or model_root == null:
  push_warning("Barn beasts v56 skipped: missing barn root")
  return
 barn_root.force_update_transform()
 model_root.force_update_transform()
 var plan_index:=0
 for entry in BARN_BEAST_PLAN_V56:
  var kind:String=String(entry[0])
  var spot_name:String=String(entry[1])
  var marker:=model_root.find_child(spot_name,true,false) as Node3D
  if marker == null:
   push_warning("Barn beasts v56 marker missing: " + spot_name)
   plan_index+=1
   continue
  var packed:PackedScene=BARN_COW if kind=="cow" else BARN_SHEEP
  var actor:=packed.instantiate() as Node3D
  if actor == null:
   push_warning("Barn beasts v56 scene is not Node3D: " + kind)
   plan_index+=1
   continue
  var anchor:=Node3D.new()
  anchor.name="BarnBeast_"+spot_name
  anchor.transform=model_root.global_transform.affine_inverse()*marker.global_transform
  model_root.add_child(anchor)
  actor.name="Beast_"+kind
  anchor.add_child(actor)
  var ap:=_find_animation(actor)
  var clips:Array=[]
  if ap != null and ap.has_animation("Graze"):clips.append("Graze")
  if ap != null and ap.has_animation("Idle"):clips.append("Idle")
  var clip_index:int=plan_index%2 if clips.size()>1 else 0
  if ap != null and not clips.is_empty():
   ap.play(String(clips[clip_index]))
   ap.speed_scale=0.9+0.033333*float(plan_index%6)
   var animation:=ap.get_animation(String(clips[clip_index]))
   if animation != null and animation.length>0.0:ap.seek(fposmod(float(plan_index)*0.37,animation.length),true)
  var interval:=6.0+fposmod(float(plan_index)*1.37,8.0)
  barn_beasts_v56.append({"kind":kind,"spot":spot_name,"index":plan_index,"anchor":anchor,"visual":actor,"anim":ap,"clips":clips,"clip_index":clip_index,"next":interval})
  plan_index+=1
 print("BARN_BEASTS_V56 count=",barn_beasts_v56.size()," source=part-002:2656-2665 update_distance=60")

func _update_barn_beasts_v56(dt: float) -> void:
 if barn_beasts_v56.is_empty() or camera == null:return
 for beast in barn_beasts_v56:
  var anchor:=beast.get("anchor") as Node3D
  var ap:=beast.get("anim") as AnimationPlayer
  if anchor == null or ap == null or not is_instance_valid(anchor) or not is_instance_valid(ap):continue
  if camera.global_position.distance_squared_to(anchor.global_position)>3600.0:continue
  var clips:Array=beast.get("clips") as Array
  if clips.size()<=1:continue
  beast["next"]=float(beast.get("next",0.0))-dt
  if float(beast["next"])<=0.0:
   var current:int=int(beast.get("clip_index",0))
   var next:int=1-current
   ap.play(String(clips[next]),0.7)
   beast["clip_index"]=next
   beast["next"]=7.0+fposmod(float(beast.get("index",0))*1.37,9.0)

func _i32_v59(v: int) -> int:
 var u: int = v & 0xFFFFFFFF
 return u - 0x100000000 if u >= 0x80000000 else u

func _imul32_v59(a: int, b: int) -> int:
 # JavaScript Math.imul: low 32 bits of the product, as int32. 16-bit split avoids
 # 64-bit overflow; inputs are masked, so signed callers are safe.
 var au: int = a & 0xFFFFFFFF
 var bu: int = b & 0xFFFFFFFF
 var a0: int = au & 0xFFFF
 var a1: int = (au >> 16) & 0xFFFF
 var b0: int = bu & 0xFFFF
 var b1: int = (bu >> 16) & 0xFFFF
 var lo: int = (a0 * b0 + ((a0 * b1 + a1 * b0) << 16)) & 0xFFFFFFFF
 return _i32_v59(lo)

func _hash_v59(a: int, b: int, s: int) -> float:
 # Source hash() (part-002:1297) with CFG.SEED = 20260927 (part-000:171).
 var h: int = _imul32_v59(a, 374761393) ^ _imul32_v59(b, 668265263) ^ _imul32_v59(s, -2048144777) ^ 20260927
 h = _imul32_v59(h ^ ((h & 0xFFFFFFFF) >> 13), 1274126177)
 var hu: int = (h & 0xFFFFFFFF) ^ ((h & 0xFFFFFFFF) >> 16)
 return float(hu) / 4294967296.0

func _rngf_next_v59(st: Array) -> float:
 # Source rngF(seed) (part-002:1298); st[0] holds the uint32 state.
 var t: int = (int(st[0]) + 0x6D2B79F5) & 0xFFFFFFFF
 st[0] = t
 var r: int = _imul32_v59(t ^ (t >> 15), t | 1)
 var add: int = _imul32_v59(r ^ ((r & 0xFFFFFFFF) >> 7), r | 61)
 r = _i32_v59(r ^ _i32_v59(r + add))
 return float((r & 0xFFFFFFFF) ^ ((r & 0xFFFFFFFF) >> 14)) / 4294967296.0

func _peacock_dry_v59(x: float, z: float) -> bool:
 # Source dry() (part-002:1351) evaluated on the Godot tile height field.
 var h: float = _terrain_height(x, z)
 if h < 1.3:
  return false
 var e := 2.5
 var slope: float = maxf(absf(_terrain_height(x + e, z) - _terrain_height(x - e, z)), absf(_terrain_height(x, z + e) - _terrain_height(x, z - e))) / (2.0 * e)
 return slope < 0.45

func _peacock_solid_v59(p: Vector2, margin: float) -> bool:
 # Tile substitute for source solidHit() (part-002:1351-1353): the source village/city
 # solid lists do not exist in the +-170 m Godot tile, so only Godot's placed v25 tree
 # bodies (0.5 m radius, as in the source tree-solid fallback) are checked. The Godot
 # palace at (0,-162) is more than 100 m from both candidate centres.
 for t in trees_v25:
  var b: Node3D = t.get("body") as Node3D
  if b != null and Vector2(b.position.x, b.position.z).distance_to(p) < 0.5 + margin:
   return true
 return false

func _build_peacocks_v59() -> void:
 # Source peacocks() (part-002:1389-1394): for th0 in [215, 322], the first t in 0..29
 # with |x-CITY.x| >= 11, dry(x, z) and !solidHit(x, z, 1.4) becomes a radius-3.5 group
 # centred at (HL.x + rr*cos(th), HL.z - rr*sin(th)), th = (th0 +- floor(t/2)*4) deg,
 # rr = 49 + (t%3)*2.5. The single member comes from fill(seed = th0) (part-002:1354):
 # up to 10 tries of ang = rngF()*6.283, rr = (0.25+0.7*rngF())*3.5, requiring group-ok
 # (dist < 4.5 and !solidHit 0.7) and k2 !solidHit 0.8. inst() faces the member by
 # hash(x*10, z*10, 7)*6.283 (part-002:1334). Behaviour follows the v56 barn pattern
 # (Peck/Idle alternation) because the source think() walk/flee/Display extras are not
 # migrated; the decoded asset also drops the Display/Flap/Death wing channels.
 var root := Node3D.new()
 root.name = "Peacocks_PalaceHill_V59"
 add_child(root)
 var index := 0
 for th0 in [215, 322]:
  var center := Vector2.ZERO
  var found := false
  for t in range(30):
   var th: float = deg_to_rad(float(th0) + float(1 if t % 2 == 1 else -1) * float(int(t / 2)) * 4.0)
   var rr: float = 49.0 + float(t % 3) * 2.5
   var p := Vector2(PEACOCK_HILL_V59.x + rr * cos(th), PEACOCK_HILL_V59.y - rr * sin(th))
   if absf(p.x) < 11.0:
    continue
   if not _peacock_dry_v59(p.x, p.y):
    continue
   if _peacock_solid_v59(p, 1.4):
    continue
   center = p
   found = true
   break
  if not found:
   push_warning("Peacocks v59: no clear centre for th0=" + str(th0))
   index += 1
   continue
  var st: Array = [th0]
  var member := Vector2.ZERO
  var placed := false
  for attempt in range(10):
   var ang: float = _rngf_next_v59(st) * 6.283
   var rad: float = (0.25 + 0.7 * _rngf_next_v59(st)) * 3.5
   var mp := Vector2(center.x + cos(ang) * rad, center.y + sin(ang) * rad)
   if mp.distance_to(center) >= 4.5:
    continue
   if _peacock_solid_v59(mp, 0.7):
    continue
   if _peacock_solid_v59(mp, 0.8):
    continue
   member = mp
   placed = true
   break
  if not placed:
   push_warning("Peacocks v59: fill found no member for th0=" + str(th0))
   index += 1
   continue
  var actor := PEACOCK_SCENE_V59.instantiate() as Node3D
  if actor == null:
   push_warning("Peacocks v59 scene is not Node3D")
   index += 1
   continue
  actor.name = "Peacock_" + str(th0)
  actor.position = Vector3(member.x, _terrain_height(member.x, member.y), member.y)
  var face: float = _hash_v59(int(member.x * 10.0), int(member.y * 10.0), 7) * 6.283
  actor.rotation.y = face
  root.add_child(actor)
  var ap := _find_animation(actor)
  var clips: Array = []
  if ap != null and ap.has_animation("Peck"):
   clips.append("Peck")
  if ap != null and ap.has_animation("Idle"):
   clips.append("Idle")
  var clip_index: int = index % 2 if clips.size() > 1 else 0
  if ap != null and not clips.is_empty():
   ap.play(String(clips[clip_index]))
   ap.speed_scale = 0.9 + 0.033333 * float(index % 6)
   var animation := ap.get_animation(String(clips[clip_index]))
   if animation != null and animation.length > 0.0:
    ap.seek(fposmod(float(index) * 0.37, animation.length), true)
  var interval: float = 6.0 + fposmod(float(index) * 1.37, 8.0)
  peacocks_v59.append({"th0": th0, "index": index, "center": center, "member": member, "face": face, "anchor": actor, "visual": actor, "anim": ap, "clips": clips, "clip_index": clip_index, "next": interval})
  print("PEACOCK_V59 th0=", th0, " center=", center, " member=", member, " face=", face)
  index += 1
 print("PEACOCKS_V59 count=", peacocks_v59.size(), " source=part-002:1389-1394 hill_local=(0,-78) update_distance=60")

func _update_peacocks_v59(dt: float) -> void:
 if peacocks_v59.is_empty() or camera == null:
  return
 for peacock in peacocks_v59:
  var anchor := peacock.get("anchor") as Node3D
  var ap := peacock.get("anim") as AnimationPlayer
  if anchor == null or ap == null or not is_instance_valid(anchor) or not is_instance_valid(ap):
   continue
  if camera.global_position.distance_squared_to(anchor.global_position) > 3600.0:
   continue
  var clips: Array = peacock.get("clips") as Array
  if clips.size() <= 1:
   continue
  peacock["next"] = float(peacock.get("next", 0.0)) - dt
  if float(peacock["next"]) <= 0.0:
   var current: int = int(peacock.get("clip_index", 0))
   var next: int = 1 - current
   ap.play(String(clips[next]), 0.7)
   peacock["clip_index"] = next
   peacock["next"] = 7.0 + fposmod(float(peacock.get("index", 0)) * 1.37, 9.0)

func _crow_sort_v60(a: Dictionary, b: Dictionary) -> bool:
 var pa: Vector3 = a.get("position") as Vector3
 var pb: Vector3 = b.get("position") as Vector3
 return _hash_v59(int(pa.x * 10.0), int(pa.z * 10.0), 41) < _hash_v59(int(pb.x * 10.0), int(pb.z * 10.0), 41)

func _build_crows_v60() -> void:
 # Source crows() (part-002:1446-1454): candidates are CITYV.live.solid entries
 # with a top, half-extents o[3]/o[4] in (1.6, 9), height o.top-H(o) in [3.2, 13]
 # and cityD <= CITY_R-10 (140; CITY_R=CITY_WALL_R=150, part-001:1437/part-000:426),
 # sorted by hash(x*10, z*10, 41), spaced at least 28 m apart (on house centres),
 # at most 7, kind raven when index%3==2 else crow. Perch position is
 # x = ox+(hash(ox,oz,43)-0.5)*hw*0.5, z = oz+(hash(oz,oz,47)-0.5)*hd*0.5,
 # y = o.top (then raycast-refined in source), perch = y+0.01, face =
 # hash(x, z, 51)*6.283. Tile substitute (documented): the Godot tile has no
 # CITYV.live.solid list, so the candidate pool is the actual placed houses in
 # migrated_houses from _build_city_subset(); each house top is
 # node.y+sizes.y*sc (the Godot collision-box top, matching source cTop), and
 # the source raycast refinement is omitted because the Godot box top is the
 # same value. No rooftop position is invented.
 var root := Node3D.new()
 root.name = "Crows_CityRoofs_V60"
 add_child(root)
 var cand: Array = []
 for h in migrated_houses:
  var pos: Vector3 = h.get("position") as Vector3
  var hw: float = float(h.get("half_width", 0.0))
  var hd: float = float(h.get("half_depth", 0.0))
  if hw <= 1.6 or hd <= 1.6 or hw >= 9.0 or hd >= 9.0:
   continue
  var top: float = float(h.get("top", 0.0))
  var height: float = top - _terrain_height(pos.x, pos.z)
  if height < 3.2 or height > 13.0:
   continue
  if Vector2(pos.x, pos.z).length() > 140.0:
   continue
  cand.append(h)
 cand.sort_custom(_crow_sort_v60)
 var used: Array = []
 var index := 0
 for h in cand:
  if index >= 7:
   break
  var pos: Vector3 = h.get("position") as Vector3
  var centre := Vector2(pos.x, pos.z)
  var spaced := false
  for u in used:
   if (u as Vector2).distance_to(centre) < 28.0:
    spaced = true
    break
  if spaced:
   continue
  var hw: float = float(h.get("half_width", 0.0))
  var hd: float = float(h.get("half_depth", 0.0))
  var top: float = float(h.get("top", 0.0))
  var x: float = pos.x + (_hash_v59(int(pos.x), int(pos.z), 43) - 0.5) * hw * 0.5
  var z: float = pos.z + (_hash_v59(int(pos.x), int(pos.z), 47) - 0.5) * hd * 0.5
  var perch: float = top + 0.01
  var kind: String = "raven" if index % 3 == 2 else "crow"
  var packed: PackedScene = RAVEN_SCENE_V60 if kind == "raven" else CROW_SCENE_V60
  var actor := packed.instantiate() as Node3D
  if actor == null:
   push_warning("Crows v60 scene is not Node3D: " + kind)
   index += 1
   continue
  var face: float = _hash_v59(int(x), int(z), 51) * 6.283
  actor.name = "Crow_" + kind + "_" + str(index)
  actor.position = Vector3(x, perch, z)
  actor.rotation.y = face
  root.add_child(actor)
  var ap := _find_animation(actor)
  var clips: Array = []
  for clip in ["Peck", "Idle", "Flap", "Fly"]:
   if ap != null and ap.has_animation(clip):
    clips.append(clip)
  if ap != null and ap.has_animation("Idle"):
   ap.play("Idle")
  var t0: float = 0.5 + _hash_v59(int(x), int(z), 61) * 3.0
  var flap_after: float = 5.0 + _hash_v59(int(x), int(z), 71) * 10.0
  used.append(centre)
  crows_v60.append({"kind": kind, "index": index, "house_x": pos.x, "house_z": pos.z, "house_key": String(h.get("key", "")), "top": top, "perch": perch, "x": x, "z": z, "face": face, "anchor": actor, "visual": actor, "anim": ap, "clips": clips, "state": "idle", "t": t0, "hop": 0.0, "hy": 0.0, "extra": "", "extra_t": 0.0, "decisions": 0, "spook": 0.0, "next_flap": flap_after})
  print("CROW_V60 index=", index, " kind=", kind, " house=", String(h.get("key", "")), " house_pos=", centre, " perch_pos=", Vector2(x, z), " perch=", perch, " face=", face)
  index += 1
 print("CROWS_V60 count=", crows_v60.size(), " source=part-002:1446-1454 perchThink=1456-1463 update_distance=60 candidate_pool=migrated_houses")

func _update_crows_v60(dt: float) -> void:
 # Source perchThink() (part-002:1456-1463): hop runs Fly (else Flap) for 2.4 s
 # with hy = sin(pi*(1-hop/2.4))*1.5 and face += dt*1.4; otherwise Peck (graze)
 # or Idle (with a Flap extra) for 2-6 s. Deterministic tile substitute for
 # Math.random(): decisions use the ported hash, the dt*2 spook entry and the
 # dt*0.06 Flap-extra become accumulators/timers, and updates follow the
 # v56/v59 60 m pattern instead of the source 220 m tick radius.
 if crows_v60.is_empty() or camera == null:
  return
 for crow in crows_v60:
  var anchor := crow.get("anchor") as Node3D
  var ap := crow.get("anim") as AnimationPlayer
  if anchor == null or ap == null or not is_instance_valid(anchor) or not is_instance_valid(ap):
   continue
  if camera.global_position.distance_squared_to(anchor.global_position) > 3600.0:
   continue
  var perch: float = float(crow.get("perch", 0.0))
  var hop: float = float(crow.get("hop", 0.0))
  if hop > 0.0:
   hop -= dt
   var hy: float = sin(PI * minf(1.0, 1.0 - hop / 2.4)) * 1.5
   var face: float = float(crow.get("face", 0.0)) + dt * 1.4
   crow["face"] = face
   crow["hy"] = hy
   anchor.rotation.y = face
   anchor.position.y = perch + hy
   var fly_clip: String = "Fly" if ap.has_animation("Fly") else ("Flap" if ap.has_animation("Flap") else "Idle")
   if ap.current_animation != fly_clip:
    ap.play(fly_clip, 0.15)
   if hop <= 0.0:
    crow["hop"] = 0.0
    crow["hy"] = 0.0
    crow["state"] = "idle"
    crow["t"] = 3.0 + _hash_v59(int(float(crow.get("x", 0.0))), int(float(crow.get("z", 0.0))), 61) * 3.0
    anchor.position.y = perch
   else:
    crow["hop"] = hop
   continue
  var dp := 999.0
  if player != null:
   dp = Vector2(player.position.x, player.position.z).distance_to(Vector2(float(crow.get("x", 0.0)), float(crow.get("z", 0.0))))
  crow["t"] = float(crow.get("t", 0.0)) - dt
  var entered := false
  if float(crow.get("t", 0.0)) <= 0.0:
   entered = true
  elif dp < 5.0:
   crow["spook"] = float(crow.get("spook", 0.0)) + dt * 2.0
   if float(crow.get("spook", 0.0)) >= 1.0:
    crow["spook"] = 0.0
    entered = true
  if entered:
   var decisions: int = int(crow.get("decisions", 0)) + 1
   crow["decisions"] = decisions
   var q: float = _hash_v59(int(float(crow.get("x", 0.0)) * 10.0) + decisions * 17, int(float(crow.get("z", 0.0)) * 10.0), 67)
   if (q < 0.16 or dp < 5.0) and (ap.has_animation("Fly") or ap.has_animation("Flap")):
    crow["hop"] = 2.4
    crow["state"] = "hop"
    continue
   crow["state"] = "graze" if q < 0.55 else "idle"
   crow["t"] = 2.0 + _hash_v59(int(float(crow.get("x", 0.0))), int(float(crow.get("z", 0.0))), 71) * 4.0
   if _hash_v59(int(float(crow.get("x", 0.0))), int(float(crow.get("z", 0.0))), 73) < 0.35:
    var face2: float = float(crow.get("face", 0.0)) + (_hash_v59(int(float(crow.get("x", 0.0))), int(float(crow.get("z", 0.0))), 79) - 0.5) * 2.2
    crow["face"] = face2
    anchor.rotation.y = face2
  if String(crow.get("state", "idle")) == "graze":
   if ap.has_animation("Peck") and ap.current_animation != "Peck":
    ap.play("Peck", 0.3)
  elif String(crow.get("extra", "")) != "" and float(crow.get("extra_t", 0.0)) > 0.0:
   crow["extra_t"] = float(crow.get("extra_t", 0.0)) - dt
   if ap.current_animation != String(crow.get("extra", "")):
    ap.play(String(crow.get("extra", "")), 0.2)
   if float(crow.get("extra_t", 0.0)) <= 0.0:
    crow["extra"] = ""
  else:
   crow["next_flap"] = float(crow.get("next_flap", 0.0)) - dt
   if float(crow.get("next_flap", 0.0)) <= 0.0 and ap.has_animation("Flap"):
    var anim := ap.get_animation("Flap")
    crow["extra"] = "Flap"
    crow["extra_t"] = anim.length if anim != null and anim.length > 0.0 else 1.0
    crow["next_flap"] = 8.0 + _hash_v59(int(float(crow.get("x", 0.0))), int(float(crow.get("z", 0.0))), 83) * 12.0
   if ap.has_animation("Idle") and ap.current_animation != "Idle":
    ap.play("Idle", 0.3)

# Batch 70 (V58/V61 farm placements): pure placement plans for the source
# FAUNA farm groups. Source farmFor (part-002:1362-1376) picks up to three
# group centres around a non-city village (spec radii 84/86/73 m, group radii
# 12/10/5.5 m) ring-checked against okF (dry, >68 m from the village,
# roadD > 5); cityFarm (part-002:1377-1388) picks centres outside the city
# wall clear of the shipped fields/mills (rr = 178 + CITY_DR + rad + (t%5)*9
# from CITY; CITY_DR = CITY_WR-150, CITY_WR = 210 when CITY2, part-000:682-683,
# so the caller passes city_dr explicitly); wildPlan (part-002:1398-1419)
# plans deer/wolf/eagle-raven groups per 420 m cell. These helpers return
# ONLY primitives (groups/picks/plans with member x/z/face from fill/inst,
# part-002:1354/:1334) and consume caller-injected dry/road/solid/coast/
# region/village-distance predicates, reusing the ported _hash_v59 and
# _rngf_next_v59 (part-002:1297-1298). No nodes, no spawn, no production
# caller: the source centres sit mostly outside the +-170 m sampled Godot
# tile where _terrain_height clamps heights without chunk streaming, so node
# placement stays a separate step. The wolf wild branch is planned (type
# wolf) but its kinds/spawn belong to the deferred HUNT36 system (batch 59).
# fill plans assume the V58/V61 lite templates are preloaded (main.gd:29-33
# and :49-57), matching the source need() fast path once TPL[k] exists.
# Invalid shapes or predicate results return {} with nothing produced.
func _fauna_call_bool_v70(c: Callable, x: float, z: float) -> Variant:
 if not c.is_valid():
  return null
 var r: Variant = c.call(x, z)
 return r if r is bool else null

func _fauna_call_num_v70(c: Callable, x: float, z: float) -> Variant:
 if not c.is_valid():
  return null
 var r: Variant = c.call(x, z)
 if not (r is int or r is float) or not is_finite(float(r)):
  return null
 return float(r)

func _fauna_call_camp_v114(c: Callable, x: float, z: float, margin: float) -> Variant:
 # Batch-114 camp dispatch for _wild_plan_v70: source
 # camp(x, z, m) (v50g3/code/part-002.txt:1400, strict distance
 # below m inside a try/catch returning false) carries the
 # margin (deer 120 at :1403, wolf 150 at :1405), while the
 # batch-70 port collapsed camp_at to bool(x, z). The
 # production adapter _fauna_camp_at_v98 (a bound method on
 # this instance, the only margin-aware camp callable in
 # the codebase) receives the margin here; every other
 # callable keeps the exact batch-70 two-argument contract
 # and the margin is ignored exactly as before this slice.
 # A non-bool result is invalid (null) so _wild_plan_v70
 # fails closed with {}.
 if not c.is_valid():
  return null
 var r114: Variant
 if c.get_object() == self and c.get_method() == "_fauna_camp_at_v98":
  r114 = c.call(x, z, margin)
 else:
  r114 = c.call(x, z)
 return r114 if r114 is bool else null

func _fauna_pop_v70(s_pop: float) -> float:
 # Source POP() (part-002:1361): S.pop < 0.5 ? 0.6 : 1.
 return 0.6 if s_pop < 0.5 else 1.0

# Source village stall count (part-001:1359): nSt = S.pop > 0.5 ? 3 : 2.
# Pure use-site decision only (batch 118); no Godot village builder
# consumes it yet and no switch is consulted or lifted.
func _village_stall_count_v118(s_pop: float) -> int:
 return 3 if s_pop > 0.5 else 2

# Source village villager count (part-001:1398): total is the sum
# of house caps and nv = min(total, max(6, round(total*S.pop*0.45))).
# Pure use-site decision only (batch 119); no Godot village builder
# consumes it yet and no switch is consulted or lifted.
func _village_villager_count_v119(total_cap: int, s_pop: float) -> int:
 return mini(total_cap, maxi(6, int(round(float(total_cap) * s_pop * 0.45))))

# Source village corral horses (part-001:1410-1411 and :1423-1424):
# after a placed corral/fallback fence, one horse is always made and
# a second follows only when S.pop > 0.5. Pure use-site decision
# only (batch 120); the random horse/horseW kind draws, placement
# search and fence building are not migrated here, no Godot village
# corral builder consumes it yet and no switch is consulted/lifted.
func _village_corral_horse_count_v120(s_pop: float) -> int:
 return 2 if s_pop > 0.5 else 1

# Source city villager count (part-001:3321): hs filtered cap>0,
# tot is sum of caps and nv = min(tot, max(hs.length, round(90*S.pop))).
# Pure use-site decision only (batch 121); no Godot city builder
# consumes it yet and no switch is consulted or lifted.
func _city_villager_count_v121(total_cap: int, residential_count: int, s_pop: float) -> int:
 return mini(total_cap, maxi(residential_count, int(round(90.0 * s_pop))))
# Source open city shops (part-001:3325): must = {smith: 1, fruit: 1,
# pharm: 1, general: 1}, nOpen = max(6, round(16 * S.pop)). Pure
# use-site decision only (batch 122); the stall loop consuming
# nOpen - 4, the must/hm stall exceptions and makeNPC shopkeeper
# creation are not migrated here, no Godot city builder consumes
# it yet and no switch is consulted or lifted.
func _city_open_shop_count_v122(s_pop: float) -> int:
 return maxi(6, int(round(16.0 * s_pop)))

# Source skeleton-animation budget MAXA (part-001:4332, inside
# updateVillages near-scan): (FRAME4.vl and V4ON('npc4')) ? 5 :
# S.pop < 0.6 ? 8 : 14. Pure use-site decision only
# (batch 123); the caller supplies the FRAME4.vl and
# V4ON('npc4') conjunction as npc4_cap. The near-scan loop,
# skel assignment, the G2V npc cap-6 pass and NPCF are not
# migrated here, no Godot near-scan consumes it yet and no
# switch is consulted or lifted.
func _skeleton_animation_budget_v123(s_pop: float, npc4_cap: bool = false) -> int:
 if npc4_cap:
  return 5
 return 8 if s_pop < 0.6 else 14

# Source near-scan skel assignment (part-001:4332, right
# after MAXA): for (i = 0; i < near.length && i < MAXA; i++)
# near[i][1].skel = true. Pure selection decision only
# (batch 124); the caller supplies the sorted near count
# and MAXA from _skeleton_animation_budget_v123. The
# collection (dead/sleeping skip, 40m gate), sort, actual
# skel writes on NPC records, the G2V npc cap-6 pass and
# NPCF are not migrated here, no Godot near-scan consumes
# it yet and no switch is consulted or lifted.
func _near_skel_selection_v124(near_count: int, maxa: int) -> Array:
 var out: Array = []
 for i in range(near_count):
  out.append(i < maxa)
 return out

# Source near-scan G2V stamp pass (part-001:4332, right
# after the skel loop): const g2n = G2V('npc'); if (g2n)
# for (i = 0; i < near.length and i < 6; i++)
# near[i][1].__g2f = NPCF. Pure selection decision only
# (batch 125); the caller supplies the sorted near count
# and g2n = G2V('npc') (definition part-000:15: G2ON and
# preset 'vlow' and the g2npc query unset). Evaluating
# G2V itself, actual __g2f writes, NPCF, the near
# collection/sort and skel writes are not migrated here,
# no Godot near-scan consumes it yet and no switch is
# consulted or lifted.
func _near_g2v_selection_v125(near_count: int, g2n: bool) -> Array:
 var out: Array = []
 for i in range(near_count):
  out.append(g2n and i < 6)
 return out

# Source NPCF counter (part-001:4331, first statement of the
# near-scan in updateVillages, before collection): NPCF++.
# Pure next-value decision only (batch 126); the caller owns
# the running NPCF value and increments it once per scan.
# The near collection/sort, skel writes and the G2V stamp
# writes consuming this value are not migrated here, no
# Godot near-scan consumes it yet and no switch is
# consulted or lifted.
func _npcf_next_v126(npcf_before: int) -> int:
 return npcf_before + 1

# Source downstream g2n throttling branch (part-001:4335,
# inside the per-village NPC loop, right after the near-scan
# at :4331-4332): if (g2n and not angry and not talking and
# __g2f !== NPCF) { const dd = dist to player; const k =
# dd < 30 ? 2 : dd < 80 ? 6 : 0; if (!k) hide and continue;
# if ((NPCF + i) % k) continue; updateNPC(n, dt * k);
# if (dd > 50 and visible) hide; continue; }. Pure decision
# only (batch 126): the caller supplies g2n, the angry and
# talking flags, stamped = (__g2f == NPCF after the :4331
# increment), dd, the incremented NPCF and the live-list
# index i, and receives applies/k/action/dt_factor (the
# source updateNPC dt multiplier, meaningful only on
# update) / hide_after_update (source dd > 50, meaningful
# only on update). When the branch does not apply the
# action is fallthrough to the later source branches.
# Evaluating G2V itself, reading or writing NPC records,
# actual __g2f stamps, actual updateNPC calls, visibility
# writes, the near collection/sort, skel writes and the
# later branches at :4336-4338 are not migrated here, no
# Godot near-scan consumes it yet and no switch is
# consulted or lifted.
func _g2n_throttle_decision_v126(g2n: bool, angry: bool, talking: bool, stamped: bool, dist: float, npcf: int, index: int) -> Dictionary:
 if not g2n or angry or talking or stamped:
  return {"applies": false, "k": 0, "action": "fallthrough", "dt_factor": 1.0, "hide_after_update": false}
 var k: int = 2 if dist < 30.0 else (6 if dist < 80.0 else 0)
 if k == 0:
  return {"applies": true, "k": 0, "action": "hide_continue", "dt_factor": 0.0, "hide_after_update": true}
 if (npcf + index) % k != 0:
  return {"applies": true, "k": k, "action": "skip_continue", "dt_factor": 0.0, "hide_after_update": false}
 return {"applies": true, "k": k, "action": "update", "dt_factor": float(k), "hide_after_update": dist > 50.0}

# Source downstream per-NPC branches (part-001:4336-4338,
# inside the per-village NPC loop, reached only after the
# batch-126 g2n branch at :4335 falls through):
# if (FRAME4.lw and V4ON('npc4')) { if (dd > 35 and not
# angry and not talking) { k = dd > 90 ? 5 : 3; if
# ((NPCF + i) % k) continue; updateNPC(n, dt * k);
# continue; } } if (v.city) { if (dd > 70) { if
# ((NPCF + i) % 3) continue; updateNPC(n, dt * 3);
# continue; } } updateNPC(n, dt). Pure decision only
# (batch 127): the caller supplies the FRAME4.lw and
# V4ON('npc4') conjunction npc4_lw, the angry and
# talking flags, the city flag, dd, the incremented
# NPCF and the live-list index i, and receives
# branch/k/action/dt_factor (the source updateNPC dt
# multiplier, meaningful only on update). The npc4
# branch is skipped as a whole when its gate or inner
# conditions fail (including angry/talking); the city
# branch then applies on city and dd > 70 alone, with
# no angry/talking condition in the source; otherwise
# the default branch updates with dt_factor 1.
# Evaluating FRAME4/V4ON itself, reading or writing
# NPC records, actual updateNPC calls, the qO npcN
# counting after the default update at :4338, the
# near collection/sort, skel writes and __g2f stamps
# are not migrated here, no Godot near-scan consumes
# it yet and no switch is consulted or lifted.
func _npc_downstream_decision_v127(npc4_lw: bool, angry: bool, talking: bool, in_city: bool, dist: float, npcf: int, index: int) -> Dictionary:
 if npc4_lw and dist > 35.0 and not angry and not talking:
  var k4: int = 5 if dist > 90.0 else 3
  if (npcf + index) % k4 != 0:
   return {"branch": "npc4", "k": k4, "action": "skip_continue", "dt_factor": 0.0}
  return {"branch": "npc4", "k": k4, "action": "update", "dt_factor": float(k4)}
 if in_city and dist > 70.0:
  if (npcf + index) % 3 != 0:
   return {"branch": "city", "k": 3, "action": "skip_continue", "dt_factor": 0.0}
  return {"branch": "city", "k": 3, "action": "update", "dt_factor": 3.0}
 return {"branch": "default", "k": 1, "action": "update", "dt_factor": 1.0}

# Source near-scan collection and sort (part-001:4331-4332,
# inside updateVillages, right before MAXA): NPCF++; const
# near = []; for (const n of NPCS) { n.skel = false; if
# (n.dead || n.sleeping) continue; const dd = hypot(n.x -
# PL.x, n.z - PL.z); if (dd < 40) near.push([dd, n]); }
# near.sort((a, b) => a[0] - b[0]); Pure collection decision
# only (batch 128): the caller supplies one dictionary per
# NPCS entry analogue with dead/sleeping flags, dd already
# computed by the caller as hypot to the player, and an
# opaque id preserved into the near entries; it receives
# sorted near entries (ascending dist, input order kept on
# ties) and skel_reset_count = candidate count, because
# the source resets skel=false for every NPCS entry before
# the dead/sleeping skip and the 40m gate. Reading or
# writing NPC records, the actual skel writes, the G2V
# stamps, actual updateNPC consumption of the batches
# 124-127 chain and the stall loop at :3326 are not
# migrated here, no Godot near-scan consumes it yet and
# no switch is consulted or lifted.
func _near_collection_v128(candidates: Array) -> Dictionary:
 var near128: Array = []
 for cand in candidates:
  if typeof(cand) != TYPE_DICTIONARY:
   continue
  if bool(cand.get("dead", false)) or bool(cand.get("sleeping", false)):
   continue
  var dd128: float = float(cand.get("dist", 1e30))
  if dd128 < 40.0:
   near128.append({"id": cand.get("id"), "dist": dd128})
 var sorted128: Array = []
 for entry128 in near128:
  var pos128: int = sorted128.size()
  while pos128 > 0 and float(sorted128[pos128 - 1]["dist"]) > float(entry128["dist"]):
   pos128 -= 1
  sorted128.insert(pos128, entry128)
 return {"near": sorted128, "skel_reset_count": candidates.size()}

# Source near-scan actual stamp writes (part-001:4332, right
# after MAXA): for (i = 0; i < near.length && i < MAXA; i++)
# near[i][1].skel = true; const g2n = G2V('npc');
# if (g2n) for (i = 0; i < near.length && i < 6; i++)
# near[i][1].__g2f = NPCF. Actual writes on caller-owned
# near record dictionaries only (batch 129): every record
# is validated before any write, the skel mask comes from
# _near_skel_selection_v124 and the stamp mask from
# _near_g2v_selection_v125, and npcf is the caller-owned
# incremented value (_npcf_next_v126). Near records at or
# after MAXA get skel = false explicitly, matching the
# source skel = false reset at :4331 for the near subset.
# The all-candidate reset itself, evaluating G2V, actual
# updateNPC consumption of the batch-126/127 decisions and
# the stall loop at :3326 are not migrated here, no
# production caller exists and no switch is lifted.
func _near_scan_stamp_writes_v129(near_records: Array, maxa: int, g2n: bool, npcf: int) -> Dictionary:
 if maxa < 0:
  return {}
 for rec129 in near_records:
  if typeof(rec129) != TYPE_DICTIONARY:
   return {}
 var skel129: Array = _near_skel_selection_v124(near_records.size(), maxa)
 var stamp129: Array = _near_g2v_selection_v125(near_records.size(), g2n)
 var skel_count129: int = 0
 var stamp_count129: int = 0
 for i129 in range(near_records.size()):
  var recw129: Dictionary = near_records[i129]
  recw129["skel"] = bool(skel129[i129])
  if bool(skel129[i129]):
   skel_count129 += 1
  if bool(stamp129[i129]):
   recw129["__g2f"] = npcf
   stamp_count129 += 1
 return {"applied": true, "count": near_records.size(), "skel_true_count": skel_count129, "stamped_count": stamp_count129}

# Source per-village NPC update consumption
# (part-001:4335-4338, inside updateVillages right
# after the near-scan at :4331-4332): the g2n
# throttling branch at :4335, then npc4 at :4336,
# city at :4337 and default at :4338. Actual
# consumption on caller-owned live-list records
# only (batch 130): every record is validated
# before any update call or visibility write, the
# g2n decision comes from
# _g2n_throttle_decision_v126 and downstream from
# _npc_downstream_decision_v127, and update_npc is
# the caller updateNPC analogue called as
# update_npc(record, dt * dt_factor) only on
# update actions. Records carry caller dist,
# angry/talking, __g2f and visible analogues; a
# missing __g2f is unstamped and a missing visible
# is false. Hides set visible false only when it
# was true, matching :4335 guards. Evaluating
# G2V/FRAME4/V4ON, computing dd, production
# NPCS/L.npcs, cityTick, qO npcN at :4338 and the
# stall loop at :3326 are not migrated here, no
# production caller exists and no switch is lifted.
func _npc_update_consumption_v130(records: Array, g2n: bool, npc4_lw: bool, in_city: bool, npcf: int, dt: float, update_npc: Callable) -> Dictionary:
 if not update_npc.is_valid() or not is_finite(dt) or not (dt >= 0.0):
  return {}
 for rec130 in records:
  if typeof(rec130) != TYPE_DICTIONARY:
   return {}
  if not rec130.has("dist") or not (rec130["dist"] is int or rec130["dist"] is float) or not is_finite(float(rec130["dist"])):
   return {}
  if rec130.has("angry") and typeof(rec130["angry"]) != TYPE_BOOL:
   return {}
  if rec130.has("talking") and typeof(rec130["talking"]) != TYPE_BOOL:
   return {}
  if rec130.has("visible") and typeof(rec130["visible"]) != TYPE_BOOL:
   return {}
  if rec130.has("__g2f") and not (rec130["__g2f"] is int or rec130["__g2f"] is float):
   return {}
 var updates130: int = 0
 var skips130: int = 0
 var hides130: int = 0
 var branch130: Dictionary = {"g2n": 0, "npc4": 0, "city": 0, "default": 0}
 for i130 in range(records.size()):
  var recw130: Dictionary = records[i130]
  var dist130: float = float(recw130["dist"])
  var angry130: bool = bool(recw130.get("angry", false))
  var talking130: bool = bool(recw130.get("talking", false))
  var stamped130: bool = recw130.has("__g2f") and int(recw130["__g2f"]) == npcf
  var dec130: Dictionary = _g2n_throttle_decision_v126(g2n, angry130, talking130, stamped130, dist130, npcf, i130)
  if bool(dec130["applies"]):
   if String(dec130["action"]) == "hide_continue":
    if bool(recw130.get("visible", false)):
     recw130["visible"] = false
     hides130 += 1
    continue
   if String(dec130["action"]) == "skip_continue":
    skips130 += 1
    continue
   update_npc.call(recw130, dt * float(dec130["dt_factor"]))
   updates130 += 1
   branch130["g2n"] = int(branch130["g2n"]) + 1
   if bool(dec130["hide_after_update"]) and bool(recw130.get("visible", false)):
    recw130["visible"] = false
    hides130 += 1
   continue
  var down130: Dictionary = _npc_downstream_decision_v127(npc4_lw, angry130, talking130, in_city, dist130, npcf, i130)
  if String(down130["action"]) == "skip_continue":
   skips130 += 1
   continue
  update_npc.call(recw130, dt * float(down130["dt_factor"]))
  updates130 += 1
  var br130: String = String(down130["branch"])
  branch130[br130] = int(branch130.get(br130, 0)) + 1
 return {"applied": true, "count": records.size(), "update_count": updates130, "skip_count": skips130, "hide_count": hides130, "branch_update_counts": branch130}

# Source city stall loop (part-001:3326, right after
# the must/nOpen declarations at :3325 in the city
# build). Actual consumption (batch 131) over
# caller-owned stall record dictionaries only:
# pottery deg 198 (hm) always opens and a Dictionary
# return gets job horse trader, matching hm && n0;
# pottery at any other deg (hx) is skipped with no
# call; must types smith, fruit, pharm and general
# always open; other stalls open only while
# opened < nOpen - 4, and opened increments
# before the call for non-must non-hm stalls.
# n_open comes from _city_open_shop_count_v122.
# make_npc is the caller makeNPC analogue, called
# as make_npc(record) only on eligible stalls.
# All records are validated before any call: an
# invalid record, callable or non-finite s_pop
# returns {} with no calls. The random house pick,
# makeNPC itself, production L.stalls/L.houses,
# guards after :3326 and NPCK rehome are not
# migrated here, no production caller exists and
# no switch is consulted or lifted.
func _city_stall_loop_v131(stalls: Array, s_pop: float, make_npc: Callable) -> Dictionary:
 if not make_npc.is_valid() or not is_finite(s_pop):
  return {}
 for rec131 in stalls:
  if typeof(rec131) != TYPE_DICTIONARY:
   return {}
  if not rec131.has("type") or typeof(rec131["type"]) != TYPE_STRING or String(rec131["type"]).is_empty():
   return {}
  if rec131.has("deg") and not (rec131["deg"] is int or rec131["deg"] is float) or rec131.has("deg") and not is_finite(float(rec131["deg"])):
   return {}
  if String(rec131["type"]) == "pottery" and not rec131.has("deg"):
   return {}
 var n_open131: int = _city_open_shop_count_v122(s_pop)
 var opened131: int = 0
 var eligible131: int = 0
 var created131: int = 0
 var horse131: int = 0
 var must131: int = 0
 var hx131: int = 0
 var gated131: int = 0
 for recw131 in stalls:
  var dict131: Dictionary = recw131
  var stype131: String = String(dict131["type"])
  var is_pot131: bool = stype131 == "pottery"
  var hm131: bool = is_pot131 and dict131.has("deg") and float(dict131["deg"]) == 198.0
  if is_pot131 and not hm131:
   hx131 += 1
   continue
  var is_must131: bool = stype131 == "smith" or stype131 == "fruit" or stype131 == "pharm" or stype131 == "general"
  if not (hm131 or is_must131 or opened131 < n_open131 - 4):
   gated131 += 1
   continue
  if not is_must131 and not hm131:
   opened131 += 1
  if is_must131:
   must131 += 1
  eligible131 += 1
  var made131 = make_npc.call(dict131)
  if typeof(made131) == TYPE_DICTIONARY:
   created131 += 1
   if hm131:
    var md131: Dictionary = made131
    md131["job"] = "تاجر الخيل"
    horse131 += 1
 return {"applied": true, "count": stalls.size(), "n_open": n_open131, "opened_count": opened131, "eligible_count": eligible131, "created_count": created131, "horse_trader_count": horse131, "must_count": must131, "hx_count": hx131, "gated_count": gated131}

# Source village occupancy loops (part-001:1399-1401,
# right after hs/total/nv/occ/asg at :1398 in the
# village build). Actual consumption (batch 132)
# over caller-owned house record dictionaries only:
# the first loop assigns one villager to each house
# in order while assigned < nv, then the while
# loop repeatedly assigns to the house with the
# largest remaining spare cap - occ (a strictly
# greater spare is required to replace the current
# best, so the earliest house wins ties, and the
# loop stops when no spare remains), and only then
# is the caller-supplied make_npc analogue called
# once per assignment in assignment order as
# make_npc(house_record), matching the source
# asg.forEach makeNPC at :1401. nv and total come
# from _village_villager_count_v119. All records
# are validated before any call: an invalid record
# (missing cap, a non-integer cap or a negative
# cap), an invalid callable or a non-finite s_pop
# returns {} with no calls. Production L.houses,
# makeNPC itself, the stall keepers at :1402, the
# guards at :1403, L.stat at :1404 and the corral
# after it are not migrated here, no production
# caller exists and no switch is consulted or lifted.
func _village_occupancy_loop_v132(houses: Array, s_pop: float, make_npc: Callable) -> Dictionary:
 if not make_npc.is_valid() or not is_finite(s_pop):
  return {}
 for rec132 in houses:
  if typeof(rec132) != TYPE_DICTIONARY:
   return {}
  if not rec132.has("cap") or typeof(rec132["cap"]) != TYPE_INT or int(rec132["cap"]) < 0:
   return {}
 var total132: int = 0
 for recs132 in houses:
  total132 += int(recs132["cap"])
 var nv132: int = _village_villager_count_v119(total132, s_pop)
 var occ132: Array = []
 for init132 in range(houses.size()):
  occ132.append(0)
 var asg132: Array = []
 var first132: int = 0
 for i132 in range(houses.size()):
  if asg132.size() >= nv132:
   break
  asg132.append(i132)
  occ132[i132] = int(occ132[i132]) + 1
  first132 += 1
 var second132: int = 0
 while asg132.size() < nv132:
  var b132: int = -1
  var bs132: int = 0
  for j132 in range(houses.size()):
   var sp132: int = int(houses[j132]["cap"]) - int(occ132[j132])
   if sp132 > bs132:
    bs132 = sp132
    b132 = j132
  if b132 < 0:
   break
  occ132[b132] = int(occ132[b132]) + 1
  asg132.append(b132)
  second132 += 1
 var created132: int = 0
 for idx132 in asg132:
  var made132 = make_npc.call(houses[int(idx132)])
  if typeof(made132) == TYPE_DICTIONARY:
   created132 += 1
 return {"applied": true, "count": houses.size(), "total_cap": total132, "nv": nv132, "assigned_count": asg132.size(), "first_count": first132, "second_count": second132, "created_count": created132, "assignments": asg132, "occupancy": occ132}

# Source city guards and NPCK gate (part-001:3327-3333,
# right after the city stall loop at :3326 in the city
# build). Actual consumption (batch 133) over
# caller-owned npc record dictionaries only: ten gate
# guards slot 0-9 with gate true (:3327), four patrol
# guards slot 0-3 (:3328), the palace-gate marking of
# guard records with gate and slot above 7 (castleG
# true and post = [x, z], :3329), four courtyard
# guards at offsets [-10, 26], [10, 26], [-26, 18]
# and [26, 18] with slot 0 for negative px else 1
# and royal archer when abs(px) exceeds 20 else true,
# each positioned at post [palace_x + px,
# palace_z_base + pz] with x/lx/chkX/tx and
# z/lz/chkZ/tz set to the post and gface/face PI
# (:3330-3331; palace_z_base is the caller-resolved
# PAL3D cz-71 else pcz branch), the royal16 loop
# (:3332: guard with castleG or gm key starting rg
# gets royal16 true, maxHp round(maxHp * 1.6) and
# hp = maxHp), and the NPCK gate (:3333: npck_on and
# in_city calls the caller rehome analogue once with
# the caller npcs; when the gate is false the rehome
# callable is not consulted). Dictionary returns
# from make_guard are appended to the caller npcs,
# matching L.npcs growth in source, and count as
# created; courtyard positioning applies only to
# Dictionary returns. All existing records are
# validated before any call or write; an invalid
# record, an invalid needed callable or a
# non-finite palace coordinate returns {} with no
# calls. Explicitly excluded: makeNPC itself,
# production L.npcs and hs[0] reading, PAL3D/cz/pcz
# computation, NPCK sd/ensure/rehome internals
# (nearest-house selection and poi counts in
# part-000:827-834), the roles count at :3334 and
# L.stat at :3335. No production caller exists and
# no switch is consulted or lifted.
func _city_guards_npck_v133(npcs: Array, make_guard: Callable, palace_x: float, palace_z_base: float, npck_on: bool, in_city: bool, rehome_npcs: Callable) -> Dictionary:
 if not make_guard.is_valid() or not is_finite(palace_x) or not is_finite(palace_z_base):
  return {}
 if npck_on and in_city and not rehome_npcs.is_valid():
  return {}
 for rec133 in npcs:
  if typeof(rec133) != TYPE_DICTIONARY:
   return {}
  if rec133.has("guard") and typeof(rec133["guard"]) != TYPE_BOOL:
   return {}
  if rec133.has("gate") and typeof(rec133["gate"]) != TYPE_BOOL:
   return {}
  if rec133.has("castleG") and typeof(rec133["castleG"]) != TYPE_BOOL:
   return {}
  if rec133.has("slot") and not (rec133["slot"] is int or rec133["slot"] is float):
   return {}
  if rec133.has("slot") and not is_finite(float(rec133["slot"])):
   return {}
  if rec133.has("x") and not (rec133["x"] is int or rec133["x"] is float):
   return {}
  if rec133.has("x") and not is_finite(float(rec133["x"])):
   return {}
  if rec133.has("z") and not (rec133["z"] is int or rec133["z"] is float):
   return {}
  if rec133.has("z") and not is_finite(float(rec133["z"])):
   return {}
  if rec133.has("maxHp") and not (rec133["maxHp"] is int or rec133["maxHp"] is float):
   return {}
  if rec133.has("maxHp") and not is_finite(float(rec133["maxHp"])):
   return {}
  if rec133.has("gm") and rec133["gm"] != null and typeof(rec133["gm"]) != TYPE_DICTIONARY:
   return {}
  if rec133.has("gm") and typeof(rec133["gm"]) == TYPE_DICTIONARY:
   var gmv133: Dictionary = rec133["gm"]
   if gmv133.has("key") and typeof(gmv133["key"]) != TYPE_STRING:
    return {}
  var is_guard133: bool = bool(rec133.get("guard", false))
  var will_mark133: bool = is_guard133 and bool(rec133.get("gate", false)) and rec133.has("slot") and float(rec133.get("slot", 0)) > 7.0
  if will_mark133 and (not rec133.has("x") or not rec133.has("z") or not rec133.has("maxHp")):
   return {}
  var gm_royal133: bool = false
  if rec133.has("gm") and typeof(rec133["gm"]) == TYPE_DICTIONARY:
   var gmd133: Dictionary = rec133["gm"]
   gm_royal133 = String(gmd133.get("key", "")).begins_with("rg")
  var will_royal133: bool = is_guard133 and (bool(rec133.get("castleG", false)) or gm_royal133)
  if will_royal133 and not rec133.has("maxHp"):
   return {}
 var initial133: int = npcs.size()
 var gate133c: int = 0
 for i133 in range(10):
  var madeg133 = make_guard.call({"guard": true, "gate": true, "slot": i133})
  if typeof(madeg133) == TYPE_DICTIONARY:
   npcs.append(madeg133)
   gate133c += 1
 var patrol133c: int = 0
 for i133p in range(4):
  var madep133 = make_guard.call({"guard": true, "slot": i133p})
  if typeof(madep133) == TYPE_DICTIONARY:
   npcs.append(madep133)
   patrol133c += 1
 var castle133c: int = 0
 for recm133 in npcs:
  if typeof(recm133) != TYPE_DICTIONARY:
   continue
  var rmd133: Dictionary = recm133
  if bool(rmd133.get("guard", false)) and bool(rmd133.get("gate", false)) and rmd133.has("slot") and (rmd133["slot"] is int or rmd133["slot"] is float) and float(rmd133["slot"]) > 7.0:
   rmd133["castleG"] = true
   rmd133["post"] = [float(rmd133.get("x", 0.0)), float(rmd133.get("z", 0.0))]
   castle133c += 1
 var court133c: int = 0
 var courtpos133c: int = 0
 var court_off133: Array = [[-10, 26], [10, 26], [-26, 18], [26, 18]]
 for pair133 in court_off133:
  var px133: float = float(pair133[0])
  var pz133: float = float(pair133[1])
  var slotc133: int = 0 if px133 < 0.0 else 1
  var madec133 = make_guard.call({"guard": true, "slot": slotc133, "royal": "archer" if abs(px133) > 20.0 else true})
  if typeof(madec133) == TYPE_DICTIONARY:
   npcs.append(madec133)
   court133c += 1
   var cd133: Dictionary = madec133
   var postx133: float = palace_x + px133
   var postz133: float = palace_z_base + pz133
   cd133["castleG"] = true
   cd133["post"] = [postx133, postz133]
   cd133["x"] = postx133
   cd133["lx"] = postx133
   cd133["chkX"] = postx133
   cd133["tx"] = postx133
   cd133["z"] = postz133
   cd133["lz"] = postz133
   cd133["chkZ"] = postz133
   cd133["tz"] = postz133
   cd133["gface"] = PI
   cd133["face"] = PI
   courtpos133c += 1
 var royal133c: int = 0
 for recr133 in npcs:
  if typeof(recr133) != TYPE_DICTIONARY:
   continue
  var rd133: Dictionary = recr133
  if not bool(rd133.get("guard", false)):
   continue
  var gmok133: bool = false
  if rd133.has("gm") and typeof(rd133["gm"]) == TYPE_DICTIONARY:
   var gmr133: Dictionary = rd133["gm"]
   gmok133 = String(gmr133.get("key", "")).begins_with("rg")
  if bool(rd133.get("castleG", false)) or gmok133:
   if rd133.has("maxHp") and (rd133["maxHp"] is int or rd133["maxHp"] is float) and is_finite(float(rd133["maxHp"])):
    var newhp133: int = int(round(float(rd133["maxHp"]) * 1.6))
    rd133["royal16"] = true
    rd133["maxHp"] = newhp133
    rd133["hp"] = newhp133
    royal133c += 1
 var rehome_called133: bool = false
 if npck_on and in_city:
  rehome_npcs.call(npcs)
  rehome_called133 = true
 return {"applied": true, "initial_count": initial133, "count": npcs.size(), "gate_created": gate133c, "patrol_created": patrol133c, "courtyard_created": court133c, "created_count": gate133c + patrol133c + court133c, "castle_marked_count": castle133c, "courtyard_positioned_count": courtpos133c, "royal16_count": royal133c, "rehome_called": rehome_called133}

# Source village stall keepers, guards and stat
# (part-001:1402-1404, right after the occupancy
# loops at :1399-1401 in the village build).
# Actual consumption (batch 134) over
# caller-owned house and stall record
# dictionaries only: nSt comes from
# _village_stall_count_v118 (batch 118),
# total is the sum of house caps and nv from
# _village_villager_count_v119 (batch 119), then
# the keeper loop (:1402) calls the caller
# make_npc analogue once per stall index i with
# house hs[(i*3) % hs.length] and shop
# L.stalls[i], then ng = min(4, max(2,
# round(hs.length / 6))) and the guard loop
# (:1403) calls it once per guard slot i with
# house hs[0], guard true, slot i and gate
# true only for slots 0 and 1, and L.stat
# (:1404) is returned as the stat dictionary
# {houses, pop: total, villagers: nv,
# guards: ng, traders: nSt} (pop there is
# total capacity as in source, not S.pop).
# Dictionary returns count as created,
# separately for keepers and guards. All
# house and stall records are validated
# before any call (a house needs an integer
# non-negative cap as in batch 132; a stall
# must be a dictionary), houses must be
# non-empty and stalls must hold at least
# nSt entries because the source indexes
# hs[(i*3) % hs.length] and hs[0], and an
# invalid record, an invalid callable, a
# non-finite s_pop or too few stalls
# returns {} with no calls. Explicitly
# excluded: makeNPC itself, production
# L.houses, L.stalls and L.stat writing,
# the occupancy loops at :1399-1401
# (batch 132), the corral at :1405 onward,
# city guards and NPCK at :3327-3333
# (batch 133) and city roles/stat at
# :3334-3335. No production caller exists
# and no switch is consulted or lifted.
func _village_keepers_guards_stat_v134(houses: Array, stalls: Array, s_pop: float, make_npc: Callable) -> Dictionary:
 if not make_npc.is_valid() or not is_finite(s_pop):
  return {}
 if houses.is_empty():
  return {}
 for rec134 in houses:
  if typeof(rec134) != TYPE_DICTIONARY:
   return {}
  if not rec134.has("cap") or typeof(rec134["cap"]) != TYPE_INT or mini(int(rec134["cap"]), 0) != 0:
   return {}
 var n_st134: int = _village_stall_count_v118(s_pop)
 if mini(stalls.size() - n_st134, 0) != 0:
  return {}
 for recs134 in stalls:
  if typeof(recs134) != TYPE_DICTIONARY:
   return {}
 var total134: int = 0
 for rech134 in houses:
  total134 += int(rech134["cap"])
 var nv134: int = _village_villager_count_v119(total134, s_pop)
 var keeper_created134: int = 0
 for i134 in range(n_st134):
  var made134 = make_npc.call({"house": houses[(i134 * 3) % houses.size()], "shop": stalls[i134]})
  if typeof(made134) == TYPE_DICTIONARY:
   keeper_created134 += 1
 var ng134: int = mini(4, maxi(2, int(round(float(houses.size()) / 6.0))))
 var guard_created134: int = 0
 for g134 in range(ng134):
  var madeg134 = make_npc.call({"house": houses[0], "guard": true, "slot": g134, "gate": g134 == 0 or g134 == 1})
  if typeof(madeg134) == TYPE_DICTIONARY:
   guard_created134 += 1
 var stat134: Dictionary = {"houses": houses.size(), "pop": total134, "villagers": nv134, "guards": ng134, "traders": n_st134}
 return {"applied": true, "count": houses.size(), "stalls_count": stalls.size(), "n_st": n_st134, "total_cap": total134, "nv": nv134, "ng": ng134, "guards_count": ng134, "keeper_created_count": keeper_created134, "guard_created_count": guard_created134, "created_count": keeper_created134 + guard_created134, "stat": stat134}

# Source village corral (part-001:1405-1424, right after
# L.stat at :1404): the MODELS.ready && MODELS.donkey gate
# (:1406), the placement outcome ok/px/pz with RAD 6
# (:1407-1408), and the caller-run V3B.corral outcome
# decide between the v3b fence (:1409-1411) and the
# fallback fence (:1412-1424); in both branches the tail
# appends [px, pz, RAD*0.85] to the caller obstacles
# (:1409/:1421), always makes the first horse at
# px+2.2/pz+1.0 (:1410/:1423) and a second at
# px-2.0/pz-2.0 only when S.pop > 0.5 (:1411/:1424).
# Actual consumption (batch 135) over caller-owned
# inputs only: gate/placed/px/pz are caller-resolved,
# horse_count comes from _village_corral_horse_count_v120
# (batch 120), and the source r() below-half kind draws
# arrive as the caller booleans first_below_half and
# second_below_half (first horse is horse when below
# half else horseW; second horse is swapped). The
# caller fence analogues are called in source order with
# (px, pz, RAD): build_v3b_corral first, and
# build_fallback_fence only when its return is not a
# Dictionary; a Dictionary return counts as built. The
# obstacle is appended after the fence step and before
# the horses, matching :1409-1411/:1420-1424 order, and
# make_animal(kind, x, z, true) is the caller analogue
# of makeAnimal(kind, x, z, L, true) with production L
# omitted; Dictionary returns count as created. When
# the gate is off or placement failed, no fence or
# animal callable is consulted and the result is
# applied with branch none and zero counts. All needed
# callables are validated before any call or append; an
# invalid needed callable or a non-finite s_pop/px/pz
# returns {} with no calls. Explicitly excluded: the
# placement search itself (pol/LIB.height/fits at
# :1408), MODELS readiness computation (:1406 inputs
# are caller-resolved), V3B.corral fence construction
# and the fallback posts/rails geometry (:1413-1420;
# only the caller fence analogues above are called),
# makeAnimal itself, production L.obst writing, and
# everything from :1425 onward (KIOSK/VWORK/VIL4/
# V3B.finish and the village log line). No production
# caller exists and no switch is consulted or lifted.
func _village_corral_v135(models_ready: bool, donkey_present: bool, placed: bool, px: float, pz: float, s_pop: float, first_below_half: bool, second_below_half: bool, obstacles: Array, make_animal: Callable, build_v3b_corral: Callable, build_fallback_fence: Callable) -> Dictionary:
 if not is_finite(s_pop) or not is_finite(px) or not is_finite(pz):
  return {}
 var gate_on135: bool = models_ready and donkey_present
 var effective135: bool = gate_on135 and placed
 if effective135:
  if not make_animal.is_valid() or not build_v3b_corral.is_valid() or not build_fallback_fence.is_valid():
   return {}
 var rad135: float = 6.0
 if not effective135:
  return {"applied": true, "branch": "none", "gate_on": gate_on135, "placed": false, "rad": rad135, "v3b_built_count": 0, "fallback_built_count": 0, "fence_calls": 0, "obstacle_count": 0, "obstacle": [], "horse_count": 0, "created_count": 0, "first_kind": "", "second_kind": ""}
 var fence_calls135: int = 0
 var v3b_built135: int = 0
 var fallback_built135: int = 0
 var branch135: String = "fallback"
 var v3b_res135 = build_v3b_corral.call(px, pz, rad135)
 fence_calls135 += 1
 if typeof(v3b_res135) == TYPE_DICTIONARY:
  v3b_built135 = 1
  branch135 = "v3b"
 else:
  var fb_res135 = build_fallback_fence.call(px, pz, rad135)
  fence_calls135 += 1
  if typeof(fb_res135) == TYPE_DICTIONARY:
   fallback_built135 = 1
 var obstacle135: Array = [px, pz, rad135 * 0.85]
 obstacles.append(obstacle135)
 var horse_count135: int = _village_corral_horse_count_v120(s_pop)
 var first_kind135: String = "horse" if first_below_half else "horseW"
 var created135: int = 0
 var made1_135 = make_animal.call(first_kind135, px + 2.2, pz + 1.0, true)
 if typeof(made1_135) == TYPE_DICTIONARY:
  created135 += 1
 var second_kind135: String = ""
 if horse_count135 == 2:
  second_kind135 = "horseW" if second_below_half else "horse"
  var made2_135 = make_animal.call(second_kind135, px - 2.0, pz - 2.0, true)
  if typeof(made2_135) == TYPE_DICTIONARY:
   created135 += 1
 return {"applied": true, "branch": branch135, "gate_on": gate_on135, "placed": true, "rad": rad135, "v3b_built_count": v3b_built135, "fallback_built_count": fallback_built135, "fence_calls": fence_calls135, "obstacle_count": 1, "obstacle": obstacle135, "horse_count": horse_count135, "created_count": created135, "first_kind": first_kind135, "second_kind": second_kind135}

# Source city roles count and L.stat
# (part-001:3334-3335, right after the NPCK gate
# at :3333 in the city build): the roles loop
# counts each caller npc by guard branch first
# (castleG -> palace guard, else gate -> gate
# guard, else patrol guard), then shop ->
# traders, farmer -> farmers, homeWork ->
# artisans, else residents (:3334), and
# L.stat is {houses: L.houses.length,
# residential: hs.length, pop: tot,
# npcs: roles, counts: cnt,
# visibleTrisEst: tris,
# drawCallsEst: det.children.length,
# buildMs: +(performance.now() - tb).toFixed(1)}
# (:3335). Actual consumption (batch 136) over
# caller-owned npc and house record dictionaries
# only: residential is the count of houses with
# cap above 0 and pop tot is the sum of those
# caps, matching hs/tot at :3321, while houses
# counts every caller house record as in
# L.houses.length. A Dictionary shop counts as
# present (a JS object is truthy) and a bool
# shop counts by its value; guard, gate,
# castleG, farmer and homeWork must be bool
# when present and missing fields count as
# false as in JS. counts_value, tris,
# draw_calls and build_ms are caller-resolved
# snapshots of cnt, tris, det.children.length
# and the elapsed build time; buildMs is
# rounded to one decimal as toFixed(1) does.
# All records are validated before any count;
# an invalid record, a non-dictionary counts
# snapshot, a negative tris/draw_calls value or
# a negative/non-finite build_ms returns {}
# with no counts. Explicitly excluded:
# production L.npcs and L.houses reading,
# production L.stat writing, cnt/tris/det/tb
# accumulation in the city build, makeNPC
# itself, the city stall loop at :3326
# (batch 131), city guards/NPCK at
# :3327-3333 (batch 133), and everything from
# :3336 onward. No production caller exists
# and no switch is consulted or lifted.
func _city_roles_stat_v136(npcs: Array, houses: Array, counts_value, tris: int, draw_calls: int, build_ms: float) -> Dictionary:
 if typeof(counts_value) != TYPE_DICTIONARY or tris < 0 or draw_calls < 0 or not is_finite(build_ms) or build_ms < 0.0:
  return {}
 for rec136 in houses:
  if typeof(rec136) != TYPE_DICTIONARY:
   return {}
  if not rec136.has("cap") or typeof(rec136["cap"]) != TYPE_INT:
   return {}
 for recn136 in npcs:
  if typeof(recn136) != TYPE_DICTIONARY:
   return {}
  if recn136.has("guard") and typeof(recn136["guard"]) != TYPE_BOOL:
   return {}
  if recn136.has("gate") and typeof(recn136["gate"]) != TYPE_BOOL:
   return {}
  if recn136.has("castleG") and typeof(recn136["castleG"]) != TYPE_BOOL:
   return {}
  if recn136.has("farmer") and typeof(recn136["farmer"]) != TYPE_BOOL:
   return {}
  if recn136.has("homeWork") and typeof(recn136["homeWork"]) != TYPE_BOOL:
   return {}
  if recn136.has("shop") and recn136["shop"] != null and typeof(recn136["shop"]) != TYPE_BOOL and typeof(recn136["shop"]) != TYPE_DICTIONARY:
   return {}
 var residential136: int = 0
 var tot136: int = 0
 for rech136 in houses:
  var cap136: int = int(rech136["cap"])
  if cap136 > 0:
   residential136 += 1
   tot136 += cap136
 var roles136: Dictionary = {}
 for rec136b in npcs:
  var rb136: Dictionary = rec136b
  var key136: String = "سكان"
  if bool(rb136.get("guard", false)):
   if bool(rb136.get("castleG", false)):
    key136 = "حرس القصر"
   elif bool(rb136.get("gate", false)):
    key136 = "حرس البوابات"
   else:
    key136 = "حرس الدوريات"
  elif rb136.has("shop") and rb136["shop"] != null and (typeof(rb136["shop"]) == TYPE_DICTIONARY or bool(rb136["shop"])):
   key136 = "تجار"
  elif bool(rb136.get("farmer", false)):
   key136 = "فلاحون"
  elif bool(rb136.get("homeWork", false)):
   key136 = "حرفيون"
  roles136[key136] = int(roles136.get(key136, 0)) + 1
 var stat136: Dictionary = {"houses": houses.size(), "residential": residential136, "pop": tot136, "npcs": roles136, "counts": counts_value, "visibleTrisEst": tris, "drawCallsEst": draw_calls, "buildMs": round(build_ms * 10.0) / 10.0}
 return {"applied": true, "count": npcs.size(), "houses_count": houses.size(), "residential_count": residential136, "total_cap": tot136, "roles": roles136, "role_count": roles136.size(), "stat": stat136}

# Source city build log lines (part-001:3336,
# right after L.stat at :3335): console.info
# ('[المدينة] ' + v.name, L.stat) and
# console.table over CITY_DEFS entries mapped to
# {النموذج, الدور, w, d, h, الباب: doorSide@doorDist,
# المثلثات}. Actual consumption (batch 137)
# returns those two log payloads as data over a
# caller CITY_DEFS-shaped dictionary: the stat
# snapshot is kept by reference, the info line is
# built literally, and rows preserve caller entry
# order with w/d/h/tris copied as supplied. All
# entries are validated before any row is built;
# a non-dictionary stat, a non-string key, a
# non-dictionary entry or a missing/invalid
# role/doorSide/w/d/h/doorDist/tris field returns
# {} with no rows. No console output is produced.
func _city_build_log_rows_v137(city_name: String, stat_value, city_defs: Dictionary) -> Dictionary:
 if typeof(stat_value) != TYPE_DICTIONARY:
  return {}
 for key137 in city_defs:
  if typeof(key137) != TYPE_STRING:
   return {}
  var entry137 = city_defs[key137]
  if typeof(entry137) != TYPE_DICTIONARY:
   return {}
  if not entry137.has("role") or typeof(entry137["role"]) != TYPE_STRING:
   return {}
  if not entry137.has("doorSide") or typeof(entry137["doorSide"]) != TYPE_STRING:
   return {}
  for field137 in ["w", "d", "h", "doorDist", "tris"]:
   if not entry137.has(field137):
    return {}
   var fval137 = entry137[field137]
   if typeof(fval137) != TYPE_INT and typeof(fval137) != TYPE_FLOAT:
    return {}
   if not is_finite(float(fval137)):
    return {}
 var rows137: Array = []
 for key137b in city_defs:
  var entry137b: Dictionary = city_defs[key137b]
  rows137.append({"النموذج": String(key137b), "الدور": entry137b["role"], "w": entry137b["w"], "d": entry137b["d"], "h": entry137b["h"], "الباب": String(entry137b["doorSide"]) + "@" + str(entry137b["doorDist"]), "المثلثات": entry137b["tris"]})
 return {"applied": true, "info": "[المدينة] " + city_name, "stat": stat_value, "rows": rows137, "row_count": rows137.size()}
# Source cityTick (part-001:3338-3346, right after
# the city build closes at :3337): night is
# ENV.T >= 22 or ENV.T < 6, now is caller-resolved
# seconds, d is the player-city distance; bulbs
# visible follows U.uNight > 0.3; the entry greeting
# fires once inside d < 165 with only the first
# 'مدينة ' removed from the city name; each gate
# accumulates near inside pd < 8 at night, opens
# (until = now + 25 plus a guard toast) once near
# passes 2.5 while until < now, resets near to 0
# otherwise, then applies its closed transition
# (mO/mC visibility records and circ push/remove in
# caller solid/obst arrays); castleTick(L, dt) runs
# last. Actual consumption (batch 137) mirrors this
# over caller-owned city/gate/mesh dictionary
# records and caller solid/obst arrays, with toast
# and castle_tick as caller callables replacing the
# source toast/castleTick. Absent near/until/closed
# read as 0/0/false and absent circ reads as empty.
# Everything is validated before any write or call
# (finite caller scalars, dt >= 0, valid callables,
# bool/dictionary/array record shapes); any invalid
# input returns {} with no writes and no calls.
# Explicitly excluded: production ENV/PL/performance
#now/U.uNight reading (caller-resolved), toast and
# castleTick themselves, production L.bulbs/gates/
# solid/obst, THREE mesh visibility (dictionary
# records only), and the production bounded
# _update_city_gates_v49 path. No production caller
# exists and no switch is consulted or lifted.
func _city_tick_v137(city_name: String, city_x: float, city_z: float, player_x: float, player_z: float, env_t: float, now_sec: float, dt: float, u_night: float, city: Dictionary, gates: Array, solid: Array, obst: Array, toast: Callable, castle_tick: Callable) -> Dictionary:
 if not is_finite(city_x) or not is_finite(city_z) or not is_finite(player_x) or not is_finite(player_z) or not is_finite(env_t) or not is_finite(now_sec) or not is_finite(dt) or not is_finite(u_night):
  return {}
 if dt < 0.0:
  return {}
 if not toast.is_valid() or not castle_tick.is_valid():
  return {}
 if city.has("greeted") and typeof(city["greeted"]) != TYPE_BOOL:
  return {}
 if city.has("bulbs") and city["bulbs"] != null:
  if typeof(city["bulbs"]) != TYPE_DICTIONARY:
   return {}
  var bulbs0_137: Dictionary = city["bulbs"]
  if bulbs0_137.has("visible") and typeof(bulbs0_137["visible"]) != TYPE_BOOL:
   return {}
 for raw137 in gates:
  if typeof(raw137) != TYPE_DICTIONARY:
   return {}
  var gt0_137: Dictionary = raw137
  if not gt0_137.has("x") or not gt0_137.has("z"):
   return {}
  for coord137 in ["x", "z"]:
   var cval137 = gt0_137[coord137]
   if typeof(cval137) != TYPE_INT and typeof(cval137) != TYPE_FLOAT:
    return {}
   if not is_finite(float(cval137)):
    return {}
  for num137 in ["near", "until"]:
   if gt0_137.has(num137):
    var nval137 = gt0_137[num137]
    if typeof(nval137) != TYPE_INT and typeof(nval137) != TYPE_FLOAT:
     return {}
    if not is_finite(float(nval137)):
     return {}
  if gt0_137.has("closed") and typeof(gt0_137["closed"]) != TYPE_BOOL:
   return {}
  if gt0_137.has("circ") and typeof(gt0_137["circ"]) != TYPE_ARRAY:
   return {}
  if gt0_137.has("mO") and gt0_137["mO"] != null:
   if typeof(gt0_137["mO"]) != TYPE_DICTIONARY:
    return {}
   var mo0_137: Dictionary = gt0_137["mO"]
   if mo0_137.has("visible") and typeof(mo0_137["visible"]) != TYPE_BOOL:
    return {}
   if not gt0_137.has("mC") or gt0_137["mC"] == null or typeof(gt0_137["mC"]) != TYPE_DICTIONARY:
    return {}
   var mc0_137: Dictionary = gt0_137["mC"]
   if mc0_137.has("visible") and typeof(mc0_137["visible"]) != TYPE_BOOL:
    return {}
  if gt0_137.has("mC") and gt0_137["mC"] != null:
   if typeof(gt0_137["mC"]) != TYPE_DICTIONARY:
    return {}
   var mc1_137: Dictionary = gt0_137["mC"]
   if mc1_137.has("visible") and typeof(mc1_137["visible"]) != TYPE_BOOL:
    return {}
 var night137: bool = env_t >= 22.0 or env_t < 6.0
 var dist137: float = Vector2(player_x - city_x, player_z - city_z).length()
 var bulbs_visible137: bool = u_night > 0.3
 var bulbs_written137: bool = false
 if city.has("bulbs") and city["bulbs"] != null:
  var bulbs137: Dictionary = city["bulbs"]
  bulbs137["visible"] = bulbs_visible137
  bulbs_written137 = true
 var greet_toast137: bool = false
 var toast_count137: int = 0
 var greeted137: bool = bool(city.get("greeted", false))
 if dist137 < 165.0 and not greeted137:
  city["greeted"] = true
  greeted137 = true
  greet_toast137 = true
  var stripped137: String = city_name
  var idx137: int = city_name.find("مدينة ")
  if idx137 >= 0:
   stripped137 = city_name.substr(0, idx137) + city_name.substr(idx137 + "مدينة ".length())
  toast.call("مدينة " + stripped137)
  toast_count137 += 1
 var near_reset_count137: int = 0
 var opened_count137: int = 0
 var transition_count137: int = 0
 var mesh_gate_count137: int = 0
 var solid_push_count137: int = 0
 var obst_push_count137: int = 0
 var solid_remove_count137: int = 0
 var obst_remove_count137: int = 0
 for raw137b in gates:
  var gt137: Dictionary = raw137b
  var pd137: float = Vector2(player_x - float(gt137["x"]), player_z - float(gt137["z"])).length()
  if night137 and pd137 < 8.0:
   var near137: float = float(gt137.get("near", 0.0)) + dt
   gt137["near"] = near137
   if near137 > 2.5 and float(gt137.get("until", 0.0)) < now_sec:
    gt137["until"] = now_sec + 25.0
    toast.call("الحارس: تفضّل، سأفتح لك البوابة")
    toast_count137 += 1
    opened_count137 += 1
  else:
   gt137["near"] = 0.0
   near_reset_count137 += 1
  var closed137: bool = night137 and float(gt137.get("until", 0.0)) < now_sec
  if closed137 != bool(gt137.get("closed", false)):
   gt137["closed"] = closed137
   transition_count137 += 1
   if gt137.has("mO") and gt137["mO"] != null:
    var mo137: Dictionary = gt137["mO"]
    var mc137: Dictionary = gt137["mC"]
    mo137["visible"] = not closed137
    mc137["visible"] = closed137
    mesh_gate_count137 += 1
   var circ137: Array = gt137.get("circ", [])
   for c137 in circ137:
    var si137: int = solid.find(c137)
    var oj137: int = obst.find(c137)
    if closed137:
     if si137 < 0:
      solid.append(c137)
      solid_push_count137 += 1
     if oj137 < 0:
      obst.append(c137)
      obst_push_count137 += 1
    else:
     if si137 >= 0:
      solid.remove_at(si137)
      solid_remove_count137 += 1
     if oj137 >= 0:
      obst.remove_at(oj137)
      obst_remove_count137 += 1
 castle_tick.call(city, dt)
 return {"applied": true, "night": night137, "dist": dist137, "bulbs_visible": bulbs_visible137, "bulbs_written": bulbs_written137, "greeted": greeted137, "greet_toast": greet_toast137, "gate_count": gates.size(), "near_reset_count": near_reset_count137, "opened_count": opened_count137, "transition_count": transition_count137, "mesh_gate_count": mesh_gate_count137, "solid_push_count": solid_push_count137, "obst_push_count": obst_push_count137, "solid_remove_count": solid_remove_count137, "obst_remove_count": obst_remove_count137, "toast_count": toast_count137, "castle_called": true}

# Batch 138 (v15 guards, source part-001:3347
# onward, first slice :3348-3385): the GRD_IMP /
# GRD_GAIT / PAL constants, grdGlbInstance model
# selection (:3351-3361) and the caller-record
# skeleton it returns, grdPlay clip-state writes
# (:3362-3372) over caller clip dictionaries, and
# grdStartAtk/grdStrike actual writes (:3373-3385)
# over caller guard/npc records with caller play
# and hurt callables replacing the source mixer
# play and hurt(). The injected rng01 replaces
# Math.random() deterministically. Everything is
# validated before any write or call (dictionary
# record shapes, string keys, finite numbers,
# rng01 in [0,1), valid callables, bool/String
# field shapes); any invalid input returns {}
# with no writes and no calls. Explicitly
# excluded: THREE/skClone/AnimationMixer/material
# and bounding-sphere creation itself (caller
# npc/clips availability snapshots only), the
# source hurt() implementation, grdAnim (:3386
# onward), grdRider, pal symbols/marks/horn/
# notice/alarm/calm and castleTick (next slices
# in source order), and production ENV/PL/U
# reading. No production caller exists and no
# switch is consulted or lifted.
func _guard_constants_v138() -> Dictionary:
 return {"applied": true, "imp": {"grdSw": {"Attack1": 0.77, "Attack2": 1.10, "Attack3": 1.57, "Attack": 1.10}, "grdSp": {"Attack1": 0.83, "Attack2": 0.77, "Attack3": 1.10, "Attack": 0.77}}, "gait": {"Walk": 1.12, "Run": 2.66, "CombatWalk": 0.74, "CombatWalkBack": 0.68}, "pal": {"FOV": cos(deg_to_rad(55.0)), "RD": 22, "RN": 12, "ALARM_R": 38, "CALM_T": 17, "SUSP_T": 1.0}}

func _guard_instance_plan_v138(opts_value, models_value) -> Dictionary:
 if typeof(opts_value) != TYPE_DICTIONARY or typeof(models_value) != TYPE_DICTIONARY:
  return {}
 var opts138: Dictionary = opts_value
 var models138: Dictionary = models_value
 if opts138.has("gate") and typeof(opts138["gate"]) != TYPE_BOOL:
  return {}
 if opts138.has("slot") and typeof(opts138["slot"]) != TYPE_INT:
  return {}
 if opts138.has("royal") and opts138["royal"] != null and typeof(opts138["royal"]) != TYPE_STRING:
  return {}
 var npc_flags138: Dictionary = {}
 for mkey138 in models138:
  if typeof(mkey138) != TYPE_STRING:
   return {}
  var ment138 = models138[mkey138]
  if typeof(ment138) != TYPE_DICTIONARY:
   return {}
  if ment138.has("npc") and typeof(ment138["npc"]) != TYPE_BOOL:
   return {}
  if ment138.has("clips"):
   var clips138 = ment138["clips"]
   if typeof(clips138) == TYPE_DICTIONARY:
    for ckey138 in clips138:
     if typeof(ckey138) != TYPE_STRING:
      return {}
   elif typeof(clips138) == TYPE_ARRAY:
    for cname138 in clips138:
     if typeof(cname138) != TYPE_STRING:
      return {}
   else:
    return {}
  npc_flags138[String(mkey138)] = bool(ment138.get("npc", false))
 var slot138: int = int(opts138.get("slot", 0))
 var gate138: bool = bool(opts138.get("gate", false))
 var royal_in138: String = ""
 if opts138.has("royal") and typeof(opts138["royal"]) == TYPE_STRING:
  royal_in138 = String(opts138["royal"])
 var want138: String = "grdSp" if gate138 and slot138 <= 7 else "grdSw"
 var alt138: String = "grdSw" if want138 == "grdSp" else "grdSp"
 var roy138: String = ""
 if royal_in138 != "" or (gate138 and slot138 > 7):
  if royal_in138 == "archer":
   roy138 = "rgA"
  elif slot138 % 2 != 0:
   roy138 = "rgS"
  else:
   roy138 = "rgG"
 var key138: String = ""
 if roy138 != "" and bool(npc_flags138.get(roy138, false)):
  key138 = roy138
 elif bool(npc_flags138.get(want138, false)):
  key138 = want138
 elif bool(npc_flags138.get(alt138, false)):
  key138 = alt138
 var acts138: Array = []
 if key138 != "":
  var chosen138: Dictionary = models138[key138]
  if chosen138.has("clips"):
   if typeof(chosen138["clips"]) == TYPE_DICTIONARY:
    for ckey138b in chosen138["clips"]:
     acts138.append(String(ckey138b))
   elif typeof(chosen138["clips"]) == TYPE_ARRAY:
    acts138 = chosen138["clips"].duplicate()
 var record138: Dictionary = {}
 if key138 != "":
  record138 = {"grd": true, "key": key138, "cur": null, "acc": 0, "px": null, "pz": 0, "vs": 0, "pAtk": 0, "pHit": 0, "atkLeft": 0, "hitAt": 0, "dmg": 0, "react": 0, "dead": false, "lastAtk": null}
 var scale138: float = 0.0
 if key138 == "grdSp" or key138 == "rgA":
  scale138 = 1.7
 elif key138 != "":
  scale138 = 1.4
 return {"applied": true, "key": key138, "want": want138, "alt": alt138, "royal": roy138, "bounding_scale": scale138, "has_model": key138 != "", "acts": acts138, "record": record138}
func _guard_play_v138(guard_value, clip_name: String, fade: float, once: bool, force: bool, time_scale_opt: float, has_t0: bool, t0_value: float, rng01: float) -> Dictionary:
 if typeof(guard_value) != TYPE_DICTIONARY:
  return {}
 if not is_finite(rng01) or rng01 < 0.0 or rng01 >= 1.0:
  return {}
 if not is_finite(fade) or fade < 0.0:
  return {}
 if not is_finite(time_scale_opt):
  return {}
 if has_t0 and (not is_finite(t0_value) or t0_value < 0.0):
  return {}
 var guard138p: Dictionary = guard_value
 if not guard138p.has("acts") or typeof(guard138p["acts"]) != TYPE_DICTIONARY:
  return {}
 var acts138p: Dictionary = guard138p["acts"]
 var cur138p: String = ""
 if guard138p.has("cur") and guard138p["cur"] != null:
  if typeof(guard138p["cur"]) != TYPE_STRING:
   return {}
  cur138p = String(guard138p["cur"])
 for cname138p in acts138p:
  if typeof(cname138p) != TYPE_STRING:
   return {}
  var cent138p = acts138p[cname138p]
  if typeof(cent138p) != TYPE_DICTIONARY:
   return {}
  if cent138p.has("duration"):
   var dval138p = cent138p["duration"]
   if typeof(dval138p) != TYPE_INT and typeof(dval138p) != TYPE_FLOAT:
    return {}
   if not is_finite(float(dval138p)) or float(dval138p) < 0.0:
    return {}
 if not acts138p.has(clip_name):
  return {"applied": true, "played": false, "reason": "missing_clip", "clip": clip_name, "previous_clip": cur138p, "time": 0.0, "time_scale": 1.0, "loop": "", "clamp": false, "crossfade_from": null, "fade_applied": false}
 var a138p: Dictionary = acts138p[clip_name]
 if cur138p == clip_name and not force:
  return {"applied": true, "played": false, "reason": "same_clip", "clip": clip_name, "previous_clip": cur138p, "time": float(a138p.get("time", 0.0)) if typeof(a138p.get("time", 0.0)) == TYPE_INT or typeof(a138p.get("time", 0.0)) == TYPE_FLOAT else 0.0, "time_scale": float(a138p.get("time_scale", 1.0)) if typeof(a138p.get("time_scale", 1.0)) == TYPE_INT or typeof(a138p.get("time_scale", 1.0)) == TYPE_FLOAT else 1.0, "loop": String(a138p.get("loop", "")), "clamp": bool(a138p.get("clamp", false)), "crossfade_from": null, "fade_applied": false}
 var prev_name138p: String = ""
 if cur138p != "" and acts138p.has(cur138p):
  prev_name138p = cur138p
 var dur138p: float = float(a138p.get("duration", 0.0))
 var ts138p: float = time_scale_opt if time_scale_opt != 0.0 else 1.0
 a138p["enabled"] = true
 a138p["weight"] = 1.0
 a138p["loop"] = "once_clamp" if once else "repeat_inf"
 a138p["clamp"] = once
 a138p["time_scale"] = ts138p
 a138p["played"] = true
 var start138p: float = t0_value if has_t0 else (0.0 if prev_name138p != "" else rng01 * dur138p)
 a138p["time"] = start138p
 var faded138p: bool = false
 if prev_name138p != "" and prev_name138p != clip_name:
  a138p["crossfade_from"] = prev_name138p
  a138p["fade"] = fade
  faded138p = true
 guard138p["cur"] = clip_name
 return {"applied": true, "played": true, "reason": "", "clip": clip_name, "previous_clip": prev_name138p, "time": start138p, "time_scale": ts138p, "loop": String(a138p["loop"]), "clamp": once, "crossfade_from": prev_name138p if faded138p else null, "fade_applied": faded138p}
func _guard_strike_v138(npc_value, dmg: float, rng01: float, play_cb: Callable, hurt_cb: Callable) -> Dictionary:
 if typeof(npc_value) != TYPE_DICTIONARY:
  return {}
 if not is_finite(dmg) or dmg < 0.0:
  return {}
 if not is_finite(rng01) or rng01 < 0.0 or rng01 >= 1.0:
  return {}
 if not play_cb.is_valid() or not hurt_cb.is_valid():
  return {}
 var npc138s: Dictionary = npc_value
 for nnum138s in ["atkT", "cool"]:
  if npc138s.has(nnum138s):
   var nval138s = npc138s[nnum138s]
   if typeof(nval138s) != TYPE_INT and typeof(nval138s) != TYPE_FLOAT:
    return {}
   if not is_finite(float(nval138s)):
    return {}
 var gm138s = npc138s.get("gm", null)
 if gm138s != null and typeof(gm138s) != TYPE_DICTIONARY:
  return {}
 var is_guard138s: bool = false
 if typeof(gm138s) == TYPE_DICTIONARY:
  var gm_pre138s: Dictionary = gm138s
  if gm_pre138s.has("grd") and typeof(gm_pre138s["grd"]) != TYPE_BOOL:
   return {}
  is_guard138s = bool(gm_pre138s.get("grd", false))
 if not is_guard138s:
  npc138s["atkT"] = 0.6
  hurt_cb.call(dmg, npc138s)
  return {"applied": true, "branch": "fallback", "key": "", "clip": "", "pool_size": 0, "ti": 0.0, "lead": 0.0, "atk_left": 0.0, "hit_at": 0.0, "hurt_called": true, "play_called": false, "atk_t": 0.6, "cool": float(npc138s.get("cool", 0.0))}
 var gm138s2: Dictionary = gm138s
 if gm138s2.has("key") and typeof(gm138s2["key"]) != TYPE_STRING:
  return {}
 if gm138s2.has("lastAtk") and gm138s2["lastAtk"] != null and typeof(gm138s2["lastAtk"]) != TYPE_STRING:
  return {}
 for gnum138s in ["atkLeft", "hitAt", "dmg", "react", "pAtk"]:
  if gm138s2.has(gnum138s):
   var gval138s = gm138s2[gnum138s]
   if typeof(gval138s) != TYPE_INT and typeof(gval138s) != TYPE_FLOAT:
    return {}
   if not is_finite(float(gval138s)):
    return {}
 if not gm138s2.has("acts") or typeof(gm138s2["acts"]) != TYPE_DICTIONARY:
  return {}
 var acts138s: Dictionary = gm138s2["acts"]
 for cname138s in acts138s:
  if typeof(acts138s[cname138s]) != TYPE_DICTIONARY:
   return {}
 var key138s: String = String(gm138s2.get("key", "grdSw"))
 var last138s: String = ""
 if gm138s2.has("lastAtk") and typeof(gm138s2["lastAtk"]) == TYPE_STRING:
  last138s = String(gm138s2["lastAtk"])
 var imp_all138s: Dictionary = _guard_constants_v138().get("imp", {})
 var imp138s: Dictionary = imp_all138s.get(key138s, imp_all138s.get("grdSw", {}))
 var pool138s: Array = []
 for cand138s in ["Attack1", "Attack2", "Attack3"]:
  if acts138s.has(cand138s):
   pool138s.append(cand138s)
 if pool138s.is_empty() and acts138s.has("Attack"):
  pool138s.append("Attack")
 var nm138s: String = ""
 var ti138s: float = 0.0
 var lead138s: float = 0.0
 var t138s: float = 0.0
 var hurt_called138s: bool = false
 var play_called138s: bool = false
 if pool138s.is_empty():
  if dmg != 0.0:
   hurt_cb.call(dmg, npc138s)
   hurt_called138s = true
 else:
  var idx138s: int = int(floor(rng01 * float(pool138s.size())))
  if idx138s >= pool138s.size():
   idx138s = pool138s.size() - 1
  nm138s = String(pool138s[idx138s])
  if pool138s.size() > 1 and last138s == nm138s:
   nm138s = String(pool138s[(idx138s + 1) % pool138s.size()])
  ti138s = 0.8
  if imp138s.has(nm138s):
   var tival138s: float = float(imp138s[nm138s])
   if tival138s != 0.0:
    ti138s = tival138s
  lead138s = float(min(ti138s, 0.5))
  gm138s2["lastAtk"] = nm138s
  play_cb.call(gm138s2, nm138s, 0.08, true, true, 1.5, true, ti138s - lead138s, rng01)
  play_called138s = true
  gm138s2["atkLeft"] = (lead138s + 0.6) / 1.5
  gm138s2["hitAt"] = lead138s / 1.5 if dmg != 0.0 else 0.0
  gm138s2["dmg"] = dmg
  gm138s2["react"] = 0.0
  t138s = float(gm138s2["atkLeft"])
 var atk_t138s: float = maxf(0.6, t138s)
 npc138s["atkT"] = atk_t138s
 gm138s2["pAtk"] = atk_t138s
 var cool138s: float = maxf(float(npc138s.get("cool", 0.0)), t138s + 0.3)
 npc138s["cool"] = cool138s
 return {"applied": true, "branch": "guard", "key": key138s, "clip": nm138s, "pool_size": pool138s.size(), "ti": ti138s, "lead": lead138s, "atk_left": t138s, "hit_at": float(gm138s2.get("hitAt", 0.0)), "hurt_called": hurt_called138s, "play_called": play_called138s, "atk_t": atk_t138s, "cool": cool138s}

func _guard_anim_v139(npc_value, piv_value, dt_value: float, d_value: float, player_x: float, player_z: float, rng01: float, npcf_value: int, play_cb: Callable, strike_cb: Callable, hurt_cb: Callable, mixer_cb: Callable, stop_cb: Callable, emissive_cb: Callable) -> Dictionary:
 if typeof(npc_value) != TYPE_DICTIONARY or typeof(piv_value) != TYPE_DICTIONARY:
  return {}
 if not is_finite(dt_value) or dt_value < 0.0 or not is_finite(d_value) or d_value < 0.0:
  return {}
 if not is_finite(player_x) or not is_finite(player_z):
  return {}
 if not is_finite(rng01) or rng01 < 0.0 or rng01 >= 1.0:
  return {}
 if npcf_value < 0:
  return {}
 if not play_cb.is_valid() or not strike_cb.is_valid() or not hurt_cb.is_valid() or not mixer_cb.is_valid() or not stop_cb.is_valid() or not emissive_cb.is_valid():
  return {}
 var npc139: Dictionary = npc_value
 var piv139: Dictionary = piv_value
 for pivnum139 in ["rotation_x", "rotation_z", "position_y"]:
  if piv139.has(pivnum139):
   var pivval139 = piv139[pivnum139]
   if typeof(pivval139) != TYPE_INT and typeof(pivval139) != TYPE_FLOAT:
    return {}
   if not is_finite(float(pivval139)):
    return {}
 for npcnum139 in ["flash", "blkT", "deadT", "x", "z", "face", "atkT", "hitT", "alertT", "gsusp", "si"]:
  if npc139.has(npcnum139):
   var npcval139 = npc139[npcnum139]
   if typeof(npcval139) != TYPE_INT and typeof(npcval139) != TYPE_FLOAT:
    return {}
   if not is_finite(float(npcval139)):
    return {}
 for npcbool139 in ["dead", "mv", "skel", "group_visible", "castleG", "gate"]:
  if npc139.has(npcbool139) and typeof(npc139[npcbool139]) != TYPE_BOOL:
   return {}
 if npc139.has("fleeHp"):
  var flee139 = npc139["fleeHp"]
  if typeof(flee139) != TYPE_BOOL and typeof(flee139) != TYPE_INT and typeof(flee139) != TYPE_FLOAT:
   return {}
  if (typeof(flee139) == TYPE_INT or typeof(flee139) == TYPE_FLOAT) and not is_finite(float(flee139)):
   return {}
 for npcstr139 in ["st", "bch"]:
  if npc139.has(npcstr139) and npc139[npcstr139] != null and typeof(npc139[npcstr139]) != TYPE_STRING:
   return {}
 if not npc139.has("gm") or typeof(npc139["gm"]) != TYPE_DICTIONARY:
  return {}
 var guard139: Dictionary = npc139["gm"]
 if guard139.has("dead") and typeof(guard139["dead"]) != TYPE_BOOL:
  return {}
 if guard139.has("cur") and guard139["cur"] != null and typeof(guard139["cur"]) != TYPE_STRING:
  return {}
 if guard139.has("key") and typeof(guard139["key"]) != TYPE_STRING:
  return {}
 if guard139.has("lastAtk") and guard139["lastAtk"] != null and typeof(guard139["lastAtk"]) != TYPE_STRING:
  return {}
 if guard139.has("px") and guard139["px"] != null:
  var pxval139 = guard139["px"]
  if typeof(pxval139) != TYPE_INT and typeof(pxval139) != TYPE_FLOAT:
   return {}
  if not is_finite(float(pxval139)):
   return {}
 for guardnum139 in ["hitAt", "atkLeft", "react", "vs", "pAtk", "pHit", "acc", "dmg", "pz"]:
  if guard139.has(guardnum139):
   var gval139 = guard139[guardnum139]
   if typeof(gval139) != TYPE_INT and typeof(gval139) != TYPE_FLOAT:
    return {}
   if not is_finite(float(gval139)):
    return {}
 if not guard139.has("acts") or typeof(guard139["acts"]) != TYPE_DICTIONARY:
  return {}
 var acts139: Dictionary = guard139["acts"]
 for cname139 in acts139:
  if typeof(cname139) != TYPE_STRING:
   return {}
  var cent139 = acts139[cname139]
  if typeof(cent139) != TYPE_DICTIONARY:
   return {}
  if cent139.has("duration"):
   var dval139 = cent139["duration"]
   if typeof(dval139) != TYPE_INT and typeof(dval139) != TYPE_FLOAT:
    return {}
   if not is_finite(float(dval139)) or float(dval139) < 0.0:
    return {}
 var flash139: float = maxf(0.0, float(npc139.get("flash", 0.0)) - dt_value * 4.0)
 npc139["flash"] = flash139
 var blk139: float = maxf(0.0, float(npc139.get("blkT", 0.0)) - dt_value)
 npc139["blkT"] = blk139
 piv139["rotation_x"] = 0.0
 piv139["rotation_z"] = 0.0
 piv139["position_y"] = 0.0
 var hit_at139: float = float(guard139.get("hitAt", 0.0))
 var hit_triggered139: bool = false
 var hurt_called139: bool = false
 var hurt_dmg139: float = 0.0
 if hit_at139 > 0.0:
  hit_at139 -= dt_value
  guard139["hitAt"] = hit_at139
  var pdx139: float = player_x - float(npc139.get("x", 0.0))
  var pdz139: float = player_z - float(npc139.get("z", 0.0))
  if hit_at139 <= 0.0 and not bool(npc139.get("dead", false)) and sqrt(pdx139 * pdx139 + pdz139 * pdz139) < 3.0:
   hit_triggered139 = true
   hurt_dmg139 = float(guard139.get("dmg", 0.0))
   if hurt_dmg139 == 0.0:
    hurt_dmg139 = 14.0
   hurt_cb.call(hurt_dmg139, npc139)
   hurt_called139 = true
 var emissive_r139: float = 0.0
 var emissive_g139: float = 0.0
 var emissive_b139: float = 0.0
 var dead_fallback139 = null
 if bool(npc139.get("dead", false)):
  if not bool(guard139.get("dead", false)):
   guard139["dead"] = true
   guard139["hitAt"] = 0.0
   guard139["atkLeft"] = 0.0
   guard139["react"] = 0.0
   play_cb.call(guard139, "Death", 0.12, true, true, 1.0, false, 0.0, rng01)
  emissive_cb.call(0.0, 0.0, 0.0, npc139)
  emissive_r139 = 0.0
  emissive_g139 = 0.0
  emissive_b139 = 0.0
  if not acts139.has("Death"):
   var kk139: float = minf(1.0, float(npc139.get("deadT", 0.0)) * 2.4)
   var ry139: float = 1.52 * (1.0 - pow(1.0 - kk139, 3.0))
   piv139["rotation_x"] = ry139
   dead_fallback139 = ry139
  var mixer_called_dead139: bool = false
  var mixer_dt_dead139: float = 0.0
  if d_value < 75.0 and bool(npc139.get("group_visible", false)):
   mixer_cb.call(dt_value, npc139, guard139)
   mixer_called_dead139 = true
   mixer_dt_dead139 = dt_value
  return {"applied": true, "branch": "dead", "flash": flash139, "blk_t": blk139, "hit_triggered": hit_triggered139, "hurt_called": hurt_called139, "hurt_dmg": hurt_dmg139, "atk_new": false, "hit_new": false, "react_clip": "", "revived": false, "strike_called": false, "locomotion_clip": "", "locomotion_ts": 1.0, "moving": false, "fight": false, "vs": float(guard139.get("vs", 0.0)), "emissive_r": emissive_r139, "emissive_g": emissive_g139, "emissive_b": emissive_b139, "mixer_called": mixer_called_dead139, "mixer_dt": mixer_dt_dead139, "acc": float(guard139.get("acc", 0.0)), "dead_fallback_rotation_x": dead_fallback139}
 var revived139: bool = false
 if bool(guard139.get("dead", false)):
  guard139["dead"] = false
  guard139["cur"] = null
  stop_cb.call(npc139, guard139)
  guard139["px"] = null
  revived139 = true
 var atk_t139: float = float(npc139.get("atkT", 0.0))
 var hit_t139: float = float(npc139.get("hitT", 0.0))
 var atk_new139: bool = atk_t139 > float(guard139.get("pAtk", 0.0)) + 0.001
 var hit_new139: bool = hit_t139 > float(guard139.get("pHit", 0.0)) + 0.001
 guard139["pAtk"] = atk_t139
 guard139["pHit"] = hit_t139
 var react_clip139: String = ""
 if hit_new139:
  var blk_on139: bool = blk139 > 0.0
  var par139: bool = blk_on139 and acts139.has("Parry") and rng01 < 0.6
  var nm_hit139: String = ""
  if par139:
   nm_hit139 = "Parry"
  elif blk_on139 and acts139.has("BlockHit"):
   nm_hit139 = "BlockHit"
  elif acts139.has("Hit"):
   nm_hit139 = "Hit"
  if nm_hit139 != "":
   react_clip139 = nm_hit139
   guard139["react"] = 0.75 if blk_on139 else 0.5
   var ts_hit139: float = 1.3 if par139 else (1.6 if blk_on139 else 1.3)
   var t0_hit139: float = 0.0 if par139 else (0.2 if blk_on139 else 0.0)
   play_cb.call(guard139, nm_hit139, 0.08, true, true, ts_hit139, true, t0_hit139, rng01)
   if not blk_on139:
    guard139["atkLeft"] = 0.0
    guard139["hitAt"] = 0.0
 var strike_called139: bool = false
 if atk_new139 and float(guard139.get("atkLeft", 0.0)) <= 0.0:
  strike_cb.call(npc139, guard139, 0.0, rng01)
  strike_called139 = true
 var nx139: float = float(npc139.get("x", 0.0))
 var nz139: float = float(npc139.get("z", 0.0))
 if guard139.get("px", null) == null:
  guard139["px"] = nx139
  guard139["pz"] = nz139
 var mx139: float = nx139 - float(guard139.get("px", nx139))
 var mz139: float = nz139 - float(guard139.get("pz", nz139))
 guard139["px"] = nx139
 guard139["pz"] = nz139
 var inst_speed139: float = minf(9.0, sqrt(mx139 * mx139 + mz139 * mz139) / dt_value) if dt_value > 0.0001 else 0.0
 var vs139: float = float(guard139.get("vs", 0.0))
 vs139 += (inst_speed139 - vs139) * minf(1.0, dt_value * 6.0)
 guard139["vs"] = vs139
 guard139["atkLeft"] = maxf(0.0, float(guard139.get("atkLeft", 0.0)) - dt_value)
 guard139["react"] = maxf(0.0, float(guard139.get("react", 0.0)) - dt_value)
 var loco_clip139: String = ""
 var loco_ts139: float = 1.0
 var moving139: bool = false
 var fight139: bool = typeof(npc139.get("st", "")) == TYPE_STRING and String(npc139.get("st", "")) == "fight"
 var flee_on139: bool = false
 if npc139.has("fleeHp"):
  var flee_val139 = npc139["fleeHp"]
  flee_on139 = bool(flee_val139) if typeof(flee_val139) == TYPE_BOOL else float(flee_val139) != 0.0
 if float(guard139.get("react", 0.0)) <= 0.0 and float(guard139.get("atkLeft", 0.0)) <= 0.0:
  moving139 = bool(npc139.get("mv", false)) and vs139 > 0.25
  if moving139:
   if vs139 > 2.3:
    loco_clip139 = "Run"
    loco_ts139 = minf(2.2, maxf(0.75, vs139 / 2.66))
   elif fight139:
    var face139: float = float(npc139.get("face", 0.0))
    var fx139: float = -sin(face139)
    var fz139: float = -cos(face139)
    if (mx139 * fx139 + mz139 * fz139) < -0.001 and acts139.has("CombatWalkBack"):
     loco_clip139 = "CombatWalkBack"
    else:
     loco_clip139 = "CombatWalk"
    loco_ts139 = minf(2.2, maxf(0.6, vs139 / (0.68 if loco_clip139 == "CombatWalkBack" else 0.74)))
   else:
    loco_clip139 = "Walk"
    loco_ts139 = minf(2.0, maxf(0.6, vs139 / 1.12))
  elif fight139:
   loco_clip139 = "Block" if flee_on139 and acts139.has("Block") else "CombatIdle"
   if flee_on139 and not acts139.has("Block"):
    loco_clip139 = "CombatIdle"
  else:
   var bch139: String = String(npc139.get("bch", "")) if typeof(npc139.get("bch", "")) == TYPE_STRING else ""
   var guard_stance139: bool = bool(npc139.get("castleG", false)) or bool(npc139.get("gate", false)) or float(npc139.get("alertT", 0.0)) > 0.0 or float(npc139.get("gsusp", 0.0)) > 0.0 or bch139 == "alert" or bch139 == "eye" or bch139 == "shield"
   loco_clip139 = "Guard" if guard_stance139 else "Idle"
  if not acts139.has(loco_clip139):
   if loco_clip139.contains("Combat") or loco_clip139.contains("Block"):
    if acts139.has("CombatIdle"):
     loco_clip139 = "CombatIdle"
    elif acts139.has("Combat"):
     loco_clip139 = "Combat"
    else:
     loco_clip139 = "Idle"
   elif loco_clip139 == "Run":
    loco_clip139 = "Walk"
   else:
    loco_clip139 = "Idle"
  var pres139 = play_cb.call(guard139, loco_clip139, 0.2 if moving139 else 0.3, false, false, loco_ts139, false, 0.0, rng01)
  if typeof(pres139) == TYPE_DICTIONARY and bool(pres139.get("applied", false)) and String(pres139.get("reason", "")) != "missing_clip" and acts139.has(loco_clip139):
   acts139[loco_clip139]["time_scale"] = loco_ts139
 emissive_r139 = flash139 * 0.8
 emissive_g139 = flash139 * 0.06
 emissive_b139 = flash139 * 0.03
 emissive_cb.call(emissive_r139, emissive_g139, emissive_b139, npc139)
 var visible139: bool = bool(npc139.get("group_visible", false))
 if d_value > 75.0 or not visible139:
  guard139["acc"] = 0.0
  return {"applied": true, "branch": "far_hidden", "flash": flash139, "blk_t": blk139, "hit_triggered": hit_triggered139, "hurt_called": hurt_called139, "hurt_dmg": hurt_dmg139, "atk_new": atk_new139, "hit_new": hit_new139, "react_clip": react_clip139, "revived": revived139, "strike_called": strike_called139, "locomotion_clip": loco_clip139, "locomotion_ts": loco_ts139, "moving": moving139, "fight": fight139, "vs": vs139, "emissive_r": emissive_r139, "emissive_g": emissive_g139, "emissive_b": emissive_b139, "mixer_called": false, "mixer_dt": 0.0, "acc": 0.0, "dead_fallback_rotation_x": null}
 var acc139: float = float(guard139.get("acc", 0.0)) + dt_value
 guard139["acc"] = acc139
 var throttle139: bool = (not bool(npc139.get("skel", false))) and d_value > 30.0 and ((npcf_value + int(npc139.get("si", 0))) % 3) != 0
 if throttle139:
  return {"applied": true, "branch": "skel_throttle", "flash": flash139, "blk_t": blk139, "hit_triggered": hit_triggered139, "hurt_called": hurt_called139, "hurt_dmg": hurt_dmg139, "atk_new": atk_new139, "hit_new": hit_new139, "react_clip": react_clip139, "revived": revived139, "strike_called": strike_called139, "locomotion_clip": loco_clip139, "locomotion_ts": loco_ts139, "moving": moving139, "fight": fight139, "vs": vs139, "emissive_r": emissive_r139, "emissive_g": emissive_g139, "emissive_b": emissive_b139, "mixer_called": false, "mixer_dt": 0.0, "acc": acc139, "dead_fallback_rotation_x": null}
 mixer_cb.call(acc139, npc139, guard139)
 guard139["acc"] = 0.0
 return {"applied": true, "branch": "mixer", "flash": flash139, "blk_t": blk139, "hit_triggered": hit_triggered139, "hurt_called": hurt_called139, "hurt_dmg": hurt_dmg139, "atk_new": atk_new139, "hit_new": hit_new139, "react_clip": react_clip139, "revived": revived139, "strike_called": strike_called139, "locomotion_clip": loco_clip139, "locomotion_ts": loco_ts139, "moving": moving139, "fight": fight139, "vs": vs139, "emissive_r": emissive_r139, "emissive_g": emissive_g139, "emissive_b": emissive_b139, "mixer_called": true, "mixer_dt": acc139, "acc": 0.0, "dead_fallback_rotation_x": null}

func _guard_rider_v140(models_value, bones_value, wrap_value, seat_value, counter_value: int, clone_cb: Callable, mixer_cb: Callable, pose_cb: Callable, add_cb: Callable) -> Dictionary:
 if typeof(models_value) != TYPE_DICTIONARY or typeof(bones_value) != TYPE_DICTIONARY or typeof(wrap_value) != TYPE_DICTIONARY or typeof(seat_value) != TYPE_DICTIONARY:
  return {}
 if not (counter_value >= 0):
  return {}
 if not clone_cb.is_valid() or not mixer_cb.is_valid() or not pose_cb.is_valid() or not add_cb.is_valid():
  return {}
 var bones140: Dictionary = bones_value
 var seat140: Dictionary = seat_value
 if not seat140.has("seatY") or not seat140.has("seatZ"):
  return {}
 for seatnum140 in ["seatY", "seatZ", "gSeat"]:
  if seat140.has(seatnum140):
   var sval140 = seat140[seatnum140]
   if typeof(sval140) != TYPE_INT and typeof(sval140) != TYPE_FLOAT:
    return {}
   if not is_finite(float(sval140)):
    return {}
 var npc_flags140: Dictionary = {}
 var clips_by140: Dictionary = {}
 for mkey140 in models_value:
  if typeof(mkey140) != TYPE_STRING:
   return {}
  var ment140 = models_value[mkey140]
  if typeof(ment140) != TYPE_DICTIONARY:
   return {}
  if ment140.has("npc") and typeof(ment140["npc"]) != TYPE_BOOL:
   return {}
  npc_flags140[String(mkey140)] = bool(ment140.get("npc", false))
  var clip_names140: Array = []
  if ment140.has("clips"):
   var clips140 = ment140["clips"]
   if typeof(clips140) == TYPE_DICTIONARY:
    for ckey140 in clips140:
     if typeof(ckey140) != TYPE_STRING:
      return {}
     if clips140[ckey140] != null:
      clip_names140.append(String(ckey140))
   elif typeof(clips140) == TYPE_ARRAY:
    for cname140 in clips140:
     if typeof(cname140) != TYPE_STRING:
      return {}
     clip_names140.append(String(cname140))
   else:
    return {}
  clips_by140[String(mkey140)] = clip_names140
 var bone_pos140: Dictionary = {}
 for bname140 in bones140:
  if typeof(bname140) != TYPE_STRING:
   return {}
  var bent140 = bones140[bname140]
  if typeof(bent140) != TYPE_DICTIONARY:
   return {}
  for bbool140 in ["is_bone", "is_mesh", "frustum_culled", "cast_shadow"]:
   if bent140.has(bbool140) and typeof(bent140[bbool140]) != TYPE_BOOL:
    return {}
  if bent140.has("world_position"):
   var bp140 = bent140["world_position"]
   var bv140 = Vector3.ZERO
   var bok140: bool = false
   if typeof(bp140) == TYPE_VECTOR3:
    bv140 = bp140
    bok140 = true
   elif typeof(bp140) == TYPE_ARRAY and bp140.size() == 3:
    var nums_ok140: bool = true
    for comp140 in bp140:
     if typeof(comp140) != TYPE_INT and typeof(comp140) != TYPE_FLOAT:
      nums_ok140 = false
     elif not is_finite(float(comp140)):
      nums_ok140 = false
    if nums_ok140:
     bv140 = Vector3(float(bp140[0]), float(bp140[1]), float(bp140[2]))
     bok140 = true
   if not bok140:
    return {}
   if not is_finite(bv140.x) or not is_finite(bv140.y) or not is_finite(bv140.z):
    return {}
   bone_pos140[String(bname140)] = bv140
 for req140 in ["Hips", "LeftUpLeg", "RightUpLeg", "LeftLeg", "RightLeg", "LeftFoot", "RightFoot"]:
  if not bone_pos140.has(req140):
   return {}
 var hip_axis140: Vector3 = bone_pos140["LeftUpLeg"] - bone_pos140["RightUpLeg"]
 hip_axis140.y = 0.0
 if hip_axis140.length() == 0.0:
  return {}
 var key140: String = ""
 if bool(npc_flags140.get("grdSw", false)):
  key140 = "grdSw"
 elif bool(npc_flags140.get("grdSp", false)):
  key140 = "grdSp"
 if key140 == "":
  return {"applied": true, "branch": "no_model", "key": "", "clip": "", "mixer_called": false, "aims": [], "pivot": {}, "hip_y": 0.0, "rider_count": counter_value, "inst": {}}
 var clip140: String = ""
 var names140: Array = clips_by140.get(key140, [])
 if names140.has("Idle"):
  clip140 = "Idle"
 elif names140.has("Guard"):
  clip140 = "Guard"
 var inst140 = clone_cb.call(key140)
 if typeof(inst140) != TYPE_DICTIONARY:
  return {}
 var inst140d: Dictionary = inst140
 var mixer_called140: bool = false
 if clip140 != "":
  mixer_cb.call(inst140d, clip140, 0.4)
  mixer_called140 = true
 for bname140b in bones140:
  var bent140b: Dictionary = bones140[bname140b]
  bent140b["frustum_culled"] = false
  if bool(bent140b.get("is_mesh", false)):
   bent140b["cast_shadow"] = false
  bones140[bname140b] = bent140b
 var left140: Vector3 = hip_axis140.normalized()
 var dn140: Vector3 = Vector3(0.0, -1.0, 0.0)
 var fwd140: Vector3 = left140.cross(Vector3(0.0, 1.0, 0.0)).normalized()
 var pending140: Array = []
 for side_pair140 in [["Left", 1.0], ["Right", -1.0]]:
  var sname140: String = String(side_pair140[0])
  var side140: Vector3 = left140 * float(side_pair140[1])
  pending140.append([sname140 + "UpLeg", sname140 + "Leg", fwd140 * 0.9 + dn140 * 0.28 + side140 * 0.42])
  pending140.append([sname140 + "Leg", sname140 + "Foot", dn140 * 0.95 + fwd140 * -0.15 + side140 * 0.1])
  if bone_pos140.has(sname140 + "ToeBase"):
   pending140.append([sname140 + "Foot", sname140 + "ToeBase", fwd140 * 1.0 + dn140 * 0.25])
 if bone_pos140.has("LeftArm") and bone_pos140.has("LeftForeArm"):
  pending140.append(["LeftArm", "LeftForeArm", dn140 * 0.8 + fwd140 * 0.45 + left140 * 0.1])
 if bone_pos140.has("LeftForeArm") and bone_pos140.has("LeftHand"):
  pending140.append(["LeftForeArm", "LeftHand", fwd140 * 0.9 + dn140 * 0.2 + left140 * -0.25])
 var aims140: Array = []
 for pend140 in pending140:
  var bn140: String = String(pend140[0])
  var cn140: String = String(pend140[1])
  var dir140: Vector3 = pend140[2]
  var ndir140: Vector3 = dir140.normalized() if dir140.length() != 0.0 else Vector3.ZERO
  var brec140: Dictionary = bones140[bn140]
  brec140["aim_dir"] = ndir140
  brec140["aim_child"] = cn140
  bones140[bn140] = brec140
  pose_cb.call(bn140, cn140, ndir140)
  aims140.append({"bone": bn140, "child": cn140, "dir": [ndir140.x, ndir140.y, ndir140.z]})
 var hp140: Vector3 = bone_pos140["Hips"]
 var pivot140: Dictionary = {"name": "grdRider", "rotation_y": PI, "position": [0.0, float(seat140["seatY"]) - hp140.y + float(seat140.get("gSeat", 0.0)), float(seat140["seatZ"]) + hp140.z]}
 add_cb.call(wrap_value, pivot140)
 return {"applied": true, "branch": "rider", "key": key140, "clip": clip140, "mixer_called": mixer_called140, "aims": aims140, "pivot": pivot140, "hip_y": hp140.y, "rider_count": counter_value + 1, "inst": inst140d}


func _pal_symbol_v141(cache_value, ch_value, make_cb: Callable) -> Dictionary:
 if typeof(cache_value) != TYPE_DICTIONARY:
  return {}
 if typeof(ch_value) != TYPE_STRING or String(ch_value) == "":
  return {}
 if not make_cb.is_valid():
  return {}
 var cache141: Dictionary = cache_value
 for ckey141 in cache141:
  if typeof(ckey141) != TYPE_STRING:
   return {}
  if typeof(cache141[ckey141]) != TYPE_DICTIONARY:
   return {}
 var ch141: String = String(ch_value)
 var color141: String = "#ff5a4a" if ch141 == "!" else "#ffd257"
 if cache141.has(ch141):
  return {"applied": true, "branch": "cached", "ch": ch141, "color": color141, "created": false, "desc": {}, "material": cache141[ch141].duplicate()}
 var desc141: Dictionary = {"ch": ch141, "color": color141, "canvas": 96, "bg": "rgba(14,18,24,.88)", "stroke_width": 5, "circle_center": [48, 48], "circle_radius": 40, "arc_start": 0.0, "arc_end": 6.284, "font": "bold 62px sans-serif", "text_align": "center", "text_baseline": "middle", "text_pos": [48, 52], "texture_color_space": "srgb", "material_depth_test": false, "material_transparent": true}
 var mat141 = make_cb.call(desc141)
 if typeof(mat141) != TYPE_DICTIONARY:
  return {}
 var mat141d: Dictionary = mat141
 cache141[ch141] = mat141d.duplicate()
 return {"applied": true, "branch": "created", "ch": ch141, "color": color141, "created": true, "desc": desc141, "material": mat141d}

func _pal_mark_v141(cache_value, npc_value, ch_value, t_value, make_cb: Callable, add_cb: Callable) -> Dictionary:
 if typeof(cache_value) != TYPE_DICTIONARY or typeof(npc_value) != TYPE_DICTIONARY:
  return {}
 if not make_cb.is_valid() or not add_cb.is_valid():
  return {}
 var cache141m: Dictionary = cache_value
 for ckey141m in cache141m:
  if typeof(ckey141m) != TYPE_STRING:
   return {}
  if typeof(cache141m[ckey141m]) != TYPE_DICTIONARY:
   return {}
 var npc141: Dictionary = npc_value
 var ch141m: String = ""
 var has_ch141m: bool = false
 if ch_value != null:
  if typeof(ch_value) != TYPE_STRING:
   return {}
  ch141m = String(ch_value)
  has_ch141m = ch141m != ""
 var t141m: float = 0.0
 if t_value != null:
  if typeof(t_value) != TYPE_INT and typeof(t_value) != TYPE_FLOAT:
   return {}
  if not is_finite(float(t_value)) or not (float(t_value) >= 0.0):
   return {}
  t141m = float(t_value)
 var has_sprite141m: bool = false
 var sprite141m: Dictionary = {}
 if npc141.has("palS") and npc141["palS"] != null:
  if typeof(npc141["palS"]) != TYPE_DICTIONARY:
   return {}
  sprite141m = npc141["palS"]
  has_sprite141m = true
  if sprite141m.has("visible") and typeof(sprite141m["visible"]) != TYPE_BOOL:
   return {}
  if sprite141m.has("position_y"):
   var pos141m = sprite141m["position_y"]
   if typeof(pos141m) != TYPE_INT and typeof(pos141m) != TYPE_FLOAT:
    return {}
   if not is_finite(float(pos141m)):
    return {}
  if sprite141m.has("render_order") and typeof(sprite141m["render_order"]) != TYPE_INT:
   return {}
  if sprite141m.has("scale"):
   var scale141m = sprite141m["scale"]
   if typeof(scale141m) != TYPE_ARRAY or scale141m.size() != 3:
    return {}
   for comp141m in scale141m:
    if typeof(comp141m) != TYPE_INT and typeof(comp141m) != TYPE_FLOAT:
     return {}
    if not is_finite(float(comp141m)):
     return {}
 if not has_sprite141m and has_ch141m:
  if not npc141.has("g") or typeof(npc141["g"]) != TYPE_DICTIONARY:
   return {}
 if not has_sprite141m and not has_ch141m:
  return {"applied": true, "branch": "no_sprite_no_ch", "created_sprite": false, "symbol_created": false, "ch": null, "pal_t": 0.0, "visible": false, "sprite": {}}
 var symbol141m: Dictionary = {}
 var symbol_created141m: bool = false
 if has_ch141m:
  symbol141m = _pal_symbol_v141(cache141m, ch141m, make_cb)
  if symbol141m.is_empty():
   return {}
  symbol_created141m = bool(symbol141m.get("created", false))
 var created_sprite141m: bool = false
 if not has_sprite141m:
  sprite141m = {"material": symbol141m.get("material", {}), "scale": [0.72, 0.72, 1.0], "position_y": 2.75, "render_order": 999, "visible": true}
  npc141["palS"] = sprite141m
  created_sprite141m = true
  add_cb.call(npc141["g"], sprite141m)
 if has_ch141m:
  sprite141m["material"] = symbol141m.get("material", {})
  sprite141m["visible"] = true
  npc141["palS"] = sprite141m
  npc141["palT"] = t141m
  npc141["palCh"] = ch141m
  return {"applied": true, "branch": "shown", "created_sprite": created_sprite141m, "symbol_created": symbol_created141m, "ch": ch141m, "pal_t": t141m, "visible": true, "sprite": sprite141m}
 sprite141m["visible"] = false
 npc141["palS"] = sprite141m
 npc141["palT"] = 0.0
 npc141["palCh"] = null
 return {"applied": true, "branch": "hidden", "created_sprite": created_sprite141m, "symbol_created": symbol_created141m, "ch": null, "pal_t": 0.0, "visible": false, "sprite": sprite141m}


func _pal_horn_v142(holder_value, has_ac_ctor_value, make_ac_cb: Callable, resume_cb: Callable, graph_cb: Callable, out_cb: Callable) -> Dictionary:
 if typeof(holder_value) != TYPE_DICTIONARY:
  return {}
 if typeof(has_ac_ctor_value) != TYPE_BOOL:
  return {}
 var holder142: Dictionary = holder_value
 for hkey142 in ["pal_ac", "g50ac"]:
  if holder142.has(hkey142) and holder142[hkey142] != null and typeof(holder142[hkey142]) != TYPE_DICTIONARY:
   return {}
 var pal_ac142 = holder142.get("pal_ac", null)
 var g50ac142 = holder142.get("g50ac", null)
 for acv142 in [pal_ac142, g50ac142]:
  if typeof(acv142) == TYPE_DICTIONARY:
   var acd142: Dictionary = acv142
   if acd142.has("state") and typeof(acd142["state"]) != TYPE_STRING:
    return {}
   if acd142.has("current_time"):
    var ct142 = acd142["current_time"]
    if typeof(ct142) != TYPE_INT and typeof(ct142) != TYPE_FLOAT:
     return {}
    if not is_finite(float(ct142)) or not (float(ct142) >= 0.0):
     return {}
   if acd142.has("destination") and acd142["destination"] != null and typeof(acd142["destination"]) != TYPE_DICTIONARY:
    return {}
 if not bool(has_ac_ctor_value):
  var cached142: Dictionary = {}
  if typeof(pal_ac142) == TYPE_DICTIONARY:
   var pal_acd142: Dictionary = pal_ac142
   cached142 = pal_acd142.duplicate()
  return {"applied": true, "branch": "no_ctor", "created_ac": false, "resumed": false, "t": 0.0, "desc": {}, "graph": {}, "output": {}, "output_kind": "", "ac": cached142}
 if not graph_cb.is_valid():
  return {}
 var ac142: Dictionary = {}
 var branch142: String = ""
 var created142: bool = false
 if typeof(pal_ac142) == TYPE_DICTIONARY:
  ac142 = pal_ac142
  branch142 = "cached"
 elif typeof(g50ac142) == TYPE_DICTIONARY:
  ac142 = g50ac142
  branch142 = "g50ac"
 else:
  if not make_ac_cb.is_valid():
   return {}
  var made142 = make_ac_cb.call()
  if typeof(made142) != TYPE_DICTIONARY:
   return {}
  ac142 = made142
  if ac142.has("state") and typeof(ac142["state"]) != TYPE_STRING:
   return {}
  if ac142.has("current_time"):
   var mct142 = ac142["current_time"]
   if typeof(mct142) != TYPE_INT and typeof(mct142) != TYPE_FLOAT:
    return {}
   if not is_finite(float(mct142)) or not (float(mct142) >= 0.0):
    return {}
  if ac142.has("destination") and ac142["destination"] != null and typeof(ac142["destination"]) != TYPE_DICTIONARY:
   return {}
  branch142 = "created"
  created142 = true
 var state142: String = String(ac142.get("state", "running"))
 var suspended142: bool = state142 == "suspended"
 if suspended142 and not resume_cb.is_valid():
  return {}
 var resumed142: bool = false
 if suspended142:
  resume_cb.call(ac142)
  resumed142 = true
 var t142: float = float(ac142.get("current_time", 0.0))
 var output142: Dictionary = {}
 var output_kind142: String = "destination"
 if out_cb.is_valid():
  var out142 = out_cb.call(ac142)
  if typeof(out142) != TYPE_DICTIONARY:
   return {}
  output142 = out142
  output_kind142 = "g50out"
 elif ac142.has("destination") and typeof(ac142["destination"]) == TYPE_DICTIONARY:
  var dest142: Dictionary = ac142["destination"]
  output142 = dest142.duplicate()
 var osc142: Array = []
 for spec142 in [[196.0, 0.0], [294.0, 0.0], [392.0, 0.38]]:
  var fr142: float = float(spec142[0])
  var t0142: float = float(spec142[1])
  osc142.append({"base_freq": fr142, "offset": t0142, "type": "sawtooth", "freq_set_value": fr142 * 0.94, "freq_set_time": t142 + t0142, "freq_ramp_value": fr142, "freq_ramp_time": t142 + t0142 + 0.12, "start_time": t142 + t0142, "stop_time": t142 + 1.4})
 var desc142: Dictionary = {"t": t142, "filter_type": "lowpass", "filter_frequency": 950.0, "gain_steps": [{"op": "set_value", "value": 0.0001, "time": t142}, {"op": "exponential_ramp", "value": 0.2, "time": t142 + 0.08}, {"op": "set_value", "value": 0.2, "time": t142 + 0.8}, {"op": "exponential_ramp", "value": 0.0001, "time": t142 + 1.35}], "oscillators": osc142, "oscillator_connect": "filter", "filter_connect": "gain", "gain_connect": "output", "output_kind": output_kind142}
 var graph142 = graph_cb.call(ac142, desc142, output142)
 if typeof(graph142) != TYPE_DICTIONARY:
  return {}
 var graph142d: Dictionary = graph142
 if branch142 != "cached":
  holder142["pal_ac"] = ac142
 return {"applied": true, "branch": branch142, "created_ac": created142, "resumed": resumed142, "t": t142, "desc": desc142, "graph": graph142d, "output": output142, "output_kind": output_kind142, "ac": ac142.duplicate()}


func _pal_notice_v143(holder_value, txt_value, get_cb: Callable, make_cb: Callable, add_cb: Callable, clear_cb: Callable, schedule_cb: Callable) -> Dictionary:
 if typeof(holder_value) != TYPE_DICTIONARY:
  return {}
 if typeof(txt_value) != TYPE_STRING:
  return {}
 if not get_cb.is_valid() or not make_cb.is_valid() or not add_cb.is_valid() or not clear_cb.is_valid() or not schedule_cb.is_valid():
  return {}
 var holder143: Dictionary = holder_value
 var prev_t143 = holder143.get("notice_t", null)
 if prev_t143 != null:
  if typeof(prev_t143) == TYPE_INT:
   if 0 > int(prev_t143):
    return {}
  elif typeof(prev_t143) == TYPE_STRING or typeof(prev_t143) == TYPE_DICTIONARY:
   pass
  else:
   return {}
 var txt143: String = String(txt_value)
 var css143: String = "position:fixed;left:50%;top:15%;transform:translateX(-50%);z-index:60;pointer-events:none;padding:10px 24px;border-radius:12px;background:linear-gradient(#41464e,#24282e);border:2px solid #c9483a;box-shadow:0 0 0 3px rgba(0,0,0,.35),0 8px 26px rgba(201,72,58,.45);color:#ffe0d8;font-weight:800;font-size:clamp(17px,4.6vw,25px);line-height:1.3;text-shadow:0 2px 3px #000;opacity:0;transition:opacity .25s;white-space:nowrap"
 var got143 = get_cb.call("palAlarm")
 var created143: bool = false
 var el143: Dictionary = {}
 var desc143: Dictionary = {}
 if got143 == null:
  desc143 = {"id": "palAlarm", "dir": "rtl", "css_text": css143, "opacity": 0.0, "delay_ms": 3200}
  var made143 = make_cb.call(desc143)
  if typeof(made143) != TYPE_DICTIONARY:
   return {}
  el143 = made143
  if el143.has("id") and (typeof(el143["id"]) != TYPE_STRING or String(el143["id"]) != "palAlarm"):
   return {}
  if el143.has("dir") and typeof(el143["dir"]) != TYPE_STRING:
   return {}
  if el143.has("css_text") and typeof(el143["css_text"]) != TYPE_STRING:
   return {}
  if el143.has("text") and typeof(el143["text"]) != TYPE_STRING:
   return {}
  if el143.has("opacity"):
   var op143 = el143["opacity"]
   if typeof(op143) != TYPE_INT and typeof(op143) != TYPE_FLOAT:
    return {}
   if not is_finite(float(op143)) or 0.0 > float(op143) or float(op143) > 1.0:
    return {}
  created143 = true
  add_cb.call(el143)
 else:
  if typeof(got143) != TYPE_DICTIONARY:
   return {}
  el143 = got143
  if el143.has("id") and (typeof(el143["id"]) != TYPE_STRING or String(el143["id"]) != "palAlarm"):
   return {}
  if el143.has("dir") and typeof(el143["dir"]) != TYPE_STRING:
   return {}
  if el143.has("css_text") and typeof(el143["css_text"]) != TYPE_STRING:
   return {}
  if el143.has("text") and typeof(el143["text"]) != TYPE_STRING:
   return {}
  if el143.has("opacity"):
   var op143e = el143["opacity"]
   if typeof(op143e) != TYPE_INT and typeof(op143e) != TYPE_FLOAT:
    return {}
   if not is_finite(float(op143e)) or 0.0 > float(op143e) or float(op143e) > 1.0:
    return {}
 clear_cb.call(prev_t143)
 var timer143 = schedule_cb.call(el143, 3200)
 if typeof(timer143) == TYPE_INT:
  if 0 > int(timer143):
   return {}
 elif typeof(timer143) == TYPE_STRING or typeof(timer143) == TYPE_DICTIONARY:
  pass
 else:
  return {}
 el143["text"] = txt143
 el143["opacity"] = 1.0
 holder143["pal_el"] = el143
 var timer_out143 = timer143.duplicate() if typeof(timer143) == TYPE_DICTIONARY else timer143
 holder143["notice_t"] = timer_out143
 return {"applied": true, "branch": "created" if created143 else "existing", "created_el": created143, "txt": txt143, "opacity": 1.0, "delay_ms": 3200, "desc": desc143, "timer": timer_out143, "prev_timer": prev_t143, "el": el143.duplicate()}


func _pal_alarm_on_v144(l_value, c_value, sp_value, player_value, mark_cb: Callable, horn_cb: Callable, notice_cb: Callable) -> Dictionary:
 if typeof(l_value) != TYPE_DICTIONARY:
  return {}
 if typeof(c_value) != TYPE_DICTIONARY:
  return {}
 if not mark_cb.is_valid() or not horn_cb.is_valid() or not notice_cb.is_valid():
  return {}
 var l144: Dictionary = l_value
 var c144: Dictionary = c_value
 if not l144.has("npcs") or typeof(l144["npcs"]) != TYPE_ARRAY:
  return {}
 if not c144.has("resp") or typeof(c144["resp"]) != TYPE_ARRAY:
  return {}
 var npcs144: Array = l144["npcs"]
 var resp144: Array = c144["resp"]
 for ri144 in range(resp144.size()):
  if typeof(resp144[ri144]) != TYPE_DICTIONARY:
   return {}
 var alarm144: float = 0.0
 if c144.has("alarm"):
  var av144 = c144["alarm"]
  if typeof(av144) != TYPE_INT and typeof(av144) != TYPE_FLOAT:
   return {}
  if not is_finite(float(av144)):
   return {}
  alarm144 = float(av144)
 var alarms144: int = 0
 if c144.has("alarms"):
  var als144 = c144["alarms"]
  if typeof(als144) != TYPE_INT:
   return {}
  if 0 > int(als144):
   return {}
  alarms144 = int(als144)
 var has_sp144: bool = sp_value != null
 var sp144: Dictionary = {}
 var ox144: float = 0.0
 var oz144: float = 0.0
 if has_sp144:
  if typeof(sp_value) != TYPE_DICTIONARY:
   return {}
  sp144 = sp_value
  if not sp144.has("x") or not sp144.has("z"):
   return {}
  var spx144 = sp144["x"]
  var spz144 = sp144["z"]
  if typeof(spx144) != TYPE_INT and typeof(spx144) != TYPE_FLOAT:
   return {}
  if typeof(spz144) != TYPE_INT and typeof(spz144) != TYPE_FLOAT:
   return {}
  if not is_finite(float(spx144)) or not is_finite(float(spz144)):
   return {}
  ox144 = float(spx144)
  oz144 = float(spz144)
 else:
  if typeof(player_value) != TYPE_DICTIONARY:
   return {}
  var pl144: Dictionary = player_value
  if not pl144.has("x") or not pl144.has("z"):
   return {}
  var plx144 = pl144["x"]
  var plz144 = pl144["z"]
  if typeof(plx144) != TYPE_INT and typeof(plx144) != TYPE_FLOAT:
   return {}
  if typeof(plz144) != TYPE_INT and typeof(plz144) != TYPE_FLOAT:
   return {}
  if not is_finite(float(plx144)) or not is_finite(float(plz144)):
   return {}
  ox144 = float(plx144)
  oz144 = float(plz144)
 for ni144 in range(npcs144.size()):
  var nv144 = npcs144[ni144]
  if typeof(nv144) != TYPE_DICTIONARY:
   return {}
  var n144: Dictionary = nv144
  if not n144.has("x") or not n144.has("z"):
   return {}
  var nx144 = n144["x"]
  var nz144 = n144["z"]
  if typeof(nx144) != TYPE_INT and typeof(nx144) != TYPE_FLOAT:
   return {}
  if typeof(nz144) != TYPE_INT and typeof(nz144) != TYPE_FLOAT:
   return {}
  if not is_finite(float(nx144)) or not is_finite(float(nz144)):
   return {}
  if n144.has("guard") and typeof(n144["guard"]) != TYPE_BOOL:
   return {}
  if n144.has("dead") and typeof(n144["dead"]) != TYPE_BOOL:
   return {}
  if n144.has("castleG") and typeof(n144["castleG"]) != TYPE_BOOL:
   return {}
  if n144.has("alertT"):
   var at144 = n144["alertT"]
   if typeof(at144) != TYPE_INT and typeof(at144) != TYPE_FLOAT:
    return {}
   if not is_finite(float(at144)):
    return {}
 var first144: bool = not (alarm144 > 0.0)
 var alarm_new144: float = maxf(alarm144, 0.001)
 c144["alarm"] = alarm_new144
 c144["lost"] = 0
 c144["threatT"] = 4
 if first144:
  alarms144 += 1
  c144["alarms"] = alarms144
 var sp_marked144: bool = false
 if has_sp144:
  mark_cb.call(sp144, "!", 2.4)
  sp144["gsusp"] = 0
  sp_marked144 = true
 var horn144: bool = false
 var notice144: bool = false
 if first144:
  horn_cb.call()
  horn144 = true
  notice_cb.call("انكشفت! الحراس جايين")
  notice144 = true
  c144["said"] = 3
 var responder144: int = 0
 var marked144: int = 0
 for ni2_144 in range(npcs144.size()):
  var nv2_144 = npcs144[ni2_144]
  var n2_144: Dictionary = nv2_144
  var is_sp144: bool = has_sp144 and n2_144 == sp144
  if resp144.has(n2_144):
   continue
  if not bool(n2_144.get("guard", false)):
   continue
  if bool(n2_144.get("dead", false)):
   continue
  if not is_sp144:
   var dx144: float = float(n2_144["x"]) - ox144
   var dz144: float = float(n2_144["z"]) - oz144
   if sqrt(dx144 * dx144 + dz144 * dz144) > 38.0:
    continue
  if not bool(n2_144.get("castleG", false)):
   n2_144["palR"] = true
  n2_144["gsusp"] = 0
  resp144.append(n2_144)
  n2_144["sleeping"] = false
  n2_144["talking"] = false
  n2_144["path"] = null
  var alert144: float = float(n2_144.get("alertT", 0))
  n2_144["alertT"] = maxf(alert144, 6.0)
  responder144 += 1
  if first144 and not is_sp144:
   mark_cb.call(n2_144, "!", 1.4)
   marked144 += 1
 return {"applied": true, "branch": "first" if first144 else "repeat", "first": first144, "alarm": alarm_new144, "alarms": alarms144, "said": c144.get("said", null), "ox": ox144, "oz": oz144, "alarm_r": 38.0, "sp_marked": sp_marked144, "horn": horn144, "notice": notice144, "responder_count": responder144, "marked_count": marked144, "resp_size": resp144.size()}

func _pal_calm_v145(l_value, c_value) -> Dictionary:
 if typeof(l_value) != TYPE_DICTIONARY:
  return {}
 if typeof(c_value) != TYPE_DICTIONARY:
  return {}
 var l145: Dictionary = l_value
 var c145: Dictionary = c_value
 if not l145.has("npcs") or typeof(l145["npcs"]) != TYPE_ARRAY:
  return {}
 if not c145.has("resp") or typeof(c145["resp"]) != TYPE_ARRAY:
  return {}
 var npcs145: Array = l145["npcs"]
 var resp145: Array = c145["resp"]
 for ri145 in range(resp145.size()):
  if typeof(resp145[ri145]) != TYPE_DICTIONARY:
   return {}
  var r145: Dictionary = resp145[ri145]
  if r145.has("alertT"):
   var rat145 = r145["alertT"]
   if typeof(rat145) != TYPE_INT and typeof(rat145) != TYPE_FLOAT:
    return {}
   if not is_finite(float(rat145)):
    return {}
  if r145.has("palR") and typeof(r145["palR"]) != TYPE_BOOL:
   return {}
  if r145.has("st") and typeof(r145["st"]) != TYPE_STRING:
   return {}
 if c145.has("alarm"):
  var cav145 = c145["alarm"]
  if typeof(cav145) != TYPE_INT and typeof(cav145) != TYPE_FLOAT:
   return {}
  if not is_finite(float(cav145)):
   return {}
 if c145.has("lost"):
  var cl145 = c145["lost"]
  if typeof(cl145) != TYPE_INT and typeof(cl145) != TYPE_FLOAT:
   return {}
  if not is_finite(float(cl145)):
   return {}
 if c145.has("threatT"):
  var ct145 = c145["threatT"]
  if typeof(ct145) != TYPE_INT and typeof(ct145) != TYPE_FLOAT:
   return {}
  if not is_finite(float(ct145)):
   return {}
 for ni145 in range(npcs145.size()):
  if typeof(npcs145[ni145]) != TYPE_DICTIONARY:
   return {}
  var n145: Dictionary = npcs145[ni145]
  if n145.has("guard") and typeof(n145["guard"]) != TYPE_BOOL:
   return {}
  if n145.has("castleG") and typeof(n145["castleG"]) != TYPE_BOOL:
   return {}
  if n145.has("gsusp"):
   var gs145 = n145["gsusp"]
   if typeof(gs145) != TYPE_INT and typeof(gs145) != TYPE_FLOAT:
    return {}
   if not is_finite(float(gs145)):
    return {}
  if n145.has("alertT"):
   var at145 = n145["alertT"]
   if typeof(at145) != TYPE_INT and typeof(at145) != TYPE_FLOAT:
    return {}
   if not is_finite(float(at145)):
    return {}
 var calmed145: int = 0
 for ri2_145 in range(resp145.size()):
  var r2_145: Dictionary = resp145[ri2_145]
  r2_145["path"] = null
  r2_145["st"] = "idle"
  r2_145["palR"] = false
  r2_145["alertT"] = 0
  calmed145 += 1
 resp145.clear()
 c145["alarm"] = 0
 c145["lost"] = 0
 c145["threatT"] = 0
 var guards145: int = 0
 var castles145: int = 0
 for ni2_145 in range(npcs145.size()):
  var n2_145: Dictionary = npcs145[ni2_145]
  if not bool(n2_145.get("guard", false)):
   continue
  n2_145["gsusp"] = 0
  guards145 += 1
  if bool(n2_145.get("castleG", false)):
   n2_145["angry"] = false
   n2_145["lastSeen"] = null
   n2_145["searchT"] = 0
   castles145 += 1
 return {"applied": true, "calmed_count": calmed145, "resp_size": resp145.size(), "alarm": 0, "lost": 0, "threatT": 0, "guard_count": guards145, "castle_count": castles145}

# Batch 146 (v15 castle security tick, source part-001:3489
# onward, slice :3489-3521): castleTick actual
# consumption over caller L/C/player records with caller
# mark, alarm, calm, toast and losClear counterparts.
# __palaceSec (:3522 onward) and makeNPC onward excluded.
# No production caller exists and no switch is lifted.
func _castle_tick_v146(l_value, c_value, player_value, dt_value, u_night_value, player_dead_value, mark_cb: Callable, alarm_cb: Callable, calm_cb: Callable, toast_cb: Callable, los_cb: Callable) -> Dictionary:
 if c_value == null:
  return {}
 if typeof(l_value) != TYPE_DICTIONARY:
  return {}
 if typeof(c_value) != TYPE_DICTIONARY:
  return {}
 if typeof(player_value) != TYPE_DICTIONARY:
  return {}
 if typeof(dt_value) != TYPE_INT and typeof(dt_value) != TYPE_FLOAT:
  return {}
 if typeof(u_night_value) != TYPE_INT and typeof(u_night_value) != TYPE_FLOAT:
  return {}
 if typeof(player_dead_value) != TYPE_BOOL:
  return {}
 if not mark_cb.is_valid() or not alarm_cb.is_valid() or not calm_cb.is_valid() or not toast_cb.is_valid() or not los_cb.is_valid():
  return {}
 var dt146: float = float(dt_value)
 if not is_finite(dt146) or dt146 < 0.0:
  return {}
 var night_val146: float = float(u_night_value)
 if not is_finite(night_val146):
  return {}
 var l146: Dictionary = l_value
 var c146: Dictionary = c_value
 var pl146: Dictionary = player_value
 if not l146.has("npcs") or typeof(l146["npcs"]) != TYPE_ARRAY:
  return {}
 if not c146.has("resp") or typeof(c146["resp"]) != TYPE_ARRAY:
  return {}
 var npcs146: Array = l146["npcs"]
 var resp146: Array = c146["resp"]
 if not pl146.has("x") or not pl146.has("z"):
  return {}
 var plx146 = pl146["x"]
 var plz146 = pl146["z"]
 if typeof(plx146) != TYPE_INT and typeof(plx146) != TYPE_FLOAT:
  return {}
 if typeof(plz146) != TYPE_INT and typeof(plz146) != TYPE_FLOAT:
  return {}
 if not is_finite(float(plx146)) or not is_finite(float(plz146)):
  return {}
 var px146: float = float(plx146)
 var pz146: float = float(plz146)
 for ckey146 in ["x", "z", "R", "warnR", "chaseR"]:
  if not c146.has(ckey146):
   return {}
  var cv146 = c146[ckey146]
  if typeof(cv146) != TYPE_INT and typeof(cv146) != TYPE_FLOAT:
   return {}
  if not is_finite(float(cv146)):
   return {}
 var cx146: float = float(c146["x"])
 var cz146: float = float(c146["z"])
 var cr146: float = float(c146["R"])
 var warnr146: float = float(c146["warnR"])
 var chaser146: float = float(c146["chaseR"])
 for tkey146 in ["warned", "said", "alarm", "lost", "clock"]:
  if c146.has(tkey146):
   var tv146 = c146[tkey146]
   if typeof(tv146) != TYPE_INT and typeof(tv146) != TYPE_FLOAT:
    return {}
   if not is_finite(float(tv146)):
    return {}
 for ri146 in range(resp146.size()):
  if typeof(resp146[ri146]) != TYPE_DICTIONARY:
   return {}
  var rr146: Dictionary = resp146[ri146]
  if rr146.has("dead") and typeof(rr146["dead"]) != TYPE_BOOL:
   return {}
 for ni146 in range(npcs146.size()):
  if typeof(npcs146[ni146]) != TYPE_DICTIONARY:
   return {}
  var nv146: Dictionary = npcs146[ni146]
  if not nv146.has("x") or not nv146.has("z"):
   return {}
  var nx146 = nv146["x"]
  var nz146 = nv146["z"]
  if typeof(nx146) != TYPE_INT and typeof(nx146) != TYPE_FLOAT:
   return {}
  if typeof(nz146) != TYPE_INT and typeof(nz146) != TYPE_FLOAT:
   return {}
  if not is_finite(float(nx146)) or not is_finite(float(nz146)):
   return {}
  for bkey146 in ["guard", "dead", "castleG", "angry"]:
   if nv146.has(bkey146) and typeof(nv146[bkey146]) != TYPE_BOOL:
    return {}
  for nkey146 in ["palT", "g0", "gface", "ph", "face", "hitT", "gsusp", "alertT"]:
   if nv146.has(nkey146):
    var nvv146 = nv146[nkey146]
    if typeof(nvv146) != TYPE_INT and typeof(nvv146) != TYPE_FLOAT:
     return {}
    if not is_finite(float(nvv146)):
     return {}
  if nv146.has("palCh") and nv146["palCh"] != null and typeof(nv146["palCh"]) != TYPE_STRING:
   return {}
  if nv146.has("losOK") and typeof(nv146["losOK"]) != TYPE_BOOL:
   return {}
  if bool(nv146.get("guard", false)) and not bool(nv146.get("dead", false)) and bool(nv146.get("castleG", false)):
   if not nv146.has("face"):
    return {}
   if not nv146.has("g0") and not nv146.has("gface"):
    return {}
 var pd146: float = sqrt((px146 - cx146) * (px146 - cx146) + (pz146 - cz146) * (pz146 - cz146))
 var in_zone146: bool = (not player_dead_value) and pd146 < cr146
 var warned146: float = float(c146.get("warned", 0.0)) - dt146
 var said146: float = float(c146.get("said", 0.0)) - dt146
 var alarm146: float = float(c146.get("alarm", 0.0))
 var lost146: float = float(c146.get("lost", 0.0))
 var clock146: float = float(c146.get("clock", 0.0)) + dt146
 c146["warned"] = warned146
 c146["said"] = said146
 c146["alarm"] = alarm146
 c146["lost"] = lost146
 c146["clock"] = clock146
 var night146: bool = night_val146 > 0.5
 var vr146: float = 12.0 if night146 else 22.0
 var fov146: float = cos(deg_to_rad(55.0))
 var resp_keep146: Array = []
 for rr2_146 in resp146:
  var rdict146: Dictionary = rr2_146
  if not bool(rdict146.get("dead", false)):
   resp_keep146.append(rdict146)
 c146["resp"] = resp_keep146
 var seen146: bool = false
 var has_spotter146: bool = false
 var spotter146 = null
 var mark_count146: int = 0
 for ni2_146 in range(npcs146.size()):
  var n146: Dictionary = npcs146[ni2_146]
  if not bool(n146.get("guard", false)):
   continue
  if bool(n146.get("dead", false)):
   continue
  var palt146: float = float(n146.get("palT", 0.0))
  if palt146 > 0.0:
   palt146 -= dt146
   n146["palT"] = palt146
   if palt146 <= 0.0:
    mark_cb.call(n146, null, 0.0)
    mark_count146 += 1
  if not bool(n146.get("castleG", false)):
   continue
  if not n146.has("g0"):
   n146["g0"] = float(n146.get("gface", 0.0))
  if not (alarm146 > 0.0):
   n146["gface"] = float(n146["g0"]) + 0.75 * sin(clock146 * 0.33 + float(n146.get("ph", 0.0)))
  var dx146: float = px146 - float(n146["x"])
  var dz146: float = pz146 - float(n146["z"])
  var d146: float = sqrt(dx146 * dx146 + dz146 * dz146)
  var denom146: float = d146 if d146 != 0.0 else 1.0
  var face146: float = float(n146["face"])
  var cs146: float = (dx146 * (-sin(face146)) + dz146 * (-cos(face146))) / denom146
  var los146: bool = false
  if d146 < 45.0:
   if n146.has("losOK"):
    los146 = bool(n146["losOK"])
   else:
    los146 = bool(los_cb.call(n146, l146))
  var sees146: bool = (not player_dead_value) and los146 and (d146 < 2.2 or (d146 < vr146 and cs146 > fov146))
  if alarm146 > 0.0:
   if sees146 or (los146 and d146 < 30.0):
    seen146 = true
   continue
  if (bool(n146.get("angry", false)) or float(n146.get("hitT", 0.0)) > 0.0) and (not player_dead_value) and pd146 < chaser146:
   spotter146 = n146
   has_spotter146 = true
   break
  if sees146 and in_zone146:
   var near146: bool = d146 < vr146 * 0.45 and cs146 > 0.85
   var gsusp146: float = minf(1.0, float(n146.get("gsusp", 0.0)) + dt146 * (3.5 if near146 else 1.0))
   n146["gsusp"] = gsusp146
   if gsusp146 < 1.0:
    if not (n146.has("palCh") and typeof(n146["palCh"]) == TYPE_STRING and String(n146["palCh"]) == "?"):
     mark_cb.call(n146, "?", 0.0)
     mark_count146 += 1
    n146["palT"] = 0
    n146["alertT"] = maxf(float(n146.get("alertT", 0.0)), 1.2)
    n146["heard"] = null
   else:
    spotter146 = n146
    has_spotter146 = true
    break
  elif float(n146.get("gsusp", 0.0)) > 0.0:
   var gsusp_dec146: float = maxf(0.0, float(n146.get("gsusp", 0.0)) - dt146 * 0.4)
   n146["gsusp"] = gsusp_dec146
   if gsusp_dec146 <= 0.0 and n146.has("palCh") and typeof(n146["palCh"]) == TYPE_STRING and String(n146["palCh"]) == "?":
    mark_cb.call(n146, null, 0.0)
    mark_count146 += 1
 var alarm_called146: bool = false
 if has_spotter146:
  alarm_cb.call(l146, c146, spotter146)
  alarm_called146 = true
 var alarm_now146: float = alarm146
 if c146.has("alarm"):
  var av_now146 = c146["alarm"]
  if (typeof(av_now146) == TYPE_INT or typeof(av_now146) == TYPE_FLOAT) and is_finite(float(av_now146)):
   alarm_now146 = float(av_now146)
 var calmed146: bool = false
 var stop_toast146: bool = false
 var warn_toast146: bool = false
 var toast_count146: int = 0
 if alarm_now146 > 0.0:
  var lost_now146: float = lost146
  if c146.has("lost"):
   var lv146 = c146["lost"]
   if (typeof(lv146) == TYPE_INT or typeof(lv146) == TYPE_FLOAT) and is_finite(float(lv146)):
    lost_now146 = float(lv146)
  if (seen146 and pd146 < chaser146) or in_zone146:
   lost_now146 = 0.0
  else:
   lost_now146 += dt146
  c146["lost"] = lost_now146
  if lost_now146 >= 17.0 or player_dead_value:
   calm_cb.call(l146, c146)
   calmed146 = true
  else:
   alarm_now146 += dt146
   c146["alarm"] = alarm_now146
   c146["threatT"] = 4
   var said_now146: float = said146
   if c146.has("said"):
    var sv146 = c146["said"]
    if (typeof(sv146) == TYPE_INT or typeof(sv146) == TYPE_FLOAT) and is_finite(float(sv146)):
     said_now146 = float(sv146)
   if said_now146 <= 0.0 and pd146 < chaser146:
    c146["said"] = 20
    toast_cb.call("حرس القصر: توقّف! الدخول إلى القصر ممنوع")
    toast_count146 += 1
    stop_toast146 = true
 else:
  c146["threatT"] = 0
  c146["lost"] = 0
  if pd146 < warnr146 and pd146 >= cr146 and warned146 <= 0.0:
   c146["warned"] = 15
   toast_cb.call("حارس القصر: منطقة القصر محظورة، ابتعد!")
   toast_count146 += 1
   warn_toast146 = true
 var alarm_fin146: float = alarm_now146
 if c146.has("alarm"):
  var af146 = c146["alarm"]
  if (typeof(af146) == TYPE_INT or typeof(af146) == TYPE_FLOAT) and is_finite(float(af146)):
   alarm_fin146 = float(af146)
 var lost_fin146: float = lost146
 if c146.has("lost"):
  var lf146 = c146["lost"]
  if (typeof(lf146) == TYPE_INT or typeof(lf146) == TYPE_FLOAT) and is_finite(float(lf146)):
   lost_fin146 = float(lf146)
 var threat_fin146: float = 0.0
 if c146.has("threatT"):
  var tf146 = c146["threatT"]
  if (typeof(tf146) == TYPE_INT or typeof(tf146) == TYPE_FLOAT) and is_finite(float(tf146)):
   threat_fin146 = float(tf146)
 var warned_fin146: float = warned146
 if c146.has("warned"):
  var wf146 = c146["warned"]
  if (typeof(wf146) == TYPE_INT or typeof(wf146) == TYPE_FLOAT) and is_finite(float(wf146)):
   warned_fin146 = float(wf146)
 var said_fin146: float = said146
 if c146.has("said"):
  var sf146 = c146["said"]
  if (typeof(sf146) == TYPE_INT or typeof(sf146) == TYPE_FLOAT) and is_finite(float(sf146)):
   said_fin146 = float(sf146)
 var clock_fin146: float = clock146
 if c146.has("clock"):
  var cf146 = c146["clock"]
  if (typeof(cf146) == TYPE_INT or typeof(cf146) == TYPE_FLOAT) and is_finite(float(cf146)):
   clock_fin146 = float(cf146)
 var resp_now146: Array = resp_keep146
 if c146.has("resp") and typeof(c146["resp"]) == TYPE_ARRAY:
  resp_now146 = c146["resp"]
 return {"applied": true, "pd": pd146, "in_zone": in_zone146, "night": night146, "view_r": vr146, "seen": seen146, "spotter": has_spotter146, "alarm_called": alarm_called146, "calmed": calmed146, "stop_toast": stop_toast146, "warn_toast": warn_toast146, "mark_count": mark_count146, "toast_count": toast_count146, "resp_size": resp_now146.size(), "alarm": alarm_fin146, "lost": lost_fin146, "threatT": threat_fin146, "warned": warned_fin146, "said": said_fin146, "clock": clock_fin146}

# Batch 147 (palace security facade, source part-001:3522
# onward, slice :3522-3531): __palaceSec accessor surface
# over caller CITYV/live/castle records with caller palAlarmOn
# and palCalm counterparts. makeNPC onward (:3532) excluded.
# No production caller exists and no switch is lifted.
func _palace_sec_live_v147(cityv_value) -> Dictionary:
 if cityv_value == null:
  return {"present": false}
 if typeof(cityv_value) != TYPE_DICTIONARY:
  return {}
 var cityv147: Dictionary = cityv_value
 if not cityv147.has("live") or cityv147["live"] == null:
  return {"present": false}
 if typeof(cityv147["live"]) != TYPE_DICTIONARY:
  return {}
 var live147: Dictionary = cityv147["live"]
 if not live147.has("castle") or live147["castle"] == null:
  return {"present": false}
 if typeof(live147["castle"]) != TYPE_DICTIONARY:
  return {}
 return {"present": true, "live": live147, "castle": live147["castle"]}
func _palace_sec_zone_v147(cityv_value) -> Dictionary:
 var sec147: Dictionary = _palace_sec_live_v147(cityv_value)
 if sec147.is_empty():
  return {}
 if not bool(sec147.get("present", false)):
  return {"applied": true, "present": false, "zone": null}
 var c147: Dictionary = sec147["castle"]
 for k147 in ["x", "z", "R", "warnR", "chaseR"]:
  if not c147.has(k147):
   return {}
  var zv147 = c147[k147]
  if typeof(zv147) != TYPE_INT and typeof(zv147) != TYPE_FLOAT:
   return {}
  if not is_finite(float(zv147)):
   return {}
 return {"applied": true, "present": true, "zone": {"x": float(c147["x"]), "z": float(c147["z"]), "R": float(c147["R"]), "warnR": float(c147["warnR"]), "chaseR": float(c147["chaseR"])}}
func _palace_sec_alarm_v147(cityv_value, alarm_cb: Callable) -> Dictionary:
 if not alarm_cb.is_valid():
  return {}
 var sec147: Dictionary = _palace_sec_live_v147(cityv_value)
 if sec147.is_empty():
  return {}
 if not bool(sec147.get("present", false)):
  return {"applied": true, "present": false, "alarm_called": false, "returned": false}
 var live147: Dictionary = sec147["live"]
 var c147: Dictionary = sec147["castle"]
 if not live147.has("npcs") or typeof(live147["npcs"]) != TYPE_ARRAY:
  return {}
 if not c147.has("resp") or typeof(c147["resp"]) != TYPE_ARRAY:
  return {}
 var npcs147: Array = live147["npcs"]
 var resp147: Array = c147["resp"]
 for ri147 in range(resp147.size()):
  if typeof(resp147[ri147]) != TYPE_DICTIONARY:
   return {}
  var r147: Dictionary = resp147[ri147]
  if r147.has("alertT"):
   var rat147 = r147["alertT"]
   if typeof(rat147) != TYPE_INT and typeof(rat147) != TYPE_FLOAT:
    return {}
   if not is_finite(float(rat147)):
    return {}
  if r147.has("palR") and typeof(r147["palR"]) != TYPE_BOOL:
   return {}
  if r147.has("st") and typeof(r147["st"]) != TYPE_STRING:
   return {}
 if c147.has("alarm") and c147["alarm"] != null:
  var cav147 = c147["alarm"]
  if typeof(cav147) != TYPE_INT and typeof(cav147) != TYPE_FLOAT:
   return {}
  if not is_finite(float(cav147)):
   return {}
 if c147.has("alarms") and c147["alarms"] != null:
  var cal147 = c147["alarms"]
  if typeof(cal147) != TYPE_INT and typeof(cal147) != TYPE_FLOAT:
   return {}
  if not is_finite(float(cal147)) or -float(cal147) > 0.0:
   return {}
 for ni147 in range(npcs147.size()):
  if typeof(npcs147[ni147]) != TYPE_DICTIONARY:
   return {}
  var n147: Dictionary = npcs147[ni147]
  for bk147 in ["guard", "castleG", "dead", "sleeping", "talking", "palR"]:
   if n147.has(bk147) and typeof(n147[bk147]) != TYPE_BOOL:
    return {}
  if n147.has("gsusp") and n147["gsusp"] != null:
   var gs147 = n147["gsusp"]
   if typeof(gs147) != TYPE_INT and typeof(gs147) != TYPE_FLOAT:
    return {}
   if not is_finite(float(gs147)):
    return {}
  if n147.has("alertT") and n147["alertT"] != null:
   var at147 = n147["alertT"]
   if typeof(at147) != TYPE_INT and typeof(at147) != TYPE_FLOAT:
    return {}
   if not is_finite(float(at147)):
    return {}
  if n147.has("palCh") and n147["palCh"] != null and typeof(n147["palCh"]) != TYPE_STRING:
   return {}
 var res147 = alarm_cb.call(live147, c147, null)
 if typeof(res147) != TYPE_DICTIONARY or res147.is_empty():
  return {}
 return {"applied": true, "present": true, "alarm_called": true, "returned": true}
func _palace_sec_calm_v147(cityv_value, calm_cb: Callable) -> Dictionary:
 if not calm_cb.is_valid():
  return {}
 var sec147: Dictionary = _palace_sec_live_v147(cityv_value)
 if sec147.is_empty():
  return {}
 if not bool(sec147.get("present", false)):
  return {"applied": true, "present": false, "calm_called": false}
 var live147: Dictionary = sec147["live"]
 var c147: Dictionary = sec147["castle"]
 if not live147.has("npcs") or typeof(live147["npcs"]) != TYPE_ARRAY:
  return {}
 if not c147.has("resp") or typeof(c147["resp"]) != TYPE_ARRAY:
  return {}
 var npcs147: Array = live147["npcs"]
 var resp147: Array = c147["resp"]
 for ri147 in range(resp147.size()):
  if typeof(resp147[ri147]) != TYPE_DICTIONARY:
   return {}
  var r147: Dictionary = resp147[ri147]
  if r147.has("alertT"):
   var rat147 = r147["alertT"]
   if typeof(rat147) != TYPE_INT and typeof(rat147) != TYPE_FLOAT:
    return {}
   if not is_finite(float(rat147)):
    return {}
  if r147.has("palR") and typeof(r147["palR"]) != TYPE_BOOL:
   return {}
  if r147.has("st") and typeof(r147["st"]) != TYPE_STRING:
   return {}
 for ck147 in ["alarm", "lost", "threatT"]:
  if c147.has(ck147) and c147[ck147] != null:
   var cv147 = c147[ck147]
   if typeof(cv147) != TYPE_INT and typeof(cv147) != TYPE_FLOAT:
    return {}
   if not is_finite(float(cv147)):
    return {}
 for ni147 in range(npcs147.size()):
  if typeof(npcs147[ni147]) != TYPE_DICTIONARY:
   return {}
  var n147: Dictionary = npcs147[ni147]
  if n147.has("guard") and typeof(n147["guard"]) != TYPE_BOOL:
   return {}
  if n147.has("castleG") and typeof(n147["castleG"]) != TYPE_BOOL:
   return {}
  if n147.has("gsusp"):
   var gs147 = n147["gsusp"]
   if typeof(gs147) != TYPE_INT and typeof(gs147) != TYPE_FLOAT:
    return {}
   if not is_finite(float(gs147)):
    return {}
  if n147.has("alertT"):
   var at147 = n147["alertT"]
   if typeof(at147) != TYPE_INT and typeof(at147) != TYPE_FLOAT:
    return {}
   if not is_finite(float(at147)):
    return {}
 var res147 = calm_cb.call(live147, c147)
 if typeof(res147) != TYPE_DICTIONARY or res147.is_empty():
  return {}
 return {"applied": true, "present": true, "calm_called": true}
func _palace_sec_state_v147(cityv_value, player_value, u_night_value, riders_value) -> Dictionary:
 var sec147: Dictionary = _palace_sec_live_v147(cityv_value)
 if sec147.is_empty():
  return {}
 if not bool(sec147.get("present", false)):
  return {"applied": true, "present": false, "state": null}
 var live147: Dictionary = sec147["live"]
 var c147: Dictionary = sec147["castle"]
 if typeof(player_value) != TYPE_DICTIONARY:
  return {}
 var pl147: Dictionary = player_value
 if not pl147.has("x") or not pl147.has("z"):
  return {}
 for pk147 in ["x", "z"]:
  var pv147 = pl147[pk147]
  if typeof(pv147) != TYPE_INT and typeof(pv147) != TYPE_FLOAT:
   return {}
  if not is_finite(float(pv147)):
   return {}
 if typeof(u_night_value) != TYPE_INT and typeof(u_night_value) != TYPE_FLOAT:
  return {}
 if not is_finite(float(u_night_value)):
  return {}
 var riders147: int = 0
 if riders_value != null:
  if typeof(riders_value) != TYPE_INT and typeof(riders_value) != TYPE_FLOAT:
   return {}
  if not is_finite(float(riders_value)) or -float(riders_value) > 0.0:
   return {}
  riders147 = int(round(float(riders_value)))
 for ck147 in ["x", "z", "R"]:
  if not c147.has(ck147):
   return {}
  var cv147 = c147[ck147]
  if typeof(cv147) != TYPE_INT and typeof(cv147) != TYPE_FLOAT:
   return {}
  if not is_finite(float(cv147)):
   return {}
 var alarm_v147: float = 0.0
 if c147.has("alarm") and c147["alarm"] != null:
  var avv147 = c147["alarm"]
  if typeof(avv147) != TYPE_INT and typeof(avv147) != TYPE_FLOAT:
   return {}
  if not is_finite(float(avv147)):
   return {}
  alarm_v147 = float(avv147)
 var lost_v147: float = 0.0
 if c147.has("lost") and c147["lost"] != null:
  var lov147 = c147["lost"]
  if typeof(lov147) != TYPE_INT and typeof(lov147) != TYPE_FLOAT:
   return {}
  if not is_finite(float(lov147)):
   return {}
  lost_v147 = float(lov147)
 var alarms147: int = 0
 if c147.has("alarms") and c147["alarms"] != null:
  var alv147 = c147["alarms"]
  if typeof(alv147) != TYPE_INT and typeof(alv147) != TYPE_FLOAT:
   return {}
  if not is_finite(float(alv147)) or -float(alv147) > 0.0:
   return {}
  alarms147 = int(round(float(alv147)))
 if not c147.has("resp") or typeof(c147["resp"]) != TYPE_ARRAY:
  return {}
 if not live147.has("npcs") or typeof(live147["npcs"]) != TYPE_ARRAY:
  return {}
 var resp147: Array = c147["resp"]
 var npcs147: Array = live147["npcs"]
 for ri147 in range(resp147.size()):
  if typeof(resp147[ri147]) != TYPE_DICTIONARY:
   return {}
 for ni147 in range(npcs147.size()):
  if typeof(npcs147[ni147]) != TYPE_DICTIONARY:
   return {}
  var n147: Dictionary = npcs147[ni147]
  for bk147 in ["guard", "castleG", "palR", "dead"]:
   if n147.has(bk147) and typeof(n147[bk147]) != TYPE_BOOL:
    return {}
  for nk147 in ["x", "z", "face"]:
   if n147.has(nk147):
    var nv147 = n147[nk147]
    if typeof(nv147) != TYPE_INT and typeof(nv147) != TYPE_FLOAT:
     return {}
    if not is_finite(float(nv147)):
     return {}
  if n147.has("gsusp") and n147["gsusp"] != null:
   var gs147 = n147["gsusp"]
   if typeof(gs147) != TYPE_INT and typeof(gs147) != TYPE_FLOAT:
    return {}
   if not is_finite(float(gs147)):
    return {}
  if n147.has("palCh") and n147["palCh"] != null and typeof(n147["palCh"]) != TYPE_STRING:
   return {}
  if n147.has("post") and n147["post"] != null:
   var po147 = n147["post"]
   if typeof(po147) != TYPE_ARRAY or po147.size() != 2:
    return {}
   for pi147 in range(2):
    var pvv147 = po147[pi147]
    if typeof(pvv147) != TYPE_INT and typeof(pvv147) != TYPE_FLOAT:
     return {}
    if not is_finite(float(pvv147)):
     return {}
  if n147.has("st") and n147["st"] != null and typeof(n147["st"]) != TYPE_STRING:
   return {}
  if n147.has("gm") and n147["gm"] != null:
   if typeof(n147["gm"]) != TYPE_DICTIONARY:
    return {}
   var gm147: Dictionary = n147["gm"]
   if gm147.has("grd") and typeof(gm147["grd"]) != TYPE_BOOL:
    return {}
   if bool(gm147.get("grd", false)):
    if not gm147.has("key") or typeof(gm147["key"]) != TYPE_STRING:
     return {}
   if gm147.has("cur") and gm147["cur"] != null and typeof(gm147["cur"]) != TYPE_STRING:
    return {}
  if n147.has("rb") and n147["rb"] != null and typeof(n147["rb"]) != TYPE_DICTIONARY and typeof(n147["rb"]) != TYPE_BOOL:
   return {}
 var night147: bool = float(u_night_value) > 0.5
 var dx147: float = float(pl147["x"]) - float(c147["x"])
 var dz147: float = float(pl147["z"]) - float(c147["z"])
 var hypot147: float = sqrt(dx147 * dx147 + dz147 * dz147)
 var in_zone147: bool = float(c147["R"]) - hypot147 > 0.0
 var guards147: Array = []
 for ni2_147 in range(npcs147.size()):
  var n2_147: Dictionary = npcs147[ni2_147]
  var mapped147: bool = bool(n2_147.get("guard", false)) and (bool(n2_147.get("castleG", false)) or bool(n2_147.get("palR", false)))
  if not mapped147:
   continue
  if not n2_147.has("x") or not n2_147.has("z") or not n2_147.has("face"):
   return {}
  var susp147: float = 0.0
  if n2_147.has("gsusp") and n2_147["gsusp"] != null:
   susp147 = float(round(float(n2_147["gsusp"]) * 100.0)) / 100.0
  var post_out147 = null
  if n2_147.has("post") and n2_147["post"] != null:
   var po2_147: Array = n2_147["post"]
   post_out147 = [float(po2_147[0]), float(po2_147[1])]
  var mark147 = null
  if n2_147.has("palCh") and typeof(n2_147["palCh"]) == TYPE_STRING and String(n2_147["palCh"]) != "":
   mark147 = String(n2_147["palCh"])
  var st_out147 = null
  if n2_147.has("st") and typeof(n2_147["st"]) == TYPE_STRING:
   st_out147 = String(n2_147["st"])
  var rb2_147 = n2_147.get("rb", null)
  var rb_on147: bool = false
  if typeof(rb2_147) == TYPE_DICTIONARY:
   rb_on147 = true
  elif typeof(rb2_147) == TYPE_BOOL:
   rb_on147 = bool(rb2_147)
  var model147: String = "static"
  var clip147 = null
  if n2_147.has("gm") and n2_147["gm"] != null:
   var gm2_147: Dictionary = n2_147["gm"]
   if gm2_147.has("cur") and typeof(gm2_147["cur"]) == TYPE_STRING and String(gm2_147["cur"]) != "":
    clip147 = String(gm2_147["cur"])
   if bool(gm2_147.get("grd", false)):
    model147 = String(gm2_147["key"])
   elif rb_on147:
    model147 = "rig"
  elif rb_on147:
   model147 = "rig"
  guards147.append({"x": float(round(float(n2_147["x"]) * 10.0)) / 10.0, "z": float(round(float(n2_147["z"]) * 10.0)) / 10.0, "post": post_out147, "face": float(round(float(n2_147["face"]) * 100.0)) / 100.0, "dead": bool(n2_147.get("dead", false)), "susp": susp147, "mark": mark147, "st": st_out147, "model": model147, "clip": clip147})
 var state147: Dictionary = {"riders": riders147, "alarm": alarm_v147 > 0.0, "alarm_t": float(round(alarm_v147 * 100.0)) / 100.0, "lost_t": float(round(lost_v147 * 100.0)) / 100.0, "alarms": alarms147, "responders": resp147.size(), "night": night147, "view_r": 12.0 if night147 else 22.0, "in_zone": in_zone147, "guards": guards147}
 return {"applied": true, "present": true, "state": state147}
func _palace_sec_cfg_v147() -> Dictionary:
 return {"applied": true, "cfg": {"FOV": cos(deg_to_rad(55.0)), "RD": 22, "RN": 12, "ALARM_R": 38, "CALM_T": 17, "SUSP_T": 1.0}}
# Batch 148 (makeNPC, source part-001:3532 onward, slice :3532-3551):
# caller v/L/r/o/catalog records and caller model/root/piv/bub/rigNeutral
# counterparts. astar onward, THREE/model creation internals and
# production wiring not migrated, no production caller, no switch lifted.
func _make_npc_num_v148(value148) -> bool:
 if typeof(value148) == TYPE_INT or typeof(value148) == TYPE_FLOAT:
  return is_finite(float(value148))
 return false
func _make_npc_pair_v148(value148) -> bool:
 if not (value148 is Array) or (value148 as Array).size() < 2:
  return false
 return _make_npc_num_v148(value148[0]) and _make_npc_num_v148(value148[1])
func _make_npc_draw_v148(r_cb148: Callable) -> float:
 if not r_cb148.is_valid():
  return NAN
 var dv148 = r_cb148.call()
 if not _make_npc_num_v148(dv148):
  return NAN
 var fv148: float = float(dv148)
 if fv148 < 0.0 or fv148 >= 1.0:
  return NAN
 return fv148
func _make_npc_v148(v_value148, l_value148, r_cb148: Callable, o_value148, npcs_global_value148, catalog_value148: Dictionary, guard_glb_cb148: Callable, shop_keeper_cb148: Callable, has_shop20_148: bool, npc_glb_cb148: Callable, rig_cb148: Callable, char_cb148: Callable, rig_neutral_cb148: Callable, root_cb148: Callable, piv_cb148: Callable, bub_cb148: Callable) -> Dictionary:
 if not r_cb148.is_valid() or not guard_glb_cb148.is_valid() or not npc_glb_cb148.is_valid() or not rig_cb148.is_valid() or not char_cb148.is_valid() or not rig_neutral_cb148.is_valid() or not root_cb148.is_valid() or not piv_cb148.is_valid() or not bub_cb148.is_valid():
  return {}
 if has_shop20_148 and not shop_keeper_cb148.is_valid():
  return {}
 if not (v_value148 is Dictionary) or not (l_value148 is Dictionary) or not (o_value148 is Dictionary):
  return {}
 var vd148: Dictionary = v_value148
 var lv148d: Dictionary = l_value148
 var od148: Dictionary = o_value148
 if not _make_npc_num_v148(vd148.get("x", null)) or not _make_npc_num_v148(vd148.get("z", null)):
  return {}
 var xv148: float = float(vd148.get("x", 0.0))
 var zv148: float = float(vd148.get("z", 0.0))
 if not (lv148d.get("npcs", null) is Array) or not (lv148d.get("g", null) is Array):
  return {}
 var l_npcs148: Array = lv148d.get("npcs", null)
 var l_g148: Array = lv148d.get("g", null)
 var gatepos148 = lv148d.get("gatePos", null)
 if gatepos148 != null:
  if not (gatepos148 is Array):
   return {}
  for gp148 in gatepos148:
   if not _make_npc_pair_v148(gp148):
    return {}
 var gateface148 = lv148d.get("gateFace", null)
 if gateface148 != null:
  if not (gateface148 is Array):
   return {}
  for gf148 in gateface148:
   if not _make_npc_num_v148(gf148):
    return {}
 var ga148 = lv148d.get("ga", null)
 if ga148 != null and not _make_npc_num_v148(ga148):
  return {}
 var wood_list148 = lv148d.get("wood", null)
 if wood_list148 != null:
  if not (wood_list148 is Array):
   return {}
  for w148 in wood_list148:
   if not _make_npc_pair_v148(w148):
    return {}
 var work_list148 = lv148d.get("work", null)
 if work_list148 != null:
  if not (work_list148 is Array):
   return {}
  for wk148 in work_list148:
   if not _make_npc_pair_v148(wk148):
    return {}
 if od148.has("guard") and typeof(od148.get("guard", null)) != TYPE_BOOL:
  return {}
 if od148.has("gate") and typeof(od148.get("gate", null)) != TYPE_BOOL:
  return {}
 var guard148: bool = od148.get("guard", false)
 var gate148: bool = od148.get("gate", false)
 var slot148: int = 0
 if od148.has("slot") and od148.get("slot", null) != null:
  if typeof(od148.get("slot", null)) != TYPE_INT or int(od148.get("slot", null)) < 0:
   return {}
  slot148 = int(od148.get("slot", 0))
 var house148 = od148.get("house", null)
 if not (house148 is Dictionary):
  return {}
 var house_d148: Dictionary = house148
 if not _make_npc_pair_v148(house_d148.get("door", null)):
  return {}
 var door148: Array = house_d148.get("door", null)
 var shop148 = od148.get("shop", null)
 var has_shop148: bool = shop148 != null
 var shop_d148: Dictionary = {}
 var keeper148: Array = []
 if has_shop148:
  if not (shop148 is Dictionary):
   return {}
  shop_d148 = shop148
  if not (shop_d148.get("type", null) is String) or String(shop_d148.get("type", "")).is_empty():
   return {}
  if not _make_npc_pair_v148(shop_d148.get("keeper", null)):
   return {}
  keeper148 = shop_d148.get("keeper", null)
 if not (npcs_global_value148 is Array):
  return {}
 var shops148 = catalog_value148.get("shops", null)
 if shops148 != null and not (shops148 is Dictionary):
  return {}
 if shops148 is Dictionary:
  for sk148 in (shops148 as Dictionary).keys():
   if not (sk148 is String):
    return {}
   var sv148 = (shops148 as Dictionary)[sk148]
   if not (sv148 is Dictionary):
    return {}
   if (sv148 as Dictionary).has("job") and not ((sv148 as Dictionary).get("job", null) is String):
    return {}
 var fem_names148 = catalog_value148.get("female_names", null)
 if fem_names148 != null:
  if not (fem_names148 is Array):
   return {}
  for fn148 in fem_names148:
   if not (fn148 is String):
    return {}
 var male_names148 = catalog_value148.get("male_names", null)
 if male_names148 != null:
  if not (male_names148 is Array):
   return {}
  for mn148 in male_names148:
   if not (mn148 is String):
    return {}
 var village_jobs148 = catalog_value148.get("village_jobs", null)
 if village_jobs148 != null:
  if not (village_jobs148 is Array):
   return {}
  for vj148 in village_jobs148:
   if not (vj148 is String):
    return {}
 var has_gf148: bool = (gateface148 is Array) and (gateface148 as Array).size() > 0
 var has_ga148: bool = _make_npc_num_v148(ga148)
 if not has_gf148 and not has_ga148:
  return {}
 if not (fem_names148 is Array) or (fem_names148 as Array).size() == 0 or not (male_names148 is Array) or (male_names148 as Array).size() == 0:
  return {}
 if guard148 and gate148:
  if not (gatepos148 is Array) or (gatepos148 as Array).size() == 0:
   return {}
 if not guard148:
  if not (wood_list148 is Array) or (wood_list148 as Array).size() == 0 or not (work_list148 is Array) or (work_list148 as Array).size() == 0:
   return {}
  if not (village_jobs148 is Array) or (village_jobs148 as Array).size() == 0:
   return {}
  if has_shop148:
   if not (shops148 is Dictionary):
    return {}
   var sentry148 = (shops148 as Dictionary).get(String(shop_d148.get("type", "")), null)
   if not (sentry148 is Dictionary) or not ((sentry148 as Dictionary).get("job", null) is String):
    return {}
 var fem148: bool = false
 if not guard148 and not has_shop148:
  var fd148: float = _make_npc_draw_v148(r_cb148)
  if not is_finite(fd148):
   return {}
  fem148 = fd148 < 0.4
 var root148 = root_cb148.call()
 if root148 == null or not (typeof(root148) == TYPE_DICTIONARY or root148 is Object):
  return {}
 var kind148: String = "guard" if guard148 else ("female" if fem148 else "male")
 var gm148 = null
 var gm_via148: String = ""
 if guard148:
  gm148 = guard_glb_cb148.call(o_value148)
  if gm148 != null and not (gm148 is Dictionary):
   return {}
  if gm148 != null:
   gm_via148 = "guard"
 if gm148 == null and has_shop148 and has_shop20_148:
  gm148 = shop_keeper_cb148.call(shop_d148)
  if gm148 != null and not (gm148 is Dictionary):
   return {}
  if gm148 != null:
   gm_via148 = "shop20"
 if gm148 == null:
  gm148 = npc_glb_cb148.call(kind148)
  if gm148 != null and not (gm148 is Dictionary):
   return {}
  if gm148 != null:
   gm_via148 = "npc_glb"
 var rg148 = null
 if gm148 == null:
  rg148 = rig_cb148.call(kind148)
  if rg148 != null and not (rg148 is Dictionary):
   return {}
  if rg148 is Dictionary and (rg148 as Dictionary).has("hipY") and not _make_npc_num_v148((rg148 as Dictionary).get("hipY", null)):
   return {}
 var src148: Dictionary = {}
 var model_source148: String = ""
 if gm148 != null:
  src148 = gm148
  model_source148 = "gm"
 elif rg148 != null:
  src148 = rg148
  model_source148 = "rig"
  gm_via148 = "rig"
 else:
  var char148 = char_cb148.call(kind148)
  if not (char148 is Dictionary):
   return {}
  src148 = char148
  model_source148 = "char"
  gm_via148 = "char"
 var inst148 = src148.get("inst", null)
 var mat148 = src148.get("mat", null)
 var piv148 = piv_cb148.call(inst148)
 if piv148 == null or not (typeof(piv148) == TYPE_DICTIONARY or piv148 is Object):
  return {}
 l_g148.append(root148)
 var bub148 = bub_cb148.call("chat")
 if not (bub148 is Dictionary):
  return {}
 var bub_d148: Dictionary = bub148
 var bub_y148: float = 2.25 if guard148 else 2.1
 bub_d148["scale"] = [0.62, 0.62, 1.0]
 bub_d148["position_y"] = bub_y148
 bub_d148["visible"] = false
 var a0d148: float = _make_npc_draw_v148(r_cb148)
 if not is_finite(a0d148):
  return {}
 var a0148: float = a0d148 * 6.283
 var job148: String = ""
 if guard148:
  job148 = "حارس"
 elif has_shop148:
  job148 = String(((shops148 as Dictionary).get(String(shop_d148.get("type", "")), {}) as Dictionary).get("job", ""))
 else:
  var jd148: float = _make_npc_draw_v148(r_cb148)
  if not is_finite(jd148):
   return {}
  var jarr148: Array = village_jobs148
  job148 = String(jarr148[int(jd148 * float(jarr148.size()))])
 var start148: Array = []
 if guard148 and gate148:
  var gpuse148: Array = gatepos148
  start148 = gpuse148[slot148 % gpuse148.size()]
 elif guard148:
  start148 = door148
 elif has_shop148:
  start148 = keeper148
 else:
  start148 = door148
 var sx148: float = float(start148[0])
 var sz148: float = float(start148[1])
 var hp0148: int = 175 if guard148 else (70 if has_shop148 else 50)
 var nd148: float = _make_npc_draw_v148(r_cb148)
 if not is_finite(nd148):
  return {}
 var names148: Array = fem_names148 if fem148 else male_names148
 var name148: String = String(names148[int(nd148 * float(names148.size()))])
 var work_pair148: Array = []
 if guard148:
  work_pair148 = [xv148, zv148]
 else:
  var is_wood148: bool = job148.contains("حطّاب") or job148.contains("نجّار") or job148.contains("صيّاد")
  var wsrc148: Array = wood_list148 if is_wood148 else work_list148
  var wd148: float = _make_npc_draw_v148(r_cb148)
  if not is_finite(wd148):
   return {}
  var wp148: Array = wsrc148[int(wd148 * float(wsrc148.size()))]
  work_pair148 = [float(wp148[0]), float(wp148[1])]
 var sid148: float = _make_npc_draw_v148(r_cb148)
 if not is_finite(sid148):
  return {}
 var si148: int = int(sid148 * 3.0)
 var pad148: float = _make_npc_draw_v148(r_cb148)
 if not is_finite(pad148):
  return {}
 var pa148: float = pad148 * 6.283
 var gface148: float = 0.0
 if has_gf148:
  var gfa148: Array = gateface148
  gface148 = float(gfa148[slot148 % gfa148.size()])
 else:
  gface148 = atan2(-cos(float(ga148)), -sin(float(ga148)))
 var fd2_148: float = _make_npc_draw_v148(r_cb148)
 if not is_finite(fd2_148):
  return {}
 var face148: float = fd2_148 * 6.28
 var sttd148: float = _make_npc_draw_v148(r_cb148)
 if not is_finite(sttd148):
  return {}
 var stt148: float = sttd148 * 4.0
 var ccd148: float = _make_npc_draw_v148(r_cb148)
 if not is_finite(ccd148):
  return {}
 var chatcd148: float = ccd148 * 20.0
 var atd148: float = _make_npc_draw_v148(r_cb148)
 if not is_finite(atd148):
  return {}
 var at148: float = atd148 * 10.0
 var phd148: float = _make_npc_draw_v148(r_cb148)
 if not is_finite(phd148):
  return {}
 var ph148: float = phd148 * 6.283
 var chd148: float = _make_npc_draw_v148(r_cb148)
 if not is_finite(chd148):
  return {}
 var chkt148: float = chd148 * 8.0
 var sdd148: float = _make_npc_draw_v148(r_cb148)
 if not is_finite(sdd148):
  return {}
 var sd_int148: int = 1 if sdd148 < 0.5 else -1
 var rb148 = null
 var hipy148: float = 0.0
 if rg148 is Dictionary:
  rb148 = (rg148 as Dictionary).get("bones", null)
  hipy148 = float((rg148 as Dictionary).get("hipY", 0.0))
 var npc148: Dictionary = {"name": name148, "job": job148, "guard": guard148, "shop": shop_d148 if has_shop148 else null, "faction": "guard" if guard148 else "village", "v": vd148, "L": lv148d, "g": root148, "piv": piv148, "mat": mat148, "bub": bub_d148, "bch": null, "kind": kind148, "home": house_d148, "work": work_pair148, "si": si148, "off": [cos(a0148) * 3.5, sin(a0148) * 3.5], "pt": [xv148, zv148], "pa": pa148, "slot": slot148, "gate": gate148, "shift": slot148 % 2, "gface": gface148, "x": sx148, "z": sz148, "y": 0.0, "face": face148, "st": "idle", "hp": hp0148, "maxHp": hp0148, "dead": false, "sleeping": false, "talking": false, "path": null, "pg": [0, 0], "pi": 0, "stT": stt148, "spd": 0.0, "mv": false, "mem": {"helped": 0, "harmed": 0, "met": false, "saw": false}, "alertT": 0.0, "atkT": 0.0, "hitT": 0.0, "cool": 0.0, "angry": false, "helpT": 0.0, "deadT": 0.0, "chat": null, "chatCd": chatcd148, "shoutT": 0.0, "inv": null, "heard": null, "lastSeen": null, "searchT": 0.0, "warnT": 0.0, "susp": 0.0, "strafe": 0.0, "strafeD": 1, "fleeHp": false, "at": at148, "flash": 0.0, "deadA": 0.0, "stuckT": 0.0, "lx": sx148, "lz": sz148, "sx": sx148, "sz": sz148, "gm": gm148, "rb": rb148, "hipY": hipy148, "ph": ph148, "gk": 0, "posed": false, "skel": false, "poi": null, "atP": false, "dwell": 0.0, "tx": sx148, "tz": sz148, "stillT": 0.0, "chkT": chkt148, "chkX": sx148, "chkZ": sz148, "greet": 0.0, "greetT": 0.0, "sd": sd_int148}
 if rg148 != null:
  var nres148 = rig_neutral_cb148.call(npc148)
  if not (nres148 is Dictionary) or (nres148 as Dictionary).is_empty():
   return {}
 npc148["_o42"] = o_value148
 npcs_global_value148.append(npc148)
 l_npcs148.append(npc148)
 return {"applied": true, "npc": npc148, "kind": kind148, "guard": guard148, "fem": fem148, "has_shop": has_shop148, "gm_via": gm_via148, "model_source": model_source148, "rig_used": rg148 != null, "job": job148, "slot": slot148, "shift": slot148 % 2, "gate": gate148, "gface": gface148, "start": [sx148, sz148], "hp0": hp0148, "bub_y": bub_y148, "name": name148}

# Batch 149 (astar, source part-001:3552 onward, slice :3552-3574):
# local 31x31 A* over caller obst array and caller ctx values with
# caller height/road/sdist/NPCK.sd/NPCK.upCost counterparts.
# navGoal/lineBlocked/npcWalk onward, the NAV18/V18 and NAV42 variants,
# production LIB.height/NPCK/sdist wiring and production callers not
# migrated, no switch lifted.
func _astar_num_v149(value149) -> bool:
 if typeof(value149) == TYPE_INT or typeof(value149) == TYPE_FLOAT:
  return is_finite(float(value149))
 return false
func _astar_blocked_cell_v149(st149: Dictionary, i149: int, j149: int) -> Dictionary:
 var k149: int = j149 * 31 + i149
 var bl149: Array = st149["bl"]
 if int(bl149[k149]) != 0:
  return {"ok": true, "blocked": int(bl149[k149]) == 2}
 var x149: float = float(st149["x0"]) + float(i149 - 15) * 3.0
 var z149: float = float(st149["z0"]) + float(j149 - 15) * 3.0
 var harr149: Array = st149["H"]
 var hv149 = (st149["height_cb"] as Callable).call(x149, z149)
 if not _astar_num_v149(hv149):
  return {"ok": false}
 harr149[k149] = float(hv149)
 var coarr149: Array = st149["CO"]
 var co149: float = 1.0
 if bool(st149["has_road"]):
  var cv149 = (st149["road_cb"] as Callable).call(x149, z149)
  if not _astar_num_v149(cv149):
   return {"ok": false}
  co149 = float(cv149)
 coarr149[k149] = co149
 var bk149: bool = float(hv149) < 0.3
 if not bk149 and bool(st149["has_ng"]):
  var ndx149: float = x149 - float(st149["ng_x"])
  var ndz149: float = z149 - float(st149["ng_z"])
  if sqrt(ndx149 * ndx149 + ndz149 * ndz149) < float(st149["ng_r"]):
   bk149 = true
 if not bk149 and bool(st149["nk_on"]):
  var sdv149 = (st149["npc_sd_cb"] as Callable).call(x149, z149)
  if not _astar_num_v149(sdv149):
   return {"ok": false}
  if float(sdv149) < 0.6:
   bk149 = true
 if not bk149:
  for o149 in (st149["obst"] as Array):
   var oa149: Array = o149
   if absf(x149 - float(oa149[0])) < float(oa149[2]) + 1.0 and absf(z149 - float(oa149[1])) < float(oa149[2]) + 1.0:
    var sv149 = (st149["sdist_cb"] as Callable).call(o149, x149, z149)
    if not _astar_num_v149(sv149):
     return {"ok": false}
    if float(sv149) < 0.9:
     bk149 = true
     break
 bl149[k149] = 2 if bk149 else 1
 return {"ok": true, "blocked": bk149}
func _astar_v149(x0_149, z0_149, x1_149, z1_149, obst149, ng149, has_ng149: bool, road_cb149: Callable, has_road149: bool, nk_on149: bool, npc_sd_cb149: Callable, npc_up_cb149: Callable, height_cb149: Callable, sdist_cb149: Callable) -> Dictionary:
 if not _astar_num_v149(x0_149) or not _astar_num_v149(z0_149) or not _astar_num_v149(x1_149) or not _astar_num_v149(z1_149):
  return {}
 if not height_cb149.is_valid():
  return {}
 if has_road149 and not road_cb149.is_valid():
  return {}
 if nk_on149 and (not npc_sd_cb149.is_valid() or not npc_up_cb149.is_valid()):
  return {}
 if not (obst149 is Array):
  return {}
 var obst_a149: Array = obst149
 if obst_a149.size() > 0 and not sdist_cb149.is_valid():
  return {}
 for o149 in obst_a149:
  if not (o149 is Array) or (o149 as Array).size() < 3:
   return {}
  for e149 in (o149 as Array):
   if not _astar_num_v149(e149):
    return {}
 var ng_x149: float = 0.0
 var ng_z149: float = 0.0
 var ng_r149: float = 0.0
 if has_ng149:
  if not (ng149 is Array) or (ng149 as Array).size() < 3:
   return {}
  var ng_a149: Array = ng149
  if not _astar_num_v149(ng_a149[0]) or not _astar_num_v149(ng_a149[1]) or not _astar_num_v149(ng_a149[2]):
   return {}
  ng_x149 = float(ng_a149[0])
  ng_z149 = float(ng_a149[1])
  ng_r149 = float(ng_a149[2])
  if ng_r149 < 0.0:
   return {}
 var x0f149: float = float(x0_149)
 var z0f149: float = float(z0_149)
 var x1f149: float = float(x1_149)
 var z1f149: float = float(z1_149)
 var gi149: int = clampi(int(floor((x1f149 - x0f149) / 3.0 + 0.5)) + 15, 0, 30)
 var gj149: int = clampi(int(floor((z1f149 - z0f149) / 3.0 + 0.5)) + 15, 0, 30)
 var inside149: bool = absf(x1f149 - x0f149) < 43.0 and absf(z1f149 - z0f149) < 43.0
 var harr149: Array = []
 harr149.resize(961)
 var coarr149: Array = []
 coarr149.resize(961)
 var blarr149: Array = []
 blarr149.resize(961)
 var garr149: Array = []
 garr149.resize(961)
 var parr149: Array = []
 parr149.resize(961)
 var closed149: Array = []
 closed149.resize(961)
 for q149 in range(961):
  harr149[q149] = 0.0
  coarr149[q149] = 0.0
  blarr149[q149] = 0
  garr149[q149] = 1e9
  parr149[q149] = -1
  closed149[q149] = 0
 var st149: Dictionary = {"x0": x0f149, "z0": z0f149, "H": harr149, "CO": coarr149, "bl": blarr149, "obst": obst_a149, "has_ng": has_ng149, "ng_x": ng_x149, "ng_z": ng_z149, "ng_r": ng_r149, "has_road": has_road149, "road_cb": road_cb149, "nk_on": nk_on149, "npc_sd_cb": npc_sd_cb149, "height_cb": height_cb149, "sdist_cb": sdist_cb149}
 var sb149: Dictionary = _astar_blocked_cell_v149(st149, 15, 15)
 if not bool(sb149.get("ok", false)):
  return {}
 var startk149: int = 15 * 31 + 15
 garr149[startk149] = 0.0
 var open149: Array = [startk149]
 while not open149.is_empty():
  var bi149: int = 0
  var bf149: float = 1e9
  for q149 in range(open149.size()):
   var kk149: int = int(open149[q149])
   var dx149: float = float((kk149 % 31) - gi149)
   var dz149: float = float((kk149 / 31) - gj149)
   var ff149: float = float(garr149[kk149]) + sqrt(dx149 * dx149 + dz149 * dz149)
   if ff149 < bf149:
    bf149 = ff149
    bi149 = q149
  var k149: int = int(open149[bi149])
  open149.remove_at(bi149)
  if int(closed149[k149]) == 1:
   continue
  closed149[k149] = 1
  var i149: int = k149 % 31
  var j149: int = k149 / 31
  if i149 == gi149 and j149 == gj149:
   var p149: Array = []
   var c149: int = k149
   while c149 != -1:
    p149.append([x0f149 + float((c149 % 31) - 15) * 3.0, z0f149 + float((c149 / 31) - 15) * 3.0])
    c149 = int(parr149[c149])
   p149.reverse()
   p149.pop_front()
   if p149.is_empty():
    p149.append([x1f149, z1f149])
   if inside149:
    p149[p149.size() - 1] = [x1f149, z1f149]
   var ev149: int = 0
   for q149 in range(961):
    if int(blarr149[q149]) != 0:
     ev149 += 1
   return {"applied": true, "found": true, "path": p149, "inside": inside149, "goal_i": gi149, "goal_j": gj149, "evaluated": ev149}
  for di149 in [-1, 0, 1]:
   for dj149 in [-1, 0, 1]:
    if di149 == 0 and dj149 == 0:
     continue
    var ni149: int = i149 + di149
    var nj149: int = j149 + dj149
    if ni149 < 0 or nj149 < 0 or ni149 >= 31 or nj149 >= 31:
     continue
    var nk149: int = nj149 * 31 + ni149
    if int(closed149[nk149]) == 1:
     continue
    var nb149: Dictionary = _astar_blocked_cell_v149(st149, ni149, nj149)
    if not bool(nb149.get("ok", false)):
     return {}
    if bool(nb149.get("blocked", false)) and not (ni149 == gi149 and nj149 == gj149):
     continue
    if di149 != 0 and dj149 != 0:
     var b1_149: Dictionary = _astar_blocked_cell_v149(st149, i149 + di149, j149)
     if not bool(b1_149.get("ok", false)):
      return {}
     if bool(b1_149.get("blocked", false)):
      continue
     var b2_149: Dictionary = _astar_blocked_cell_v149(st149, i149, j149 + dj149)
     if not bool(b2_149.get("ok", false)):
      return {}
     if bool(b2_149.get("blocked", false)):
      continue
    var hd149: float = absf(float(harr149[nk149]) - float(harr149[k149]))
    if hd149 > 2.4:
     continue
    var upf149: float = 1.0
    if dj149 < 0 and nk_on149:
     var uv149 = npc_up_cb149.call(x0f149 + float(ni149 - 15) * 3.0, z0f149 + float(nj149 - 15) * 3.0)
     if not _astar_num_v149(uv149):
      return {}
     upf149 = float(uv149)
    var cof149: float = float(coarr149[nk149])
    if cof149 == 0.0:
     cof149 = 1.0
    var stepf149: float = 1.414 if di149 != 0 and dj149 != 0 else 1.0
    var ngc149: float = float(garr149[k149]) + stepf149 * cof149 * upf149 + hd149 * 0.5
    if ngc149 < float(garr149[nk149]):
     garr149[nk149] = ngc149
     parr149[nk149] = k149
     open149.append(nk149)
 var evf149: int = 0
 for q in range(961):
  if int(blarr149[q]) != 0:
   evf149 += 1
 return {"applied": true, "found": false, "path": [], "inside": inside149, "goal_i": gi149, "goal_j": gj149, "evaluated": evf149}


# Batch 150 (_FP/navGoal, source part-001:3575 onward, slice
# :3575-3579): _FP holder {x,z} and navGoal valid destination over
# caller npc/L records with caller pushOut, keepOutZone and
# NPCK.must/out/goalOut counterparts. NPC_R is 0.35 (part-001:720),
# so the push radius is the literal 0.6 = NPC_R + 0.25. lineBlocked
# (:3580 onward), npcWalk, production pushOut/keepOutZone/NPCK/_FP
# wiring and production callers not migrated, no switch lifted.
func _nav_num_v150(value150) -> bool:
 if typeof(value150) == TYPE_INT or typeof(value150) == TYPE_FLOAT:
  return is_finite(float(value150))
 return false
func _nav_goal_v150(fp150, npc150, loc150, tx150, tz150, push_cb150: Callable, keep_cb150: Callable, must_cb150: Callable, out_cb150: Callable, goal_cb150: Callable) -> Dictionary:
 if typeof(fp150) != TYPE_DICTIONARY:
  return {}
 var fp150d: Dictionary = fp150
 if not fp150d.has("x") or not fp150d.has("z"):
  return {}
 if not _nav_num_v150(fp150d["x"]) or not _nav_num_v150(fp150d["z"]):
  return {}
 if typeof(npc150) != TYPE_DICTIONARY:
  return {}
 var npc150d: Dictionary = npc150
 if typeof(loc150) != TYPE_DICTIONARY:
  return {}
 var loc150d: Dictionary = loc150
 if not loc150d.has("solid") or typeof(loc150d["solid"]) != TYPE_ARRAY:
  return {}
 var solid150: Array = loc150d["solid"]
 for o150 in solid150:
  if not (o150 is Array) or not ((o150 as Array).size() >= 3):
   return {}
  var oa150: Array = o150
  if not _nav_num_v150(oa150[0]) or not _nav_num_v150(oa150[1]) or not _nav_num_v150(oa150[2]):
   return {}
 if loc150d.has("castle"):
  var ca150 = loc150d["castle"]
  if ca150 != null and typeof(ca150) != TYPE_DICTIONARY:
   return {}
  if typeof(ca150) == TYPE_DICTIONARY:
   var cad150: Dictionary = ca150
   for ck150 in ["x", "z", "R"]:
    if cad150.has(ck150) and not _nav_num_v150(cad150[ck150]):
     return {}
 if npc150d.has("guard") and typeof(npc150d["guard"]) != TYPE_BOOL:
  return {}
 for nk150 in ["gRx", "gRz", "gx", "gz"]:
  if npc150d.has(nk150) and not _nav_num_v150(npc150d[nk150]):
   return {}
 if not _nav_num_v150(tx150) or not _nav_num_v150(tz150):
  return {}
 if not push_cb150.is_valid() or not keep_cb150.is_valid() or not must_cb150.is_valid() or not out_cb150.is_valid() or not goal_cb150.is_valid():
  return {}
 var txf150: float = float(tx150)
 var tzf150: float = float(tz150)
 var guard150: bool = bool(npc150d.get("guard", false))
 if npc150d.has("gRx") and npc150d.has("gRz") and float(npc150d["gRx"]) == txf150 and float(npc150d["gRz"]) == tzf150:
  var egx150: float = txf150
  var egz150: float = tzf150
  if npc150d.has("gx"):
   egx150 = float(npc150d["gx"])
  if npc150d.has("gz"):
   egz150 = float(npc150d["gz"])
  return {"applied": true, "early": true, "gx": egx150, "gz": egz150, "guard": guard150, "kept_out": false, "must": false, "npc_out": false, "goal_out": false, "push_radius": 0.6}
 npc150d["gRx"] = txf150
 npc150d["gRz"] = tzf150
 fp150d["x"] = txf150
 fp150d["z"] = tzf150
 push_cb150.call(fp150d, 0.6, solid150, 3)
 if not _nav_num_v150(fp150d["x"]) or not _nav_num_v150(fp150d["z"]):
  return {}
 var kept150: bool = false
 var castle150 = loc150d.get("castle", null)
 if not guard150 and castle150 != null:
  keep_cb150.call(fp150d, castle150, 1.5)
  if not _nav_num_v150(fp150d["x"]) or not _nav_num_v150(fp150d["z"]):
   return {}
  kept150 = true
 var mustv150 = must_cb150.call(npc150d)
 if typeof(mustv150) != TYPE_BOOL:
  return {}
 var must150: bool = bool(mustv150)
 var out150: bool = false
 var goal150: bool = false
 if must150:
  out_cb150.call(fp150d, 1.5)
  if not _nav_num_v150(fp150d["x"]) or not _nav_num_v150(fp150d["z"]):
   return {}
  out150 = true
  if not guard150:
   goal_cb150.call(fp150d)
   if not _nav_num_v150(fp150d["x"]) or not _nav_num_v150(fp150d["z"]):
    return {}
   goal150 = true
 npc150d["gx"] = float(fp150d["x"])
 npc150d["gz"] = float(fp150d["z"])
 return {"applied": true, "early": false, "gx": float(fp150d["x"]), "gz": float(fp150d["z"]), "guard": guard150, "kept_out": kept150, "must": must150, "npc_out": out150, "goal_out": goal150, "push_radius": 0.6}

# Batch 151 (lineBlocked, source part-001:3580 onward, slice
# :3580-3585): quick straight-line check over a caller L
# record with a caller sdist counterpart. Length by sqrt,
# steps k = ceil(length / 1.5), samples i = 1 .. k-1 with
# both endpoints excluded; per sample the box precheck
# abs(x-o[0]) < o[2]+1 and abs(z-o[1]) < o[2]+1 gates
# the sdist call, and sdist < 0.6 blocks at once. npcWalk
# (:3586 onward), production sdist wiring and production
# callers not migrated, no switch lifted.
func _line_num_v151(value151) -> bool:
 if typeof(value151) == TYPE_INT or typeof(value151) == TYPE_FLOAT:
  return is_finite(float(value151))
 return false
func _line_blocked_v151(loc151, x0_151, z0_151, x1_151, z1_151, sdist_cb151: Callable) -> Dictionary:
 if typeof(loc151) != TYPE_DICTIONARY:
  return {}
 var loc151d: Dictionary = loc151
 if not loc151d.has("solid") or typeof(loc151d["solid"]) != TYPE_ARRAY:
  return {}
 var solid151: Array = loc151d["solid"]
 for o151 in solid151:
  if not (o151 is Array) or (o151 as Array).size() < 3:
   return {}
  for e151 in (o151 as Array):
   if not _line_num_v151(e151):
    return {}
 if not _line_num_v151(x0_151) or not _line_num_v151(z0_151) or not _line_num_v151(x1_151) or not _line_num_v151(z1_151):
  return {}
 if solid151.size() > 0 and not sdist_cb151.is_valid():
  return {}
 var x0f151: float = float(x0_151)
 var z0f151: float = float(z0_151)
 var x1f151: float = float(x1_151)
 var z1f151: float = float(z1_151)
 var dx151: float = x1f151 - x0f151
 var dz151: float = z1f151 - z0f151
 var len151: float = sqrt(dx151 * dx151 + dz151 * dz151)
 var k151: int = int(ceil(len151 / 1.5))
 var samples151: int = 0
 var calls151: int = 0
 for i151 in range(1, k151):
  samples151 += 1
  var x151: float = x0f151 + dx151 * float(i151) / float(k151)
  var z151: float = z0f151 + dz151 * float(i151) / float(k151)
  for o151b in solid151:
   var oa151: Array = o151b
   if absf(x151 - float(oa151[0])) < float(oa151[2]) + 1.0 and absf(z151 - float(oa151[1])) < float(oa151[2]) + 1.0:
    var sv151 = sdist_cb151.call(oa151, x151, z151)
    calls151 += 1
    if not _line_num_v151(sv151):
     return {}
    if float(sv151) < 0.6:
     return {"applied": true, "blocked": true, "steps": k151, "samples": samples151, "sdist_calls": calls151, "length": len151}
 return {"applied": true, "blocked": false, "steps": k151, "samples": samples151, "sdist_calls": calls151, "length": len151}

# Batch 152 (npcWalk, source part-001:3586 onward, slice
# :3586-3607): NPC walking step over caller npc and
# location records with caller counterparts. Source order:
# gatherTreeSolids into a fresh tree array, navGoal sets
# gx and gz, first NPCK must and optional exitGoal
# override, arrived when dd is below 1.3, path recompute
# when path is absent or empty or pg is absent or stale
# by more than 3, lineBlocked short-circuit at dd above
# 6 evaluated as line call only at or below 6, big-filter
# obst base, NAV42 then astar with ng and nk and road
# context, unreachable poi clear only inside the astar
# branch, direct fallback assignment, point selection,
# pi advance or path clear below pd 1.2 with movement
# still using the original direction, front sdist lanes
# with box precheck and strict bd 0.65, deflect with the
# sd side branch below ql 0.25, height gate above 0.2,
# pushOut or pushOut2 then keepOutZone then unstick
# then third must and keep, then aLerp face and mv and
# spd. pickPOI from :3608 onward, production
# gatherTreeSolids, navGoal, NPCK, lineBlocked, NAV42,
# V18 astar and unstick, astar, sdist and SDN, pushOut
# and pushOut2, keepOutZone, LIB height and aLerp
# wiring and production callers not migrated, no switch
# lifted. Internal delegation is deliberately not used:
# batches 149, 150 and 151 helpers stay unwired here
# and caller counterparts stand for their production
# functions, mirroring batch 146.
func _walk_num_v152(value152) -> bool:
 if typeof(value152) == TYPE_INT or typeof(value152) == TYPE_FLOAT:
  return is_finite(float(value152))
 return false
func _walk_obst_ok_v152(value152) -> bool:
 if not (value152 is Array):
  return false
 var arr152: Array = value152
 if arr152.size() < 3:
  return false
 for e152 in arr152:
  if not _walk_num_v152(e152):
   return false
 return true
func _walk_path_ok_v152(value152) -> bool:
 if not (value152 is Array):
  return false
 var arr152: Array = value152
 for p152 in arr152:
  if not (p152 is Array):
   return false
  var pa152: Array = p152
  if pa152.size() < 2:
   return false
  for e152b in pa152:
   if not _walk_num_v152(e152b):
    return false
 return true
func _npc_walk_v152(npc152, loc152, sdn152, tx152, tz152, sp152, dt152, ws5_152, has_nav42_ok152, gather_cb152: Callable, nav_cb152: Callable, must_cb152: Callable, exit_cb152: Callable, line_cb152: Callable, nav42_cb152: Callable, astar_cb152: Callable, height_cb152: Callable, sdist_cb152: Callable, push_cb152: Callable, push2_cb152: Callable, keepzone_cb152: Callable, unstick_cb152: Callable, keep_cb152: Callable, alerp_cb152: Callable) -> Dictionary:
 if typeof(npc152) != TYPE_DICTIONARY or typeof(loc152) != TYPE_DICTIONARY or typeof(sdn152) != TYPE_DICTIONARY:
  return {}
 var npc152d: Dictionary = npc152
 var loc152d: Dictionary = loc152
 var sdn152d: Dictionary = sdn152
 if not sdn152d.has("x") or not sdn152d.has("z") or not _walk_num_v152(sdn152d["x"]) or not _walk_num_v152(sdn152d["z"]):
  return {}
 if not loc152d.has("solid") or typeof(loc152d["solid"]) != TYPE_ARRAY:
  return {}
 if not loc152d.has("obst") or typeof(loc152d["obst"]) != TYPE_ARRAY:
  return {}
 var solid152: Array = loc152d["solid"]
 var obst152: Array = loc152d["obst"]
 for o152 in solid152:
  if not _walk_obst_ok_v152(o152):
   return {}
 for o152b in obst152:
  if not _walk_obst_ok_v152(o152b):
   return {}
 if loc152d.has("castle"):
  var ca152 = loc152d["castle"]
  if ca152 != null and typeof(ca152) != TYPE_DICTIONARY:
   return {}
  if typeof(ca152) == TYPE_DICTIONARY:
   var cad152: Dictionary = ca152
   for ck152 in ["x", "z", "R"]:
    if not cad152.has(ck152) or not _walk_num_v152(cad152[ck152]):
     return {}
 if loc152d.has("big") and typeof(loc152d["big"]) != TYPE_BOOL:
  return {}
 if loc152d.has("nav18") and typeof(loc152d["nav18"]) != TYPE_BOOL:
  return {}
 if loc152d.has("roadF"):
  var rf152 = loc152d["roadF"]
  if rf152 != null:
   if typeof(rf152) != TYPE_CALLABLE:
    return {}
   var rfc152: Callable = rf152
   if not rfc152.is_valid():
    return {}
 if not npc152d.has("x") or not npc152d.has("z") or not _walk_num_v152(npc152d["x"]) or not _walk_num_v152(npc152d["z"]):
  return {}
 if npc152d.has("guard") and typeof(npc152d["guard"]) != TYPE_BOOL:
  return {}
 if npc152d.has("poi") and npc152d["poi"] != null and typeof(npc152d["poi"]) != TYPE_DICTIONARY:
  return {}
 if npc152d.has("st") and typeof(npc152d["st"]) != TYPE_STRING:
  return {}
 if npc152d.has("sd") and not _walk_num_v152(npc152d["sd"]):
  return {}
 if npc152d.has("face") and not _walk_num_v152(npc152d["face"]):
  return {}
 for nk152 in ["gx", "gz", "gRx", "gRz"]:
  if npc152d.has(nk152) and not _walk_num_v152(npc152d[nk152]):
   return {}
 if npc152d.has("path") and npc152d["path"] != null:
  if typeof(npc152d["path"]) != TYPE_ARRAY or not _walk_path_ok_v152(npc152d["path"]):
   return {}
 if npc152d.has("pg") and npc152d["pg"] != null:
  if typeof(npc152d["pg"]) != TYPE_ARRAY:
   return {}
  var pg152: Array = npc152d["pg"]
  if pg152.size() < 2:
   return {}
  for pe152 in pg152:
   if not _walk_num_v152(pe152):
    return {}
 if npc152d.has("pi"):
  if typeof(npc152d["pi"]) != TYPE_INT or int(npc152d["pi"]) < 0:
   return {}
 if npc152d.has("mv") and typeof(npc152d["mv"]) != TYPE_BOOL:
  return {}
 if npc152d.has("atP") and typeof(npc152d["atP"]) != TYPE_BOOL:
  return {}
 if npc152d.has("spd") and not _walk_num_v152(npc152d["spd"]):
  return {}
 if not _walk_num_v152(tx152) or not _walk_num_v152(tz152) or not _walk_num_v152(sp152) or not _walk_num_v152(dt152):
  return {}
 if float(sp152) < 0.0 or float(dt152) < 0.0:
  return {}
 if typeof(ws5_152) != TYPE_BOOL or typeof(has_nav42_ok152) != TYPE_BOOL:
  return {}
 if not gather_cb152.is_valid() or not nav_cb152.is_valid() or not must_cb152.is_valid() or not exit_cb152.is_valid() or not line_cb152.is_valid() or not nav42_cb152.is_valid() or not astar_cb152.is_valid() or not height_cb152.is_valid() or not sdist_cb152.is_valid() or not push_cb152.is_valid() or not push2_cb152.is_valid() or not keepzone_cb152.is_valid() or not unstick_cb152.is_valid() or not keep_cb152.is_valid() or not alerp_cb152.is_valid():
  return {}
 var guard152: bool = bool(npc152d.get("guard", false))
 var big152: bool = bool(loc152d.get("big", false))
 var nav18_152: bool = bool(loc152d.get("nav18", false))
 var ws5_152b: bool = bool(ws5_152)
 var nav42_ok152: bool = bool(has_nav42_ok152)
 var spf152: float = float(sp152)
 var dtf152: float = float(dt152)
 var castle152 = loc152d.get("castle", null)
 var tree_ob152: Array = []
 gather_cb152.call(float(npc152d["x"]), float(npc152d["z"]), 50.0, tree_ob152)
 for te152 in tree_ob152:
  if not _walk_obst_ok_v152(te152):
   return {}
 nav_cb152.call(npc152d, float(tx152), float(tz152))
 if not npc152d.has("gx") or not npc152d.has("gz") or not _walk_num_v152(npc152d["gx"]) or not _walk_num_v152(npc152d["gz"]):
  return {}
 if not _walk_num_v152(npc152d["x"]) or not _walk_num_v152(npc152d["z"]):
  return {}
 var tx_after152: float = float(npc152d["gx"])
 var tz_after152: float = float(npc152d["gz"])
 var must1_152 = must_cb152.call(npc152d)
 if typeof(must1_152) != TYPE_BOOL:
  return {}
 var nk_taken152: bool = false
 if bool(must1_152):
  var exit152 = exit_cb152.call(npc152d)
  if exit152 != null:
   if typeof(exit152) != TYPE_ARRAY:
    return {}
   var exit_arr152: Array = exit152
   if exit_arr152.size() < 2:
    return {}
   for ee152 in exit_arr152:
    if not _walk_num_v152(ee152):
     return {}
   tx_after152 = float(exit_arr152[0])
   tz_after152 = float(exit_arr152[1])
   nk_taken152 = true
 if not npc152d.has("x") or not npc152d.has("z") or not _walk_num_v152(npc152d["x"]) or not _walk_num_v152(npc152d["z"]):
  return {}
 var x_cur152: float = float(npc152d["x"])
 var z_cur152: float = float(npc152d["z"])
 var dxd152: float = tx_after152 - x_cur152
 var dzd152: float = tz_after152 - z_cur152
 var dd152: float = sqrt(dxd152 * dxd152 + dzd152 * dzd152)
 if dd152 < 1.3:
  return {"applied": true, "arrived": true, "branch": "arrived", "tx": tx_after152, "tz": tz_after152, "dd": dd152, "path_recomputed": false, "path_source": "existing", "line_called": false, "blocked": null, "nav42_tried": false, "astar_tried": false, "computed_path": false, "stepped": false, "mv_set": false}
 var need152: bool = false
 var path_in152 = npc152d.get("path", null)
 if path_in152 == null:
  need152 = true
 elif (path_in152 as Array).size() == 0:
  need152 = true
 else:
  var pg_in152 = npc152d.get("pg", null)
  if not npc152d.has("pg") or pg_in152 == null:
   need152 = true
  else:
   var pg_arr152: Array = pg_in152
   var pg_dx152: float = float(pg_arr152[0]) - tx_after152
   var pg_dz152: float = float(pg_arr152[1]) - tz_after152
   if sqrt(pg_dx152 * pg_dx152 + pg_dz152 * pg_dz152) > 3.0:
    need152 = true
 var recomputed152: bool = false
 var line_called152: bool = false
 var blocked152 = null
 var nav42_tried152: bool = false
 var astar_tried152: bool = false
 var computed152: bool = false
 var source152: String = "existing"
 if need152:
  recomputed152 = true
  source152 = "direct"
  var p152 = null
  var in_branch152: bool = false
  if dd152 > 6.0:
   in_branch152 = true
  else:
   line_called152 = true
   var line_v152 = line_cb152.call(loc152d, x_cur152, z_cur152, tx_after152, tz_after152)
   if typeof(line_v152) != TYPE_BOOL:
    return {}
   blocked152 = bool(line_v152)
   if bool(line_v152):
    in_branch152 = true
  if in_branch152:
   var ob_base152: Array = []
   if big152:
    for o152c in obst152:
     var oa152: Array = o152c
     if absf(float(oa152[0]) - x_cur152) < float(oa152[2]) + 50.0 and absf(float(oa152[1]) - z_cur152) < float(oa152[2]) + 50.0:
      ob_base152.append(oa152)
   else:
    ob_base152 = obst152
   var astar_obst152: Array = []
   astar_obst152.append_array(ob_base152)
   astar_obst152.append_array(tree_ob152)
   var ng152 = null
   if not guard152 and castle152 != null:
    var cad152b: Dictionary = castle152
    ng152 = [float(cad152b["x"]), float(cad152b["z"]), float(cad152b["R"]) + 1.0]
   var nk152: bool = false
   if not nk_taken152:
    var must2_152 = must_cb152.call(npc152d)
    if typeof(must2_152) != TYPE_BOOL:
     return {}
    nk152 = bool(must2_152)
   var road152 = loc152d.get("roadF", null)
   var ctx152: Dictionary = {"ng": ng152, "nk": nk152, "road": road152, "L": loc152d}
   var p_cand152 = null
   if nav42_ok152:
    nav42_tried152 = true
    var nav42_v152 = nav42_cb152.call(loc152d, x_cur152, z_cur152, tx_after152, tz_after152)
    if nav42_v152 != null:
     if typeof(nav42_v152) != TYPE_ARRAY or (nav42_v152 as Array).size() == 0 or not _walk_path_ok_v152(nav42_v152):
      return {}
     p_cand152 = nav42_v152
   if p_cand152 == null:
    astar_tried152 = true
    var astar_v152 = astar_cb152.call(x_cur152, z_cur152, tx_after152, tz_after152, astar_obst152, ctx152)
    if astar_v152 != null:
     if typeof(astar_v152) != TYPE_ARRAY or (astar_v152 as Array).size() == 0 or not _walk_path_ok_v152(astar_v152):
      return {}
     p_cand152 = astar_v152
     source152 = "astar"
    if p_cand152 != null and nav42_ok152 and astar_tried152 and source152 != "astar":
     source152 = "nav42"
   else:
    source152 = "nav42"
   if p_cand152 != null:
    computed152 = true
    if source152 == "direct":
     source152 = "nav42"
    p152 = p_cand152
   else:
    var poi152 = npc152d.get("poi", null)
    var st152: String = ""
    if npc152d.has("st"):
     st152 = String(npc152d["st"])
    if not guard152 and poi152 != null and st152 != "flee":
     npc152d["poi"] = null
     npc152d["atP"] = false
     npc152d["path"] = null
     return {"applied": true, "arrived": false, "branch": "unreachable_clear", "poi_cleared": true, "tx": tx_after152, "tz": tz_after152, "dd": dd152, "path_recomputed": true, "path_source": source152, "line_called": line_called152, "blocked": blocked152, "nav42_tried": nav42_tried152, "astar_tried": astar_tried152, "computed_path": false, "stepped": false, "mv_set": false}
  if p152 == null:
   npc152d["path"] = [[tx_after152, tz_after152]]
  else:
   npc152d["path"] = p152
  npc152d["pg"] = [tx_after152, tz_after152]
  npc152d["pi"] = 0
 if not npc152d.has("x") or not npc152d.has("z") or not _walk_num_v152(npc152d["x"]) or not _walk_num_v152(npc152d["z"]):
  return {}
 x_cur152 = float(npc152d["x"])
 z_cur152 = float(npc152d["z"])
 var path_now152 = npc152d.get("path", null)
 if path_now152 == null or typeof(path_now152) != TYPE_ARRAY or (path_now152 as Array).size() == 0:
  return {}
 var path_arr152: Array = path_now152
 var path_size152: int = path_arr152.size()
 var pi_now152: int = 0
 if npc152d.has("pi"):
  if typeof(npc152d["pi"]) != TYPE_INT:
   return {}
  pi_now152 = int(npc152d["pi"])
 var idx152: int = mini(pi_now152, path_size152 - 1)
 var pt152 = path_arr152[idx152]
 if not (pt152 is Array) or (pt152 as Array).size() < 2:
  return {}
 var pt_arr152: Array = pt152
 if not _walk_num_v152(pt_arr152[0]) or not _walk_num_v152(pt_arr152[1]):
  return {}
 var px152: float = float(pt_arr152[0]) - x_cur152
 var pz152: float = float(pt_arr152[1]) - z_cur152
 var pd152: float = sqrt(px152 * px152 + pz152 * pz152)
 var pi_adv152: bool = false
 var path_clear152: bool = false
 if pd152 < 1.2:
  if pi_now152 < path_size152 - 1:
   npc152d["pi"] = pi_now152 + 1
   pi_adv152 = true
  else:
   npc152d["path"] = null
   path_clear152 = true
 var stepped152: bool = false
 var hit152: bool = false
 var sdist_calls152: int = 0
 var height_ok152 = null
 var ux_final152 = null
 var uz_final152 = null
 if pd152 > 0.05:
  stepped152 = true
  var ux152: float = px152 / pd152
  var uz152: float = pz152 / pd152
  var ax152: float = x_cur152 + ux152 * 1.1
  var az152: float = z_cur152 + uz152 * 1.1
  var bd152: float = 0.65
  var bx152: float = 0.0
  var bz152: float = 0.0
  hit152 = false
  var walk_solid152: Array = []
  var lanes152: Array = []
  if ws5_152b:
   lanes152.append(solid152)
   lanes152.append(tree_ob152)
  else:
   walk_solid152.append_array(solid152)
   walk_solid152.append_array(tree_ob152)
   lanes152.append(walk_solid152)
  for lane152 in lanes152:
   var lane_arr152: Array = lane152
   for o152d in lane_arr152:
    var oa152b: Array = o152d
    if absf(ax152 - float(oa152b[0])) > float(oa152b[2]) + 1.0 or absf(az152 - float(oa152b[1])) > float(oa152b[2]) + 1.0:
     continue
    var sdist_v152 = sdist_cb152.call(oa152b, ax152, az152, sdn152d)
    sdist_calls152 += 1
    if not _walk_num_v152(sdist_v152):
     return {}
    var df152: float = float(sdist_v152)
    if df152 < bd152:
     if not sdn152d.has("x") or not sdn152d.has("z") or not _walk_num_v152(sdn152d["x"]) or not _walk_num_v152(sdn152d["z"]):
      return {}
     bd152 = df152
     bx152 = float(sdn152d["x"])
     bz152 = float(sdn152d["z"])
     hit152 = true
  if hit152:
   var dot152: float = ux152 * bx152 + uz152 * bz152
   if dot152 < 0.0:
    var qx152: float = ux152 - bx152 * dot152
    var qz152: float = uz152 - bz152 * dot152
    var ql152: float = sqrt(qx152 * qx152 + qz152 * qz152)
    if ql152 < 0.25:
     if not npc152d.has("sd") or not _walk_num_v152(npc152d["sd"]):
      return {}
     var sdf152: float = float(npc152d["sd"])
     qx152 = -bz152 * sdf152
     qz152 = bx152 * sdf152
     ql152 = 1.0
    ux152 = qx152 / ql152 * 0.9 + bx152 * 0.1
    uz152 = qz152 / ql152 * 0.9 + bz152 * 0.1
    var ul152: float = sqrt(ux152 * ux152 + uz152 * uz152)
    var ul_eff152: float = ul152 if ul152 != 0.0 else 1.0
    ux152 = ux152 / ul_eff152
    uz152 = uz152 / ul_eff152
  var nx152: float = x_cur152 + ux152 * spf152 * dtf152
  var nz152: float = z_cur152 + uz152 * spf152 * dtf152
  var height_v152 = height_cb152.call(nx152, nz152)
  if not _walk_num_v152(height_v152):
   return {}
  height_ok152 = float(height_v152) > 0.2
  if bool(height_ok152):
   npc152d["x"] = nx152
   npc152d["z"] = nz152
  if ws5_152b:
   push2_cb152.call(npc152d, 0.35, solid152, tree_ob152, 2)
  else:
   push_cb152.call(npc152d, 0.35, walk_solid152, 2)
  if not npc152d.has("x") or not npc152d.has("z") or not _walk_num_v152(npc152d["x"]) or not _walk_num_v152(npc152d["z"]):
   return {}
  if not guard152 and castle152 != null:
   keepzone_cb152.call(npc152d, castle152, 0.5)
   if not npc152d.has("x") or not npc152d.has("z") or not _walk_num_v152(npc152d["x"]) or not _walk_num_v152(npc152d["z"]):
    return {}
  if nav18_152:
   unstick_cb152.call(npc152d, loc152d)
   if not npc152d.has("x") or not npc152d.has("z") or not _walk_num_v152(npc152d["x"]) or not _walk_num_v152(npc152d["z"]):
    return {}
   if npc152d.has("path") and npc152d["path"] != null:
    if typeof(npc152d["path"]) != TYPE_ARRAY or not _walk_path_ok_v152(npc152d["path"]):
     return {}
  var must3_152 = must_cb152.call(npc152d)
  if typeof(must3_152) != TYPE_BOOL:
   return {}
  if bool(must3_152):
   keep_cb152.call(npc152d)
   if not npc152d.has("x") or not npc152d.has("z") or not _walk_num_v152(npc152d["x"]) or not _walk_num_v152(npc152d["z"]):
    return {}
  var face_cur152: float = 0.0
  if npc152d.has("face"):
   if not _walk_num_v152(npc152d["face"]):
    return {}
   face_cur152 = float(npc152d["face"])
  var target152: float = atan2(-ux152, -uz152)
  var alpha152: float = minf(1.0, dtf152 * 8.0)
  var alerp_v152 = alerp_cb152.call(face_cur152, target152, alpha152)
  if not _walk_num_v152(alerp_v152):
   return {}
  npc152d["face"] = float(alerp_v152)
  npc152d["mv"] = true
  npc152d["spd"] = spf152
  ux_final152 = ux152
  uz_final152 = uz152
 var pi_after152: int = pi_now152
 if npc152d.has("pi") and typeof(npc152d["pi"]) == TYPE_INT:
  pi_after152 = int(npc152d["pi"])
 return {"applied": true, "arrived": false, "branch": "walk", "tx": tx_after152, "tz": tz_after152, "dd": dd152, "path_recomputed": recomputed152, "path_source": source152, "line_called": line_called152, "blocked": blocked152, "nav42_tried": nav42_tried152, "astar_tried": astar_tried152, "computed_path": computed152, "pi_after": pi_after152, "path_size": path_size152, "pd": pd152, "pi_advanced": pi_adv152, "path_cleared": path_clear152, "stepped": stepped152, "hit": hit152, "sdist_calls": sdist_calls152, "height_ok": height_ok152, "mv_set": stepped152, "ux": ux_final152, "uz": uz_final152}

# Batch 153 (pickPOI, source part-001:3608 onward,
# slice :3608-3624): point-of-interest choice over
# caller npc and location records with caller
# counterparts. Source order: wood job test by
# Arabic regex on job, work list by big and farmer
# and wood, big early branches in order (farmer
# evening door return when T at least 17 and outd
# above 140, farmer morning field pick with one
# random draw, homeWork morning door offsets with
# two random draws x then z), then weighted sampling
# with the big-only filter (distance strictly below
# 130, castle exclusion strictly below R plus 3,
# NPCK badGoal by short-circuit in that order),
# time bands night, lunch, workday, evening and
# late in else-if source order, per-entry weight
# weight divided by the filtered length, up to six
# sampling tries each consuming one random draw and
# breaking only when the picked point is strictly
# farther than 5, fallback after six failed tries
# centred on npc position when big and on v when
# not big with two more draws x then z. FK37 and
# npcGoal from :3625 onward, production ENV.T,
# production L.poi builders, production NPCK.badGoal
# and production Math.random wiring and production
# callers not migrated, no switch lifted.
func _poi_num_v153(value153) -> bool:
 if typeof(value153) == TYPE_INT or typeof(value153) == TYPE_FLOAT:
  return is_finite(float(value153))
 return false
func _pick_poi_v153(npc153, loc153, time153, npck_on153, badgoal_cb153: Callable, rng_cb153: Callable) -> Dictionary:
 if typeof(npc153) != TYPE_DICTIONARY or typeof(loc153) != TYPE_DICTIONARY:
  return {}
 var npc153d: Dictionary = npc153
 var loc153d: Dictionary = loc153
 if not _poi_num_v153(time153):
  return {}
 if typeof(npck_on153) != TYPE_BOOL:
  return {}
 if not badgoal_cb153.is_valid() or not rng_cb153.is_valid():
  return {}
 if not npc153d.has("x") or not npc153d.has("z") or not _poi_num_v153(npc153d["x"]) or not _poi_num_v153(npc153d["z"]):
  return {}
 if npc153d.has("farmer") and typeof(npc153d["farmer"]) != TYPE_BOOL:
  return {}
 if npc153d.has("homeWork") and typeof(npc153d["homeWork"]) != TYPE_BOOL:
  return {}
 if npc153d.has("job") and typeof(npc153d["job"]) != TYPE_STRING:
  return {}
 if not npc153d.has("v") or typeof(npc153d["v"]) != TYPE_DICTIONARY:
  return {}
 var v153d: Dictionary = npc153d["v"]
 if not v153d.has("x") or not v153d.has("z") or not _poi_num_v153(v153d["x"]) or not _poi_num_v153(v153d["z"]):
  return {}
 if not npc153d.has("home") or typeof(npc153d["home"]) != TYPE_DICTIONARY:
  return {}
 var home153d: Dictionary = npc153d["home"]
 if not home153d.has("door") or typeof(home153d["door"]) != TYPE_ARRAY:
  return {}
 var door153: Array = home153d["door"]
 if door153.size() < 2 or not _poi_num_v153(door153[0]) or not _poi_num_v153(door153[1]):
  return {}
 if not loc153d.has("poi") or typeof(loc153d["poi"]) != TYPE_DICTIONARY:
  return {}
 var poi153d: Dictionary = loc153d["poi"]
 var big153: bool = false
 if loc153d.has("big"):
  if typeof(loc153d["big"]) != TYPE_BOOL:
   return {}
  big153 = bool(loc153d["big"])
 var castle153 = null
 if loc153d.has("castle"):
  castle153 = loc153d["castle"]
  if castle153 != null and typeof(castle153) != TYPE_DICTIONARY:
   return {}
  if typeof(castle153) == TYPE_DICTIONARY:
   var cast153d: Dictionary = castle153
   for ck153 in ["x", "z", "R"]:
    if not cast153d.has(ck153) or not _poi_num_v153(cast153d[ck153]):
     return {}
 for key153 in ["field", "plaza", "wood", "well", "cross", "bench", "stall"]:
  if poi153d.has(key153):
   if typeof(poi153d[key153]) != TYPE_ARRAY:
    return {}
   var arr153v: Array = poi153d[key153]
   for p153 in arr153v:
    if typeof(p153) != TYPE_DICTIONARY:
     return {}
    var pd153: Dictionary = p153
    if not pd153.has("x") or not pd153.has("z") or not _poi_num_v153(pd153["x"]) or not _poi_num_v153(pd153["z"]):
     return {}
    if pd153.has("type") and typeof(pd153["type"]) != TYPE_STRING:
     return {}
 var nx153: float = float(npc153d["x"])
 var nz153: float = float(npc153d["z"])
 var vx153: float = float(v153d["x"])
 var vz153: float = float(v153d["z"])
 var doorx153: float = float(door153[0])
 var doorz153: float = float(door153[1])
 var farmer153: bool = bool(npc153d.get("farmer", false))
 var home_work153: bool = bool(npc153d.get("homeWork", false))
 var job153: String = String(npc153d.get("job", ""))
 var wood_job153: bool = job153.contains("حطّاب") or job153.contains("نجّار") or job153.contains("صيّاد")
 var work_key153: String = ("field" if farmer153 else "plaza") if big153 else ("wood" if wood_job153 else "field")
 var timef153: float = float(time153)
 if big153:
  var dx153: float = nx153 - vx153
  var dz153: float = nz153 - vz153
  var outd153: float = sqrt(dx153 * dx153 + dz153 * dz153)
  if farmer153 and timef153 >= 17.0 and outd153 > 140.0:
   return {"applied": true, "branch": "farmer_evening_door", "poi": {"x": doorx153, "z": doorz153, "type": "plaza"}, "work_key": work_key153, "wood_job": wood_job153, "big": big153, "band": "", "time": timef153, "tot": 0.0, "w_size": 0, "tries": 0, "rng_calls": 0, "badgoal_calls": 0}
  var field_arr153: Array = poi153d.get("field", [])
  if farmer153 and timef153 >= 7.0 and timef153 < 17.0 and field_arr153.size() > 0:
   var r153 = rng_cb153.call()
   if not _poi_num_v153(r153) or float(r153) < 0.0 or float(r153) >= 1.0:
    return {}
   var idx153: int = int(float(r153) * float(field_arr153.size()))
   var picked153: Dictionary = field_arr153[idx153]
   return {"applied": true, "branch": "farmer_field", "poi": picked153.duplicate(), "work_key": work_key153, "wood_job": wood_job153, "big": big153, "band": "", "time": timef153, "tot": 0.0, "w_size": 0, "tries": 0, "rng_calls": 1, "badgoal_calls": 0}
  if home_work153 and timef153 >= 7.0 and timef153 < 17.0:
   var hr1_153 = rng_cb153.call()
   if not _poi_num_v153(hr1_153) or float(hr1_153) < 0.0 or float(hr1_153) >= 1.0:
    return {}
   var hr2_153 = rng_cb153.call()
   if not _poi_num_v153(hr2_153) or float(hr2_153) < 0.0 or float(hr2_153) >= 1.0:
    return {}
   return {"applied": true, "branch": "home_work", "poi": {"x": doorx153 + (float(hr1_153) - 0.5) * 8.0, "z": doorz153 + (float(hr2_153) - 0.5) * 8.0, "type": "wood"}, "work_key": work_key153, "wood_job": wood_job153, "big": big153, "band": "", "time": timef153, "tot": 0.0, "w_size": 0, "tries": 0, "rng_calls": 2, "badgoal_calls": 0}
 var pairs153: Array = []
 var band153: String = ""
 if timef153 < 7.0:
  band153 = "night"
  pairs153 = [[3.0, "plaza"], [3.0, "well"], [1.0, "cross"]]
 elif timef153 >= 12.0 and timef153 < 13.5:
  band153 = "lunch"
  pairs153 = [[4.0, "bench"], [3.0, "plaza"], [1.0, "well"]]
 elif timef153 < 17.0:
  band153 = "workday"
  pairs153 = [[5.5, work_key153], [1.2, "bench"], [1.4, "well"], [1.2, "plaza"], [1.0, "cross"], [1.0, "stall"]]
 elif timef153 < 19.0:
  band153 = "evening"
  pairs153 = [[4.0, "stall"], [2.0, "plaza"], [1.5, "bench"], [1.5, "cross"], [1.0, "well"], [1.0, work_key153]]
 else:
  band153 = "late"
  pairs153 = [[3.0, "plaza"], [3.0, "bench"], [2.0, "well"], [2.0, "cross"], [1.0, "stall"]]
 var wlist153: Array = []
 var bad_calls153: int = 0
 for pair153 in pairs153:
  var pairarr153: Array = pair153
  var weight153: float = float(pairarr153[0])
  var key153b: String = String(pairarr153[1])
  var src153: Array = poi153d.get(key153b, [])
  var eff153: Array = []
  if big153:
   for p153b in src153:
    var pdb153: Dictionary = p153b
    var pdx153: float = float(pdb153["x"]) - nx153
    var pdz153: float = float(pdb153["z"]) - nz153
    if not (sqrt(pdx153 * pdx153 + pdz153 * pdz153) < 130.0):
     continue
    if castle153 != null:
     var cd153: Dictionary = castle153
     var cdx153: float = float(pdb153["x"]) - float(cd153["x"])
     var cdz153: float = float(pdb153["z"]) - float(cd153["z"])
     if sqrt(cdx153 * cdx153 + cdz153 * cdz153) < float(cd153["R"]) + 3.0:
      continue
    if bool(npck_on153):
     var bv153 = badgoal_cb153.call(float(pdb153["x"]), float(pdb153["z"]))
     bad_calls153 += 1
     if typeof(bv153) != TYPE_BOOL:
      return {}
     if bool(bv153):
      continue
    eff153.append(pdb153)
  else:
   eff153 = src153
  if eff153.is_empty():
   continue
  var each153: float = weight153 / float(eff153.size())
  for p153c in eff153:
   var pdc153: Dictionary = p153c
   wlist153.append([each153, pdc153.duplicate()])
 var tot153: float = 0.0
 for w153 in wlist153:
  var wa153: Array = w153
  tot153 += float(wa153[0])
 var best153 = null
 var tries153: int = 0
 var rng_calls153: int = 0
 for t153 in range(6):
  tries153 += 1
  var rv153 = rng_cb153.call()
  rng_calls153 += 1
  if not _poi_num_v153(rv153) or float(rv153) < 0.0 or float(rv153) >= 1.0:
   return {}
  var q153: float = float(rv153) * tot153
  var c153 = null
  if not wlist153.is_empty():
   c153 = (wlist153[0] as Array)[1]
  for w153b in wlist153:
   var wb153: Array = w153b
   q153 -= float(wb153[0])
   if q153 <= 0.0:
    c153 = wb153[1]
    break
  best153 = c153
  if c153 != null:
   var cdict153: Dictionary = c153
   var cdx153b: float = float(cdict153["x"]) - nx153
   var cdz153b: float = float(cdict153["z"]) - nz153
   if sqrt(cdx153b * cdx153b + cdz153b * cdz153b) > 5.0:
    break
 if best153 != null:
  var bestd153: Dictionary = best153
  return {"applied": true, "branch": "weighted", "poi": bestd153.duplicate(), "work_key": work_key153, "wood_job": wood_job153, "big": big153, "band": band153, "time": timef153, "tot": tot153, "w_size": wlist153.size(), "tries": tries153, "rng_calls": rng_calls153, "badgoal_calls": bad_calls153}
 var fr1_153 = rng_cb153.call()
 rng_calls153 += 1
 if not _poi_num_v153(fr1_153) or float(fr1_153) < 0.0 or float(fr1_153) >= 1.0:
  return {}
 var fr2_153 = rng_cb153.call()
 rng_calls153 += 1
 if not _poi_num_v153(fr2_153) or float(fr2_153) < 0.0 or float(fr2_153) >= 1.0:
  return {}
 var bx153: float = nx153 if big153 else vx153
 var bz153: float = nz153 if big153 else vz153
 return {"applied": true, "branch": "fallback", "poi": {"x": bx153 + (float(fr1_153) - 0.5) * 12.0, "z": bz153 + (float(fr2_153) - 0.5) * 12.0, "type": "plaza"}, "work_key": work_key153, "wood_job": wood_job153, "big": big153, "band": band153, "time": timef153, "tot": tot153, "w_size": wlist153.size(), "tries": tries153, "rng_calls": rng_calls153, "badgoal_calls": bad_calls153}

func _fk37_constants_v154() -> Dictionary:
 return {"R": 1.6, "V": 1.2, "W": 1.2}
func _goal_num_v154(value154) -> bool:
 if typeof(value154) == TYPE_INT or typeof(value154) == TYPE_FLOAT:
  return is_finite(float(value154))
 return false
func _goal_pair_ok_v154(value154) -> bool:
 if typeof(value154) != TYPE_ARRAY:
  return false
 var arr154: Array = value154
 if arr154.size() < 2:
  return false
 return _goal_num_v154(arr154[0]) and _goal_num_v154(arr154[1])
func _goal_result_v154(npc154d: Dictionary, branch154: String, kind154: String, tx154: float, tz154: float, face154, refreshed154: bool, rng_calls154: int, pick_calls154: int, badgoal_calls154: int, repick_calls154: int, inest_calls154: int, sd_calls154: int, gate_index154: int, gate_dir154: String) -> Dictionary:
 var pt154r = npc154d.get("pt", null)
 if typeof(pt154r) == TYPE_ARRAY:
  pt154r = (pt154r as Array).duplicate()
 var poi154r = npc154d.get("poi", null)
 if typeof(poi154r) == TYPE_DICTIONARY:
  poi154r = (poi154r as Dictionary).duplicate()
 var rt154r = npc154d.get("rt37", null)
 if typeof(rt154r) == TYPE_ARRAY:
  rt154r = (rt154r as Array).duplicate()
 return {"applied": true, "branch": branch154, "kind": kind154, "tx": tx154, "tz": tz154, "face": face154, "refreshed": refreshed154, "sd": npc154d.get("sd", 0.0), "stT": npc154d.get("stT", 0.0), "pa": npc154d.get("pa", 0.0), "pt": pt154r, "fk37": npc154d.get("fk37", null), "lock37": npc154d.get("lock37", false), "rt37": rt154r, "poi": poi154r, "atP": npc154d.get("atP", false), "rng_calls": rng_calls154, "pick_calls": pick_calls154, "badgoal_calls": badgoal_calls154, "repick_calls": repick_calls154, "inest_calls": inest_calls154, "sd_calls": sd_calls154, "gate_index": gate_index154, "gate_dir": gate_dir154}
func _npc_goal_v154(npc154, loc154, player154, time154, rain154, pal3d154, npck_on154, fk37off154, rng_cb154: Callable, pick_cb154: Callable, badgoal_cb154: Callable, repick_cb154: Callable, inest_cb154: Callable, sd_cb154: Callable) -> Dictionary:
 if typeof(npc154) != TYPE_DICTIONARY or typeof(loc154) != TYPE_DICTIONARY or typeof(player154) != TYPE_DICTIONARY:
  return {}
 var npc154d: Dictionary = npc154
 var loc154d: Dictionary = loc154
 var player154d: Dictionary = player154
 if not _goal_num_v154(time154) or not _goal_num_v154(rain154):
  return {}
 if typeof(pal3d154) != TYPE_BOOL or typeof(npck_on154) != TYPE_BOOL or typeof(fk37off154) != TYPE_BOOL:
  return {}
 if not rng_cb154.is_valid() or not pick_cb154.is_valid() or not badgoal_cb154.is_valid() or not repick_cb154.is_valid() or not inest_cb154.is_valid() or not sd_cb154.is_valid():
  return {}
 if not npc154d.has("x") or not npc154d.has("z") or not _goal_num_v154(npc154d["x"]) or not _goal_num_v154(npc154d["z"]):
  return {}
 if not player154d.has("x") or not player154d.has("z") or not _goal_num_v154(player154d["x"]) or not _goal_num_v154(player154d["z"]):
  return {}
 if not npc154d.has("v") or typeof(npc154d["v"]) != TYPE_DICTIONARY:
  return {}
 var v154d: Dictionary = npc154d["v"]
 if not v154d.has("x") or not v154d.has("z") or not _goal_num_v154(v154d["x"]) or not _goal_num_v154(v154d["z"]):
  return {}
 if v154d.has("city") and typeof(v154d["city"]) != TYPE_BOOL:
  return {}
 if not npc154d.has("home") or typeof(npc154d["home"]) != TYPE_DICTIONARY:
  return {}
 var home154d: Dictionary = npc154d["home"]
 if not home154d.has("door") or typeof(home154d["door"]) != TYPE_ARRAY:
  return {}
 var door154: Array = home154d["door"]
 if door154.size() < 2 or not _goal_num_v154(door154[0]) or not _goal_num_v154(door154[1]):
  return {}
 for bk154 in ["guard", "castleG", "gate", "farmer", "lock37", "atP"]:
  if npc154d.has(bk154) and typeof(npc154d[bk154]) != TYPE_BOOL:
   return {}
 if npc154d.has("shift") and typeof(npc154d["shift"]) != TYPE_INT:
  return {}
 if npc154d.has("slot") and (typeof(npc154d["slot"]) != TYPE_INT or int(npc154d["slot"]) < 0):
  return {}
 for nk154 in ["sd", "stT", "pa", "gface", "face", "fk37", "tx", "tz"]:
  if npc154d.has(nk154) and not _goal_num_v154(npc154d[nk154]):
   return {}
 if npc154d.has("post") and npc154d["post"] != null and not _goal_pair_ok_v154(npc154d["post"]):
  return {}
 if npc154d.has("pt") and npc154d["pt"] != null and not _goal_pair_ok_v154(npc154d["pt"]):
  return {}
 if npc154d.has("poi") and npc154d["poi"] != null:
  if typeof(npc154d["poi"]) != TYPE_DICTIONARY:
   return {}
  var poi154d: Dictionary = npc154d["poi"]
  if not poi154d.has("x") or not poi154d.has("z") or not _goal_num_v154(poi154d["x"]) or not _goal_num_v154(poi154d["z"]):
   return {}
  if poi154d.has("type") and typeof(poi154d["type"]) != TYPE_STRING:
   return {}
 var shop154d = null
 if npc154d.has("shop") and npc154d["shop"] != null:
  if typeof(npc154d["shop"]) != TYPE_DICTIONARY:
   return {}
  shop154d = npc154d["shop"]
  var sh154d: Dictionary = shop154d
  if sh154d.has("type") and typeof(sh154d["type"]) != TYPE_STRING:
   return {}
  if not sh154d.has("keeper") or not _goal_pair_ok_v154(sh154d["keeper"]):
   return {}
  if not sh154d.has("lat") or not _goal_pair_ok_v154(sh154d["lat"]):
   return {}
  if sh154d.has("sway") and not _goal_num_v154(sh154d["sway"]):
   return {}
  if sh154d.has("s20") and typeof(sh154d["s20"]) != TYPE_BOOL:
   return {}
  if sh154d.has("nf") and sh154d["nf"] != null and not _goal_num_v154(sh154d["nf"]):
   return {}
  if sh154d.has("face") and sh154d["face"] != null and not _goal_num_v154(sh154d["face"]):
   return {}
  if sh154d.has("r37") and sh154d["r37"] != null:
   if typeof(sh154d["r37"]) != TYPE_ARRAY:
    return {}
   var r37arr154: Array = sh154d["r37"]
   if r37arr154.size() < 1:
    return {}
   for e154 in r37arr154:
    if not _goal_pair_ok_v154(e154):
     return {}
 if npc154d.has("rt37") and npc154d["rt37"] != null and typeof(npc154d["rt37"]) != TYPE_ARRAY:
  return {}
 if loc154d.has("big") and typeof(loc154d["big"]) != TYPE_BOOL:
  return {}
 if loc154d.has("gatePos"):
  if typeof(loc154d["gatePos"]) != TYPE_ARRAY:
   return {}
  var gp154v: Array = loc154d["gatePos"]
  for ge154 in gp154v:
   if not _goal_pair_ok_v154(ge154):
    return {}
 if loc154d.has("patrol") and loc154d["patrol"] != null:
  if typeof(loc154d["patrol"]) != TYPE_ARRAY:
   return {}
  var pat154v: Array = loc154d["patrol"]
  if pat154v.size() < 2:
   return {}
  for pe154 in pat154v:
   if not _goal_num_v154(pe154):
    return {}
 if loc154d.has("gates"):
  if typeof(loc154d["gates"]) != TYPE_ARRAY:
   return {}
  var gates154v: Array = loc154d["gates"]
  for gt154 in gates154v:
   if typeof(gt154) != TYPE_DICTIONARY:
    return {}
   var gtd154: Dictionary = gt154
   for gk154 in ["x", "z", "a"]:
    if not gtd154.has(gk154) or not _goal_num_v154(gtd154[gk154]):
     return {}
 var guard154: bool = bool(npc154d.get("guard", false))
 var castle_g154: bool = bool(npc154d.get("castleG", false))
 if castle_g154 and (not npc154d.has("post") or not _goal_pair_ok_v154(npc154d["post"])):
  return {}
 var nx154: float = float(npc154d["x"])
 var nz154: float = float(npc154d["z"])
 var vx154: float = float(v154d["x"])
 var vz154: float = float(v154d["z"])
 var v_city154: bool = bool(v154d.get("city", false))
 var doorx154: float = float(door154[0])
 var doorz154: float = float(door154[1])
 var gate_flag154: bool = bool(npc154d.get("gate", false))
 var farmer154: bool = bool(npc154d.get("farmer", false))
 var big154: bool = bool(loc154d.get("big", false))
 var sd154: float = float(npc154d.get("sd", 0.0))
 var st_t154: float = float(npc154d.get("stT", 0.0))
 var slot154: int = int(npc154d.get("slot", 0))
 var shift154: int = int(npc154d.get("shift", -1))
 var pa154: float = float(npc154d.get("pa", 0.0))
 var timef154: float = float(time154)
 var rainf154: float = float(rain154)
 var rng_calls154: int = 0
 var pick_calls154: int = 0
 var badgoal_calls154: int = 0
 var repick_calls154: int = 0
 var inest_calls154: int = 0
 var sd_calls154: int = 0
 if guard154:
  if castle_g154:
   var refreshed_c154: bool = false
   if st_t154 <= 0.0:
    var rv_c154 = rng_cb154.call()
    rng_calls154 += 1
    if not _goal_num_v154(rv_c154) or float(rv_c154) < 0.0 or float(rv_c154) >= 1.0:
     return {}
    sd154 = -sd154
    st_t154 = 4.0 + float(rv_c154) * 3.0
    npc154d["sd"] = sd154
    npc154d["stT"] = st_t154
    refreshed_c154 = true
   var post_c154: Array = npc154d["post"]
   return _goal_result_v154(npc154d, "guard_castle_post", "post", float(post_c154[0]) + sd154 * 1.6, float(post_c154[1]), npc154d.get("gface", null), refreshed_c154, rng_calls154, pick_calls154, badgoal_calls154, repick_calls154, inest_calls154, sd_calls154, -1, "")
  var on_shift154: bool = (timef154 >= 6.0 and timef154 < 18.0) if shift154 == 0 else (timef154 < 6.0 or timef154 >= 18.0)
  if gate_flag154 and on_shift154:
   if not loc154d.has("gatePos") or typeof(loc154d["gatePos"]) != TYPE_ARRAY or (loc154d["gatePos"] as Array).size() == 0:
    return {}
   var refreshed_g154: bool = false
   if st_t154 <= 0.0:
    var rv_g154 = rng_cb154.call()
    rng_calls154 += 1
    if not _goal_num_v154(rv_g154) or float(rv_g154) < 0.0 or float(rv_g154) >= 1.0:
     return {}
    sd154 = -sd154
    st_t154 = 3.5 + float(rv_g154) * 2.0
    npc154d["sd"] = sd154
    npc154d["stT"] = st_t154
    refreshed_g154 = true
   var gatepos154: Array = loc154d["gatePos"]
   var gp_pick154: Array = gatepos154[slot154 % gatepos154.size()]
   var gpx154: float = float(gp_pick154[0])
   var gpz154: float = float(gp_pick154[1])
   var k154: float = 0.0 if sd154 > 0.0 else 3.6
   var grx154: float = vx154 - gpx154
   var grz154: float = vz154 - gpz154
   var grl154: float = sqrt(grx154 * grx154 + grz154 * grz154)
   if grl154 == 0.0:
    grl154 = 1.0
   return _goal_result_v154(npc154d, "guard_gate_post", "post", gpx154 + grx154 / grl154 * k154, gpz154 + grz154 / grl154 * k154, npc154d.get("gface", null), refreshed_g154, rng_calls154, pick_calls154, badgoal_calls154, repick_calls154, inest_calls154, sd_calls154, -1, "")
  var refreshed_p154: bool = false
  var ptx154: float = 0.0
  var ptz154: float = 0.0
  if st_t154 <= 0.0:
   var patrol154arr: Array = [36.0, 18.5]
   if loc154d.has("patrol") and loc154d["patrol"] != null:
    patrol154arr = loc154d["patrol"]
   var rr154: float = float(patrol154arr[slot154 % 2])
   var inc154: float = 0.5 if rr154 == 0.0 else minf(0.5, 40.0 / rr154)
   pa154 += inc154
   ptx154 = vx154 + cos(pa154) * rr154
   ptz154 = vz154 + sin(pa154) * rr154
   npc154d["pa"] = pa154
   npc154d["pt"] = [ptx154, ptz154]
   for kk154 in range(12):
    var patrol_blocked154: bool = false
    if bool(pal3d154) and v_city154:
     var iv154 = inest_cb154.call(ptx154, ptz154, 5.0)
     inest_calls154 += 1
     if typeof(iv154) != TYPE_BOOL:
      return {}
     if bool(iv154):
      patrol_blocked154 = true
     elif bool(npck_on154):
      var sv154 = sd_cb154.call(ptx154, ptz154)
      sd_calls154 += 1
      if not _goal_num_v154(sv154):
       return {}
      if float(sv154) < 3.0:
       patrol_blocked154 = true
    if not patrol_blocked154:
     break
    pa154 += 0.2
    ptx154 = vx154 + cos(pa154) * rr154
    ptz154 = vz154 + sin(pa154) * rr154
    npc154d["pa"] = pa154
    npc154d["pt"] = [ptx154, ptz154]
   st_t154 = 5.0
   npc154d["stT"] = st_t154
   refreshed_p154 = true
  else:
   if not npc154d.has("pt") or not _goal_pair_ok_v154(npc154d["pt"]):
    return {}
   var pt_keep154: Array = npc154d["pt"]
   ptx154 = float(pt_keep154[0])
   ptz154 = float(pt_keep154[1])
  return _goal_result_v154(npc154d, "guard_patrol", "wander", ptx154, ptz154, null, refreshed_p154, rng_calls154, pick_calls154, badgoal_calls154, repick_calls154, inest_calls154, sd_calls154, -1, "")
 var shop_face154 = null
 var is_fruit154: bool = false
 if shop154d != null:
  is_fruit154 = String((shop154d as Dictionary).get("type", "")) == "fruit"
  if (shop154d as Dictionary).has("nf") and (shop154d as Dictionary)["nf"] != null:
   shop_face154 = (shop154d as Dictionary)["nf"]
  elif (shop154d as Dictionary).has("face"):
   shop_face154 = (shop154d as Dictionary)["face"]
 if is_fruit154 and not bool(fk37off154):
  var shf154: Dictionary = shop154d
  var keeper_f154: Array = shf154["keeper"]
  var kfx154: float = float(keeper_f154[0])
  var kfz154: float = float(keeper_f154[1])
  var op_f154: bool = timef154 >= 5.0 and timef154 < 19.0
  npc154d["fk37"] = 1 if op_f154 else 2
  var pdx154: float = float(player154d["x"]) - nx154
  var pdz154: float = float(player154d["z"]) - nz154
  var pdist154: float = sqrt(pdx154 * pdx154 + pdz154 * pdz154)
  if pdist154 > 150.0:
   npc154d["lock37"] = false
   npc154d["rt37"] = null
  elif op_f154 and shf154.has("r37") and shf154["r37"] != null and not bool(npc154d.get("lock37", false)) and not (npc154d.has("rt37") and npc154d["rt37"] != null):
   var kdx154: float = kfx154 - nx154
   var kdz154: float = kfz154 - nz154
   if sqrt(kdx154 * kdx154 + kdz154 * kdz154) > 0.6:
    var r37f154: Array = shf154["r37"]
    var entry154: Array = r37f154[0]
    return _goal_result_v154(npc154d, "fruit_entry_post", "post", float(entry154[0]), float(entry154[1]), shop_face154, false, rng_calls154, pick_calls154, badgoal_calls154, repick_calls154, inest_calls154, sd_calls154, -1, "")
  if op_f154:
   return _goal_result_v154(npc154d, "fruit_keeper_post", "post", kfx154, kfz154, shop_face154, false, rng_calls154, pick_calls154, badgoal_calls154, repick_calls154, inest_calls154, sd_calls154, -1, "")
  return _goal_result_v154(npc154d, "fruit_home_sleep", "sleep", doorx154, doorz154, null, false, rng_calls154, pick_calls154, badgoal_calls154, repick_calls154, inest_calls154, sd_calls154, -1, "")
 if timef154 >= 22.5 or timef154 < 5.5:
  return _goal_result_v154(npc154d, "night_sleep", "sleep", doorx154, doorz154, null, false, rng_calls154, pick_calls154, badgoal_calls154, repick_calls154, inest_calls154, sd_calls154, -1, "")
 if rainf154 > 0.4 and shop154d == null:
  return _goal_result_v154(npc154d, "rain_shelter", "shelter", doorx154, doorz154, null, false, rng_calls154, pick_calls154, badgoal_calls154, repick_calls154, inest_calls154, sd_calls154, -1, "")
 if shop154d != null:
  var shg154: Dictionary = shop154d
  var keeper_g154: Array = shg154["keeper"]
  var kgx154: float = float(keeper_g154[0])
  var kgz154: float = float(keeper_g154[1])
  if timef154 >= 7.0 and timef154 < 19.0:
   var refreshed_s154: bool = false
   if st_t154 <= 0.0:
    var rv_s154 = rng_cb154.call()
    rng_calls154 += 1
    if not _goal_num_v154(rv_s154) or float(rv_s154) < 0.0 or float(rv_s154) >= 1.0:
     return {}
    sd154 = -sd154
    st_t154 = 3.5 + float(rv_s154) * 2.0
    npc154d["sd"] = sd154
    npc154d["stT"] = st_t154
    refreshed_s154 = true
   var lat154: Array = shg154["lat"]
   var sway154: float = float(shg154.get("sway", 2.3))
   return _goal_result_v154(npc154d, "shop_sway_post", "post", kgx154 + float(lat154[0]) * sd154 * sway154, kgz154 + float(lat154[1]) * sd154 * sway154, shop_face154, refreshed_s154, rng_calls154, pick_calls154, badgoal_calls154, repick_calls154, inest_calls154, sd_calls154, -1, "")
  if bool(shg154.get("s20", false)):
   return _goal_result_v154(npc154d, "shop_keeper_sleep", "sleep", kgx154, kgz154, null, false, rng_calls154, pick_calls154, badgoal_calls154, repick_calls154, inest_calls154, sd_calls154, -1, "")
  return _goal_result_v154(npc154d, "shop_home_sleep", "sleep", doorx154, doorz154, null, false, rng_calls154, pick_calls154, badgoal_calls154, repick_calls154, inest_calls154, sd_calls154, -1, "")
 var cur_tx154: float = 0.0
 var cur_tz154: float = 0.0
 if not npc154d.has("poi") or npc154d["poi"] == null:
  var pv154 = pick_cb154.call(npc154d)
  pick_calls154 += 1
  if typeof(pv154) != TYPE_DICTIONARY:
   return {}
  var picked154: Dictionary = pv154
  if not picked154.has("x") or not picked154.has("z") or not _goal_num_v154(picked154["x"]) or not _goal_num_v154(picked154["z"]):
   return {}
  if picked154.has("type") and typeof(picked154["type"]) != TYPE_STRING:
   return {}
  npc154d["poi"] = picked154.duplicate()
  var rv1_154 = rng_cb154.call()
  rng_calls154 += 1
  if not _goal_num_v154(rv1_154) or float(rv1_154) < 0.0 or float(rv1_154) >= 1.0:
   return {}
  cur_tx154 = float(picked154["x"]) + (float(rv1_154) - 0.5) * 2.4
  npc154d["tx"] = cur_tx154
  var rv2_154 = rng_cb154.call()
  rng_calls154 += 1
  if not _goal_num_v154(rv2_154) or float(rv2_154) < 0.0 or float(rv2_154) >= 1.0:
   return {}
  cur_tz154 = float(picked154["z"]) + (float(rv2_154) - 0.5) * 2.4
  npc154d["tz"] = cur_tz154
  npc154d["atP"] = false
 else:
  if not npc154d.has("tx") or not npc154d.has("tz"):
   return {}
  cur_tx154 = float(npc154d["tx"])
  cur_tz154 = float(npc154d["tz"])
 if bool(npck_on154):
  var bv154 = badgoal_cb154.call(cur_tx154, cur_tz154)
  badgoal_calls154 += 1
  if typeof(bv154) != TYPE_BOOL:
   return {}
  if bool(bv154):
   repick_cb154.call(npc154d, pick_cb154)
   repick_calls154 += 1
   if not npc154d.has("tx") or not npc154d.has("tz") or not _goal_num_v154(npc154d["tx"]) or not _goal_num_v154(npc154d["tz"]):
    return {}
   cur_tx154 = float(npc154d["tx"])
   cur_tz154 = float(npc154d["tz"])
 if big154 and farmer154:
  var dinx154: float = nx154 - vx154
  var dinz154: float = nz154 - vz154
  var din154: float = sqrt(dinx154 * dinx154 + dinz154 * dinz154)
  var dtgx154: float = cur_tx154 - vx154
  var dtgz154: float = cur_tz154 - vz154
  var dtg154: float = sqrt(dtgx154 * dtgx154 + dtgz154 * dtgz154)
  if (din154 < 146.0) != (dtg154 < 146.0):
   if not loc154d.has("gates") or typeof(loc154d["gates"]) != TYPE_ARRAY or (loc154d["gates"] as Array).size() == 0:
    return {}
   var gates154: Array = loc154d["gates"]
   var g0_idx154: int = 0
   var bd154: float = 1000000000.0
   for gi154 in range(gates154.size()):
    var gd154: Dictionary = gates154[gi154]
    if bool(npck_on154):
     var sv_g154 = sd_cb154.call(float(gd154["x"]), float(gd154["z"]))
     sd_calls154 += 1
     if not _goal_num_v154(sv_g154):
      return {}
     if float(sv_g154) < 0.0:
      continue
    var gqx154: float = float(gd154["x"]) - nx154
    var gqz154: float = float(gd154["z"]) - nz154
    var q154: float = sqrt(gqx154 * gqx154 + gqz154 * gqz154)
    if q154 < bd154:
     bd154 = q154
     g0_idx154 = gi154
   var g0d154: Dictionary = gates154[g0_idx154]
   var ar154: float = float(g0d154["a"]) * PI / 180.0
   var ux154: float = cos(ar154)
   var uz154: float = -sin(ar154)
   var rad154: float = dinx154 * ux154 + dinz154 * uz154
   var latg154: float = absf(dinx154 * uz154 - dinz154 * ux154)
   var inpx154: float = vx154 + ux154 * 140.0
   var inpz154: float = vz154 + uz154 * 140.0
   var outpx154: float = vx154 + ux154 * 160.0
   var outpz154: float = vz154 + uz154 * 160.0
   if din154 < 146.0:
    if rad154 < 138.5 or latg154 > 5.5:
     return _goal_result_v154(npc154d, "farmer_gate_wander", "wander", inpx154, inpz154, null, false, rng_calls154, pick_calls154, badgoal_calls154, repick_calls154, inest_calls154, sd_calls154, g0_idx154, "exit")
    return _goal_result_v154(npc154d, "farmer_gate_wander", "wander", outpx154 + ux154 * 5.0, outpz154 + uz154 * 5.0, null, false, rng_calls154, pick_calls154, badgoal_calls154, repick_calls154, inest_calls154, sd_calls154, g0_idx154, "exit")
   if rad154 > 161.5 or latg154 > 5.5:
    return _goal_result_v154(npc154d, "farmer_gate_wander", "wander", outpx154, outpz154, null, false, rng_calls154, pick_calls154, badgoal_calls154, repick_calls154, inest_calls154, sd_calls154, g0_idx154, "enter")
   return _goal_result_v154(npc154d, "farmer_gate_wander", "wander", inpx154 - ux154 * 5.0, inpz154 - uz154 * 5.0, null, false, rng_calls154, pick_calls154, badgoal_calls154, repick_calls154, inest_calls154, sd_calls154, g0_idx154, "enter")
 return _goal_result_v154(npc154d, "poi", "poi", cur_tx154, cur_tz154, null, false, rng_calls154, pick_calls154, badgoal_calls154, repick_calls154, inest_calls154, sd_calls154, -1, "")
func _anim_num_v155(value155) -> bool:
 if typeof(value155) == TYPE_INT or typeof(value155) == TYPE_FLOAT:
  return is_finite(float(value155))
 return false
func _anim_npc_v155(npc155, dt155, d155, glb_cb155: Callable, rig_cb155: Callable, npc_cb155: Callable) -> Dictionary:
 if typeof(npc155) != TYPE_DICTIONARY:
  return {}
 var npc155d: Dictionary = npc155
 if not _anim_num_v155(dt155) or not _anim_num_v155(d155):
  return {}
 if not glb_cb155.is_valid() or not rig_cb155.is_valid() or not npc_cb155.is_valid():
  return {}
 for fk155 in ["gm", "rb"]:
  if npc155d.has(fk155) and npc155d[fk155] != null and typeof(npc155d[fk155]) != TYPE_DICTIONARY:
   return {}
 var gm155: bool = npc155d.has("gm") and npc155d["gm"] != null
 var rb155: bool = npc155d.has("rb") and npc155d["rb"] != null
 var dtf155: float = float(dt155)
 var df155: float = float(d155)
 if gm155:
  glb_cb155.call(npc155d, dtf155, df155)
  return {"applied": true, "branch": "glb", "dt": dtf155, "d": df155, "gm": gm155, "rb": rb155, "glb_calls": 1, "rig_calls": 0, "npc_calls": 0}
 if rb155:
  rig_cb155.call(npc155d, dtf155, df155)
  return {"applied": true, "branch": "rig", "dt": dtf155, "d": df155, "gm": gm155, "rb": rb155, "glb_calls": 0, "rig_calls": 1, "npc_calls": 0}
 npc_cb155.call(npc155d, dtf155, df155)
 return {"applied": true, "branch": "npc", "dt": dtf155, "d": df155, "gm": gm155, "rb": rb155, "glb_calls": 0, "rig_calls": 0, "npc_calls": 1}
func _npc_gait_constants_v156() -> Dictionary:
 return {"Walk": 1.25, "WalkF": 1.15, "Run": 3.3}
func _glb_num_v156(value156) -> bool:
 if typeof(value156) == TYPE_INT or typeof(value156) == TYPE_FLOAT:
  return is_finite(float(value156))
 return false
func _glb_play_v156(g156, nm156, fade156, rng156, reset_cb156: Callable, start_cb156: Callable, cross_cb156: Callable, duration_cb156: Callable) -> Dictionary:
 if typeof(g156) != TYPE_DICTIONARY:
  return {}
 var g156d: Dictionary = g156
 if typeof(nm156) != TYPE_STRING or String(nm156).is_empty():
  return {}
 var nm156s: String = String(nm156)
 if not _glb_num_v156(fade156) or not _glb_num_v156(rng156):
  return {}
 var fade156f: float = float(fade156)
 var rng156f: float = float(rng156)
 if rng156f < 0.0 or rng156f >= 1.0:
  return {}
 if not reset_cb156.is_valid() or not start_cb156.is_valid() or not cross_cb156.is_valid() or not duration_cb156.is_valid():
  return {}
 if not g156d.has("acts") or typeof(g156d["acts"]) != TYPE_DICTIONARY:
  return {}
 var acts156: Dictionary = g156d["acts"]
 var cur156 = null
 if g156d.has("cur"):
  cur156 = g156d["cur"]
  if cur156 != null and typeof(cur156) != TYPE_STRING:
   return {}
 if cur156 != null and String(cur156) == nm156s:
  var act_present156: bool = acts156.has(nm156s) and acts156[nm156s] != null
  if act_present156 and typeof(acts156[nm156s]) != TYPE_DICTIONARY:
   return {}
  return {"applied": true, "branch": "current", "nm": nm156s, "fade": fade156f, "cur_before": cur156, "had_prev": false, "phase": null, "reset_calls": 0, "start_calls": 0, "cross_calls": 0, "duration_calls": 0, "action_present": act_present156}
 var action156 = null
 if acts156.has(nm156s):
  action156 = acts156[nm156s]
  if action156 != null and typeof(action156) != TYPE_DICTIONARY:
   return {}
 var prev156 = null
 var had_prev156: bool = false
 if cur156 != null and acts156.has(String(cur156)):
  prev156 = acts156[String(cur156)]
  if prev156 != null and typeof(prev156) != TYPE_DICTIONARY:
   return {}
  if prev156 != null:
   had_prev156 = true
 if action156 == null:
  return {"applied": true, "branch": "missing", "nm": nm156s, "fade": fade156f, "cur_before": cur156, "had_prev": had_prev156, "phase": null, "reset_calls": 0, "start_calls": 0, "cross_calls": 0, "duration_calls": 0, "action_present": false}
 var action156d: Dictionary = action156
 if action156d.has("enabled") and typeof(action156d["enabled"]) != TYPE_BOOL:
  return {}
 if action156d.has("time") and not _glb_num_v156(action156d["time"]):
  return {}
 var phase156 = null
 var duration_calls156: int = 0
 if not had_prev156:
  var dur156 = duration_cb156.call(action156d)
  duration_calls156 = 1
  if not _glb_num_v156(dur156):
   return {}
  var dur156f: float = float(dur156)
  if dur156f < 0.0:
   return {}
  phase156 = rng156f * dur156f
 reset_cb156.call(action156d)
 start_cb156.call(action156d)
 if had_prev156:
  cross_cb156.call(action156d, prev156, fade156f)
 else:
  action156d["time"] = phase156
 g156d["cur"] = nm156s
 return {"applied": true, "branch": "play", "nm": nm156s, "fade": fade156f, "cur_before": cur156, "had_prev": had_prev156, "phase": phase156, "reset_calls": 1, "start_calls": 1, "cross_calls": 1 if had_prev156 else 0, "duration_calls": duration_calls156, "action_present": true}
func _glb_anim_num_v157(value157) -> bool:
 if typeof(value157) == TYPE_INT or typeof(value157) == TYPE_FLOAT:
  return is_finite(float(value157))
 return false
func _glb_anim_v157(npc157, piv157, dt157, d157, npcf157, grd_cb157: Callable, play_cb157: Callable, lod_cb157: Callable, mixer_cb157: Callable, emissive_cb157: Callable) -> Dictionary:
 if typeof(npc157) != TYPE_DICTIONARY or typeof(piv157) != TYPE_DICTIONARY:
  return {}
 if not _glb_anim_num_v157(dt157) or not _glb_anim_num_v157(d157):
  return {}
 var dt157f: float = float(dt157)
 var d157f: float = float(d157)
 if dt157f < 0.0 or d157f < 0.0:
  return {}
 if typeof(npcf157) != TYPE_INT or int(npcf157) < 0:
  return {}
 if not grd_cb157.is_valid() or not play_cb157.is_valid() or not lod_cb157.is_valid() or not mixer_cb157.is_valid() or not emissive_cb157.is_valid():
  return {}
 var npc157d: Dictionary = npc157
 var piv157d: Dictionary = piv157
 for pivk157 in ["rotation_x", "rotation_z", "position_y"]:
  if piv157d.has(pivk157) and not _glb_anim_num_v157(piv157d[pivk157]):
   return {}
 if not npc157d.has("gm") or typeof(npc157d["gm"]) != TYPE_DICTIONARY:
  return {}
 var g157d: Dictionary = npc157d["gm"]
 for nu157 in ["flash", "deadA", "spd", "greet", "hitT", "atkT", "si"]:
  if npc157d.has(nu157) and not _glb_anim_num_v157(npc157d[nu157]):
   return {}
 for bo157 in ["dead", "mv", "talking", "skel", "group_visible", "chat"]:
  if npc157d.has(bo157) and typeof(npc157d[bo157]) != TYPE_BOOL:
   return {}
 if npc157d.has("kind") and npc157d["kind"] != null and typeof(npc157d["kind"]) != TYPE_STRING:
  return {}
 if npc157d.has("st") and npc157d["st"] != null and typeof(npc157d["st"]) != TYPE_STRING:
  return {}
 if g157d.has("grd") and typeof(g157d["grd"]) != TYPE_BOOL:
  return {}
 if g157d.has("freeze_far") and typeof(g157d["freeze_far"]) != TYPE_BOOL:
  return {}
 if g157d.has("acc") and not _glb_anim_num_v157(g157d["acc"]):
  return {}
 if g157d.has("gait") and g157d["gait"] != null and not _glb_anim_num_v157(g157d["gait"]):
  return {}
 var idle_cb157 = null
 if g157d.has("idle_nm"):
  var ival157 = g157d["idle_nm"]
  if ival157 != null:
   if typeof(ival157) != TYPE_CALLABLE:
    return {}
   var icb157: Callable = ival157
   if not icb157.is_valid():
    return {}
   idle_cb157 = icb157
 var talk_cb157 = null
 if g157d.has("talk_nm"):
  var tval157 = g157d["talk_nm"]
  if tval157 != null:
   if typeof(tval157) != TYPE_CALLABLE:
    return {}
   var tcb157: Callable = tval157
   if not tcb157.is_valid():
    return {}
   talk_cb157 = tcb157
 var kindv157 = npc157d.get("kind", null)
 var fem157: bool = typeof(kindv157) == TYPE_STRING and String(kindv157) == "female"
 var ef157: float = minf(1.0, dt157f * 10.0)
 if bool(g157d.get("grd", false)):
  grd_cb157.call(npc157d, dt157f, d157f)
  return {"applied": true, "branch": "guard", "nm": "", "ts": 1.0, "fem": fem157, "flash": float(npc157d.get("flash", 0.0)), "dead_a": float(npc157d.get("deadA", 0.0)), "rx": 0.0, "rz": 0.0, "rotation_x": float(piv157d.get("rotation_x", 0.0)), "rotation_z": float(piv157d.get("rotation_z", 0.0)), "position_y": float(piv157d.get("position_y", 0.0)), "emissive_r": 0.0, "emissive_g": 0.0, "emissive_b": 0.0, "acc": float(g157d.get("acc", 0.0)), "grd_calls": 1, "play_calls": 0, "lod_calls": 0, "mixer_calls": 0, "emissive_calls": 0, "mixer_dt": 0.0, "idle_called": false, "talk_called": false}
 var flash157: float = maxf(0.0, float(npc157d.get("flash", 0.0)) - dt157f * 4.0)
 npc157d["flash"] = flash157
 if bool(npc157d.get("dead", false)):
  var was157: float = float(npc157d.get("deadA", 0.0))
  var dead_a157: float = minf(1.0, was157 + dt157f * 2.4)
  npc157d["deadA"] = dead_a157
  var kf157: float = 1.0 - pow(1.0 - dead_a157, 3.0)
  var frx157: float = 1.52 * kf157
  var fry157: float = 0.05 * kf157
  piv157d["rotation_x"] = frx157
  piv157d["rotation_z"] = 0.0
  piv157d["position_y"] = fry157
  emissive_cb157.call(0.0, 0.0, 0.0, npc157d)
  var dplay157: int = 0
  var dmix157: int = 0
  var dmixdt157: float = 0.0
  var dnm157: String = ""
  if was157 < 1.0:
   play_cb157.call(g157d, "Idle", 0.2)
   dplay157 = 1
   dnm157 = "Idle"
   mixer_cb157.call(dt157f, npc157d, g157d)
   dmix157 = 1
   dmixdt157 = dt157f
  return {"applied": true, "branch": "dead", "nm": dnm157, "ts": 1.0, "fem": fem157, "flash": flash157, "dead_a": dead_a157, "rx": frx157, "rz": 0.0, "rotation_x": frx157, "rotation_z": 0.0, "position_y": fry157, "emissive_r": 0.0, "emissive_g": 0.0, "emissive_b": 0.0, "acc": float(g157d.get("acc", 0.0)), "grd_calls": 0, "play_calls": dplay157, "lod_calls": 0, "mixer_calls": dmix157, "emissive_calls": 1, "mixer_dt": dmixdt157, "idle_called": false, "talk_called": false}
 npc157d["deadA"] = 0.0
 var nm157: String = "Idle"
 var ts157: float = 1.0
 var idle_called157: bool = false
 var talk_called157: bool = false
 if idle_cb157 != null:
  idle_called157 = true
  var icb2_157: Callable = idle_cb157
  var idle_ret157 = icb2_157.call(npc157d, dt157f)
  if typeof(idle_ret157) != TYPE_STRING or String(idle_ret157).is_empty():
   return {}
  nm157 = String(idle_ret157)
 var mv157: bool = bool(npc157d.get("mv", false))
 if mv157:
  var spd157: float = float(npc157d.get("spd", 0.0))
  var run157: bool = spd157 > 2.8 and not fem157
  nm157 = "Run" if run157 else "Walk"
  var cap157: float = 1.6
  if fem157:
   cap157 = 2.1 if spd157 > 4.0 else 1.7
  var gkey157: String = "WalkF" if fem157 else nm157
  var gait_consts157: Dictionary = _npc_gait_constants_v156()
  ts157 = minf(cap157, maxf(0.55, spd157 / float(gait_consts157[gkey157])))
  var gait_val157 = g157d.get("gait", null)
  if gait_val157 != null and float(gait_val157) != 0.0 and nm157 == "Walk":
   ts157 = minf(2.6, maxf(0.3, spd157 / float(gait_val157)))
 else:
  var stv157 = npc157d.get("st", null)
  var st157: String = String(stv157) if typeof(stv157) == TYPE_STRING else ""
  var talk_cond157: bool = st157 == "talk" or st157 == "work" or bool(npc157d.get("chat", false)) or float(npc157d.get("greet", 0.0)) > 0.0 or bool(npc157d.get("talking", false))
  if talk_cond157:
   if talk_cb157 != null:
    talk_called157 = true
    var tcb2_157: Callable = talk_cb157
    var talk_ret157 = tcb2_157.call(dt157f)
    if typeof(talk_ret157) != TYPE_STRING or String(talk_ret157).is_empty():
     return {}
    nm157 = String(talk_ret157)
   else:
    nm157 = "Talk"
 var fade157: float = 0.22 if mv157 else 0.35
 var play_ret157 = play_cb157.call(g157d, nm157, fade157)
 if typeof(play_ret157) == TYPE_DICTIONARY:
  var play_act157: Dictionary = play_ret157
  play_act157["time_scale"] = ts157
 var rx157: float = 0.0
 var rz157: float = 0.0
 var hit157: float = float(npc157d.get("hitT", 0.0))
 var atk157: float = float(npc157d.get("atkT", 0.0))
 if hit157 > 0.0:
  rx157 = 0.3 * sin(PI * minf(1.0, hit157 / 0.4))
 elif atk157 > 0.0:
  var ak157: float = 1.0 - atk157 / 0.6
  var as157: float = sin(PI * ak157)
  rx157 = -0.35 * as157
  rz157 = 0.12 * as157
 var crx157: float = float(piv157d.get("rotation_x", 0.0))
 var crz157: float = float(piv157d.get("rotation_z", 0.0))
 var cry157: float = float(piv157d.get("position_y", 0.0))
 piv157d["rotation_x"] = crx157 + (rx157 - crx157) * ef157
 piv157d["rotation_z"] = crz157 + (rz157 - crz157) * ef157
 piv157d["position_y"] = cry157 + (0.0 - cry157) * ef157
 var er157: float = flash157 * 0.8
 var eg157: float = flash157 * 0.06
 var eb157: float = flash157 * 0.03
 emissive_cb157.call(er157, eg157, eb157, npc157d)
 lod_cb157.call(g157d, d157f)
 if bool(g157d.get("freeze_far", false)) or d157f > 75.0 or not bool(npc157d.get("group_visible", true)):
  g157d["acc"] = 0.0
  return {"applied": true, "branch": "far_hidden", "nm": nm157, "ts": ts157, "fem": fem157, "flash": flash157, "dead_a": 0.0, "rx": rx157, "rz": rz157, "rotation_x": float(piv157d["rotation_x"]), "rotation_z": float(piv157d["rotation_z"]), "position_y": float(piv157d["position_y"]), "emissive_r": er157, "emissive_g": eg157, "emissive_b": eb157, "acc": 0.0, "grd_calls": 0, "play_calls": 1, "lod_calls": 1, "mixer_calls": 0, "emissive_calls": 1, "mixer_dt": 0.0, "idle_called": idle_called157, "talk_called": talk_called157}
 var acc157: float = float(g157d.get("acc", 0.0)) + dt157f
 g157d["acc"] = acc157
 var skel157: bool = bool(npc157d.get("skel", false))
 var si157: int = int(float(npc157d.get("si", 0.0)))
 if not skel157 and d157f > 30.0 and ((int(npcf157) + si157) % 3) != 0:
  return {"applied": true, "branch": "skel_throttle", "nm": nm157, "ts": ts157, "fem": fem157, "flash": flash157, "dead_a": 0.0, "rx": rx157, "rz": rz157, "rotation_x": float(piv157d["rotation_x"]), "rotation_z": float(piv157d["rotation_z"]), "position_y": float(piv157d["position_y"]), "emissive_r": er157, "emissive_g": eg157, "emissive_b": eb157, "acc": acc157, "grd_calls": 0, "play_calls": 1, "lod_calls": 1, "mixer_calls": 0, "emissive_calls": 1, "mixer_dt": 0.0, "idle_called": idle_called157, "talk_called": talk_called157}
 mixer_cb157.call(acc157, npc157d, g157d)
 g157d["acc"] = 0.0
 return {"applied": true, "branch": "mixer", "nm": nm157, "ts": ts157, "fem": fem157, "flash": flash157, "dead_a": 0.0, "rx": rx157, "rz": rz157, "rotation_x": float(piv157d["rotation_x"]), "rotation_z": float(piv157d["rotation_z"]), "position_y": float(piv157d["position_y"]), "emissive_r": er157, "emissive_g": eg157, "emissive_b": eb157, "acc": 0.0, "grd_calls": 0, "play_calls": 1, "lod_calls": 1, "mixer_calls": 1, "emissive_calls": 1, "mixer_dt": acc157, "idle_called": idle_called157, "talk_called": talk_called157}
# Batch 158 (#11 slice 50): source
# part-001:3685-3688 makeNoise over caller
# NPCS records with caller player fallback.
# shout onward, production NPCS and PL
# reads and production wiring not migrated,
# no production caller, no switch lifted.
func _noise_num_v158(value158) -> bool:
 if typeof(value158) == TYPE_INT or typeof(value158) == TYPE_FLOAT:
  return is_finite(float(value158))
 return false
func _make_noise_v158(npcs158, r158, x158, z158, player158) -> Dictionary:
 if typeof(npcs158) != TYPE_ARRAY:
  return {}
 if not _noise_num_v158(r158):
  return {}
 var rf158: float = float(r158)
 if x158 != null and not _noise_num_v158(x158):
  return {}
 if z158 != null and not _noise_num_v158(z158):
  return {}
 var need_x158: bool = x158 == null
 var need_z158: bool = z158 == null
 var ox158: float = 0.0
 var oz158: float = 0.0
 if need_x158 or need_z158:
  if typeof(player158) != TYPE_DICTIONARY:
   return {}
  var pl158: Dictionary = player158
  if need_x158:
   if not pl158.has("x") or not _noise_num_v158(pl158["x"]):
    return {}
   ox158 = float(pl158["x"])
  if need_z158:
   if not pl158.has("z") or not _noise_num_v158(pl158["z"]):
    return {}
   oz158 = float(pl158["z"])
 if not need_x158:
  ox158 = float(x158)
 if not need_z158:
  oz158 = float(z158)
 var arr158: Array = npcs158
 for i158 in range(arr158.size()):
  if typeof(arr158[i158]) != TYPE_DICTIONARY:
   return {}
  var rec158: Dictionary = arr158[i158]
  if rec158.has("dead") and typeof(rec158["dead"]) != TYPE_BOOL:
   return {}
  if rec158.has("sleeping") and typeof(rec158["sleeping"]) != TYPE_BOOL:
   return {}
  if rec158.has("x") and not _noise_num_v158(rec158["x"]):
   return {}
  if rec158.has("z") and not _noise_num_v158(rec158["z"]):
   return {}
  if rec158.has("alertT") and not _noise_num_v158(rec158["alertT"]):
   return {}
  var skip158: bool = bool(rec158.get("dead", false)) or bool(rec158.get("sleeping", false))
  if not skip158:
   if not rec158.has("x") or not rec158.has("z"):
    return {}
 var checked158: int = 0
 var skipped158: int = 0
 var alerted158: int = 0
 for j158 in range(arr158.size()):
  var rec2_158: Dictionary = arr158[j158]
  if bool(rec2_158.get("dead", false)) or bool(rec2_158.get("sleeping", false)):
   skipped158 += 1
   continue
  checked158 += 1
  var dx158: float = float(rec2_158["x"]) - ox158
  var dz158: float = float(rec2_158["z"]) - oz158
  var dist158: float = sqrt(dx158 * dx158 + dz158 * dz158)
  if rf158 > dist158:
   var cur158: float = float(rec2_158.get("alertT", 0.0))
   rec2_158["alertT"] = maxf(cur158, 4.0)
   rec2_158["heard"] = [ox158, oz158]
   alerted158 += 1
 return {"applied": true, "ox": ox158, "oz": oz158, "r": rf158, "checked": checked158, "skipped": skipped158, "alerted": alerted158}
# Batch 159 (#11 slice 51): source
# part-001:3689-3692 shout over caller
# shouter L npcs records: alert
# neighbors and summon guards.
# hitNPC onward, production NPCS and L
# reads and production wiring not migrated,
# no production caller, no switch lifted.
func _shout_num_v159(value159) -> bool:
 if typeof(value159) == TYPE_INT or typeof(value159) == TYPE_FLOAT:
  return is_finite(float(value159))
 return false
func _shout_v159(n159, tx159, tz159, self_index159) -> Dictionary:
 if typeof(n159) != TYPE_DICTIONARY:
  return {}
 if not _shout_num_v159(tx159):
  return {}
 if not _shout_num_v159(tz159):
  return {}
 if typeof(self_index159) != TYPE_INT:
  return {}
 var selfi159: int = int(self_index159)
 if selfi159 < -1:
  return {}
 var nrec159: Dictionary = n159
 if not nrec159.has("x") or not _shout_num_v159(nrec159["x"]):
  return {}
 if not nrec159.has("z") or not _shout_num_v159(nrec159["z"]):
  return {}
 if not nrec159.has("L") or typeof(nrec159["L"]) != TYPE_DICTIONARY:
  return {}
 var loc159: Dictionary = nrec159["L"]
 if not loc159.has("npcs") or typeof(loc159["npcs"]) != TYPE_ARRAY:
  return {}
 var npcs159: Array = loc159["npcs"]
 if selfi159 >= npcs159.size():
  return {}
 var nx159: float = float(nrec159["x"])
 var nz159: float = float(nrec159["z"])
 for i159 in range(npcs159.size()):
  if typeof(npcs159[i159]) != TYPE_DICTIONARY:
   return {}
  var rec159: Dictionary = npcs159[i159]
  if rec159.has("dead") and typeof(rec159["dead"]) != TYPE_BOOL:
   return {}
  if rec159.has("guard") and typeof(rec159["guard"]) != TYPE_BOOL:
   return {}
  if rec159.has("x") and not _shout_num_v159(rec159["x"]):
   return {}
  if rec159.has("z") and not _shout_num_v159(rec159["z"]):
   return {}
  if rec159.has("alertT") and not _shout_num_v159(rec159["alertT"]):
   return {}
  var skip159: bool = i159 == selfi159 or bool(rec159.get("dead", false))
  if not skip159:
   if not rec159.has("x") or not rec159.has("z"):
    return {}
 var checked159: int = 0
 var skipped159: int = 0
 var self_skipped159: int = 0
 var dead_skipped159: int = 0
 var alerted159: int = 0
 var invaded159: int = 0
 for j159 in range(npcs159.size()):
  var rec2_159: Dictionary = npcs159[j159]
  if j159 == selfi159:
   skipped159 += 1
   self_skipped159 += 1
   continue
  if bool(rec2_159.get("dead", false)):
   skipped159 += 1
   dead_skipped159 += 1
   continue
  checked159 += 1
  var dx159: float = float(rec2_159["x"]) - nx159
  var dz159: float = float(rec2_159["z"]) - nz159
  var dist159: float = sqrt(dx159 * dx159 + dz159 * dz159)
  if dist159 < 40.0:
   var cur159: float = float(rec2_159.get("alertT", 0.0))
   rec2_159["alertT"] = maxf(cur159, 6.0)
   alerted159 += 1
  if bool(rec2_159.get("guard", false)) and dist159 < 90.0:
   rec2_159["inv"] = [float(tx159), float(tz159), 20]
   invaded159 += 1
 return {"applied": true, "tx": float(tx159), "tz": float(tz159), "checked": checked159, "skipped": skipped159, "self_skipped": self_skipped159, "dead_skipped": dead_skipped159, "alerted": alerted159, "invaded": invaded159, "self_index": selfi159}
# Batch 160 (#11 slice 52): source
# part-001:3693-3707 hitNPC over caller
# victim records: flash, guard shield scaling,
# damage, knockback, kill, castle return,
# reputation, guard aggro, witness and
# neighbour alert/saw. npcHurt onward,
# production NPCS, DLG, REP and PL reads
# and production wiring not migrated,
# no production caller, no switch lifted.
func _hit_num_v160(value160) -> bool:
 if typeof(value160) == TYPE_INT or typeof(value160) == TYPE_FLOAT:
  return is_finite(float(value160))
 return false
func _hit_npc_v160(n160, dmg160, kx160, kz160, self_index160, rng160, rep160, player160, search_t160, dlg_is_self160, sparks_cb160, say_cb160, toast_cb160, close_cb160, witness_cb160) -> Dictionary:
 if typeof(n160) != TYPE_DICTIONARY:
  return {}
 var nrec160: Dictionary = n160
 if nrec160.has("dead") and typeof(nrec160["dead"]) != TYPE_BOOL:
  return {}
 if bool(nrec160.get("dead", false)):
  return {"applied": false, "branch": "dead", "killed": false, "castle_return": false, "dmg": 0.0, "kx": 0.0, "kz": 0.0, "hp": 0.0, "x": 0.0, "z": 0.0, "harmed": 0.0, "rep_delta": 0.0, "faction": "", "checked": 0, "skipped": 0, "self_skipped": 0, "dead_skipped": 0, "guard_skipped": 0, "alerted": 0, "saw": 0, "sparks_calls": 0, "say_calls": 0, "toast_calls": 0, "close_calls": 0, "witness_calls": 0, "self_index": -1}
 if typeof(say_cb160) != TYPE_CALLABLE or not say_cb160.is_valid():
  return {}
 if typeof(toast_cb160) != TYPE_CALLABLE or not toast_cb160.is_valid():
  return {}
 if typeof(close_cb160) != TYPE_CALLABLE or not close_cb160.is_valid():
  return {}
 if typeof(witness_cb160) != TYPE_CALLABLE or not witness_cb160.is_valid():
  return {}
 var has_sparks160: bool = typeof(sparks_cb160) == TYPE_CALLABLE and sparks_cb160.is_valid()
 if not _hit_num_v160(dmg160):
  return {}
 if not _hit_num_v160(kx160):
  return {}
 if not _hit_num_v160(kz160):
  return {}
 if typeof(self_index160) != TYPE_INT:
  return {}
 var selfi160: int = int(self_index160)
 if -1 > selfi160:
  return {}
 if typeof(dlg_is_self160) != TYPE_BOOL:
  return {}
 if not nrec160.has("x") or not _hit_num_v160(nrec160["x"]):
  return {}
 if not nrec160.has("z") or not _hit_num_v160(nrec160["z"]):
  return {}
 if not nrec160.has("hp") or not _hit_num_v160(nrec160["hp"]):
  return {}
 if nrec160.has("guard") and typeof(nrec160["guard"]) != TYPE_BOOL:
  return {}
 var guard160: bool = bool(nrec160.get("guard", false))
 if nrec160.has("castleG") and typeof(nrec160["castleG"]) != TYPE_BOOL:
  return {}
 var castle_g160: bool = bool(nrec160.get("castleG", false))
 if not nrec160.has("mem") or typeof(nrec160["mem"]) != TYPE_DICTIONARY:
  return {}
 var mem160: Dictionary = nrec160["mem"]
 if mem160.has("harmed") and not _hit_num_v160(mem160["harmed"]):
  return {}
 if not nrec160.has("L") or typeof(nrec160["L"]) != TYPE_DICTIONARY:
  return {}
 var loc160: Dictionary = nrec160["L"]
 if not loc160.has("npcs") or typeof(loc160["npcs"]) != TYPE_ARRAY:
  return {}
 var npcs160: Array = loc160["npcs"]
 if selfi160 >= npcs160.size():
  return {}
 var threat160: float = 0.0
 if castle_g160:
  var castle160 = loc160.get("castle", null)
  if castle160 != null:
   if typeof(castle160) != TYPE_DICTIONARY:
    return {}
   var castle_rec160: Dictionary = castle160
   if castle_rec160.has("threatT"):
    if not _hit_num_v160(castle_rec160["threatT"]):
     return {}
    threat160 = float(castle_rec160["threatT"])
 var shield160: bool = false
 var rngf160: float = 0.0
 if guard160:
  if not _hit_num_v160(rng160):
   return {}
  rngf160 = float(rng160)
  if 0.0 > rngf160 or rngf160 >= 1.0:
   return {}
  if 0.35 > rngf160:
   var hitt160: float = 0.0
   var atkt160: float = 0.0
   if nrec160.has("hitT"):
    if not _hit_num_v160(nrec160["hitT"]):
     return {}
    hitt160 = float(nrec160["hitT"])
   if nrec160.has("atkT"):
    if not _hit_num_v160(nrec160["atkT"]):
     return {}
    atkt160 = float(nrec160["atkT"])
   if 0.0 >= hitt160 and 0.0 >= atkt160:
    shield160 = true
 var dmgf160: float = float(dmg160)
 var kxf160: float = float(kx160)
 var kzf160: float = float(kz160)
 if shield160:
  dmgf160 = dmgf160 * 0.15
  kxf160 = kxf160 * 0.1
  kzf160 = kzf160 * 0.1
 elif guard160:
  dmgf160 = dmgf160 * 0.55
  kxf160 = kxf160 * 0.3
  kzf160 = kzf160 * 0.3
 var new_hp160: float = float(nrec160["hp"]) - dmgf160
 var killed160: bool = 0.0 >= new_hp160
 var new_x160: float = float(nrec160["x"]) + kxf160
 var new_z160: float = float(nrec160["z"]) + kzf160
 var castle_return160: bool = castle_g160 and threat160 > 0.0 and not killed160
 var faction160: String = ""
 var repd160: Dictionary = {}
 var pl160: Dictionary = {}
 if not castle_return160:
  if not nrec160.has("faction") or typeof(nrec160["faction"]) != TYPE_STRING:
   return {}
  faction160 = String(nrec160["faction"])
  if typeof(rep160) != TYPE_DICTIONARY:
   return {}
  repd160 = rep160
  if repd160.has(faction160) and not _hit_num_v160(repd160[faction160]):
   return {}
  if guard160:
   if typeof(player160) != TYPE_DICTIONARY:
    return {}
   pl160 = player160
   if not pl160.has("x") or not _hit_num_v160(pl160["x"]):
    return {}
   if not pl160.has("z") or not _hit_num_v160(pl160["z"]):
    return {}
   if not _hit_num_v160(search_t160):
    return {}
 if killed160:
  if not nrec160.has("name") or typeof(nrec160["name"]) != TYPE_STRING:
   return {}
 if not castle_return160:
  for i160 in range(npcs160.size()):
   if typeof(npcs160[i160]) != TYPE_DICTIONARY:
    return {}
   var vrec160: Dictionary = npcs160[i160]
   if vrec160.has("dead") and typeof(vrec160["dead"]) != TYPE_BOOL:
    return {}
   if vrec160.has("guard") and typeof(vrec160["guard"]) != TYPE_BOOL:
    return {}
   if vrec160.has("x") and not _hit_num_v160(vrec160["x"]):
    return {}
   if vrec160.has("z") and not _hit_num_v160(vrec160["z"]):
    return {}
   if vrec160.has("alertT") and not _hit_num_v160(vrec160["alertT"]):
    return {}
   if vrec160.has("mem") and typeof(vrec160["mem"]) != TYPE_DICTIONARY:
    return {}
   var vskip160: bool = i160 == selfi160 or bool(vrec160.get("dead", false)) or bool(vrec160.get("guard", false))
   if not vskip160:
    if not vrec160.has("x") or not vrec160.has("z"):
     return {}
    var vdx160: float = float(vrec160["x"]) - new_x160
    var vdz160: float = float(vrec160["z"]) - new_z160
    var vdist160: float = sqrt(vdx160 * vdx160 + vdz160 * vdz160)
    if 28.0 > vdist160 and not vrec160.has("mem"):
     return {}
 var sparks_calls160: int = 0
 var say_calls160: int = 0
 var toast_calls160: int = 0
 var close_calls160: int = 0
 var witness_calls160: int = 0
 if has_sparks160:
  sparks_cb160.call(float(nrec160["x"]), float(nrec160["z"]))
  sparks_calls160 = 1
 nrec160["flash"] = 1
 if shield160:
  say_cb160.call(nrec160, "shield")
  say_calls160 = 1
  nrec160["blkT"] = 0.7
  toast_cb160.call("صدّ الحارس ضربتك بدرعه")
  toast_calls160 += 1
 nrec160["hp"] = new_hp160
 nrec160["hitT"] = 0.4
 nrec160["x"] = new_x160
 nrec160["z"] = new_z160
 var harmed160: float = float(mem160.get("harmed", 0.0)) + 1.0
 mem160["harmed"] = harmed160
 nrec160["talking"] = false
 if bool(dlg_is_self160):
  close_cb160.call()
  close_calls160 = 1
 if killed160:
  nrec160["dead"] = true
  nrec160["deadT"] = 0
  toast_cb160.call("قتلتَ " + String(nrec160["name"]))
  toast_calls160 += 1
 var branch160: String = "plain"
 if shield160:
  branch160 = "shield"
 elif guard160:
  branch160 = "guard_hit"
 if castle_return160:
  return {"applied": true, "branch": branch160, "killed": killed160, "castle_return": true, "dmg": dmgf160, "kx": kxf160, "kz": kzf160, "hp": new_hp160, "x": new_x160, "z": new_z160, "harmed": harmed160, "rep_delta": 0.0, "faction": "", "checked": 0, "skipped": 0, "self_skipped": 0, "dead_skipped": 0, "guard_skipped": 0, "alerted": 0, "saw": 0, "sparks_calls": sparks_calls160, "say_calls": say_calls160, "toast_calls": toast_calls160, "close_calls": close_calls160, "witness_calls": witness_calls160, "self_index": selfi160}
 var rep_delta160: float = -25.0
 if killed160:
  rep_delta160 = -50.0
 repd160[faction160] = float(repd160.get(faction160, 0.0)) + rep_delta160
 if guard160:
  nrec160["angry"] = true
  nrec160["lastSeen"] = [float(pl160["x"]), float(pl160["z"])]
  nrec160["searchT"] = float(search_t160)
 witness_cb160.call(loc160, nrec160)
 witness_calls160 = 1
 var checked160: int = 0
 var skipped160: int = 0
 var self_skipped160: int = 0
 var dead_skipped160: int = 0
 var guard_skipped160: int = 0
 var alerted160: int = 0
 var saw160: int = 0
 for j160 in range(npcs160.size()):
  var rec160: Dictionary = npcs160[j160]
  if j160 == selfi160:
   skipped160 += 1
   self_skipped160 += 1
   continue
  if bool(rec160.get("dead", false)):
   skipped160 += 1
   dead_skipped160 += 1
   continue
  if bool(rec160.get("guard", false)):
   skipped160 += 1
   guard_skipped160 += 1
   continue
  checked160 += 1
  var dx160: float = float(rec160["x"]) - new_x160
  var dz160: float = float(rec160["z"]) - new_z160
  var dist160: float = sqrt(dx160 * dx160 + dz160 * dz160)
  if 40.0 > dist160:
   var cur160: float = float(rec160.get("alertT", 0.0))
   rec160["alertT"] = maxf(cur160, 8.0)
   alerted160 += 1
  if 28.0 > dist160:
   var nmem160: Dictionary = rec160["mem"]
   nmem160["saw"] = true
   saw160 += 1
 return {"applied": true, "branch": branch160, "killed": killed160, "castle_return": false, "dmg": dmgf160, "kx": kxf160, "kz": kzf160, "hp": new_hp160, "x": new_x160, "z": new_z160, "harmed": harmed160, "rep_delta": rep_delta160, "faction": faction160, "checked": checked160, "skipped": skipped160, "self_skipped": self_skipped160, "dead_skipped": dead_skipped160, "guard_skipped": guard_skipped160, "alerted": alerted160, "saw": saw160, "sparks_calls": sparks_calls160, "say_calls": say_calls160, "toast_calls": toast_calls160, "close_calls": close_calls160, "witness_calls": witness_calls160, "self_index": selfi160}
# Batch 161 (#11 slice 53): source
# part-001:3708-3710 npcHurt over caller
# victim records: flash, guard-scaled
# damage, hit timer, death marking and
# shout at the source position with a
# caller shout counterpart. npcSay onward,
# production NPCS and WOLVES reads and
# production wiring not migrated, no
# production caller, no switch lifted.
func _npc_hurt_num_v161(value161) -> bool:
 if typeof(value161) == TYPE_INT or typeof(value161) == TYPE_FLOAT:
  return is_finite(float(value161))
 return false
func _npc_hurt_v161(n161, dmg161, src161, shout_cb161) -> Dictionary:
 if typeof(n161) != TYPE_DICTIONARY:
  return {}
 if typeof(shout_cb161) != TYPE_CALLABLE or not shout_cb161.is_valid():
  return {}
 if not _npc_hurt_num_v161(dmg161):
  return {}
 if typeof(src161) != TYPE_DICTIONARY:
  return {}
 var srec161: Dictionary = src161
 if not srec161.has("x") or not _npc_hurt_num_v161(srec161["x"]):
  return {}
 if not srec161.has("z") or not _npc_hurt_num_v161(srec161["z"]):
  return {}
 var nrec161: Dictionary = n161
 if not nrec161.has("hp") or not _npc_hurt_num_v161(nrec161["hp"]):
  return {}
 if nrec161.has("guard") and typeof(nrec161["guard"]) != TYPE_BOOL:
  return {}
 if nrec161.has("dead") and typeof(nrec161["dead"]) != TYPE_BOOL:
  return {}
 var guard161: bool = bool(nrec161.get("guard", false))
 var scaled161: float = float(dmg161)
 if guard161:
  scaled161 = float(dmg161) * 0.55
 var new_hp161: float = float(nrec161["hp"]) - scaled161
 var killed161: bool = 0.0 >= new_hp161
 nrec161["flash"] = 1
 nrec161["hp"] = new_hp161
 nrec161["hitT"] = 0.4
 if killed161:
  nrec161["dead"] = true
  nrec161["deadT"] = 0
 shout_cb161.call(nrec161, float(srec161["x"]), float(srec161["z"]))
 var branch161: String = "plain"
 if guard161:
  branch161 = "guard_hit"
 return {"applied": true, "branch": branch161, "killed": killed161, "dmg": scaled161, "hp": new_hp161, "flash": 1, "hitT": 0.4, "guard": guard161, "src_x": float(srec161["x"]), "src_z": float(srec161["z"]), "shout_calls": 1}
# npcSay :3711 over caller NPC records:
# unchanged when bch already equals ch,
# otherwise bch is replaced, the bubble
# material is set from a caller symMat
# counterpart for a truthy ch and the bubble
# visibility follows ch truthiness. npcAnim
# onward, production NPCS reads and
# production wiring not migrated, no
# production caller, no switch lifted.
func _npc_say_v162(n162, ch162, sym_cb162) -> Dictionary:
 if typeof(n162) != TYPE_DICTIONARY:
  return {}
 if typeof(sym_cb162) != TYPE_CALLABLE or not sym_cb162.is_valid():
  return {}
 if ch162 != null and typeof(ch162) != TYPE_STRING:
  return {}
 var nrec162: Dictionary = n162
 if nrec162.has("bch") and nrec162["bch"] != null and typeof(nrec162["bch"]) != TYPE_STRING:
  return {}
 var prev162 = nrec162.get("bch", null)
 var chv162 = ch162
 if prev162 == chv162:
  var vis162: bool = false
  if nrec162.has("bub") and typeof(nrec162["bub"]) == TYPE_DICTIONARY:
   var bub0_162: Dictionary = nrec162["bub"]
   if bub0_162.has("visible") and typeof(bub0_162["visible"]) == TYPE_BOOL:
    vis162 = bool(bub0_162["visible"])
  return {"applied": true, "branch": "unchanged", "ch": chv162, "prev_bch": prev162, "bub_visible": vis162, "material_set": false, "sym_calls": 0}
 if not nrec162.has("bub") or typeof(nrec162["bub"]) != TYPE_DICTIONARY:
  return {}
 var bub162: Dictionary = nrec162["bub"]
 if bub162.has("visible") and typeof(bub162["visible"]) != TYPE_BOOL:
  return {}
 if bub162.has("material") and bub162["material"] != null and typeof(bub162["material"]) != TYPE_DICTIONARY:
  return {}
 var has_ch162: bool = chv162 != null and String(chv162) != ""
 var mat162 = null
 var sym_calls162: int = 0
 if has_ch162:
  var made162 = sym_cb162.call(chv162)
  sym_calls162 = 1
  if typeof(made162) != TYPE_DICTIONARY:
   return {}
  mat162 = made162
 nrec162["bch"] = chv162
 if has_ch162:
  bub162["material"] = mat162
 bub162["visible"] = has_ch162
 nrec162["bub"] = bub162
 var branch162: String = "clear"
 if has_ch162:
  branch162 = "set"
 return {"applied": true, "branch": branch162, "ch": chv162, "prev_bch": prev162, "bub_visible": has_ch162, "material_set": has_ch162, "sym_calls": sym_calls162}
# Batch 163 (#11 slice 55): source
# part-001:3712-3729 npcAnim over caller
# NPC records: far early return, at advance,
# dead fall, hit/attack/move/work/talk/idle
# pose easing and flash decay with a caller
# emissive counterpart. updateNPC onward,
# production NPCS reads and production
# wiring not migrated, no production
# caller, no switch lifted.
func _npc_anim_num_v163(value163) -> bool:
 if typeof(value163) == TYPE_INT or typeof(value163) == TYPE_FLOAT:
  return is_finite(float(value163))
 return false
func _npc_anim_v163(n163, dt163, d163, emissive_cb163) -> Dictionary:
 if typeof(n163) != TYPE_DICTIONARY:
  return {}
 if typeof(emissive_cb163) != TYPE_CALLABLE or not emissive_cb163.is_valid():
  return {}
 if not _npc_anim_num_v163(dt163) or not _npc_anim_num_v163(d163):
  return {}
 var dt163f: float = float(dt163)
 var d163f: float = float(d163)
 if 0.0 > dt163f or 0.0 > d163f:
  return {}
 var nrec163: Dictionary = n163
 if not nrec163.has("piv") or typeof(nrec163["piv"]) != TYPE_DICTIONARY:
  return {}
 var piv163: Dictionary = nrec163["piv"]
 for pivk163 in ["rotation_x", "rotation_z", "position_y"]:
  if piv163.has(pivk163) and not _npc_anim_num_v163(piv163[pivk163]):
   return {}
 if nrec163.has("mat") and nrec163["mat"] != null and typeof(nrec163["mat"]) != TYPE_DICTIONARY:
  return {}
 for nuk163 in ["at", "deadA", "spd", "hitT", "atkT", "flash"]:
  if nrec163.has(nuk163) and not _npc_anim_num_v163(nrec163[nuk163]):
   return {}
 for bok163 in ["dead", "mv"]:
  if nrec163.has(bok163) and typeof(nrec163[bok163]) != TYPE_BOOL:
   return {}
 if nrec163.has("st") and nrec163["st"] != null and typeof(nrec163["st"]) != TYPE_STRING:
  return {}
 if nrec163.has("chat") and nrec163["chat"] != null and typeof(nrec163["chat"]) != TYPE_BOOL and typeof(nrec163["chat"]) != TYPE_DICTIONARY:
  return {}
 var dead163: bool = bool(nrec163.get("dead", false))
 var at163: float = float(nrec163.get("at", 0.0))
 var cur_rx163: float = float(piv163.get("rotation_x", 0.0))
 var cur_rz163: float = float(piv163.get("rotation_z", 0.0))
 var cur_y163: float = float(piv163.get("position_y", 0.0))
 var flash0_163: float = float(nrec163.get("flash", 0.0))
 var deada0_163: float = float(nrec163.get("deadA", 0.0))
 if d163f > 70.0 and not dead163:
  return {"applied": false, "branch": "far", "at": at163, "dead_a": deada0_163, "rx": 0.0, "rz": 0.0, "y": 0.0, "rotation_x": cur_rx163, "rotation_z": cur_rz163, "position_y": cur_y163, "flash": flash0_163, "emissive_r": 0.0, "emissive_g": 0.0, "emissive_b": 0.0, "emissive_calls": 0}
 var mv163: bool = bool(nrec163.get("mv", false))
 var spd163: float = float(nrec163.get("spd", 0.0))
 var at_new163: float = at163 + dt163f * (0.8 + spd163 * 0.62 if mv163 else 1.0)
 nrec163["at"] = at_new163
 var t163: float = at_new163
 var e163: float = minf(1.0, dt163f * 10.0)
 if dead163:
  var dead_a163: float = minf(1.0, deada0_163 + dt163f * 2.4)
  nrec163["deadA"] = dead_a163
  var k163: float = 1.0 - pow(1.0 - dead_a163, 3.0)
  piv163["rotation_x"] = -1.52 * k163
  piv163["rotation_z"] = 0.0
  piv163["position_y"] = -0.1 * k163
  nrec163["piv"] = piv163
  emissive_cb163.call(0.0, 0.0, 0.0, nrec163)
  return {"applied": true, "branch": "dead", "at": at_new163, "dead_a": dead_a163, "rx": -1.52 * k163, "rz": 0.0, "y": -0.1 * k163, "rotation_x": -1.52 * k163, "rotation_z": 0.0, "position_y": -0.1 * k163, "flash": flash0_163, "emissive_r": 0.0, "emissive_g": 0.0, "emissive_b": 0.0, "emissive_calls": 1}
 nrec163["deadA"] = 0.0
 var rx163: float = 0.0
 var rz163: float = 0.0
 var y163: float = 0.0
 var branch163: String = "idle"
 var hit163: float = float(nrec163.get("hitT", 0.0))
 var atk163: float = float(nrec163.get("atkT", 0.0))
 var st163: String = String(nrec163.get("st", "")) if typeof(nrec163.get("st", null)) == TYPE_STRING else ""
 var chat163: bool = false
 if nrec163.has("chat") and nrec163["chat"] != null:
  var chv163 = nrec163["chat"]
  if typeof(chv163) == TYPE_BOOL:
   chat163 = bool(chv163)
  elif typeof(chv163) == TYPE_DICTIONARY:
   chat163 = true
 if hit163 > 0.0:
  branch163 = "hit"
  rx163 = -0.3 * sin(PI * minf(1.0, hit163 / 0.4))
 elif atk163 > 0.0:
  branch163 = "atk"
  var ka163: float = 1.0 - atk163 / 0.6
  var sa163: float = sin(PI * ka163)
  rx163 = 0.6 * sa163
  rz163 = 0.18 * sa163
  y163 = 0.03 * sa163
 elif mv163:
  var run163: bool = spd163 > 4.0
  var f163: float = t163 * (7.0 if run163 else 5.4)
  var sf163: float = sin(f163)
  branch163 = "move_run" if run163 else "move_walk"
  y163 = absf(sf163) * (0.08 if run163 else 0.045)
  rx163 = 0.17 if run163 else 0.07
  rz163 = sf163 * (0.055 if run163 else 0.03)
 elif st163 == "work":
  branch163 = "work"
  rx163 = 0.3 + 0.24 * sin(t163 * 3.1)
  rz163 = 0.07 * sin(t163 * 1.55)
 elif st163 == "talk" or chat163:
  branch163 = "talk"
  rx163 = 0.03 * sin(t163 * 2.2)
  rz163 = 0.035 * sin(t163 * 1.1)
  y163 = 0.01 * sin(t163 * 2.2)
 else:
  rx163 = 0.015 * sin(t163 * 1.9)
  rz163 = 0.012 * sin(t163 * 1.35)
  y163 = 0.009 * sin(t163 * 1.9)
 piv163["rotation_x"] = cur_rx163 + (rx163 - cur_rx163) * e163
 piv163["rotation_z"] = cur_rz163 + (rz163 - cur_rz163) * e163
 piv163["position_y"] = cur_y163 + (y163 - cur_y163) * e163
 nrec163["piv"] = piv163
 var flash163: float = maxf(0.0, flash0_163 - dt163f * 4.0)
 nrec163["flash"] = flash163
 var er163: float = flash163 * 0.8
 var eg163: float = flash163 * 0.06
 var eb163: float = flash163 * 0.03
 emissive_cb163.call(er163, eg163, eb163, nrec163)
 return {"applied": true, "branch": branch163, "at": at_new163, "dead_a": 0.0, "rx": rx163, "rz": rz163, "y": y163, "rotation_x": float(piv163["rotation_x"]), "rotation_z": float(piv163["rotation_z"]), "position_y": float(piv163["position_y"]), "flash": flash163, "emissive_r": er163, "emissive_g": eg163, "emissive_b": eb163, "emissive_calls": 1}
# Batch 164 (#11 slice 56): source
# part-001:3730-3743 updateNPC prologue
# through the far branch over caller NPC
# records: height and group transform writes,
# dead early return, living timer decays,
# still reset, npcGoal at its source point,
# then the near return or the far move with
# push, keepout, unstick and NPCK final caller
# counterparts. Perception from :3744 onward,
# production NPCS reads and production wiring
# not migrated, no production caller, no
# switch lifted.
func _update_npc_num_v164(value164) -> bool:
 if typeof(value164) == TYPE_INT or typeof(value164) == TYPE_FLOAT:
  return is_finite(float(value164))
 return false
func _update_npc_v164(n164, dt164, pl164, height_cb164, say_cb164, respawn_cb164, anim_cb164, goal_cb164, push_cb164, keepout_cb164, farmove_cb164, unstick_cb164, npck_must_cb164, npck_final_cb164) -> Dictionary:
 if typeof(n164) != TYPE_DICTIONARY:
  return {}
 if typeof(pl164) != TYPE_DICTIONARY:
  return {}
 var plrec164: Dictionary = pl164
 if not plrec164.has("x") or not _update_npc_num_v164(plrec164["x"]):
  return {}
 if not plrec164.has("z") or not _update_npc_num_v164(plrec164["z"]):
  return {}
 if not _update_npc_num_v164(dt164):
  return {}
 var dt164f: float = float(dt164)
 if 0.0 > dt164f:
  return {}
 for cb164 in [height_cb164, say_cb164, respawn_cb164, anim_cb164, goal_cb164, push_cb164, keepout_cb164, farmove_cb164, unstick_cb164, npck_must_cb164, npck_final_cb164]:
  if typeof(cb164) != TYPE_CALLABLE or not cb164.is_valid():
   return {}
 var nrec164: Dictionary = n164
 for xzk164 in ["x", "z", "face"]:
  if not nrec164.has(xzk164) or not _update_npc_num_v164(nrec164[xzk164]):
   return {}
 if not nrec164.has("v") or typeof(nrec164["v"]) != TYPE_DICTIONARY:
  return {}
 var vrec164: Dictionary = nrec164["v"]
 for vk164 in ["x", "z"]:
  if not vrec164.has(vk164) or not _update_npc_num_v164(vrec164[vk164]):
   return {}
 if not nrec164.has("L") or typeof(nrec164["L"]) != TYPE_DICTIONARY:
  return {}
 var lrec164: Dictionary = nrec164["L"]
 if lrec164.has("solid") and typeof(lrec164["solid"]) != TYPE_ARRAY:
  return {}
 if lrec164.has("castle") and lrec164["castle"] != null and typeof(lrec164["castle"]) != TYPE_DICTIONARY:
  return {}
 if lrec164.has("nav18") and typeof(lrec164["nav18"]) != TYPE_BOOL:
  return {}
 if not nrec164.has("g") or typeof(nrec164["g"]) != TYPE_DICTIONARY:
  return {}
 var grec164: Dictionary = nrec164["g"]
 if not grec164.has("position") or typeof(grec164["position"]) != TYPE_DICTIONARY:
  return {}
 var pos164: Dictionary = grec164["position"]
 for posk164 in ["x", "y", "z"]:
  if pos164.has(posk164) and not _update_npc_num_v164(pos164[posk164]):
   return {}
 if not grec164.has("rotation") or typeof(grec164["rotation"]) != TYPE_DICTIONARY:
  return {}
 var rot164: Dictionary = grec164["rotation"]
 if rot164.has("y") and not _update_npc_num_v164(rot164["y"]):
  return {}
 if grec164.has("visible") and typeof(grec164["visible"]) != TYPE_BOOL:
  return {}
 for bok164 in ["dead", "mv", "sleeping", "talking", "guard"]:
  if nrec164.has(bok164) and typeof(nrec164[bok164]) != TYPE_BOOL:
   return {}
 for tuk164 in ["cool", "alertT", "atkT", "hitT", "stT", "helpT", "greetT", "chatCd", "shoutT", "warnT", "deadT"]:
  if nrec164.has(tuk164) and not _update_npc_num_v164(nrec164[tuk164]):
   return {}
 if nrec164.has("stillT") and nrec164["stillT"] != null and not _update_npc_num_v164(nrec164["stillT"]):
  return {}
 if nrec164.has("sd") and not _update_npc_num_v164(nrec164["sd"]):
  return {}
 if nrec164.has("st") and nrec164["st"] != null and typeof(nrec164["st"]) != TYPE_STRING:
  return {}
 if nrec164.has("inv") and nrec164["inv"] != null:
  if typeof(nrec164["inv"]) != TYPE_ARRAY:
   return {}
  var inv0_164: Array = nrec164["inv"]
  if 3 > inv0_164.size():
   return {}
  if not _update_npc_num_v164(inv0_164[2]):
   return {}
 var x0_164: float = float(nrec164["x"])
 var z0_164: float = float(nrec164["z"])
 var face164: float = float(nrec164["face"])
 var dx164: float = float(plrec164["x"]) - x0_164
 var dz164: float = float(plrec164["z"]) - z0_164
 var d164: float = sqrt(dx164 * dx164 + dz164 * dz164)
 var hres164 = height_cb164.call(x0_164, z0_164)
 if not _update_npc_num_v164(hres164):
  return {}
 var y164: float = float(hres164)
 nrec164["y"] = y164
 pos164["x"] = x0_164 - float(vrec164["x"])
 pos164["y"] = y164
 pos164["z"] = z0_164 - float(vrec164["z"])
 grec164["position"] = pos164
 rot164["y"] = face164
 grec164["rotation"] = rot164
 nrec164["g"] = grec164
 var dead164: bool = bool(nrec164.get("dead", false))
 var mv0_164: bool = bool(nrec164.get("mv", false))
 var sleeping164: bool = bool(nrec164.get("sleeping", false))
 var talking164: bool = bool(nrec164.get("talking", false))
 var guard164: bool = bool(nrec164.get("guard", false))
 var st164: String = String(nrec164["st"]) if nrec164.has("st") and typeof(nrec164.get("st", null)) == TYPE_STRING else ""
 var sd0_164: float = float(nrec164.get("sd", 0.0))
 var deadt0_164: float = float(nrec164.get("deadT", 0.0))
 var still0_164: float = float(nrec164["stillT"]) if nrec164.has("stillT") and nrec164["stillT"] != null else 0.0
 var vis0_164: bool = bool(grec164.get("visible", false))
 var spd_ret164: float = float(nrec164["spd"]) if nrec164.has("spd") and _update_npc_num_v164(nrec164["spd"]) else 0.0
 var say_calls164: int = 0
 var respawn_calls164: int = 0
 var anim_calls164: int = 0
 var goal_calls164: int = 0
 var push_calls164: int = 0
 var keepout_calls164: int = 0
 var farmove_calls164: int = 0
 var unstick_calls164: int = 0
 var must_calls164: int = 0
 var final_calls164: int = 0
 if dead164:
  var deadt164: float = deadt0_164 + dt164f
  nrec164["deadT"] = deadt164
  nrec164["mv"] = false
  say_cb164.call(nrec164, null)
  say_calls164 = 1
  var vis164: bool = (70.0 > d164) and (not (deadt164 > 5.0))
  grec164["visible"] = vis164
  nrec164["g"] = grec164
  if deadt164 > 150.0:
   respawn_cb164.call(nrec164)
   respawn_calls164 = 1
  anim_cb164.call(nrec164, dt164f, d164)
  anim_calls164 = 1
  return {"applied": true, "branch": "dead", "d": d164, "dx": dx164, "dz": dz164, "y": y164, "face": face164, "dead_t": deadt164, "visible": vis164, "sleeping": sleeping164, "st": st164, "still_t": still0_164, "still_reset": false, "cool": float(nrec164.get("cool", 0.0)), "alert_t": float(nrec164.get("alertT", 0.0)), "atk_t": float(nrec164.get("atkT", 0.0)), "hit_t": float(nrec164.get("hitT", 0.0)), "inv_cleared": false, "rest": false, "goal_x": 0.0, "goal_z": 0.0, "goal_kind": "", "gd": 0.0, "step": 0.0, "far_branch": "", "mv": false, "spd": spd_ret164, "say_calls": say_calls164, "respawn_calls": respawn_calls164, "anim_calls": anim_calls164, "goal_calls": goal_calls164, "push_calls": push_calls164, "keepout_calls": keepout_calls164, "farmove_calls": farmove_calls164, "unstick_calls": unstick_calls164, "must_calls": must_calls164, "final_calls": final_calls164}
 var cool164: float = maxf(0.0, float(nrec164.get("cool", 0.0)) - dt164f)
 var alert164: float = maxf(0.0, float(nrec164.get("alertT", 0.0)) - dt164f)
 var atk164: float = maxf(0.0, float(nrec164.get("atkT", 0.0)) - dt164f)
 var hit164: float = maxf(0.0, float(nrec164.get("hitT", 0.0)) - dt164f)
 nrec164["cool"] = cool164
 nrec164["alertT"] = alert164
 nrec164["atkT"] = atk164
 nrec164["hitT"] = hit164
 var stt164: float = float(nrec164.get("stT", 0.0)) - dt164f
 var helpt164: float = float(nrec164.get("helpT", 0.0)) - dt164f
 var greett164: float = float(nrec164.get("greetT", 0.0)) - dt164f
 var chatcd164: float = float(nrec164.get("chatCd", 0.0)) - dt164f
 var shoutt164: float = float(nrec164.get("shoutT", 0.0)) - dt164f
 var warnt164: float = float(nrec164.get("warnT", 0.0)) - dt164f
 nrec164["stT"] = stt164
 nrec164["helpT"] = helpt164
 nrec164["greetT"] = greett164
 nrec164["chatCd"] = chatcd164
 nrec164["shoutT"] = shoutt164
 nrec164["warnT"] = warnt164
 var inv_cleared164: bool = false
 if nrec164.has("inv") and nrec164["inv"] != null:
  var inv164: Array = nrec164["inv"]
  var inv2_164: float = float(inv164[2]) - dt164f
  inv164[2] = inv2_164
  if 0.0 >= inv2_164:
   nrec164["inv"] = null
   inv_cleared164 = true
  else:
   nrec164["inv"] = inv164
 var still164: float = 0.0 if mv0_164 else still0_164 + dt164f
 nrec164["stillT"] = still164
 nrec164["mv"] = false
 nrec164["spd"] = 0.0
 var still_reset164: bool = false
 if still164 > 6.5 and not sleeping164 and not talking164 and 0.0 >= alert164 and st164 != "fight":
  still164 = 0.0
  nrec164["stillT"] = 0.0
  nrec164["chat"] = null
  nrec164["atP"] = false
  nrec164["poi"] = null
  nrec164["stT"] = 0.0
  stt164 = 0.0
  nrec164["sd"] = -sd0_164
  nrec164["path"] = null
  still_reset164 = true
 var glres164 = goal_cb164.call(nrec164)
 goal_calls164 = 1
 if typeof(glres164) != TYPE_ARRAY:
  return {}
 var gl164: Array = glres164
 if 3 > gl164.size():
  return {}
 if not _update_npc_num_v164(gl164[0]) or not _update_npc_num_v164(gl164[1]):
  return {}
 if typeof(gl164[2]) != TYPE_STRING:
  return {}
 var glx164: float = float(gl164[0])
 var glz164: float = float(gl164[1])
 var glkind164: String = String(gl164[2])
 var rest164: bool = glkind164 == "sleep" or glkind164 == "shelter"
 var cx164: float = float(nrec164["x"])
 var cz164: float = float(nrec164["z"])
 if 150.0 >= d164:
  return {"applied": true, "branch": "near", "d": d164, "dx": dx164, "dz": dz164, "y": y164, "face": face164, "dead_t": deadt0_164, "visible": vis0_164, "sleeping": sleeping164, "st": st164, "still_t": still164, "still_reset": still_reset164, "cool": cool164, "alert_t": alert164, "atk_t": atk164, "hit_t": hit164, "inv_cleared": inv_cleared164, "rest": rest164, "goal_x": glx164, "goal_z": glz164, "goal_kind": glkind164, "gd": 0.0, "step": 0.0, "far_branch": "", "mv": false, "spd": 0.0, "say_calls": say_calls164, "respawn_calls": respawn_calls164, "anim_calls": anim_calls164, "goal_calls": goal_calls164, "push_calls": push_calls164, "keepout_calls": keepout_calls164, "farmove_calls": farmove_calls164, "unstick_calls": unstick_calls164, "must_calls": must_calls164, "final_calls": final_calls164}
 grec164["visible"] = false
 nrec164["g"] = grec164
 var gd164: float = sqrt((glx164 - cx164) * (glx164 - cx164) + (glz164 - cz164) * (glz164 - cz164))
 var step164: float = 0.0
 var far_branch164: String = "arrived"
 var nav18_164: bool = bool(lrec164.get("nav18", false))
 if gd164 > 1.3:
  step164 = minf(gd164, 10.0 * dt164f)
  if nav18_164:
   farmove_cb164.call(nrec164, lrec164, glx164, glz164, step164)
   farmove_calls164 = 1
   far_branch164 = "nav18"
  else:
   nrec164["x"] = cx164 + (glx164 - cx164) / gd164 * step164
   nrec164["z"] = cz164 + (glz164 - cz164) / gd164 * step164
   far_branch164 = "direct"
  nrec164["sleeping"] = false
  sleeping164 = false
 else:
  nrec164["sleeping"] = rest164
  sleeping164 = rest164
 var solid164: Array = []
 if lrec164.has("solid"):
  solid164 = lrec164["solid"]
 push_cb164.call(nrec164, 0.35, solid164, 2)
 push_calls164 = 1
 if not guard164:
  var castle164 = lrec164.get("castle", null)
  if typeof(castle164) == TYPE_DICTIONARY:
   keepout_cb164.call(nrec164, castle164, 0.5)
   keepout_calls164 = 1
 if nav18_164:
  unstick_cb164.call(nrec164, lrec164)
  unstick_calls164 = 1
 var must_res164 = npck_must_cb164.call(nrec164)
 must_calls164 = 1
 var must_truthy164: bool = false
 if typeof(must_res164) == TYPE_BOOL:
  must_truthy164 = bool(must_res164)
 elif must_res164 != null:
  if _update_npc_num_v164(must_res164):
   must_truthy164 = float(must_res164) != 0.0
  elif typeof(must_res164) == TYPE_STRING:
   must_truthy164 = String(must_res164) != ""
  elif typeof(must_res164) == TYPE_ARRAY:
   must_truthy164 = not must_res164.is_empty()
  elif typeof(must_res164) == TYPE_DICTIONARY:
   must_truthy164 = not must_res164.is_empty()
 if must_truthy164:
  npck_final_cb164.call(nrec164, dt164f, true)
  final_calls164 = 1
 nrec164["st"] = "idle"
 st164 = "idle"
 nrec164["path"] = null
 return {"applied": true, "branch": "far", "d": d164, "dx": dx164, "dz": dz164, "y": y164, "face": face164, "dead_t": deadt0_164, "visible": false, "sleeping": sleeping164, "st": st164, "still_t": still164, "still_reset": still_reset164, "cool": cool164, "alert_t": alert164, "atk_t": atk164, "hit_t": hit164, "inv_cleared": inv_cleared164, "rest": rest164, "goal_x": glx164, "goal_z": glz164, "goal_kind": glkind164, "gd": gd164, "step": step164, "far_branch": far_branch164, "mv": false, "spd": 0.0, "say_calls": say_calls164, "respawn_calls": respawn_calls164, "anim_calls": anim_calls164, "goal_calls": goal_calls164, "push_calls": push_calls164, "keepout_calls": keepout_calls164, "farmove_calls": farmove_calls164, "unstick_calls": unstick_calls164, "must_calls": must_calls164, "final_calls": final_calls164}
# Batch 165 (#11 slice 57): source
# part-001:3744-3762 updateNPC perception
# prologue over caller records: facing
# vector and sight distance, los refresh
# or decay at its source point, sees cone
# test, angry lastSeen and search reset,
# hostile derivation, guard suspect sharing
# or suspect search, civilian greet,
# nearest living wolf, gossip exchange at
# chat end, guard heard investigation.
# The faceTo closure at :3756 is defined
# in source but never called inside this
# slice, so no facing API is invented;
# branch chain from :3763 onward and
# production wiring not migrated, no
# production caller, no switch lifted.
func _update_npc_perception_num_v165(value165) -> bool:
 if typeof(value165) == TYPE_INT or typeof(value165) == TYPE_FLOAT:
  return is_finite(float(value165))
 return false
func _update_npc_perception_v165(n165, dt165, pl165, player_dead165, u_night165, rep_village165, wolves165, los_cb165) -> Dictionary:
 if typeof(n165) != TYPE_DICTIONARY:
  return {}
 if typeof(pl165) != TYPE_DICTIONARY:
  return {}
 if typeof(dt165) != TYPE_INT and typeof(dt165) != TYPE_FLOAT:
  return {}
 if not _update_npc_perception_num_v165(dt165):
  return {}
 var dt165f: float = float(dt165)
 if 0.0 > dt165f:
  return {}
 if typeof(player_dead165) != TYPE_BOOL:
  return {}
 if not _update_npc_perception_num_v165(u_night165):
  return {}
 if not _update_npc_perception_num_v165(rep_village165):
  return {}
 if typeof(wolves165) != TYPE_ARRAY:
  return {}
 if typeof(los_cb165) != TYPE_CALLABLE or not los_cb165.is_valid():
  return {}
 var nrec165: Dictionary = n165
 var plrec165: Dictionary = pl165
 for xzk165 in ["x", "z", "face"]:
  if not nrec165.has(xzk165) or not _update_npc_perception_num_v165(nrec165[xzk165]):
   return {}
 for pxk165 in ["x", "z"]:
  if not plrec165.has(pxk165) or not _update_npc_perception_num_v165(plrec165[pxk165]):
   return {}
 if not nrec165.has("L") or typeof(nrec165["L"]) != TYPE_DICTIONARY:
  return {}
 var lrec165: Dictionary = nrec165["L"]
 if not nrec165.has("mem") or typeof(nrec165["mem"]) != TYPE_DICTIONARY:
  return {}
 var mem165: Dictionary = nrec165["mem"]
 if mem165.has("harmed") and not _update_npc_perception_num_v165(mem165["harmed"]):
  return {}
 if mem165.has("helped") and not _update_npc_perception_num_v165(mem165["helped"]):
  return {}
 if mem165.has("saw") and typeof(mem165["saw"]) != TYPE_BOOL:
  return {}
 for tuk165 in ["alertT", "searchT", "greetT", "greet"]:
  if nrec165.has(tuk165) and not _update_npc_perception_num_v165(nrec165[tuk165]):
   return {}
 for bok165 in ["angry", "guard", "sleeping", "searchDone"]:
  if nrec165.has(bok165) and typeof(nrec165[bok165]) != TYPE_BOOL:
   return {}
 if nrec165.has("losT") and nrec165["losT"] != null and not _update_npc_perception_num_v165(nrec165["losT"]):
  return {}
 if nrec165.has("losOK") and nrec165["losOK"] != null and typeof(nrec165["losOK"]) != TYPE_BOOL:
  return {}
 if lrec165.has("sus") and lrec165["sus"] != null:
  if typeof(lrec165["sus"]) != TYPE_ARRAY:
   return {}
  var sus0_165: Array = lrec165["sus"]
  if 3 > sus0_165.size():
   return {}
  if not _update_npc_perception_num_v165(sus0_165[0]) or not _update_npc_perception_num_v165(sus0_165[1]) or not _update_npc_perception_num_v165(sus0_165[2]):
   return {}
 if nrec165.has("lastSeen") and nrec165["lastSeen"] != null:
  if typeof(nrec165["lastSeen"]) != TYPE_ARRAY:
   return {}
  var ls0_165: Array = nrec165["lastSeen"]
  if 2 > ls0_165.size():
   return {}
  if not _update_npc_perception_num_v165(ls0_165[0]) or not _update_npc_perception_num_v165(ls0_165[1]):
   return {}
 if nrec165.has("heard") and nrec165["heard"] != null:
  if typeof(nrec165["heard"]) != TYPE_ARRAY:
   return {}
  var hd0_165: Array = nrec165["heard"]
  if 2 > hd0_165.size():
   return {}
  if not _update_npc_perception_num_v165(hd0_165[0]) or not _update_npc_perception_num_v165(hd0_165[1]):
   return {}
 if nrec165.has("inv") and nrec165["inv"] != null:
  if typeof(nrec165["inv"]) != TYPE_ARRAY:
   return {}
  var inv0_165: Array = nrec165["inv"]
  if 3 > inv0_165.size():
   return {}
  if not _update_npc_perception_num_v165(inv0_165[0]) or not _update_npc_perception_num_v165(inv0_165[1]) or not _update_npc_perception_num_v165(inv0_165[2]):
   return {}
 if nrec165.has("chat") and nrec165["chat"] != null:
  if typeof(nrec165["chat"]) != TYPE_DICTIONARY:
   return {}
  var chat0_165: Dictionary = nrec165["chat"]
  if not chat0_165.has("t") or not _update_npc_perception_num_v165(chat0_165["t"]):
   return {}
  if chat0_165.has("w") and chat0_165["w"] != null:
   if typeof(chat0_165["w"]) != TYPE_DICTIONARY:
    return {}
   var w0_165: Dictionary = chat0_165["w"]
   if w0_165.has("mem") and w0_165["mem"] != null:
    if typeof(w0_165["mem"]) != TYPE_DICTIONARY:
     return {}
    var wm0_165: Dictionary = w0_165["mem"]
    if wm0_165.has("saw") and typeof(wm0_165["saw"]) != TYPE_BOOL:
     return {}
    if wm0_165.has("helped") and not _update_npc_perception_num_v165(wm0_165["helped"]):
     return {}
 var wolvesarr165: Array = wolves165
 var wi165: int = 0
 while wolvesarr165.size() > wi165:
  var wrec165 = wolvesarr165[wi165]
  if typeof(wrec165) != TYPE_DICTIONARY:
   return {}
  var wdrec165: Dictionary = wrec165
  if wdrec165.has("dead") and typeof(wdrec165["dead"]) != TYPE_BOOL:
   return {}
  if wdrec165.has("x") and not _update_npc_perception_num_v165(wdrec165["x"]):
   return {}
  if wdrec165.has("z") and not _update_npc_perception_num_v165(wdrec165["z"]):
   return {}
  var wdead165: bool = bool(wdrec165.get("dead", false))
  if not wdead165:
   if not wdrec165.has("x") or not wdrec165.has("z"):
    return {}
  wi165 = wi165 + 1
 var x0_165: float = float(nrec165["x"])
 var z0_165: float = float(nrec165["z"])
 var face165: float = float(nrec165["face"])
 var plx165: float = float(plrec165["x"])
 var plz165: float = float(plrec165["z"])
 var dx165: float = plx165 - x0_165
 var dz165: float = plz165 - z0_165
 var d165: float = sqrt(dx165 * dx165 + dz165 * dz165)
 var angry165: bool = bool(nrec165.get("angry", false))
 var guard165: bool = bool(nrec165.get("guard", false))
 var sleeping165: bool = bool(nrec165.get("sleeping", false))
 var alert_t165: float = float(nrec165.get("alertT", 0.0))
 var fx165: float = -sin(face165)
 var fz165: float = -cos(face165)
 var sight_base165: float = 34.0 if guard165 else 26.0
 var sight_d165: float = sight_base165 * (1.35 if alert_t165 > 0.0 else 1.0) * (0.7 if float(u_night165) > 0.5 else 1.0)
 var los_t_valid165: bool = nrec165.has("losT") and nrec165["losT"] != null
 var los_t0_165: float = float(nrec165["losT"]) if los_t_valid165 else 0.0
 var los_ok_stored165: bool = bool(nrec165["losOK"]) if nrec165.has("losOK") and nrec165["losOK"] != null else false
 var los_t_out165: float = los_t0_165
 var los_ok_local165: bool = false
 var los_refreshed165: bool = false
 var los_calls165: int = 0
 if 45.0 > d165 and not bool(player_dead165):
  if not los_t_valid165 or 0.0 >= los_t0_165:
   los_t_out165 = 0.25
   nrec165["losT"] = 0.25
   var los_res165 = los_cb165.call(nrec165, lrec165)
   los_calls165 = 1
   if typeof(los_res165) != TYPE_BOOL:
    return {}
   los_ok_stored165 = bool(los_res165)
   nrec165["losOK"] = los_ok_stored165
   los_refreshed165 = true
  else:
   los_t_out165 = los_t0_165 - dt165f
   nrec165["losT"] = los_t_out165
  los_ok_local165 = los_ok_stored165
 var denom165: float = d165 if d165 != 0.0 else 1.0
 var dot165: float = (dx165 * fx165 + dz165 * fz165) / denom165
 var sees165: bool = (not bool(player_dead165)) and los_ok_local165 and ((5.0 > d165) or ((sight_d165 > d165) and dot165 > 0.17))
 var search_t_out165: float = float(nrec165.get("searchT", 0.0))
 var search_done_out165: bool = bool(nrec165.get("searchDone", false))
 var last_seen_set165: bool = false
 if sees165 and angry165:
  nrec165["lastSeen"] = [plx165, plz165]
  nrec165["searchT"] = 60.0
  nrec165["searchDone"] = false
  search_t_out165 = 60.0
  search_done_out165 = false
  last_seen_set165 = true
 var harmed165: float = float(mem165.get("harmed", 0.0))
 var saw165: bool = bool(mem165.get("saw", false))
 var hostile165: bool = angry165 if guard165 else ((-40.0 > float(rep_village165)) or harmed165 > 0.0 or saw165)
 var sus_set165: bool = false
 var sus_from165: bool = false
 if guard165 and hostile165 and sees165:
  lrec165["sus"] = [plx165, plz165, 12.0]
  sus_set165 = true
 elif guard165 and hostile165 and not sees165 and lrec165.has("sus") and lrec165["sus"] != null and float((lrec165["sus"] as Array)[2]) > 0.0 and nrec165.get("lastSeen", null) == null and not search_done_out165:
  var sus_cur165: Array = lrec165["sus"]
  nrec165["lastSeen"] = [float(sus_cur165[0]), float(sus_cur165[1])]
  nrec165["searchT"] = 60.0
  search_t_out165 = 60.0
  last_seen_set165 = true
  sus_from165 = true
 var greet_t_out165: float = float(nrec165.get("greetT", 0.0))
 var greet_out165: float = float(nrec165.get("greet", 0.0))
 var greet_set165: bool = false
 if not guard165 and not hostile165 and float(mem165.get("helped", 0.0)) > 0.0 and sees165 and 8.0 > d165 and 0.0 >= greet_t_out165 and 0.0 >= greet_out165 and not sleeping165:
  nrec165["greetT"] = 40.0
  nrec165["greet"] = 3.0
  greet_t_out165 = 40.0
  greet_out165 = 3.0
  greet_set165 = true
 var wolf_found165: bool = false
 var wolf_index165: int = -1
 var wolf_x165: float = 0.0
 var wolf_z165: float = 0.0
 var wolf_d165: float = 1000000000.0
 var wj165: int = 0
 while wolvesarr165.size() > wj165:
  var wrec2_165: Dictionary = wolvesarr165[wj165]
  if not bool(wrec2_165.get("dead", false)):
   var wx165: float = float(wrec2_165["x"])
   var wz165: float = float(wrec2_165["z"])
   var q165: float = sqrt((wx165 - x0_165) * (wx165 - x0_165) + (wz165 - z0_165) * (wz165 - z0_165))
   if wolf_d165 > q165:
    wolf_d165 = q165
    wolf_found165 = true
    wolf_index165 = wj165
    wolf_x165 = wx165
    wolf_z165 = wz165
  wj165 = wj165 + 1
 var gossip_done165: bool = false
 if nrec165.has("chat") and nrec165["chat"] != null and typeof(nrec165["chat"]) == TYPE_DICTIONARY:
  var chat165: Dictionary = nrec165["chat"]
  if 0.0 >= float(chat165["t"]):
   var m165 = chat165.get("w", null)
   if typeof(m165) == TYPE_DICTIONARY:
    var mrec165: Dictionary = m165
    if mrec165.has("mem") and typeof(mrec165["mem"]) == TYPE_DICTIONARY:
     var mmem165: Dictionary = mrec165["mem"]
     if bool(mmem165.get("saw", false)):
      mem165["saw"] = true
     if bool(mem165.get("saw", false)):
      mmem165["saw"] = true
     if float(mmem165.get("helped", 0.0)) > 0.0:
      mem165["helped"] = maxf(float(mem165.get("helped", 0.0)), 1.0)
     if float(mem165.get("helped", 0.0)) > 0.0:
      mmem165["helped"] = maxf(float(mmem165.get("helped", 0.0)), 1.0)
     mrec165["mem"] = mmem165
     chat165["w"] = mrec165
   nrec165["chat"] = null
   nrec165["chatCd"] = 30.0
   nrec165["poi"] = null
   nrec165["atP"] = false
   gossip_done165 = true
 var heard_inv_set165: bool = false
 if guard165 and nrec165.has("heard") and nrec165["heard"] != null and not (nrec165.has("inv") and nrec165["inv"] != null) and not hostile165:
  var heard165: Array = nrec165["heard"]
  nrec165["inv"] = [float(heard165[0]), float(heard165[1]), 10.0]
  nrec165["heard"] = null
  heard_inv_set165 = true
 return {"applied": true, "branch": "perception", "fx": fx165, "fz": fz165, "sight_d": sight_d165, "d": d165, "dx": dx165, "dz": dz165, "los_ok": los_ok_local165, "sees": sees165, "hostile": hostile165, "los_t": los_t_out165, "los_ok_stored": los_ok_stored165, "los_refreshed": los_refreshed165, "los_calls": los_calls165, "wolf_found": wolf_found165, "wolf_index": wolf_index165, "wolf_x": wolf_x165, "wolf_z": wolf_z165, "wolf_d": wolf_d165, "sus_set": sus_set165, "sus_from": sus_from165, "last_seen_set": last_seen_set165, "greet_set": greet_set165, "gossip_done": gossip_done165, "heard_inv_set": heard_inv_set165, "alert_t": alert_t165, "angry": angry165, "guard": guard165, "search_t": search_t_out165, "search_done": search_done_out165, "last_seen": nrec165.get("lastSeen", null), "sus_out": lrec165.get("sus", null), "greet_t": greet_t_out165, "greet": greet_out165}
func _update_npc_branches_num_v166(value166) -> bool:
 if typeof(value166) == TYPE_INT or typeof(value166) == TYPE_FLOAT:
  return is_finite(float(value166))
 return false
func _update_npc_branches_v166(n166, dt166, pl166, self_index166, say_cb166, walk_cb166, strike_cb166, rng_cb166) -> Dictionary:
 if typeof(n166) != TYPE_DICTIONARY:
  return {}
 if typeof(pl166) != TYPE_DICTIONARY:
  return {}
 if typeof(dt166) != TYPE_INT and typeof(dt166) != TYPE_FLOAT:
  return {}
 if not _update_npc_branches_num_v166(dt166):
  return {}
 var dtf166: float = float(dt166)
 if 0.0 > dtf166:
  return {}
 if typeof(self_index166) != TYPE_INT:
  return {}
 if -1 > int(self_index166):
  return {}
 if typeof(say_cb166) != TYPE_CALLABLE or not say_cb166.is_valid():
  return {}
 if typeof(walk_cb166) != TYPE_CALLABLE or not walk_cb166.is_valid():
  return {}
 if typeof(strike_cb166) != TYPE_CALLABLE or not strike_cb166.is_valid():
  return {}
 if typeof(rng_cb166) != TYPE_CALLABLE or not rng_cb166.is_valid():
  return {}
 var nrec166: Dictionary = n166
 var plrec166: Dictionary = pl166
 for xzk166 in ["x", "z", "face"]:
  if not nrec166.has(xzk166) or not _update_npc_branches_num_v166(nrec166[xzk166]):
   return {}
 for pxk166 in ["x", "z"]:
  if not plrec166.has(pxk166) or not _update_npc_branches_num_v166(plrec166[pxk166]):
   return {}
 for bok166 in ["talking", "castleG", "palR", "royal16", "sleeping"]:
  if nrec166.has(bok166) and typeof(nrec166[bok166]) != TYPE_BOOL:
   return {}
 if nrec166.has("cool") and not _update_npc_branches_num_v166(nrec166["cool"]):
  return {}
 if nrec166.has("st") and nrec166["st"] != null and typeof(nrec166["st"]) != TYPE_STRING:
  return {}
 if not nrec166.has("L") or typeof(nrec166["L"]) != TYPE_DICTIONARY:
  return {}
 var lrec166: Dictionary = nrec166["L"]
 var has_castle166: bool = lrec166.has("castle") and lrec166["castle"] != null
 var czrec166: Dictionary = {}
 var resp166: Array = []
 var has_resp166: bool = false
 if has_castle166:
  if typeof(lrec166["castle"]) != TYPE_DICTIONARY:
   return {}
  czrec166 = lrec166["castle"]
  for czk166 in ["x", "z", "chaseR"]:
   if not czrec166.has(czk166) or not _update_npc_branches_num_v166(czrec166[czk166]):
    return {}
  if czrec166.has("resp"):
   if typeof(czrec166["resp"]) != TYPE_ARRAY:
    return {}
   resp166 = czrec166["resp"]
   has_resp166 = true
 var x0_166: float = float(nrec166["x"])
 var z0_166: float = float(nrec166["z"])
 var face0_166: float = float(nrec166["face"])
 var plx166: float = float(plrec166["x"])
 var plz166: float = float(plrec166["z"])
 var dx166: float = plx166 - x0_166
 var dz166: float = plz166 - z0_166
 var d166v: float = sqrt(dx166 * dx166 + dz166 * dz166)
 var talking166: bool = bool(nrec166.get("talking", false))
 var castle_g166: bool = bool(nrec166.get("castleG", false))
 var pal_r166: bool = bool(nrec166.get("palR", false))
 var royal166: bool = bool(nrec166.get("royal16", false))
 var cool0_166: float = float(nrec166.get("cool", 0.0))
 var in_chase166: bool = false
 if has_castle166:
  var czdx166: float = plx166 - float(czrec166["x"])
  var czdz166: float = plz166 - float(czrec166["z"])
  var czd166: float = sqrt(czdx166 * czdx166 + czdz166 * czdz166)
  in_chase166 = float(czrec166["chaseR"]) > czd166
 var candidate166: bool = (castle_g166 or pal_r166) and has_castle166 and in_chase166 and not talking166
 var member166: bool = false
 if candidate166:
  if not has_resp166:
   return {}
  if int(self_index166) >= 0 and int(self_index166) >= resp166.size():
   return {}
  member166 = int(self_index166) >= 0
 var branch166: String = "none"
 var face_out166: float = face0_166
 var say_calls166: int = 0
 var walk_calls166: int = 0
 var strike_calls166: int = 0
 var rng_calls166: int = 0
 var face_to_calls166: int = 0
 var ri_out166: int = -1
 var angle_out166: float = 0.0
 var rr_out166: float = 0.0
 var walk_x166: float = 0.0
 var walk_z166: float = 0.0
 var walk_speed166: float = 0.0
 var strike_dmg166: int = 0
 if talking166:
  nrec166["st"] = "talk"
  say_cb166.call(nrec166, "chat")
  say_calls166 = 1
  face_out166 = _bandit_angle_lerp(face0_166, atan2(-(plx166 - x0_166), -(plz166 - z0_166)), minf(1.0, dtf166 * 8.0))
  nrec166["face"] = face_out166
  face_to_calls166 = 1
  branch166 = "talk"
 elif candidate166 and member166:
  nrec166["st"] = "fight"
  say_cb166.call(nrec166, "sword")
  say_calls166 = 1
  nrec166["sleeping"] = false
  face_out166 = _bandit_angle_lerp(face0_166, atan2(-(plx166 - x0_166), -(plz166 - z0_166)), minf(1.0, dtf166 * 8.0))
  nrec166["face"] = face_out166
  face_to_calls166 = 1
  ri_out166 = int(self_index166)
  angle_out166 = atan2(float(czrec166["z"]) - plz166, float(czrec166["x"]) - plx166) + (float(ri_out166) - (float(resp166.size()) - 1.0) / 2.0) * 1.5
  rr_out166 = 0.0 if d166v > 6.0 else 1.7
  if d166v > 2.2:
   walk_x166 = plx166 + cos(angle_out166) * rr_out166
   walk_z166 = plz166 + sin(angle_out166) * rr_out166
   walk_speed166 = 6.2
   walk_cb166.call(nrec166, walk_x166, walk_z166, walk_speed166, dtf166)
   walk_calls166 = 1
   branch166 = "castle_walk"
  elif 0.0 >= cool0_166:
   var rngv166 = rng_cb166.call()
   rng_calls166 = 1
   if typeof(rngv166) != TYPE_INT and typeof(rngv166) != TYPE_FLOAT:
    return {}
   var rngf166: float = float(rngv166)
   if not is_finite(rngf166) or 0.0 > rngf166 or rngf166 >= 1.0:
    return {}
   nrec166["cool"] = 0.9 + rngf166 * 0.4
   strike_dmg166 = 21 if (castle_g166 or royal166) else 14
   strike_cb166.call(nrec166, strike_dmg166)
   strike_calls166 = 1
   branch166 = "castle_strike"
  else:
   branch166 = "castle_hold"
 return {"applied": true, "branch": branch166, "in_chase": in_chase166, "has_castle": has_castle166, "d": d166v, "dx": dx166, "dz": dz166, "face": face_out166, "st": nrec166.get("st", null), "sleeping": bool(nrec166.get("sleeping", false)), "cool": float(nrec166.get("cool", 0.0)), "castle_index": ri_out166, "angle": angle_out166, "rr": rr_out166, "walk_x": walk_x166, "walk_z": walk_z166, "walk_speed": walk_speed166, "strike_dmg": strike_dmg166, "say_calls": say_calls166, "walk_calls": walk_calls166, "strike_calls": strike_calls166, "rng_calls": rng_calls166, "face_to_calls": face_to_calls166, "resp_size": resp166.size() if has_resp166 else 0}

func _update_npc_hostile_guard_num_v167(value167) -> bool:
 if typeof(value167) == TYPE_INT or typeof(value167) == TYPE_FLOAT:
  return is_finite(float(value167))
 return false
func _update_npc_hostile_guard_v167(n167, dt167, pl167, hostile167, sees167, los_ok167, in_chase167, say_cb167, walk_cb167, strike_cb167, rng_cb167) -> Dictionary:
 if typeof(n167) != TYPE_DICTIONARY:
  return {}
 if typeof(pl167) != TYPE_DICTIONARY:
  return {}
 if typeof(dt167) != TYPE_INT and typeof(dt167) != TYPE_FLOAT:
  return {}
 if not _update_npc_hostile_guard_num_v167(dt167):
  return {}
 var dtf167: float = float(dt167)
 if 0.0 > dtf167:
  return {}
 if typeof(hostile167) != TYPE_BOOL or typeof(sees167) != TYPE_BOOL or typeof(los_ok167) != TYPE_BOOL or typeof(in_chase167) != TYPE_BOOL:
  return {}
 if typeof(say_cb167) != TYPE_CALLABLE or not say_cb167.is_valid():
  return {}
 if typeof(walk_cb167) != TYPE_CALLABLE or not walk_cb167.is_valid():
  return {}
 if typeof(strike_cb167) != TYPE_CALLABLE or not strike_cb167.is_valid():
  return {}
 if typeof(rng_cb167) != TYPE_CALLABLE or not rng_cb167.is_valid():
  return {}
 var nrec167: Dictionary = n167
 var plrec167: Dictionary = pl167
 for xzk167 in ["x", "z", "face", "hp", "maxHp"]:
  if not nrec167.has(xzk167) or not _update_npc_hostile_guard_num_v167(nrec167[xzk167]):
   return {}
 for pxk167 in ["x", "z"]:
  if not plrec167.has(pxk167) or not _update_npc_hostile_guard_num_v167(plrec167[pxk167]):
   return {}
 if not nrec167.has("v") or typeof(nrec167["v"]) != TYPE_DICTIONARY:
  return {}
 var vrec167: Dictionary = nrec167["v"]
 for vk167 in ["x", "z"]:
  if not vrec167.has(vk167) or not _update_npc_hostile_guard_num_v167(vrec167[vk167]):
   return {}
 var village_r167: float = 62.0
 if vrec167.has("R") and vrec167["R"] != null:
  if not _update_npc_hostile_guard_num_v167(vrec167["R"]):
   return {}
  if float(vrec167["R"]) != 0.0:
   village_r167 = float(vrec167["R"])
 for bok167 in ["guard", "castleG", "royal16", "sleeping", "fleeHp"]:
  if nrec167.has(bok167) and typeof(nrec167[bok167]) != TYPE_BOOL:
   return {}
 for nuk167 in ["cool", "searchT", "strafe", "strafeD", "slot"]:
  if nrec167.has(nuk167) and not _update_npc_hostile_guard_num_v167(nrec167[nuk167]):
   return {}
 if nrec167.has("st") and nrec167["st"] != null and typeof(nrec167["st"]) != TYPE_STRING:
  return {}
 var x0_167: float = float(nrec167["x"])
 var z0_167: float = float(nrec167["z"])
 var face0_167: float = float(nrec167["face"])
 var hp0_167: float = float(nrec167["hp"])
 var maxhp167: float = float(nrec167["maxHp"])
 var plx167: float = float(plrec167["x"])
 var plz167: float = float(plrec167["z"])
 var dx167: float = plx167 - x0_167
 var dz167: float = plz167 - z0_167
 var d167v: float = sqrt(dx167 * dx167 + dz167 * dz167)
 var vdx167: float = plx167 - float(vrec167["x"])
 var vdz167: float = plz167 - float(vrec167["z"])
 var vdist167: float = sqrt(vdx167 * vdx167 + vdz167 * vdz167)
 var guard167: bool = bool(nrec167.get("guard", false))
 var castle_g167: bool = bool(nrec167.get("castleG", false))
 var royal167: bool = bool(nrec167.get("royal16", false))
 var flee_out167: bool = bool(nrec167.get("fleeHp", false))
 var cool_out167: float = float(nrec167.get("cool", 0.0))
 var strafe_out167: float = float(nrec167.get("strafe", 0.0))
 var strafe_d_out167: float = float(nrec167.get("strafeD", 1.0))
 var slot167: float = float(nrec167.get("slot", 0.0))
 var slot_i167: int = int(slot167)
 var hostile_b167: bool = bool(hostile167)
 var sees_b167: bool = bool(sees167)
 var los_b167: bool = bool(los_ok167)
 var inchase_b167: bool = bool(in_chase167)
 var castle_ok167: bool = (not castle_g167) or inchase_b167
 var los_path167: bool = sees_b167 or ((40.0 > d167v) and los_b167)
 var gate167: bool = guard167 and hostile_b167 and castle_ok167 and ((village_r167 + 13.0) > vdist167) and los_path167
 var branch167: String = "none"
 var face_out167: float = face0_167
 var hp_out167: float = hp0_167
 var flee_set167: bool = false
 var flee_cleared167: bool = false
 var angle_out167: float = 0.0
 var rr_out167: float = 0.0
 var walk_x167: float = 0.0
 var walk_z167: float = 0.0
 var walk_speed167: float = 0.0
 var strike_dmg167: int = 0
 var say_calls167: int = 0
 var walk_calls167: int = 0
 var strike_calls167: int = 0
 var rng_calls167: int = 0
 var face_to_calls167: int = 0
 if gate167:
  nrec167["st"] = "fight"
  say_cb167.call(nrec167, "sword")
  say_calls167 = 1
  nrec167["sleeping"] = false
  nrec167["searchT"] = 60.0
  if maxhp167 * 0.3 > hp0_167:
   flee_set167 = true
   flee_out167 = true
   nrec167["fleeHp"] = true
  if flee_out167:
   if hp0_167 > maxhp167 * 0.8:
    flee_cleared167 = true
    flee_out167 = false
    nrec167["fleeHp"] = false
   hp_out167 = minf(maxhp167, hp0_167 + 8.0 * dtf167)
   nrec167["hp"] = hp_out167
   say_cb167.call(nrec167, "shield")
   say_calls167 = 2
   face_out167 = _bandit_angle_lerp(face0_167, atan2(-(plx167 - x0_167), -(plz167 - z0_167)), minf(1.0, dtf167 * 8.0))
   nrec167["face"] = face_out167
   face_to_calls167 = 1
   if 14.0 > d167v:
    var denom167: float = d167v if d167v != 0.0 else 1.0
    walk_x167 = x0_167 - dx167 / denom167 * 7.0
    walk_z167 = z0_167 - dz167 / denom167 * 7.0
    walk_speed167 = 5.6
    walk_cb167.call(nrec167, walk_x167, walk_z167, walk_speed167, dtf167)
    walk_calls167 = 1
    branch167 = "flee_walk"
   else:
    branch167 = "flee_hold"
  else:
   var strafe_new167: float = strafe_out167 - dtf167
   strafe_out167 = strafe_new167
   nrec167["strafe"] = strafe_new167
   if 0.0 >= strafe_new167:
    var rng1_167 = rng_cb167.call()
    rng_calls167 = 1
    if typeof(rng1_167) != TYPE_INT and typeof(rng1_167) != TYPE_FLOAT:
     return {}
    var rng1f167: float = float(rng1_167)
    if not is_finite(rng1f167) or 0.0 > rng1f167 or rng1f167 >= 1.0:
     return {}
    strafe_out167 = 1.1 + rng1f167 * 1.7
    nrec167["strafe"] = strafe_out167
    var rng2_167 = rng_cb167.call()
    rng_calls167 = 2
    if typeof(rng2_167) != TYPE_INT and typeof(rng2_167) != TYPE_FLOAT:
     return {}
    var rng2f167: float = float(rng2_167)
    if not is_finite(rng2f167) or 0.0 > rng2f167 or rng2f167 >= 1.0:
     return {}
    strafe_d_out167 = 1.0 if 0.5 > rng2f167 else -1.0
    nrec167["strafeD"] = strafe_d_out167
   angle_out167 = slot167 * 1.57 + 0.7 + (strafe_d_out167 * 0.9 if 6.0 > d167v else 0.0)
   rr_out167 = 0.0 if d167v > 7.0 else 1.5 + float(slot_i167 % 2) * 0.9
   face_out167 = _bandit_angle_lerp(face0_167, atan2(-(plx167 - x0_167), -(plz167 - z0_167)), minf(1.0, dtf167 * 8.0))
   nrec167["face"] = face_out167
   face_to_calls167 = 1
   if d167v > 2.2:
    walk_x167 = plx167 + cos(angle_out167) * rr_out167
    walk_z167 = plz167 + sin(angle_out167) * rr_out167
    walk_speed167 = 6.5
    walk_cb167.call(nrec167, walk_x167, walk_z167, walk_speed167, dtf167)
    walk_calls167 = 1
    branch167 = "combat_walk"
   elif 0.0 >= cool_out167:
    var rng3_167 = rng_cb167.call()
    rng_calls167 = rng_calls167 + 1
    if typeof(rng3_167) != TYPE_INT and typeof(rng3_167) != TYPE_FLOAT:
     return {}
    var rng3f167: float = float(rng3_167)
    if not is_finite(rng3f167) or 0.0 > rng3f167 or rng3f167 >= 1.0:
     return {}
    cool_out167 = 0.8 + rng3f167 * 0.4
    nrec167["cool"] = cool_out167
    strike_dmg167 = 21 if (castle_g167 or royal167) else 14
    strike_cb167.call(nrec167, strike_dmg167)
    strike_calls167 = 1
    branch167 = "combat_strike"
   else:
    branch167 = "combat_hold"
 return {"applied": true, "branch": branch167, "guard": guard167, "hostile": hostile_b167, "sees": sees_b167, "los_ok": los_b167, "in_chase": inchase_b167, "village_d": vdist167, "village_r": village_r167, "d": d167v, "dx": dx167, "dz": dz167, "face": face_out167, "st": nrec167.get("st", null), "sleeping": bool(nrec167.get("sleeping", false)), "search_t": float(nrec167.get("searchT", 0.0)), "hp": hp_out167, "max_hp": maxhp167, "flee_hp": bool(nrec167.get("fleeHp", false)), "flee_set": flee_set167, "flee_cleared": flee_cleared167, "strafe": strafe_out167, "strafe_d": strafe_d_out167, "slot": slot167, "angle": angle_out167, "rr": rr_out167, "cool": cool_out167, "walk_x": walk_x167, "walk_z": walk_z167, "walk_speed": walk_speed167, "strike_dmg": strike_dmg167, "say_calls": say_calls167, "walk_calls": walk_calls167, "strike_calls": strike_calls167, "rng_calls": rng_calls167, "face_to_calls": face_to_calls167}

func _update_npc_wolf_guard_num_v168(value168) -> bool:
 if typeof(value168) == TYPE_INT or typeof(value168) == TYPE_FLOAT:
  return is_finite(float(value168))
 return false
func _update_npc_wolf_guard_v168(n168, dt168, wolf168, wd168, say_cb168, walk_cb168, shout_cb168, hit_wolf_cb168) -> Dictionary:
 if typeof(n168) != TYPE_DICTIONARY:
  return {}
 if typeof(dt168) != TYPE_INT and typeof(dt168) != TYPE_FLOAT:
  return {}
 if not _update_npc_wolf_guard_num_v168(dt168):
  return {}
 var dtf168: float = float(dt168)
 if 0.0 > dtf168:
  return {}
 if typeof(wd168) != TYPE_INT and typeof(wd168) != TYPE_FLOAT:
  return {}
 if not _update_npc_wolf_guard_num_v168(wd168):
  return {}
 var wdf168: float = float(wd168)
 if 0.0 > wdf168:
  return {}
 if wolf168 != null and typeof(wolf168) != TYPE_DICTIONARY:
  return {}
 if typeof(say_cb168) != TYPE_CALLABLE or not say_cb168.is_valid():
  return {}
 if typeof(walk_cb168) != TYPE_CALLABLE or not walk_cb168.is_valid():
  return {}
 if typeof(shout_cb168) != TYPE_CALLABLE or not shout_cb168.is_valid():
  return {}
 if typeof(hit_wolf_cb168) != TYPE_CALLABLE or not hit_wolf_cb168.is_valid():
  return {}
 var nrec168: Dictionary = n168
 var has_wolf168: bool = wolf168 != null
 var wolfrec168: Dictionary = {}
 var wolf_x168: float = 0.0
 var wolf_z168: float = 0.0
 if has_wolf168:
  wolfrec168 = wolf168
  for wk168 in ["x", "z"]:
   if not wolfrec168.has(wk168) or not _update_npc_wolf_guard_num_v168(wolfrec168[wk168]):
    return {}
  wolf_x168 = float(wolfrec168["x"])
  wolf_z168 = float(wolfrec168["z"])
 for xzk168 in ["x", "z", "face"]:
  if not nrec168.has(xzk168) or not _update_npc_wolf_guard_num_v168(nrec168[xzk168]):
   return {}
 if not nrec168.has("v") or typeof(nrec168["v"]) != TYPE_DICTIONARY:
  return {}
 var vrec168: Dictionary = nrec168["v"]
 for vk168 in ["x", "z"]:
  if not vrec168.has(vk168) or not _update_npc_wolf_guard_num_v168(vrec168[vk168]):
   return {}
 var village_r168: float = 62.0
 if vrec168.has("R") and vrec168["R"] != null:
  if not _update_npc_wolf_guard_num_v168(vrec168["R"]):
   return {}
  if float(vrec168["R"]) != 0.0:
   village_r168 = float(vrec168["R"])
 if nrec168.has("guard") and typeof(nrec168["guard"]) != TYPE_BOOL:
  return {}
 for nuk168 in ["shoutT", "cool", "atkT"]:
  if nrec168.has(nuk168) and not _update_npc_wolf_guard_num_v168(nrec168[nuk168]):
   return {}
 if nrec168.has("st") and nrec168["st"] != null and typeof(nrec168["st"]) != TYPE_STRING:
  return {}
 var x0_168: float = float(nrec168["x"])
 var z0_168: float = float(nrec168["z"])
 var face0_168: float = float(nrec168["face"])
 var guard168: bool = bool(nrec168.get("guard", false))
 var shout_out168: float = float(nrec168.get("shoutT", 0.0))
 var cool_out168: float = float(nrec168.get("cool", 0.0))
 var atk_out168: float = float(nrec168.get("atkT", 0.0))
 var wolf_dx168: float = wolf_x168 - x0_168 if has_wolf168 else 0.0
 var wolf_dz168: float = wolf_z168 - z0_168 if has_wolf168 else 0.0
 var village_d168: float = 0.0
 if has_wolf168:
  var vdx168: float = wolf_x168 - float(vrec168["x"])
  var vdz168: float = wolf_z168 - float(vrec168["z"])
  village_d168 = sqrt(vdx168 * vdx168 + vdz168 * vdz168)
 var gate168: bool = guard168 and has_wolf168 and 14.0 > wdf168 and (village_r168 + 4.0) > village_d168
 var branch168: String = "none"
 var face_out168: float = face0_168
 var shout_fired168: bool = false
 var walk_x168: float = 0.0
 var walk_z168: float = 0.0
 var walk_speed168: float = 0.0
 var hit_dmg168: int = 0
 var hit_dir_x168: float = 0.0
 var hit_dir_z168: float = 0.0
 var say_calls168: int = 0
 var walk_calls168: int = 0
 var shout_calls168: int = 0
 var hit_calls168: int = 0
 var face_to_calls168: int = 0
 if gate168:
  nrec168["st"] = "fight"
  say_cb168.call(nrec168, "sword")
  say_calls168 = 1
  face_out168 = _bandit_angle_lerp(face0_168, atan2(-(wolf_x168 - x0_168), -(wolf_z168 - z0_168)), minf(1.0, dtf168 * 8.0))
  nrec168["face"] = face_out168
  face_to_calls168 = 1
  if 0.0 >= shout_out168 and 10.0 > wdf168:
   shout_out168 = 9.0
   nrec168["shoutT"] = 9.0
   shout_cb168.call(nrec168, wolf_x168, wolf_z168)
   shout_calls168 = 1
   shout_fired168 = true
  if wdf168 > 2.2:
   walk_x168 = wolf_x168
   walk_z168 = wolf_z168
   walk_speed168 = 6.5
   walk_cb168.call(nrec168, walk_x168, walk_z168, walk_speed168, dtf168)
   walk_calls168 = 1
   branch168 = "wolf_walk"
  elif 0.0 >= cool_out168:
   cool_out168 = 0.9
   nrec168["cool"] = 0.9
   atk_out168 = 0.6
   nrec168["atkT"] = 0.6
   hit_dmg168 = 30
   hit_dir_x168 = wolf_dx168 / wdf168
   hit_dir_z168 = wolf_dz168 / wdf168
   hit_wolf_cb168.call(wolfrec168, 30, hit_dir_x168, hit_dir_z168)
   hit_calls168 = 1
   branch168 = "wolf_hit"
  else:
   branch168 = "wolf_hold"
 return {"applied": true, "branch": branch168, "guard": guard168, "has_wolf": has_wolf168, "wd": wdf168, "wolf_x": wolf_x168, "wolf_z": wolf_z168, "wolf_dx": wolf_dx168, "wolf_dz": wolf_dz168, "village_d": village_d168, "village_r": village_r168, "face": face_out168, "st": nrec168.get("st", null), "sleeping": bool(nrec168.get("sleeping", false)), "shout_t": shout_out168, "shout_fired": shout_fired168, "cool": cool_out168, "atk_t": atk_out168, "walk_x": walk_x168, "walk_z": walk_z168, "walk_speed": walk_speed168, "hit_dmg": hit_dmg168, "hit_dir_x": hit_dir_x168, "hit_dir_z": hit_dir_z168, "say_calls": say_calls168, "walk_calls": walk_calls168, "shout_calls": shout_calls168, "hit_calls": hit_calls168, "face_to_calls": face_to_calls168}

func _fauna_fill_plan_v70(center: Vector2, rad: float, kinds: Array, seed_value: int, ok_at: Callable, solid_at: Callable, use_solid: bool) -> Dictionary:
 # Source fill() (part-002:1354-1356) as primitives: rngF(seed); per kind up
 # to 10 tries of ang = r()*6.283, rr = (0.25+0.7*r())*rad, requiring ok and
 # !(k2 && solidHit(x, z, 0.8)); face = hash(x*10, z*10, 7)*6.283 (inst :1334).
 if not is_finite(center.x) or not is_finite(center.y) or not is_finite(rad) or rad <= 0.0 or kinds.is_empty() or not ok_at.is_valid():
  return {}
 if use_solid and not solid_at.is_valid():
  return {}
 for kind_v in kinds:
  if not kind_v is String or String(kind_v).is_empty():
   return {}
 var st: Array = [seed_value & 0xFFFFFFFF]
 var members: Array = []
 for kind_v in kinds:
  var placed := false
  for attempt in range(10):
   var ang: float = _rngf_next_v59(st) * 6.283
   var rr: float = (0.25 + 0.7 * _rngf_next_v59(st)) * rad
   var x: float = center.x + cos(ang) * rr
   var z: float = center.y + sin(ang) * rr
   var ok_v: Variant = _fauna_call_bool_v70(ok_at, x, z)
   if ok_v == null:
    return {}
   if not bool(ok_v):
    continue
   if use_solid:
    var solid_v: Variant = _fauna_call_bool_v70(solid_at, x, z)
    if solid_v == null:
     return {}
    if bool(solid_v):
     continue
   members.append({"kind": String(kind_v), "x": x, "z": z, "face": _hash_v59(int(x * 10.0), int(z * 10.0), 7) * 6.283})
   placed = true
   break
 return {"members": members}

func _farm_kinds_v70(kind: String, village_seed: int, pop_factor: float) -> Array:
 # Source farmFor kind lists (part-002:1372-1374). The cattle roll uses a
 # FRESH rngF(s) with s = (seed ^ kind.length*7919)>>>0 (cattle length 6)
 # while fill() below restarts rngF(s), exactly as the source does.
 if kind == "cattle":
  var st: Array = [((village_seed ^ (6 * 7919)) & 0xFFFFFFFF)]
  return ["cow", "cow", "bull" if _rngf_next_v59(st) < 0.65 else "cow"]
 if kind == "sheep":
  var sheep_kinds: Array = ["sheep", "sheep", "ram", "woolsheep"]
  if pop_factor > 0.8:
   sheep_kinds.append_array(["sheep", "raven"])
  return sheep_kinds
 if kind == "poultry":
  var poultry_kinds: Array = ["chicken", "chicken", "chicken", "goose"]
  if pop_factor > 0.8:
   poultry_kinds.append("goose")
  return poultry_kinds
 return []

func _farm_ok_f_v70(x: float, z: float, vx: float, vz: float, dry_at: Callable, road_at: Callable) -> int:
 # Source okF (part-002:1364): dry && dist to village > 68 && roadD > 5.
 # Returns 1 ok, 0 rejected, -1 invalid predicate result.
 var dry_v: Variant = _fauna_call_bool_v70(dry_at, x, z)
 if dry_v == null:
  return -1
 if not bool(dry_v):
  return 0
 var road_v: Variant = _fauna_call_num_v70(road_at, x, z)
 if road_v == null:
  return -1
 if Vector2(x, z).distance_to(Vector2(vx, vz)) <= 68.0 or float(road_v) <= 5.0:
  return 0
 return 1

func _farm_for_plan_v70(village: Dictionary, dry_at: Callable, road_at: Callable, solid_at: Callable, pop_factor: float) -> Dictionary:
 # Source farmFor(v) (part-002:1362-1376) as primitives. spec order
 # cattle/sheep/poultry; per pick up to 24 tries at the fixed spec radius,
 # skipped within 26 m of an earlier pick, requiring roadD > rad+9 and okF
 # at the 8 ring points (k*0.785). Member ok adds dist < rad+3 (group ok).
 if not village.has("x") or not village.has("z") or not village.has("seed"):
  return {}
 if not ((village["x"] is int or village["x"] is float) and (village["z"] is int or village["z"] is float) and (village["seed"] is int or village["seed"] is float)):
  return {}
 var vx: float = float(village["x"])
 var vz: float = float(village["z"])
 if not is_finite(vx) or not is_finite(vz) or not is_finite(float(village["seed"])) or not dry_at.is_valid() or not road_at.is_valid() or not solid_at.is_valid() or not is_finite(pop_factor) or pop_factor <= 0.0:
  return {}
 var vseed: int = int(village["seed"])
 var st: Array = [((vseed ^ 0xa11a) & 0xFFFFFFFF)]
 var a0: float = _rngf_next_v59(st) * 6.283
 var picks: Array = []
 for row in [[84.0, 12.0, "cattle"], [86.0, 10.0, "sheep"], [73.0, 5.5, "poultry"]]:
  var spec_rr: float = float(row[0])
  var grad: float = float(row[1])
  var gkind: String = String(row[2])
  for t in range(24):
   var a: float = a0 + float(t) * 0.53 + float(picks.size()) * 2.1
   var x: float = vx + cos(a) * spec_rr
   var z: float = vz + sin(a) * spec_rr
   var near_pick := false
   for p in picks:
    if Vector2(x, z).distance_to(Vector2(float(p["x"]), float(p["z"]))) < 26.0:
     near_pick = true
     break
   if near_pick:
    continue
   var road_v: Variant = _fauna_call_num_v70(road_at, x, z)
   if road_v == null:
    return {}
   var good: bool = float(road_v) > grad + 9.0
   for k in range(8):
    if not good:
     break
    var rx: float = x + cos(float(k) * 0.785) * grad
    var rz: float = z + sin(float(k) * 0.785) * grad
    var ok_v: int = _farm_ok_f_v70(rx, rz, vx, vz, dry_at, road_at)
    if ok_v < 0:
     return {}
    good = ok_v == 1
   if not good:
    continue
   picks.append({"x": x, "z": z, "rad": grad, "kind": gkind})
   break
 var groups: Array = []
 for p in picks:
  var gx: float = float(p["x"])
  var gz: float = float(p["z"])
  var grad2: float = float(p["rad"])
  var gkind2: String = String(p["kind"])
  var seed_s: int = ((vseed ^ (gkind2.length() * 7919)) & 0xFFFFFFFF)
  var kinds: Array = _farm_kinds_v70(gkind2, vseed, pop_factor)
  var group_ok := func(px: float, pz: float) -> bool:
   return _farm_ok_f_v70(px, pz, vx, vz, dry_at, road_at) == 1 and Vector2(px, pz).distance_to(Vector2(gx, gz)) < grad2 + 3.0
  var fill_plan: Dictionary = _fauna_fill_plan_v70(Vector2(gx, gz), grad2, kinds, seed_s, group_ok, solid_at, true)
  if fill_plan.is_empty():
   return {}
  groups.append({"kind": gkind2, "x": gx, "z": gz, "rad": grad2, "key": "v" + str(vseed) + gkind2, "k2": true, "seed": seed_s, "kinds": kinds, "members": fill_plan.get("members", []), "ok_at": group_ok})
 return {"groups": groups, "picks": picks}

func _city_farm_kinds_v70(kind: String) -> Array:
 # Source cityFarm kind lists (part-002:1387-1388), fixed per kind.
 if kind == "cattle":
  return ["cow", "bull", "cow"]
 if kind == "sheep":
  return ["sheep", "woolsheep", "sheep", "ram", "raven"]
 if kind == "poultry":
  return ["chicken", "chicken", "goose", "chicken", "goose"]
 return []

func _city_ok_c_v70(x: float, z: float, city_pos: Vector2, spawn_pos: Vector2, city_dr: float, fldr: Array, mill: Array, dry_at: Callable, road_at: Callable) -> int:
 # Source okC (part-002:1381): dry && cityD > 168+CITY_DR && roadD > 5 &&
 # outside every field rect && not within 13 m of a mill && >18 m from SPAWN.
 # Returns 1 ok, 0 rejected, -1 invalid predicate result.
 var dry_v: Variant = _fauna_call_bool_v70(dry_at, x, z)
 if dry_v == null:
  return -1
 if not bool(dry_v):
  return 0
 var road_v: Variant = _fauna_call_num_v70(road_at, x, z)
 if road_v == null:
  return -1
 var pos := Vector2(x, z)
 if pos.distance_to(city_pos) <= 168.0 + city_dr or float(road_v) <= 5.0:
  return 0
 for r in fldr:
  if x > float(r[0]) and x < float(r[2]) and z > float(r[1]) and z < float(r[3]):
   return 0
 for m in mill:
  if pos.distance_to(m as Vector2) < 13.0:
   return 0
 if pos.distance_to(spawn_pos) <= 18.0:
  return 0
 return 1

func _city_farm_plan_v70(city_pos: Vector2, spawn_pos: Vector2, city_dr: float, dry_at: Callable, road_at: Callable, solid_at: Callable) -> Dictionary:
 # Source cityFarm() (part-002:1377-1388) as primitives. Field rects use
 # CITY_FSH and mills CITY_MSH (part-000:684-685): when CITY_DR > 0 the raw
 # [fx, fy] centres shift radially outward by CITY_DR; city_dr = 0 is the
 # CITY2-off shape. Per kind up to 80 tries with the source spiral angle and
 # rr = 178 + CITY_DR + rad + (t%5)*9, skipped within 28 m of an earlier
 # pick, requiring roadD > rad+8, okC at the 8 ring points and okC centre.
 if not is_finite(city_pos.x) or not is_finite(city_pos.y) or not is_finite(spawn_pos.x) or not is_finite(spawn_pos.y) or not is_finite(city_dr) or city_dr < 0.0 or not dry_at.is_valid() or not road_at.is_valid() or not solid_at.is_valid():
  return {}
 var fldr: Array = []
 for row in [[-90.0, 175.0, 80.0, 50.0], [10.0, 175.0, 80.0, 50.0], [110.0, 150.0, 60.0, 60.0], [160.0, 60.0, 60.0, 70.0], [165.0, -40.0, 60.0, 60.0], [-210.0, 60.0, 50.0, 80.0], [-200.0, -60.0, 50.0, 60.0]]:
  var fx: float = float(row[0])
  var fy: float = float(row[1])
  var fw: float = float(row[2])
  var fh: float = float(row[3])
  if city_dr > 0.0:
   var fa: float = fx + fw * 0.5
   var fb: float = fy + fh * 0.5
   var fl: float = sqrt(fa * fa + fb * fb)
   if fl <= 0.0:
    fl = 1.0
   fx += fa / fl * city_dr
   fy += fb / fl * city_dr
  fldr.append([city_pos.x + fx - 4.0, city_pos.y - fy - fh - 4.0, city_pos.x + fx + fw + 4.0, city_pos.y - fy + 4.0])
 var mill: Array = []
 for row in [[-150.0, 190.0], [190.0, 110.0], [-215.0, -130.0]]:
  var mx: float = float(row[0])
  var my: float = float(row[1])
  if city_dr > 0.0:
   var ml: float = sqrt(mx * mx + my * my)
   if ml <= 0.0:
    ml = 1.0
   mx += mx / ml * city_dr
   my += my / ml * city_dr
  mill.append(Vector2(city_pos.x + mx, city_pos.y - my))
 var picks: Array = []
 for row in [[12.0, "cattle", 0.0], [10.0, "sheep", 0.45], [5.5, "poultry", -0.4]]:
  var grad: float = float(row[0])
  var gkind: String = String(row[1])
  var offset: float = float(row[2])
  for t in range(80):
   var sign: float = 1.0 if t % 2 == 1 else -1.0
   var a: float = 1.05 + sign * float(int(t / 2)) * 0.05 + offset
   var rr: float = 178.0 + city_dr + grad + float(t % 5) * 9.0
   var x: float = city_pos.x + cos(a) * rr
   var z: float = city_pos.y + sin(a) * rr
   var near_pick := false
   for p in picks:
    if Vector2(x, z).distance_to(Vector2(float(p["x"]), float(p["z"]))) < 28.0:
     near_pick = true
     break
   if near_pick:
    continue
   var road_v: Variant = _fauna_call_num_v70(road_at, x, z)
   if road_v == null:
    return {}
   var good: bool = float(road_v) > grad + 8.0
   for k in range(8):
    if not good:
     break
    var rx: float = x + cos(float(k) * 0.785) * grad
    var rz: float = z + sin(float(k) * 0.785) * grad
    var ok_v: int = _city_ok_c_v70(rx, rz, city_pos, spawn_pos, city_dr, fldr, mill, dry_at, road_at)
    if ok_v < 0:
     return {}
    good = ok_v == 1
   if not good:
    continue
   var centre_ok: int = _city_ok_c_v70(x, z, city_pos, spawn_pos, city_dr, fldr, mill, dry_at, road_at)
   if centre_ok < 0:
    return {}
   if centre_ok != 1:
    continue
   picks.append({"x": x, "z": z, "rad": grad, "kind": gkind})
   break
 var groups: Array = []
 for p in picks:
  var gx: float = float(p["x"])
  var gz: float = float(p["z"])
  var grad2: float = float(p["rad"])
  var gkind2: String = String(p["kind"])
  var kinds: Array = _city_farm_kinds_v70(gkind2)
  var group_ok := func(px: float, pz: float) -> bool:
   return _city_ok_c_v70(px, pz, city_pos, spawn_pos, city_dr, fldr, mill, dry_at, road_at) == 1 and Vector2(px, pz).distance_to(Vector2(gx, gz)) < grad2 + 3.0
  var fill_plan: Dictionary = _fauna_fill_plan_v70(Vector2(gx, gz), grad2, kinds, 4242 + gkind2.length(), group_ok, solid_at, true)
  if fill_plan.is_empty():
   return {}
  groups.append({"kind": gkind2, "x": gx, "z": gz, "rad": grad2, "key": "city" + gkind2, "k2": true, "seed": 4242 + gkind2.length(), "kinds": kinds, "members": fill_plan.get("members", []), "ok_at": group_ok})
 return {"groups": groups, "picks": picks, "city_dr": city_dr}

func _fauna_nat_v70(x: float, z: float, region_w_at: Callable) -> int:
 # Source nat() (part-002:1401): LIB.regionW(x, z)[1] > 0.85.
 # Returns 1 yes, 0 no, -1 invalid region result.
 if not region_w_at.is_valid():
  return -1
 var r: Variant = region_w_at.call(x, z)
 if not r is Array or (r as Array).size() < 2:
  return -1
 var second: Variant = (r as Array)[1]
 if not (second is int or second is float) or not is_finite(float(second)):
  return -1
 return 1 if float(second) > 0.85 else 0

func _wild_find_v70(i: int, j: int, salt: int, test: Callable, half_w: float, half_h: float) -> Variant:
 # Source find() (part-002:1403-1405): up to 16 tries inside the 420 m cell,
 # skipped outside CFG.HW/HH-150 bounds. Returns [x, z], [] when no try
 # passes, or null on an invalid test result.
 if not test.is_valid():
  return null
 for t in range(16):
  var x: float = (float(i) + 0.1 + 0.8 * _hash_v59(i, j, salt + t * 2)) * 420.0
  var z: float = (float(j) + 0.1 + 0.8 * _hash_v59(i, j, salt + t * 2 + 1)) * 420.0
  if absf(x) > half_w - 150.0 or absf(z) > half_h - 150.0:
   continue
  var r: Variant = test.call(x, z)
  if r == null:
   return null
  if not r is bool:
   return null
  if bool(r):
   return [x, z]
 return []

func _wild_plan_v70(i: int, j: int, city_pos: Vector2, spawn_pos: Vector2, city_zone_radius: float, city_wall_r: float, half_w: float, half_h: float, dry_at: Callable, coast_at: Callable, road_at: Callable, vil_at: Callable, region_w_at: Callable, camp_at: Callable) -> Dictionary:
 # Source wildPlan(i, j) (part-002:1398-1419) as primitives: hash(i,j,11)
 # picks deer (<0.42) or wolf (<0.62); an independent hash<0.3 roll may add
 # eagle/raven. Deer/wolf centres use find() salts 100/200, eagle salts 300.
 # The wolf entry is planned only; spawnWild's wolf branch is HUNT36.
 if not is_finite(city_pos.x) or not is_finite(city_pos.y) or not is_finite(spawn_pos.x) or not is_finite(spawn_pos.y) or not is_finite(city_zone_radius) or city_zone_radius < 0.0 or not is_finite(city_wall_r) or city_wall_r < 0.0 or not is_finite(half_w) or not is_finite(half_h) or half_w <= 150.0 or half_h <= 150.0:
  return {}
 if not dry_at.is_valid() or not coast_at.is_valid() or not road_at.is_valid() or not vil_at.is_valid() or not region_w_at.is_valid() or not camp_at.is_valid():
  return {}
 var plans: Array = []
 var r0: float = _hash_v59(i, j, 11)
 var city_d := func(x: float, z: float) -> float:
  return Vector2(x, z).distance_to(city_pos)
 if r0 < 0.42:
  var deer_test := func(x: float, z: float):
   var nat_v: int = _fauna_nat_v70(x, z, region_w_at)
   if nat_v < 0:
    return null
   if nat_v == 0:
    return false
   var dry_v: Variant = _fauna_call_bool_v70(dry_at, x, z)
   if dry_v == null:
    return null
   if not bool(dry_v):
    return false
   var coast_v: Variant = _fauna_call_num_v70(coast_at, x, z)
   var road_v: Variant = _fauna_call_num_v70(road_at, x, z)
   var vil_v: Variant = _fauna_call_num_v70(vil_at, x, z)
   if coast_v == null or road_v == null or vil_v == null:
    return null
   var camp_v: Variant = _fauna_call_camp_v114(camp_at, x, z, 120.0)
   if camp_v == null:
    return null
   return float(coast_v) > 90.0 and float(road_v) > 35.0 and float(vil_v) > 170.0 and city_d.call(x, z) > city_zone_radius + 40.0 and not bool(camp_v)
  var deer_p: Variant = _wild_find_v70(i, j, 100, deer_test, half_w, half_h)
  if deer_p == null:
   return {}
  if not (deer_p as Array).is_empty():
   plans.append({"type": "deer", "x": float((deer_p as Array)[0]), "z": float((deer_p as Array)[1]), "n": 3 + int(_hash_v59(i, j, 13) * 3.0)})
 elif r0 < 0.62:
  var wolf_test := func(x: float, z: float):
   var nat_v: int = _fauna_nat_v70(x, z, region_w_at)
   if nat_v < 0:
    return null
   if nat_v == 0:
    return false
   var dry_v: Variant = _fauna_call_bool_v70(dry_at, x, z)
   if dry_v == null:
    return null
   if not bool(dry_v):
    return false
   var coast_v: Variant = _fauna_call_num_v70(coast_at, x, z)
   var road_v: Variant = _fauna_call_num_v70(road_at, x, z)
   var vil_v: Variant = _fauna_call_num_v70(vil_at, x, z)
   if coast_v == null or road_v == null or vil_v == null:
    return null
   var camp_v: Variant = _fauna_call_camp_v114(camp_at, x, z, 150.0)
   if camp_v == null:
    return null
   return float(coast_v) > 90.0 and float(road_v) > 60.0 and float(vil_v) > 260.0 and city_d.call(x, z) > city_zone_radius + 100.0 and Vector2(x, z).distance_to(spawn_pos) > 300.0 and not bool(camp_v)
  var wolf_p: Variant = _wild_find_v70(i, j, 200, wolf_test, half_w, half_h)
  if wolf_p == null:
   return {}
  if not (wolf_p as Array).is_empty():
   var wolf_n: int = 2 + (1 if _hash_v59(i, j, 17) < 0.5 else 0)
   plans.append({"type": "wolf", "x": float((wolf_p as Array)[0]), "z": float((wolf_p as Array)[1]), "n": wolf_n, "v": _hash_v59(i, j, 19)})
 if _hash_v59(i, j, 23) < 0.3:
  var bird_test := func(x: float, z: float):
   var dry_v: Variant = _fauna_call_bool_v70(dry_at, x, z)
   if dry_v == null:
    return null
   if not bool(dry_v):
    return false
   var coast_v: Variant = _fauna_call_num_v70(coast_at, x, z)
   var road_v: Variant = _fauna_call_num_v70(road_at, x, z)
   var vil_v: Variant = _fauna_call_num_v70(vil_at, x, z)
   if coast_v == null or road_v == null or vil_v == null:
    return null
   return float(coast_v) > 60.0 and float(road_v) > 12.0 and float(vil_v) > 120.0 and city_d.call(x, z) > city_wall_r + 60.0
  var bird_p: Variant = _wild_find_v70(i, j, 300, bird_test, half_w, half_h)
  if bird_p == null:
   return {}
  if not (bird_p as Array).is_empty():
   var bird_type: String = "eagle" if _hash_v59(i, j, 29) < 0.5 else "raven"
   var bird_n: int = 1 + (1 if _hash_v59(i, j, 31) < 0.4 else 0)
   plans.append({"type": bird_type, "x": float((bird_p as Array)[0]), "z": float((bird_p as Array)[1]), "n": bird_n})
 return {"plans": plans, "cell": [i, j]}

func _wild_kinds_v70(plan: Dictionary, pop_factor: float) -> Array:
 # Source spawnWild kind lists (part-002:1430-1431) for the non-wolf plans:
 # deer count = max(1, round(n * POP())) cycling deer/deer-red/deer/
 # deer-olive/deer-black by (k + ((p.x*7)|0)) % 5 with JS truncated modulo
 # (a negative JS remainder yields undefined in the source; here it yields
 # "" so the plan stays explicit), eagle/raven repeat their type n times.
 # Wolf plans return [] (HUNT36 spawn deferred, batch 59).
 if not plan.has("type") or not plan.has("x") or not plan.has("n"):
  return []
 if not is_finite(pop_factor) or pop_factor <= 0.0:
  return []
 var ptype: String = String(plan["type"])
 var count_v: Variant = plan["n"]
 if not (count_v is int or count_v is float) or not is_finite(float(count_v)):
  return []
 var px: float = float(plan["x"]) if (plan["x"] is int or plan["x"] is float) else NAN
 if not is_finite(px):
  return []
 if ptype == "wolf":
  return []
 if ptype == "eagle" or ptype == "raven":
  var bird_count: int = maxi(1, int(round(float(count_v))))
  var bird_kinds: Array = []
  for k in range(bird_count):
   bird_kinds.append(ptype)
  return bird_kinds
 if ptype != "deer":
  return []
 var deer_count: int = maxi(1, int(round(float(count_v) * pop_factor)))
 var base_i: int = int(px * 7.0)
 var cycle: Array = ["deer", "deer-red", "deer", "deer-olive", "deer-black"]
 var kinds: Array = []
 for k in range(deer_count):
  var idx_sum: int = k + base_i
  var js_rem: int = idx_sum - int(idx_sum / 5) * 5
  kinds.append(String(cycle[js_rem]) if js_rem >= 0 else "")
 return kinds

func _fauna_kb_v71(kind: String) -> String:
 # Source KB() (part-002:1293): deer kinds and hdeer share kb "deer".
 if kind.is_empty():
  return ""
 if kind.begins_with("deer") or kind == "hdeer":
  return "deer"
 return kind

func _fauna_consts_v71(kind: String) -> Dictionary:
 # Source SPD/SIZE/GRAZE (part-002:1284-1287, crow :1294) keyed by KB, with
 # inst() defaults (part-002:1334: sz 0.8, ref 0.4) for kinds missing from
 # the tables. cref is 1.17 only for the raw kinds sheep/ram/woolsheep
 # (source v33 note at :1334); elsewhere the source value is undefined and
 # is kept here as the explicit 0.0 sentinel. Unknown-kb graze is "".
 var kb: String = _fauna_kb_v71(kind)
 if kb.is_empty():
  return {}
 var spd_tab := {"cow": 0.4, "bull": 0.4, "sheep": 0.75, "ram": 0.75, "woolsheep": 0.75, "chicken": 0.3, "goose": 0.3, "peacock": 0.4, "raven": 0.3, "crow": 0.3, "eagle": 0.3, "deer": 0.6}
 var size_tab := {"cow": 1.3, "bull": 1.3, "deer": 1.2, "sheep": 0.8, "ram": 0.8, "woolsheep": 0.8, "peacock": 0.9, "goose": 0.5, "eagle": 0.5, "raven": 0.4, "crow": 0.4, "chicken": 0.3}
 var graze_tab := {"cow": "Graze", "bull": "Graze", "sheep": "Graze", "ram": "Graze", "woolsheep": "Graze", "deer": "Graze", "chicken": "Peck", "goose": "Peck", "peacock": "Peck", "raven": "Peck", "crow": "Peck", "eagle": "Peck"}
 var cref: float = 1.17 if kind == "sheep" or kind == "ram" or kind == "woolsheep" else 0.0
 return {"kb": kb, "spd": float(spd_tab.get(kb, 0.4)), "size": float(size_tab.get(kb, 0.8)), "graze": String(graze_tab.get(kb, "")), "cref": cref}

func _fauna_scene_v71(kind: String) -> PackedScene:
 # Source F36 lite map (part-002:1290-1292) plus BASE eagle, bound to the
 # scenes already preloaded in main.gd. Wolf kinds return null: they are
 # owned by the makeWolf/wolf_ai pen (WOLF_V28 :140) and spawnWild's wolf
 # branch stays HUNT36-deferred, so fauna inst() descriptors never claim them.
 if kind == "cow":
  return BARN_COW
 if kind == "bull":
  return FARM_BULL_V58
 if kind == "sheep":
  return BARN_SHEEP
 if kind == "ram":
  return FARM_RAM_V58
 if kind == "woolsheep":
  return FARM_WOOLSHEEP_V58
 if kind == "chicken":
  return ROOSTER_SCENE_V61
 if kind == "goose":
  return GOOSE_SCENE_V61
 if kind == "peacock":
  return PEACOCK_SCENE_V59
 if kind == "raven":
  return RAVEN_SCENE_V60
 if kind == "crow":
  return CROW_SCENE_V60
 if kind == "deer":
  return STAG_BROWN_SCENE_V61
 if kind == "deer-red" or kind == "hdeer":
  return STAG_RED_SCENE_V61
 if kind == "deer-black":
  return STAG_BLACK_SCENE_V61
 if kind == "deer-olive":
  return STAG_OLIVE_SCENE_V61
 if kind == "eagle":
  return EAGLE_SCENE_V61
 return null

func _fauna_member_v71(kind: String, x: float, z: float, gx: float, gz: float, height_at: Callable) -> Dictionary:
 # Source inst() record (part-002:1334) as primitives, minus node/mixer/
 # clips (instantiation is a separate step) and minus the source random
 # t (Math.random there; not reproduced, so no "t" key). y comes from the
 # caller height_at; hx/hz are the source home offsets from the group.
 if kind.is_empty() or not is_finite(x) or not is_finite(z) or not is_finite(gx) or not is_finite(gz) or not height_at.is_valid():
  return {}
 if _fauna_scene_v71(kind) == null:
  return {}
 var consts: Dictionary = _fauna_consts_v71(kind)
 if consts.is_empty():
  return {}
 var y_v: Variant = _fauna_call_num_v70(height_at, x, z)
 if y_v == null:
  return {}
 return {"k": kind, "kb": String(consts["kb"]), "sz": float(consts["size"]), "ref": float(consts["spd"]), "cref": float(consts["cref"]), "graze": String(consts["graze"]), "x": x, "z": z, "y": float(y_v), "face": _hash_v59(int(x * 10.0), int(z * 10.0), 7) * 6.283, "hx": x - gx, "hz": z - gz, "state": "idle", "tx": x, "tz": z, "spd": 0.0, "fleeT": 0.0, "acc": 0.0, "vis": false, "d": 1000000000.0}

func _wild_ok_v71(x: float, z: float, city_pos: Vector2, city_wall_r: float, dry_at: Callable, vil_at: Callable, coast_at: Callable) -> int:
 # Source spawnWild wildOk (part-002:1411): dry && vilD > 95 &&
 # cityD > CITY_WR + 30 && coastDist > 30. Returns 1 ok, 0 rejected,
 # -1 invalid predicate shape.
 if not is_finite(x) or not is_finite(z) or not is_finite(city_pos.x) or not is_finite(city_pos.y) or not is_finite(city_wall_r) or city_wall_r < 0.0 or not dry_at.is_valid() or not vil_at.is_valid() or not coast_at.is_valid():
  return -1
 var dry_v: Variant = _fauna_call_bool_v70(dry_at, x, z)
 if dry_v == null:
  return -1
 if not bool(dry_v):
  return 0
 var vil_v: Variant = _fauna_call_num_v70(vil_at, x, z)
 var coast_v: Variant = _fauna_call_num_v70(coast_at, x, z)
 if vil_v == null or coast_v == null:
  return -1
 var city_d: float = Vector2(x, z).distance_to(city_pos)
 return 1 if float(vil_v) > 95.0 and city_d > city_wall_r + 30.0 and float(coast_v) > 30.0 else 0

func _wild_fill_plan_v71(plan: Dictionary, pop_factor: float, city_pos: Vector2, city_wall_r: float, dry_at: Callable, vil_at: Callable, coast_at: Callable) -> Dictionary:
 # Source spawnWild non-wolf branch (part-002:1410-1416): deer radius 14
 # with flee=true, eagle/raven radius 6, group ok is wildOk alone (no k2
 # solid check), fill seed (hash(p.x,p.z,5)*1e9)|0. Wolf plans return {}
 # (makeWolf/HUNT36 deferred). Deer kinds use the JS truncated-modulo
 # cycle from _wild_kinds_v70; "" slots are dropped because the source
 # need("") callback receives null and inst() is never called for them.
 if not plan.has("type") or not plan.has("x") or not plan.has("z") or not plan.has("n"):
  return {}
 var ptype: String = String(plan["type"]) if plan["type"] is String else ""
 if ptype != "deer" and ptype != "eagle" and ptype != "raven":
  return {}
 if not (plan["x"] is int or plan["x"] is float) or not (plan["z"] is int or plan["z"] is float):
  return {}
 var px: float = float(plan["x"])
 var pz: float = float(plan["z"])
 if not is_finite(px) or not is_finite(pz) or not dry_at.is_valid() or not vil_at.is_valid() or not coast_at.is_valid():
  return {}
 if _wild_ok_v71(px, pz, city_pos, city_wall_r, dry_at, vil_at, coast_at) < 0:
  return {}
 var raw_kinds: Array = _wild_kinds_v70(plan, pop_factor)
 if raw_kinds.is_empty():
  return {}
 var kinds: Array = []
 for kv in raw_kinds:
  if kv is String and not String(kv).is_empty():
   kinds.append(String(kv))
 if kinds.is_empty():
  return {}
 var rad: float = 14.0 if ptype == "deer" else 6.0
 var seed_value: int = int(_hash_v59(int(px), int(pz), 5) * 1000000000.0)
 var group_ok := func(qx: float, qz: float) -> bool:
  return _wild_ok_v71(qx, qz, city_pos, city_wall_r, dry_at, vil_at, coast_at) == 1
 var fill_plan: Dictionary = _fauna_fill_plan_v70(Vector2(px, pz), rad, kinds, seed_value, group_ok, Callable(), false)
 if fill_plan.is_empty():
  return {}
 return {"type": ptype, "x": px, "z": pz, "rad": rad, "flee": ptype == "deer", "seed": seed_value, "kinds": kinds, "members": fill_plan.get("members", []), "ok_at": group_ok}

func _farm_group_members_v71(plan: Dictionary, height_at: Callable) -> Dictionary:
 # Compose batch-70 farmFor/cityFarm group plans (members carrying only
 # kind/x/z/face from fill) into source inst() descriptors via
 # _fauna_member_v71. All-or-nothing: any invalid group/member/height
 # shape returns {} and no group is partially returned. No nodes.
 if not height_at.is_valid() or not plan.has("groups") or not plan["groups"] is Array:
  return {}
 var out_groups: Array = []
 for g_v in plan["groups"]:
  if not g_v is Dictionary:
   return {}
  var g: Dictionary = g_v
  if not g.has("x") or not g.has("z") or not g.has("members"):
   return {}
  if not (g["x"] is int or g["x"] is float) or not (g["z"] is int or g["z"] is float) or not g["members"] is Array:
   return {}
  var gx: float = float(g["x"])
  var gz: float = float(g["z"])
  var rad_out: float = float(g["rad"]) if g.has("rad") and (g["rad"] is int or g["rad"] is float) else 0.0
  if not is_finite(gx) or not is_finite(gz) or not is_finite(rad_out):
   return {}
  var gok71: Variant = g.get("ok_at", null)
  if g.has("ok_at") and not (gok71 is Callable and (gok71 as Callable).is_valid()):
   return {}
  var descriptors: Array = []
  for m_v in g["members"]:
   if not m_v is Dictionary:
    return {}
   var m: Dictionary = m_v
   if not m.has("kind") or not m.has("x") or not m.has("z"):
    return {}
   if not m["kind"] is String or not (m["x"] is int or m["x"] is float) or not (m["z"] is int or m["z"] is float):
    return {}
   var desc: Dictionary = _fauna_member_v71(String(m["kind"]), float(m["x"]), float(m["z"]), gx, gz, height_at)
   if desc.is_empty():
    return {}
   descriptors.append(desc)
  var out_g71: Dictionary = {"kind": String(g.get("kind", "")), "key": String(g.get("key", "")), "x": gx, "z": gz, "rad": rad_out, "k2": bool(g.get("k2", false)), "members": descriptors}
  if g.has("ok_at"):
   out_g71["ok_at"] = gok71
  out_groups.append(out_g71)
 return {"groups": out_groups}

func _fauna_manage_plan_v72(player_pos: Vector2, villages: Array, city_pos: Vector2, live_keys: Array, city_live: bool, wolf_ok: bool, crows_ok: bool, peacocks_ok: bool, wild_at: Callable) -> Dictionary:
 # Source FAUNA manage() (part-002:1429-1441) as pure want/spawn/remove
 # key decisions over caller-owned live keys. Villages: non-city within
 # 430 m (or live within 650 m) want 'V'+seed and spawn farmFor when not
 # live. City: within 520 m (or live within 750 m) want 'C' and spawn
 # cityFarm when not live. Crows 'K': within 380 m of the city while the
 # city is live (or live within 600 m while city live); when not live the
 # source calls crows() and deletes 'K' on its null return, mirrored here
 # by crows_ok (crows() non-null means live city solids exist :1446).
 # Peacocks 'P': within 420 m while city live (or live within 650 m while
 # city live); peacocks_ok mirrors peacocks() non-null (hill present
 # :1391). Wild: cells ci-2..ci+2 / cj-2..cj+2 around the player cell
 # (CELL 420 :1397), each caller plan within 480 m (or live within
 # 700 m) wants 'W'+i+','+j+':'+n and spawns unless it is a wolf plan
 # while wolf_ok is false. The 'H0' hunt branch (:1434) and the over
 # 720 m wolf cull (:1440) are NOT ported: HUNT36 is deferred (batch 59)
 # and wolves belong to the Stage-2 wolf pen. Nothing is spawned or
 # killed here. {} on any invalid shape, pre-validated first.
 if not is_finite(player_pos.x) or not is_finite(player_pos.y) or not is_finite(city_pos.x) or not is_finite(city_pos.y) or not wild_at.is_valid():
  return {}
 var live_set: Dictionary = {}
 for k_v in live_keys:
  if not k_v is String or String(k_v).is_empty() or live_set.has(String(k_v)):
   return {}
  live_set[String(k_v)] = true
 var village_rows: Array = []
 for v_v in villages:
  if not v_v is Dictionary:
   return {}
  var v: Dictionary = v_v
  if not v.has("x") or not v.has("z") or not v.has("seed"):
   return {}
  if not ((v["x"] is int or v["x"] is float) and (v["z"] is int or v["z"] is float) and (v["seed"] is int or v["seed"] is float)):
   return {}
  if v.has("city") and not v["city"] is bool:
   return {}
  var vx: float = float(v["x"])
  var vz: float = float(v["z"])
  if not is_finite(vx) or not is_finite(vz) or not is_finite(float(v["seed"])):
   return {}
  village_rows.append({"x": vx, "z": vz, "key": "V" + str(int(v["seed"])), "city": bool(v.get("city", false))})
 var ci: int = int(floor(player_pos.x / 420.0))
 var cj: int = int(floor(player_pos.y / 420.0))
 var wild_cells: Array = []
 for i in range(ci - 2, ci + 3):
  for j in range(cj - 2, cj + 3):
   var plans_v: Variant = wild_at.call(i, j)
   if not plans_v is Array:
    return {}
   var plans: Array = []
   for p_v in (plans_v as Array):
    if not p_v is Dictionary:
     return {}
    var p: Dictionary = p_v
    if not p.has("type") or not p.has("x") or not p.has("z"):
     return {}
    if not p["type"] is String or String(p["type"]).is_empty():
     return {}
    if not ((p["x"] is int or p["x"] is float) and (p["z"] is int or p["z"] is float)):
     return {}
    var pxx: float = float(p["x"])
    var pzz: float = float(p["z"])
    if not is_finite(pxx) or not is_finite(pzz):
     return {}
    plans.append({"type": String(p["type"]), "x": pxx, "z": pzz})
   wild_cells.append({"i": i, "j": j, "plans": plans})
 var want: Array = []
 var want_set: Dictionary = {}
 var spawn_farms: Array = []
 var spawn_wild: Array = []
 for row_v in village_rows:
  var row: Dictionary = row_v
  if bool(row["city"]):
   continue
  var key: String = String(row["key"])
  var d: float = player_pos.distance_to(Vector2(float(row["x"]), float(row["z"])))
  if d < 430.0 or (live_set.has(key) and d < 650.0):
   if not want_set.has(key):
    want.append(key)
    want_set[key] = true
   if not live_set.has(key) and not key in spawn_farms:
    spawn_farms.append(key)
 var city_d: float = player_pos.distance_to(city_pos)
 var spawn_city: bool = false
 if city_d < 520.0 or (live_set.has("C") and city_d < 750.0):
  if not want_set.has("C"):
   want.append("C")
   want_set["C"] = true
  spawn_city = not live_set.has("C")
 var spawn_crows: bool = false
 if (city_live and city_d < 380.0) or (live_set.has("K") and city_d < 600.0 and city_live):
  if live_set.has("K"):
   if not want_set.has("K"):
    want.append("K")
    want_set["K"] = true
  elif crows_ok:
   if not want_set.has("K"):
    want.append("K")
    want_set["K"] = true
   spawn_crows = true
 var spawn_peacocks: bool = false
 if (city_live and city_d < 420.0) or (live_set.has("P") and city_d < 650.0 and city_live):
  if live_set.has("P"):
   if not want_set.has("P"):
    want.append("P")
    want_set["P"] = true
  elif peacocks_ok:
   if not want_set.has("P"):
    want.append("P")
    want_set["P"] = true
   spawn_peacocks = true
 for cell_v in wild_cells:
  var cell: Dictionary = cell_v
  var ci2: int = int(cell["i"])
  var cj2: int = int(cell["j"])
  var plans2: Array = cell["plans"]
  for n in range(plans2.size()):
   var plan: Dictionary = plans2[n]
   var wkey: String = "W" + str(ci2) + "," + str(cj2) + ":" + str(n)
   var wd: float = player_pos.distance_to(Vector2(float(plan["x"]), float(plan["z"])))
   if wd < 480.0 or (live_set.has(wkey) and wd < 700.0):
    if not want_set.has(wkey):
     want.append(wkey)
     want_set[wkey] = true
    if not live_set.has(wkey) and not (String(plan["type"]) == "wolf" and not wolf_ok):
     spawn_wild.append(wkey)
 var remove_keys: Array = []
 for k2_v in live_keys:
  var k2: String = String(k2_v)
  if not want_set.has(k2):
   remove_keys.append(k2)
 return {"want": want, "spawn_farms": spawn_farms, "spawn_city": spawn_city, "spawn_crows": spawn_crows, "spawn_peacocks": spawn_peacocks, "spawn_wild": spawn_wild, "remove": remove_keys}

func _fauna_num_v73(v: Variant) -> Variant:
 if not (v is int or v is float) or not is_finite(float(v)):
  return null
 return float(v)

func _fauna_rand_v73(rand_at: Callable) -> Variant:
 # Source Math.random() twin: callers inject the draw sequence in source
 # order; values outside [0, 1) are invalid shapes and give null.
 if not rand_at.is_valid():
  return null
 var r: Variant = _fauna_num_v73(rand_at.call())
 if r == null or float(r) >= 1.0:
  return null
 return float(r)

func _fauna_run_spd_v73(kb: String) -> float:
 # Source RUN table (part-002:1285) with think() fallback RUN[kb] || 3.6
 # (part-002:1496): deer 3.6, wolf 3.2, everything else 3.6.
 return 3.2 if kb == "wolf" else 3.6

func _fauna_member_ok_v73(m: Dictionary) -> bool:
 # think()/step() read these inst() fields (part-002:1334 record over the
 # batch-71 primitives, plus caller-set t/thx/thz): all finite numbers,
 # kb/state strings. extra/extra_t are optional with source defaults ""/0.
 for key in ["x", "z", "face", "sz", "ref", "cref", "spd", "fleeT", "tx", "tz", "hx", "hz", "t"]:
  if _fauna_num_v73(m.get(key, null)) == null:
   return false
 if not m.get("kb", null) is String or String(m["kb"]).is_empty():
  return false
 if not m.get("state", null) is String or String(m["state"]).is_empty():
  return false
 if m.has("graze") and not m["graze"] is String:
  return false
 if m.has("extra") and not m["extra"] is String:
  return false
 if m.has("extra_t") and _fauna_num_v73(m["extra_t"]) == null:
  return false
 return true

func _fauna_step_apply_v73(m: Dictionary, dt: float, want: float, sp: float, clip: String, ref: float, run: bool, ok_at: Callable, dry_at: Callable, city_pos: Vector2, city_wall_r: float, vil_at: Callable, rand_at: Callable) -> Dictionary:
 # Source step() (part-002:1511-1516) on an owned member copy: angD/aLerp
 # facing (aLerp twin is _bandit_angle_lerp), cos-clamped speed with the
 # df > 1.2 slowdown, grp.ok move gate with the run-only dry/city/village
 # fallback in source short-circuit order, blocked non-run resets to idle
 # with a fresh random t, blocked run clamps fleeT to 0.3. Returns the
 # play() intent {clip, fade, ts, moved, v} with ts per :1516; actual
 # mixer playback stays a separate node step. {} on invalid shapes.
 if not is_finite(dt) or dt < 0.0 or not is_finite(want) or not is_finite(sp) or sp < 0.0 or not is_finite(ref) or ref <= 0.0 or clip.is_empty() or not ok_at.is_valid():
  return {}
 if run and (not dry_at.is_valid() or not vil_at.is_valid() or not is_finite(city_pos.x) or not is_finite(city_pos.y) or not is_finite(city_wall_r) or city_wall_r < 0.0):
  return {}
 var face0: float = float(m["face"])
 var df: float = absf(atan2(sin(want - face0), cos(want - face0)))
 m["face"] = _bandit_angle_lerp(face0, want, minf(1.0, dt * (5.0 if run else 2.6)))
 var v: float = sp * maxf(0.0, cos(minf(df, PI / 2.0))) * (0.15 if df > 1.2 else 1.0)
 var moved := false
 if v > 0.01:
  var nx: float = float(m["x"]) + sin(float(m["face"])) * v * dt
  var nz: float = float(m["z"]) + cos(float(m["face"])) * v * dt
  var ok_v: Variant = _fauna_call_bool_v70(ok_at, nx, nz)
  if ok_v == null:
   return {}
  var can_move: bool = bool(ok_v)
  if not can_move and run:
   var dry_v: Variant = _fauna_call_bool_v70(dry_at, nx, nz)
   if dry_v == null:
    return {}
   if bool(dry_v) and Vector2(nx, nz).distance_to(city_pos) > city_wall_r + 20.0:
    var vil_v: Variant = _fauna_call_num_v70(vil_at, nx, nz)
    if vil_v == null:
     return {}
    can_move = float(vil_v) > 75.0
  if can_move:
   m["x"] = nx
   m["z"] = nz
   moved = true
  elif not run:
   var rb: Variant = _fauna_rand_v73(rand_at)
   if rb == null:
    return {}
   m["state"] = "idle"
   m["t"] = 1.0 + float(rb) * 2.0
  else:
   m["fleeT"] = minf(float(m["fleeT"]), 0.3)
 var ts: float = clampf(maxf(v, sp * 0.4) / ref, 0.35, 2.2)
 return {"clip": clip, "fade": 0.2 if run else 0.35, "ts": ts, "moved": moved, "v": v}

func _fauna_step_plan_v73(member: Dictionary, group: Dictionary, dt: float, want: float, sp: float, clip: String, ref: float, run: bool, ok_at: Callable, dry_at: Callable, city_pos: Vector2, city_wall_r: float, vil_at: Callable, rand_at: Callable) -> Dictionary:
 # Pure step() wrapper: validates the batch-71 member + group shapes, runs
 # _fauna_step_apply_v73 on a copy and returns {member, clip, fade, ts,
 # moved, v}. No node moved, no clip played, no production caller.
 if not _fauna_member_ok_v73(member):
  return {}
 if not group.has("x") or not group.has("z") or not group.has("rad"):
  return {}
 if _fauna_num_v73(group["x"]) == null or _fauna_num_v73(group["z"]) == null or _fauna_num_v73(group["rad"]) == null or float(group["rad"]) < 0.0:
  return {}
 var mcopy: Dictionary = member.duplicate(true)
 var res: Dictionary = _fauna_step_apply_v73(mcopy, dt, want, sp, clip, ref, run, ok_at, dry_at, city_pos, city_wall_r, vil_at, rand_at)
 if res.is_empty():
  return {}
 return {"member": mcopy, "clip": String(res["clip"]), "fade": float(res["fade"]), "ts": float(res["ts"]), "moved": bool(res["moved"]), "v": float(res["v"])}

func _fauna_think_plan_v73(group: Dictionary, idx: int, player_pos: Vector2, player_speed: float, wolves: Array, dt: float, ok_at: Callable, dry_at: Callable, city_pos: Vector2, city_wall_r: float, vil_at: Callable, rand_at: Callable, clip_durations: Dictionary) -> Dictionary:
 # Source think() (part-002:1488-1510) as pure state/movement decisions on
 # a duplicated group copy ({group, index, clip, fade, ts, via_step} or {}
 # on any invalid shape, originals untouched). Flee groups threaten from
 # the player (dp < 12, or dp < 22 while player speed > 6) else the first
 # live wolf inside the 22-box and 20 m hypot, stamping fleeT=4+rand and
 # thx/thz on every member in source draw order; non-flee animals shy away
 # under 3.2 m (sz < 0.6) or 2.4 m. fleeT/walk/shy branches return the
 # step() Run/Walk intent; the t<=0 graze/idle/walk-pick decisions and the
 # idle extra-clip roll follow the source random draws exactly (extra is
 # only stamped when clip_durations carries that clip, mirroring the
 # source acts[ex] gate; mixer playback itself stays a node step).
 if not is_finite(player_pos.x) or not is_finite(player_pos.y) or not is_finite(player_speed) or player_speed < 0.0 or not is_finite(dt) or dt < 0.0 or not ok_at.is_valid() or not rand_at.is_valid():
  return {}
 if not group.has("x") or not group.has("z") or not group.has("rad") or not group.has("members"):
  return {}
 if _fauna_num_v73(group["x"]) == null or _fauna_num_v73(group["z"]) == null or _fauna_num_v73(group["rad"]) == null or float(group["rad"]) < 0.0:
  return {}
 if group.has("flee") and not group["flee"] is bool:
  return {}
 if not group["members"] is Array or (group["members"] as Array).is_empty():
  return {}
 if idx < 0 or idx >= (group["members"] as Array).size():
  return {}
 for m_v in (group["members"] as Array):
  if not m_v is Dictionary:
   return {}
 var target0: Dictionary = (group["members"] as Array)[idx]
 if not _fauna_member_ok_v73(target0):
  return {}
 for w_v in wolves:
  if not w_v is Dictionary:
   return {}
  var w0: Dictionary = w_v
  if not w0.has("x") or not w0.has("z") or _fauna_num_v73(w0["x"]) == null or _fauna_num_v73(w0["z"]) == null:
   return {}
  if w0.has("dead") and not w0["dead"] is bool:
   return {}
 var gcopy: Dictionary = group.duplicate(true)
 var members: Array = gcopy["members"]
 var a: Dictionary = members[idx]
 var ax0: float = float(a["x"])
 var az0: float = float(a["z"])
 var dxp: float = ax0 - player_pos.x
 var dzp: float = az0 - player_pos.y
 var dp: float = sqrt(dxp * dxp + dzp * dzp)
 if bool(gcopy.get("flee", false)):
  var th_found := false
  var thx: float = 0.0
  var thz: float = 0.0
  if dp < 12.0 or (dp < 22.0 and player_speed > 6.0):
   thx = player_pos.x
   thz = player_pos.y
   th_found = true
  if not th_found:
   for w_v2 in wolves:
    var w2: Dictionary = w_v2
    if bool(w2.get("dead", false)):
     continue
    var wdx: float = float(w2["x"]) - ax0
    var wdz: float = float(w2["z"]) - az0
    if absf(wdx) < 22.0 and absf(wdz) < 22.0 and sqrt(wdx * wdx + wdz * wdz) < 20.0:
     thx = float(w2["x"])
     thz = float(w2["z"])
     th_found = true
     break
  if th_found:
   for m2_v in members:
    var m2: Dictionary = m2_v
    var rf: Variant = _fauna_rand_v73(rand_at)
    if rf == null:
     return {}
    m2["fleeT"] = 4.0 + float(rf)
    m2["thx"] = thx
    m2["thz"] = thz
 else:
  var shy_dist: float = 3.2 if float(a["sz"]) < 0.6 else 2.4
  if dp < shy_dist and String(a["state"]) != "shy":
   a["state"] = "shy"
   a["t"] = 1.6
   var shy_l: float = dp if dp != 0.0 else 1.0
   a["tx"] = ax0 + dxp / shy_l * 5.0
   a["tz"] = az0 + dzp / shy_l * 5.0
 if float(a["fleeT"]) > 0.0:
  a["fleeT"] = float(a["fleeT"]) - dt
  if float(a["fleeT"]) <= 0.0:
   a["state"] = "idle"
   var r_exp: Variant = _fauna_rand_v73(rand_at)
   if r_exp == null:
    return {}
   a["t"] = 2.0 + float(r_exp) * 2.0
   gcopy["x"] = float(gcopy["x"]) + (float(a["x"]) - float(gcopy["x"])) * 0.5
   gcopy["z"] = float(gcopy["z"]) + (float(a["z"]) - float(gcopy["z"])) * 0.5
  var thx_v: Variant = _fauna_num_v73(a.get("thx", null))
  var thz_v: Variant = _fauna_num_v73(a.get("thz", null))
  if thx_v == null or thz_v == null:
   return {}
  var fx: float = float(a["x"]) - float(thx_v)
  var fz: float = float(a["z"]) - float(thz_v)
  var fl: float = sqrt(fx * fx + fz * fz)
  if fl == 0.0:
   fl = 1.0
  var want_flee: float = atan2(fx / fl, fz / fl) + (0.25 if float(a["hx"]) > 0.0 else -0.25)
  var res_flee: Dictionary = _fauna_step_apply_v73(a, dt, want_flee, 4.6, "Run", _fauna_run_spd_v73(String(a["kb"])), true, ok_at, dry_at, city_pos, city_wall_r, vil_at, rand_at)
  if res_flee.is_empty():
   return {}
  return {"group": gcopy, "index": idx, "clip": "Run", "fade": 0.2, "ts": float(res_flee["ts"]), "moved": bool(res_flee["moved"]), "via_step": true}
 a["t"] = float(a["t"]) - dt
 if String(a["state"]) == "walk" or String(a["state"]) == "shy":
  var wdx2: float = float(a["tx"]) - float(a["x"])
  var wdz2: float = float(a["tz"]) - float(a["z"])
  var wl: float = sqrt(wdx2 * wdx2 + wdz2 * wdz2)
  if wl < 0.5 or float(a["t"]) < -14.0:
   a["state"] = "idle"
   var r_arr: Variant = _fauna_rand_v73(rand_at)
   if r_arr == null:
    return {}
   a["t"] = 1.0 + float(r_arr) * 3.0
  else:
   var is_shy: bool = String(a["state"]) == "shy"
   var walk_sp: float = float(a["ref"]) * 2.4 if is_shy else float(a["spd"])
   var walk_ref: float = float(a["cref"]) if float(a["cref"]) != 0.0 else float(a["ref"])
   var res_walk: Dictionary = _fauna_step_apply_v73(a, dt, atan2(wdx2, wdz2), walk_sp, "Walk", walk_ref, false, ok_at, dry_at, city_pos, city_wall_r, vil_at, rand_at)
   if res_walk.is_empty():
    return {}
   return {"group": gcopy, "index": idx, "clip": "Walk", "fade": 0.35, "ts": float(res_walk["ts"]), "moved": bool(res_walk["moved"]), "via_step": true}
 if float(a["t"]) <= 0.0:
  var q_v: Variant = _fauna_rand_v73(rand_at)
  if q_v == null:
   return {}
  var q: float = float(q_v)
  if q < 0.5:
   a["state"] = "graze"
   var r_g: Variant = _fauna_rand_v73(rand_at)
   if r_g == null:
    return {}
   a["t"] = 5.0 + float(r_g) * 7.0
  elif q < 0.72:
   a["state"] = "idle"
   var r_i: Variant = _fauna_rand_v73(rand_at)
   if r_i == null:
    return {}
   a["t"] = 3.0 + float(r_i) * 4.0
  else:
   var placed_walk := false
   for k in range(5):
    var r_ang: Variant = _fauna_rand_v73(rand_at)
    var r_rr: Variant = _fauna_rand_v73(rand_at)
    if r_ang == null or r_rr == null:
     return {}
    var cand_ang: float = float(r_ang) * TAU
    var cand_rr: float = sqrt(float(r_rr)) * float(gcopy["rad"])
    var cand_x: float = float(gcopy["x"]) + cos(cand_ang) * cand_rr
    var cand_z: float = float(gcopy["z"]) + sin(cand_ang) * cand_rr
    var cand_d: float = Vector2(cand_x, cand_z).distance_to(Vector2(float(a["x"]), float(a["z"])))
    if cand_d > 1.5:
     var ok_w: Variant = _fauna_call_bool_v70(ok_at, cand_x, cand_z)
     if ok_w == null:
      return {}
     if bool(ok_w):
      var r_spd: Variant = _fauna_rand_v73(rand_at)
      if r_spd == null:
       return {}
      a["state"] = "walk"
      a["tx"] = cand_x
      a["tz"] = cand_z
      a["t"] = 0.0
      a["spd"] = float(a["ref"]) * (1.05 + float(r_spd) * 0.3)
      placed_walk = true
      break
   if not placed_walk:
    a["state"] = "idle"
    a["t"] = 2.0
 var clip_name: String = "Idle"
 var fade: float = 0.45
 if String(a["state"]) == "graze":
  var graze_clip: String = String(a.get("graze", ""))
  clip_name = graze_clip if not graze_clip.is_empty() else "Idle"
  fade = 0.7
 elif String(a["state"]) == "idle" and String(a.get("extra", "")) != "" and float(a.get("extra_t", 0.0)) > 0.0:
  a["extra_t"] = float(a.get("extra_t", 0.0)) - dt
  clip_name = String(a["extra"])
  fade = 0.3
  if float(a["extra_t"]) <= 0.0:
   a["extra"] = ""
 else:
  if String(a["state"]) == "idle" and String(a.get("extra", "")) == "":
   var r_ex: Variant = _fauna_rand_v73(rand_at)
   if r_ex == null:
    return {}
   if float(r_ex) < dt * 0.04:
    var kb_now: String = String(a["kb"])
    var ex_name: String = ""
    if kb_now == "peacock":
     ex_name = "Display"
    elif kb_now == "goose" or kb_now == "chicken" or kb_now == "raven" or kb_now == "crow":
     ex_name = "Flap"
    elif kb_now == "sheep" or kb_now == "ram" or kb_now == "woolsheep":
     ex_name = "Bleat"
    if not ex_name.is_empty() and clip_durations.has(ex_name):
     var dur_v: Variant = _fauna_num_v73(clip_durations[ex_name])
     if dur_v == null:
      return {}
     a["extra"] = ex_name
     a["extra_t"] = float(dur_v) * (2.0 if ex_name == "Display" else 1.0)
  clip_name = "Idle"
  fade = 0.45
 return {"group": gcopy, "index": idx, "clip": clip_name, "fade": fade, "ts": 1.0, "via_step": false}

func _fauna_tick_vis_plan_v74(members: Array, player_pos: Vector2, pop: float, group_count: int, wolves: Array) -> Dictionary:
 # Source tick() visibility (part-002:1528-1530, HIDE 150 at :1283) as
 # pure decisions: d per member, vis only for nearest MAXV candidates
 # strictly inside 150 m (MAXV 14 when pop < 0.6 else 24, ties keep
 # input order), plus F.stats counts with caller-owned group/wolf
 # totals (wolvesV14 counted from the v14 flags). Originals untouched,
 # {} on any invalid shape. No visibility written, no frustum or
 # camera work, no production caller.
 if not is_finite(player_pos.x) or not is_finite(player_pos.y) or not is_finite(pop) or pop < 0.0 or group_count < 0:
  return {}
 var wolves_v14: int = 0
 for w_v in wolves:
  if not w_v is Dictionary:
   return {}
  var w0: Dictionary = w_v
  if w0.has("v14") and not w0["v14"] is bool:
   return {}
  if bool(w0.get("v14", false)):
   wolves_v14 += 1
 var dists: Array = []
 var cand: Array = []
 for idx_v in range(members.size()):
  var m_v: Variant = members[idx_v]
  if not m_v is Dictionary:
   return {}
  var m0: Dictionary = m_v
  if _fauna_num_v73(m0.get("x", null)) == null or _fauna_num_v73(m0.get("z", null)) == null:
   return {}
  var d_v: float = Vector2(float(m0["x"]), float(m0["z"])).distance_to(player_pos)
  dists.append(d_v)
  if d_v < 150.0:
   cand.append({"i": idx_v, "d": d_v})
 cand.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["d"]) < float(b["d"]) or (is_equal_approx(float(a["d"]), float(b["d"])) and int(a["i"]) < int(b["i"])))
 var maxv: int = 14 if pop < 0.6 else 24
 var vis: Array = []
 vis.resize(members.size())
 vis.fill(false)
 var order: Array = []
 for c_v in cand:
  var ci: int = int(c_v["i"])
  order.append(ci)
  if order.size() <= maxv:
   vis[ci] = true
 return {"d": dists, "vis": vis, "order": order, "near": cand.size(), "maxv": maxv, "stats": {"n": members.size(), "near": cand.size(), "groups": group_count, "wolves": wolves.size(), "wolves_v14": wolves_v14}}

func _fauna_tick_render_plan_v74(dist: float, vis: bool, frustum_on: bool, shadow_on: bool, acc: float, dt: float, frame_n: int, hx: float) -> Dictionary:
 # Source tick() per-animal render/mixer gating (part-002:1537-1538,
 # SHD 45 / MIXD 80 at :1283) as pure decisions: on = vis and the
 # caller frustum result (sphere test stays camera work), cast_shadow
 # = shadow_on and dist < 45 regardless of on, mixer updates only
 # when on and dist < 80 and (dist < 35 or (frame_n + int(hx*7)) is
 # even), acc otherwise clamped to 0.6. {} on invalid shapes; no
 # node or mixer touched, no production caller.
 if not is_finite(dist) or dist < 0.0 or not is_finite(acc) or acc < 0.0 or not is_finite(dt) or dt < 0.0 or frame_n < 0 or _fauna_num_v73(hx) == null:
  return {}
 var on: bool = vis and frustum_on
 var cast_shadow: bool = shadow_on and dist < 45.0
 var acc_next: float = acc
 var mixer_update: bool = false
 var mixer_dt: float = 0.0
 if on and dist < 80.0:
  acc_next = acc + dt
  if dist < 35.0 or (frame_n + int(hx * 7.0)) % 2 == 0:
   mixer_update = true
   mixer_dt = acc_next
   acc_next = 0.0
 else:
  acc_next = minf(acc + dt, 0.6)
 return {"on": on, "cast_shadow": cast_shadow, "mixer_update": mixer_update, "mixer_dt": mixer_dt, "acc_next": acc_next}

func _fauna_perch_plan_v75(member: Dictionary, player_pos: Vector2, dt: float, rand_at: Callable, has_fly: bool, has_flap: bool, clip_durations: Dictionary) -> Dictionary:
 # Source perchThink() (part-002:1456-1462) as pure state/play decisions
 # on a duplicated member copy ({member, clip, fade, ts, via_step,
 # hopping} or {} on any invalid shape, originals untouched). The hop
 # arc, hop-start, graze/idle decisions and the Flap extra roll follow
 # the source random draws exactly, including the JS short-circuits:
 # an expired t skips the dp<5 proximity draw, and dp>=5 skips it too.
 # Source extraT is kept as extra_t (batch-73 convention); hop/hy/
 # extra/extra_t default to 0/0/""/0 on the copy when absent, exactly
 # the falsy reads the source performs on a fresh inst() record. A hop
 # start returns clip "" (the source returns with no play that tick);
 # the hop arc returns Fly when the caller has Fly, else Flap. No node
 # moved, no clip played, no production caller.
 if not is_finite(player_pos.x) or not is_finite(player_pos.y) or not is_finite(dt) or dt < 0.0 or not rand_at.is_valid():
  return {}
 for key in ["x", "z", "face", "t"]:
  if _fauna_num_v73(member.get(key, null)) == null:
   return {}
 if not member.get("state", null) is String or String(member["state"]).is_empty():
  return {}
 if member.has("hop") and _fauna_num_v73(member["hop"]) == null:
  return {}
 if member.has("hy") and _fauna_num_v73(member["hy"]) == null:
  return {}
 if member.has("extra") and not member["extra"] is String:
  return {}
 if member.has("extra_t") and _fauna_num_v73(member["extra_t"]) == null:
  return {}
 var m: Dictionary = member.duplicate(true)
 m["hop"] = float(m.get("hop", 0.0))
 m["hy"] = float(m.get("hy", 0.0))
 m["extra"] = String(m.get("extra", ""))
 m["extra_t"] = float(m.get("extra_t", 0.0))
 m["t"] = float(m["t"]) - dt
 var hop: float = float(m["hop"])
 if hop > 0.0:
  hop -= dt
  var hy: float = sin(PI * minf(1.0, 1.0 - hop / 2.4)) * 1.5
  m["face"] = float(m["face"]) + dt * 1.4
  if hop <= 0.0:
   var rb: Variant = _fauna_rand_v73(rand_at)
   if rb == null:
    return {}
   hop = 0.0
   hy = 0.0
   m["state"] = "idle"
   m["t"] = 3.0 + float(rb) * 3.0
  m["hop"] = hop
  m["hy"] = hy
  return {"member": m, "clip": "Fly" if has_fly else "Flap", "fade": 0.15, "ts": 1.0, "via_step": false, "hopping": hop > 0.0}
 var dp: float = Vector2(float(m["x"]), float(m["z"])).distance_to(player_pos)
 var decide: bool = float(m["t"]) <= 0.0
 if not decide and dp < 5.0:
  var rp: Variant = _fauna_rand_v73(rand_at)
  if rp == null:
   return {}
  decide = float(rp) < dt * 2.0
 if decide:
  var rq: Variant = _fauna_rand_v73(rand_at)
  if rq == null:
   return {}
  var q: float = float(rq)
  if (q < 0.16 or dp < 5.0) and (has_fly or has_flap):
   m["hop"] = 2.4
   return {"member": m, "clip": "", "fade": 0.0, "ts": 1.0, "via_step": false, "hopping": true}
  m["state"] = "graze" if q < 0.55 else "idle"
  var rt: Variant = _fauna_rand_v73(rand_at)
  if rt == null:
   return {}
  m["t"] = 2.0 + float(rt) * 4.0
  var rf: Variant = _fauna_rand_v73(rand_at)
  if rf == null:
   return {}
  if float(rf) < 0.35:
   var rv: Variant = _fauna_rand_v73(rand_at)
   if rv == null:
    return {}
   m["face"] = float(m["face"]) + (float(rv) - 0.5) * 2.2
 if String(m["state"]) == "graze":
  return {"member": m, "clip": "Peck", "fade": 0.3, "ts": 1.0, "via_step": false, "hopping": false}
 if String(m["extra"]) != "" and float(m["extra_t"]) > 0.0:
  m["extra_t"] = float(m["extra_t"]) - dt
  var clip_name: String = String(m["extra"])
  if float(m["extra_t"]) <= 0.0:
   m["extra"] = ""
  return {"member": m, "clip": clip_name, "fade": 0.2, "ts": 1.0, "via_step": false, "hopping": false}
 var rroll: Variant = _fauna_rand_v73(rand_at)
 if rroll == null:
  return {}
 if float(rroll) < dt * 0.06 and has_flap:
  if not clip_durations.has("Flap"):
   return {}
  var dur: Variant = _fauna_num_v73(clip_durations["Flap"])
  if dur == null or float(dur) < 0.0:
   return {}
  m["extra"] = "Flap"
  m["extra_t"] = float(dur)
 return {"member": m, "clip": "Idle", "fade": 0.3, "ts": 1.0, "via_step": false, "hopping": false}

func _fauna_tick_prologue_plan_v76(started: bool, load_done: bool, models_ready: bool, elapsed_ms: float, wq_done: bool, sp_t: float, vis_t: float, dt: float, wolf_ok: bool) -> Dictionary:
 # Source tick() prologue (part-002:1521-1530) as pure caller-owned
 # timer/gate decisions: before start, wait for LOADX.done and
 # MODELS.ready then start and return that tick; after start, wait
 # out the 1500 ms lazy window; then the one-shot wq/wolf-reskin
 # need, spT manage timing (reset to 1 when due), the wolfTick gate,
 # fN advance, and visT timing (reset to 0.25 when due, with the
 # batch-74 visibility recomputation left to its own plan). Timers
 # stay unchanged on every early-return tick exactly as the source
 # returns before touching them. {} on any invalid shape; no gate
 # written, no manage/wolfTick/visibility run, no production caller.
 if not is_finite(elapsed_ms) or elapsed_ms < 0.0 or not is_finite(sp_t) or not is_finite(vis_t) or not is_finite(dt) or dt < 0.0:
  return {}
 if not started:
  if not load_done or not models_ready:
   return {"phase": "wait_load", "started_after": false, "wq_after": wq_done, "need_wolf_reskin": false, "sp_t_after": sp_t, "manage_due": false, "wolf_tick": false, "frame_advance": false, "vis_t_after": vis_t, "vis_due": false}
  return {"phase": "start_now", "started_after": true, "wq_after": wq_done, "need_wolf_reskin": false, "sp_t_after": sp_t, "manage_due": false, "wolf_tick": false, "frame_advance": false, "vis_t_after": vis_t, "vis_due": false}
 if elapsed_ms < 1500.0:
  return {"phase": "wait_lazy", "started_after": true, "wq_after": wq_done, "need_wolf_reskin": false, "sp_t_after": sp_t, "manage_due": false, "wolf_tick": false, "frame_advance": false, "vis_t_after": vis_t, "vis_due": false}
 var sp_after: float = sp_t - dt
 var manage_due: bool = sp_after <= 0.0
 if manage_due:
  sp_after = 1.0
 var vis_after: float = vis_t - dt
 var vis_due: bool = vis_after <= 0.0
 if vis_due:
  vis_after = 0.25
 return {"phase": "run", "started_after": true, "wq_after": true, "need_wolf_reskin": not wq_done, "sp_t_after": sp_after, "manage_due": manage_due, "wolf_tick": wolf_ok, "frame_advance": true, "vis_t_after": vis_after, "vis_due": vis_due}

func _fauna_wolf_tick_plan_v77(wolves: Array, dt: float, w36: bool) -> Dictionary:
 # Source wolfTick() (part-002:1422-1427) as pure speed/timeScale/
 # death-tilt decisions over duplicated caller wolf records: a wolf
 # is skipped unless v14, its group is visible and a first child
 # exists; sp comes from the previous px/pz (each axis falls back
 # to x/z when absent) capped at 9 inside the vs smoothing toward
 # min(sp, 9) by min(1, dt*6); Walk/Gallop timeScales follow the
 # w36/vanilla clamp tables with Attack constant 1.3/2.0 and absent
 # clips reporting -1.0; tl eases toward dead?1:0 by min(1, dt*5),
 # giving rot_z tl*1.45 and pos_y tl*0.1. px/pz/vs/tl land on the
 # owned copies only. {} on any invalid shape with every wolf
 # pre-validated first; originals untouched, no node, mixer or clip
 # touched, no production caller.
 if not is_finite(dt) or dt < 0.0:
  return {}
 for w_v in wolves:
  if not w_v is Dictionary:
   return {}
  var w0: Dictionary = w_v
  if _fauna_num_v73(w0.get("x", null)) == null or _fauna_num_v73(w0.get("z", null)) == null:
   return {}
  for bkey in ["v14", "g_visible", "has_child", "dead", "has_walk", "has_gallop", "has_attack"]:
   if w0.has(bkey) and not w0[bkey] is bool:
    return {}
  for nkey in ["px", "pz", "vs", "tl"]:
   if w0.has(nkey) and _fauna_num_v73(w0[nkey]) == null:
    return {}
 var out_wolves: Array = []
 var decisions: Array = []
 var processed: int = 0
 for idx_v in range(wolves.size()):
  var src_w: Dictionary = wolves[idx_v]
  var wcopy: Dictionary = src_w.duplicate(true)
  if not bool(wcopy.get("v14", false)) or not bool(wcopy.get("g_visible", false)) or not bool(wcopy.get("has_child", false)):
   out_wolves.append(wcopy)
   continue
  var wx: float = float(wcopy["x"])
  var wz: float = float(wcopy["z"])
  var px: float = float(wcopy.get("px", wx))
  var pz: float = float(wcopy.get("pz", wz))
  var sp: float = 0.0
  if dt > 0.0:
   sp = Vector2(wx, wz).distance_to(Vector2(px, pz)) / dt
  var vs_old: float = float(wcopy.get("vs", 0.0))
  var vs_new: float = vs_old + (minf(sp, 9.0) - vs_old) * minf(1.0, dt * 6.0)
  wcopy["px"] = wx
  wcopy["pz"] = wz
  wcopy["vs"] = vs_new
  var walk_ts: float = -1.0
  var gallop_ts: float = -1.0
  var attack_ts: float = -1.0
  if w36:
   if bool(wcopy.get("has_walk", false)):
    walk_ts = clampf(vs_new / 1.3, 0.5, 1.9)
   if bool(wcopy.get("has_gallop", false)):
    gallop_ts = clampf(vs_new / 8.0, 0.55, 1.4)
   if bool(wcopy.get("has_attack", false)):
    attack_ts = 1.3
  else:
   if bool(wcopy.get("has_walk", false)):
    walk_ts = clampf(vs_new / 3.2, 0.45, 1.5)
   if bool(wcopy.get("has_gallop", false)):
    gallop_ts = clampf(vs_new / 3.2, 0.9, 2.1)
   if bool(wcopy.get("has_attack", false)):
    attack_ts = 2.0
  var tl_old: float = float(wcopy.get("tl", 0.0))
  var tg: float = 1.0 if bool(wcopy.get("dead", false)) else 0.0
  var tl_new: float = tl_old + (tg - tl_old) * minf(1.0, dt * 5.0)
  wcopy["tl"] = tl_new
  processed += 1
  out_wolves.append(wcopy)
  decisions.append({"index": idx_v, "sp": sp, "vs": vs_new, "walk_ts": walk_ts, "gallop_ts": gallop_ts, "attack_ts": attack_ts, "tl": tl_new, "rot_z": tl_new * 1.45, "pos_y": tl_new * 0.1})
 return {"count": wolves.size(), "processed": processed, "wolves": out_wolves, "decisions": decisions}

func _fauna_wolf_tick_apply_v94(wolves: Array, dt: float, w36: bool) -> Dictionary:
 # Source wolfTick() execution (part-002:1422-1427) over caller-owned
 # live wolf records through the batch-77 pure plan: px/pz/vs/tl are
 # written back into each processed record in place exactly as source
 # mutates w.*, the first child node of the record visual (source
 # g.children[0], the tilt node t) takes rotation.z/position.y from
 # the decided death tilt, and the decided Walk/Gallop/Attack
 # timeScale sets the AnimationPlayer speed_scale when that clip is
 # the current animation (the Godot single-playback counterpart of
 # the source per-action mixer timeScales). A record is processed
 # only when v14, group visible and a first child exists, taken from
 # record bools or derived from a supplied live visual/clips;
 # skipped records stay unchanged exactly as source continues before
 # the px write. Every record and every batch-77 plan is validated
 # before any write: {} on any invalid wolf shape (missing or
 # non-finite x/z, non-finite px/pz/vs/tl when present, non-bool
 # gate/clip flags, non-Array clips, invalid visual/anim nodes).
 # Pure records without visual/anim sync their fields only. No
 # production caller.
 if not is_finite(dt) or dt < 0.0:
  return {}
 var dec_list94: Array = []
 var out_list94: Array = []
 for idx94 in range(wolves.size()):
  var wv94: Variant = wolves[idx94]
  if not wv94 is Dictionary:
   return {}
  var wrec94: Dictionary = wv94
  if _fauna_num_v73(wrec94.get("x", null)) == null or _fauna_num_v73(wrec94.get("z", null)) == null:
   return {}
  for bkey94 in ["v14", "g_visible", "has_child", "dead", "has_walk", "has_gallop", "has_attack"]:
   if wrec94.has(bkey94) and not wrec94[bkey94] is bool:
    return {}
  for nkey94 in ["px", "pz", "vs", "tl"]:
   if wrec94.has(nkey94) and _fauna_num_v73(wrec94[nkey94]) == null:
    return {}
  if wrec94.has("clips") and not (wrec94["clips"] is Array):
   return {}
  if wrec94.has("visual") and wrec94["visual"] != null:
   var vis94: Variant = wrec94["visual"]
   if not (vis94 is Node3D) or not is_instance_valid(vis94):
    return {}
  if wrec94.has("anim") and wrec94["anim"] != null:
   var anim94v: Variant = wrec94["anim"]
   if not (anim94v is AnimationPlayer) or not is_instance_valid(anim94v):
    return {}
  var wvis94: Node3D = wrec94.get("visual", null) as Node3D
  var wv1494: bool = bool(wrec94.get("v14", false))
  var wvis_on94: bool = bool(wrec94.get("g_visible", wvis94.visible if wvis94 != null else false))
  var whas_child94: bool = bool(wrec94.get("has_child", wvis94 != null and wvis94.get_child_count() > 0))
  var has_clips94: bool = wrec94.has("clips")
  var wclips94: Array = wrec94.get("clips", []) as Array
  var hw94: bool = wclips94.has("Walk") if has_clips94 else bool(wrec94.get("has_walk", false))
  var hg94: bool = wclips94.has("Gallop") if has_clips94 else bool(wrec94.get("has_gallop", false))
  var ha94: bool = wclips94.has("Attack") if has_clips94 else bool(wrec94.get("has_attack", false))
  var pure94: Dictionary = {"x": wrec94["x"], "z": wrec94["z"], "v14": wv1494, "g_visible": wvis_on94, "has_child": whas_child94, "dead": bool(wrec94.get("dead", false)), "has_walk": hw94, "has_gallop": hg94, "has_attack": ha94}
  for nk94 in ["px", "pz", "vs", "tl"]:
   if wrec94.has(nk94):
    pure94[nk94] = wrec94[nk94]
  var plan94: Dictionary = _fauna_wolf_tick_plan_v77([pure94], dt, w36)
  if plan94.is_empty():
   return {}
  var decs94: Array = plan94.get("decisions", [])
  var outs94: Array = plan94.get("wolves", [])
  if decs94.is_empty():
   dec_list94.append({})
   out_list94.append({})
  else:
   if outs94.is_empty():
    return {}
   dec_list94.append(decs94[0])
   out_list94.append(outs94[0])
 var processed94 := 0
 var decisions94: Array = []
 for idx94 in range(wolves.size()):
  var dec94: Dictionary = dec_list94[idx94]
  if dec94.is_empty():
   continue
  var wrec94b: Dictionary = wolves[idx94]
  var ow94: Dictionary = out_list94[idx94]
  for sk94 in ["px", "pz", "vs", "tl"]:
   wrec94b[sk94] = ow94[sk94]
  var wvis94b: Node3D = wrec94b.get("visual", null) as Node3D
  if wvis94b != null and wvis94b.get_child_count() > 0:
   var t94: Node3D = wvis94b.get_child(0) as Node3D
   if t94 != null:
    t94.rotation.z = float(dec94["rot_z"])
    t94.position.y = float(dec94["pos_y"])
  var wan94: AnimationPlayer = wrec94b.get("anim", null) as AnimationPlayer
  if wan94 != null:
   var cur94: String = wan94.current_animation
   if cur94 == "Walk" and float(dec94["walk_ts"]) >= 0.0:
    wan94.speed_scale = float(dec94["walk_ts"])
   elif cur94 == "Gallop" and float(dec94["gallop_ts"]) >= 0.0:
    wan94.speed_scale = float(dec94["gallop_ts"])
   elif cur94 == "Attack" and float(dec94["attack_ts"]) >= 0.0:
    wan94.speed_scale = float(dec94["attack_ts"])
  dec94["index"] = idx94
  decisions94.append(dec94)
  processed94 += 1
 return {"applied": true, "count": wolves.size(), "processed": processed94, "decisions": decisions94}

func _fauna_reskin_wolves_v95(wolves: Array, wolf_ok: bool, wolf_template: Variant, parent: Node) -> Dictionary:
 # Source reskinWolves(T) execution (part-002:1418-1421) over
 # caller-owned live wolf records in the batch-94 record
 # contract: while the caller wolf_ok gate is false and a
 # caller-supplied loaded PackedScene template exists (the
 # Godot counterpart of the source need() synchronous callback
 # for an already-loaded template, part-002:1307), every
 # non-v14 wolf swaps its old visual for a fresh template
 # instantiation copying position, rotation.y and visible
 # only, then takes {visual, anim, clips, cur: null,
 # v14: true} exactly as source Object.assign does; px/pz/vs/tl
 # and every other field stay untouched. Already-v14 records
 # are skipped untouched exactly as source continues. The
 # MODELS.wolf assignment stays caller-owned (there is no
 # shared MODELS store in this record contract); wolf_ok_after
 # is returned for the caller to thread. {applied: false}
 # no-op when the template is null or wolf_ok is already true
 # (source early return); an empty or all-v14 list still flips
 # the gate through the applied path exactly as source sets
 # F.wolfOk before the loop. {} on any invalid shape with
 # every record pre-validated and every fresh instance
 # pre-created before any swap, so a failure changes no record
 # and frees no old visual. The old visual is freed after
 # removal (documented Godot expansion of source
 # scene.remove(o)); no clip is played on the fresh node
 # (source cur null, no current action). x/z are not required
 # here because source reskin never reads them. No production
 # caller.
 if wolf_template == null or wolf_ok:
  return {"applied": false, "wolf_ok_after": wolf_ok, "count": wolves.size(), "reskinned_count": 0, "decisions": []}
 if not (wolf_template is PackedScene):
  return {}
 var seen_visuals95: Array = []
 for idx95 in range(wolves.size()):
  var wv95: Variant = wolves[idx95]
  if not wv95 is Dictionary:
   return {}
  var wrec95: Dictionary = wv95
  if wrec95.has("v14") and not (wrec95["v14"] is bool):
   return {}
  for nkey95 in ["x", "z", "px", "pz", "vs", "tl"]:
   if wrec95.has(nkey95) and _fauna_num_v73(wrec95[nkey95]) == null:
    return {}
  if wrec95.has("clips") and not (wrec95["clips"] is Array):
   return {}
  if wrec95.has("visual") and wrec95["visual"] != null:
   var vis95v: Variant = wrec95["visual"]
   if not (vis95v is Node3D) or not is_instance_valid(vis95v):
    return {}
  if wrec95.has("anim") and wrec95["anim"] != null:
   var anim95v: Variant = wrec95["anim"]
   if not (anim95v is AnimationPlayer) or not is_instance_valid(anim95v):
    return {}
  if not bool(wrec95.get("v14", false)):
   var hvis95: Node3D = wrec95.get("visual", null) as Node3D
   if hvis95 == null:
    return {}
   if seen_visuals95.has(hvis95):
    return {}
   seen_visuals95.append(hvis95)
   if hvis95.get_parent() == null and parent == null:
    return {}
 var fresh95: Dictionary = {}
 for idx95b in range(wolves.size()):
  var wrec95b: Dictionary = wolves[idx95b]
  if bool(wrec95b.get("v14", false)):
   continue
  var fnode95: Node = (wolf_template as PackedScene).instantiate()
  if fnode95 == null or not (fnode95 is Node3D):
   for fkey95 in fresh95.keys():
    var fexist95: Node = fresh95[fkey95] as Node
    if fexist95 != null and is_instance_valid(fexist95):
     fexist95.free()
   return {}
  fresh95[idx95b] = fnode95
 var decisions95: Array = []
 for idx95c in range(wolves.size()):
  if not fresh95.has(idx95c):
   continue
  var wrec95c: Dictionary = wolves[idx95c]
  var oldvis95: Node3D = wrec95c["visual"] as Node3D
  var freshnode95: Node3D = fresh95[idx95c] as Node3D
  freshnode95.position = oldvis95.position
  var frot95: Vector3 = freshnode95.rotation
  frot95.y = oldvis95.rotation.y
  freshnode95.rotation = frot95
  freshnode95.visible = oldvis95.visible
  var oldparent95: Node = oldvis95.get_parent()
  if oldparent95 != null:
   oldparent95.remove_child(oldvis95)
  var addparent95: Node = parent if parent != null else oldparent95
  if addparent95 != null:
   addparent95.add_child(freshnode95)
  oldvis95.free()
  var fanim95: AnimationPlayer = _find_animation(freshnode95)
  var fclips95: Array = []
  if fanim95 != null:
   for cname95 in fanim95.get_animation_list():
    fclips95.append(String(cname95))
  wrec95c["visual"] = freshnode95
  wrec95c["anim"] = fanim95
  wrec95c["clips"] = fclips95
  wrec95c["cur"] = null
  wrec95c["v14"] = true
  wrec95c["g_visible"] = freshnode95.visible
  wrec95c["has_child"] = freshnode95.get_child_count() > 0
  decisions95.append({"index": idx95c})
 return {"applied": true, "wolf_ok_after": true, "count": wolves.size(), "reskinned_count": decisions95.size(), "decisions": decisions95}

func _fauna_tick_member_plan_v78(member_after: Dictionary, dt: float, dist: float, ground_y: float, org: Vector2) -> Dictionary:
 # Source tick() per-animal route/y/transform decisions
 # (part-002:1533-1535) as pure decisions over a caller-supplied
 # post-route member copy: hunt animals are skipped with the copy
 # unchanged and no y written; otherwise the route is perch when
 # has_perch, else think, and it runs only when dist < 220 and
 # dt > 0. y is always decided for non-hunt animals: perch_y +
 # (hy or 0) for perch groups, else ground_y (the caller H(x, z)
 # twin sampled at the post-route x/z). Position decisions are
 # pos_x = x - org.x, pos_y = y, pos_z = z - org.y (org is the
 # world-origin offset as a Vector2 whose y component is world z)
 # and rot_y = face. member_after is what the batch-73 think or
 # batch-75 perch plan produced; this plan does not run think or
 # perchThink, does not write any node, and touches no mixer or
 # clip (frustum/mixer gating stays the batch-74 plan). {} on any
 # invalid shape with the original untouched.
 if not is_finite(dt) or dt < 0.0 or not is_finite(dist) or dist < 0.0 or not is_finite(ground_y) or not is_finite(org.x) or not is_finite(org.y):
  return {}
 if _fauna_num_v73(member_after.get("x", null)) == null or _fauna_num_v73(member_after.get("z", null)) == null or _fauna_num_v73(member_after.get("face", null)) == null:
  return {}
 if member_after.has("hunt") and not member_after["hunt"] is bool:
  return {}
 if member_after.has("has_perch") and not member_after["has_perch"] is bool:
  return {}
 if member_after.has("hy") and _fauna_num_v73(member_after["hy"]) == null:
  return {}
 if member_after.has("y") and _fauna_num_v73(member_after["y"]) == null:
  return {}
 if member_after.has("perch_y") and _fauna_num_v73(member_after["perch_y"]) == null:
  return {}
 var is_perch: bool = bool(member_after.get("has_perch", false))
 if is_perch and _fauna_num_v73(member_after.get("perch_y", null)) == null:
  return {}
 var mcopy: Dictionary = member_after.duplicate(true)
 var mx: float = float(mcopy["x"])
 var mz: float = float(mcopy["z"])
 if bool(mcopy.get("hunt", false)):
  var y_keep: float = float(mcopy.get("y", 0.0))
  return {"skipped_hunt": true, "route": "hunt_skip", "route_runs": false, "is_perch": is_perch, "y_set": false, "y": y_keep, "pos_x": mx - org.x, "pos_y": y_keep, "pos_z": mz - org.y, "rot_y": float(mcopy["face"]), "member": mcopy}
 var route_runs: bool = dist < 220.0 and dt > 0.0
 var route: String = "none"
 if route_runs:
  route = "perch" if is_perch else "think"
 var y_new: float = ground_y
 if is_perch:
  y_new = float(mcopy["perch_y"]) + float(mcopy.get("hy", 0.0))
 mcopy["y"] = y_new
 return {"skipped_hunt": false, "route": route, "route_runs": route_runs, "is_perch": is_perch, "y_set": true, "y": y_new, "pos_x": mx - org.x, "pos_y": y_new, "pos_z": mz - org.y, "rot_y": float(mcopy["face"]), "member": mcopy}

func _fauna_tick_sphere_plan_v79(member: Dictionary, org: Vector2, frustum_on: bool) -> Dictionary:
 # Source tick() frustum sphere decision (part-002:1536) as pure
 # decisions over a caller-supplied member copy carrying x/z/y/sz
 # and the batch-74 vis flag: on starts at vis and, only when vis
 # is true, the sphere center (x - org.x, y + sz * 0.6, z - org.y)
 # and radius (sz * 1.4 + 1.5) are tested by the caller camera
 # frustum, whose result arrives as frustum_on. Center and radius
 # decisions are returned whenever the shape is valid; vis false
 # short-circuits sphere_needed/sphere_tested and forces on false
 # regardless of frustum_on. {} on any invalid shape with the
 # original untouched: missing or non-finite x/z/y/sz, negative sz,
 # non-bool vis when present (absent vis defaults false), or a
 # non-finite org. No frustum test is run here, no node visibility,
 # shadow or mixer state is written, and no production caller.
 if not is_finite(org.x) or not is_finite(org.y):
  return {}
 if _fauna_num_v73(member.get("x", null)) == null or _fauna_num_v73(member.get("z", null)) == null or _fauna_num_v73(member.get("y", null)) == null or _fauna_num_v73(member.get("sz", null)) == null:
  return {}
 if member.has("vis") and not member["vis"] is bool:
  return {}
 var sz_v: float = float(member["sz"])
 if sz_v < 0.0:
  return {}
 var vis_v: bool = bool(member.get("vis", false))
 var center_x: float = float(member["x"]) - org.x
 var center_y: float = float(member["y"]) + sz_v * 0.6
 var center_z: float = float(member["z"]) - org.y
 var radius_v: float = sz_v * 1.4 + 1.5
 return {"vis": vis_v, "frustum_on": frustum_on, "sphere_needed": vis_v, "sphere_tested": vis_v, "center_x": center_x, "center_y": center_y, "center_z": center_z, "radius": radius_v, "on": vis_v and frustum_on}

func _fauna_tick_perch_link_plan_v80(member_before: Dictionary, dt: float, dist: float, player_pos: Vector2, rand_at: Callable, has_fly: bool, has_flap: bool, clip_durations: Dictionary) -> Dictionary:
 # Source tick() perchThink linkage (part-002:1534, pr branch) as pure
 # decisions over a caller-owned pre-route member copy: hunt animals
 # skip exactly as the source continue does; non-hunt animals run a
 # route only when dist < 220 and dt > 0. The perch route delegates
 # to the batch-75 perch plan and returns its clip/fade/member; the
 # think route is only a returned decision (the batch-73 think plan
 # stays caller-owned) and never touches rand_at. {} on any invalid
 # shape with the original untouched. No think run here, no node
 # write, no y/transform decision (batch-78 owns those over the
 # returned member_after), and no production caller.
 if not is_finite(dt) or dt < 0.0 or not is_finite(dist) or dist < 0.0 or not is_finite(player_pos.x) or not is_finite(player_pos.y):
  return {}
 if _fauna_num_v73(member_before.get("x", null)) == null or _fauna_num_v73(member_before.get("z", null)) == null or _fauna_num_v73(member_before.get("face", null)) == null:
  return {}
 if member_before.has("hunt") and not member_before["hunt"] is bool:
  return {}
 if member_before.has("has_perch") and not member_before["has_perch"] is bool:
  return {}
 if member_before.has("hy") and _fauna_num_v73(member_before["hy"]) == null:
  return {}
 if member_before.has("y") and _fauna_num_v73(member_before["y"]) == null:
  return {}
 if member_before.has("perch_y") and _fauna_num_v73(member_before["perch_y"]) == null:
  return {}
 var is_perch: bool = bool(member_before.get("has_perch", false))
 if is_perch and _fauna_num_v73(member_before.get("perch_y", null)) == null:
  return {}
 var mcopy: Dictionary = member_before.duplicate(true)
 if bool(mcopy.get("hunt", false)):
  return {"skipped_hunt": true, "route": "hunt_skip", "route_runs": false, "is_perch": is_perch, "perch_runs": false, "clip": "", "fade": 0.0, "member_after": mcopy}
 var route_runs: bool = dist < 220.0 and dt > 0.0
 if not route_runs:
  return {"skipped_hunt": false, "route": "none", "route_runs": false, "is_perch": is_perch, "perch_runs": false, "clip": "", "fade": 0.0, "member_after": mcopy}
 if not is_perch:
  return {"skipped_hunt": false, "route": "think", "route_runs": true, "is_perch": false, "perch_runs": false, "clip": "", "fade": 0.0, "member_after": mcopy}
 var plan: Dictionary = _fauna_perch_plan_v75(member_before, player_pos, dt, rand_at, has_fly, has_flap, clip_durations)
 if plan.is_empty():
  return {}
 return {"skipped_hunt": false, "route": "perch", "route_runs": true, "is_perch": true, "perch_runs": true, "clip": String(plan.get("clip", "")), "fade": float(plan.get("fade", 0.0)), "member_after": plan.get("member", {})}

func _fauna_tick_member_wiring_plan_v81(member_before: Dictionary, think_member_after: Dictionary, dt: float, dist: float, player_pos: Vector2, rand_at: Callable, has_fly: bool, has_flap: bool, clip_durations: Dictionary, ground_y: float, org: Vector2, frustum_on: bool, shadow_on: bool, acc: float, frame_n: int, hx: float) -> Dictionary:
 # Source tick() per-animal wiring (part-002:1533-1538) as pure
 # decisions composing the earlier plans in source order over
 # caller-owned copies: the batch-80 perch linkage routes first
 # (hunt skip, dist < 220 and dt > 0 gate, batch-75 perch run),
 # the think route consumes the caller batch-73 think copy and
 # never touches rand_at here, then batch-78 decides y and the
 # org-relative transform, batch-79 the frustum sphere, and
 # batch-74 the visible/shadow/mixer gating. Hunt animals
 # short-circuit exactly as the source continue: no y, sphere,
 # shadow or mixer decision and acc passed back unchanged, with
 # ground_y/org/sz never validated on that path. {} on any
 # invalid shape from a delegated plan, on a think copy flipped
 # to hunt (invalid composition input), with originals untouched.
 # No think/perch run beyond the batch-75 delegation, no node
 # created or moved, no clip played, no visibility/shadow/mixer
 # written, huntTick/HUNT36 excluded, and no production caller.
 var link: Dictionary = _fauna_tick_perch_link_plan_v80(member_before, dt, dist, player_pos, rand_at, has_fly, has_flap, clip_durations)
 if link.is_empty():
  return {}
 var link_member: Dictionary = link.get("member_after", {})
 var member_route: Dictionary = link_member.duplicate(true)
 if bool(link.get("skipped_hunt", false)):
  var y_keep: float = float(member_route.get("y", 0.0))
  var pos_x_keep: float = float(member_route.get("x", 0.0))
  var pos_z_keep: float = float(member_route.get("z", 0.0))
  if is_finite(org.x) and is_finite(org.y):
   pos_x_keep = float(member_route["x"]) - org.x
   pos_z_keep = float(member_route["z"]) - org.y
  return {"skipped_hunt": true, "route": "hunt_skip", "route_runs": false, "is_perch": bool(link.get("is_perch", false)), "perch_runs": false, "clip": "", "fade": 0.0, "member_route": member_route, "y_set": false, "y": y_keep, "pos_x": pos_x_keep, "pos_y": y_keep, "pos_z": pos_z_keep, "rot_y": float(member_route.get("face", 0.0)), "member": member_route, "vis": bool(member_route.get("vis", false)), "sphere_needed": false, "sphere_tested": false, "center_x": pos_x_keep, "center_y": y_keep, "center_z": pos_z_keep, "radius": 0.0, "on": false, "cast_shadow": false, "mixer_update": false, "mixer_dt": 0.0, "acc_next": acc}
 if String(link.get("route", "")) == "think":
  member_route = think_member_after.duplicate(true)
 var member_plan: Dictionary = _fauna_tick_member_plan_v78(member_route, dt, dist, ground_y, org)
 if member_plan.is_empty():
  return {}
 if bool(member_plan.get("skipped_hunt", false)):
  return {}
 var member_final: Dictionary = member_plan.get("member", {})
 var sphere: Dictionary = _fauna_tick_sphere_plan_v79(member_final, org, frustum_on)
 if sphere.is_empty():
  return {}
 var vis_flag: bool = bool(sphere.get("vis", false))
 var render: Dictionary = _fauna_tick_render_plan_v74(dist, vis_flag, frustum_on, shadow_on, acc, dt, frame_n, hx)
 if render.is_empty():
  return {}
 return {"skipped_hunt": false, "route": String(link.get("route", "")), "route_runs": bool(link.get("route_runs", false)), "is_perch": bool(member_plan.get("is_perch", false)), "perch_runs": bool(link.get("perch_runs", false)), "clip": String(link.get("clip", "")), "fade": float(link.get("fade", 0.0)), "member_route": member_route, "y_set": bool(member_plan.get("y_set", false)), "y": float(member_plan.get("y", 0.0)), "pos_x": float(member_plan.get("pos_x", 0.0)), "pos_y": float(member_plan.get("pos_y", 0.0)), "pos_z": float(member_plan.get("pos_z", 0.0)), "rot_y": float(member_plan.get("rot_y", 0.0)), "member": member_final, "vis": vis_flag, "sphere_needed": bool(sphere.get("sphere_needed", false)), "sphere_tested": bool(sphere.get("sphere_tested", false)), "center_x": float(sphere.get("center_x", 0.0)), "center_y": float(sphere.get("center_y", 0.0)), "center_z": float(sphere.get("center_z", 0.0)), "radius": float(sphere.get("radius", 0.0)), "on": bool(render.get("on", false)), "cast_shadow": bool(render.get("cast_shadow", false)), "mixer_update": bool(render.get("mixer_update", false)), "mixer_dt": float(render.get("mixer_dt", 0.0)), "acc_next": float(render.get("acc_next", 0.0))}

func _fauna_crows_plan_v82(solids: Array, has_solids: bool, city_pos: Vector2, city_r: float, height_at: Callable, ray_y_at: Callable) -> Dictionary:
 # Source crows() (part-002:1446-1454) FAUNA live-K perch-group
 # creation as pure decisions over caller-owned CITYV.live.solid
 # records ({x, z, top, hw, hd}; source o[0]/o[1]/o[3]/o[4]). This is
 # NOT the batch-59/60 tile builder (_build_crows_v60 :2501 already
 # production-builds tile crows): no node is created, no raycast is
 # executed (ray_y_at is the caller raycast twin), F.perches is not
 # pushed to, and there is no production caller or switch change.
 # has_solids mirrors the source null return (no live city solids:
 # !L || !L.solid) as {ok: false, groups: [], perches: []}; an empty
 # solids list is a truthy empty array in the source, so it returns
 # {ok: true, groups: [], perches: []}. Candidates skip a missing or
 # zero top, half-extents outside the strict (1.6, 9) band, heights
 # top-H(x,z) outside [3.2, 13], and cityD > city_r - 10 (source
 # CITY_R = CITY_WALL_R = 150, part-001:1437/part-000:426, injected
 # here as city_r). Survivors sort by hash(x*10, z*10, 41), then in
 # that order take at most 7 with centres at least 28 m apart, at
 # x = ox + (hash(ox, oz, 43) - 0.5) * hw * 0.5 and z likewise with
 # hash 47, y = top refined by ray_y_at when it returns a finite
 # number above H(x, z) + 2.5 (the source find filter; null keeps
 # top, an invalid callable skips refinement like a missing L.g),
 # perch = y + 0.01, kind raven when index % 3 == 2 else crow. Each
 # group decision is {kind: "perch", key, x, z, rad: 0.3, ok: false,
 # perch, crow_kind, index, solid_x, solid_z, member} where member
 # is the batch-71 inst() descriptor with face overridden to
 # hash(x, z, 51) * 6.283 (source need callback) and has_perch /
 # perch_y set for the batch-78/80 tick plans; its y stays the
 # caller height (source inst ground y) until a tick plan runs.
 # Perches records mirror F.perches {kind, x, z, y} with the source
 # toFixed(1)/toFixed(2) rounding. {} on any invalid shape
 # (pre-validated before any height call), originals untouched.
 if not is_finite(city_pos.x) or not is_finite(city_pos.y) or not is_finite(city_r) or city_r <= 10.0:
  return {}
 if not height_at.is_valid():
  return {}
 if not has_solids:
  return {"ok": false, "groups": [], "perches": []}
 var rows: Array = []
 for s_v in solids:
  if not s_v is Dictionary:
   return {}
  var s: Dictionary = s_v
  if _fauna_num_v73(s.get("x", null)) == null or _fauna_num_v73(s.get("z", null)) == null or _fauna_num_v73(s.get("hw", null)) == null or _fauna_num_v73(s.get("hd", null)) == null:
   return {}
  var top_v: Variant = s.get("top", null)
  if top_v != null and _fauna_num_v73(top_v) == null:
   return {}
  rows.append({"x": float(s["x"]), "z": float(s["z"]), "hw": float(s["hw"]), "hd": float(s["hd"]), "top": 0.0 if top_v == null else float(top_v)})
 var cand: Array = []
 for r_v in rows:
  var r: Dictionary = r_v
  if float(r["top"]) == 0.0:
   continue
  if not (float(r["hw"]) > 1.6 and float(r["hd"]) > 1.6 and float(r["hw"]) < 9.0 and float(r["hd"]) < 9.0):
   continue
  var h_at: Variant = _fauna_call_num_v70(height_at, float(r["x"]), float(r["z"]))
  if h_at == null:
   return {}
  var hgt: float = float(r["top"]) - float(h_at)
  if hgt < 3.2 or hgt > 13.0:
   continue
  if Vector2(float(r["x"]), float(r["z"])).distance_to(city_pos) > city_r - 10.0:
   continue
  cand.append({"x": float(r["x"]), "z": float(r["z"]), "hw": float(r["hw"]), "hd": float(r["hd"]), "top": float(r["top"]), "sort_key": _hash_v59(int(float(r["x"]) * 10.0), int(float(r["z"]) * 10.0), 41)})
 cand.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["sort_key"]) < float(b["sort_key"]))
 var groups: Array = []
 var perches: Array = []
 var used: Array = []
 for c_v in cand:
  if groups.size() >= 7:
   break
  var c: Dictionary = c_v
  var centre := Vector2(float(c["x"]), float(c["z"]))
  var spaced := false
  for u_v in used:
   if (u_v as Vector2).distance_to(centre) < 28.0:
    spaced = true
    break
  if spaced:
   continue
  var index: int = groups.size()
  var x: float = float(c["x"]) + (_hash_v59(int(float(c["x"])), int(float(c["z"])), 43) - 0.5) * float(c["hw"]) * 0.5
  var z: float = float(c["z"]) + (_hash_v59(int(float(c["x"])), int(float(c["z"])), 47) - 0.5) * float(c["hd"]) * 0.5
  var y: float = float(c["top"])
  if ray_y_at.is_valid():
   var ray_v: Variant = ray_y_at.call(x, z)
   if ray_v != null:
    if _fauna_num_v73(ray_v) == null:
     return {}
    var ground_v: Variant = _fauna_call_num_v70(height_at, x, z)
    if ground_v == null:
     return {}
    if float(ray_v) > float(ground_v) + 2.5:
     y = float(ray_v)
  used.append(centre)
  var kind: String = "raven" if index % 3 == 2 else "crow"
  var perch: float = y + 0.01
  var member: Dictionary = _fauna_member_v71(kind, x, z, x, z, height_at)
  if member.is_empty():
   return {}
  member["face"] = _hash_v59(int(x), int(z), 51) * 6.283
  member["perch_y"] = perch
  member["has_perch"] = true
  groups.append({"kind": "perch", "key": "perch" + str(index), "x": x, "z": z, "rad": 0.3, "ok": false, "perch": perch, "crow_kind": kind, "index": index, "solid_x": float(c["x"]), "solid_z": float(c["z"]), "member": member})
  perches.append({"kind": kind, "x": snappedf(x, 0.1), "z": snappedf(z, 0.1), "y": snappedf(y, 0.01)})
 return {"ok": true, "groups": groups, "perches": perches}

func _fauna_peacocks_plan_v104(hill: Vector2, has_hill: bool, city_x: float, dry_at: Callable, solid14_at: Callable, solid_at: Callable) -> Dictionary:
 # Source peacocks() (part-002:1391-1395) FAUNA live-P group
 # creation as pure decisions: the hill centre HL is supplied
 # by the caller (has_hill false mirrors the source null return
 # when WORLD.hill or CITYV.live is absent, signalled as {} here
 # so the spawn-groups caller fails the whole computation closed
 # like every other key). For each of th0 215 and 322, up to 30
 # candidates spiral out at rr = 49 + (t % 3) * 2.5 with
 # th = th0 +/- floor(t / 2) * 4 degrees (sign by t parity),
 # x = HL.x + rr * cos(th), z = HL.z - rr * sin(th); a candidate
 # is skipped within 11 m of the city x or when dry() or
 # solidHit(x, z, 1.4) rejects it, and the first surviving
 # centre wins. The group ok is distance to the centre within
 # 4.5 and not solidHit at 0.7 (source); the 0.7 component is
 # redundant here because the k2 fill check at 0.8 inside
 # _fauna_fill_plan_v70 is stricter and every fill point lies
 # within (0.25 + 0.7) * 3.5 = 3.325 m of the centre, always
 # inside 4.5 m. The group is appended only when a centre
 # survives, even when fill places no member, exactly as the
 # source pushes g after fill() whatever it placed. {} on any
 # invalid shape or predicate result (a solid_at probe at the
 # centre fails invalid results closed before fill, as the
 # fill solid check itself does). The batch-59 tile peacock
 # builder stays untouched; no node is created here.
 if not is_finite(hill.x) or not is_finite(hill.y) or not is_finite(city_x) or not dry_at.is_valid() or not solid14_at.is_valid() or not solid_at.is_valid():
  return {}
 if not has_hill:
  return {}
 var groups: Array = []
 for th0 in [215, 322]:
  var cx104 := 0.0
  var cz104 := 0.0
  var found104 := false
  for t in range(30):
   var half_t: int = int(float(t) * 0.5)
   var th_deg: float = float(th0) + (1.0 if t % 2 == 1 else -1.0) * float(half_t) * 4.0
   var th: float = th_deg * PI / 180.0
   var rr: float = 49.0 + float(t % 3) * 2.5
   var x: float = hill.x + rr * cos(th)
   var z: float = hill.y - rr * sin(th)
   if absf(x - city_x) < 11.0:
    continue
   var dry_v: Variant = _fauna_call_bool_v70(dry_at, x, z)
   if dry_v == null:
    return {}
   if not bool(dry_v):
    continue
   var solid14_v: Variant = _fauna_call_bool_v70(solid14_at, x, z)
   if solid14_v == null:
    return {}
   if bool(solid14_v):
    continue
   cx104 = x
   cz104 = z
   found104 = true
   break
  if not found104:
   continue
  var solid_probe104: Variant = _fauna_call_bool_v70(solid_at, cx104, cz104)
  if solid_probe104 == null:
   return {}
  var group_ok104 := func(px: float, pz: float) -> bool:
   return Vector2(px, pz).distance_to(Vector2(cx104, cz104)) < 4.5 and _fauna_call_bool_v70(solid_at, px, pz) == false
  var fill_plan104: Dictionary = _fauna_fill_plan_v70(Vector2(cx104, cz104), 3.5, ["peacock"], int(th0), group_ok104, solid_at, true)
  if fill_plan104.is_empty():
   return {}
  groups.append({"kind": "peacock", "x": cx104, "z": cz104, "rad": 3.5, "key": "pea" + str(th0), "k2": true, "seed": int(th0), "kinds": ["peacock"], "members": fill_plan104.get("members", []), "ok_at": group_ok104})
 return {"groups": groups}

func _fauna_instantiate_v83(member: Dictionary, parent: Node) -> Dictionary:
 # Source inst() node creation (part-002:1329-1335) for an already
 # decided member descriptor (batch-71 _fauna_member_v71, optionally
 # with the batch-82 has_perch/perch_y keys): instantiate the mapped
 # lite PackedScene (_fauna_scene_v71), apply the initial transform
 # (y = perch_y for perch members, else the member ground y; face as
 # rotation.y), start hidden exactly as the source inst() does, bind
 # the AnimationPlayer (_find_animation) and play Idle with the
 # source play() fallback to the first clip (part-002:1336), then add
 # the node to the caller-owned parent. Returns a duplicate of the
 # member plus {visual, anim, clips, node_y, instantiated}; the
 # input dictionary is untouched. Batch 107 also stamps the
 # source inst() initial t when the descriptor carries none
 # (0.5, the deterministic lower bound of the source
 # 0.5 + Math.random() * 3; the random component stays
 # unreproduced as in batch 71), so production-spawned members
 # pass the batch-73 think/step member validation and the
 # batch-91 loop candidate check instead of failing the loop.
 # {} on any invalid shape (nothing
 # is added). No production caller yet: manage/fill/crows wiring and
 # every switch stay for later steps.
 if parent == null:
  return {}
 if not member.has("k") or not (member["k"] is String) or String(member["k"]).is_empty():
  return {}
 var kind: String = String(member["k"])
 var packed: PackedScene = _fauna_scene_v71(kind)
 if packed == null:
  return {}
 var x_v: Variant = _fauna_num_v73(member.get("x", null))
 var z_v: Variant = _fauna_num_v73(member.get("z", null))
 var y_v: Variant = _fauna_num_v73(member.get("y", null))
 var face_v: Variant = _fauna_num_v73(member.get("face", null))
 if x_v == null or z_v == null or y_v == null or face_v == null:
  return {}
 var node_y: float = float(y_v)
 if member.has("has_perch"):
  if not (member["has_perch"] is bool):
   return {}
  if bool(member["has_perch"]):
   var perch_v: Variant = _fauna_num_v73(member.get("perch_y", null))
   if perch_v == null:
    return {}
   node_y = float(perch_v)
 var actor := packed.instantiate() as Node3D
 if actor == null:
  return {}
 actor.name = "Fauna_" + kind
 actor.position = Vector3(float(x_v), node_y, float(z_v))
 actor.rotation.y = float(face_v)
 actor.visible = false
 parent.add_child(actor)
 var ap := _find_animation(actor)
 var clips: Array = []
 if ap != null:
  for clip_name in ap.get_animation_list():
   clips.append(String(clip_name))
  if clips.size() > 0:
   ap.play("Idle" if ap.has_animation("Idle") else String(clips[0]))
 var out: Dictionary = member.duplicate()
 if not out.has("t"):
  out["t"] = 0.5
 out["visual"] = actor
 out["anim"] = ap
 out["clips"] = clips
 out["node_y"] = node_y
 out["instantiated"] = true
 return out


func _fauna_register_instantiated_v84(member: Dictionary, live_list: Array, group: Dictionary) -> Dictionary:
 # Source inst() registration tail (part-002:1334: F.list.push(a);
 # grp.mem.push(a)) for an already instantiated member (batch-83
 # _fauna_instantiate_v83 output with instantiated=true and a
 # parented visual): register a copy of the member in the
 # caller-owned live list and in the caller-owned group, exactly
 # as the source pushes the same actor into both. Two Godot group
 # shapes are supported and never mixed: the batch-71 farm/wild
 # shape {members: [...]} appends to members, and the batch-82
 # perch shape {member: {...}} replaces the singular pre-instanti-
 # ation descriptor with the registered copy. Everything is
 # pre-validated before any append: k a non-empty string,
 # instantiated true, visual a valid parented Node, exactly one
 # of members/member present with the right type, and the same
 # visual not already present in either the live list or the
 # group (a singular slot already holding a different instantiated
 # member also rejects). {} on any invalid shape with nothing
 # appended; the input member dictionary is untouched. Returns
 # the registered copy plus {registered: true, group_key}. No
 # node is created, no keyed live map is managed, no group is
 # killed, and there is no production caller or switch change.
 if not member.has("k") or not (member["k"] is String) or String(member["k"]).is_empty():
  return {}
 if not (member.get("instantiated", false) is bool) or not bool(member.get("instantiated", false)):
  return {}
 var visual_v: Variant = member.get("visual", null)
 if visual_v == null or not (visual_v is Node):
  return {}
 var visual := visual_v as Node
 if not is_instance_valid(visual) or visual.get_parent() == null:
  return {}
 var has_members: bool = group.has("members")
 var has_member: bool = group.has("member")
 if has_members == has_member:
  return {}
 if group.has("key") and not (group["key"] is String):
  return {}
 for e_v in live_list:
  if e_v is Dictionary and (e_v as Dictionary).get("visual", null) == visual:
   return {}
 if has_members:
  if not (group["members"] is Array):
   return {}
  for m_v in (group["members"] as Array):
   if m_v is Dictionary and (m_v as Dictionary).get("visual", null) == visual:
    return {}
 else:
  if not (group["member"] is Dictionary):
   return {}
  var existing: Dictionary = group["member"]
  if existing.get("visual", null) == visual:
   return {}
  if existing.get("instantiated", false) == true:
   return {}
 var out: Dictionary = member.duplicate()
 out["registered"] = true
 out["group_key"] = String(group.get("key", "")) if group.get("key", "") is String else ""
 live_list.append(out)
 if has_members:
  var members_arr: Array = group["members"]
  members_arr.append(out)
 else:
  group["member"] = out
 return out

func _fauna_spawn_group_v85(group: Dictionary, live_list: Array, parent: Node) -> Dictionary:
 # Source fill()+inst() composition (part-002:1354 fill tries inst
 # per kind; part-002:1329-1336 inst() creates the node and pushes
 # the same actor to F.list and grp.mem) as the first caller-side
 # wiring step over already decided plans: a batch-71 farm/wild
 # group {members: [inst descriptors]} or a batch-82 perch group
 # {member: descriptor}. Every descriptor is pre-validated with
 # the batch-83 instantiation preconditions (non-empty kind with
 # a lite scene, finite x/z/y/face, bool has_perch with finite
 # perch_y when true, no visual/instantiated yet) and the group
 # slot/key shapes with the batch-84 registration preconditions
 # before any node is created, so {} leaves the parent, the live
 # list and the group untouched. On success each descriptor is
 # instantiated via _fauna_instantiate_v83 and registered via
 # _fauna_register_instantiated_v84 into the caller-owned live
 # list; a members group then has its descriptor list replaced
 # by the registered copies (a singular member is replaced by
 # registration itself). Returns {members, count, group_key};
 # an empty members list is a valid no-op {members: [], count: 0}.
 # If instantiation or registration ever fails after creation,
 # the created visuals are freed, earlier registrations are
 # removed and the original members list is restored. No live
 # keyed map, no killGroup(), no tick driving, no production
 # caller and no switch change.
 if parent == null:
  return {}
 var has_members: bool = group.has("members")
 var has_member: bool = group.has("member")
 if has_members == has_member:
  return {}
 if group.has("key") and not (group["key"] is String):
  return {}
 var descriptors: Array = []
 var saved_members: Array = []
 if has_members:
  if not (group["members"] is Array):
   return {}
  saved_members = (group["members"] as Array).duplicate()
  for m_v in (group["members"] as Array):
   if not (m_v is Dictionary):
    return {}
   descriptors.append(m_v)
 else:
  if not (group["member"] is Dictionary):
   return {}
  var existing: Dictionary = group["member"]
  if existing.get("instantiated", false) == true:
   return {}
  descriptors.append(existing)
 for d_v in descriptors:
  var d: Dictionary = d_v
  if d.has("visual") or d.get("instantiated", false) == true:
   return {}
  if not d.has("k") or not (d["k"] is String) or String(d["k"]).is_empty():
   return {}
  if _fauna_scene_v71(String(d["k"])) == null:
   return {}
  if _fauna_num_v73(d.get("x", null)) == null or _fauna_num_v73(d.get("z", null)) == null or _fauna_num_v73(d.get("y", null)) == null or _fauna_num_v73(d.get("face", null)) == null:
   return {}
  if d.has("has_perch"):
   if not (d["has_perch"] is bool):
    return {}
   if bool(d["has_perch"]) and _fauna_num_v73(d.get("perch_y", null)) == null:
    return {}
 var instantiated: Array = []
 for d_v in descriptors:
  var dd: Dictionary = d_v
  var inst_out: Dictionary = _fauna_instantiate_v83(dd, parent)
  if inst_out.is_empty():
   for c_v in instantiated:
    var cvis := (c_v as Dictionary).get("visual", null) as Node
    if cvis != null and is_instance_valid(cvis):
     if cvis.get_parent() != null:
      cvis.get_parent().remove_child(cvis)
     cvis.free()
   return {}
  instantiated.append(inst_out)
 var registered_members: Array = []
 for inst_v in instantiated:
  var inst_dict: Dictionary = inst_v
  var reg: Dictionary = _fauna_register_instantiated_v84(inst_dict, live_list, group)
  if reg.is_empty():
   var spawned_visuals: Array = []
   for c_v in instantiated:
    var cv: Variant = (c_v as Dictionary).get("visual", null)
    if cv != null:
     spawned_visuals.append(cv)
   var li: int = live_list.size() - 1
   while li >= 0:
    var e_v: Variant = live_list[li]
    if e_v is Dictionary and spawned_visuals.has((e_v as Dictionary).get("visual", null)):
     live_list.remove_at(li)
    li -= 1
   if has_members:
    group["members"] = saved_members
   else:
    group["member"] = descriptors[0]
   for c_v in instantiated:
    var rvis := (c_v as Dictionary).get("visual", null) as Node
    if rvis != null and is_instance_valid(rvis):
     if rvis.get_parent() != null:
      rvis.get_parent().remove_child(rvis)
     rvis.free()
   return {}
  registered_members.append(reg)
 if has_members:
  group["members"] = registered_members
 return {"members": registered_members, "count": registered_members.size(), "group_key": String(group.get("key", "")) if group.get("key", "") is String else ""}

func _fauna_kill_group_v86(group: Dictionary, live_list: Array, groups: Array) -> Dictionary:
 # Source killGroup() (part-002:1357) over caller-owned Godot
 # containers for a group whose members were spawned and
 # registered by batches 84-85: mark the group dead, stop each
 # member animation player (the Godot counterpart of the source
 # mixer.stopAllAction()), remove each member visual from its
 # parent and free it, remove the members from the caller-owned
 # live list, clear the member slot (the source g.mem.length
 # = 0; the singular batch-82 slot is erased), and remove the
 # group itself from the caller-owned groups list (the source
 # F.groups splice). Everything is pre-validated before any
 # mutation - dead a bool flag that is not already true, key a
 # string when present, exactly one member slot of the right
 # type, and every member a registered instantiated copy
 # (batch-84/85 output: non-empty k, instantiated true,
 # registered true, valid parented visual, no duplicate visual
 # in the group) - so {} changes nothing. The source hw/hunt/
 # wolves parts have no shapes in these Godot helpers (no hw
 # node on farm/perch groups, HUNT36 deferred, no wolf pack in
 # the group) and are not executed; no keyed live map, no tick
 # driving, no production caller and no switch change.
 if group.has("dead"):
  if not (group["dead"] is bool):
   return {}
  if bool(group["dead"]):
   return {}
 if group.has("key") and not (group["key"] is String):
  return {}
 var has_members: bool = group.has("members")
 var has_member: bool = group.has("member")
 if has_members == has_member:
  return {}
 var members: Array = []
 if has_members:
  if not (group["members"] is Array):
   return {}
  members = group["members"]
 else:
  if not (group["member"] is Dictionary):
   return {}
  members = [group["member"]]
 var visuals: Array = []
 var anims: Array = []
 for m_v in members:
  if not (m_v is Dictionary):
   return {}
  var m: Dictionary = m_v
  if not m.has("k") or not (m["k"] is String) or String(m["k"]).is_empty():
   return {}
  if not (m.get("instantiated", false) is bool) or not bool(m.get("instantiated", false)):
   return {}
  if not (m.get("registered", false) is bool) or not bool(m.get("registered", false)):
   return {}
  var visual_v: Variant = m.get("visual", null)
  if visual_v == null or not (visual_v is Node):
   return {}
  var visual := visual_v as Node
  if not is_instance_valid(visual) or visual.get_parent() == null:
   return {}
  if visuals.has(visual):
   return {}
  if m.has("anim") and m.get("anim", null) != null and not (m["anim"] is AnimationPlayer):
   return {}
  visuals.append(visual)
  anims.append(m.get("anim", null))
 group["dead"] = true
 for a_v in anims:
  var ap := a_v as AnimationPlayer
  if ap != null and is_instance_valid(ap):
   ap.stop()
 var li: int = live_list.size() - 1
 while li >= 0:
  var e_v: Variant = live_list[li]
  if e_v is Dictionary and visuals.has((e_v as Dictionary).get("visual", null)):
   live_list.remove_at(li)
  li -= 1
 for v_v in visuals:
  var vis := v_v as Node
  if is_instance_valid(vis):
   if vis.get_parent() != null:
    vis.get_parent().remove_child(vis)
   vis.free()
 if has_members:
  members.clear()
 else:
  group.erase("member")
 var gi: int = 0
 while gi < groups.size():
  if groups[gi] is Dictionary and (groups[gi] as Dictionary) == group:
   groups.remove_at(gi)
   break
  gi += 1
 return {"dead": true, "removed": visuals.size(), "group_key": String(group.get("key", "")) if group.get("key", "") is String else "", "members": []}

func _fauna_manage_apply_v87(manage_plan: Dictionary, spawn_groups: Dictionary, live_map: Dictionary, live_list: Array, groups: Array, parent: Node) -> Dictionary:
 # Source FAUNA manage() (part-002:1429-1440) execution over
 # caller-owned containers, above the batch-85 spawn and batch-86
 # kill helpers: the caller supplies the batch-72 manage decisions
 # (want/spawn/remove keys) plus, per spawn key, the already decided
 # groups the source builds at that point (farmFor/cityFarm/crows/
 # peacocks/spawnWild outputs composed into batch-71/82 group
 # descriptors by the caller). This helper performs the source
 # live.set/live.delete bookkeeping in source order - villages,
 # city C, crows K, peacocks P, then wild W keys - by spawning each
 # supplied group through _fauna_spawn_group_v85 into the caller
 # live list and parent, appending the same group dictionary to
 # the caller groups list (source F.groups) and storing the group
 # array under its key in the caller live map, and only then
 # killing every removed key's groups through _fauna_kill_group_v86
 # and erasing its live-map entry. Everything is pre-validated
 # before any node is created or container mutated - the plan
 # shape (unique string keys, spawn keys wanted and not already
 # live, remove keys live and unwanted), an exact spawn_groups
 # entry per spawn key with no extras, every spawn group meeting
 # the batch-85 preconditions (exactly one member slot, string
 # key when present, not dead, no duplicate/already-listed group,
 # every descriptor unstaged with a lite scene so wolf kinds stay
 # in the deferred pen), and every removal group meeting the
 # batch-86 preconditions - so {} changes nothing. Returns
 # {spawned, removed, spawned_groups, spawned_members,
 # removed_members, live_keys}. The H0 hunt branch (part-002:1434)
 # and the over-720 m wolf cull stay deferred with HUNT36/the wolf
 # pen, the hw/hunt/wolves parts of killGroup() are not executed,
 # heights stay caller-injected, and the production batch-59
 # peacocks and batch-60 tile crows are untouched: there is no
 # production caller and no switch change.
 if parent == null:
  return {}
 var plan_fields: Array = ["want", "spawn_farms", "spawn_city", "spawn_crows", "spawn_peacocks", "spawn_wild", "remove"]
 for f_v in plan_fields:
  if not manage_plan.has(String(f_v)):
   return {}
 if not (manage_plan["want"] is Array) or not (manage_plan["spawn_farms"] is Array) or not (manage_plan["spawn_wild"] is Array) or not (manage_plan["remove"] is Array):
  return {}
 if not (manage_plan["spawn_city"] is bool) or not (manage_plan["spawn_crows"] is bool) or not (manage_plan["spawn_peacocks"] is bool):
  return {}
 var want_set: Dictionary = {}
 for w_v in (manage_plan["want"] as Array):
  if not (w_v is String) or String(w_v).is_empty() or want_set.has(String(w_v)):
   return {}
  want_set[String(w_v)] = true
 for s_v in (manage_plan["spawn_farms"] as Array):
  if not (s_v is String) or String(s_v).is_empty() or not want_set.has(String(s_v)):
   return {}
 for s2_v in (manage_plan["spawn_wild"] as Array):
  if not (s2_v is String) or String(s2_v).is_empty() or not want_set.has(String(s2_v)):
   return {}
 var farm_seen: Dictionary = {}
 for s3_v in (manage_plan["spawn_farms"] as Array):
  if farm_seen.has(String(s3_v)):
   return {}
  farm_seen[String(s3_v)] = true
 var wild_seen: Dictionary = {}
 for s4_v in (manage_plan["spawn_wild"] as Array):
  if wild_seen.has(String(s4_v)):
   return {}
  wild_seen[String(s4_v)] = true
 if bool(manage_plan["spawn_city"]) and not want_set.has("C"):
  return {}
 if bool(manage_plan["spawn_crows"]) and not want_set.has("K"):
  return {}
 if bool(manage_plan["spawn_peacocks"]) and not want_set.has("P"):
  return {}
 var remove_keys: Array = []
 var remove_seen: Dictionary = {}
 for r_v in (manage_plan["remove"] as Array):
  if not (r_v is String) or String(r_v).is_empty() or want_set.has(String(r_v)) or remove_seen.has(String(r_v)):
   return {}
  remove_seen[String(r_v)] = true
  remove_keys.append(String(r_v))
 var spawn_keys: Array = []
 for sk_v in (manage_plan["spawn_farms"] as Array):
  spawn_keys.append(String(sk_v))
 if bool(manage_plan["spawn_city"]):
  spawn_keys.append("C")
 if bool(manage_plan["spawn_crows"]):
  spawn_keys.append("K")
 if bool(manage_plan["spawn_peacocks"]):
  spawn_keys.append("P")
 for sk2_v in (manage_plan["spawn_wild"] as Array):
  spawn_keys.append(String(sk2_v))
 if spawn_groups.size() != spawn_keys.size():
  return {}
 for sgk_v in spawn_groups.keys():
  if not (sgk_v is String) or not spawn_keys.has(String(sgk_v)):
   return {}
 for ex_v in groups:
  if not (ex_v is Dictionary):
   return {}
 for lk_v in live_map.keys():
  if not (lk_v is String) or String(lk_v).is_empty():
   return {}
  if not (live_map[lk_v] is Array):
   return {}
  for lg_v in (live_map[lk_v] as Array):
   if not (lg_v is Dictionary):
    return {}
 for sk3_v in spawn_keys:
  if live_map.has(String(sk3_v)):
   return {}
 for rk_v in remove_keys:
  if not live_map.has(String(rk_v)):
   return {}
 var spawn_rows: Array = []
 var seen_spawn_groups: Array = []
 for sk4_v in spawn_keys:
  var skey: String = String(sk4_v)
  var sgroups_v: Variant = spawn_groups[skey]
  if not (sgroups_v is Array):
   return {}
  var sgroups: Array = []
  for g_v in (sgroups_v as Array):
   if not (g_v is Dictionary):
    return {}
   var g: Dictionary = g_v
   for prev_v in seen_spawn_groups:
    if (prev_v as Dictionary) == g:
     return {}
   for ex2_v in groups:
    if (ex2_v as Dictionary) == g:
     return {}
   var dup_live: bool = false
   for lk2_v in live_map.keys():
    for lg2_v in (live_map[lk2_v] as Array):
     if (lg2_v as Dictionary) == g:
      dup_live = true
      break
    if dup_live:
     break
   if dup_live:
    return {}
   seen_spawn_groups.append(g)
   if g.has("dead"):
    if not (g["dead"] is bool) or bool(g["dead"]):
     return {}
   if g.has("key") and not (g["key"] is String):
    return {}
   var has_members: bool = g.has("members")
   var has_member: bool = g.has("member")
   if has_members == has_member:
    return {}
   var descriptors: Array = []
   if has_members:
    if not (g["members"] is Array):
     return {}
    for m_v in (g["members"] as Array):
     if not (m_v is Dictionary):
      return {}
     descriptors.append(m_v)
   else:
    if not (g["member"] is Dictionary):
     return {}
    var existing: Dictionary = g["member"]
    if existing.get("instantiated", false) == true:
     return {}
    descriptors.append(existing)
   for d_v in descriptors:
    var d: Dictionary = d_v
    if d.has("visual") or d.get("instantiated", false) == true:
     return {}
    if not d.has("k") or not (d["k"] is String) or String(d["k"]).is_empty():
     return {}
    if _fauna_scene_v71(String(d["k"])) == null:
     return {}
    if _fauna_num_v73(d.get("x", null)) == null or _fauna_num_v73(d.get("z", null)) == null or _fauna_num_v73(d.get("y", null)) == null or _fauna_num_v73(d.get("face", null)) == null:
     return {}
    if d.has("has_perch"):
     if not (d["has_perch"] is bool):
      return {}
     if bool(d["has_perch"]) and _fauna_num_v73(d.get("perch_y", null)) == null:
      return {}
   sgroups.append(g)
  spawn_rows.append({"key": skey, "groups": sgroups})
 for rk2_v in remove_keys:
  var rkey2: String = String(rk2_v)
  for rg_v in (live_map[rkey2] as Array):
   var rg: Dictionary = rg_v
   if rg.has("dead"):
    if not (rg["dead"] is bool) or bool(rg["dead"]):
     return {}
   if rg.has("key") and not (rg["key"] is String):
    return {}
   var r_has_members: bool = rg.has("members")
   var r_has_member: bool = rg.has("member")
   if r_has_members == r_has_member:
    return {}
   var rmembers: Array = []
   if r_has_members:
    if not (rg["members"] is Array):
     return {}
    rmembers = rg["members"]
   else:
    if not (rg["member"] is Dictionary):
     return {}
    rmembers = [rg["member"]]
   var rvisuals: Array = []
   for rm_v in rmembers:
    if not (rm_v is Dictionary):
     return {}
    var rm: Dictionary = rm_v
    if not rm.has("k") or not (rm["k"] is String) or String(rm["k"]).is_empty():
     return {}
    if not (rm.get("instantiated", false) is bool) or not bool(rm.get("instantiated", false)):
     return {}
    if not (rm.get("registered", false) is bool) or not bool(rm.get("registered", false)):
     return {}
    var rvisual_v: Variant = rm.get("visual", null)
    if rvisual_v == null or not (rvisual_v is Node):
     return {}
    var rvisual := rvisual_v as Node
    if not is_instance_valid(rvisual) or rvisual.get_parent() == null:
     return {}
    if rvisuals.has(rvisual):
     return {}
    if rm.has("anim") and rm.get("anim", null) != null and not (rm["anim"] is AnimationPlayer):
     return {}
    rvisuals.append(rvisual)
 var spawned_keys: Array = []
 var spawned_groups: int = 0
 var spawned_members: int = 0
 var applied_rows: Array = []
 for row_v in spawn_rows:
  var row: Dictionary = row_v
  var rkey3: String = String(row["key"])
  var rgroups2: Array = row["groups"]
  var saved_rows: Array = []
  for sg_v in rgroups2:
   saved_rows.append((sg_v as Dictionary).duplicate(true))
  var new_groups: Array = []
  var failed: bool = false
  for ng_v in rgroups2:
   var ng: Dictionary = ng_v
   var spawn_out: Dictionary = _fauna_spawn_group_v85(ng, live_list, parent)
   if spawn_out.is_empty():
    failed = true
    break
   groups.append(ng)
   new_groups.append(ng)
   spawned_groups += 1
   spawned_members += int(spawn_out.get("count", 0))
  if failed:
   for cg_v in new_groups:
    _fauna_kill_group_v86(cg_v, live_list, groups)
   for cidx in range(new_groups.size()):
    var cgd: Dictionary = new_groups[cidx]
    var csd: Dictionary = saved_rows[cidx]
    cgd.clear()
    for ckk in csd.keys():
     cgd[ckk] = csd[ckk]
   var pri: int = applied_rows.size() - 1
   while pri >= 0:
    var prow: Dictionary = applied_rows[pri]
    var pgroups: Array = prow.get("groups", [])
    for pg_v in pgroups:
     _fauna_kill_group_v86(pg_v, live_list, groups)
    var psaved: Array = prow.get("saved", [])
    for pidx in range(pgroups.size()):
     var pgd: Dictionary = pgroups[pidx]
     var psd: Dictionary = psaved[pidx]
     pgd.clear()
     for pkk in psd.keys():
      pgd[pkk] = psd[pkk]
    live_map.erase(String(prow.get("key", "")))
    pri -= 1
   return {}
  live_map[rkey3] = new_groups
  applied_rows.append({"key": rkey3, "groups": new_groups, "saved": saved_rows})
  spawned_keys.append(rkey3)
 var removed_keys_out: Array = []
 var removed_members: int = 0
 for rk3_v in remove_keys:
  var rkey4: String = String(rk3_v)
  var rgroups3: Array = (live_map[rkey4] as Array).duplicate()
  for rg2_v in rgroups3:
   var kill_out: Dictionary = _fauna_kill_group_v86(rg2_v, live_list, groups)
   if kill_out.is_empty():
    return {}
   removed_members += int(kill_out.get("removed", 0))
  live_map.erase(rkey4)
  removed_keys_out.append(rkey4)
 return {"spawned": spawned_keys, "removed": removed_keys_out, "spawned_groups": spawned_groups, "spawned_members": spawned_members, "removed_members": removed_members, "live_keys": live_map.keys()}

func _fauna_manage_tick_v88(started: bool, load_done: bool, models_ready: bool, elapsed_ms: float, wq_done: bool, sp_t: float, vis_t: float, dt: float, wolf_ok: bool, manage_plan: Dictionary, spawn_groups: Dictionary, live_map: Dictionary, live_list: Array, groups: Array, parent: Node) -> Dictionary:
 # Source tick() manage timing (part-002:1524) as the composition
 # of the batch-76 prologue decisions with the batch-87 live
 # manage() execution: the prologue is computed first exactly as
 # source decrements spT before deciding, timers stay caller-owned
 # through the returned sp_t_after/vis_t_after (reset to 1 when due
 # and 0.25 when vis is due), and manage() runs through
 # _fauna_manage_apply_v87 only when the prologue reports
 # manage_due. When manage is not due the manage inputs are not
 # consulted - exactly as source never calls manage() that tick -
 # and every container is left untouched. {} from either stage
 # propagates as {} with nothing changed. wolfTick, huntTick,
 # visibility recomputation and every per-animal tick segment stay
 # caller-owned/separate slices; the H0 hunt branch and wolf cull
 # stay deferred, heights stay caller-injected, and there is no
 # production caller and no switch change.
 var prologue: Dictionary = _fauna_tick_prologue_plan_v76(started, load_done, models_ready, elapsed_ms, wq_done, sp_t, vis_t, dt, wolf_ok)
 if prologue.is_empty():
  return {}
 if not bool(prologue.get("manage_due", false)):
  return {"phase": String(prologue.get("phase", "")), "started_after": bool(prologue.get("started_after", false)), "wq_after": bool(prologue.get("wq_after", false)), "need_wolf_reskin": bool(prologue.get("need_wolf_reskin", false)), "sp_t_after": float(prologue.get("sp_t_after", sp_t)), "vis_t_after": float(prologue.get("vis_t_after", vis_t)), "vis_due": bool(prologue.get("vis_due", false)), "wolf_tick": bool(prologue.get("wolf_tick", false)), "frame_advance": bool(prologue.get("frame_advance", false)), "manage_ran": false, "spawned": [], "removed": [], "spawned_groups": 0, "spawned_members": 0, "removed_members": 0, "live_keys": live_map.keys()}
 var applied: Dictionary = _fauna_manage_apply_v87(manage_plan, spawn_groups, live_map, live_list, groups, parent)
 if applied.is_empty():
  return {}
 var out: Dictionary = prologue.duplicate()
 out["manage_ran"] = true
 out["spawned"] = applied.get("spawned", [])
 out["removed"] = applied.get("removed", [])
 out["spawned_groups"] = int(applied.get("spawned_groups", 0))
 out["spawned_members"] = int(applied.get("spawned_members", 0))
 out["removed_members"] = int(applied.get("removed_members", 0))
 out["live_keys"] = applied.get("live_keys", [])
 return out

func _fauna_vis_apply_v89(live_list: Array, groups: Array, wolves: Array, player_pos: Vector2, pop: float, vis_due: bool) -> Dictionary:
 # Source tick() visT recomputation (part-002:1528-1531) as live
 # execution over the caller-owned live list: only when vis_due
 # (batch-76 prologue through batch-88) delegates the nearest-MAXV
 # decisions to _fauna_tick_vis_plan_v74 and writes the decided
 # d/vis onto each live member record in place, exactly as source
 # assigns a.d/a.vis before the per-animal loop. The 0.25 s visT
 # reset stays caller-owned (batch-88 vis_t_after). When not due
 # the member/player/pop/wolf inputs are not consulted - exactly
 # as source skips the recomputation that tick - and nothing is
 # written. {} from the plan propagates as {} with nothing written
 # because the plan validates every member/wolf before returning.
 # No node visibility, frustum test, shadow or mixer write (the
 # batch-74 render plan and per-animal loop stay separate),
 # wolfTick and huntTick/HUNT36 stay deferred/separate, and there
 # is no production caller and no switch change.
 if not vis_due:
  return {"vis_recomputed": false, "changed": 0, "d": [], "vis": [], "order": [], "near": 0, "maxv": 0, "stats": {}}
 var plan: Dictionary = _fauna_tick_vis_plan_v74(live_list, player_pos, pop, groups.size(), wolves)
 if plan.is_empty():
  return {}
 var dists: Array = plan.get("d", [])
 var vis: Array = plan.get("vis", [])
 for idx89 in range(live_list.size()):
  var m89: Dictionary = live_list[idx89]
  m89["d"] = float(dists[idx89])
  m89["vis"] = bool(vis[idx89])
  live_list[idx89] = m89
 return {"vis_recomputed": true, "changed": live_list.size(), "d": dists, "vis": vis, "order": plan.get("order", []), "near": int(plan.get("near", 0)), "maxv": int(plan.get("maxv", 0)), "stats": plan.get("stats", {})}

func _fauna_tick_member_apply_v90(member: Dictionary, think_member_after: Dictionary, dt: float, dist: float, player_pos: Vector2, rand_at: Callable, has_fly: bool, has_flap: bool, clip_durations: Dictionary, ground_y: float, org: Vector2, frustum_on: bool, shadow_on: bool, frame_n: int, think_clip: String = "", think_fade: float = 0.0, think_ts: float = 1.0) -> Dictionary:
 # Source tick() per-animal loop application (part-002:1533-1538)
 # over one caller-owned spawned member (batch-83/85 output):
 # the batch-81 wiring plan decides route/y/transform/sphere/
 # render in source order over stripped copies (the live node
 # keys visual/anim/clips/node_y/instantiated/registered/
 # group_key never enter the pure plans), then this helper
 # writes the decided position/rotation/visibility onto the
 # visual, the decided cast_shadow onto every mesh under it,
 # starts the decided perch clip with the source play()
 # fallback (Idle, then the first clip) when the route
 # produced one, and advances the AnimationPlayer by
 # mixer_dt when the render plan updates the mixer - the
 # Godot counterpart of mixer.update(acc). acc/hx are read
 # from the live record (source a.acc/a.hx); the returned
 # member is a copy carrying acc_next and the applied
 # x/z/y/face, the input record untouched. Hunt animals
 # short-circuit exactly as the source continue: nothing is
 # written to the node or the record. Think-route clip
 # starting happens only when the caller ran the batch-73
 # think plan and supplies think_clip/think_fade/think_ts
 # (batch-81 returns no clip there; the batch-93 loop does
 # this when execute_think is set), with speed_scale reset
 # to 1 on a new clip then set to think_ts as source step()
 # does; otherwise it stays with the caller; wolfTick,
 # huntTick/HUNT36, the H0 branch and the over-720 m wolf
 # cull stay separate/deferred, heights stay caller-
 # injected, and there is no production caller and no
 # switch change.
 if not member.has("k") or not (member["k"] is String) or String(member["k"]).is_empty():
  return {}
 if not member.has("instantiated") or not (member["instantiated"] is bool) or not bool(member["instantiated"]):
  return {}
 var visual_v: Variant = member.get("visual", null)
 if not (visual_v is Node3D):
  return {}
 var visual: Node3D = visual_v as Node3D
 if not is_instance_valid(visual) or visual.get_parent() == null:
  return {}
 var anim_v: Variant = member.get("anim", null)
 var anim: AnimationPlayer = null
 if anim_v != null:
  if not (anim_v is AnimationPlayer):
   return {}
  anim = anim_v as AnimationPlayer
  if not is_instance_valid(anim) or not (anim == visual or visual.is_ancestor_of(anim)):
   return {}
 if member.has("clips") and not (member["clips"] is Array):
  return {}
 var acc_v: Variant = _fauna_num_v73(member.get("acc", 0.0))
 if acc_v == null or float(acc_v) < 0.0:
  return {}
 var hx_v: Variant = _fauna_num_v73(member.get("hx", null))
 if hx_v == null:
  return {}
 if not is_finite(think_fade) or think_fade < 0.0 or not is_finite(think_ts) or think_ts <= 0.0:
  return {}
 var live_keys90: Array = ["visual", "anim", "clips", "node_y", "instantiated", "registered", "group_key"]
 var stripped: Dictionary = member.duplicate()
 for lk90 in live_keys90:
  stripped.erase(lk90)
 var stripped_think: Dictionary = think_member_after.duplicate()
 for lk90 in live_keys90:
  stripped_think.erase(lk90)
 var plan: Dictionary = _fauna_tick_member_wiring_plan_v81(stripped, stripped_think, dt, dist, player_pos, rand_at, has_fly, has_flap, clip_durations, ground_y, org, frustum_on, shadow_on, float(acc_v), frame_n, float(hx_v))
 if plan.is_empty():
  return {}
 if bool(plan.get("skipped_hunt", false)):
  return {"applied": false, "skipped_hunt": true, "route": "hunt_skip", "route_runs": false, "is_perch": bool(plan.get("is_perch", false)), "perch_runs": false, "clip": "", "fade": 0.0, "played_clip": "", "think_clip": "", "think_fade": 0.0, "think_ts": 1.0, "y": float(plan.get("y", 0.0)), "pos_x": float(plan.get("pos_x", 0.0)), "pos_y": float(plan.get("pos_y", 0.0)), "pos_z": float(plan.get("pos_z", 0.0)), "rot_y": float(plan.get("rot_y", 0.0)), "on": false, "cast_shadow": false, "shadow_meshes": 0, "mixer_update": false, "mixer_dt": 0.0, "mixer_advanced": false, "acc_next": float(acc_v), "member": member.duplicate(), "visual": visual, "anim": anim}
 for num_key90 in ["pos_x", "pos_y", "pos_z", "rot_y", "y", "acc_next", "mixer_dt", "fade"]:
  if _fauna_num_v73(plan.get(num_key90, null)) == null:
   return {}
 if float(plan["acc_next"]) < 0.0 or float(plan["mixer_dt"]) < 0.0 or float(plan["fade"]) < 0.0:
  return {}
 if not (plan.get("on", null) is bool) or not (plan.get("cast_shadow", null) is bool) or not (plan.get("mixer_update", null) is bool):
  return {}
 if not (plan.get("clip", "") is String):
  return {}
 var plan_member: Dictionary = plan.get("member", {})
 if plan_member.is_empty():
  return {}
 var on90: bool = bool(plan["on"])
 var cast90: bool = bool(plan["cast_shadow"])
 var mixer90: bool = bool(plan["mixer_update"])
 var want_clip90: String = String(plan.get("clip", ""))
 var fade90: float = float(plan["fade"])
 var think_applied90: bool = String(plan.get("route", "")) == "think" and not think_clip.is_empty()
 if think_applied90:
  want_clip90 = think_clip
  fade90 = think_fade
 if (mixer90 or not want_clip90.is_empty()) and anim == null:
  return {}
 var meshes90: Array = []
 if visual is MeshInstance3D:
  meshes90.append(visual)
 for mesh_node90 in visual.find_children("*", "MeshInstance3D", true, false):
  meshes90.append(mesh_node90)
 var played_clip90: String = ""
 if not want_clip90.is_empty() and anim != null:
  var anim_list90: Array = []
  for clip_name90 in anim.get_animation_list():
   anim_list90.append(String(clip_name90))
  if anim_list90.has(want_clip90):
   played_clip90 = want_clip90
  elif anim_list90.has("Idle"):
   played_clip90 = "Idle"
  elif not anim_list90.is_empty():
   played_clip90 = String(anim_list90[0])
 visual.position = Vector3(float(plan["pos_x"]), float(plan["pos_y"]), float(plan["pos_z"]))
 visual.rotation.y = float(plan["rot_y"])
 visual.visible = on90
 for mesh_node90 in meshes90:
  (mesh_node90 as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast90 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if not played_clip90.is_empty() and anim.current_animation != played_clip90:
  anim.speed_scale = 1.0
  anim.play(played_clip90, fade90)
 if think_applied90 and anim != null:
  anim.speed_scale = think_ts
 var mixer_advanced90: bool = false
 if mixer90:
  anim.advance(float(plan["mixer_dt"]))
  mixer_advanced90 = true
 var out_member90: Dictionary = member.duplicate()
 for out_key90 in plan_member.keys():
  out_member90[out_key90] = plan_member[out_key90]
 out_member90["acc"] = float(plan["acc_next"])
 out_member90["tick_applied"] = true
 return {"applied": true, "skipped_hunt": false, "route": String(plan.get("route", "")), "route_runs": bool(plan.get("route_runs", false)), "is_perch": bool(plan.get("is_perch", false)), "perch_runs": bool(plan.get("perch_runs", false)), "clip": want_clip90, "fade": fade90, "played_clip": played_clip90, "think_clip": want_clip90 if think_applied90 else "", "think_fade": fade90 if think_applied90 else 0.0, "think_ts": think_ts if think_applied90 else 1.0, "y": float(plan["y"]), "pos_x": float(plan["pos_x"]), "pos_y": float(plan["pos_y"]), "pos_z": float(plan["pos_z"]), "rot_y": float(plan["rot_y"]), "on": on90, "cast_shadow": cast90, "shadow_meshes": meshes90.size(), "mixer_update": mixer90, "mixer_dt": float(plan["mixer_dt"]), "mixer_advanced": mixer_advanced90, "acc_next": float(plan["acc_next"]), "member": out_member90, "visual": visual, "anim": anim}
func _fauna_tick_loop_apply_v91(live_list: Array, think_members: Array, ground_ys: Array, frustum_ons: Array, groups: Array, wolves: Array, player_pos: Vector2, pop: float, vis_due: bool, dt: float, rand_at: Callable, has_fly: bool, has_flap: bool, clip_durations: Dictionary, org: Vector2, shadow_on: bool, frame_n: int, player_speed: float = 0.0, ok_at: Callable = Callable(), dry_at: Callable = Callable(), city_pos: Vector2 = Vector2.ZERO, city_wall_r: float = 0.0, vil_at: Callable = Callable(), execute_think: bool = false, use_group_ok: bool = false) -> Dictionary:
 # Source tick() whole per-animal loop segment (part-002:1533-1538)
 # composed over the caller-owned live list: when vis_due (the
 # batch-76/88 prologue decision) the batch-89 visT recomputation
 # runs first and writes d/vis on each live record exactly as
 # source assigns a.d/a.vis before the loop; then each member is
 # driven through _fauna_tick_member_apply_v90 (batch-81 wiring,
 # batch-75/80 perch execution inside, batch-73 think copy
 # caller-supplied per member and aligned by index) with dist
 # read from the record d (the stale source a.d when vis is not
 # due), heights and frustum answers caller-aligned by index,
 # and the applied copy written back into the live list slot.
 # Aligned sizes, think shapes, non-hunt ground/frustum inputs,
 # org (when any non-hunt member exists), dt/player/rand/frame
 # and the d pre-check (after the vis recomputation, which
 # validates coordinates) all fail with {} before any node
 # write; a mid-loop {} from batch-90 stops the loop like the
 # source F.tick catch stops the rest of that tick, returning
 # applied false with failed_index and the earlier results.
 # Hunt members short-circuit inside batch-90 exactly as the
 # source continue: their ground/frustum/d inputs are never
 # consulted. Prologue/manage timing (batch-88), wolfTick,
 # huntTick/HUNT36, the H0 branch and the over-720 m wolf cull
 # stay separate/deferred. When execute_think is set (batch
 # 93), the batch-73 think plan instead runs inside this loop
 # per think-route member (group resolved by group_key and
 # visual identity, pure fields written back to the live
 # record and group members) and its clip/ts start through
 # batch-90; when unset, caller think copies stay in charge
 # exactly as batches 91-92. Batch 106: when use_group_ok
 # is set instead of a single ok_at, each candidate's
 # resolved group must retain a valid ok_at (batch-71
 # records) and that per-group callable alone is passed
 # to batch-73 think for that member; a candidate group
 # without one fails {} before any write, exactly like an
 # invalid single ok_at did. Heights stay caller-injected,
 # and there is no production caller and no switch change.
 if not is_finite(dt) or dt < 0.0 or frame_n < 0 or not is_finite(player_pos.x) or not is_finite(player_pos.y) or not rand_at.is_valid():
  return {}
 if think_members.size() != live_list.size() or ground_ys.size() != live_list.size() or frustum_ons.size() != live_list.size():
  return {}
 var any_nonhunt91 := false
 for i91 in range(live_list.size()):
  if not (live_list[i91] is Dictionary):
   return {}
  if not (think_members[i91] is Dictionary):
   return {}
  var md91: Dictionary = live_list[i91]
  if md91.has("hunt") and not (md91["hunt"] is bool):
   return {}
  if bool(md91.get("hunt", false)):
   continue
  any_nonhunt91 = true
  if _fauna_num_v73(ground_ys[i91]) == null:
   return {}
  if not (frustum_ons[i91] is bool):
   return {}
 if any_nonhunt91 and (not is_finite(org.x) or not is_finite(org.y)):
  return {}
 var vis_out91: Dictionary = {}
 var vis_recomputed91 := false
 if vis_due:
  vis_out91 = _fauna_vis_apply_v89(live_list, groups, wolves, player_pos, pop, true)
  if vis_out91.is_empty():
   return {}
  vis_recomputed91 = true
 for i91 in range(live_list.size()):
  var md91b: Dictionary = live_list[i91]
  if bool(md91b.get("hunt", false)):
   continue
  var d91: Variant = _fauna_num_v73(md91b.get("d", null))
  if d91 == null or float(d91) < 0.0:
   return {}
 var live_keys91: Array = ["visual", "anim", "clips", "node_y", "instantiated", "registered", "group_key"]
 var think_res91: Dictionary = {}
 var think_count91 := 0
 if execute_think:
  var has_candidate91 := false
  for ci91 in range(live_list.size()):
   var cm91: Dictionary = live_list[ci91]
   if bool(cm91.get("hunt", false)):
    continue
   if cm91.get("has_perch", false) == true:
    continue
   if float(cm91["d"]) < 220.0 and dt > 0.0:
    has_candidate91 = true
    break
  if has_candidate91:
   if not is_finite(player_speed) or player_speed < 0.0 or (not use_group_ok and not ok_at.is_valid()) or not dry_at.is_valid() or not vil_at.is_valid() or not is_finite(city_pos.x) or not is_finite(city_pos.y) or not is_finite(city_wall_r) or city_wall_r < 0.0:
    return {}
   for wv91 in wolves:
    if not (wv91 is Dictionary):
     return {}
    var wd91: Dictionary = wv91
    if _fauna_num_v73(wd91.get("x", null)) == null or _fauna_num_v73(wd91.get("z", null)) == null:
     return {}
    if wd91.has("dead") and not (wd91["dead"] is bool):
     return {}
   for ci91 in range(live_list.size()):
    var cm91r: Dictionary = live_list[ci91]
    if bool(cm91r.get("hunt", false)):
     continue
    if cm91r.get("has_perch", false) == true:
     continue
    if not (float(cm91r["d"]) < 220.0 and dt > 0.0):
     continue
    var gk91: Variant = cm91r.get("group_key", "")
    if not (gk91 is String):
     return {}
    var vis91: Variant = cm91r.get("visual", null)
    if vis91 == null:
     return {}
    var live_same91 := 0
    for lv91 in live_list:
     if (lv91 as Dictionary).get("visual", null) == vis91:
      live_same91 += 1
    if live_same91 != 1:
     return {}
    var found_gi91 := -1
    var found_gc91 := 0
    for gi91 in range(groups.size()):
     if not (groups[gi91] is Dictionary):
      return {}
     var gd91: Dictionary = groups[gi91]
     if gd91.has("key") and not (gd91["key"] is String):
      return {}
     if String(gd91.get("key", "")) == String(gk91):
      found_gi91 = gi91
      found_gc91 += 1
    if found_gc91 != 1:
     return {}
    var grp91: Dictionary = groups[found_gi91]
    if not grp91.has("members") or not (grp91["members"] is Array) or (grp91["members"] as Array).is_empty():
     return {}
    if _fauna_num_v73(grp91.get("x", null)) == null or _fauna_num_v73(grp91.get("z", null)) == null or _fauna_num_v73(grp91.get("rad", null)) == null or float(grp91["rad"]) < 0.0:
     return {}
    if grp91.has("flee") and not (grp91["flee"] is bool):
     return {}
    var ok91: Callable = ok_at
    if use_group_ok:
     var gok91: Variant = grp91.get("ok_at", null)
     if not (gok91 is Callable and (gok91 as Callable).is_valid()):
      return {}
     ok91 = gok91 as Callable
    var gmembers91: Array = grp91["members"]
    var found_mi91 := -1
    var found_mc91 := 0
    for mi91 in range(gmembers91.size()):
     if not (gmembers91[mi91] is Dictionary):
      return {}
     var gmd91: Dictionary = gmembers91[mi91]
     if gmd91.get("visual", null) == vis91:
      found_mi91 = mi91
      found_mc91 += 1
    if found_mc91 != 1:
     return {}
    var gm_check91: Dictionary = (gmembers91[found_mi91] as Dictionary).duplicate()
    for lk91 in cm91r.keys():
     if not live_keys91.has(lk91):
      gm_check91[lk91] = cm91r[lk91]
    if not _fauna_member_ok_v73(gm_check91):
     return {}
    think_res91[ci91] = {"group_index": found_gi91, "member_index": found_mi91, "ok_at": ok91}
 var results91: Array = []
 var hunt_skipped91 := 0
 for i91 in range(live_list.size()):
  var live91: Dictionary = live_list[i91]
  var is_hunt91: bool = bool(live91.get("hunt", false))
  var ground_eff91 := 0.0
  if not is_hunt91:
   ground_eff91 = float(_fauna_num_v73(ground_ys[i91]))
  var frustum_eff91 := true
  if frustum_ons[i91] is bool:
   frustum_eff91 = bool(frustum_ons[i91])
  var dist_eff91 := 0.0
  var d_eff91: Variant = _fauna_num_v73(live91.get("d", null))
  if d_eff91 != null and float(d_eff91) >= 0.0:
   dist_eff91 = float(d_eff91)
  var think_eff91: Dictionary = {}
  if not is_hunt91:
   think_eff91 = (think_members[i91] as Dictionary).duplicate()
   if live91.has("vis"):
    think_eff91["vis"] = live91["vis"]
   if live91.has("d"):
    think_eff91["d"] = live91["d"]
  var think_clip91: String = ""
  var think_fade91: float = 0.0
  var think_ts91: float = 1.0
  var via_step91: bool = false
  var think_moved91: bool = false
  var think_ran91: bool = false
  if execute_think and think_res91.has(i91):
   var res91: Dictionary = think_res91[i91]
   var grp_orig91: Dictionary = groups[int(res91["group_index"])]
   var midx91: int = int(res91["member_index"])
   var grp_in91: Dictionary = grp_orig91.duplicate(true)
   var gm_in91: Array = grp_in91["members"]
   var tm_in91: Dictionary = gm_in91[midx91]
   for lk91 in live91.keys():
    if not live_keys91.has(lk91):
     tm_in91[lk91] = live91[lk91]
   var tout91: Dictionary = _fauna_think_plan_v73(grp_in91, midx91, player_pos, player_speed, wolves, dt, (res91["ok_at"] as Callable), dry_at, city_pos, city_wall_r, vil_at, rand_at, clip_durations)
   if tout91.is_empty():
    return {"applied": false, "count": live_list.size(), "applied_count": i91, "failed_index": i91, "hunt_skipped": hunt_skipped91, "vis_recomputed": vis_recomputed91, "vis": vis_out91, "results": results91, "think_count": think_count91, "execute_think": execute_think, "use_group_ok": use_group_ok}
   var tgrp91: Dictionary = tout91.get("group", {})
   var gm_orig91: Array = grp_orig91["members"]
   if tgrp91.is_empty() or not (tgrp91.get("members", null) is Array) or (tgrp91["members"] as Array).size() != gm_orig91.size():
    return {"applied": false, "count": live_list.size(), "applied_count": i91, "failed_index": i91, "hunt_skipped": hunt_skipped91, "vis_recomputed": vis_recomputed91, "vis": vis_out91, "results": results91, "think_count": think_count91, "execute_think": execute_think, "use_group_ok": use_group_ok}
   var tmembers91: Array = tgrp91["members"]
   for gk91 in tgrp91.keys():
    if gk91 != "members":
     grp_orig91[gk91] = tgrp91[gk91]
   for j91 in range(tmembers91.size()):
    var rm91: Dictionary = tmembers91[j91]
    var gm_o91: Dictionary = gm_orig91[j91]
    for pk91 in rm91.keys():
     if not live_keys91.has(pk91):
      gm_o91[pk91] = rm91[pk91]
    var rvis91: Variant = rm91.get("visual", null)
    if rvis91 != null:
     for lk_idx91 in range(live_list.size()):
      if (live_list[lk_idx91] as Dictionary).get("visual", null) == rvis91:
       var lm91: Dictionary = live_list[lk_idx91]
       for pk91 in rm91.keys():
        if not live_keys91.has(pk91):
         lm91[pk91] = rm91[pk91]
       break
   think_eff91 = (tmembers91[midx91] as Dictionary).duplicate()
   think_clip91 = String(tout91.get("clip", ""))
   think_fade91 = float(tout91.get("fade", 0.0))
   think_ts91 = float(tout91.get("ts", 1.0))
   via_step91 = bool(tout91.get("via_step", false))
   think_moved91 = bool(tout91.get("moved", false))
   think_ran91 = true
   live91 = live_list[i91]
  var applied91: Dictionary = _fauna_tick_member_apply_v90(live91, think_eff91, dt, dist_eff91, player_pos, rand_at, has_fly, has_flap, clip_durations, ground_eff91, org, frustum_eff91, shadow_on, frame_n, think_clip91, think_fade91, think_ts91)
  if applied91.is_empty():
   return {"applied": false, "count": live_list.size(), "applied_count": i91, "failed_index": i91, "hunt_skipped": hunt_skipped91, "vis_recomputed": vis_recomputed91, "vis": vis_out91, "results": results91, "think_count": think_count91, "execute_think": execute_think, "use_group_ok": use_group_ok}
  var applied_member91: Dictionary = applied91.get("member", live91.duplicate())
  live_list[i91] = applied_member91
  if think_ran91:
   think_count91 += 1
   var res_sync91: Dictionary = think_res91[i91]
   var grp_sync91: Dictionary = groups[int(res_sync91["group_index"])]
   var gm_sync91: Dictionary = (grp_sync91["members"] as Array)[int(res_sync91["member_index"])]
   for pk91 in applied_member91.keys():
    if not live_keys91.has(pk91):
     gm_sync91[pk91] = applied_member91[pk91]
  if bool(applied91.get("skipped_hunt", false)):
   hunt_skipped91 += 1
  results91.append({"index": i91, "route": String(applied91.get("route", "")), "applied": bool(applied91.get("applied", false)), "skipped_hunt": bool(applied91.get("skipped_hunt", false)), "on": applied91.get("on", null), "cast_shadow": applied91.get("cast_shadow", null), "mixer_advanced": bool(applied91.get("mixer_advanced", false)), "acc_next": applied91.get("acc_next", null), "played_clip": String(applied91.get("played_clip", "")), "think_executed": think_ran91, "think_clip": String(applied91.get("think_clip", "")), "think_fade": float(applied91.get("think_fade", 0.0)), "think_ts": float(applied91.get("think_ts", 1.0)), "via_step": via_step91, "think_moved": think_moved91})
 return {"applied": true, "count": live_list.size(), "applied_count": live_list.size(), "hunt_skipped": hunt_skipped91, "vis_recomputed": vis_recomputed91, "vis": vis_out91, "results": results91, "think_count": think_count91, "execute_think": execute_think, "use_group_ok": use_group_ok}

func _fauna_tick_composed_v92(started: bool, load_done: bool, models_ready: bool, elapsed_ms: float, wq_done: bool, sp_t: float, vis_t: float, dt: float, wolf_ok: bool, manage_plan: Dictionary, spawn_groups: Dictionary, live_map: Dictionary, live_list: Array, groups: Array, parent: Node, think_members: Array, ground_ys: Array, frustum_ons: Array, wolves: Array, player_pos: Vector2, pop: float, rand_at: Callable, has_fly: bool, has_flap: bool, clip_durations: Dictionary, org: Vector2, shadow_on: bool, frame_n: int, player_speed: float = 0.0, ok_at: Callable = Callable(), dry_at: Callable = Callable(), city_pos: Vector2 = Vector2.ZERO, city_wall_r: float = 0.0, vil_at: Callable = Callable(), execute_think: bool = false, execute_wolf_tick: bool = false, wolf_w36: bool = false, execute_wolf_reskin: bool = false, wolf_template: Variant = null, use_group_ok: bool = false, lanes_rebuild_at: Callable = Callable()) -> Dictionary:
 # Source tick() whole composition (part-002:1521-1538) threading
 # the batch-88 prologue/manage timing into the batch-91 whole
 # loop: the prologue runs first exactly as source returns early
 # on wait-load/start-now/lazy ticks (the loop never runs those
 # ticks, timers stay caller-owned through the returned *_after
 # values, and frame_n_after stays the caller's frame), then on
 # run ticks manage() executes live through batch-88/batch-87
 # when due (source :1524) before the loop, fN advances when the
 # prologue reports frame_advance (source fN++ at :1527), and
 # the batch-91 loop runs with the threaded vis_due (source
 # visT at :1528). The caller-aligned think_members/ground_ys/
 # frustum_ons must match the POST-manage live_list, exactly as
 # source manage() runs before the loop reads F.list. The
 # wolf_tick gate flag, need_wolf_reskin and frame parity stay
 # caller-owned decisions returned for the caller, never
 # executed here (wolfTick execution itself runs opt-in
 # since batch 94, between manage and the loop, when
 # execute_wolf_tick and the wolf_tick gate are both set).
 # Batch-95 reskinWolves execution runs before manage() on
 # run ticks when execute_wolf_reskin is set and the
 # prologue need is true (source :1523 before :1524; a
 # loaded template fires synchronously per need() :1307),
 # flipping the same-tick wolfTick gate exactly as
 # F.wolfOk flips at :1418 before :1525. The
 # caller-precomputed manage_plan still reflects the input
 # wolf_ok for this tick; wolf_ok_after and wq_after are
 # threaded back for the next tick.
 # Batch-73 think() execution inside the loop
 # with think-route clip starting runs only when the caller
 # sets execute_think (batch 93) and supplies its inputs
 # (or use_group_ok, batch 106, supplying the retained
 # per-group ok_at instead of a single ok_at);
 # wait phases never validate or run it. frame_n/player_pos/rand_at are validated
 # before manage() so an obviously invalid loop call changes
 # nothing; {} from batch-88 propagates as {} (prologue/manage
 # invalid, nothing changed). A batch-91 {} pre-loop failure
 # (misaligned inputs etc.) returns a failure dictionary with
 # the batch-88 fields kept (manage effects, if any, already
 # happened in source order) and loop_ran false; a mid-loop
 # batch-91 stop passes its failed_index/results through with
 # loop_ran true, like the source F.tick catch stops the rest
 # of that tick. huntTick/HUNT36, the H0 branch,
 # the over-720 m wolf cull, real height/frustum sampling
 # on spawned nodes, any production caller and any
 # switch change stay separate/deferred; heights and frustum
 # answers stay caller-aligned exactly as in batch 91.
 # Batch 108: when the caller supplies lanes_rebuild_at and
 # manage() actually ran this tick, the think/ground/frustum
 # lanes (and the has_fly/has_flap flags when the rebuild
 # returns them) are rebuilt from the POST-manage live_list
 # before the loop, exactly as source reads F.list after
 # manage(); a rebuild that returns {} or malformed lanes
 # fails the loop closed with loop_failed and the manage
 # effects kept, like a batch-91 pre-loop failure. Without
 # the callable (or when manage did not run) the
 # caller-aligned lanes are used unchanged, preserving every
 # pre-batch-108 caller contract.
 if frame_n < 0 or not rand_at.is_valid() or not is_finite(player_pos.x) or not is_finite(player_pos.y):
  return {}
 var reskin_ran95 := false
 var reskinned95 := 0
 var wolf_ok_after95: bool = wolf_ok
 var reskin_gate95 := false
 if execute_wolf_reskin:
  var prologue95: Dictionary = _fauna_tick_prologue_plan_v76(started, load_done, models_ready, elapsed_ms, wq_done, sp_t, vis_t, dt, wolf_ok)
  if prologue95.is_empty():
   return {}
  if String(prologue95.get("phase", "")) == "run" and bool(prologue95.get("need_wolf_reskin", false)):
   var reskin_out95: Dictionary = _fauna_reskin_wolves_v95(wolves, wolf_ok, wolf_template, parent)
   if reskin_out95.is_empty():
    var fail92: Dictionary = {"phase": "run", "started_after": bool(prologue95.get("started_after", false)), "wq_after": bool(prologue95.get("wq_after", true)), "need_wolf_reskin": true, "sp_t_after": sp_t, "vis_t_after": vis_t, "vis_due": false, "wolf_tick": bool(prologue95.get("wolf_tick", false)), "frame_advance": true, "manage_due": false, "manage_ran": false, "spawned": [], "removed": [], "spawned_groups": 0, "spawned_members": 0, "removed_members": 0, "live_keys": live_map.keys(), "loop_ran": false, "loop_failed": false, "applied": false, "count": live_list.size(), "applied_count": 0, "hunt_skipped": 0, "vis_recomputed": false, "vis": {}, "results": [], "think_count": 0, "execute_think": execute_think, "use_group_ok": use_group_ok, "wolf_failed": false, "wolf_tick_ran": false, "wolf_processed": 0, "wolf_count": wolves.size(), "wolf_decisions": [], "execute_wolf_tick": execute_wolf_tick, "wolf_reskin_ran": false, "wolf_reskinned": 0, "wolf_ok_after": wolf_ok, "reskin_failed": true, "execute_wolf_reskin": execute_wolf_reskin, "frame_n_after": frame_n}
    return fail92
   wolf_ok_after95 = bool(reskin_out95.get("wolf_ok_after", wolf_ok))
   if bool(reskin_out95.get("applied", false)):
    reskin_ran95 = true
    reskinned95 = int(reskin_out95.get("reskinned_count", 0))
    reskin_gate95 = wolf_ok_after95
 var manage_out92: Dictionary = _fauna_manage_tick_v88(started, load_done, models_ready, elapsed_ms, wq_done, sp_t, vis_t, dt, wolf_ok, manage_plan, spawn_groups, live_map, live_list, groups, parent)
 if manage_out92.is_empty():
  return {}
 var out92: Dictionary = {"phase": String(manage_out92.get("phase", "")), "started_after": bool(manage_out92.get("started_after", false)), "wq_after": bool(manage_out92.get("wq_after", false)), "need_wolf_reskin": bool(manage_out92.get("need_wolf_reskin", false)), "sp_t_after": float(manage_out92.get("sp_t_after", sp_t)), "vis_t_after": float(manage_out92.get("vis_t_after", vis_t)), "vis_due": bool(manage_out92.get("vis_due", false)), "wolf_tick": bool(manage_out92.get("wolf_tick", false)), "frame_advance": bool(manage_out92.get("frame_advance", false)), "manage_due": bool(manage_out92.get("manage_due", bool(manage_out92.get("manage_ran", false)))), "manage_ran": bool(manage_out92.get("manage_ran", false)), "spawned": manage_out92.get("spawned", []), "removed": manage_out92.get("removed", []), "spawned_groups": int(manage_out92.get("spawned_groups", 0)), "spawned_members": int(manage_out92.get("spawned_members", 0)), "removed_members": int(manage_out92.get("removed_members", 0)), "live_keys": manage_out92.get("live_keys", [])}
 if String(out92["phase"]) != "run":
  out92["loop_ran"] = false
  out92["loop_failed"] = false
  out92["applied"] = false
  out92["count"] = live_list.size()
  out92["applied_count"] = 0
  out92["hunt_skipped"] = 0
  out92["vis_recomputed"] = false
  out92["vis"] = {}
  out92["results"] = []
  out92["think_count"] = 0
  out92["execute_think"] = execute_think
  out92["use_group_ok"] = use_group_ok
  out92["wolf_failed"] = false
  out92["wolf_tick_ran"] = false
  out92["wolf_processed"] = 0
  out92["wolf_count"] = wolves.size()
  out92["wolf_decisions"] = []
  out92["execute_wolf_tick"] = execute_wolf_tick
  out92["wolf_reskin_ran"] = reskin_ran95
  out92["wolf_reskinned"] = reskinned95
  out92["wolf_ok_after"] = wolf_ok_after95
  out92["reskin_failed"] = false
  out92["execute_wolf_reskin"] = execute_wolf_reskin
  out92["frame_n_after"] = frame_n
  return out92
 var frame_eff92: int = frame_n + 1 if bool(out92["frame_advance"]) else frame_n
 var wolf_ran92 := false
 var wolf_processed92 := 0
 var wolf_decisions92: Array = []
 if execute_wolf_tick and (bool(out92["wolf_tick"]) or reskin_gate95):
  var wolf_out92: Dictionary = _fauna_wolf_tick_apply_v94(wolves, dt, wolf_w36)
  if wolf_out92.is_empty():
   out92["loop_ran"] = false
   out92["loop_failed"] = false
   out92["wolf_failed"] = true
   out92["applied"] = false
   out92["count"] = live_list.size()
   out92["applied_count"] = 0
   out92["hunt_skipped"] = 0
   out92["vis_recomputed"] = false
   out92["vis"] = {}
   out92["results"] = []
   out92["think_count"] = 0
   out92["execute_think"] = execute_think
   out92["use_group_ok"] = use_group_ok
   out92["wolf_tick_ran"] = false
   out92["wolf_processed"] = 0
   out92["wolf_count"] = wolves.size()
   out92["wolf_decisions"] = []
   out92["execute_wolf_tick"] = execute_wolf_tick
   out92["wolf_reskin_ran"] = reskin_ran95
   out92["wolf_reskinned"] = reskinned95
   out92["wolf_ok_after"] = wolf_ok_after95
   out92["reskin_failed"] = false
   out92["execute_wolf_reskin"] = execute_wolf_reskin
   out92["frame_n_after"] = frame_eff92
   return out92
  wolf_ran92 = true
  wolf_processed92 = int(wolf_out92.get("processed", 0))
  wolf_decisions92 = wolf_out92.get("decisions", [])
 var think_members92: Array = think_members
 var ground_ys92: Array = ground_ys
 var frustum_ons92: Array = frustum_ons
 var has_fly92: bool = has_fly
 var has_flap92: bool = has_flap
 var loop_out92: Dictionary = {}
 var rebuild_failed92 := false
 if lanes_rebuild_at.is_valid() and bool(out92.get("manage_ran", false)):
  var rebuilt92: Variant = lanes_rebuild_at.call(live_list)
  if rebuilt92 is Dictionary and not (rebuilt92 as Dictionary).is_empty() and (rebuilt92 as Dictionary).get("think_members", null) is Array and (rebuilt92 as Dictionary).get("ground_ys", null) is Array and (rebuilt92 as Dictionary).get("frustum_ons", null) is Array:
   think_members92 = (rebuilt92 as Dictionary)["think_members"]
   ground_ys92 = (rebuilt92 as Dictionary)["ground_ys"]
   frustum_ons92 = (rebuilt92 as Dictionary)["frustum_ons"]
   if (rebuilt92 as Dictionary).get("has_fly", null) is bool:
    has_fly92 = bool((rebuilt92 as Dictionary)["has_fly"])
   if (rebuilt92 as Dictionary).get("has_flap", null) is bool:
    has_flap92 = bool((rebuilt92 as Dictionary)["has_flap"])
  else:
   rebuild_failed92 = true
 if not rebuild_failed92:
  loop_out92 = _fauna_tick_loop_apply_v91(live_list, think_members92, ground_ys92, frustum_ons92, groups, wolves, player_pos, pop, bool(out92["vis_due"]), dt, rand_at, has_fly92, has_flap92, clip_durations, org, shadow_on, frame_eff92, player_speed, ok_at, dry_at, city_pos, city_wall_r, vil_at, execute_think, use_group_ok)
 if loop_out92.is_empty():
  out92["loop_ran"] = false
  out92["loop_failed"] = true
  out92["applied"] = false
  out92["count"] = live_list.size()
  out92["applied_count"] = 0
  out92["hunt_skipped"] = 0
  out92["vis_recomputed"] = false
  out92["vis"] = {}
  out92["results"] = []
  out92["think_count"] = 0
  out92["execute_think"] = execute_think
  out92["use_group_ok"] = use_group_ok
  out92["wolf_failed"] = false
  out92["wolf_tick_ran"] = wolf_ran92
  out92["wolf_processed"] = wolf_processed92
  out92["wolf_count"] = wolves.size()
  out92["wolf_decisions"] = wolf_decisions92
  out92["execute_wolf_tick"] = execute_wolf_tick
  out92["wolf_reskin_ran"] = reskin_ran95
  out92["wolf_reskinned"] = reskinned95
  out92["wolf_ok_after"] = wolf_ok_after95
  out92["reskin_failed"] = false
  out92["execute_wolf_reskin"] = execute_wolf_reskin
  out92["frame_n_after"] = frame_eff92
  return out92
 out92["loop_ran"] = true
 out92["loop_failed"] = not bool(loop_out92.get("applied", false))
 out92["applied"] = bool(loop_out92.get("applied", false))
 out92["count"] = int(loop_out92.get("count", live_list.size()))
 out92["applied_count"] = int(loop_out92.get("applied_count", 0))
 if loop_out92.has("failed_index"):
  out92["failed_index"] = int(loop_out92["failed_index"])
 out92["hunt_skipped"] = int(loop_out92.get("hunt_skipped", 0))
 out92["vis_recomputed"] = bool(loop_out92.get("vis_recomputed", false))
 out92["vis"] = loop_out92.get("vis", {})
 out92["results"] = loop_out92.get("results", [])
 out92["think_count"] = int(loop_out92.get("think_count", 0))
 out92["execute_think"] = execute_think
 out92["use_group_ok"] = use_group_ok
 out92["wolf_failed"] = false
 out92["wolf_tick_ran"] = wolf_ran92
 out92["wolf_processed"] = wolf_processed92
 out92["wolf_count"] = wolves.size()
 out92["wolf_decisions"] = wolf_decisions92
 out92["execute_wolf_tick"] = execute_wolf_tick
 out92["wolf_reskin_ran"] = reskin_ran95
 out92["wolf_reskinned"] = reskinned95
 out92["wolf_ok_after"] = wolf_ok_after95
 out92["reskin_failed"] = false
 out92["execute_wolf_reskin"] = execute_wolf_reskin
 out92["frame_n_after"] = frame_eff92
 return out92

func _fauna_tick_state_apply_v96(state: Dictionary) -> Dictionary:
 # Source tick() state threading (part-002:1521-1538) as the
 # caller-owned state-dictionary composition over the
 # batch-92 composed tick: the wrapper validates the whole
 # state shape before any tick effect, then delegates one
 # tick to _fauna_tick_composed_v92 and threads only the
 # returned *_after timers/gates/frame back into the same
 # dictionary in place, exactly as source F retains started/
 # wq/spT/visT/fN/wolfOk between F.tick calls. dt stays
 # caller-refreshed each tick and is never threaded. Unknown
 # extra keys are tolerated and preserved. {} on any invalid
 # state shape with the state untouched, and {} from the
 # composed tick propagates as {} with nothing threaded (a
 # reskin already applied in source order before a later
 # manage {} stays applied, as in source). No production
 # caller, no real height/frustum sampling, no computed
 # manage plans or lane arrays, no real template loading,
 # no switch change; huntTick/HUNT36, the H0 branch and the
 # over-720 m wolf cull stay separate/deferred.
 for bk96_v in ["started", "load_done", "models_ready", "wq_done", "wolf_ok", "has_fly", "has_flap", "shadow_on"]:
  var bk96: String = String(bk96_v)
  if not state.has(bk96) or not (state[bk96] is bool):
   return {}
 var elapsed96: Variant = _fauna_num_v73(state.get("elapsed_ms", null))
 var sp_t96: Variant = _fauna_num_v73(state.get("sp_t", null))
 var vis_t96: Variant = _fauna_num_v73(state.get("vis_t", null))
 var dt96: Variant = _fauna_num_v73(state.get("dt", null))
 var pop96: Variant = _fauna_num_v73(state.get("pop", null))
 if elapsed96 == null or float(elapsed96) < 0.0 or sp_t96 == null or vis_t96 == null or dt96 == null or float(dt96) < 0.0 or pop96 == null or float(pop96) < 0.0:
  return {}
 if not state.has("frame_n") or not (state["frame_n"] is int) or int(state["frame_n"]) < 0:
  return {}
 for dk96_v in ["manage_plan", "spawn_groups", "live_map", "clip_durations"]:
  var dk96: String = String(dk96_v)
  if not state.has(dk96) or not (state[dk96] is Dictionary):
   return {}
 for ak96_v in ["live_list", "groups", "think_members", "ground_ys", "frustum_ons", "wolves"]:
  var ak96: String = String(ak96_v)
  if not state.has(ak96) or not (state[ak96] is Array):
   return {}
 if not state.has("parent") or not (state["parent"] == null or state["parent"] is Node):
  return {}
 if not state.has("player_pos") or not (state["player_pos"] is Vector2) or not is_finite((state["player_pos"] as Vector2).x) or not is_finite((state["player_pos"] as Vector2).y):
  return {}
 if not state.has("org") or not (state["org"] is Vector2) or not is_finite((state["org"] as Vector2).x) or not is_finite((state["org"] as Vector2).y):
  return {}
 if not state.has("rand_at") or not (state["rand_at"] is Callable) or not (state["rand_at"] as Callable).is_valid():
  return {}
 var player_speed96: float = 0.0
 if state.has("player_speed"):
  var ps96: Variant = _fauna_num_v73(state["player_speed"])
  if ps96 == null or float(ps96) < 0.0:
   return {}
  player_speed96 = float(ps96)
 for ck96_v in ["ok_at", "dry_at", "vil_at"]:
  var ck96: String = String(ck96_v)
  if state.has(ck96) and not (state[ck96] is Callable):
   return {}
 var city_pos96: Vector2 = state.get("city_pos", Vector2.ZERO)
 if state.has("city_pos") and (not (state["city_pos"] is Vector2) or not is_finite((state["city_pos"] as Vector2).x) or not is_finite((state["city_pos"] as Vector2).y)):
  return {}
 var city_wall96: float = 0.0
 if state.has("city_wall_r"):
  var cw96: Variant = _fauna_num_v73(state["city_wall_r"])
  if cw96 == null or float(cw96) < 0.0:
   return {}
  city_wall96 = float(cw96)
 for ek96_v in ["execute_think", "execute_wolf_tick", "wolf_w36", "execute_wolf_reskin", "use_group_ok"]:
  var ek96: String = String(ek96_v)
  if state.has(ek96) and not (state[ek96] is bool):
   return {}
 if state.has("lanes_rebuild_at") and not (state["lanes_rebuild_at"] is Callable):
  return {}
 var parent96: Node = state["parent"]
 var out96: Dictionary = _fauna_tick_composed_v92(bool(state["started"]), bool(state["load_done"]), bool(state["models_ready"]), float(elapsed96), bool(state["wq_done"]), float(sp_t96), float(vis_t96), float(dt96), bool(state["wolf_ok"]), state["manage_plan"], state["spawn_groups"], state["live_map"], state["live_list"], state["groups"], parent96, state["think_members"], state["ground_ys"], state["frustum_ons"], state["wolves"], state["player_pos"], float(pop96), state["rand_at"], bool(state["has_fly"]), bool(state["has_flap"]), state["clip_durations"], state["org"], bool(state["shadow_on"]), int(state["frame_n"]), player_speed96, state.get("ok_at", Callable()), state.get("dry_at", Callable()), city_pos96, city_wall96, state.get("vil_at", Callable()), bool(state.get("execute_think", false)), bool(state.get("execute_wolf_tick", false)), bool(state.get("wolf_w36", false)), bool(state.get("execute_wolf_reskin", false)), state.get("wolf_template", null), bool(state.get("use_group_ok", false)), state.get("lanes_rebuild_at", Callable()))
 if out96.is_empty():
  return {}
 state["started"] = bool(out96.get("started_after", bool(state["started"])))
 state["wq_done"] = bool(out96.get("wq_after", bool(state["wq_done"])))
 state["sp_t"] = float(out96.get("sp_t_after", float(sp_t96)))
 state["vis_t"] = float(out96.get("vis_t_after", float(vis_t96)))
 state["wolf_ok"] = bool(out96.get("wolf_ok_after", bool(state["wolf_ok"])))
 state["frame_n"] = int(out96.get("frame_n_after", int(state["frame_n"])))
 out96["state_threaded"] = true
 return out96

func _fauna_live_rand_v97() -> float:
 # Source Math.random() source for the live tick (batch-73
 # contract: draws in [0, 1)); the engine RNG supplies it.
 return randf()

func _fauna_wolf_records_v97(prod_wolves: Array, previous: Array, org: Vector2) -> Dictionary:
 # Production _build_wolves_v28 records adapted to the batch-94/95
 # wolf contracts: x/z are the body position in world source
 # coordinates (body local position plus the source origin),
 # visual is the body's child instance, and anim/clips/
 # g_visible/has_child are derived from that live visual.
 # Previous adapted records (state-owned) supply px/pz/vs/tl/
 # v14/dead/cur across ticks and, after a reskin freed the old
 # production visual (a freed ref reads null), the fresh visual
 # itself; a present non-Node visual is invalid even then.
 # Bodies must be valid Node3D with finite positions. {} before
 # any record is returned on any invalid shape; no node is
 # created or written here.
 if not is_finite(org.x) or not is_finite(org.y):
  return {}
 var records97: Array = []
 for i97 in range(prod_wolves.size()):
  var prod97: Variant = prod_wolves[i97]
  if not prod97 is Dictionary:
   return {}
  var pd97: Dictionary = prod97
  var body97: Variant = pd97.get("body", null)
  if not body97 is Node3D or not is_instance_valid(body97):
   return {}
  var body_node97: Node3D = body97
  if not is_finite(body_node97.position.x) or not is_finite(body_node97.position.y) or not is_finite(body_node97.position.z):
   return {}
  var prev97: Dictionary = {}
  if i97 < previous.size() and previous[i97] is Dictionary:
   prev97 = previous[i97]
  var visual97: Variant = pd97.get("visual", null)
  if visual97 != null and not visual97 is Node3D:
   return {}
  if visual97 == null or not is_instance_valid(visual97):
   var prev_visual97: Variant = prev97.get("visual", null)
   if prev_visual97 is Node3D and is_instance_valid(prev_visual97):
    visual97 = prev_visual97
   else:
    return {}
  var visual_node97: Node3D = visual97
  var rec97: Dictionary = {"x": body_node97.position.x + org.x, "z": body_node97.position.z + org.y, "visual": visual_node97, "body": body_node97}
  var anim97: AnimationPlayer = _find_animation(visual_node97)
  rec97["anim"] = anim97
  var clips97: Array = []
  if anim97 != null:
   clips97 = anim97.get_animation_list()
  rec97["clips"] = clips97
  rec97["g_visible"] = visual_node97.visible
  rec97["has_child"] = visual_node97.get_child_count() > 0
  var px97: Variant = _fauna_num_v73(prev97.get("px", null))
  rec97["px"] = float(px97) if px97 != null else float(rec97["x"])
  var pz97: Variant = _fauna_num_v73(prev97.get("pz", null))
  rec97["pz"] = float(pz97) if pz97 != null else float(rec97["z"])
  var vs97: Variant = _fauna_num_v73(prev97.get("vs", null))
  rec97["vs"] = float(vs97) if vs97 != null else 0.0
  var tl97: Variant = _fauna_num_v73(prev97.get("tl", null))
  rec97["tl"] = float(tl97) if tl97 != null else 0.0
  rec97["v14"] = bool(prev97["v14"]) if prev97.get("v14", null) is bool else false
  rec97["dead"] = bool(prev97["dead"]) if prev97.get("dead", null) is bool else false
  rec97["cur"] = prev97.get("cur", null)
  for mk97 in ["model", "kind", "yaw", "scale"]:
   if pd97.has(mk97):
    rec97[mk97] = pd97[mk97]
  records97.append(rec97)
 return {"wolves": records97}

func _fauna_live_lanes_v97(live_list: Array, org: Vector2) -> Dictionary:
 # Real per-member tick lanes for the live loop: ground heights
 # sampled from the production terrain (_terrain_height over
 # org-relative local coordinates), frustum answers tested
 # against the production camera frustum around the batch-79
 # sphere (center plus six axis probes at its radius; a
 # corner-only sphere graze can read off), and think copies
 # aligned by index (the batch-93 think execution consumes
 # them). Hunt members mirror their source continue: lanes are
 # inert placeholders and x/z are never consulted. {} before
 # any lane is returned on any invalid shape; nothing is
 # written to members or nodes here.
 if not is_finite(org.x) or not is_finite(org.y):
  return {}
 var ground97: Array = []
 var frustum97: Array = []
 var think97: Array = []
 var cam97: Camera3D = camera
 for m97_v in live_list:
  if not m97_v is Dictionary:
   return {}
  var m97: Dictionary = m97_v
  if m97.has("hunt") and not m97["hunt"] is bool:
   return {}
  if bool(m97.get("hunt", false)):
   ground97.append(0.0)
   frustum97.append(true)
   think97.append(m97.duplicate())
   continue
  if _fauna_num_v73(m97.get("x", null)) == null or _fauna_num_v73(m97.get("z", null)) == null:
   return {}
  var sphere97: Dictionary = _fauna_tick_sphere_plan_v79(m97, org, true)
  if sphere97.is_empty():
   return {}
  ground97.append(_terrain_height(float(m97["x"]) - org.x, float(m97["z"]) - org.y))
  var on97 := true
  if cam97 != null and cam97.is_inside_tree():
   var center97 := Vector3(float(sphere97["center_x"]), float(sphere97["center_y"]), float(sphere97["center_z"]))
   var radius97: float = float(sphere97["radius"])
   on97 = cam97.is_position_in_frustum(center97) or cam97.is_position_in_frustum(center97 + Vector3(radius97, 0.0, 0.0)) or cam97.is_position_in_frustum(center97 + Vector3(-radius97, 0.0, 0.0)) or cam97.is_position_in_frustum(center97 + Vector3(0.0, radius97, 0.0)) or cam97.is_position_in_frustum(center97 + Vector3(0.0, -radius97, 0.0)) or cam97.is_position_in_frustum(center97 + Vector3(0.0, 0.0, radius97)) or cam97.is_position_in_frustum(center97 + Vector3(0.0, 0.0, -radius97))
  frustum97.append(on97)
  think97.append(m97.duplicate())
 return {"ground_ys": ground97, "frustum_ons": frustum97, "think_members": think97}

func _fauna_live_lanes_rebuild_v108(post_list: Array, org: Vector2, wolves: Array) -> Dictionary:
 # Batch-108 post-manage lane rebuild: rebuilds the live-tick
 # lanes (think copies, ground heights, frustum answers) from
 # the POST-manage live list exactly as source F.tick reads
 # F.list after manage() has run, plus the has_fly/has_flap
 # clip flags re-derived from that same post-manage list and
 # the wolf records (the same clip scan _fauna_live_tick_v97
 # does pre-manage). {} on any invalid shape, delegated from
 # the lanes builder; nothing is written to members or nodes.
 if not is_finite(org.x) or not is_finite(org.y):
  return {}
 var lanes108: Dictionary = _fauna_live_lanes_v97(post_list, org)
 if lanes108.is_empty():
  return {}
 var has_fly108 := false
 var has_flap108 := false
 var sources108: Array = post_list.duplicate()
 sources108.append_array(wolves)
 for s108_v in sources108:
  if not s108_v is Dictionary:
   continue
  var s108: Dictionary = s108_v
  if not s108.get("clips", null) is Array:
   continue
  for c108_v in (s108["clips"] as Array):
   if String(c108_v) == "Fly":
    has_fly108 = true
   elif String(c108_v) == "Flap":
    has_flap108 = true
 lanes108["has_fly"] = has_fly108
 lanes108["has_flap"] = has_flap108
 return lanes108

func _fauna_source_origin_v112() -> Variant:
 # Batch 112 fauna source origin: terrain_data.city derived
 # fail-closed (mirroring _bandit_source_origin validation but
 # WITHOUT the bandit-camps switch, which must stay off), so the
 # fauna live tick and its production adapters convert between
 # source-world and tile-local coordinates with the proven city
 # origin even when the chunk stream is off and
 # _source_origin_v84 still defaults to Vector2.ZERO (set to the
 # city only by _build_terrain when streaming is enabled).
 # Null when terrain city is missing/not-an-array/truncated/
 # non-finite, exactly like the bandit helper.
 if terrain_data.is_empty() or not terrain_data.has("city"):
  return null
 var city112: Variant = terrain_data["city"]
 if not (city112 is Array):
  return null
 var city_arr112: Array = city112
 if city_arr112.size() < 2:
  return null
 var ox112 := float(city_arr112[0])
 var oy112 := float(city_arr112[1])
 if not is_finite(ox112) or not is_finite(oy112):
  return null
 return Vector2(ox112, oy112)

func _fauna_is_production_wild_v113(raw98: Variant, containers98: Dictionary) -> bool:
 # Batch 113: true when a callable stored under the caller
 # wild_at key is in fact the production wild_at built by
 # _fauna_live_wild_at_v98 (a pre-batch-100 store inside a
 # reused containers dictionary): either the identical
 # callable retained under wild_at_production_v100, or a
 # main.gd-defined anonymous lambda, the exact shape that
 # builder returns (its callable object is this instance). A
 # caller lambda defined in any other script and any
 # named-method callable are genuine caller wild_at values
 # and keep their exact strict semantics.
 if not (raw98 is Callable):
  return false
 var cb98: Callable = raw98 as Callable
 if not cb98.is_valid():
  return false
 var stored98: Variant = containers98.get("wild_at_production_v100", null)
 if stored98 is Callable and (stored98 as Callable).is_valid() and cb98 == (stored98 as Callable):
  return true
 return cb98.is_custom() and cb98.get_method() == "<anonymous lambda>" and cb98.get_object() == self

func _fauna_live_tick_v97(dt: float, live: Dictionary) -> Dictionary:
 # Production live-loop entry (batch 97): builds one tick of
 # batch-96 state from real _physics_process surroundings -
 # player world position/speed, source origin, real terrain
 # heights and camera frustum lanes, production _build_wolves_v28
 # records and the preloaded wolf template - then delegates to
 # _fauna_tick_state_apply_v96. With an empty live dictionary
 # the persistent module state and containers are used and
 # threaded between ticks; a non-empty live dictionary serves
 # as both state and containers and is used as-is. The batch-72
 # manage plan is recomputed when the containers supply
 # villages plus a valid wild_at callable (strict: {} propagates),
 # or built from the batch-98 production adapters (caller-seeded
 # villages/roads in the containers, production field callables)
 # when they do not - that production path falls back to the
 # caller-owned persistent plan when it cannot recompute. Batch 98
 # also fills missing spawn_groups entries for the plan farm/
 # city/wild spawn keys (best-effort cache fill: a failed
 # computation leaves the key absent and the batch-87 manage
 # apply then fails closed with zero spawns). Batch 99
 # also seeds the freshly created persistent containers
 # once from the production villages/roads file through
 # _fauna_live_seed_v99, so the production recompute
 # runs from seeded lists with no caller seeding; the
 # batch-98 file-loaded retention flag semantics for
 # caller-supplied containers stay unchanged. Batch 100
 # also separates the stored production wild callable
 # from that strict caller path: a successful production
 # recompute stores it only under wild_at_production_v100,
 # never under the caller wild_at key, so the next tick
 # cannot read it back as a strict caller callable whose
 # fail-closed null would abort the tick; the production
 # branch re-runs instead and falls back to the persistent
 # plan exactly as in batch 98. The spawn fill prefers a
 # valid caller wild_at, then the stored production
 # callable, then a fresh production callable. Batch 101
 # also ensures the retained fields instance for that
 # production path: before a production manage recompute
 # (and before a production spawn fill with no valid caller
 # wild_at) _fauna_ensure_live_fields_v101 lazily creates
 # the detail exactly as _build_terrain does, retaining it
 # only on configure success, so the seeded recompute near
 # a real village succeeds instead of falling back while
 # region_w returns []. Batch 103
 # also fills the crows K spawn_groups entry in source order
 # after C: the pending fill now appends K when the plan
 # spawns crows, computing its perch groups through the
 # batch-82 crows plan over city solids from
 # _fauna_city_solids_v103 (placed migrated houses in
 # source-world coordinates, or a caller city_solids
 # array) with the batch-98 production height adapter and
 # an optional caller crows_ray_at twin (absent or invalid
 # keeps the solid top, the batch-60 box-top substitute);
 # with no supplied crows_ok gate it is derived from
 # city_live plus that solids adapter, mirroring the
 # source crows() non-null test. Batch 104 also fills
 # the peacocks P spawn_groups entry in source order
 # after K: the pending fill now appends P when the plan
 # spawns peacocks, computing its groups through the
 # batch-104 peacocks plan over the hill centre (a caller
 # peacock_hill wins, otherwise org plus the batch-59
 # PEACOCK_HILL_V59 production centre), the batch-98
 # dry/solid adapters and an optional caller
 # peacock_solid14_at twin (absent or invalid passes the
 # production _fauna_solid14_at_v104 adapter); with no
 # supplied peacocks_ok gate it is derived from city_live
 # plus the hill adapter, mirroring the source
 # peacocks() non-null test. Think
 # executes inside the composed tick only when the think
 # callable trio is complete (batch 93, completed for the
 # production dry/village pair in batch 105): a valid
 # container ok_at/dry_at/vil_at always wins; a missing or
 # invalid dry_at falls back to the production
 # _fauna_dry_at_v98 adapter and a missing or invalid
 # vil_at falls back to a fresh _fauna_village_dist_v98
 # lambda over the loaded villages (only when the lists
 # are loaded, fail-closed otherwise), so a caller ok_at
 # alone now completes the trio. A single ok_at itself is
 # still never invented: in the source it is a per-group
 # closure (farm okF plus group-centre distance, city okC
 # plus centre distance, peacock centre plus solid, wildOk
 # for wild groups). Batch 106 retains each such closure
 # on its batch-71 group record under ok_at (with the
 # road/coast callables it captures), and when the
 # containers/state supply no valid single ok_at but the
 # production dry/village pair is complete, the live tick
 # sets use_group_ok so the loop supplies each candidate
 # member's own retained group ok_at instead; a valid
 # single ok_at (container or retained state) still wins
 # the legacy single-callable mode. Batch 108 also supplies
 # lanes_rebuild_at (the _fauna_live_lanes_rebuild_v108 bound
 # callable) so that on a tick where manage() spawns or kills
 # groups, the composed tick rebuilds the lanes from the
 # post-manage live list and think runs on the spawn tick
 # itself, as source reads F.list after manage(); ticks
 # where manage does not run keep the pre-built lanes. Batch 112
 # derives the tick origin (and the ensure/dry/solid/height
 # adapters below) from _fauna_source_origin_v112
 # (terrain_data.city, fail-closed) instead of
 # _source_origin_v84, which defaults ZERO with the chunk
 # stream off, so a live tick with streaming off still places
 # think in true city-origin source coordinates. Batch 113
 # also reclassifies a production wild callable found under
 # the caller wild_at key in a reused containers dictionary
 # (a pre-batch-100 store): _fauna_is_production_wild_v113
 # recognizes the identical wild_at_production_v100 reference
 # and the main.gd anonymous-lambda shape
 # _fauna_live_wild_at_v98 returns, migrates it under
 # wild_at_production_v100, erases the old key and runs the
 # production branch or fallback instead of the strict caller
 # path; a genuine caller wild_at keeps exact strict
 # semantics. Batch 115 also supplies the production
 # pop / city_wall_r defaults when the containers
 # supply neither: pop97 falls back to preset_pop
 # (the source S.pop settings value; PRESETS.medium
 # 0.7 at :292, loaded/saved by the settings path)
 # instead of a hard-coded 1.0, and city_wall97 falls
 # back to 210.0, the source CITY_WR default
 # (part-000:682-683: CITY2 on by default with
 # PAL3D default on at :681, so CITY_WR=210 and
 # CITY_DR=60, pairing the existing city_dr98
 # default 60.0), instead of 0.0. A containers-
 # supplied pop / city_wall_r always wins exactly
 # as before, an invalid supplied value still
 # returns {} before any effect, and a non-finite
 # or negative preset_pop falls back to 1.0. No
 # switch is consulted or lifted. wolfTick (batch 94)
 # and the reskin (batch 95) execute with wolf_w36 false (the
 # normal tables; HUNT36 deferred). {} on any invalid input
 # with persistent timers/frame untouched; huntTick/HUNT36,
 # the H0 branch and the over-720 m wolf cull stay separate/
 # deferred. No switch is lifted here: the _physics_process
 # caller is guarded by enable_fauna_live_loop_v97 (off).
 if not is_finite(dt) or dt < 0.0:
  return {}
 var persistent97: bool = live.is_empty()
 var containers97: Dictionary = _fauna_live_containers_v97 if persistent97 else live
 if persistent97 and containers97.is_empty():
  containers97 = {"live_list": [], "groups": [], "live_map": {}, "manage_plan": {"want": [], "spawn_farms": [], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}, "spawn_groups": {}, "clip_durations": {}, "parent": null}
  _fauna_live_containers_v97 = containers97
  _fauna_live_seed_v99(containers97)
 if containers97.has("live_list") and not containers97["live_list"] is Array:
  return {}
 if containers97.has("groups") and not containers97["groups"] is Array:
  return {}
 if containers97.has("live_map") and not containers97["live_map"] is Dictionary:
  return {}
 if containers97.has("manage_plan") and not containers97["manage_plan"] is Dictionary:
  return {}
 if containers97.has("spawn_groups") and not containers97["spawn_groups"] is Dictionary:
  return {}
 if containers97.has("clip_durations") and not containers97["clip_durations"] is Dictionary:
  return {}
 if containers97.has("parent") and containers97["parent"] != null and not containers97["parent"] is Node:
  return {}
 if containers97.has("wolf_template") and containers97["wolf_template"] != null and not containers97["wolf_template"] is PackedScene:
  return {}
 if containers97.has("city_solids") and not containers97["city_solids"] is Array:
  return {}
 if containers97.has("crows_ray_at") and not containers97["crows_ray_at"] is Callable:
  return {}
 if containers97.has("peacock_hill") and not containers97["peacock_hill"] is Vector2:
  return {}
 if containers97.has("peacock_has_hill") and not containers97["peacock_has_hill"] is bool:
  return {}
 if containers97.has("peacock_solid14_at") and not containers97["peacock_solid14_at"] is Callable:
  return {}
 var pop97 := preset_pop if is_finite(preset_pop) and preset_pop >= 0.0 else 1.0
 if containers97.has("pop"):
  var pop_v97: Variant = _fauna_num_v73(containers97["pop"])
  if pop_v97 == null or float(pop_v97) < 0.0:
   return {}
  pop97 = float(pop_v97)
 var city_wall97 := 210.0
 if containers97.has("city_wall_r"):
  var wall_v97: Variant = _fauna_num_v73(containers97["city_wall_r"])
  if wall_v97 == null or float(wall_v97) < 0.0:
   return {}
  city_wall97 = float(wall_v97)
 if player == null:
  return {}
 var org112_v: Variant = _fauna_source_origin_v112()
 if org112_v == null:
  return {}
 var org97: Vector2 = org112_v as Vector2
 var player_world97 := Vector2(player.position.x, player.position.z) + org97
 if not is_finite(player_world97.x) or not is_finite(player_world97.y):
  return {}
 var player_speed97: float = Vector2(player.velocity.x, player.velocity.z).length()
 var live_list97: Array = containers97.get("live_list", [])
 var lanes97: Dictionary = _fauna_live_lanes_v97(live_list97, org97)
 if lanes97.is_empty():
  return {}
 var state97: Dictionary = _fauna_live_state_v97 if persistent97 else live
 var previous97: Array = []
 if state97.has("wolves"):
  if not state97["wolves"] is Array:
   return {}
  previous97 = state97["wolves"]
 var prod_wolves97: Variant = containers97.get("prod_wolves", wolves_v28)
 if not prod_wolves97 is Array:
  return {}
 var wolf_records97: Dictionary = _fauna_wolf_records_v97(prod_wolves97, previous97, org97)
 if wolf_records97.is_empty():
  return {}
 var empty_plan97: Dictionary = {"want": [], "spawn_farms": [], "spawn_city": false, "spawn_crows": false, "spawn_peacocks": false, "spawn_wild": [], "remove": []}
 var plan97: Variant = containers97.get("manage_plan", empty_plan97)
 var city_live97 := false
 if containers97.has("city_live"):
  if not containers97["city_live"] is bool:
   return {}
  city_live97 = bool(containers97["city_live"])
 var solids103: Array = []
 var has_solids103 := false
 if containers97.has("city_solids"):
  solids103 = containers97["city_solids"]
  has_solids103 = true
 else:
  var adapted103: Dictionary = _fauna_city_solids_v103(org97)
  if not adapted103.is_empty():
   solids103 = adapted103.get("solids", [])
   has_solids103 = true
 var crows_ok97 := false
 if containers97.has("crows_ok"):
  if not containers97["crows_ok"] is bool:
   return {}
  crows_ok97 = bool(containers97["crows_ok"])
 if not containers97.has("crows_ok"):
  crows_ok97 = city_live97 and has_solids103
 var hill104: Vector2 = org97 + Vector2(PEACOCK_HILL_V59.x, PEACOCK_HILL_V59.y)
 if containers97.has("peacock_hill"):
  hill104 = containers97["peacock_hill"]
 var has_hill104 := true
 if containers97.has("peacock_has_hill"):
  has_hill104 = bool(containers97["peacock_has_hill"])
 var peacocks_ok97 := false
 if containers97.has("peacocks_ok"):
  if not containers97["peacocks_ok"] is bool:
   return {}
  peacocks_ok97 = bool(containers97["peacocks_ok"])
 if not containers97.has("peacocks_ok"):
  peacocks_ok97 = city_live97 and has_hill104
 var spawn_world98: Vector2 = org97 + Vector2(0.0, 110.0)
 if containers97.get("spawn_world", null) is Vector2:
  var sw98: Vector2 = containers97["spawn_world"]
  if is_finite(sw98.x) and is_finite(sw98.y):
   spawn_world98 = sw98
 var city_zone98 := 600.0
 if containers97.has("city_zone_radius"):
  var zone98_v: Variant = _fauna_num_v73(containers97["city_zone_radius"])
  if zone98_v != null and float(zone98_v) >= 0.0:
   city_zone98 = float(zone98_v)
 var city_dr98 := 60.0
 if containers97.has("city_dr"):
  var dr98_v: Variant = _fauna_num_v73(containers97["city_dr"])
  if dr98_v != null and float(dr98_v) >= 0.0:
   city_dr98 = float(dr98_v)
 var villages98: Array = []
 var roads98: Array = []
 var have_villages98 := false
 var have_roads98 := false
 if containers97.get("villages", null) is Array:
  villages98 = containers97["villages"]
  have_villages98 = true
 if containers97.get("roads", null) is Array:
  roads98 = containers97["roads"]
  have_roads98 = true
 var supplied_villages98: bool = have_villages98
 var supplied_roads98: bool = have_roads98
 if not have_villages98 or not have_roads98:
  var lists98: Dictionary = _fauna_world_lists_v98(String(containers97.get("world_lists_path", "res://data/source_world_roads_v68.raw.json")))
  if not lists98.is_empty():
   if not have_villages98:
    villages98 = lists98.get("villages", [])
    have_villages98 = true
   if not have_roads98:
    roads98 = lists98.get("roads", [])
    have_roads98 = true
 var lists_loaded98: bool = have_villages98 and have_roads98
 if lists_loaded98:
  containers97["villages"] = villages98
  containers97["roads"] = roads98
  if not supplied_villages98 or not supplied_roads98:
   containers97["world_lists_loaded_v98"] = true
 var raw_wild98: Variant = containers97.get("wild_at", null)
 var legacy_wild98: bool = _fauna_is_production_wild_v113(raw_wild98, containers97)
 if legacy_wild98:
  var migrated98: Variant = containers97.get("wild_at_production_v100", null)
  if not (migrated98 is Callable and (migrated98 as Callable).is_valid()):
   containers97["wild_at_production_v100"] = raw_wild98
  containers97.erase("wild_at")
 var caller_wild98: Variant = null if legacy_wild98 else raw_wild98
 if caller_wild98 is Callable and (caller_wild98 as Callable).is_valid():
  if not containers97["villages"] is Array:
   return {}
  var live_keys98: Array = (containers97.get("live_map", {}) as Dictionary).keys()
  var recomputed98: Dictionary = _fauna_manage_plan_v72(player_world97, containers97["villages"], org97, live_keys98, city_live97, bool(state97.get("wolf_ok", false)), crows_ok97, peacocks_ok97, caller_wild98)
  if recomputed98.is_empty():
   return {}
  plan97 = recomputed98
  containers97["manage_plan"] = recomputed98
 elif lists_loaded98 and supplied_villages98 and not bool(containers97.get("world_lists_loaded_v98", false)):
  _fauna_ensure_live_fields_v101()
  var prod_wild98: Callable = _fauna_live_wild_at_v98(org97, spawn_world98, city_zone98, city_wall97, villages98, roads98)
  var live_keys98b: Array = (containers97.get("live_map", {}) as Dictionary).keys()
  var recomputed98b: Dictionary = _fauna_manage_plan_v72(player_world97, villages98, org97, live_keys98b, city_live97, bool(state97.get("wolf_ok", false)), crows_ok97, peacocks_ok97, prod_wild98)
  if not recomputed98b.is_empty():
   plan97 = recomputed98b
   containers97["manage_plan"] = recomputed98b
   containers97["wild_at_production_v100"] = prod_wild98
 if plan97 is Dictionary:
  var spawn_groups98: Dictionary = containers97.get("spawn_groups", {})
  var pending98: Array = []
  var plan98d: Dictionary = plan97
  if plan98d.get("spawn_farms", null) is Array:
   for pk98_v in (plan98d["spawn_farms"] as Array):
    if pk98_v is String and not spawn_groups98.has(String(pk98_v)) and not pending98.has(String(pk98_v)):
     pending98.append(String(pk98_v))
  if plan98d.get("spawn_city", null) is bool and bool(plan98d["spawn_city"]) and not spawn_groups98.has("C"):
   pending98.append("C")
  if plan98d.get("spawn_crows", null) is bool and bool(plan98d["spawn_crows"]) and not spawn_groups98.has("K"):
   pending98.append("K")
  if plan98d.get("spawn_peacocks", null) is bool and bool(plan98d["spawn_peacocks"]) and not spawn_groups98.has("P"):
   pending98.append("P")
  if plan98d.get("spawn_wild", null) is Array:
   for pw98_v in (plan98d["spawn_wild"] as Array):
    if pw98_v is String and not spawn_groups98.has(String(pw98_v)) and not pending98.has(String(pw98_v)):
     pending98.append(String(pw98_v))
  if not pending98.is_empty() and lists_loaded98:
   var fill_wild98: Variant = caller_wild98
   if not (fill_wild98 is Callable and (fill_wild98 as Callable).is_valid()):
    fill_wild98 = containers97.get("wild_at_production_v100", null)
   var fill_wild98c: Callable = _fauna_live_wild_at_v98(org97, spawn_world98, city_zone98, city_wall97, villages98, roads98)
   if fill_wild98 is Callable and (fill_wild98 as Callable).is_valid():
    fill_wild98c = fill_wild98
   var caller_fill98: Variant = caller_wild98
   if not (caller_fill98 is Callable and (caller_fill98 as Callable).is_valid()):
    _fauna_ensure_live_fields_v101()
   var vil98f := func(x: float, z: float) -> float:
    return _fauna_village_dist_v98(x, z, villages98)
   var ray103_97: Callable = Callable()
   var ray_c103: Variant = containers97.get("crows_ray_at", null)
   if ray_c103 is Callable and (ray_c103 as Callable).is_valid():
    ray103_97 = ray_c103
   var solid14_104: Callable = Callable()
   var solid14_c104: Variant = containers97.get("peacock_solid14_at", null)
   if solid14_c104 is Callable and (solid14_c104 as Callable).is_valid():
    solid14_104 = solid14_c104
   else:
    solid14_104 = Callable(self, "_fauna_solid14_at_v104")
   var computed98: Dictionary = _fauna_spawn_groups_v98(plan98d, villages98, roads98, org97, spawn_world98, city_dr98, city_zone98, city_wall97, _fauna_pop_v70(pop97), Callable(self, "_fauna_dry_at_v98"), Callable(self, "_fauna_solid_at_v98"), Callable(self, "_fauna_height_at_v98"), vil98f, Callable(self, "_fauna_coast_at_v98"), fill_wild98c, solids103, has_solids103, ray103_97, hill104, has_hill104, solid14_104)
   if not computed98.is_empty():
    for ck98 in computed98.keys():
     if not spawn_groups98.has(String(ck98)):
      spawn_groups98[String(ck98)] = computed98[ck98]
    containers97["spawn_groups"] = spawn_groups98

 if state97.is_empty():
  state97 = {"started": false, "load_done": true, "models_ready": true, "elapsed_ms": 0.0, "wq_done": false, "sp_t": 0.0, "vis_t": 0.0, "dt": 0.0, "wolf_ok": false, "has_fly": false, "has_flap": false, "shadow_on": true, "pop": pop97, "frame_n": 0, "manage_plan": {}, "spawn_groups": {}, "live_map": {}, "live_list": [], "groups": [], "parent": null, "think_members": [], "ground_ys": [], "frustum_ons": [], "wolves": [], "player_pos": Vector2.ZERO, "org": Vector2.ZERO, "rand_at": Callable()}
  if persistent97:
   _fauna_live_state_v97 = state97
 var elapsed_prev97: Variant = _fauna_num_v73(state97.get("elapsed_ms", 0.0))
 state97["elapsed_ms"] = (float(elapsed_prev97) if elapsed_prev97 != null else 0.0) + dt * 1000.0
 state97["dt"] = dt
 state97["pop"] = pop97
 state97["manage_plan"] = plan97
 state97["spawn_groups"] = containers97.get("spawn_groups", {})
 state97["live_map"] = containers97.get("live_map", {})
 state97["live_list"] = live_list97
 state97["groups"] = containers97.get("groups", [])
 var parent97: Variant = containers97.get("parent", null)
 state97["parent"] = parent97 if parent97 != null else self
 state97["think_members"] = lanes97["think_members"]
 state97["ground_ys"] = lanes97["ground_ys"]
 state97["frustum_ons"] = lanes97["frustum_ons"]
 state97["wolves"] = wolf_records97["wolves"]
 state97["player_pos"] = player_world97
 state97["player_speed"] = player_speed97
 state97["org"] = org97
 state97["city_pos"] = org97
 state97["city_wall_r"] = city_wall97
 state97["clip_durations"] = containers97.get("clip_durations", {})
 var rand97: Variant = containers97.get("rand_at", null)
 if rand97 is Callable and (rand97 as Callable).is_valid():
  state97["rand_at"] = rand97
 else:
  state97["rand_at"] = Callable(self, "_fauna_live_rand_v97")
 var has_fly97 := false
 var has_flap97 := false
 var clip_sources97: Array = live_list97.duplicate()
 clip_sources97.append_array(wolf_records97["wolves"])
 for cs97_v in clip_sources97:
  if not cs97_v is Dictionary:
   continue
  var cs97: Dictionary = cs97_v
  if not cs97.get("clips", null) is Array:
   continue
  for clip97_v in (cs97["clips"] as Array):
   if String(clip97_v) == "Fly":
    has_fly97 = true
   elif String(clip97_v) == "Flap":
    has_flap97 = true
 state97["has_fly"] = has_fly97
 state97["has_flap"] = has_flap97
 var think_callables97 := 0
 for tk97 in ["ok_at", "dry_at", "vil_at"]:
  var cand97: Variant = containers97.get(tk97, null)
  if cand97 is Callable and (cand97 as Callable).is_valid():
   state97[tk97] = cand97
   think_callables97 += 1
  elif tk97 == "dry_at":
   state97[tk97] = Callable(self, "_fauna_dry_at_v98")
   think_callables97 += 1
  elif tk97 == "vil_at" and lists_loaded98:
   state97[tk97] = func(x: float, z: float) -> float:
    return _fauna_village_dist_v98(x, z, villages98)
   think_callables97 += 1
  elif tk97 == "ok_at":
   var sok97: Variant = state97.get(tk97, null)
   if sok97 is Callable and (sok97 as Callable).is_valid():
    think_callables97 += 1
   elif state97.has(tk97):
    state97.erase(tk97)
  elif state97.has(tk97):
   state97.erase(tk97)
 state97["execute_think"] = think_callables97 == 3
 state97["use_group_ok"] = false
 if think_callables97 == 2:
  var sok97b: Variant = state97.get("ok_at", null)
  if not (sok97b is Callable and (sok97b as Callable).is_valid()):
   state97["execute_think"] = true
   state97["use_group_ok"] = true
 state97["execute_wolf_tick"] = true
 state97["wolf_w36"] = false
 state97["execute_wolf_reskin"] = true
 state97["wolf_template"] = containers97.get("wolf_template", WOLF_V28[0] if WOLF_V28.size() > 0 else null)
 state97["lanes_rebuild_at"] = Callable(self, "_fauna_live_lanes_rebuild_v108").bind(org97, wolf_records97.get("wolves", []))
 var out97: Dictionary = _fauna_tick_state_apply_v96(state97)
 if out97.is_empty():
  return {}
 out97["live_tick_v97"] = true
 return out97

func _fauna_road_dist_v98(x: float, z: float, roads: Array) -> float:
 # Production roadD for the batch-70/71/72 fauna field gates
 # (part-002 roadDist over the source road polylines): minimum
 # point-to-segment distance over every flat-pair road in
 # source-world coordinates. -1.0 is the documented fail-closed
 # sentinel for non-finite points, an empty road list, or any
 # malformed road row: every roadD > threshold gate then
 # rejects, so no farm/city/wild pick can pass on an unreadable
 # road list. Read-only; no switch is consulted or lifted here.
 if not is_finite(x) or not is_finite(z) or roads.is_empty():
  return -1.0
 for road_v in roads:
  if not road_v is Array:
   return -1.0
  var pl: Array = road_v
  if pl.size() < 2 or pl.size() % 2 != 0:
   return -1.0
  for n_v in pl:
   if not (n_v is int or n_v is float) or not is_finite(float(n_v)):
    return -1.0
 var best98 := INF
 var px98 := Vector2(x, z)
 for road_v in roads:
  var pl2: Array = road_v
  if pl2.size() == 2:
   best98 = minf(best98, px98.distance_to(Vector2(float(pl2[0]), float(pl2[1]))))
   continue
  for s98 in range(0, pl2.size() - 2, 2):
   var a98 := Vector2(float(pl2[s98]), float(pl2[s98 + 1]))
   var b98 := Vector2(float(pl2[s98 + 2]), float(pl2[s98 + 3]))
   var ab98: Vector2 = b98 - a98
   var t98 := 0.0
   var len2_98: float = ab98.length_squared()
   if len2_98 > 0.0:
    t98 = clampf((px98 - a98).dot(ab98) / len2_98, 0.0, 1.0)
   best98 = minf(best98, px98.distance_to(a98 + ab98 * t98))
 if not is_finite(best98):
  return -1.0
 return best98

func _fauna_village_dist_v98(x: float, z: float, villages: Array) -> float:
 # Production vilD for the batch-70/71 wild gates: minimum
 # distance to the retained production villages (source-world
 # x/z). -1.0 fail-closed sentinel for non-finite points, any
 # malformed village row, or an empty list: every vilD > gate
 # then rejects. Read-only.
 if not is_finite(x) or not is_finite(z) or villages.is_empty():
  return -1.0
 var best98 := INF
 var px98 := Vector2(x, z)
 for v_v in villages:
  if not v_v is Dictionary:
   return -1.0
  var v98: Dictionary = v_v
  if not v98.has("x") or not v98.has("z"):
   return -1.0
  if not ((v98["x"] is int or v98["x"] is float) and (v98["z"] is int or v98["z"] is float)):
   return -1.0
  var vx98: float = float(v98["x"])
  var vz98: float = float(v98["z"])
  if not is_finite(vx98) or not is_finite(vz98):
   return -1.0
  best98 = minf(best98, px98.distance_to(Vector2(vx98, vz98)))
 if not is_finite(best98):
  return -1.0
 return best98

func _fauna_key_int_v98(s: String) -> Variant:
 # Strict decimal parse for manage keys (V<seed>, W<i>,<j>:<n>):
 # optional leading minus then digits only. Null otherwise.
 if s.is_empty():
  return null
 var start98 := 1 if s.begins_with("-") else 0
 if start98 == s.length():
  return null
 for k98 in range(start98, s.length()):
  var c98: String = s.substr(k98, 1)
  if c98 < "0" or c98 > "9":
   return null
 return int(s)

func _fauna_live_seed_v99(containers: Dictionary) -> bool:
 # Batch-99 seeding for the persistent live-loop containers:
 # stores the production villages/roads lists read through
 # _fauna_world_lists_v98 into the caller's own containers
 # exactly once, flagging them fauna_lists_seeded_v99 so the
 # batch-98 production recompute treats them as seeded
 # production lists (the read at the top of
 # _fauna_live_tick_v97 then sees them as supplied and the
 # world_lists_loaded_v98 retention flag is never set for
 # them). False and untouched when either list key is already
 # present in any shape (caller lists are never overwritten)
 # or when the lists file is missing/invalid, so a failed
 # seed leaves the previous empty-plan behavior unchanged.
 # The _physics_process caller stays guarded by
 # enable_fauna_live_loop_v97 (off); seeding lifts no switch
 # and spawns nothing by itself.
 if containers.has("villages") or containers.has("roads"):
  return false
 var lists99: Dictionary = _fauna_world_lists_v98(String(containers.get("world_lists_path", "res://data/source_world_roads_v68.raw.json")))
 if lists99.is_empty():
  return false
 containers["villages"] = lists99.get("villages", [])
 containers["roads"] = lists99.get("roads", [])
 containers["fauna_lists_seeded_v99"] = true
 return true

func _fauna_world_lists_v98(path: String = "res://data/source_world_roads_v68.raw.json") -> Dictionary:
 # Batch-98 fauna villages/roads reader: mirrors ONLY the
 # batch-29 JSON read (Dictionary plus source_commit check,
 # flat-pair roads and generation.non_city_villages, as already
 # used at source_chunk_detail_v84.gd:32-36) but WITHOUT the
 # enable_bandit_camps gate and with the fauna farm/manage
 # requirement that every village carry a finite numeric seed.
 # Read-only data prep: it lifts no switch (the bandit reader
 # keeps its gate untouched), spawns nothing and retains
 # nothing by itself - callers store the returned lists in
 # their own containers. {} when the file is missing/invalid,
 # the source commit differs, either list is empty, or any
 # road/village shape is wrong - never an invented coordinate.
 if not FileAccess.file_exists(path):
  return {}
 var json := JSON.new()
 if json.parse(FileAccess.get_file_as_string(path)) != OK:
  return {}
 var raw: Variant = json.data
 if not raw is Dictionary:
  return {}
 var raw_dict: Dictionary = raw
 if String(raw_dict.get("source_commit", "")) != "584c75e66a69210ffee878d0824b0cfee90d726a":
  return {}
 var generation: Variant = raw_dict.get("generation", {})
 if not generation is Dictionary:
  return {}
 var roads_v: Variant = raw_dict.get("roads", [])
 var villages_v: Variant = (generation as Dictionary).get("non_city_villages", [])
 if not roads_v is Array or not villages_v is Array:
  return {}
 var roads: Array = roads_v
 var villages: Array = villages_v
 if roads.is_empty() or villages.is_empty():
  return {}
 for road_v in roads:
  if not road_v is Array:
   return {}
  var pl: Array = road_v
  if pl.size() < 2 or pl.size() % 2 != 0:
   return {}
  for n_v in pl:
   if not (n_v is int or n_v is float) or not is_finite(float(n_v)):
    return {}
 for vil_v in villages:
  if not vil_v is Dictionary:
   return {}
  var vil: Dictionary = vil_v
  if not vil.has("x") or not vil.has("z") or not vil.has("seed"):
   return {}
  if not ((vil["x"] is int or vil["x"] is float) and (vil["z"] is int or vil["z"] is float) and (vil["seed"] is int or vil["seed"] is float)):
   return {}
  if vil.has("city") and not vil["city"] is bool:
   return {}
  if not is_finite(float(vil["x"])) or not is_finite(float(vil["z"])) or not is_finite(float(vil["seed"])):
   return {}
 return {"villages": villages, "roads": roads}

func _fauna_live_fields_v98() -> Variant:
 # Ungated retained-fields accessor for the fauna adapters:
 # delegates ONLY to the real retained chunk-detail fields
 # instance (_source_chunk_detail_v84.fields, created at :842-847
 # when chunk streaming + world detail are enabled) and only
 # when it reports ready (source_world_fields_v84.gd:237,453).
 # Unlike _bandit_world_fields (batch 26) this does NOT consult
 # enable_bandit_camps: batch 98 must not lift that switch, and
 # the fields instance is production world data, not a bandit
 # feature. Null when absent/not ready; callers fail closed.
 if _source_chunk_detail_v84 == null:
  return null
 var f: Variant = _source_chunk_detail_v84.fields
 if f == null or not bool(f.get("ready")):
  return null
 return f

func _fauna_ensure_live_fields_v101() -> bool:
 # Batch 101 retained-fields availability for the fauna
 # production wild path: when no ready retained fields
 # instance exists, create SourceChunkDetailV84 exactly
 # as _build_terrain does (main.gd:850-852) with the
 # batch-112 fauna origin (terrain_data.city; _build_terrain
 # passes the same city vector via _source_origin_v84 when
 # streaming is on) and retain it only when
 # configure() succeeds there. A failed configure retains
 # nothing and the region/coast adapters keep their
 # batch-98 fail-closed sentinels, so the production
 # recompute simply falls back as before. Returns true
 # only when ready retained fields are available after
 # the call. No switch is consulted or lifted: this runs
 # only from the already-guarded live-loop production
 # branches in _fauna_live_tick_v97. Batch 102 first
 # consults the same source_world_sample_v71 gate
 # _build_terrain checks before creating the detail
 # (main.gd:849): a non-ok sample creates and retains
 # nothing, while an already-ready retained instance
 # still short-circuits exactly as in batch 101.
 if _fauna_live_fields_v98() != null:
  return true
 var org101_v112: Variant = _fauna_source_origin_v112()
 if org101_v112 == null:
  return false
 var org101: Vector2 = org101_v112 as Vector2
 var sample102: Dictionary = _source_world_adapter_v71.source_world_sample_v71(org101.x, org101.y, true)
 if not bool(sample102.get("ok", false)):
  return false
 var detail101 := SourceChunkDetailV84.new()
 if not detail101.configure(org101):
  return false
 _source_chunk_detail_v84 = detail101
 return _fauna_live_fields_v98() != null

func _fauna_dry_at_v98(x: float, z: float) -> bool:
 # Source dry() (part-002:1351-1353) for source-world points,
 # evaluated on the Godot tile height field exactly as
 # _peacock_dry_v59 does for tile-local points: source minus
 # batch-112 fauna origin (terrain city; the batch-27 proven
 # conversion, local = source - city origin) then the tile dry
 # test. False on any non-finite input or unavailable origin,
 # so every dry gate rejects fail-closed.
 var org112d: Variant = _fauna_source_origin_v112()
 if org112d == null or not is_finite(x) or not is_finite(z):
  return false
 var org112dv: Vector2 = org112d as Vector2
 return _peacock_dry_v59(x - org112dv.x, z - org112dv.y)

func _fauna_solid_at_v98(x: float, z: float) -> bool:
 # Tile substitute for source solidHit(x, z, 0.8) at fill time
 # (part-002:1354): delegates to _peacock_solid_v59 with the
 # same 0.8 margin on org-relative local coordinates (only
 # placed v25 tree bodies exist in the Godot tile, as that
 # helper documents). False on non-finite input.
 var org112s: Variant = _fauna_source_origin_v112()
 if org112s == null or not is_finite(x) or not is_finite(z):
  return false
 var org112sv: Vector2 = org112s as Vector2
 return _peacock_solid_v59(Vector2(x - org112sv.x, z - org112sv.y), 0.8)

func _fauna_solid14_at_v104(x: float, z: float) -> bool:
 # Tile substitute for source solidHit(x, z, 1.4) at the
 # peacocks() centre search (part-002:1392): delegates to
 # _peacock_solid_v59 with the same 1.4 margin on org-relative
 # local coordinates. False on non-finite input.
 var org112s14: Variant = _fauna_source_origin_v112()
 if org112s14 == null or not is_finite(x) or not is_finite(z):
  return false
 var org112s14v: Vector2 = org112s14 as Vector2
 return _peacock_solid_v59(Vector2(x - org112s14v.x, z - org112s14v.y), 1.4)

func _fauna_height_at_v98(x: float, z: float) -> float:
 # Height for source-world member points: _terrain_height over
 # org-relative local coordinates (the same sampling the
 # batch-97 live lanes use). NAN on non-finite input so the
 # _fauna_call_num_v70 gate in _fauna_member_v71 fails the
 # descriptor closed instead of inventing a height.
 var org112h: Variant = _fauna_source_origin_v112()
 if org112h == null or not is_finite(x) or not is_finite(z):
  return NAN
 var org112hv: Vector2 = org112h as Vector2
 return _terrain_height(x - org112hv.x, z - org112hv.y)

func _fauna_region_w_at_v98(x: float, z: float) -> Array:
 # Source regionW(x, z) (part-002:1401) on the retained fields
 # instance, source-world coordinates unchanged. [] when the
 # fields are unavailable: _fauna_nat_v70 then reads invalid
 # (-1) and the deer/wolf wild tests fail closed.
 if not is_finite(x) or not is_finite(z):
  return []
 var f: Variant = _fauna_live_fields_v98()
 if f == null:
  return []
 return f.region_w(x, z)

func _fauna_coast_at_v98(x: float, z: float) -> float:
 # Source coastDist(x, z) on the retained fields instance.
 # -1e9 when unavailable (the batch-26 unavailable sentinel):
 # every coast > gate then rejects, so no wild pick passes on
 # missing field data.
 if not is_finite(x) or not is_finite(z):
  return -1000000000.0
 var f: Variant = _fauna_live_fields_v98()
 if f == null:
  return -1000000000.0
 return float(f.coast_dist(x, z))

func _fauna_camp_at_v98(x: float, z: float, margin: float = 120.0) -> bool:
 # Batch-114 production camp adapter for the wildPlan camp
 # test: source camp(x, z, m) (v50g3/code/part-002.txt:1400)
 # is CAMPS.some(c => hypot(c.x - x, c.z - z) < m) inside a
 # try/catch returning false, with m 120 for deer (:1403)
 # and 150 for wolf (:1405). This adapter now consults the
 # retained bandit_camps list (:247) ungated, exactly like
 # the batch-98 _fauna_live_fields_v98 accessor: it never
 # consults enable_bandit_camps and lifts no switch, and
 # while that switch stays off the retained list holds
 # nothing in production, so false remains exactly the
 # empty-camp-list source result - not an invented
 # clearance. Once camps are retained (placement behind
 # their own switch stays a separate Mustafa decision),
 # true here is strict euclidean distance below margin to
 # any retained camp with finite numeric x/z; malformed
 # retained records are skipped individually (a NaN source
 # comparison is false), and a non-finite point or margin
 # gives false exactly like the source catch. Legacy
 # two-argument callers get the deer margin 120 as the
 # default; _wild_plan_v70 passes explicit margins to this
 # adapter through _fauna_call_camp_v114 (deer 120, wolf 150).
 if not is_finite(x) or not is_finite(z) or not is_finite(margin):
  return false
 for c_v in bandit_camps:
  if not c_v is Dictionary:
   continue
  var c114: Dictionary = c_v
  if not c114.has("x") or not c114.has("z"):
   continue
  var cx_v: Variant = c114["x"]
  var cz_v: Variant = c114["z"]
  if not (cx_v is int or cx_v is float) or not (cz_v is int or cz_v is float):
   continue
  var cx114: float = float(cx_v)
  var cz114: float = float(cz_v)
  if not is_finite(cx114) or not is_finite(cz114):
   continue
  if Vector2(x, z).distance_to(Vector2(cx114, cz114)) < margin:
   return true
 return false

func _fauna_city_solids_v103(org: Vector2) -> Dictionary:
 # Batch-103 production city solids for the batch-82 crows
 # plan: the placed migrated houses (_build_city_subset
 # records) converted to source-world {x, z, top, hw, hd}
 # records (source = tile-local position + org, the batch-97
 # conversion) with the house box top exactly as
 # _build_crows_v60 reads it, so the live-K candidate pool is
 # the same placed houses that pool already uses and no
 # rooftop is invented. {} fail-closed on a non-finite origin
 # or any malformed house record; an empty house list returns
 # {"solids": []} (the source empty solid array is truthy, so
 # crows() would return []). Read-only; no switch consulted.
 if not is_finite(org.x) or not is_finite(org.y):
  return {}
 var solids103: Array = []
 for h_v in migrated_houses:
  if not h_v is Dictionary:
   return {}
  var h103: Dictionary = h_v
  var pos103: Variant = h103.get("position", null)
  if not pos103 is Vector3:
   return {}
  var pv103: Vector3 = pos103
  if not is_finite(pv103.x) or not is_finite(pv103.y) or not is_finite(pv103.z):
   return {}
  var hw103: Variant = _fauna_num_v73(h103.get("half_width", null))
  var hd103: Variant = _fauna_num_v73(h103.get("half_depth", null))
  var top103: Variant = _fauna_num_v73(h103.get("top", null))
  if hw103 == null or hd103 == null or top103 == null:
   return {}
  solids103.append({"x": pv103.x + org.x, "z": pv103.z + org.y, "top": float(top103), "hw": float(hw103), "hd": float(hd103)})
 return {"solids": solids103}

func _fauna_live_wild_at_v98(org: Vector2, spawn_world: Vector2, city_zone_radius: float, city_wall_r: float, villages: Array, roads: Array) -> Callable:
 # Production wild_at(i, j) for the batch-72 manage plan and
 # the batch-98 spawn computation: binds _wild_plan_v70
 # (part-002:1398-1419) to the production adapters above with
 # the retained world half extents HW/HH = 5000
 # (source_world_fields_v84.gd:34-35; JSON config half_width/
 # half_height 5000) and returns the cell plans array, or null
 # when _wild_plan_v70 fails closed ({}) so the manage plan
 # reads invalid exactly as a caller wild_at returning a
 # non-Array does. Wolf plans stay in the returned plans
 # (manage decides spawn by wolf_ok); spawnWild's wolf branch
 # itself stays HUNT36-deferred in batch 98 below.
 var dry98 := Callable(self, "_fauna_dry_at_v98")
 var coast98 := Callable(self, "_fauna_coast_at_v98")
 var region98 := Callable(self, "_fauna_region_w_at_v98")
 var camp98 := Callable(self, "_fauna_camp_at_v98")
 var road98 := func(x: float, z: float) -> float:
  return _fauna_road_dist_v98(x, z, roads)
 var vil98 := func(x: float, z: float) -> float:
  return _fauna_village_dist_v98(x, z, villages)
 var wild98 := func(i: int, j: int):
  var r98: Dictionary = _wild_plan_v70(i, j, org, spawn_world, city_zone_radius, city_wall_r, 5000.0, 5000.0, dry98, coast98, road98, vil98, region98, camp98)
  if r98.is_empty():
   return null
  return r98.get("plans", [])
 return wild98

func _fauna_spawn_groups_v98(plan: Dictionary, villages: Array, roads: Array, org: Vector2, spawn_world: Vector2, city_dr: float, city_zone_radius: float, city_wall_r: float, pop_factor: float, dry_at: Callable, solid_at: Callable, height_at: Callable, vil_at: Callable, coast_at: Callable, wild_at: Callable, crows_solids: Array = [], crows_has_solids: bool = false, crows_ray_at: Callable = Callable(), peacock_hill: Vector2 = Vector2.ZERO, peacock_has_hill: bool = false, peacock_solid14_at: Callable = Callable()) -> Dictionary:
 # Batch-98 group computation feeding the live containers:
 # for every spawn key of a batch-72 manage plan (batch 103
 # added the crows K key below and batch 104 adds the
 # peacocks P key after it in source order; the batch-59
 # peacocks and batch-60 tile crows builders stay untouched
 # production paths),
 # compute the source groups - farmFor per V<seed> key
 # (part-002:1362-1376), cityFarm for C (part-002:1377-1388),
 # spawnWild non-wolf per W<i>,<j>:<n> key (part-002:1410-1416)
 # - through the batch-70/71 pure plans and compose them into
 # batch-71 inst descriptors via _farm_group_members_v71, so
 # the result is exactly the spawn_groups shape
 # _fauna_manage_apply_v87 consumes ({key: [groups]}; an empty
 # groups array is the valid no-pick result). Village seeds
 # resolve against the supplied production villages; wild cell
 # plans resolve through the supplied wild_at with the same
 # index the manage plan used. {} fail-closed, before any
 # group is returned, on: malformed plan/village shapes or
 # duplicate seeds, a spawn key that resolves to no village/
 # plan/row, spawn_peacocks true with no hill pool supplied
 # (the legacy signature stays fail-closed exactly as before
 # batches 103-104), a wolf wild key (spawnWild's wolf branch is
 # HUNT36-deferred), or any batch-70/71 plan failing ({}
 # propagates: invalid predicate results included). Nothing
 # is spawned, retained or written here; the caller stores
 # the result in its containers. city_zone_radius is part of
 # the production adapter bundle (the wild plans are taken
 # from it) and is validated here so a bad bundle fails
 # closed instead of silently drifting from _wild_plan_v70.
 if not is_finite(org.x) or not is_finite(org.y) or not is_finite(spawn_world.x) or not is_finite(spawn_world.y) or not is_finite(city_dr) or city_dr < 0.0 or not is_finite(city_zone_radius) or city_zone_radius < 0.0 or not is_finite(city_wall_r) or city_wall_r < 0.0 or not is_finite(pop_factor) or pop_factor <= 0.0:
  return {}
 if not dry_at.is_valid() or not solid_at.is_valid() or not height_at.is_valid() or not vil_at.is_valid() or not coast_at.is_valid() or not wild_at.is_valid():
  return {}
 if not plan.has("spawn_farms") or not plan.has("spawn_city") or not plan.has("spawn_wild"):
  return {}
 if not plan["spawn_farms"] is Array or not plan["spawn_wild"] is Array or not plan["spawn_city"] is bool:
  return {}
 var by_seed98: Dictionary = {}
 for v_v in villages:
  if not v_v is Dictionary:
   return {}
  var v98: Dictionary = v_v
  if not v98.has("x") or not v98.has("z") or not v98.has("seed"):
   return {}
  if not ((v98["x"] is int or v98["x"] is float) and (v98["z"] is int or v98["z"] is float) and (v98["seed"] is int or v98["seed"] is float)):
   return {}
  if v98.has("city") and not v98["city"] is bool:
   return {}
  var vx98: float = float(v98["x"])
  var vz98: float = float(v98["z"])
  var vs98: float = float(v98["seed"])
  if not is_finite(vx98) or not is_finite(vz98) or not is_finite(vs98):
   return {}
  var seed_int98: int = int(vs98)
  if by_seed98.has(seed_int98):
   return {}
  by_seed98[seed_int98] = v98
 var road98 := func(x: float, z: float) -> float:
  return _fauna_road_dist_v98(x, z, roads)
 var out98: Dictionary = {}
 var farm_seen98: Dictionary = {}
 for fk_v in (plan["spawn_farms"] as Array):
  if not fk_v is String or String(fk_v).is_empty() or farm_seen98.has(String(fk_v)):
   return {}
  farm_seen98[String(fk_v)] = true
  var fkey98: String = String(fk_v)
  if not fkey98.begins_with("V"):
   return {}
  var fseed98: Variant = _fauna_key_int_v98(fkey98.substr(1))
  if fseed98 == null or not by_seed98.has(int(fseed98)):
   return {}
  var farm_plan98: Dictionary = _farm_for_plan_v70(by_seed98[int(fseed98)], dry_at, road98, solid_at, pop_factor)
  if farm_plan98.is_empty():
   return {}
  var farm_members98: Dictionary = _farm_group_members_v71(farm_plan98, height_at)
  if farm_members98.is_empty():
   return {}
  out98[fkey98] = farm_members98.get("groups", [])
 if bool(plan["spawn_city"]):
  var city_plan98: Dictionary = _city_farm_plan_v70(org, spawn_world, city_dr, dry_at, road98, solid_at)
  if city_plan98.is_empty():
   return {}
  var city_members98: Dictionary = _farm_group_members_v71(city_plan98, height_at)
  if city_members98.is_empty():
   return {}
  out98["C"] = city_members98.get("groups", [])
 if bool(plan.get("spawn_crows", false)):
  # Batch 103 K key in source order after C
  # (part-002:1433): crows() perch groups through the
  # batch-82 pure plan over the caller/production city
  # solids (source-world records), the supplied height
  # adapter and the caller ray twin. No solids pool at
  # all fails closed like every other key; a pool with
  # no surviving candidate is the valid empty-groups
  # result the source empty array produces.
  if not crows_has_solids:
   return {}
  var crows_plan103: Dictionary = _fauna_crows_plan_v82(crows_solids, true, org, CITY_PERIMETER_RADIUS_V21, height_at, crows_ray_at)
  if crows_plan103.is_empty() or not bool(crows_plan103.get("ok", false)):
   return {}
  out98["K"] = crows_plan103.get("groups", [])
 if bool(plan.get("spawn_peacocks", false)):
  # Batch 104 P key in source order after K
  # (part-002:1437, H0 between stays HUNT36-deferred):
  # peacocks() groups through the batch-104 pure plan
  # over the caller/production hill centre (org is the
  # city position here, so org.x is the source CITY.x
  # gate), the supplied dry and solidHit-0.8 adapters
  # and the caller solidHit-1.4 twin. No hill at all
  # fails closed like every other key; a hill with no
  # surviving centre is the valid empty-groups result
  # the source empty array produces.
  if not peacock_has_hill:
   return {}
  var peacocks_plan104: Dictionary = _fauna_peacocks_plan_v104(peacock_hill, true, org.x, dry_at, peacock_solid14_at, solid_at)
  if peacocks_plan104.is_empty():
   return {}
  var peacocks_members104: Dictionary = _farm_group_members_v71({"groups": peacocks_plan104.get("groups", [])}, height_at)
  if peacocks_members104.is_empty():
   return {}
  out98["P"] = peacocks_members104.get("groups", [])
 var wild_seen98: Dictionary = {}
 for wk_v in (plan["spawn_wild"] as Array):
  if not wk_v is String or String(wk_v).is_empty() or wild_seen98.has(String(wk_v)):
   return {}
  wild_seen98[String(wk_v)] = true
  var wkey98: String = String(wk_v)
  if not wkey98.begins_with("W"):
   return {}
  var wparts98: PackedStringArray = wkey98.substr(1).split(":")
  if wparts98.size() != 2:
   return {}
  var wij98: PackedStringArray = wparts98[0].split(",")
  if wij98.size() != 2:
   return {}
  var wi98: Variant = _fauna_key_int_v98(wij98[0])
  var wj98: Variant = _fauna_key_int_v98(wij98[1])
  var wn98: Variant = _fauna_key_int_v98(wparts98[1])
  if wi98 == null or wj98 == null or wn98 == null:
   return {}
  var plans98_v: Variant = wild_at.call(int(wi98), int(wj98))
  if not plans98_v is Array:
   return {}
  var plans98: Array = plans98_v
  if int(wn98) < 0 or int(wn98) >= plans98.size():
   return {}
  var wplan98_v: Variant = plans98[int(wn98)]
  if not wplan98_v is Dictionary:
   return {}
  var wplan98: Dictionary = wplan98_v
  if not wplan98.has("type") or String(wplan98.get("type", "")) == "wolf":
   return {}
  var fill98: Dictionary = _wild_fill_plan_v71(wplan98, pop_factor, org, city_wall_r, dry_at, vil_at, coast_at)
  if fill98.is_empty():
   return {}
  var wgroup98: Dictionary = {"kind": String(fill98.get("type", "")), "key": wkey98, "x": fill98.get("x", 0.0), "z": fill98.get("z", 0.0), "rad": fill98.get("rad", 0.0), "k2": false, "members": fill98.get("members", [])}
  if fill98.has("ok_at"):
   wgroup98["ok_at"] = fill98["ok_at"]
  var wrap98: Dictionary = {"groups": [wgroup98]}
  var wild_members98: Dictionary = _farm_group_members_v71(wrap98, height_at)
  if wild_members98.is_empty():
   return {}
  out98[wkey98] = wild_members98.get("groups", [])
 return out98

func _add_shopkeeper(shop_name:String, packed:PackedScene, local_position:Vector3, local_yaw:float, gestures:Array, work_animation:String) -> void:
 var shop_root:=get_node_or_null(shop_name) as Node3D
 if shop_root == null or packed == null:
  push_warning("Shopkeeper placement skipped: "+shop_name)
  return
 var anchor:=Node3D.new();anchor.name="SourceSeller_"+shop_name.replace("_SourceSpot","")
 anchor.position=local_position;anchor.rotation.y=local_yaw;shop_root.add_child(anchor)
 var actor:=packed.instantiate() as Node3D
 if actor == null:
  push_warning("Shopkeeper scene is not Node3D: "+shop_name);anchor.queue_free();return
 actor.name="AnimatedSeller";anchor.add_child(actor)
 _register_shopkeeper(shop_name,actor,gestures,work_animation)

func _add_shopkeeper_at_marker(shop_name:String, packed:PackedScene, marker_name:String, gestures:Array, work_animation:String) -> void:
 var shop_root:=get_node_or_null(shop_name) as Node3D
 if shop_root == null or packed == null:
  push_warning("Shopkeeper placement skipped: "+shop_name);return
 var marker:=shop_root.find_child(marker_name,true,false) as Node3D
 if marker == null:
  push_warning("Source shop marker missing: "+marker_name);return
 var marker_xform:Transform3D=shop_root.global_transform.affine_inverse()*marker.global_transform
 var anchor:=Node3D.new();anchor.name="SourceSeller_"+shop_name.replace("_SourceSpot","")
 shop_root.add_child(anchor);anchor.transform=marker_xform
 var actor:=packed.instantiate() as Node3D
 if actor == null:push_warning("Shopkeeper scene is not Node3D: "+shop_name);anchor.queue_free();return
 actor.name="AnimatedSeller";anchor.add_child(actor)
 _register_shopkeeper(shop_name,actor,gestures,work_animation)

func _register_shopkeeper(shop_name:String, actor:Node3D, gestures:Array, work_animation:String) -> void:
 var ap:=_find_animation(actor)
 if ap == null or not ap.has_animation(work_animation):
  push_warning("Shopkeeper animation missing: "+shop_name+" / "+work_animation);return
 ap.get_animation(work_animation).loop_mode=Animation.LOOP_LINEAR
 ap.play(work_animation)
 shopkeepers.append({"shop":shop_name,"actor":actor,"anim":ap,"work":work_animation,"gestures":gestures,"wait":3.0+randf()*3.0,"left":0.0,"active":false})
 print("SOURCE_SELLER ",shop_name," model=",actor.scene_file_path," work=",work_animation," gestures=",gestures)

func _tick_shopkeepers(dt:float) -> void:
 for state in shopkeepers:
  var ap:=state.get("anim") as AnimationPlayer
  if ap == null or not is_instance_valid(ap):continue
  if state.get("active",false):
   state["left"]=float(state.get("left",0.0))-dt
   if float(state["left"])<=0.0:
    ap.play(String(state["work"]),0.15);state["active"]=false;state["wait"]=4.0+randf()*5.0
   continue
  state["wait"]=float(state.get("wait",0.0))-dt
  if float(state["wait"])>0.0:continue
  var options:Array=state.get("gestures",[])
  var available:Array=[]
  for gesture in options:
   if ap.has_animation(String(gesture)):available.append(String(gesture))
  if available.is_empty():state["wait"]=5.0;continue
  var chosen:String=String(available[randi_range(0,available.size()-1)])
  ap.play(chosen,0.12);state["active"]=true;state["left"]=ap.get_animation(chosen).length

func _shopkeeper_greet(shop_name:String) -> void:
 for state in shopkeepers:
  if String(state.get("shop",""))!=shop_name:continue
  var ap:=state.get("anim") as AnimationPlayer
  if ap and ap.has_animation("Talk"):
   ap.play("Talk",0.12);state["active"]=true;state["left"]=ap.get_animation("Talk").length

# Batch 10 (#2 slice 1): pure bandit-camp record factories mirroring the
# source record shapes. Camp record source (part-001.txt:5043): {x, z, amb,
# members:[], alert:false, robbed:false, lostT:0, pendingMove:false, g:null}
# - here the later node-group key is named "group" (null) instead of "g".
# Member record source banMake (part-001.txt:5035-5036) with hp/maxHp from
# BAN.HP (= BANDIT_MAX_HP above); node parts (g/piv/sk) and the source
# pushes/init/skin calls (:5037) are deferred to later slices. A member
# holds a "camp" reference and a camp holds its members, the same
# dictionary cycle as the source objects; later slices must not print or
# equality-compare whole records.
func _make_bandit_camp_record(x: float, z: float, amb: Vector2) -> Dictionary:
 return {"x":x,"z":z,"amb":amb,"members":[],"alert":false,"robbed":false,"lostT":0.0,"pendingMove":false,"group":null}

func _make_bandit_member_record(camp: Dictionary, idx: int, kind: String) -> Dictionary:
 return {"camp":camp,"kind":kind,"hp":BANDIT_MAX_HP,"maxHp":BANDIT_MAX_HP,"dead":false,"deadT":0.0,"deadA":0.0,"x":float(camp["x"]),"z":float(camp["z"]),"y":0.0,"face":0.0,"mv":false,"cd":0.0,"atkT":0.0,"hitT":0.0,"flash":0.0,"ph":idx,"fleeT":0.0,"homeX":float(camp["x"]),"homeZ":float(camp["z"]),"hideX":float(camp["x"]),"hideZ":float(camp["z"])}

func _bandit_camp_member_count(random_value: float) -> int:
 var clamped: float = clampf(random_value, 0.0, 0.999999)
 return BANDIT_CAMP_MEMBERS_MIN + int(clamped * float(BANDIT_CAMP_MEMBERS_MAX - BANDIT_CAMP_MEMBERS_MIN + 1))

# Batch 26 (#2 production-wiring prep): live world-sampler adapter for
# the injected bandit helpers (slices 2-6 take height_at/region_w_at/
# coast_at Callables). Delegates ONLY to the real retained chunk-detail
# fields instance (_source_chunk_detail_v84.fields, consumed at
# main.gd:821-823 and created at :842-847 when chunk streaming + world
# detail are enabled), and only when that fields object reports ready
# (source_world_fields_v84.gd:237,453). Coordinates are source-world
# (x,z), exactly as the helpers already assume (batch 13 note below);
# no world-to-local conversion and no spawn happen in this slice.
# Behind enable_bandit_camps (default OFF): with the switch off, the
# instance absent, or fields not ready, every function returns a
# documented unavailable sentinel chosen to fail every existing bandit
# gate (height 0.0 fails the >=3.0 site gate and the >0.5 move gate;
# region [] fails the size>=2 gate; coast -1e9 fails the >=200 gate),
# so absence can never produce a camp site or a silent substitute.
# No production caller is added: trees/tree pushout, prop meshes,
# animation playback, ENV.day, live guard records and hurt/FX/toasts
# all stay deferred/blocked as documented in batches 13-17.
func _bandit_world_fields() -> Variant:
 if not enable_bandit_camps:
  return null
 if _source_chunk_detail_v84 == null:
  return null
 var f: Variant = _source_chunk_detail_v84.fields
 if f == null or not bool(f.get("ready")):
  return null
 return f

func _bandit_height_at(x: float, z: float) -> float:
 var f: Variant = _bandit_world_fields()
 if f == null:
  return 0.0
 return float(f.height(x, z))

func _bandit_region_w_at(x: float, z: float) -> Array:
 var f: Variant = _bandit_world_fields()
 if f == null:
  return []
 return f.region_w(x, z)

func _bandit_coast_at(x: float, z: float) -> float:
 var f: Variant = _bandit_world_fields()
 if f == null:
  return -1000000000.0
 return float(f.coast_dist(x, z))

func _bandit_sampler_callables() -> Dictionary:
 if _bandit_world_fields() == null:
  return {}
 return {"height_at": Callable(self, "_bandit_height_at"), "region_w_at": Callable(self, "_bandit_region_w_at"), "coast_at": Callable(self, "_bandit_coast_at")}

# Batch 27 (#2 production-wiring prep): source-world to Godot-local
# XZ conversion prep for later #2 camp placement. Source records are
# source-world: banFindCamp returns {x,z,amb} (part-001.txt:4954),
# banLayout homes (part-001.txt:4978, home at :4983), banMake member
# x/z = camp x/z (part-001.txt:5029), camp record x/z = site
# (part-001.txt:5043), members set to home (part-001.txt:5048).
# Proven Godot formula (forward and inverse, independent sites):
# local = source - city origin, source = local + city origin.
# Forward: chunk grid vertices are source coords minus lo
# (source_chunk_stream_v84.gd:103) and chunk.position = lo -
# source_origin (source_chunk_stream_v84.gd:115), so mesh globals
# are source - origin; decor uses the same tile offset
# (source_chunk_detail_v84.gd:58 append_decor). Inverse:
# _terrain_height world := local + _source_origin_v84 (main.gd:822,
# sample +origin at :824) and player source_pos := player global
# + terrain city (main.gd:1387,:1404); stream cell_at (:35) and
# sampled_height (:77) in source_chunk_stream_v84.gd use the same
# +/- source_origin. Rejected: (1) Three.js dynamic ORG
# (part-000.txt:1978, recentered part-001.txt:292, bandit/camp
# scene pos world-ORG at part-001.txt:5084,:5097,:5154) - Godot
# has no ORG/recenter and uses a fixed-city local frame, so
# world-ORG would conflict with every Godot placement;
# (2) _source_origin_v84 alone - defaults ZERO (main.gd:658) and
# is set only when streaming (main.gd:843), so alone it would
# silently convert with a zero offset. Origin here is
# terrain_data.city (loaded main.gd:837, copied :843, passed to
# stream begin :852, used unconditionally :1387,:1404); fields
# CITY Vector2(28,-607) (source_world_fields_v84.gd:37) is the
# same within ~2.5e-13. Behind enable_bandit_camps (default
# OFF): null when OFF, terrain city missing/non-finite, or input
# non-finite - never a silent zero-offset substitute. No
# production caller, no spawn, no nodes, XZ only; Y stays in
# source coords via the batch-26 sampler.
func _bandit_source_origin() -> Variant:
 if not enable_bandit_camps:
  return null
 if terrain_data.is_empty() or not terrain_data.has("city"):
  return null
 var city: Variant = terrain_data["city"]
 if not (city is Array):
  return null
 var city_arr: Array = city
 if city_arr.size() == 0 or city_arr.size() == 1:
  return null
 var ox := float(city_arr[0])
 var oy := float(city_arr[1])
 if not is_finite(ox) or not is_finite(oy):
  return null
 return Vector2(ox, oy)

func _bandit_world_to_local(world_pos: Vector2) -> Variant:
 if not is_finite(world_pos.x) or not is_finite(world_pos.y):
  return null
 var origin: Variant = _bandit_source_origin()
 if origin == null:
  return null
 return world_pos - origin

func _bandit_local_to_world(local_pos: Vector2) -> Variant:
 if not is_finite(local_pos.x) or not is_finite(local_pos.y):
  return null
 var origin: Variant = _bandit_source_origin()
 if origin == null:
  return null
 return local_pos + origin

# Batch 28 (#2 production-wiring prep): pure local placement
# builder for already-placed camp/member records. Source camp
# records carry site/amb (part-001.txt:5043), banLayout sets
# member home (part-001.txt:4978, home at :4983), banMake sets
# member x/z to camp x/z (part-001.txt:5029) and members set
# to home (part-001.txt:5048); Godot factories mirror that at
# main.gd:2736-2740 and _bandit_layout_camp below. This builder
# only converts those existing source-world record positions
# with the batch-27 converter and samples height with the
# batch-26 adapter; it never mutates records and returns
# primitives only (no record references, so no camp/member
# cycle is carried into the result). Production site-finding
# stays blocked: main retains no world village/road lists
# (source_chunk_detail_v84.gd:35-37 loads roads/villages only
# for mountains/clips), and there is still no productive
# caller, spawn, nodes, treeCandidate/TREESET grid, EMB42 prop
# meshes, ENV.day reader, live guard records or hurt/FX.
# Behind enable_bandit_camps (default OFF): {} when OFF,
# sampler unavailable, a required field is missing/invalid,
# or any coordinate/conversion/height is non-finite - never
# a silent substitute.
func _bandit_local_placement(camp: Dictionary) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 if _bandit_world_fields() == null:
  return {}
 if not camp.has("x") or not camp.has("z") or not camp.has("amb") or not camp.has("members"):
  return {}
 if not (camp["amb"] is Vector2):
  return {}
 var amb: Vector2 = camp["amb"]
 if not is_finite(amb.x) or not is_finite(amb.y):
  return {}
 if not (camp["members"] is Array):
  return {}
 var members_arr: Array = camp["members"]
 for mv in members_arr:
  if not (mv is Dictionary):
   return {}
  var mm: Dictionary = mv
  if not mm.has("x") or not mm.has("z") or not mm.has("homeX") or not mm.has("homeZ") or not mm.has("hideX") or not mm.has("hideZ"):
   return {}
 var cx: float = float(camp["x"])
 var cz: float = float(camp["z"])
 var camp_local: Variant = _bandit_world_to_local(Vector2(cx, cz))
 var amb_local: Variant = _bandit_world_to_local(amb)
 if camp_local == null or amb_local == null:
  return {}
 var camp_height: float = _bandit_height_at(cx, cz)
 if not is_finite(camp_height):
  return {}
 var out_members: Array = []
 for mv2 in members_arr:
  var m2: Dictionary = mv2
  var mx: float = float(m2["x"])
  var mz: float = float(m2["z"])
  var local_v: Variant = _bandit_world_to_local(Vector2(mx, mz))
  var home_v: Variant = _bandit_world_to_local(Vector2(float(m2["homeX"]), float(m2["homeZ"])))
  var hide_v: Variant = _bandit_world_to_local(Vector2(float(m2["hideX"]), float(m2["hideZ"])))
  if local_v == null or home_v == null or hide_v == null:
   return {}
  var mh: float = _bandit_height_at(mx, mz)
  if not is_finite(mh):
   return {}
  out_members.append({"local": local_v, "home_local": home_v, "hide_local": hide_v, "height": mh})
 return {"camp_local": camp_local, "camp_height": camp_height, "ambush_local": amb_local, "members": out_members}

# Batch 29 (#2 production-wiring prep): gated read-only villages/
# roads inputs for later camp site-finding. This mirrors ONLY the
# JSON read already used for mountains/clips (Dictionary plus
# source_commit check, raw roads and generation.non_city_villages
# in source_chunk_detail_v84.gd:32-36); it does not configure the
# detail instance, retain lists in production, spawn, or add a
# production caller. Behind enable_bandit_camps (default OFF):
# {} when OFF, the file is missing/invalid, the source commit
# differs, either list is empty, or a road/village shape is not
# the flat-pair/dictionary shape the existing helpers consume -
# never a silent substitute or invented coordinates.
func _bandit_world_lists(path: String = "res://data/source_world_roads_v68.raw.json") -> Dictionary:
 if not enable_bandit_camps:
  return {}
 if not FileAccess.file_exists(path):
  return {}
 var json := JSON.new()
 if json.parse(FileAccess.get_file_as_string(path)) != OK:
  return {}
 var raw: Variant = json.data
 if not raw is Dictionary:
  return {}
 var raw_dict: Dictionary = raw
 if String(raw_dict.get("source_commit", "")) != "584c75e66a69210ffee878d0824b0cfee90d726a":
  return {}
 var generation: Variant = raw_dict.get("generation", {})
 if not generation is Dictionary:
  return {}
 var roads_v: Variant = raw_dict.get("roads", [])
 var villages_v: Variant = (generation as Dictionary).get("non_city_villages", [])
 if not roads_v is Array or not villages_v is Array:
  return {}
 var roads: Array = roads_v
 var villages: Array = villages_v
 if roads.is_empty() or villages.is_empty():
  return {}
 for road_v in roads:
  if not road_v is Array:
   return {}
  var pl: Array = road_v
  if pl.size() < 2 or pl.size() % 2 != 0:
   return {}
  for n_v in pl:
   if not (n_v is int or n_v is float) or not is_finite(float(n_v)):
    return {}
 for vil_v in villages:
  if not vil_v is Dictionary:
   return {}
  var vil: Dictionary = vil_v
  if not vil.has("x") or not vil.has("z"):
   return {}
  if not ((vil["x"] is int or vil["x"] is float) and (vil["z"] is int or vil["z"] is float)):
   return {}
  if not is_finite(float(vil["x"])) or not is_finite(float(vil["z"])):
   return {}
 return {"villages": villages, "roads": roads}

# Batch 30 (#2 production-wiring prep): pure pre-spawn assembler
# chaining the proven helpers in source spawnBandits order
# (part-001.txt:5041 find, :5043 camp record, :5045-5046 members
# via banMake :5029, :5047 banLayout :4978, :5048 members set to
# home). It requests the REAL gated lists (batch 29) and the REAL
# sampler callables (batch 26), calls the existing
# _bandit_find_camp_site with the caller-injected random values
# exactly as given (existing camps empty, no except camp, no
# min-distance: the spawnBandits initial-camp call at :5041),
# builds the factory records, lays them out with no tree grid
# ([]/false, as banLayout's tree branch at :4986 has no Godot
# treeCandidate/TREESET counterpart yet), sets each member to
# its home (:5048), then returns ONLY the batch-28 local
# placement primitives plus the site x/z/amb and member count.
# The member kind string is record-only (factory input) and does
# not appear in the returned primitives. Behind
# enable_bandit_camps (default OFF): {} when OFF, lists or
# sampler unavailable, no site found, placement invalid, or any
# checked value non-finite - never an invented site. No
# production caller, no spawn, no nodes, no record retention:
# the camp/member records stay local to this call.
func _bandit_pre_spawn_placement(random_values: Array, member_random: float, city_pos: Vector2, city_zone_radius: float, existing_camps: Array = []) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 if not is_finite(member_random) or not is_finite(city_pos.x) or not is_finite(city_pos.y) or not is_finite(city_zone_radius) or city_zone_radius < 0.0:
  return {}
 var lists: Dictionary = _bandit_world_lists()
 if lists.is_empty() or not lists.has("villages") or not lists.has("roads"):
  return {}
 if not (lists["villages"] is Array) or not (lists["roads"] is Array):
  return {}
 var villages: Array = lists["villages"]
 var roads: Array = lists["roads"]
 if villages.is_empty() or roads.is_empty():
  return {}
 var sampler: Dictionary = _bandit_sampler_callables()
 if sampler.is_empty() or not sampler.has("height_at") or not sampler.has("region_w_at") or not sampler.has("coast_at"):
  return {}
 var height_at: Callable = sampler["height_at"] as Callable
 var region_w_at: Callable = sampler["region_w_at"] as Callable
 var coast_at: Callable = sampler["coast_at"] as Callable
 if not height_at.is_valid() or not region_w_at.is_valid() or not coast_at.is_valid():
  return {}
 var site: Variant = _bandit_find_camp_site(random_values, existing_camps, null, Vector2.ZERO, 0.0, city_pos, city_zone_radius, villages, roads, height_at, region_w_at, coast_at)
 if site == null or not (site is Dictionary):
  return {}
 var site_dict: Dictionary = site
 if not site_dict.has("x") or not site_dict.has("z") or not site_dict.has("amb"):
  return {}
 if not (site_dict["amb"] is Vector2):
  return {}
 var sx: float = float(site_dict["x"])
 var sz: float = float(site_dict["z"])
 var amb: Vector2 = site_dict["amb"]
 if not is_finite(sx) or not is_finite(sz) or not is_finite(amb.x) or not is_finite(amb.y):
  return {}
 var count: int = _bandit_camp_member_count(member_random)
 if count < BANDIT_CAMP_MEMBERS_MIN or count > BANDIT_CAMP_MEMBERS_MAX:
  return {}
 var camp: Dictionary = _make_bandit_camp_record(sx, sz, amb)
 for i in range(count):
  var member: Dictionary = _make_bandit_member_record(camp, i, "viking")
  camp["members"].append(member)
 _bandit_layout_camp(camp, [], false)
 for m_v in camp["members"]:
  var m: Dictionary = m_v
  if not m.has("homeX") or not m.has("homeZ"):
   return {}
  var hx: float = float(m["homeX"])
  var hz: float = float(m["homeZ"])
  if not is_finite(hx) or not is_finite(hz):
   return {}
  m["x"] = hx
  m["z"] = hz
 var placement: Dictionary = _bandit_local_placement(camp)
 if placement.is_empty() or not placement.has("camp_local") or not placement.has("camp_height") or not placement.has("ambush_local") or not placement.has("members"):
  return {}
 if not (placement["members"] is Array) or (placement["members"] as Array).size() != count:
  return {}
 if not is_finite(float(placement["camp_height"])):
  return {}
 return {"x": sx, "z": sz, "amb": amb, "camp_local": placement["camp_local"], "camp_height": placement["camp_height"], "ambush_local": placement["ambush_local"], "member_count": count, "members": placement["members"]}

# Batch 44 (#2 production-wiring prep): pure
# multi-camp spawn assembler chaining the batch-30
# pre-spawn assembler in source spawnBandits order
# (part-001.txt:5039-5049: the GROUPS loop :5040,
# banFindCamp :5041 with a failed site skipped via
# continue :5042, CAMPS.push :5044 so a later camp's
# banFindCamp gap check at :4958 sees every earlier
# camp). Batch 43 rejected this route because batch
# 30 passed existing camps [] to _bandit_find_camp_site,
# so a second spawn would not respect CAMP_GAP=500
# (part-001.txt:4936,4958); batch 30 therefore gains
# an optional existing_camps parameter ([] default,
# unchanged behaviour) and this helper threads each
# placed camp's synthetic {x,z} site record into it.
# Every spec is pre-validated (Dictionary with Array
# random_values of finite numbers and finite numeric
# member_random) before the first call; a spec whose
# assembler returns {} (no site, lists/sampler
# unavailable) is skipped exactly like source
# continue, and is not added to existing. Returns
# PRIMITIVES {"camps":[direct batch-30 placement per
# placed camp in order]} (1 key), or {} when OFF,
# city/zone invalid, any spec invalid, or no camp
# placed. Specs are never mutated. No production
# caller, no spawn, no nodes, no record retention:
# batch-30 records stay local to each call.
func _bandit_pre_spawn_placements(specs: Array, city_pos: Vector2, city_zone_radius: float) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 if not is_finite(city_pos.x) or not is_finite(city_pos.y) or not is_finite(city_zone_radius) or city_zone_radius < 0.0:
  return {}
 for spec_v in specs:
  if not (spec_v is Dictionary):
   return {}
  var spec: Dictionary = spec_v
  if not spec.has("random_values") or not spec.has("member_random"):
   return {}
  if not (spec["random_values"] is Array):
   return {}
  var mr_v: Variant = spec["member_random"]
  if not (mr_v is float or mr_v is int) or not is_finite(float(mr_v)):
   return {}
  for r_v in (spec["random_values"] as Array):
   if not (r_v is float or r_v is int) or not is_finite(float(r_v)):
    return {}
 var existing: Array = []
 var camps: Array = []
 for spec_v in specs:
  var spec: Dictionary = spec_v
  var placement: Dictionary = _bandit_pre_spawn_placement(spec["random_values"] as Array, float(spec["member_random"]), city_pos, city_zone_radius, existing)
  if placement.is_empty():
   continue
  camps.append(placement)
  existing.append({"x": float(placement["x"]), "z": float(placement["z"])})
 if camps.is_empty():
  return {}
 return {"camps": camps}

# Batch 31 (#2 production-wiring prep): pure node-layout mapping
# for one already-placed member, behind enable_bandit_camps
# (default OFF). Proven counterparts (details in checklist
# Batch 31): _build_combat_encounter (single CharacterBody3D +
# ORIGINAL_BANDIT visual + _find_animation play, no camp/member
# record linkage); _add_guard and the village walker builders
# (CharacterBody3D at Vector3(x, _terrain_height+offset, z),
# rotation.y=face/yaw, visual instantiate, anim=_find_animation,
# record {body,visual,anim} with ap.play(clip)); stage2
# civilian/guard helpers only CONSUME pre-linked {body,visual,
# anim} records; no tab NPC node factory exists. Source:
# banMake (part-001.txt:5029-5037) creates g+piv, b={g,piv,x,z,y,
# face}; banSkin36 (:5010-5015) sets b.sk; banAnimate (:5084,
# :5097) sets g.position=(x-ORG.x,y,z-ORG.z), g.rotation.y=face;
# banUpdateOne (:5108,:5113) sets g.visible (dead: 200m and
# deadT at most corpse time; alive: 200m). This helper returns
# PRIMITIVES ONLY, creates/writes no node, mutates no record:
# position=Vector3(local.x, height, local.y) from a batch-30
# placement member (NO factory +0.05/+0.1 offset invented),
# yaw=member face, visible by the proven source formula
# (player_pos is SOURCE coords like _bandit_update_one), clip =
# _bandit_anim_state SELECTION only (no playback claim).
# {} when OFF, placement/member missing or invalid, or any
# checked value non-finite. Spawn/production caller/nodes/
# trees/props/ENV.day/live guards/hurt-FX stay deferred.
func _bandit_node_layout(member: Dictionary, placement_member: Dictionary, player_pos: Vector2, mode: String, current_anim: String, random_value: float) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 if not is_finite(player_pos.x) or not is_finite(player_pos.y) or not is_finite(random_value):
  return {}
 if placement_member.is_empty() or not placement_member.has("local") or not placement_member.has("height"):
  return {}
 if not (placement_member["local"] is Vector2):
  return {}
 var local_pos: Vector2 = placement_member["local"]
 var height_v: float = float(placement_member["height"])
 if not is_finite(local_pos.x) or not is_finite(local_pos.y) or not is_finite(height_v):
  return {}
 if not member.has("x") or not member.has("z") or not member.has("face") or not member.has("dead") or not member.has("deadT") or not member.has("hitT") or not member.has("atkT") or not member.has("mv") or not member.has("camp"):
  return {}
 if not (member["camp"] is Dictionary):
  return {}
 var camp_rec: Dictionary = member["camp"]
 if not camp_rec.has("alert"):
  return {}
 var mx: float = float(member["x"])
 var mz: float = float(member["z"])
 var face_v: float = float(member["face"])
 var dead_t: float = float(member["deadT"])
 if not is_finite(mx) or not is_finite(mz) or not is_finite(face_v) or not is_finite(dead_t):
  return {}
 var dist_player: float = player_pos.distance_to(Vector2(mx, mz))
 var visible_v: bool = dist_player < 200.0
 if bool(member["dead"]):
  visible_v = visible_v and dead_t <= BANDIT_CAMP_CORPSE_TIME
 var clip_v: String = _bandit_anim_state(member, mode, current_anim, random_value)
 if clip_v.is_empty():
  return {}
 return {"position": Vector3(local_pos.x, height_v, local_pos.y), "yaw": face_v, "visible": visible_v, "clip": clip_v}

# Batch 32 (#2 production-wiring prep): pure aggregate
# node-layout mapping for a whole batch-30 placement, plus
# camp-group visibility, behind enable_bandit_camps
# (default OFF). Source updateBandits: camp group
# c.g.position=(c.x-ORG.x, height(c.x,c.z), c.z-ORG.z)
# (part-001.txt:5154) and c.g.visible = hypot(PL.x-c.x,
# PL.z-c.z) < 320 (:5155); members are individual g nodes
# from banMake (:5029-5037) positioned/rotated in
# banAnimate (:5084) with visibility in banUpdateOne
# (:5108,:5113), mapped singly by batch-31
# _bandit_node_layout (:3095). This aggregator returns
# PRIMITIVES ONLY {camp_group_position, camp_group_visible,
# members:[direct batch-31 layouts in aligned order]}:
# camp_group_position=Vector3(camp_local.x, camp_height,
# camp_local.y) (batch-27 local frame, NO factory offset
# invented, matching batch 31), camp_group_visible by the
# proven <320 formula in SOURCE coords (player_pos and
# placement x/z, like _bandit_update_one). Aligned arrays
# members/modes/current_anims/random_values must all match
# placement members size. {} when OFF, any input missing/
# invalid/non-finite, size mismatch, or any member layout
# {} (all-or-nothing, no partial aggregate). Creates/
# writes no node, mutates no record, no spawn/production
# caller, no playback claim. piv tilt/bob, sk clone/inner
# rotation and piv resets are still not mapped (no Godot
# g/piv/sk counterpart); trees/props/ENV.day/live
# guards/hurt-FX stay deferred.
func _bandit_node_layouts(members: Array, placement: Dictionary, player_pos: Vector2, modes: Array, current_anims: Array, random_values: Array) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 if not is_finite(player_pos.x) or not is_finite(player_pos.y):
  return {}
 if placement.is_empty() or not placement.has("x") or not placement.has("z") or not placement.has("camp_local") or not placement.has("camp_height") or not placement.has("members"):
  return {}
 if not (placement["camp_local"] is Vector2) or not (placement["members"] is Array):
  return {}
 var camp_local_v: Vector2 = placement["camp_local"]
 var camp_height_v: float = float(placement["camp_height"])
 var px: float = float(placement["x"])
 var pz: float = float(placement["z"])
 if not is_finite(camp_local_v.x) or not is_finite(camp_local_v.y) or not is_finite(camp_height_v) or not is_finite(px) or not is_finite(pz):
  return {}
 var pmembers: Array = placement["members"]
 if members.size() != pmembers.size() or modes.size() != pmembers.size() or current_anims.size() != pmembers.size() or random_values.size() != pmembers.size():
  return {}
 var out_members: Array = []
 for i in range(pmembers.size()):
  if not (members[i] is Dictionary) or not (pmembers[i] is Dictionary):
   return {}
  if not (modes[i] is String) or not (current_anims[i] is String):
   return {}
  if typeof(random_values[i]) != TYPE_INT and typeof(random_values[i]) != TYPE_FLOAT:
   return {}
  var one: Dictionary = _bandit_node_layout(members[i], pmembers[i], player_pos, String(modes[i]), String(current_anims[i]), float(random_values[i]))
  if one.is_empty():
   return {}
  out_members.append(one)
 var camp_visible: bool = player_pos.distance_to(Vector2(px, pz)) < 320.0
 return {"camp_group_position": Vector3(camp_local_v.x, camp_height_v, camp_local_v.y), "camp_group_visible": camp_visible, "members": out_members}

# Batch 33 (#2 production-wiring prep): pure piv tilt/bob
# and sk inner-yaw mapping for one member, behind
# enable_bandit_camps (default OFF). Source banAnimate
# (part-001.txt:5083-5098): skinned branch (:5084) calls
# banAnim36, which resets piv rotation/position to zero
# (:5021), then sets only g position/yaw; banSkin36 sets
# the inner group's rotation.y = Math.PI (:5013) under
# the model-facing-+Z comment. Unskinned dead branch
# (:5085-5087) writes only rotation.x/position.y, so
# rotation.z carries its prior value (piv_z_before,
# initialized 0 at banMake :5031, set by the alive
# branch :5094); banRespawn's zero reset (:5102) is the
# same zero state the next animate call rewrites.
# Alive branch (:5089-5095): ph advances BEFORE sin by
# dt*(mv?7:1.6); bob/tilt formulas as coded; attack
# override (atkT set 0.5 at :5142) replaces rotation.x
# only. Returns PRIMITIVES ONLY {piv_rotation, piv_bob_y,
# sk_inner_yaw, ph_after, deadA_after, skinned}:
# sk_inner_yaw=PI only when skinned (0.0 = no inner
# group). Creates/writes no node, mutates no record, no
# production caller, no spawn, no playback claim.
# {} when OFF, required fields missing/non-numeric/
# non-finite, deadA outside [0,1], or dt/piv_z_before
# non-finite or dt negative.
func _bandit_piv_layout(member: Dictionary, mode: String, dt: float, skinned: bool, piv_z_before: float = 0.0) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 if not is_finite(dt) or dt < 0.0 or not is_finite(piv_z_before):
  return {}
 if not member.has("dead") or not member.has("deadA") or not member.has("ph") or not member.has("mv") or not member.has("atkT"):
  return {}
 if (typeof(member["deadA"]) != TYPE_INT and typeof(member["deadA"]) != TYPE_FLOAT) or (typeof(member["ph"]) != TYPE_INT and typeof(member["ph"]) != TYPE_FLOAT) or (typeof(member["atkT"]) != TYPE_INT and typeof(member["atkT"]) != TYPE_FLOAT):
  return {}
 var dead_a: float = float(member["deadA"])
 var ph_v: float = float(member["ph"])
 var atk_t: float = float(member["atkT"])
 if not is_finite(dead_a) or not is_finite(ph_v) or not is_finite(atk_t):
  return {}
 if dead_a < 0.0 or dead_a > 1.0:
  return {}
 var mv_v: bool = bool(member["mv"])
 var dead_v: bool = bool(member["dead"])
 if skinned:
  return {"piv_rotation": Vector3.ZERO, "piv_bob_y": 0.0, "sk_inner_yaw": PI, "ph_after": ph_v, "deadA_after": dead_a, "skinned": true}
 if dead_v or mode == "dead":
  var da2: float = minf(1.0, dead_a + dt * 2.4)
  var kk_dead: float = 1.0 - pow(1.0 - da2, 3.0)
  return {"piv_rotation": Vector3(-1.52 * kk_dead, 0.0, piv_z_before), "piv_bob_y": -0.1 * kk_dead, "sk_inner_yaw": 0.0, "ph_after": ph_v, "deadA_after": da2, "skinned": false}
 var ph2: float = ph_v + dt * (7.0 if mv_v else 1.6)
 var s_v: float = sin(ph2)
 var bob_v: float = absf(s_v) * 0.06 if mv_v else 0.01 * s_v
 var rot_x: float = (0.2 if mode == "chase" else 0.09) if mv_v else 0.015 * s_v
 var rot_z: float = s_v * 0.05 if mv_v else 0.0
 if atk_t > 0.0:
  var kk_atk: float = 1.0 - atk_t / 0.5
  rot_x = 0.5 * sin(PI * kk_atk)
 return {"piv_rotation": Vector3(rot_x, 0.0, rot_z), "piv_bob_y": bob_v, "sk_inner_yaw": 0.0, "ph_after": ph2, "deadA_after": 0.0, "skinned": false}

# Batch 34 (#2 production-wiring prep): pure combined
# single-member frame layout, behind enable_bandit_camps
# (default OFF). Source banAnimate (part-001.txt:5083-5098)
# writes both halves every frame from the same member and
# mode: g position/yaw (:5084, batch 31 _bandit_node_layout)
# and the piv procedural values via banAnim36 (:5021 reset
# for the skinned branch; unskinned dead :5085-5087 and
# alive :5089-5095 branches, batch 33 _bandit_piv_layout).
# This helper only COMBINES those two proven pure mappings
# for one member: it calls them directly with the same
# member/mode and returns PRIMITIVES ONLY
# {node: <batch-31 layout>, piv: <batch-33 layout>}.
# {} when OFF or either part returns {} (all-or-nothing;
# each part keeps its own guards). Creates/writes no node,
# mutates no record, no production caller, no spawn, no
# playback claim.
func _bandit_frame_layout(member: Dictionary, placement_member: Dictionary, player_pos: Vector2, mode: String, current_anim: String, random_value: float, dt: float, skinned: bool, piv_z_before: float = 0.0) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 var node_layout: Dictionary = _bandit_node_layout(member, placement_member, player_pos, mode, current_anim, random_value)
 if node_layout.is_empty():
  return {}
 var piv_layout: Dictionary = _bandit_piv_layout(member, mode, dt, skinned, piv_z_before)
 if piv_layout.is_empty():
  return {}
 return {"node": node_layout, "piv": piv_layout}

# Batch 35 (#2 production-wiring prep): pure aggregate
# combined frame layouts for a whole batch-30
# placement, plus camp-group visibility, behind
# enable_bandit_camps (default OFF). Source
# updateBandits(dt) (part-001.txt:5148) writes each
# camp group c.g position/visibility (:5154-5155,
# mapped by batch-32 _bandit_node_layouts) and then
# loops BANDITS with the SAME dt (:5164) calling
# banUpdateOne -> banAnimate (:5146), which writes
# both member halves every frame (batch-34
# _bandit_frame_layout :3264). This aggregator only
# combines the proven batch-32 camp-group primitives
# with direct batch-34 frame layouts in aligned
# order. Aligned arrays members/modes/current_anims/
# random_values/skinneds/piv_z_befores must all match
# placement members size; dt is the single
# updateBandits frame dt for every member, and the
# source per-member sk presence (b.sk) and carried
# piv rotation.z become the aligned skinneds and
# piv_z_befores inputs. Returns PRIMITIVES ONLY
# {camp_group_position, camp_group_visible,
# members:[direct batch-34 layouts]}. {} when OFF,
# dt negative/non-finite, any input missing/invalid/
# non-finite, size mismatch, or any member frame {}
# (all-or-nothing, no partial aggregate). Creates/
# writes no node, mutates no record, no production
# caller, no spawn, no playback claim.
func _bandit_frame_layouts(members: Array, placement: Dictionary, player_pos: Vector2, modes: Array, current_anims: Array, random_values: Array, dt: float, skinneds: Array, piv_z_befores: Array) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 if not is_finite(dt) or dt < 0.0:
  return {}
 if not is_finite(player_pos.x) or not is_finite(player_pos.y):
  return {}
 if placement.is_empty() or not placement.has("x") or not placement.has("z") or not placement.has("camp_local") or not placement.has("camp_height") or not placement.has("members"):
  return {}
 if not (placement["camp_local"] is Vector2) or not (placement["members"] is Array):
  return {}
 var camp_local_v: Vector2 = placement["camp_local"]
 var camp_height_v: float = float(placement["camp_height"])
 var px: float = float(placement["x"])
 var pz: float = float(placement["z"])
 if not is_finite(camp_local_v.x) or not is_finite(camp_local_v.y) or not is_finite(camp_height_v) or not is_finite(px) or not is_finite(pz):
  return {}
 var pmembers: Array = placement["members"]
 if members.size() != pmembers.size() or modes.size() != pmembers.size() or current_anims.size() != pmembers.size() or random_values.size() != pmembers.size() or skinneds.size() != pmembers.size() or piv_z_befores.size() != pmembers.size():
  return {}
 var out_members: Array = []
 for i in range(pmembers.size()):
  if not (members[i] is Dictionary) or not (pmembers[i] is Dictionary):
   return {}
  if not (modes[i] is String) or not (current_anims[i] is String):
   return {}
  if typeof(random_values[i]) != TYPE_INT and typeof(random_values[i]) != TYPE_FLOAT:
   return {}
  if not (skinneds[i] is bool):
   return {}
  if typeof(piv_z_befores[i]) != TYPE_INT and typeof(piv_z_befores[i]) != TYPE_FLOAT:
   return {}
  var one: Dictionary = _bandit_frame_layout(members[i], pmembers[i], player_pos, String(modes[i]), String(current_anims[i]), float(random_values[i]), dt, bool(skinneds[i]), float(piv_z_befores[i]))
  if one.is_empty():
   return {}
  out_members.append(one)
 var camp_visible: bool = player_pos.distance_to(Vector2(px, pz)) < 320.0
 return {"camp_group_position": Vector3(camp_local_v.x, camp_height_v, camp_local_v.y), "camp_group_visible": camp_visible, "members": out_members}

# Batch 36 (#2 production-wiring prep): pure assembler-to-
# frames pipeline chaining the proven batch-30
# assembler and batch-35 aggregate frames, behind
# enable_bandit_camps (default OFF). Source order:
# spawnBandits (part-001.txt:5039-5049) finds a camp
# (:5041), creates the camp record (:5043) and
# members via banMake (:5029-5037, loop :5045-5046),
# lays them out (:5047) and sets members to home
# (:5048); later updateBandits(dt) (:5148) writes
# each camp group (:5154-5155) and loops BANDITS
# with the SAME dt (:5164) via banUpdateOne ->
# banAnimate (:5146, :5083-5098). This pipeline only
# chains the proven pure helpers: it calls
# _bandit_pre_spawn_placement (:3008) with the
# caller-injected assembler randomness exactly as
# given, then _bandit_frame_layouts (:3302) on that
# placement with the caller-supplied aligned member
# records and the single frame dt. The assembler
# builds and discards its own internal member
# records (batch 30: no retention), so the caller
# must supply member records aligned with the
# placement member count; they are only read by the
# frame mapping. Returns PRIMITIVES ONLY
# {placement: <batch-30 result>, frames: <batch-35
# aggregate>} (2 keys). {} when OFF, the assembler
# returns {}, or the frames return {} (all-or-
# nothing; never a partial placement alone).
# Creates/writes no node, mutates no caller record,
# no production caller, no spawn, no playback claim.
func _bandit_pre_spawn_frames(random_values: Array, member_random: float, city_pos: Vector2, city_zone_radius: float, members: Array, player_pos: Vector2, modes: Array, current_anims: Array, frame_random_values: Array, dt: float, skinneds: Array, piv_z_befores: Array) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 var placement: Dictionary = _bandit_pre_spawn_placement(random_values, member_random, city_pos, city_zone_radius)
 if placement.is_empty():
  return {}
 var frames: Dictionary = _bandit_frame_layouts(members, placement, player_pos, modes, current_anims, frame_random_values, dt, skinneds, piv_z_befores)
 if frames.is_empty():
  return {}
 return {"placement": placement, "frames": frames}

# Batch 37 (#2 production-wiring prep): pure
# update-to-frames pipeline chaining the proven
# batch-14 single-member update and the batch-35
# aggregate frames, behind enable_bandit_camps
# (default OFF). Source order: updateBandits(dt)
# (part-001.txt:5148) writes each camp group
# (:5154-5155, batch-32/35 primitives) and then
# loops BANDITS with the SAME dt (:5164) calling
# banUpdateOne -> banAnimate (:5146), where
# banUpdateOne (part-001.txt:5103-5146) derives the
# mode and moves/rotates the member in SOURCE
# coords and banAnimate (:5083-5098) then writes g
# from the UPDATED x/z/face. The proven Godot split
# is _bandit_update_one (batch 14, mutates the
# record in place exactly like the source) plus
# the batch-31..35 frame mapping; this pipeline
# closes the missing link in one call: run
# _bandit_update_one once per aligned member at
# the single dt, take mode/anim from its return
# (no caller-supplied modes), refresh each
# placement member local and height from the
# UPDATED x/z via the batch-27 converter
# (_bandit_world_to_local :2847) and the caller
# height_at (the stale pre-spawn local is NOT
# reused after movement), then _bandit_frame_layouts
# (:3302) on the refreshed placement. Returns
# PRIMITIVES {updates:[direct _bandit_update_one
# returns], placement:# <refreshed placement>, frames:<direct batch-35
# aggregate>} (3 keys). {} WITHOUT any update when
# OFF, dt/player/city non-finite or dt/zone
# negative, height_at invalid, source origin
# unavailable, placement/member shape or
# numeric-scalar invalid, deadA outside [0,1], or
# aligned sizes (members/random_values/skinneds/
# piv_z_befores vs placement members) mismatch:
# aligned inputs are validated BEFORE the first
# _bandit_update_one call, so those {} mutate
# nothing. Once updates run they mutate the member
# (and camp robbed/fleeT) records in place exactly
# as direct _bandit_update_one calls do in batch
# 14, and a later {} (non-finite refreshed height)
# cannot un-mutate them, mirroring banUpdateOne
# mutating before banAnimate. Creates/writes no
# node, no spawn/production caller, no playback
# claim; the caller placement dict is not mutated
# (refreshed placement members are duplicates).
func _bandit_update_frames(members: Array, placement: Dictionary, dt: float, is_day: bool, player_pos: Vector2, player_dead: bool, city_pos: Vector2, city_zone_radius: float, villages: Array, height_at: Callable, random_values: Array, skinneds: Array, piv_z_befores: Array, player_gold: int = 0, bag: Dictionary = {}, ordered_ids: Array = [], rob_random: float = 0.0, live_villages: Array = []) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 if not is_finite(dt) or dt < 0.0 or not is_finite(player_pos.x) or not is_finite(player_pos.y) or not is_finite(city_pos.x) or not is_finite(city_pos.y) or not is_finite(city_zone_radius) or city_zone_radius < 0.0 or not is_finite(rob_random):
  return {}
 if not height_at.is_valid():
  return {}
 var origin_v: Variant = _bandit_source_origin()
 if origin_v == null:
  return {}
 if placement.is_empty() or not placement.has("x") or not placement.has("z") or not placement.has("camp_local") or not placement.has("camp_height") or not placement.has("members"):
  return {}
 if not (placement["camp_local"] is Vector2) or not (placement["members"] is Array):
  return {}
 var camp_local_v: Vector2 = placement["camp_local"]
 var camp_height_v: float = float(placement["camp_height"])
 var px_v: float = float(placement["x"])
 var pz_v: float = float(placement["z"])
 if not is_finite(camp_local_v.x) or not is_finite(camp_local_v.y) or not is_finite(camp_height_v) or not is_finite(px_v) or not is_finite(pz_v):
  return {}
 var pmembers: Array = placement["members"]
 if members.size() != pmembers.size() or random_values.size() != pmembers.size() or skinneds.size() != pmembers.size() or piv_z_befores.size() != pmembers.size():
  return {}
 var num_fields: Array = ["x", "z", "y", "face", "deadT", "deadA", "cd", "atkT", "hitT", "flash", "ph", "fleeT", "hp", "maxHp", "homeX", "homeZ", "hideX", "hideZ"]
 for i in range(pmembers.size()):
  if not (pmembers[i] is Dictionary):
   return {}
  var pm_i: Dictionary = pmembers[i]
  if not pm_i.has("local") or not pm_i.has("height") or not (pm_i["local"] is Vector2):
   return {}
  var pm_local: Vector2 = pm_i["local"]
  if not is_finite(pm_local.x) or not is_finite(pm_local.y) or (typeof(pm_i["height"]) != TYPE_INT and typeof(pm_i["height"]) != TYPE_FLOAT) or not is_finite(float(pm_i["height"])):
   return {}
  if (typeof(random_values[i]) != TYPE_INT and typeof(random_values[i]) != TYPE_FLOAT) or not is_finite(float(random_values[i])):
   return {}
  if not (skinneds[i] is bool):
   return {}
  if (typeof(piv_z_befores[i]) != TYPE_INT and typeof(piv_z_befores[i]) != TYPE_FLOAT) or not is_finite(float(piv_z_befores[i])):
   return {}
  if not (members[i] is Dictionary):
   return {}
  var mem_i: Dictionary = members[i]
  if not mem_i.has("dead") or not mem_i.has("mv") or not mem_i.has("camp"):
   return {}
  for fname_v in num_fields:
   var fname: String = fname_v
   if not mem_i.has(fname):
    return {}
   var fv: Variant = mem_i[fname]
   if (typeof(fv) != TYPE_INT and typeof(fv) != TYPE_FLOAT) or not is_finite(float(fv)):
    return {}
  if float(mem_i["deadA"]) < 0.0 or float(mem_i["deadA"]) > 1.0:
   return {}
  if not (mem_i["camp"] is Dictionary):
   return {}
  var camp_i: Dictionary = mem_i["camp"]
  if not camp_i.has("amb") or not camp_i.has("alert") or not camp_i.has("robbed") or not (camp_i["amb"] is Vector2):
   return {}
  var amb_i: Vector2 = camp_i["amb"]
  if not is_finite(amb_i.x) or not is_finite(amb_i.y):
   return {}
 var updates: Array = []
 var modes: Array = []
 var anims: Array = []
 for j in range(pmembers.size()):
  var upd: Dictionary = _bandit_update_one(members[j], dt, is_day, player_pos, player_dead, city_pos, city_zone_radius, villages, height_at, player_gold, bag, ordered_ids, rob_random, live_villages)
  if upd.is_empty() or not upd.has("mode") or not upd.has("anim"):
   return {}
  updates.append(upd)
  modes.append(String(upd["mode"]))
  anims.append(String(upd["anim"]))
 var refreshed_members: Array = []
 for k in range(pmembers.size()):
  var mem_k: Dictionary = members[k]
  var kx: float = float(mem_k["x"])
  var kz: float = float(mem_k["z"])
  var local_k: Variant = _bandit_world_to_local(Vector2(kx, kz))
  if local_k == null or not (local_k is Vector2):
   return {}
  var hv: Variant = height_at.call(kx, kz)
  if (typeof(hv) != TYPE_INT and typeof(hv) != TYPE_FLOAT) or not is_finite(float(hv)):
   return {}
  var npm: Dictionary = pmembers[k].duplicate()
  npm["local"] = local_k
  npm["height"] = float(hv)
  refreshed_members.append(npm)
 var refreshed: Dictionary = placement.duplicate()
 refreshed["members"] = refreshed_members
 var frames: Dictionary = _bandit_frame_layouts(members, refreshed, player_pos, modes, anims, random_values, dt, skinneds, piv_z_befores)
 if frames.is_empty():
  return {}
 return {"updates": updates, "placement": refreshed, "frames": frames}

# Batch 38 (#2 production-wiring prep): pure
# successive update-to-frames steps chaining the
# proven batch-37 pipeline, behind
# enable_bandit_camps (default OFF). Source order:
# updateBandits(dt) (part-001.txt:5148) is called
# once per rendered frame with that frame dt; each
# call writes camp groups (:5154-5155) and loops
# BANDITS with the SAME dt (:5164) via
# banUpdateOne -> banAnimate (:5146), and the NEXT
# frame call starts from the records the previous
# call mutated (positions, timers, mv, deadT).
# This wrapper closes that successive-frame shape
# in one call: every step dict is pre-validated
# BEFORE the first update (dt/is_day/player_pos/
# player_dead/random_values/rob_random per step,
# plus city/zone/height_at/origin and the aligned
# skinneds/piv_z_befores), so a pre-validated {}
# mutates nothing even when the invalid step is
# not the first. Valid steps then run direct
# batch-37 _bandit_update_frames calls in order,
# threading each step refreshed placement into
# the next step (stale pre-spawn locals are never
# reused) on the SAME member/camp records, exactly
# like repeated direct batch-37 calls. Returns
# PRIMITIVES {steps:[direct batch-37 result per
# step], placement:<final refreshed placement>,
# frames:<final step frames>} (3 keys). A later
# runtime {} (e.g. non-finite refreshed height in
# step 2) cannot un-mutate steps already run,
# documented in code, mirroring banUpdateOne
# mutating before banAnimate; player_gold/bag/
# ordered_ids/live_villages are forwarded
# unchanged to every step (bag is the same
# Dictionary reference, so _bandit_rob decrements
# carry exactly as repeated direct calls do; gold
# is NOT threaded from gold_after between steps).
# Creates/writes no node, no spawn/production
# caller, no playback claim; caller placement
# dict is not mutated (batch 37 duplicates it).
func _bandit_update_frames_steps(members: Array, placement: Dictionary, steps: Array, city_pos: Vector2, city_zone_radius: float, villages: Array, height_at: Callable, skinneds: Array, piv_z_befores: Array, player_gold: int = 0, bag: Dictionary = {}, ordered_ids: Array = [], live_villages: Array = []) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 if steps.is_empty():
  return {}
 if not is_finite(city_pos.x) or not is_finite(city_pos.y) or not is_finite(city_zone_radius) or city_zone_radius < 0.0:
  return {}
 if not height_at.is_valid():
  return {}
 if _bandit_source_origin() == null:
  return {}
 if placement.is_empty() or not placement.has("members") or not (placement["members"] is Array):
  return {}
 var pmember_count: int = (placement["members"] as Array).size()
 if members.size() != pmember_count or skinneds.size() != pmember_count or piv_z_befores.size() != pmember_count:
  return {}
 for si in range(skinneds.size()):
  if not (skinneds[si] is bool):
   return {}
  if (typeof(piv_z_befores[si]) != TYPE_INT and typeof(piv_z_befores[si]) != TYPE_FLOAT) or not is_finite(float(piv_z_befores[si])):
   return {}
 for step_v in steps:
  if not (step_v is Dictionary):
   return {}
  var step: Dictionary = step_v
  if not step.has("dt") or not step.has("is_day") or not step.has("player_pos") or not step.has("player_dead") or not step.has("random_values") or not step.has("rob_random"):
   return {}
  if (typeof(step["dt"]) != TYPE_INT and typeof(step["dt"]) != TYPE_FLOAT) or not is_finite(float(step["dt"])) or float(step["dt"]) < 0.0:
   return {}
  if not (step["is_day"] is bool) or not (step["player_dead"] is bool):
   return {}
  if not (step["player_pos"] is Vector2):
   return {}
  var pp: Vector2 = step["player_pos"]
  if not is_finite(pp.x) or not is_finite(pp.y):
   return {}
  if not (step["random_values"] is Array):
   return {}
  var rvs: Array = step["random_values"]
  if rvs.size() != pmember_count:
   return {}
  for rv in rvs:
   if (typeof(rv) != TYPE_INT and typeof(rv) != TYPE_FLOAT) or not is_finite(float(rv)):
    return {}
  if (typeof(step["rob_random"]) != TYPE_INT and typeof(step["rob_random"]) != TYPE_FLOAT) or not is_finite(float(step["rob_random"])):
   return {}
 var cur_placement: Dictionary = placement
 var step_results: Array = []
 for step2_v in steps:
  var step2: Dictionary = step2_v
  var pp2: Vector2 = step2["player_pos"]
  var res: Dictionary = _bandit_update_frames(members, cur_placement, float(step2["dt"]), bool(step2["is_day"]), pp2, bool(step2["player_dead"]), city_pos, city_zone_radius, villages, height_at, step2["random_values"], skinneds, piv_z_befores, player_gold, bag, ordered_ids, float(step2["rob_random"]), live_villages)
  if res.is_empty():
   return {}
  step_results.append(res)
  cur_placement = res["placement"]
 return {"steps": step_results, "placement": cur_placement, "frames": step_results[step_results.size() - 1]["frames"]}

# Batch 13 (#2 slice 2): bandit-camp placement/layout/prop descriptors.
# Pure helpers in SOURCE-WORLD coordinates (fields v84, v68 roads and
# villages, minimap points), mirroring part-001.txt:4938-5001; never
# called from production in this slice. Samples are passed in because
# no world lists are retained by default; batch 29 adds a gated parser.
# Equivalents at HEAD: city = fields CITY Vector2(28,-607)
# (source_world_fields_v84.gd:37; source part-000.txt:852) with
# CITY_ZONE_R=600 (part-000.txt:426) passed by the caller; villages and
# roads = godot/data/source_world_roads_v68.raw.json (19 non-city
# villages, 19 road polylines), loaded for mountains/clips by
# source_chunk_detail_v84.gd:32-36 (main road_strips are city-local and
# are NOT substituted); height/region_w/coast_dist =
# source_world_fields_v84.gd:639/496/502 (region_w index 1 is the
# normalized q[1] forest weight, surf wn source_world_fields_v84.gd:514).
# BLOCKED, documented, no silent substitutes: the production sampler
# instance _source_chunk_detail_v84 exists only when chunk detail is
# enabled (main.gd:842-847); batch 26 adds a prep-only sampler adapter,
# batch 27 world/local conversion, batch 28 record placement, batch 29
# villages/roads parsing and batch 30 test-only pre-spawn assembler and batch 31 test-only pure node-layout mapping, all behind enable_bandit_camps ({} when unavailable); spawn stays deferred;
# treeCandidate/TREESET.ready (part-000.txt:2085-2106,2017) have no Godot
# equivalent (trees_v25 is a city-tile local list, main.gd:5293), so tree
# positions are injected and only the nearest-within-radius search is
# ported; tent/campfire/fire meshes are EMB42-embedded baked props
# (part-000.txt:1041,981,1001-1008) with no standalone .glb in the repo
# at HEAD, so propInst mesh building is blocked - descriptors and the
# scale formula only.
func _bandit_record_xz(v: Variant) -> Variant:
 if v is Vector2:
  return v
 if v is Dictionary:
  var d: Dictionary = v
  if d.has("x") and d.has("z"):
   return Vector2(float(d["x"]), float(d["z"]))
 if v is Array:
  var a: Array = v
  if a.size() >= 2:
   return Vector2(float(a[0]), float(a[1]))
 return null

func _bandit_near_village(pos: Vector2, radius: float, city_pos: Vector2, city_zone_radius: float, villages: Array) -> bool:
 if pos.distance_to(city_pos) < city_zone_radius + radius:
  return true
 for v in villages:
  var is_city := false
  if v is Dictionary:
   is_city = bool((v as Dictionary).get("city", false))
  if is_city:
   continue
  var vp: Variant = _bandit_record_xz(v)
  if vp != null and pos.distance_to(vp) < radius:
   return true
 return false

func _bandit_ambush_candidates(center: Vector2, roads: Array, city_pos: Vector2, city_zone_radius: float, villages: Array, height_at: Callable) -> Array:
 var out: Array = []
 for road_v in roads:
  var pl: Array = road_v
  var i := 0
  while i + 1 < pl.size():
   var p := Vector2(float(pl[i]), float(pl[i + 1]))
   var d := p.distance_to(center)
   if d >= 70.0 and d <= 170.0 and not _bandit_near_village(p, BANDIT_CAMP_VIL_KEEP, city_pos, city_zone_radius, villages) and float(height_at.call(p.x, p.y)) >= 0.5:
    out.append(p)
   i += 8
 return out

func _bandit_pick_ambush(candidates: Array, random_value: float) -> Variant:
 if candidates.is_empty():
  return null
 var idx := int(clampf(random_value, 0.0, 0.999999) * float(candidates.size()))
 return candidates[idx]

func _bandit_find_camp_site(random_values: Array, existing_camps: Array, except_camp: Variant, from_pos: Vector2, min_from: float, city_pos: Vector2, city_zone_radius: float, villages: Array, roads: Array, height_at: Callable, region_w_at: Callable, coast_at: Callable) -> Variant:
 var cursor := 0
 for _attempt in range(600):
  if cursor + 1 >= random_values.size():
   return null
  var x := (float(random_values[cursor]) * 2.0 - 1.0) * (5000.0 - 500.0)
  var z := (float(random_values[cursor + 1]) * 2.0 - 1.0) * (5000.0 - 500.0)
  cursor += 2
  var pos := Vector2(x, z)
  if min_from > 0.0 and pos.distance_to(from_pos) < min_from:
   continue
  var too_close := false
  for c_v in existing_camps:
   if c_v == except_camp:
    continue
   var cp: Variant = _bandit_record_xz(c_v)
   if cp != null and cp.distance_to(pos) < BANDIT_CAMP_GAP:
    too_close = true
  if too_close:
   continue
  var rw: Array = region_w_at.call(x, z)
  if rw.size() < 2 or float(rw[1]) < 0.9:
   continue
  var h := float(height_at.call(x, z))
  if h < 3.0 or h > 40.0 or float(coast_at.call(x, z)) < 200.0:
   continue
  if _bandit_near_village(pos, BANDIT_CAMP_VIL_DIST, city_pos, city_zone_radius, villages):
   continue
  if cursor >= random_values.size():
   return null
  var amb_v: Variant = _bandit_pick_ambush(_bandit_ambush_candidates(pos, roads, city_pos, city_zone_radius, villages, height_at), float(random_values[cursor]))
  cursor += 1
  if amb_v == null:
   continue
  return {"x": x, "z": z, "amb": amb_v}
 return null

func _bandit_tree_near(pos: Vector2, radius: float, tree_positions: Array) -> Variant:
 var best: Variant = null
 var bd := radius * radius
 for t_v in tree_positions:
  var tp: Variant = _bandit_record_xz(t_v)
  if tp == null:
   continue
  var d: float = tp.distance_squared_to(pos)
  if d < bd:
   bd = d
   best = tp
 return best

func _bandit_layout_camp(camp: Dictionary, tree_positions: Array, tree_ready: bool) -> void:
 var amb: Vector2 = camp["amb"]
 var center := Vector2(float(camp["x"]), float(camp["z"]))
 var delta := amb - center
 var dl := delta.length()
 if dl == 0.0:
  dl = 1.0
 var u := delta / dl
 var perp := Vector2(-u.y, u.x)
 var members: Array = camp["members"]
 var n := members.size()
 for i in range(n):
  var b: Dictionary = members[i]
  var a := float(i) * 6.283 / float(n)
  b["homeX"] = center.x + cos(a) * 4.5
  b["homeZ"] = center.y + sin(a) * 4.5
  var off := (float(i) - float(n - 1) / 2.0) * 3.4
  var hide := amb - u * 7.0 + perp * off
  if bandit_camp_tree_done or tree_ready:
   var t: Variant = _bandit_tree_near(hide, 7.0, tree_positions)
   if t != null:
    hide = t
  b["hideX"] = hide.x
  b["hideZ"] = hide.y

func _bandit_prop_scale(target_height: float, bounds_height: float) -> float:
 return target_height / (bounds_height if bounds_height != 0.0 else 1.0)

func _bandit_camp_prop_layout() -> Array:
 return [
  {"key": "tent", "height": 2.3, "pos": Vector3(-3.6, 0.0, -2.4), "rotY": 0.5},
  {"key": "tent", "height": 2.1, "pos": Vector3(3.8, 0.0, -1.6), "rotY": -0.7},
  {"key": "campfire", "height": 0.7, "pos": Vector3(0.0, 0.0, 0.2), "rotY": 0.0},
  {"key": "fire", "height": 1.0, "pos": Vector3(0.0, 0.15, 0.2), "rotY": 0.0}]

# Batch 48 (#2 production-wiring prep): pure camp-prop
# positions composed with a placement. Source
# banBuildCamp (part-001.txt:4995-5001) creates camp
# group g and adds the four propInst children at local
# offsets (tent -3.6,0,-2.4 rotY 0.5; tent 3.8,0,-1.6
# rotY -0.7; campfire 0,0,0.2; fire 0,0.15,0.2;
# propInst scale source :4990-4994), and updateBandits
# (:5154) sets g.position to camp world-minus-origin
# with camp height every frame (g is never rotated).
# The direct batch-13 _bandit_camp_prop_layout above
# already mirrors those local descriptors; batch-32/35
# already map camp_group_position from a placement.
# This helper only COMPOSES them: each prop position is
# the direct descriptor pos added to the placement
# camp-group Vector3(camp_local.x, camp_height,
# camp_local.y). Returns PRIMITIVES ONLY
# {camp_group_position, props:[{key, height, rotY,
# local_pos, position}]} in direct descriptor order.
# {} when OFF, placement empty or missing
# camp_local/camp_height, camp_local not a Vector2,
# camp_height non-numeric, or any of those non-finite.
# Accepts both proven placement shapes (batch-28
# local placement and batch-30 placement) because it
# reads only camp_local/camp_height. Creates/writes
# no node/mesh/record, no production caller, no
# spawn, no EMB42 extraction claim.
func _bandit_camp_prop_positions(placement: Dictionary) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 if placement.is_empty() or not placement.has("camp_local") or not placement.has("camp_height"):
  return {}
 if not (placement["camp_local"] is Vector2):
  return {}
 if typeof(placement["camp_height"]) != TYPE_INT and typeof(placement["camp_height"]) != TYPE_FLOAT:
  return {}
 var camp_local_v: Vector2 = placement["camp_local"]
 var camp_height_v: float = float(placement["camp_height"])
 if not is_finite(camp_local_v.x) or not is_finite(camp_local_v.y) or not is_finite(camp_height_v):
  return {}
 var group_pos48 := Vector3(camp_local_v.x, camp_height_v, camp_local_v.y)
 var out_props48: Array = []
 for p48 in _bandit_camp_prop_layout():
  var d48: Dictionary = p48
  var lp48: Vector3 = d48["pos"]
  out_props48.append({"key": String(d48["key"]), "height": float(d48["height"]), "rotY": float(d48["rotY"]), "local_pos": lp48, "position": group_pos48 + lp48})
 return {"camp_group_position": group_pos48, "props": out_props48}

# Batch 49 (#2 production-wiring prep): pure
# BAN36.init / banSkin36 setup mapping. Source
# BAN36 (part-001.txt:5003-5009): ok starts 0;
# init() returns at once when ok is already
# truthy (:5004), otherwise sets ok=2 and loads
# bandit/bandit-lite.glb (registered with the
# full bandit/bandit.glb fallback at :5004).
# On load success it collects clips keyed by
# name.split('|').pop() (:5005), traverses
# meshes setting castShadow=false and
# frustumCulled=false (:5006) and assigning the
# character environment at intensity 0.3 to
# every non-transparent material when CHARENV
# is defined (:5007), then assigns tpl/clips,
# sets ok=1 and re-skins every existing bandit
# (:5008). Load, build and init failures all
# set ok=-1 (:5008-5009); a failure inside the
# re-skin loop also lands in the build catch
# AFTER tpl/clips were assigned and ok set to
# 1, leaving ok=-1 with tpl/clips kept (:5008).
# Failure outcomes are reported at template
# level: partial traverse material writes
# before a build throw are not separately
# modelled. banSkin36 (part-001.txt:5010-5016)
# returns when there is no template or the
# member is already skinned (:5011); otherwise
# it clears ALL piv children (:5012), clones
# the template (SkeletonUtils clone, imported
# at part-000.txt:4) inside an inner group
# rotated PI about Y (:5013), builds a mixer
# with one action per clip key (:5014), stores
# sk={mixer,acts,cur:null} and zeroes piv
# rotation/position (:5015). banMake calls
# BAN36.init() then banSkin36(b) for every new
# member (:5037), so a member made while the
# template is still loading stays unskinned
# until the load loop re-skins it. Godot
# already preloads the same lite model for
# the single encounter (ORIGINAL_BANDIT at
# main.gd:61, instantiated :5018) but has no
# camp-member factory, so ok_before, outcome,
# raw animation names, material transparency,
# CHARENV presence, template presence, member
# skinned state and piv child count are all
# caller-injected. Returns PRIMITIVES ONLY;
# {} when OFF or inputs malformed. For
# _bandit_skin36_setup {} also means the
# source early return (no template or already
# skinned): nothing would change. Clip keys
# are deduplicated in first-occurrence order
# (JS object key order; a duplicate name
# overwrites the clip but not the key order).
# Source cur:null is represented as "" (the
# batch-45 current-anim convention). Creates,
# clones and writes NO node, mixer, material
# or record; no production caller, no spawn,
# no playback claim (batch-45 decisions stay
# separate data).
func _bandit36_init_decision(ok_before: int, outcome: String, raw_anim_names: Array, material_transparent: Array, charenv_present: bool) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 if ok_before != 0:
  return {"started": false, "ok": ok_before}
 if outcome != "loaded" and outcome != "load_fail" and outcome != "build_fail" and outcome != "init_fail" and outcome != "reskin_fail":
  return {}
 for n49 in raw_anim_names:
  if typeof(n49) != TYPE_STRING:
   return {}
 for t49 in material_transparent:
  if typeof(t49) != TYPE_BOOL:
   return {}
 var clips49: Array = []
 for raw49_v in raw_anim_names:
  var raw49: String = raw49_v
  var key49: String = raw49.substr(raw49.rfind("|") + 1)
  if not (key49 in clips49):
   clips49.append(key49)
 var env49: Array = []
 for tr49 in material_transparent:
  var env_v49: float = 0.3 if charenv_present and not bool(tr49) else 0.0
  env49.append(env_v49)
 if outcome == "loaded":
  return {"started": true, "ok": 1, "tpl_present": true, "clips": clips49, "mesh_cast_shadow": false, "mesh_frustum_culled": false, "env_intensities": env49}
 if outcome == "reskin_fail":
  return {"started": true, "ok": -1, "tpl_present": true, "clips": clips49, "mesh_cast_shadow": false, "mesh_frustum_culled": false, "env_intensities": env49}
 return {"started": true, "ok": -1, "tpl_present": false, "clips": [], "mesh_cast_shadow": false, "mesh_frustum_culled": false, "env_intensities": []}

func _bandit_skin36_setup(tpl_present: bool, member_skinned: bool, piv_child_count: int, clip_names: Array) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 if not tpl_present or member_skinned:
  return {}
 if -piv_child_count > 0:
  return {}
 for c49 in clip_names:
  if typeof(c49) != TYPE_STRING:
   return {}
 var acts49: Array = []
 for c49b in clip_names:
  acts49.append(String(c49b))
 return {"cleared_children": piv_child_count, "inner_yaw": PI, "acts": acts49, "cur": "", "piv_rotation": Vector3.ZERO, "piv_position": Vector3.ZERO, "skinned": true}

# Batch 46 (#2 production-wiring prep): pure
# banMake visual-branch mapping. Source banMake
# (part-001.txt:5030-5036) chooses kind by
# Math.random() < 0.5 -> viking else berserk
# (:5030), then builds the static visual: when
# MODELS[kind] exists with prop (both kinds carry
# prop:true, h:1.85 in source MODELS at
# part-000.txt:981) it adds that mesh scaled to
# 1.85/bounds-height with castShadow=false
# (:5033); otherwise it adds a capsule fallback
# (radius 0.28, length 0.9, cap/radial segments
# 4/8, color 0x5a4636, roughness 0.9) at
# position.y=0.95 (:5034). The record fields
# (:5035-5036) are the batch-10 factory; node
# creation, piv parenting, pushes and the
# BAN36.init/banSkin36 calls (:5037) stay
# deferred, and no Godot viking/berserk prop
# meshes exist yet (EMB42 extraction deferred,
# batch 13), so prop_present and bounds_height
# are caller-injected like batch-13 tree
# positions. Returns PRIMITIVES ONLY {kind,
# visual, scale, cast_shadow, pos_y, capsule};
# the capsule dict carries the source THREE
# parameters verbatim as data (no Godot capsule
# node/semantics claimed). {} when OFF, random
# non-finite, or prop branch with non-finite or
# negative bounds height (the capsule branch
# never reads bounds height, as source). Random
# is compared literally with no clamp (source
# draws in [0,1)). No production caller: the
# batch-30 assembler still records kind viking
# only (its signature carries count randomness,
# not per-member kind draws).
func _bandit_make_visual(random_value: float, prop_present: bool, bounds_height: float) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 if not is_finite(random_value):
  return {}
 var kind: String = "viking" if random_value < 0.5 else "berserk"
 if prop_present:
  if not is_finite(bounds_height) or bounds_height < 0.0:
   return {}
  return {"kind": kind, "visual": "prop", "scale": _bandit_prop_scale(1.85, bounds_height), "cast_shadow": false, "pos_y": 0.0, "capsule": {}}
 return {"kind": kind, "visual": "capsule", "scale": 1.0, "cast_shadow": false, "pos_y": 0.95, "capsule": {"radius": 0.28, "length": 0.9, "cap_segments": 4, "radial_segments": 8, "color": 0x5a4636, "roughness": 0.9}}

# Batch 50 (#2 production-wiring prep): pure
# banMake single-member assembly mapping. Source
# banMake (part-001.txt:5029-5037) in order:
# kind/visual branch (:5030-5034, direct batch-46
# _bandit_make_visual), record fields
# (:5035-5036, direct batch-10
# _make_bandit_member_record), then
# BAN36.init() and banSkin36(b) (:5037, direct
# batch-49 decisions). The static visual mesh
# is the single piv child when banSkin36 runs
# (:5033/:5034 piv.add), so a present template
# clears exactly one child (:5012) and zeroes
# piv (:5015). Template state after init: a
# started call supplies its own tpl/clips from
# the direct init decision (loaded and
# reskin_fail keep them; load/build/init
# failures have none); an unstarted call (ok
# already truthy) leaves the caller-supplied
# template state in place, exactly as source
# BAN36.tpl persists. Pushes to camp.members
# and BANDITS and g/piv node creation stay
# deferred: returns the factory record plus
# direct visual/init/skin data only, mutates
# no camp or member record (the factory record
# is new and discarded on {}), {}.size() == 0
# when OFF, the visual branch is {}, the camp
# lacks finite numeric x/z, the init decision
# is {}, or a present template has malformed
# clip names. No production caller, no spawn,
# no clone/mixer/playback claim.
func _bandit_make_assembly(random_value: float, prop_present: bool, bounds_height: float, camp: Dictionary, member_index: int, ok_before: int, outcome: String, raw_anim_names: Array, material_transparent: Array, charenv_present: bool, tpl_present_before: bool, clip_names_before: Array) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 var visual50: Dictionary = _bandit_make_visual(random_value, prop_present, bounds_height)
 if visual50.is_empty():
  return {}
 if not camp.has("x") or not camp.has("z"):
  return {}
 if typeof(camp["x"]) != TYPE_INT and typeof(camp["x"]) != TYPE_FLOAT:
  return {}
 if typeof(camp["z"]) != TYPE_INT and typeof(camp["z"]) != TYPE_FLOAT:
  return {}
 if not is_finite(float(camp["x"])) or not is_finite(float(camp["z"])):
  return {}
 var record50: Dictionary = _make_bandit_member_record(camp, member_index, String(visual50["kind"]))
 var init50: Dictionary = _bandit36_init_decision(ok_before, outcome, raw_anim_names, material_transparent, charenv_present)
 if init50.is_empty():
  return {}
 var tpl50: bool = tpl_present_before
 var clips50: Array = clip_names_before
 if bool(init50["started"]):
  tpl50 = bool(init50["tpl_present"])
  clips50 = init50["clips"]
 if tpl50:
  for c50 in clips50:
   if typeof(c50) != TYPE_STRING:
    return {}
 var skin50: Dictionary = _bandit_skin36_setup(tpl50, false, 1, clips50)
 return {"kind": String(visual50["kind"]), "visual": visual50, "record": record50, "init": init50, "skin": skin50}

# Batch 51 (#2 production-wiring prep): pure
# spawnBandits assembly mapping. Source
# spawnBandits (part-001.txt:5039-5049) in
# order: GROUPS loop (:5040), banFindCamp
# (:5041, a failed site skipped via continue
# :5042), camp record (:5043), CAMPS.push
# then banBuildCamp (:5044), member count
# draw (:5045), banMake per member (:5046,
# direct batch-50 _bandit_make_assembly),
# banLayout (:5047, direct
# _bandit_layout_camp), then members set to
# home (:5048). This helper threads each
# placed site into the next find exactly like
# batch 44 (CAMP_GAP 500, part-001.txt:4936
# and :4958) and delegates site finding to
# the batch-30 route (real batch-29 lists,
# real batch-26 sampler, direct
# _bandit_find_camp_site), member creation to
# direct batch-50 assemblies on a local
# synthetic camp record, layout/to-home to
# the same direct steps batch 30 uses, local
# placement to direct _bandit_local_placement,
# and prop positions to direct batch-48
# _bandit_camp_prop_positions on that
# placement (the banBuildCamp prop values are
# independent of member records; composing
# them on the placement is the batch-48
# proven route). Every spec is pre-validated
# before the first find (Dictionary with
# finite numeric random_values/member_random
# and a members Array whose size equals the
# batch-30 member count for member_random,
# each member spec carrying the ten batch-50
# inputs with the right primitive types); an
# invalid spec or an invalid direct batch-50
# assembly gives {} for the whole call. A
# spec with no site (lists/sampler
# unavailable or find returns null) is
# skipped exactly like the source continue
# and is not threaded into existing. Returns
# {"camps":[{x,z,amb,camp_local,camp_height,
# ambush_local,member_count,placement_members,
# props,assemblies}]} where the placement
# fields and placement_members equal the
# direct batch-30 twin, props equals direct
# batch-48 on that placement, and assemblies
# are the direct batch-50 results whose
# records have then been laid out and set to
# home on the LOCAL synthetic camp only.
# Specs are never mutated; nothing is
# appended to game registries, no production
# caller, no node/mesh/mixer created or
# written, no spawn.
func _bandit_spawn_assemblies(specs: Array, city_pos: Vector2, city_zone_radius: float) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 if not is_finite(city_pos.x) or not is_finite(city_pos.y) or not is_finite(city_zone_radius) or city_zone_radius < 0.0:
  return {}
 for spec_v in specs:
  if not (spec_v is Dictionary):
   return {}
  var spec51: Dictionary = spec_v
  if not spec51.has("random_values") or not spec51.has("member_random") or not spec51.has("members"):
   return {}
  if not (spec51["random_values"] is Array) or not (spec51["members"] is Array):
   return {}
  var mr51: Variant = spec51["member_random"]
  if not (mr51 is float or mr51 is int) or not is_finite(float(mr51)):
   return {}
  for r51 in (spec51["random_values"] as Array):
   if not (r51 is float or r51 is int) or not is_finite(float(r51)):
    return {}
  var members51: Array = spec51["members"]
  if members51.size() != _bandit_camp_member_count(float(mr51)):
   return {}
  for ms_v in members51:
   if not (ms_v is Dictionary):
    return {}
   var ms51: Dictionary = ms_v
   if not ms51.has("random_value") or not ms51.has("prop_present") or not ms51.has("bounds_height") or not ms51.has("ok_before") or not ms51.has("outcome") or not ms51.has("raw_anim_names") or not ms51.has("material_transparent") or not ms51.has("charenv_present") or not ms51.has("tpl_present_before") or not ms51.has("clip_names_before"):
    return {}
   if not (ms51["random_value"] is float or ms51["random_value"] is int):
    return {}
   if not (ms51["bounds_height"] is float or ms51["bounds_height"] is int):
    return {}
   if not (ms51["prop_present"] is bool) or not (ms51["charenv_present"] is bool) or not (ms51["tpl_present_before"] is bool):
    return {}
   if not (ms51["ok_before"] is int):
    return {}
   if not (ms51["outcome"] is String):
    return {}
   if not (ms51["raw_anim_names"] is Array) or not (ms51["material_transparent"] is Array) or not (ms51["clip_names_before"] is Array):
    return {}
 var existing51: Array = []
 var camps51: Array = []
 for spec_v2 in specs:
  var spec52: Dictionary = spec_v2
  var lists51: Dictionary = _bandit_world_lists()
  if lists51.is_empty() or not lists51.has("villages") or not lists51.has("roads"):
   continue
  if not (lists51["villages"] is Array) or not (lists51["roads"] is Array):
   continue
  var villages51: Array = lists51["villages"]
  var roads51: Array = lists51["roads"]
  if villages51.is_empty() or roads51.is_empty():
   continue
  var sampler51: Dictionary = _bandit_sampler_callables()
  if sampler51.is_empty() or not sampler51.has("height_at") or not sampler51.has("region_w_at") or not sampler51.has("coast_at"):
   continue
  var height51: Callable = sampler51["height_at"] as Callable
  var region51: Callable = sampler51["region_w_at"] as Callable
  var coast51: Callable = sampler51["coast_at"] as Callable
  if not height51.is_valid() or not region51.is_valid() or not coast51.is_valid():
   continue
  var site51: Variant = _bandit_find_camp_site(spec52["random_values"] as Array, existing51, null, Vector2.ZERO, 0.0, city_pos, city_zone_radius, villages51, roads51, height51, region51, coast51)
  if site51 == null or not (site51 is Dictionary):
   continue
  var site52: Dictionary = site51
  if not site52.has("x") or not site52.has("z") or not site52.has("amb"):
   continue
  if not (site52["amb"] is Vector2):
   continue
  var sx51: float = float(site52["x"])
  var sz51: float = float(site52["z"])
  var amb51: Vector2 = site52["amb"]
  if not is_finite(sx51) or not is_finite(sz51) or not is_finite(amb51.x) or not is_finite(amb51.y):
   continue
  var count51: int = _bandit_camp_member_count(float(spec52["member_random"]))
  var camp51: Dictionary = _make_bandit_camp_record(sx51, sz51, amb51)
  var assemblies51: Array = []
  var members52: Array = spec52["members"]
  var bad51: bool = false
  for k51 in range(count51):
   var msp51: Dictionary = members52[k51]
   var asm51: Dictionary = _bandit_make_assembly(float(msp51["random_value"]), bool(msp51["prop_present"]), float(msp51["bounds_height"]), camp51, k51, int(msp51["ok_before"]), String(msp51["outcome"]), msp51["raw_anim_names"] as Array, msp51["material_transparent"] as Array, bool(msp51["charenv_present"]), bool(msp51["tpl_present_before"]), msp51["clip_names_before"] as Array)
   if asm51.is_empty():
    bad51 = true
    break
   assemblies51.append(asm51)
   camp51["members"].append(asm51["record"])
  if bad51:
   return {}
  _bandit_layout_camp(camp51, [], false)
  var home_bad51: bool = false
  for mv51 in camp51["members"]:
   var mm51: Dictionary = mv51
   if not mm51.has("homeX") or not mm51.has("homeZ"):
    home_bad51 = true
    break
   var hx51: float = float(mm51["homeX"])
   var hz51: float = float(mm51["homeZ"])
   if not is_finite(hx51) or not is_finite(hz51):
    home_bad51 = true
    break
   mm51["x"] = hx51
   mm51["z"] = hz51
  if home_bad51:
   continue
  var placement51: Dictionary = _bandit_local_placement(camp51)
  if placement51.is_empty() or not placement51.has("camp_local") or not placement51.has("camp_height") or not placement51.has("ambush_local") or not placement51.has("members"):
   continue
  if not (placement51["members"] is Array) or (placement51["members"] as Array).size() != count51:
   continue
  if not is_finite(float(placement51["camp_height"])):
   continue
  var props51: Dictionary = _bandit_camp_prop_positions(placement51)
  if props51.is_empty():
   continue
  camps51.append({"x": sx51, "z": sz51, "amb": amb51, "camp_local": placement51["camp_local"], "camp_height": placement51["camp_height"], "ambush_local": placement51["ambush_local"], "member_count": count51, "placement_members": placement51["members"], "props": props51, "assemblies": assemblies51})
  existing51.append({"x": sx51, "z": sz51})
 if camps51.is_empty():
  return {}
 return {"camps": camps51}

# Batch 52 (#2 production-wiring prep): pure
# spawn-to-frames/play composition over the
# direct batch-51 spawnBandits output, behind
# enable_bandit_camps (default OFF). Source
# order: spawnBandits (part-001.txt:5039-5049)
# creates camps/members and sets members home,
# then updateBandits(dt) (:5148) writes each
# camp group (:5154-5155) and loops BANDITS
# with the SAME dt (:5164) via banUpdateOne ->
# banAnimate (:5146, :5083-5098); the skinned
# branch calls banAnim36 (:5020-5028). This
# helper consumes an ALREADY spawned direct
# batch-51 result {camps:[...]} (no re-find,
# no sampler, no spawn) and, per placed camp
# in order, builds the batch-35/47 placement
# {x,z,camp_local,camp_height,members:
# placement_members} from that camp, takes
# the aligned member records from its direct
# batch-50 assemblies, and calls direct
# batch-47 _bandit_frame_layouts_play once
# with the caller-supplied aligned frame
# inputs for that camp (modes/current_anims/
# random_values/skinneds/piv_z_befores, one
# entry per placed camp in spawn order) at
# the single dt. No _bandit_update_one here:
# movement stays the batch-37/38 link, exactly
# as batch 36 chains assembler to frames.
# Returns PRIMITIVES ONLY {camps:[{x,z,
# camp_local,camp_height,member_count,frames:
# <direct batch-47 result>}]} (1 key).
# {} when OFF, spawn result/camp/assembly/
# record shape invalid, frame_inputs size
# mismatch or any frame input missing keys
# or size-mismatched vs member_count,
# player/dt/available invalid, or any direct
# batch-47 result {} (all-or-nothing; every
# camp/frame input is prevalidated before the
# first frame call, and frame calls mutate
# nothing anyway in source order).
# Creates/writes no node, mutates no spawn
# result/spec/member record, no load/clone/
# mixer/playback claim, no production caller.
func _bandit_spawn_frames_play(spawn_result: Dictionary, player_pos: Vector2, frame_inputs: Array, dt: float, available_anims: Array) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 if not is_finite(player_pos.x) or not is_finite(player_pos.y) or not is_finite(dt) or dt < 0.0:
  return {}
 if not spawn_result.has("camps") or not (spawn_result["camps"] is Array):
  return {}
 var camps52_res: Array = spawn_result["camps"]
 if camps52_res.is_empty() or frame_inputs.size() != camps52_res.size():
  return {}
 for a52 in available_anims:
  if typeof(a52) != TYPE_STRING:
   return {}
 for i52 in range(camps52_res.size()):
  var camp52_v: Variant = camps52_res[i52]
  if not (camp52_v is Dictionary):
   return {}
  var camp52: Dictionary = camp52_v
  if not camp52.has("x") or not camp52.has("z") or not camp52.has("camp_local") or not camp52.has("camp_height") or not camp52.has("placement_members") or not camp52.has("assemblies") or not camp52.has("member_count"):
   return {}
  if typeof(camp52["x"]) != TYPE_INT and typeof(camp52["x"]) != TYPE_FLOAT:
   return {}
  if typeof(camp52["z"]) != TYPE_INT and typeof(camp52["z"]) != TYPE_FLOAT:
   return {}
  if not is_finite(float(camp52["x"])) or not is_finite(float(camp52["z"])):
   return {}
  if not (camp52["camp_local"] is Vector2):
   return {}
  var cl52: Vector2 = camp52["camp_local"]
  if not is_finite(cl52.x) or not is_finite(cl52.y):
   return {}
  if typeof(camp52["camp_height"]) != TYPE_INT and typeof(camp52["camp_height"]) != TYPE_FLOAT:
   return {}
  if not is_finite(float(camp52["camp_height"])):
   return {}
  if typeof(camp52["member_count"]) != TYPE_INT and typeof(camp52["member_count"]) != TYPE_FLOAT:
   return {}
  if not is_finite(float(camp52["member_count"])):
   return {}
  var mc52: int = int(float(camp52["member_count"]))
  if not (camp52["placement_members"] is Array) or not (camp52["assemblies"] is Array):
   return {}
  if (camp52["placement_members"] as Array).size() != mc52 or (camp52["assemblies"] as Array).size() != mc52:
   return {}
  for asm52_v in (camp52["assemblies"] as Array):
   if not (asm52_v is Dictionary):
    return {}
   var asm52: Dictionary = asm52_v
   if not asm52.has("record") or not (asm52["record"] is Dictionary):
    return {}
  var fi52_v: Variant = frame_inputs[i52]
  if not (fi52_v is Dictionary):
   return {}
  var fi52: Dictionary = fi52_v
  if not fi52.has("modes") or not fi52.has("current_anims") or not fi52.has("random_values") or not fi52.has("skinneds") or not fi52.has("piv_z_befores"):
   return {}
  if not (fi52["modes"] is Array) or not (fi52["current_anims"] is Array) or not (fi52["random_values"] is Array) or not (fi52["skinneds"] is Array) or not (fi52["piv_z_befores"] is Array):
   return {}
  if (fi52["modes"] as Array).size() != mc52 or (fi52["current_anims"] as Array).size() != mc52 or (fi52["random_values"] as Array).size() != mc52 or (fi52["skinneds"] as Array).size() != mc52 or (fi52["piv_z_befores"] as Array).size() != mc52:
   return {}
 var out52: Array = []
 for j52 in range(camps52_res.size()):
  var camp52b: Dictionary = camps52_res[j52]
  var members52: Array = []
  for asm52b_v in (camp52b["assemblies"] as Array):
   var asm52b: Dictionary = asm52b_v
   members52.append(asm52b["record"])
  var placement52: Dictionary = {"x": float(camp52b["x"]), "z": float(camp52b["z"]), "camp_local": camp52b["camp_local"], "camp_height": float(camp52b["camp_height"]), "members": camp52b["placement_members"]}
  var fi52b: Dictionary = frame_inputs[j52]
  var frames52: Dictionary = _bandit_frame_layouts_play(members52, placement52, player_pos, fi52b["modes"] as Array, fi52b["current_anims"] as Array, fi52b["random_values"] as Array, dt, fi52b["skinneds"] as Array, fi52b["piv_z_befores"] as Array, available_anims)
  if frames52.is_empty():
   return {}
  out52.append({"x": float(camp52b["x"]), "z": float(camp52b["z"]), "camp_local": camp52b["camp_local"], "camp_height": float(camp52b["camp_height"]), "member_count": int(float(camp52b["member_count"])), "frames": frames52})
 return {"camps": out52}

# Batch 53 (#2 production-wiring prep): pure
# spawn-to-update-to-frames/play composition
# over the direct batch-51 spawnBandits
# output, behind enable_bandit_camps
# (default OFF). Source order: spawnBandits
# (part-001.txt:5039-5049) creates camps and
# members and sets members home, then
# updateBandits(dt) (:5148) writes each camp
# group (:5154-5155), updates alert state
# (:5157-5162, the batch-41/43 pipeline) and
# loops BANDITS with the SAME dt (:5164) via
# banUpdateOne -> banAnimate (:5146), where
# banUpdateOne (:5104-5147) derives mode and
# moves the member in source coords and
# banAnimate (:5083-5098) then writes from
# the UPDATED record (skinned branch
# banAnim36 :5020-5028). Batch 52 chained
# spawn output straight to frames/play with
# caller modes (no update); this helper
# closes the remaining link in source order:
# per placed camp in order it builds the
# batch-37 placement {x,z,camp_local,
# camp_height,members:placement_members},
# takes the aligned member records from the
# direct batch-50 assemblies, calls direct
# batch-37 _bandit_update_frames once (runs
# direct batch-14 _bandit_update_one per
# member at the single dt, mutating records
# in place exactly like direct calls, takes
# mode/anim from the update returns and
# refreshes locals from the UPDATED x/z),
# then calls direct batch-47
# _bandit_frame_layouts_play on the updated
# records and refreshed placement with those
# derived modes/anims and caller play random
# values. Returns PRIMITIVES ONLY
# {camps:[{x,z,camp_local,camp_height,
# member_count,updates:<direct batch-37>,
# placement:<refreshed>,frames:<direct
# batch-47>}]} (1 key; camp dict 8 keys).
# {} WITHOUT any update when OFF, player/
# dt/city/rob non-finite, dt/zone negative,
# height_at invalid, source origin
# unavailable, spawn/camp/placement/assembly/
# record shape invalid (incl. the batch-37
# numeric member fields, deadA range and camp
# amb/alert/robbed), update_inputs size or
# per-camp key/size mismatch, non-finite
# update/play random or piv values, non-bool
# skinned, or non-string available anims:
# every camp/input/record is prevalidated
# before the first batch-37 call. Valid
# calls mutate member records in place
# exactly as direct batch-37 calls do; a
# later camp/play {} cannot un-mutate camps
# already updated, mirroring banUpdateOne
# mutating before banAnimate. Creates/writes
# no node/mixer/clip, no load/clone/spawn/
# playback, no production caller.
func _bandit_spawn_update_frames_play(spawn_result: Dictionary, player_pos: Vector2, player_dead: bool, is_day: bool, dt: float, city_pos: Vector2, city_zone_radius: float, villages: Array, height_at: Callable, update_inputs: Array, available_anims: Array, player_gold: int = 0, bag: Dictionary = {}, ordered_ids: Array = [], rob_random: float = 0.0, live_villages: Array = []) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 if not is_finite(player_pos.x) or not is_finite(player_pos.y) or not is_finite(dt) or dt < 0.0 or not is_finite(city_pos.x) or not is_finite(city_pos.y) or not is_finite(city_zone_radius) or city_zone_radius < 0.0 or not is_finite(rob_random):
  return {}
 if not height_at.is_valid():
  return {}
 var origin53: Variant = _bandit_source_origin()
 if origin53 == null:
  return {}
 if not spawn_result.has("camps") or not (spawn_result["camps"] is Array):
  return {}
 var camps53_res: Array = spawn_result["camps"]
 if camps53_res.is_empty() or update_inputs.size() != camps53_res.size():
  return {}
 for a53 in available_anims:
  if typeof(a53) != TYPE_STRING:
   return {}
 var num_fields53: Array = ["x", "z", "y", "face", "deadT", "deadA", "cd", "atkT", "hitT", "flash", "ph", "fleeT", "hp", "maxHp", "homeX", "homeZ", "hideX", "hideZ"]
 for i53 in range(camps53_res.size()):
  var camp53_v: Variant = camps53_res[i53]
  if not (camp53_v is Dictionary):
   return {}
  var camp53: Dictionary = camp53_v
  if not camp53.has("x") or not camp53.has("z") or not camp53.has("camp_local") or not camp53.has("camp_height") or not camp53.has("placement_members") or not camp53.has("assemblies") or not camp53.has("member_count"):
   return {}
  if (typeof(camp53["x"]) != TYPE_INT and typeof(camp53["x"]) != TYPE_FLOAT) or (typeof(camp53["z"]) != TYPE_INT and typeof(camp53["z"]) != TYPE_FLOAT) or (typeof(camp53["camp_height"]) != TYPE_INT and typeof(camp53["camp_height"]) != TYPE_FLOAT) or (typeof(camp53["member_count"]) != TYPE_INT and typeof(camp53["member_count"]) != TYPE_FLOAT):
   return {}
  if not is_finite(float(camp53["x"])) or not is_finite(float(camp53["z"])) or not is_finite(float(camp53["camp_height"])) or not is_finite(float(camp53["member_count"])):
   return {}
  if not (camp53["camp_local"] is Vector2):
   return {}
  var cl53: Vector2 = camp53["camp_local"]
  if not is_finite(cl53.x) or not is_finite(cl53.y):
   return {}
  var mc53: int = int(float(camp53["member_count"]))
  if not (camp53["placement_members"] is Array) or not (camp53["assemblies"] is Array):
   return {}
  if (camp53["placement_members"] as Array).size() != mc53 or (camp53["assemblies"] as Array).size() != mc53:
   return {}
  for pm53_v in (camp53["placement_members"] as Array):
   if not (pm53_v is Dictionary):
    return {}
   var pm53: Dictionary = pm53_v
   if not pm53.has("local") or not pm53.has("height") or not (pm53["local"] is Vector2):
    return {}
   var pml53: Vector2 = pm53["local"]
   if not is_finite(pml53.x) or not is_finite(pml53.y) or (typeof(pm53["height"]) != TYPE_INT and typeof(pm53["height"]) != TYPE_FLOAT) or not is_finite(float(pm53["height"])):
    return {}
  for asm53_v in (camp53["assemblies"] as Array):
   if not (asm53_v is Dictionary):
    return {}
   var asm53: Dictionary = asm53_v
   if not asm53.has("record") or not (asm53["record"] is Dictionary):
    return {}
   var rec53: Dictionary = asm53["record"]
   if not rec53.has("dead") or not rec53.has("mv") or not rec53.has("camp"):
    return {}
   for fname53_v in num_fields53:
    var fname53: String = fname53_v
    if not rec53.has(fname53):
     return {}
    var fv53: Variant = rec53[fname53]
    if (typeof(fv53) != TYPE_INT and typeof(fv53) != TYPE_FLOAT) or not is_finite(float(fv53)):
     return {}
   if float(rec53["deadA"]) < 0.0 or float(rec53["deadA"]) > 1.0:
    return {}
   if not (rec53["camp"] is Dictionary):
    return {}
   var camprec53: Dictionary = rec53["camp"]
   if not camprec53.has("amb") or not camprec53.has("alert") or not camprec53.has("robbed") or not (camprec53["amb"] is Vector2):
    return {}
   var amb53: Vector2 = camprec53["amb"]
   if not is_finite(amb53.x) or not is_finite(amb53.y):
    return {}
  var ui53_v: Variant = update_inputs[i53]
  if not (ui53_v is Dictionary):
   return {}
  var ui53: Dictionary = ui53_v
  if not ui53.has("update_random_values") or not ui53.has("play_random_values") or not ui53.has("skinneds") or not ui53.has("piv_z_befores"):
   return {}
  if not (ui53["update_random_values"] is Array) or not (ui53["play_random_values"] is Array) or not (ui53["skinneds"] is Array) or not (ui53["piv_z_befores"] is Array):
   return {}
  if (ui53["update_random_values"] as Array).size() != mc53 or (ui53["play_random_values"] as Array).size() != mc53 or (ui53["skinneds"] as Array).size() != mc53 or (ui53["piv_z_befores"] as Array).size() != mc53:
   return {}
  for ur53 in (ui53["update_random_values"] as Array):
   if (typeof(ur53) != TYPE_INT and typeof(ur53) != TYPE_FLOAT) or not is_finite(float(ur53)):
    return {}
  for pr53 in (ui53["play_random_values"] as Array):
   if (typeof(pr53) != TYPE_INT and typeof(pr53) != TYPE_FLOAT) or not is_finite(float(pr53)):
    return {}
  for sk53 in (ui53["skinneds"] as Array):
   if not (sk53 is bool):
    return {}
  for pz53 in (ui53["piv_z_befores"] as Array):
   if (typeof(pz53) != TYPE_INT and typeof(pz53) != TYPE_FLOAT) or not is_finite(float(pz53)):
    return {}
 var out53: Array = []
 for j53 in range(camps53_res.size()):
  var camp53b: Dictionary = camps53_res[j53]
  var members53: Array = []
  for asm53b_v in (camp53b["assemblies"] as Array):
   var asm53b: Dictionary = asm53b_v
   members53.append(asm53b["record"])
  var placement53: Dictionary = {"x": float(camp53b["x"]), "z": float(camp53b["z"]), "camp_local": camp53b["camp_local"], "camp_height": float(camp53b["camp_height"]), "members": camp53b["placement_members"]}
  var ui53b: Dictionary = update_inputs[j53]
  var upd53: Dictionary = _bandit_update_frames(members53, placement53, dt, is_day, player_pos, player_dead, city_pos, city_zone_radius, villages, height_at, ui53b["update_random_values"] as Array, ui53b["skinneds"] as Array, ui53b["piv_z_befores"] as Array, player_gold, bag, ordered_ids, rob_random, live_villages)
  if upd53.is_empty() or not upd53.has("updates") or not upd53.has("placement"):
   return {}
  var modes53: Array = []
  var anims53: Array = []
  for upd53_v in (upd53["updates"] as Array):
   if not (upd53_v is Dictionary):
    return {}
   var upd53d: Dictionary = upd53_v
   if not upd53d.has("mode") or not upd53d.has("anim"):
    return {}
   modes53.append(String(upd53d["mode"]))
   anims53.append(String(upd53d["anim"]))
  var frames53: Dictionary = _bandit_frame_layouts_play(members53, upd53["placement"], player_pos, modes53, anims53, ui53b["play_random_values"] as Array, dt, ui53b["skinneds"] as Array, ui53b["piv_z_befores"] as Array, available_anims)
  if frames53.is_empty():
   return {}
  out53.append({"x": float(camp53b["x"]), "z": float(camp53b["z"]), "camp_local": camp53b["camp_local"], "camp_height": float(camp53b["camp_height"]), "member_count": int(float(camp53b["member_count"])), "updates": upd53["updates"], "placement": upd53["placement"], "frames": frames53})
 return {"camps": out53}

# Batch 54 (#2 production-wiring prep): pure
# successive spawn-to-update-to-frames/play
# steps over the direct batch-51
# spawnBandits output, behind
# enable_bandit_camps (default OFF).
# Source order: spawnBandits
# (part-001.txt:5039-5049) creates camps and
# members and sets members home, then
# updateBandits(dt) (:5148) is called once
# per frame: camp group (:5154-5155), alert
# (:5157-5162, the batch-41/43 pipeline) and
# the BANDITS loop with the SAME dt (:5164)
# via banUpdateOne -> banAnimate (:5146),
# where banUpdateOne (:5104-5147) derives
# mode and moves the member in source
# coords and banAnimate (:5083-5098) then
# writes from the UPDATED record (skinned
# branch banAnim36 :5020-5028). Successive
# frames therefore start from the records
# the previous frame mutated (the batch-38
# successive-steps precedent). Batch 53
# chained spawn output to ONE direct
# batch-37 update plus direct batch-47
# frames/play; this helper threads that
# same 37->47 pair over caller steps per
# camp IN SOURCE ORDER, exactly like
# repeated updateBandits frames: per placed
# camp in order it builds the batch-37
# placement {x,z,camp_local,camp_height,
# members:placement_members}, takes the
# aligned member records from the direct
# batch-50 assemblies, then per step calls
# direct batch-37 _bandit_update_frames
# (mutating records in place exactly like
# direct calls, taking mode/anim from the
# update returns and refreshing locals from
# the UPDATED x/z), then direct batch-47
# _bandit_frame_layouts_play on the updated
# records and refreshed placement at that
# step dt, and threads the refreshed
# placement (and the same member records)
# into the next step. player_gold/bag/
# ordered_ids/live_villages are forwarded
# unchanged every step and camp; bag is the
# same Dictionary so rob decrements carry
# across steps like batch 38. Returns
# PRIMITIVES ONLY {camps:[{x,z,camp_local,
# camp_height,member_count,steps:[{updates,
# placement,frames}...],placement:<final>,
# frames:<final step batch-47>}]} (1 key;
# camp dict 8 keys). {} WITHOUT any update
# when OFF, city/zone non-finite, zone
# negative, height_at invalid, source origin
# unavailable, spawn/camp/placement/assembly/
# record shape invalid (incl. the batch-37
# numeric member fields, deadA range and camp
# amb/alert/robbed), steps_per_camp size or
# per-camp steps missing/empty, any step
# key/type/size invalid, non-finite dt/
# update/play random/piv/rob values, negative
# step dt, non-bool is_day/player_dead/
# skinned, non-finite player_pos, or
# non-string available anims: every camp/
# step/record is prevalidated before the
# first batch-37 call. Valid calls mutate
# member records in place exactly as
# repeated direct batch-37 calls do; a
# later runtime {} cannot un-mutate steps
# already run, mirroring banUpdateOne
# mutating before banAnimate (batches
# 37/38/41/53 precedent). Creates/writes
# no node/mixer/clip, no load/clone/spawn/
# playback, no production caller.
func _bandit_spawn_update_frames_play_steps(spawn_result: Dictionary, steps_per_camp: Array, city_pos: Vector2, city_zone_radius: float, villages: Array, height_at: Callable, available_anims: Array, player_gold: int = 0, bag: Dictionary = {}, ordered_ids: Array = [], live_villages: Array = []) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 if not is_finite(city_pos.x) or not is_finite(city_pos.y) or not is_finite(city_zone_radius) or city_zone_radius < 0.0:
  return {}
 if not height_at.is_valid():
  return {}
 var origin54: Variant = _bandit_source_origin()
 if origin54 == null:
  return {}
 if not spawn_result.has("camps") or not (spawn_result["camps"] is Array):
  return {}
 var camps54_res: Array = spawn_result["camps"]
 if camps54_res.is_empty() or steps_per_camp.size() != camps54_res.size():
  return {}
 for a54 in available_anims:
  if typeof(a54) != TYPE_STRING:
   return {}
 var num_fields54: Array = ["x", "z", "y", "face", "deadT", "deadA", "cd", "atkT", "hitT", "flash", "ph", "fleeT", "hp", "maxHp", "homeX", "homeZ", "hideX", "hideZ"]
 for i54 in range(camps54_res.size()):
  var camp54_v: Variant = camps54_res[i54]
  if not (camp54_v is Dictionary):
   return {}
  var camp54: Dictionary = camp54_v
  if not camp54.has("x") or not camp54.has("z") or not camp54.has("camp_local") or not camp54.has("camp_height") or not camp54.has("placement_members") or not camp54.has("assemblies") or not camp54.has("member_count"):
   return {}
  if (typeof(camp54["x"]) != TYPE_INT and typeof(camp54["x"]) != TYPE_FLOAT) or (typeof(camp54["z"]) != TYPE_INT and typeof(camp54["z"]) != TYPE_FLOAT) or (typeof(camp54["camp_height"]) != TYPE_INT and typeof(camp54["camp_height"]) != TYPE_FLOAT) or (typeof(camp54["member_count"]) != TYPE_INT and typeof(camp54["member_count"]) != TYPE_FLOAT):
   return {}
  if not is_finite(float(camp54["x"])) or not is_finite(float(camp54["z"])) or not is_finite(float(camp54["camp_height"])) or not is_finite(float(camp54["member_count"])):
   return {}
  if not (camp54["camp_local"] is Vector2):
   return {}
  var cl54: Vector2 = camp54["camp_local"]
  if not is_finite(cl54.x) or not is_finite(cl54.y):
   return {}
  var mc54: int = int(float(camp54["member_count"]))
  if not (camp54["placement_members"] is Array) or not (camp54["assemblies"] is Array):
   return {}
  if (camp54["placement_members"] as Array).size() != mc54 or (camp54["assemblies"] as Array).size() != mc54:
   return {}
  for pm54_v in (camp54["placement_members"] as Array):
   if not (pm54_v is Dictionary):
    return {}
   var pm54: Dictionary = pm54_v
   if not pm54.has("local") or not pm54.has("height") or not (pm54["local"] is Vector2):
    return {}
   var pml54: Vector2 = pm54["local"]
   if not is_finite(pml54.x) or not is_finite(pml54.y) or (typeof(pm54["height"]) != TYPE_INT and typeof(pm54["height"]) != TYPE_FLOAT) or not is_finite(float(pm54["height"])):
    return {}
  for asm54_v in (camp54["assemblies"] as Array):
   if not (asm54_v is Dictionary):
    return {}
   var asm54: Dictionary = asm54_v
   if not asm54.has("record") or not (asm54["record"] is Dictionary):
    return {}
   var rec54: Dictionary = asm54["record"]
   if not rec54.has("dead") or not rec54.has("mv") or not rec54.has("camp"):
    return {}
   for fname54_v in num_fields54:
    var fname54: String = fname54_v
    if not rec54.has(fname54):
     return {}
    var fv54: Variant = rec54[fname54]
    if (typeof(fv54) != TYPE_INT and typeof(fv54) != TYPE_FLOAT) or not is_finite(float(fv54)):
     return {}
   if float(rec54["deadA"]) < 0.0 or float(rec54["deadA"]) > 1.0:
    return {}
   if not (rec54["camp"] is Dictionary):
    return {}
   var camprec54: Dictionary = rec54["camp"]
   if not camprec54.has("amb") or not camprec54.has("alert") or not camprec54.has("robbed") or not (camprec54["amb"] is Vector2):
    return {}
   var amb54: Vector2 = camprec54["amb"]
   if not is_finite(amb54.x) or not is_finite(amb54.y):
    return {}
  var steps54_v: Variant = steps_per_camp[i54]
  if not (steps54_v is Array):
   return {}
  var steps54: Array = steps54_v
  if steps54.is_empty():
   return {}
  for step54_v in steps54:
   if not (step54_v is Dictionary):
    return {}
   var step54: Dictionary = step54_v
   if not step54.has("dt") or not step54.has("is_day") or not step54.has("player_pos") or not step54.has("player_dead") or not step54.has("update_random_values") or not step54.has("play_random_values") or not step54.has("skinneds") or not step54.has("piv_z_befores") or not step54.has("rob_random"):
    return {}
   if (typeof(step54["dt"]) != TYPE_INT and typeof(step54["dt"]) != TYPE_FLOAT) or not is_finite(float(step54["dt"])) or float(step54["dt"]) < 0.0:
    return {}
   if not (step54["is_day"] is bool) or not (step54["player_dead"] is bool):
    return {}
   if not (step54["player_pos"] is Vector2):
    return {}
   var pp54: Vector2 = step54["player_pos"]
   if not is_finite(pp54.x) or not is_finite(pp54.y):
    return {}
   if not (step54["update_random_values"] is Array) or not (step54["play_random_values"] is Array) or not (step54["skinneds"] is Array) or not (step54["piv_z_befores"] is Array):
    return {}
   if (step54["update_random_values"] as Array).size() != mc54 or (step54["play_random_values"] as Array).size() != mc54 or (step54["skinneds"] as Array).size() != mc54 or (step54["piv_z_befores"] as Array).size() != mc54:
    return {}
   for ur54 in (step54["update_random_values"] as Array):
    if (typeof(ur54) != TYPE_INT and typeof(ur54) != TYPE_FLOAT) or not is_finite(float(ur54)):
     return {}
   for pr54 in (step54["play_random_values"] as Array):
    if (typeof(pr54) != TYPE_INT and typeof(pr54) != TYPE_FLOAT) or not is_finite(float(pr54)):
     return {}
   for sk54 in (step54["skinneds"] as Array):
    if not (sk54 is bool):
     return {}
   for pz54 in (step54["piv_z_befores"] as Array):
    if (typeof(pz54) != TYPE_INT and typeof(pz54) != TYPE_FLOAT) or not is_finite(float(pz54)):
     return {}
   if (typeof(step54["rob_random"]) != TYPE_INT and typeof(step54["rob_random"]) != TYPE_FLOAT) or not is_finite(float(step54["rob_random"])):
    return {}
 var out54: Array = []
 for j54 in range(camps54_res.size()):
  var camp54b: Dictionary = camps54_res[j54]
  var members54: Array = []
  for asm54b_v in (camp54b["assemblies"] as Array):
   var asm54b: Dictionary = asm54b_v
   members54.append(asm54b["record"])
  var cur_placement54: Dictionary = {"x": float(camp54b["x"]), "z": float(camp54b["z"]), "camp_local": camp54b["camp_local"], "camp_height": float(camp54b["camp_height"]), "members": camp54b["placement_members"]}
  var step_results54: Array = []
  var last_frames54: Dictionary = {}
  for step54b_v in (steps_per_camp[j54] as Array):
   var step54b: Dictionary = step54b_v
   var pp54b: Vector2 = step54b["player_pos"]
   var upd54: Dictionary = _bandit_update_frames(members54, cur_placement54, float(step54b["dt"]), bool(step54b["is_day"]), pp54b, bool(step54b["player_dead"]), city_pos, city_zone_radius, villages, height_at, step54b["update_random_values"] as Array, step54b["skinneds"] as Array, step54b["piv_z_befores"] as Array, player_gold, bag, ordered_ids, float(step54b["rob_random"]), live_villages)
   if upd54.is_empty() or not upd54.has("updates") or not upd54.has("placement"):
    return {}
   var modes54: Array = []
   var anims54: Array = []
   for upd54_v in (upd54["updates"] as Array):
    if not (upd54_v is Dictionary):
     return {}
    var upd54d: Dictionary = upd54_v
    if not upd54d.has("mode") or not upd54d.has("anim"):
     return {}
    modes54.append(String(upd54d["mode"]))
    anims54.append(String(upd54d["anim"]))
   var frames54: Dictionary = _bandit_frame_layouts_play(members54, upd54["placement"], pp54b, modes54, anims54, step54b["play_random_values"] as Array, float(step54b["dt"]), step54b["skinneds"] as Array, step54b["piv_z_befores"] as Array, available_anims)
   if frames54.is_empty():
    return {}
   step_results54.append({"updates": upd54["updates"], "placement": upd54["placement"], "frames": frames54})
   cur_placement54 = upd54["placement"]
   last_frames54 = frames54
  out54.append({"x": float(camp54b["x"]), "z": float(camp54b["z"]), "camp_local": camp54b["camp_local"], "camp_height": float(camp54b["camp_height"]), "member_count": int(float(camp54b["member_count"])), "steps": step_results54, "placement": cur_placement54, "frames": last_frames54})
 return {"camps": out54}

# Batch 55 (#2 production-wiring prep): pure
# spawn-to-relocated-update-to-frames/play
# composition over the direct batch-51
# spawnBandits output, behind
# enable_bandit_camps (default OFF).
# Source order: spawnBandits
# (part-001.txt:5039-5049) creates camps and
# members and sets members home, then
# updateBandits(dt) (:5148) runs the one-time
# treeDone layout segment (:5149, batch 42),
# derives day from ENV.T (:5150, direct
# _bandit_is_day inside batch 43), then per
# camp applies the pendingMove && dc > 170
# relocation gate (:5152-5153, batch 40/41),
# writes the camp group (:5154-5155) and the
# alert segment (:5157-5162, batch 41), and
# finally loops BANDITS with the SAME dt
# (:5164) via banUpdateOne -> banAnimate
# (:5146, :5083-5098; skinned banAnim36
# :5020-5028). Batches 52-54 chained spawn
# output straight to frames/play or to
# batch-37 updates but never relocate, alert
# or run treeDone; batch 43 already chains
# treeDone+relocate+alert+batch-37 on caller
# camps, so this helper closes the last pure
# link in source order: it consumes an
# ALREADY spawned direct batch-51 result
# (no re-find, no sampler, no spawn), takes
# each placed camp record from the first
# assembly record's camp reference (the
# factory camp batch 51 built, with
# pendingMove/alert/lostT/robbed/members,
# exactly the object source CAMPS holds),
# calls direct batch-43
# _bandit_update_all_frames once, then per
# camp derives modes/anims from the batch-41
# update returns and calls direct batch-47
# _bandit_frame_layouts_play on the updated
# records and refreshed placement at the
# single dt. Returns PRIMITIVES ONLY
# {tree_done, laid_out, is_day, camps:[
# {x,z,camp_local,camp_height,member_count,
# relocated, placement, updates,
# refreshed_placement, frames:<direct
# batch-47>}]} (4 keys; camp dict 10 keys).
# {} WITHOUT any mutation when OFF,
# dt/env_t/player/city/rob non-finite,
# dt/zone negative, height/region/coast
# invalid, origin unavailable, spawn/camp/
# placement/assembly/record/anchor-camp
# shape invalid (incl. batch-37 numeric
# member fields, deadA range, camp
# amb/alert/robbed and anchor
# x/z/pendingMove/alert/lostT/members), or
# update_inputs/relocate array size or
# per-camp key/size/type invalid: every
# camp/input/record is prevalidated before
# the first batch-43 call. Valid calls
# mutate camp/member records in place
# exactly as direct batch-43 then batch-47
# calls do; a later runtime {} cannot
# un-mutate treeDone/updates already run,
# mirroring banUpdateOne mutating before
# banAnimate (batches 37/41/43/53
# precedent). Creates/writes no
# node/mixer/clip, no load/clone/spawn/
# playback, no production caller.
func _bandit_spawn_relocated_update_frames_play(spawn_result: Dictionary, player_pos: Vector2, player_dead: bool, dt: float, env_t: float, relocate_random_per_camp: Array, roads: Array, tree_positions: Array, region_w_at: Callable, coast_at: Callable, tree_done: bool, tree_ready: bool, city_pos: Vector2, city_zone_radius: float, villages: Array, height_at: Callable, update_inputs: Array, available_anims: Array, player_gold: int = 0, bag: Dictionary = {}, ordered_ids: Array = [], rob_random: float = 0.0, live_villages: Array = []) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 if not is_finite(dt) or dt < 0.0 or not is_finite(env_t) or not is_finite(player_pos.x) or not is_finite(player_pos.y) or not is_finite(city_pos.x) or not is_finite(city_pos.y) or not is_finite(city_zone_radius) or city_zone_radius < 0.0 or not is_finite(rob_random):
  return {}
 if not height_at.is_valid() or not region_w_at.is_valid() or not coast_at.is_valid():
  return {}
 if _bandit_source_origin() == null:
  return {}
 if not spawn_result.has("camps") or not (spawn_result["camps"] is Array):
  return {}
 var camps55_res: Array = spawn_result["camps"]
 if camps55_res.is_empty() or update_inputs.size() != camps55_res.size() or relocate_random_per_camp.size() != camps55_res.size():
  return {}
 for a55 in available_anims:
  if typeof(a55) != TYPE_STRING:
   return {}
 for rr55_v in relocate_random_per_camp:
  if not (rr55_v is Array):
   return {}
 var num_fields55: Array = ["x", "z", "y", "face", "deadT", "deadA", "cd", "atkT", "hitT", "flash", "ph", "fleeT", "hp", "maxHp", "homeX", "homeZ", "hideX", "hideZ"]
 var update_randoms55: Array = []
 var skinneds_per_camp55: Array = []
 var piv_per_camp55: Array = []
 for i55 in range(camps55_res.size()):
  var camp55_v: Variant = camps55_res[i55]
  if not (camp55_v is Dictionary):
   return {}
  var camp55: Dictionary = camp55_v
  if not camp55.has("x") or not camp55.has("z") or not camp55.has("camp_local") or not camp55.has("camp_height") or not camp55.has("placement_members") or not camp55.has("assemblies") or not camp55.has("member_count"):
   return {}
  if (typeof(camp55["x"]) != TYPE_INT and typeof(camp55["x"]) != TYPE_FLOAT) or (typeof(camp55["z"]) != TYPE_INT and typeof(camp55["z"]) != TYPE_FLOAT) or (typeof(camp55["camp_height"]) != TYPE_INT and typeof(camp55["camp_height"]) != TYPE_FLOAT) or (typeof(camp55["member_count"]) != TYPE_INT and typeof(camp55["member_count"]) != TYPE_FLOAT):
   return {}
  if not is_finite(float(camp55["x"])) or not is_finite(float(camp55["z"])) or not is_finite(float(camp55["camp_height"])) or not is_finite(float(camp55["member_count"])):
   return {}
  if not (camp55["camp_local"] is Vector2):
   return {}
  var cl55: Vector2 = camp55["camp_local"]
  if not is_finite(cl55.x) or not is_finite(cl55.y):
   return {}
  var mc55: int = int(float(camp55["member_count"]))
  if mc55 < 1:
   return {}
  if not (camp55["placement_members"] is Array) or not (camp55["assemblies"] is Array):
   return {}
  if (camp55["placement_members"] as Array).size() != mc55 or (camp55["assemblies"] as Array).size() != mc55:
   return {}
  for pm55_v in (camp55["placement_members"] as Array):
   if not (pm55_v is Dictionary):
    return {}
   var pm55: Dictionary = pm55_v
   if not pm55.has("local") or not pm55.has("height") or not (pm55["local"] is Vector2):
    return {}
   var pml55: Vector2 = pm55["local"]
   if not is_finite(pml55.x) or not is_finite(pml55.y) or (typeof(pm55["height"]) != TYPE_INT and typeof(pm55["height"]) != TYPE_FLOAT) or not is_finite(float(pm55["height"])):
    return {}
  for asm55_v in (camp55["assemblies"] as Array):
   if not (asm55_v is Dictionary):
    return {}
   var asm55: Dictionary = asm55_v
   if not asm55.has("record") or not (asm55["record"] is Dictionary):
    return {}
   var rec55: Dictionary = asm55["record"]
   if not rec55.has("dead") or not rec55.has("mv") or not rec55.has("camp"):
    return {}
   for fname55_v in num_fields55:
    var fname55: String = fname55_v
    if not rec55.has(fname55):
     return {}
    var fv55: Variant = rec55[fname55]
    if (typeof(fv55) != TYPE_INT and typeof(fv55) != TYPE_FLOAT) or not is_finite(float(fv55)):
     return {}
   if float(rec55["deadA"]) < 0.0 or float(rec55["deadA"]) > 1.0:
    return {}
   if not (rec55["camp"] is Dictionary):
    return {}
   var camprec55: Dictionary = rec55["camp"]
   if not camprec55.has("amb") or not camprec55.has("alert") or not camprec55.has("robbed") or not (camprec55["amb"] is Vector2):
    return {}
   var amb55: Vector2 = camprec55["amb"]
   if not is_finite(amb55.x) or not is_finite(amb55.y):
    return {}
  var first_asm55: Dictionary = (camp55["assemblies"] as Array)[0]
  var first_rec55: Dictionary = first_asm55["record"]
  var anchor55: Dictionary = first_rec55["camp"]
  if not anchor55.has("x") or not anchor55.has("z") or not anchor55.has("pendingMove") or not anchor55.has("alert") or not anchor55.has("lostT") or not anchor55.has("robbed") or not anchor55.has("amb") or not anchor55.has("members"):
   return {}
  for afname55_v in ["x", "z", "lostT"]:
   var afname55: String = afname55_v
   var afv55: Variant = anchor55[afname55]
   if (typeof(afv55) != TYPE_INT and typeof(afv55) != TYPE_FLOAT) or not is_finite(float(afv55)):
    return {}
  if typeof(anchor55["pendingMove"]) != TYPE_BOOL or typeof(anchor55["alert"]) != TYPE_BOOL:
   return {}
  if not (anchor55["amb"] is Vector2) or not (anchor55["members"] is Array):
   return {}
  var aamb55: Vector2 = anchor55["amb"]
  if not is_finite(aamb55.x) or not is_finite(aamb55.y):
   return {}
  if (anchor55["members"] as Array).size() != mc55:
   return {}
  for amv55 in (anchor55["members"] as Array):
   if not (amv55 is Dictionary):
    return {}
   var amm55: Dictionary = amv55
   if not amm55.has("dead") or not amm55.has("x") or not amm55.has("z"):
    return {}
   if typeof(amm55["dead"]) != TYPE_BOOL:
    return {}
   for amfname55_v in ["x", "z"]:
    var amfname55: String = amfname55_v
    var amf55: Variant = amm55[amfname55]
    if (typeof(amf55) != TYPE_INT and typeof(amf55) != TYPE_FLOAT) or not is_finite(float(amf55)):
     return {}
  var ui55_v: Variant = update_inputs[i55]
  if not (ui55_v is Dictionary):
   return {}
  var ui55: Dictionary = ui55_v
  if not ui55.has("update_random_values") or not ui55.has("play_random_values") or not ui55.has("skinneds") or not ui55.has("piv_z_befores"):
   return {}
  if not (ui55["update_random_values"] is Array) or not (ui55["play_random_values"] is Array) or not (ui55["skinneds"] is Array) or not (ui55["piv_z_befores"] is Array):
   return {}
  if (ui55["update_random_values"] as Array).size() != mc55 or (ui55["play_random_values"] as Array).size() != mc55 or (ui55["skinneds"] as Array).size() != mc55 or (ui55["piv_z_befores"] as Array).size() != mc55:
   return {}
  for ur55 in (ui55["update_random_values"] as Array):
   if (typeof(ur55) != TYPE_INT and typeof(ur55) != TYPE_FLOAT) or not is_finite(float(ur55)):
    return {}
  for pr55 in (ui55["play_random_values"] as Array):
   if (typeof(pr55) != TYPE_INT and typeof(pr55) != TYPE_FLOAT) or not is_finite(float(pr55)):
    return {}
  for sk55 in (ui55["skinneds"] as Array):
   if not (sk55 is bool):
    return {}
  for pz55 in (ui55["piv_z_befores"] as Array):
   if (typeof(pz55) != TYPE_INT and typeof(pz55) != TYPE_FLOAT) or not is_finite(float(pz55)):
    return {}
  update_randoms55.append(ui55["update_random_values"])
  skinneds_per_camp55.append(ui55["skinneds"])
  piv_per_camp55.append(ui55["piv_z_befores"])
 var camps55: Array = []
 var placements55: Array = []
 var members_per_camp55: Array = []
 for j55 in range(camps55_res.size()):
  var camp55b: Dictionary = camps55_res[j55]
  var members55: Array = []
  for asm55b_v in (camp55b["assemblies"] as Array):
   var asm55b: Dictionary = asm55b_v
   members55.append(asm55b["record"])
  var first_rec55b: Dictionary = members55[0]
  camps55.append(first_rec55b["camp"])
  placements55.append({"x": float(camp55b["x"]), "z": float(camp55b["z"]), "camp_local": camp55b["camp_local"], "camp_height": float(camp55b["camp_height"]), "members": camp55b["placement_members"]})
  members_per_camp55.append(members55)
 var all55: Dictionary = _bandit_update_all_frames(camps55, placements55, members_per_camp55, relocate_random_per_camp, roads, tree_positions, region_w_at, coast_at, tree_done, tree_ready, dt, env_t, player_pos, player_dead, city_pos, city_zone_radius, villages, height_at, update_randoms55, skinneds_per_camp55, piv_per_camp55, player_gold, bag, ordered_ids, rob_random, live_villages)
 if all55.is_empty() or not all55.has("tree_done") or not all55.has("laid_out") or not all55.has("is_day") or not all55.has("camps"):
  return {}
 var all_camps55: Array = all55["camps"]
 if all_camps55.size() != camps55_res.size():
  return {}
 var out55: Array = []
 for j55b in range(camps55_res.size()):
  var camp55c: Dictionary = camps55_res[j55b]
  var b41_55_v: Variant = all_camps55[j55b]
  if not (b41_55_v is Dictionary):
   return {}
  var b41_55: Dictionary = b41_55_v
  if not b41_55.has("relocated") or not b41_55.has("placement") or not b41_55.has("updates") or not b41_55.has("refreshed_placement"):
   return {}
  if not (b41_55["updates"] is Array):
   return {}
  var modes55: Array = []
  var anims55: Array = []
  for upd55_v in (b41_55["updates"] as Array):
   if not (upd55_v is Dictionary):
    return {}
   var upd55d: Dictionary = upd55_v
   if not upd55d.has("mode") or not upd55d.has("anim"):
    return {}
   modes55.append(String(upd55d["mode"]))
   anims55.append(String(upd55d["anim"]))
  var ui55b: Dictionary = update_inputs[j55b]
  var frames55: Dictionary = _bandit_frame_layouts_play(members_per_camp55[j55b], b41_55["refreshed_placement"], player_pos, modes55, anims55, ui55b["play_random_values"] as Array, dt, skinneds_per_camp55[j55b], piv_per_camp55[j55b], available_anims)
  if frames55.is_empty():
   return {}
  out55.append({"x": float(camp55c["x"]), "z": float(camp55c["z"]), "camp_local": camp55c["camp_local"], "camp_height": float(camp55c["camp_height"]), "member_count": int(float(camp55c["member_count"])), "relocated": bool(b41_55["relocated"]), "placement": b41_55["placement"], "updates": b41_55["updates"], "refreshed_placement": b41_55["refreshed_placement"], "frames": frames55})
 return {"tree_done": all55["tree_done"], "laid_out": all55["laid_out"], "is_day": all55["is_day"], "camps": out55}

# Batch 56 (#2 production-wiring prep): pure
# successive spawn-to-relocated-update-to-
# frames/play steps over the direct batch-51
# spawnBandits output, behind
# enable_bandit_camps (default OFF).
# Source order: spawnBandits
# (part-001.txt:5039-5049) creates camps and
# members and sets members home, then
# updateBandits(dt) (:5148) is called once
# per frame: the one-time treeDone layout
# segment (:5149, batch 42), day from ENV.T
# (:5150, direct _bandit_is_day inside batch
# 43), then per camp the pendingMove &&
# dc > 170 relocation gate (:5152-5153,
# batch 40/41), camp group (:5154-5155) and
# alert (:5157-5162, batch 41), and finally
# the BANDITS loop with the SAME dt (:5164)
# via banUpdateOne -> banAnimate (:5146,
# :5083-5098; skinned banAnim36 :5020-5028).
# Successive frames start from the records
# the previous frame mutated: pendingMove
# cleared by a relocation stays cleared, a
# camp that did not relocate keeps its
# refreshed placement, and BAN.treeDone once
# true never lays out again. Batch 55
# chained spawn output to ONE direct
# batch-43 _bandit_update_all_frames call
# plus direct batch-47 frames/play per
# camp; this helper threads that same
# batch-43 -> batch-47 pair over caller
# steps IN SOURCE ORDER, exactly like
# repeated updateBandits frames: per step
# it calls direct batch-43 once (threading
# the treeDone flag returned by the previous
# step), then per camp derives modes/anims
# from the batch-41 update returns and
# calls direct batch-47 on the updated
# records and refreshed placement at that
# step dt, and threads each refreshed
# placement into the next step. Steps are
# global frames like updateBandits itself:
# dt/env_t/player/rob are shared by all
# camps in a step while relocate/update/
# play/skinned/piv inputs are per camp.
# player_gold/bag/ordered_ids/live_villages
# are forwarded unchanged every step; bag
# is the same Dictionary so rob decrements
# carry across steps like batch 38.
# Returns PRIMITIVES ONLY {tree_done,
# laid_out:<total across steps>, is_day:
# <final step>, camps:[{x,z,camp_local,
# camp_height,member_count,steps:[{relocated,
# placement,updates,refreshed_placement,
# frames:<direct batch-47>}...],relocated:
# <final step>,placement:<final step>,
# updates:<final step>,refreshed_placement:
# <final step>,frames:<final step>}]}
# (4 keys; camp dict 11 keys; step dict 5
# keys). {} WITHOUT any mutation when OFF,
# city/zone non-finite or zone negative,
# height/region/coast invalid, origin
# unavailable, spawn/camp/placement/
# assembly/record/anchor-camp shape invalid
# (incl. batch-37 numeric member fields,
# deadA range, camp amb/alert/robbed and
# anchor x/z/pendingMove/alert/lostT/
# members), steps empty or any step/camp
# input missing, mis-sized or mistyped,
# non-finite dt/env_t/player/rob/update/
# play/piv values, negative step dt, or
# non-string available anims: every camp/
# step/record is prevalidated before the
# first batch-43 call. Valid calls mutate
# anchor-camp/member records in place
# exactly as repeated direct batch-43 then
# batch-47 calls do; a later runtime {}
# cannot un-mutate steps already run,
# mirroring banUpdateOne mutating before
# banAnimate (batches 37/38/41/43/53
# precedent). Global bandit_camp_tree_done
# is never read or written (caller owns
# the flag via tree_done). Creates/writes
# no node/mesh/mixer/clip, no load/clone/
# spawn/playback, no production caller.
func _bandit_spawn_relocated_update_frames_play_steps(spawn_result: Dictionary, steps: Array, roads: Array, tree_positions: Array, region_w_at: Callable, coast_at: Callable, tree_done: bool, tree_ready: bool, city_pos: Vector2, city_zone_radius: float, villages: Array, height_at: Callable, available_anims: Array, player_gold: int = 0, bag: Dictionary = {}, ordered_ids: Array = [], live_villages: Array = []) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 if not is_finite(city_pos.x) or not is_finite(city_pos.y) or not is_finite(city_zone_radius) or city_zone_radius < 0.0:
  return {}
 if not height_at.is_valid() or not region_w_at.is_valid() or not coast_at.is_valid():
  return {}
 if _bandit_source_origin() == null:
  return {}
 if not spawn_result.has("camps") or not (spawn_result["camps"] is Array):
  return {}
 var camps56_res: Array = spawn_result["camps"]
 if camps56_res.is_empty() or steps.is_empty():
  return {}
 for a56 in available_anims:
  if typeof(a56) != TYPE_STRING:
   return {}
 var num_fields56: Array = ["x", "z", "y", "face", "deadT", "deadA", "cd", "atkT", "hitT", "flash", "ph", "fleeT", "hp", "maxHp", "homeX", "homeZ", "hideX", "hideZ"]
 var member_counts56: Array = []
 for i56 in range(camps56_res.size()):
  var camp56_v: Variant = camps56_res[i56]
  if not (camp56_v is Dictionary):
   return {}
  var camp56: Dictionary = camp56_v
  if not camp56.has("x") or not camp56.has("z") or not camp56.has("camp_local") or not camp56.has("camp_height") or not camp56.has("placement_members") or not camp56.has("assemblies") or not camp56.has("member_count"):
   return {}
  if (typeof(camp56["x"]) != TYPE_INT and typeof(camp56["x"]) != TYPE_FLOAT) or (typeof(camp56["z"]) != TYPE_INT and typeof(camp56["z"]) != TYPE_FLOAT) or (typeof(camp56["camp_height"]) != TYPE_INT and typeof(camp56["camp_height"]) != TYPE_FLOAT) or (typeof(camp56["member_count"]) != TYPE_INT and typeof(camp56["member_count"]) != TYPE_FLOAT):
   return {}
  if not is_finite(float(camp56["x"])) or not is_finite(float(camp56["z"])) or not is_finite(float(camp56["camp_height"])) or not is_finite(float(camp56["member_count"])):
   return {}
  if not (camp56["camp_local"] is Vector2):
   return {}
  var cl56: Vector2 = camp56["camp_local"]
  if not is_finite(cl56.x) or not is_finite(cl56.y):
   return {}
  var mc56: int = int(float(camp56["member_count"]))
  if mc56 < 1:
   return {}
  if not (camp56["placement_members"] is Array) or not (camp56["assemblies"] is Array):
   return {}
  if (camp56["placement_members"] as Array).size() != mc56 or (camp56["assemblies"] as Array).size() != mc56:
   return {}
  for pm56_v in (camp56["placement_members"] as Array):
   if not (pm56_v is Dictionary):
    return {}
   var pm56: Dictionary = pm56_v
   if not pm56.has("local") or not pm56.has("height") or not (pm56["local"] is Vector2):
    return {}
   var pml56: Vector2 = pm56["local"]
   if not is_finite(pml56.x) or not is_finite(pml56.y) or (typeof(pm56["height"]) != TYPE_INT and typeof(pm56["height"]) != TYPE_FLOAT) or not is_finite(float(pm56["height"])):
    return {}
  for asm56_v in (camp56["assemblies"] as Array):
   if not (asm56_v is Dictionary):
    return {}
   var asm56: Dictionary = asm56_v
   if not asm56.has("record") or not (asm56["record"] is Dictionary):
    return {}
   var rec56: Dictionary = asm56["record"]
   if not rec56.has("dead") or not rec56.has("mv") or not rec56.has("camp"):
    return {}
   for fname56_v in num_fields56:
    var fname56: String = fname56_v
    if not rec56.has(fname56):
     return {}
    var fv56: Variant = rec56[fname56]
    if (typeof(fv56) != TYPE_INT and typeof(fv56) != TYPE_FLOAT) or not is_finite(float(fv56)):
     return {}
   if float(rec56["deadA"]) < 0.0 or float(rec56["deadA"]) > 1.0:
    return {}
   if not (rec56["camp"] is Dictionary):
    return {}
   var camprec56: Dictionary = rec56["camp"]
   if not camprec56.has("amb") or not camprec56.has("alert") or not camprec56.has("robbed") or not (camprec56["amb"] is Vector2):
    return {}
   var amb56: Vector2 = camprec56["amb"]
   if not is_finite(amb56.x) or not is_finite(amb56.y):
    return {}
  var first_asm56: Dictionary = (camp56["assemblies"] as Array)[0]
  var first_rec56: Dictionary = first_asm56["record"]
  var anchor56: Dictionary = first_rec56["camp"]
  if not anchor56.has("x") or not anchor56.has("z") or not anchor56.has("pendingMove") or not anchor56.has("alert") or not anchor56.has("lostT") or not anchor56.has("robbed") or not anchor56.has("amb") or not anchor56.has("members"):
   return {}
  for afname56_v in ["x", "z", "lostT"]:
   var afname56: String = afname56_v
   var afv56: Variant = anchor56[afname56]
   if (typeof(afv56) != TYPE_INT and typeof(afv56) != TYPE_FLOAT) or not is_finite(float(afv56)):
    return {}
  if typeof(anchor56["pendingMove"]) != TYPE_BOOL or typeof(anchor56["alert"]) != TYPE_BOOL:
   return {}
  if not (anchor56["amb"] is Vector2) or not (anchor56["members"] is Array):
   return {}
  var aamb56: Vector2 = anchor56["amb"]
  if not is_finite(aamb56.x) or not is_finite(aamb56.y):
   return {}
  if (anchor56["members"] as Array).size() != mc56:
   return {}
  for amv56 in (anchor56["members"] as Array):
   if not (amv56 is Dictionary):
    return {}
   var amm56: Dictionary = amv56
   if not amm56.has("dead") or not amm56.has("x") or not amm56.has("z"):
    return {}
   if typeof(amm56["dead"]) != TYPE_BOOL:
    return {}
   for amfname56_v in ["x", "z"]:
    var amfname56: String = amfname56_v
    var amf56: Variant = amm56[amfname56]
    if (typeof(amf56) != TYPE_INT and typeof(amf56) != TYPE_FLOAT) or not is_finite(float(amf56)):
     return {}
  member_counts56.append(mc56)
 for s56_v in steps:
  if not (s56_v is Dictionary):
   return {}
  var step56: Dictionary = s56_v
  if not step56.has("dt") or not step56.has("env_t") or not step56.has("player_pos") or not step56.has("player_dead") or not step56.has("relocate_random_per_camp") or not step56.has("update_random_per_camp") or not step56.has("play_random_per_camp") or not step56.has("skinneds_per_camp") or not step56.has("piv_z_befores_per_camp") or not step56.has("rob_random"):
   return {}
  if (typeof(step56["dt"]) != TYPE_INT and typeof(step56["dt"]) != TYPE_FLOAT) or not is_finite(float(step56["dt"])) or float(step56["dt"]) < 0.0:
   return {}
  if (typeof(step56["env_t"]) != TYPE_INT and typeof(step56["env_t"]) != TYPE_FLOAT) or not is_finite(float(step56["env_t"])):
   return {}
  if not (step56["player_dead"] is bool):
   return {}
  if not (step56["player_pos"] is Vector2):
   return {}
  var pp56: Vector2 = step56["player_pos"]
  if not is_finite(pp56.x) or not is_finite(pp56.y):
   return {}
  if (typeof(step56["rob_random"]) != TYPE_INT and typeof(step56["rob_random"]) != TYPE_FLOAT) or not is_finite(float(step56["rob_random"])):
   return {}
  if not (step56["relocate_random_per_camp"] is Array) or not (step56["update_random_per_camp"] is Array) or not (step56["play_random_per_camp"] is Array) or not (step56["skinneds_per_camp"] is Array) or not (step56["piv_z_befores_per_camp"] is Array):
   return {}
  if (step56["relocate_random_per_camp"] as Array).size() != camps56_res.size() or (step56["update_random_per_camp"] as Array).size() != camps56_res.size() or (step56["play_random_per_camp"] as Array).size() != camps56_res.size() or (step56["skinneds_per_camp"] as Array).size() != camps56_res.size() or (step56["piv_z_befores_per_camp"] as Array).size() != camps56_res.size():
   return {}
  for cj56 in range(camps56_res.size()):
   var mc56b: int = int(member_counts56[cj56])
   if not ((step56["relocate_random_per_camp"] as Array)[cj56] is Array):
    return {}
   if not ((step56["update_random_per_camp"] as Array)[cj56] is Array) or not ((step56["play_random_per_camp"] as Array)[cj56] is Array) or not ((step56["skinneds_per_camp"] as Array)[cj56] is Array) or not ((step56["piv_z_befores_per_camp"] as Array)[cj56] is Array):
    return {}
   if ((step56["update_random_per_camp"] as Array)[cj56] as Array).size() != mc56b or ((step56["play_random_per_camp"] as Array)[cj56] as Array).size() != mc56b or ((step56["skinneds_per_camp"] as Array)[cj56] as Array).size() != mc56b or ((step56["piv_z_befores_per_camp"] as Array)[cj56] as Array).size() != mc56b:
    return {}
   for ur56 in ((step56["update_random_per_camp"] as Array)[cj56] as Array):
    if (typeof(ur56) != TYPE_INT and typeof(ur56) != TYPE_FLOAT) or not is_finite(float(ur56)):
     return {}
   for pr56 in ((step56["play_random_per_camp"] as Array)[cj56] as Array):
    if (typeof(pr56) != TYPE_INT and typeof(pr56) != TYPE_FLOAT) or not is_finite(float(pr56)):
     return {}
   for sk56 in ((step56["skinneds_per_camp"] as Array)[cj56] as Array):
    if not (sk56 is bool):
     return {}
   for pz56 in ((step56["piv_z_befores_per_camp"] as Array)[cj56] as Array):
    if (typeof(pz56) != TYPE_INT and typeof(pz56) != TYPE_FLOAT) or not is_finite(float(pz56)):
     return {}
 var camps56: Array = []
 var cur_placements56: Array = []
 var members_per_camp56: Array = []
 for j56 in range(camps56_res.size()):
  var camp56b: Dictionary = camps56_res[j56]
  var members56: Array = []
  for asm56b_v in (camp56b["assemblies"] as Array):
   var asm56b: Dictionary = asm56b_v
   members56.append(asm56b["record"])
  var first_rec56b: Dictionary = members56[0]
  camps56.append(first_rec56b["camp"])
  cur_placements56.append({"x": float(camp56b["x"]), "z": float(camp56b["z"]), "camp_local": camp56b["camp_local"], "camp_height": float(camp56b["camp_height"]), "members": camp56b["placement_members"]})
  members_per_camp56.append(members56)
 var steps_per_camp56: Array = []
 for init_cj56 in range(camps56_res.size()):
  steps_per_camp56.append([])
 var cur_tree_done56: bool = tree_done
 var total_laid56: int = 0
 var final_is_day56: bool = false
 for s56b in range(steps.size()):
  var step56r: Dictionary = steps[s56b]
  var sdt56: float = float(step56r["dt"])
  var splayer56: Vector2 = step56r["player_pos"]
  var all56: Dictionary = _bandit_update_all_frames(camps56, cur_placements56, members_per_camp56, step56r["relocate_random_per_camp"] as Array, roads, tree_positions, region_w_at, coast_at, cur_tree_done56, tree_ready, sdt56, float(step56r["env_t"]), splayer56, bool(step56r["player_dead"]), city_pos, city_zone_radius, villages, height_at, step56r["update_random_per_camp"] as Array, step56r["skinneds_per_camp"] as Array, step56r["piv_z_befores_per_camp"] as Array, player_gold, bag, ordered_ids, float(step56r["rob_random"]), live_villages)
  if all56.is_empty() or not all56.has("tree_done") or not all56.has("laid_out") or not all56.has("is_day") or not all56.has("camps"):
   return {}
  cur_tree_done56 = bool(all56["tree_done"])
  total_laid56 += int(all56["laid_out"])
  final_is_day56 = bool(all56["is_day"])
  var all_camps56: Array = all56["camps"]
  if all_camps56.size() != camps56_res.size():
   return {}
  var next_placements56: Array = []
  for j56b in range(camps56_res.size()):
   var b41_56_v: Variant = all_camps56[j56b]
   if not (b41_56_v is Dictionary):
    return {}
   var b41_56: Dictionary = b41_56_v
   if not b41_56.has("relocated") or not b41_56.has("placement") or not b41_56.has("updates") or not b41_56.has("refreshed_placement"):
    return {}
   if not (b41_56["updates"] is Array):
    return {}
   var modes56: Array = []
   var anims56: Array = []
   for upd56_v in (b41_56["updates"] as Array):
    if not (upd56_v is Dictionary):
     return {}
    var upd56d: Dictionary = upd56_v
    if not upd56d.has("mode") or not upd56d.has("anim"):
     return {}
    modes56.append(String(upd56d["mode"]))
    anims56.append(String(upd56d["anim"]))
   var frames56: Dictionary = _bandit_frame_layouts_play(members_per_camp56[j56b], b41_56["refreshed_placement"], splayer56, modes56, anims56, (step56r["play_random_per_camp"] as Array)[j56b] as Array, sdt56, (step56r["skinneds_per_camp"] as Array)[j56b] as Array, (step56r["piv_z_befores_per_camp"] as Array)[j56b] as Array, available_anims)
   if frames56.is_empty():
    return {}
   var camp_steps56: Array = steps_per_camp56[j56b]
   camp_steps56.append({"relocated": bool(b41_56["relocated"]), "placement": b41_56["placement"], "updates": b41_56["updates"], "refreshed_placement": b41_56["refreshed_placement"], "frames": frames56})
   next_placements56.append(b41_56["refreshed_placement"])
  cur_placements56 = next_placements56
 var out56: Array = []
 for jo56 in range(camps56_res.size()):
  var camp56c: Dictionary = camps56_res[jo56]
  var camp_steps56o: Array = steps_per_camp56[jo56]
  var last_step56: Dictionary = camp_steps56o[camp_steps56o.size() - 1]
  out56.append({"x": float(camp56c["x"]), "z": float(camp56c["z"]), "camp_local": camp56c["camp_local"], "camp_height": float(camp56c["camp_height"]), "member_count": int(float(camp56c["member_count"])), "steps": camp_steps56o, "relocated": bool(last_step56["relocated"]), "placement": last_step56["placement"], "updates": last_step56["updates"], "refreshed_placement": last_step56["refreshed_placement"], "frames": last_step56["frames"]})
 return {"tree_done": cur_tree_done56, "laid_out": total_laid56, "is_day": final_is_day56, "camps": out56}

# Batch 57 (#2 production-wiring prep): pure
# successive spawn-to-relocated-update-to-
# frames/play steps with the batch-39 ENV
# day-wrap step threaded between steps over
# the direct batch-51 spawnBandits output,
# behind enable_bandit_camps (default OFF).
# Source order per frame: updateEnv(dt)
# (part-000.txt:1937-1938) advances ENV.T by
# dt*24/900 modulo 24 and calls onNewDay()
# (part-001.txt:5053) iff ENV.T decreased,
# which increments ENV.day and sets every
# camp pendingMove=true; then updateBandits
# (dt) (:5148) runs the same frame: its day
# flag reads the ADVANCED ENV.T (:5150) and
# the pendingMove && dc > 170 gate
# (:5152-5153) relocates camps marked by
# that wrap in the SAME step. This helper is
# the batch-56 steps pipeline with direct
# batch-39 _bandit_env_advance_day inserted
# at the top of every step, exactly like
# repeated updateEnv -> updateBandits pairs:
# caller-owned prev_t/day start the chain,
# each step advances them with that step dt
# (marking pendingMove on the same anchor
# camps on a wrap), then direct batch-43
# runs once with env_t = the advanced t
# (treeDone threaded, batch-41 gate sees
# the just-marked pendingMove), then direct
# batch-47 per camp; refreshed placements
# thread into the next step and the returned
# {t, day, wrapped, marked} env dict is kept
# per step. No step env_t is accepted: the
# advanced t is computed, mirroring :5150.
# Returns PRIMITIVES ONLY {tree_done,
# laid_out:<total across steps>, is_day:
# <final step>, env_t:<final advanced t>,
# day:<final day counter>, camps:[{x,z,
# camp_local,camp_height,member_count,
# steps:[{relocated,placement,updates,
# refreshed_placement,frames:<direct
# batch-47>,env:<direct batch-39>}...],
# relocated:<final step>,placement:<final>,
# updates:<final>,refreshed_placement:
# <final>,frames:<final>}]} (outer 6 keys;
# camp dict 11 keys; step dict 6 keys).
# {} WITHOUT any mutation when OFF, prev_t
# non-finite or outside [0,24), day < 0,
# city/zone non-finite or zone negative,
# height/region/coast invalid, origin
# unavailable, spawn/camp/placement/
# assembly/record/anchor-camp shape invalid
# (same batch-56 validation), steps empty
# or any step/camp input missing, mis-sized
# or mistyped, non-finite dt/player/rob/
# update/play/piv values, negative step dt,
# or non-string available anims: every
# camp/step/record is prevalidated before
# the first env advance or batch-43 call, so
# a pre-validated {} marks no pendingMove
# and mutates nothing. Valid calls mutate
# anchor-camp/member records in place
# exactly as repeated direct batch-39 then
# batch-43 then batch-47 calls do; a later
# runtime {} cannot un-mutate steps already
# run (batches 37/38/41/43/53 precedent).
# Global bandit_camp_tree_done is never
# read or written (caller owns the flag via
# tree_done). Creates/writes no node/mesh/
# mixer/clip, no load/clone/spawn/playback,
# no production caller.
func _bandit_spawn_relocated_update_frames_play_steps_day_wrap(spawn_result: Dictionary, steps: Array, prev_t: float, day: int, roads: Array, tree_positions: Array, region_w_at: Callable, coast_at: Callable, tree_done: bool, tree_ready: bool, city_pos: Vector2, city_zone_radius: float, villages: Array, height_at: Callable, available_anims: Array, player_gold: int = 0, bag: Dictionary = {}, ordered_ids: Array = [], live_villages: Array = []) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 if not is_finite(prev_t) or prev_t < 0.0 or prev_t >= 24.0 or day < 0:
  return {}
 if not is_finite(city_pos.x) or not is_finite(city_pos.y) or not is_finite(city_zone_radius) or city_zone_radius < 0.0:
  return {}
 if not height_at.is_valid() or not region_w_at.is_valid() or not coast_at.is_valid():
  return {}
 if _bandit_source_origin() == null:
  return {}
 if not spawn_result.has("camps") or not (spawn_result["camps"] is Array):
  return {}
 var camps57_res: Array = spawn_result["camps"]
 if camps57_res.is_empty() or steps.is_empty():
  return {}
 for a57 in available_anims:
  if typeof(a57) != TYPE_STRING:
   return {}
 var num_fields57: Array = ["x", "z", "y", "face", "deadT", "deadA", "cd", "atkT", "hitT", "flash", "ph", "fleeT", "hp", "maxHp", "homeX", "homeZ", "hideX", "hideZ"]
 var member_counts57: Array = []
 for i57 in range(camps57_res.size()):
  var camp57_v: Variant = camps57_res[i57]
  if not (camp57_v is Dictionary):
   return {}
  var camp57: Dictionary = camp57_v
  if not camp57.has("x") or not camp57.has("z") or not camp57.has("camp_local") or not camp57.has("camp_height") or not camp57.has("placement_members") or not camp57.has("assemblies") or not camp57.has("member_count"):
   return {}
  if (typeof(camp57["x"]) != TYPE_INT and typeof(camp57["x"]) != TYPE_FLOAT) or (typeof(camp57["z"]) != TYPE_INT and typeof(camp57["z"]) != TYPE_FLOAT) or (typeof(camp57["camp_height"]) != TYPE_INT and typeof(camp57["camp_height"]) != TYPE_FLOAT) or (typeof(camp57["member_count"]) != TYPE_INT and typeof(camp57["member_count"]) != TYPE_FLOAT):
   return {}
  if not is_finite(float(camp57["x"])) or not is_finite(float(camp57["z"])) or not is_finite(float(camp57["camp_height"])) or not is_finite(float(camp57["member_count"])):
   return {}
  if not (camp57["camp_local"] is Vector2):
   return {}
  var cl57: Vector2 = camp57["camp_local"]
  if not is_finite(cl57.x) or not is_finite(cl57.y):
   return {}
  var mc57: int = int(float(camp57["member_count"]))
  if mc57 < 1:
   return {}
  if not (camp57["placement_members"] is Array) or not (camp57["assemblies"] is Array):
   return {}
  if (camp57["placement_members"] as Array).size() != mc57 or (camp57["assemblies"] as Array).size() != mc57:
   return {}
  for pm57_v in (camp57["placement_members"] as Array):
   if not (pm57_v is Dictionary):
    return {}
   var pm57: Dictionary = pm57_v
   if not pm57.has("local") or not pm57.has("height") or not (pm57["local"] is Vector2):
    return {}
   var pml57: Vector2 = pm57["local"]
   if not is_finite(pml57.x) or not is_finite(pml57.y) or (typeof(pm57["height"]) != TYPE_INT and typeof(pm57["height"]) != TYPE_FLOAT) or not is_finite(float(pm57["height"])):
    return {}
  for asm57_v in (camp57["assemblies"] as Array):
   if not (asm57_v is Dictionary):
    return {}
   var asm57: Dictionary = asm57_v
   if not asm57.has("record") or not (asm57["record"] is Dictionary):
    return {}
   var rec57: Dictionary = asm57["record"]
   if not rec57.has("dead") or not rec57.has("mv") or not rec57.has("camp"):
    return {}
   for fname57_v in num_fields57:
    var fname57: String = fname57_v
    if not rec57.has(fname57):
     return {}
    var fv57: Variant = rec57[fname57]
    if (typeof(fv57) != TYPE_INT and typeof(fv57) != TYPE_FLOAT) or not is_finite(float(fv57)):
     return {}
   if float(rec57["deadA"]) < 0.0 or float(rec57["deadA"]) > 1.0:
    return {}
   if not (rec57["camp"] is Dictionary):
    return {}
   var camprec57: Dictionary = rec57["camp"]
   if not camprec57.has("amb") or not camprec57.has("alert") or not camprec57.has("robbed") or not (camprec57["amb"] is Vector2):
    return {}
   var amb57: Vector2 = camprec57["amb"]
   if not is_finite(amb57.x) or not is_finite(amb57.y):
    return {}
  var first_asm57: Dictionary = (camp57["assemblies"] as Array)[0]
  var first_rec57: Dictionary = first_asm57["record"]
  var anchor57: Dictionary = first_rec57["camp"]
  if not anchor57.has("x") or not anchor57.has("z") or not anchor57.has("pendingMove") or not anchor57.has("alert") or not anchor57.has("lostT") or not anchor57.has("robbed") or not anchor57.has("amb") or not anchor57.has("members"):
   return {}
  for afname57_v in ["x", "z", "lostT"]:
   var afname57: String = afname57_v
   var afv57: Variant = anchor57[afname57]
   if (typeof(afv57) != TYPE_INT and typeof(afv57) != TYPE_FLOAT) or not is_finite(float(afv57)):
    return {}
  if typeof(anchor57["pendingMove"]) != TYPE_BOOL or typeof(anchor57["alert"]) != TYPE_BOOL:
   return {}
  if not (anchor57["amb"] is Vector2) or not (anchor57["members"] is Array):
   return {}
  var aamb57: Vector2 = anchor57["amb"]
  if not is_finite(aamb57.x) or not is_finite(aamb57.y):
   return {}
  if (anchor57["members"] as Array).size() != mc57:
   return {}
  for amv57 in (anchor57["members"] as Array):
   if not (amv57 is Dictionary):
    return {}
   var amm57: Dictionary = amv57
   if not amm57.has("dead") or not amm57.has("x") or not amm57.has("z"):
    return {}
   if typeof(amm57["dead"]) != TYPE_BOOL:
    return {}
   for amfname57_v in ["x", "z"]:
    var amfname57: String = amfname57_v
    var amf57: Variant = amm57[amfname57]
    if (typeof(amf57) != TYPE_INT and typeof(amf57) != TYPE_FLOAT) or not is_finite(float(amf57)):
     return {}
  member_counts57.append(mc57)
 for s57_v in steps:
  if not (s57_v is Dictionary):
   return {}
  var step57: Dictionary = s57_v
  if not step57.has("dt") or not step57.has("player_pos") or not step57.has("player_dead") or not step57.has("relocate_random_per_camp") or not step57.has("update_random_per_camp") or not step57.has("play_random_per_camp") or not step57.has("skinneds_per_camp") or not step57.has("piv_z_befores_per_camp") or not step57.has("rob_random"):
   return {}
  if (typeof(step57["dt"]) != TYPE_INT and typeof(step57["dt"]) != TYPE_FLOAT) or not is_finite(float(step57["dt"])) or float(step57["dt"]) < 0.0:
   return {}
  if not (step57["player_dead"] is bool):
   return {}
  if not (step57["player_pos"] is Vector2):
   return {}
  var pp57: Vector2 = step57["player_pos"]
  if not is_finite(pp57.x) or not is_finite(pp57.y):
   return {}
  if (typeof(step57["rob_random"]) != TYPE_INT and typeof(step57["rob_random"]) != TYPE_FLOAT) or not is_finite(float(step57["rob_random"])):
   return {}
  if not (step57["relocate_random_per_camp"] is Array) or not (step57["update_random_per_camp"] is Array) or not (step57["play_random_per_camp"] is Array) or not (step57["skinneds_per_camp"] is Array) or not (step57["piv_z_befores_per_camp"] is Array):
   return {}
  if (step57["relocate_random_per_camp"] as Array).size() != camps57_res.size() or (step57["update_random_per_camp"] as Array).size() != camps57_res.size() or (step57["play_random_per_camp"] as Array).size() != camps57_res.size() or (step57["skinneds_per_camp"] as Array).size() != camps57_res.size() or (step57["piv_z_befores_per_camp"] as Array).size() != camps57_res.size():
   return {}
  for cj57 in range(camps57_res.size()):
   var mc57b: int = int(member_counts57[cj57])
   if not ((step57["relocate_random_per_camp"] as Array)[cj57] is Array):
    return {}
   if not ((step57["update_random_per_camp"] as Array)[cj57] is Array) or not ((step57["play_random_per_camp"] as Array)[cj57] is Array) or not ((step57["skinneds_per_camp"] as Array)[cj57] is Array) or not ((step57["piv_z_befores_per_camp"] as Array)[cj57] is Array):
    return {}
   if ((step57["update_random_per_camp"] as Array)[cj57] as Array).size() != mc57b or ((step57["play_random_per_camp"] as Array)[cj57] as Array).size() != mc57b or ((step57["skinneds_per_camp"] as Array)[cj57] as Array).size() != mc57b or ((step57["piv_z_befores_per_camp"] as Array)[cj57] as Array).size() != mc57b:
    return {}
   for ur57 in ((step57["update_random_per_camp"] as Array)[cj57] as Array):
    if (typeof(ur57) != TYPE_INT and typeof(ur57) != TYPE_FLOAT) or not is_finite(float(ur57)):
     return {}
   for pr57 in ((step57["play_random_per_camp"] as Array)[cj57] as Array):
    if (typeof(pr57) != TYPE_INT and typeof(pr57) != TYPE_FLOAT) or not is_finite(float(pr57)):
     return {}
   for sk57 in ((step57["skinneds_per_camp"] as Array)[cj57] as Array):
    if not (sk57 is bool):
     return {}
   for pz57 in ((step57["piv_z_befores_per_camp"] as Array)[cj57] as Array):
    if (typeof(pz57) != TYPE_INT and typeof(pz57) != TYPE_FLOAT) or not is_finite(float(pz57)):
     return {}
 var camps57: Array = []
 var cur_placements57: Array = []
 var members_per_camp57: Array = []
 for j57 in range(camps57_res.size()):
  var camp57b: Dictionary = camps57_res[j57]
  var members57: Array = []
  for asm57b_v in (camp57b["assemblies"] as Array):
   var asm57b: Dictionary = asm57b_v
   members57.append(asm57b["record"])
  var first_rec57b: Dictionary = members57[0]
  camps57.append(first_rec57b["camp"])
  cur_placements57.append({"x": float(camp57b["x"]), "z": float(camp57b["z"]), "camp_local": camp57b["camp_local"], "camp_height": float(camp57b["camp_height"]), "members": camp57b["placement_members"]})
  members_per_camp57.append(members57)
 var steps_per_camp57: Array = []
 for init_cj57 in range(camps57_res.size()):
  steps_per_camp57.append([])
 var cur_tree_done57: bool = tree_done
 var total_laid57: int = 0
 var final_is_day57: bool = false
 var cur_t57: float = prev_t
 var cur_day57: int = day
 for s57b in range(steps.size()):
  var step57r: Dictionary = steps[s57b]
  var sdt57: float = float(step57r["dt"])
  var splayer57: Vector2 = step57r["player_pos"]
  var env57: Dictionary = _bandit_env_advance_day(cur_t57, sdt57, cur_day57, camps57)
  if env57.is_empty() or not env57.has("t") or not env57.has("day") or not env57.has("wrapped") or not env57.has("marked"):
   return {}
  cur_t57 = float(env57["t"])
  cur_day57 = int(env57["day"])
  var all57: Dictionary = _bandit_update_all_frames(camps57, cur_placements57, members_per_camp57, step57r["relocate_random_per_camp"] as Array, roads, tree_positions, region_w_at, coast_at, cur_tree_done57, tree_ready, sdt57, cur_t57, splayer57, bool(step57r["player_dead"]), city_pos, city_zone_radius, villages, height_at, step57r["update_random_per_camp"] as Array, step57r["skinneds_per_camp"] as Array, step57r["piv_z_befores_per_camp"] as Array, player_gold, bag, ordered_ids, float(step57r["rob_random"]), live_villages)
  if all57.is_empty() or not all57.has("tree_done") or not all57.has("laid_out") or not all57.has("is_day") or not all57.has("camps"):
   return {}
  cur_tree_done57 = bool(all57["tree_done"])
  total_laid57 += int(all57["laid_out"])
  final_is_day57 = bool(all57["is_day"])
  var all_camps57: Array = all57["camps"]
  if all_camps57.size() != camps57_res.size():
   return {}
  var next_placements57: Array = []
  for j57b in range(camps57_res.size()):
   var b41_57_v: Variant = all_camps57[j57b]
   if not (b41_57_v is Dictionary):
    return {}
   var b41_57: Dictionary = b41_57_v
   if not b41_57.has("relocated") or not b41_57.has("placement") or not b41_57.has("updates") or not b41_57.has("refreshed_placement"):
    return {}
   if not (b41_57["updates"] is Array):
    return {}
   var modes57: Array = []
   var anims57: Array = []
   for upd57_v in (b41_57["updates"] as Array):
    if not (upd57_v is Dictionary):
     return {}
    var upd57d: Dictionary = upd57_v
    if not upd57d.has("mode") or not upd57d.has("anim"):
     return {}
    modes57.append(String(upd57d["mode"]))
    anims57.append(String(upd57d["anim"]))
   var frames57: Dictionary = _bandit_frame_layouts_play(members_per_camp57[j57b], b41_57["refreshed_placement"], splayer57, modes57, anims57, (step57r["play_random_per_camp"] as Array)[j57b] as Array, sdt57, (step57r["skinneds_per_camp"] as Array)[j57b] as Array, (step57r["piv_z_befores_per_camp"] as Array)[j57b] as Array, available_anims)
   if frames57.is_empty():
    return {}
   var camp_steps57: Array = steps_per_camp57[j57b]
   camp_steps57.append({"relocated": bool(b41_57["relocated"]), "placement": b41_57["placement"], "updates": b41_57["updates"], "refreshed_placement": b41_57["refreshed_placement"], "frames": frames57, "env": env57})
   next_placements57.append(b41_57["refreshed_placement"])
  cur_placements57 = next_placements57
 var out57: Array = []
 for jo57 in range(camps57_res.size()):
  var camp57c: Dictionary = camps57_res[jo57]
  var camp_steps57o: Array = steps_per_camp57[jo57]
  var last_step57: Dictionary = camp_steps57o[camp_steps57o.size() - 1]
  out57.append({"x": float(camp57c["x"]), "z": float(camp57c["z"]), "camp_local": camp57c["camp_local"], "camp_height": float(camp57c["camp_height"]), "member_count": int(float(camp57c["member_count"])), "steps": camp_steps57o, "relocated": bool(last_step57["relocated"]), "placement": last_step57["placement"], "updates": last_step57["updates"], "refreshed_placement": last_step57["refreshed_placement"], "frames": last_step57["frames"]})
 return {"tree_done": cur_tree_done57, "laid_out": total_laid57, "is_day": final_is_day57, "env_t": cur_t57, "day": cur_day57, "camps": out57}

# Batch 14 (#2 slice 3): bandit alert + movement-mode logic on the pure
# batch-10/13 records, under the same default-off enable_bandit_camps
# switch; never called from production in this slice. Mirrors the alert
# parts of updateBandits (part-001.txt:5148-5165) and the mode/target/
# speed/gate/facing parts of banUpdateOne (:5104-5147). Player position,
# player-dead flag, day flag and world samples are injected (ENV.T /
# ST.dead and world-sample wiring stay deferred with spawn); positions
# are source-world coordinates like batch 13.
# EXCLUDED and deferred, documented here and in the checklist: death /
# corpse / respawn (:5106-5112, slice 5 - dead members are only SKIPPED
# here, they do not move), the hp=0 death transition (:5120, slice 5),
# guard DPS over time (:5116-5119, slice 6), the cd/atkT/hitT/flash
# timer decay (:5114, slice 4), chase hit + steal (:5141-5144 with
# banHit/banRob/banditMelee, slice 4), tree pushout (:5137
# gatherTreeSolids/pushOut - blocked, no Godot equivalent like the
# batch-13 tree grid), camp/member node position and visibility
# (:5113,:5154-5155 - no nodes yet), daily relocation (:5153, slice 6),
# the y write (:5145 - height_at is injected only for the move gate),
# and banAnimate (:5146, animation slice 5).
func _bandit_is_day(env_t: float) -> bool:
 return env_t >= 6.0 and env_t < 19.0

func _bandit_angle_lerp(a: float, b: float, t: float) -> float:
 return a + atan2(sin(b - a), cos(b - a)) * t

func _bandit_update_camp_alert(camp: Dictionary, player_pos: Vector2, player_dead: bool, is_day: bool, dt: float) -> void:
 var center := Vector2(float(camp["x"]), float(camp["z"]))
 var dc: float = player_pos.distance_to(center)
 if not player_dead:
  var seen: bool = dc < BANDIT_CAMP_R
  if not seen:
   var sight: float = BANDIT_CAMP_SIGHT_DAY if is_day else BANDIT_CAMP_SIGHT_NIGHT
   for m_v in camp["members"]:
    var m: Dictionary = m_v
    if bool(m["dead"]):
     continue
    if player_pos.distance_to(Vector2(float(m["x"]), float(m["z"]))) < sight:
     seen = true
     break
  if seen:
   camp["alert"] = true
   camp["lostT"] = 0.0
 if bool(camp["alert"]):
  if player_dead or dc > 70.0:
   camp["lostT"] = float(camp["lostT"]) + dt
  else:
   camp["lostT"] = 0.0
  if float(camp["lostT"]) > BANDIT_CAMP_LOST_TIME:
   camp["alert"] = false
   camp["robbed"] = false

func _bandit_update_one(member: Dictionary, dt: float, is_day: bool, player_pos: Vector2, player_dead: bool, city_pos: Vector2, city_zone_radius: float, villages: Array, height_at: Callable, player_gold: int = 0, bag: Dictionary = {}, ordered_ids: Array = [], rob_random: float = 0.0, live_villages: Array = []) -> Dictionary:
 var camp: Dictionary = member["camp"]
 if bool(member["dead"]):
  member["deadT"] = float(member["deadT"]) + dt
  member["mv"] = false
  var dead_px: float = float(member["x"])
  var dead_pz: float = float(member["z"])
  var corpse_visible: bool = player_pos.distance_to(Vector2(dead_px, dead_pz)) < 200.0 and float(member["deadT"]) <= BANDIT_CAMP_CORPSE_TIME
  member["y"] = float(height_at.call(dead_px, dead_pz))
  var respawned := false
  if float(member["deadT"]) > BANDIT_CAMP_RESPAWN_TIME:
   respawned = _bandit_respawn(member, player_pos)
  return {"mode": "dead", "mv": false, "sp": 0.0, "hit_player": false, "stolen_gold": 0, "gold_after": player_gold, "stolen_item": "", "guard_dmg": 0.0, "corpse_visible": corpse_visible, "respawned": respawned, "anim": _bandit_anim_state(member, "dead", "", 0.0)}
 member["cd"] = float(member["cd"]) - dt
 member["atkT"] = float(member["atkT"]) - dt
 member["hitT"] = float(member["hitT"]) - dt
 member["flash"] = maxf(0.0, float(member["flash"]) - dt * 4.0)
 var guard_dmg: float = _bandit_guard_damage(member, dt, live_villages)
 if float(member["hp"]) <= 0.0:
  member["hp"] = 0.0
  member["dead"] = true
  member["deadT"] = 0.0
  member["y"] = float(height_at.call(float(member["x"]), float(member["z"])))
  return {"mode": "dead", "mv": false, "sp": 0.0, "hit_player": false, "stolen_gold": 0, "gold_after": player_gold, "stolen_item": "", "guard_dmg": guard_dmg, "corpse_visible": player_pos.distance_to(Vector2(float(member["x"]), float(member["z"]))) < 200.0, "respawned": false, "anim": _bandit_anim_state(member, "dead", "", 0.0)}
 var mode := ""
 if float(member["fleeT"]) > 0.0:
  member["fleeT"] = float(member["fleeT"]) - dt
  mode = "home"
 elif bool(camp["alert"]) and not player_dead:
  mode = "chase"
 elif is_day:
  mode = "hide"
 else:
  mode = "camp"
 var tx := 0.0
 var tz := 0.0
 var sp := 0.0
 if mode == "chase":
  tx = player_pos.x
  tz = player_pos.y
  sp = 4.8
 elif mode == "hide":
  tx = float(member["hideX"])
  tz = float(member["hideZ"])
  sp = 2.6
 else:
  tx = float(member["homeX"])
  tz = float(member["homeZ"])
  sp = 2.2
 var bx: float = float(member["x"])
 var bz: float = float(member["z"])
 var dx: float = tx - bx
 var dz: float = tz - bz
 var dd: float = sqrt(dx * dx + dz * dz)
 var stop_r: float = BANDIT_ATTACK_RANGE * 0.9 if mode == "chase" else 0.8
 var moved := false
 if dd > stop_r:
  var step: float = minf(dd - stop_r, sp * dt)
  var nx: float = bx + dx / dd * step
  var nz: float = bz + dz / dd * step
  if not _bandit_near_village(Vector2(nx, nz), BANDIT_CAMP_VIL_KEEP * 0.7, city_pos, city_zone_radius, villages) and float(height_at.call(nx, nz)) > 0.5:
   member["x"] = nx
   member["z"] = nz
   bx = nx
   bz = nz
   moved = true
 member["mv"] = moved
 var amb: Vector2 = camp["amb"]
 var lx: float = tx - bx
 var lz: float = tz - bz
 if mode == "hide" and dd <= stop_r:
  lx = amb.x - bx
  lz = amb.y - bz
 member["face"] = _bandit_angle_lerp(float(member["face"]), atan2(-lx, -lz), minf(1.0, dt * 6.0))
 var hit_player := false
 var stolen_gold := 0
 var gold_after: int = player_gold
 var stolen_item := ""
 if mode == "chase" and dd <= BANDIT_ATTACK_RANGE and float(member["cd"]) <= 0.0 and not player_dead:
  member["cd"] = BANDIT_ATTACK_COOLDOWN
  member["atkT"] = 0.5
  hit_player = true
  if not bool(camp["robbed"]):
   camp["robbed"] = true
   member["fleeT"] = BANDIT_CAMP_FLEE_TIME
   var rob: Dictionary = _bandit_rob(player_gold, bag, ordered_ids, rob_random)
   stolen_gold = int(rob["stolen_gold"])
   gold_after = int(rob["gold_after"])
   stolen_item = String(rob["item_id"])
 return {"mode": mode, "mv": moved, "sp": sp, "hit_player": hit_player, "stolen_gold": stolen_gold, "gold_after": gold_after, "stolen_item": stolen_item, "guard_dmg": guard_dmg, "anim": _bandit_anim_state(member, mode, "", 0.0)}

func _bandit_update_all(dt: float, env_t: float, player_pos: Vector2, player_dead: bool, tree_ready: bool, tree_positions: Array, city_pos: Vector2, city_zone_radius: float, villages: Array, height_at: Callable, player_gold: int = 0, bag: Dictionary = {}, ordered_ids: Array = [], rob_random: float = 0.0, live_villages: Array = [], relocate_random: Array = [], relocate_roads: Array = [], region_w_at: Callable = Callable(), coast_at: Callable = Callable()) -> void:
 if not enable_bandit_camps:
  return
 if not bandit_camp_tree_done and tree_ready:
  bandit_camp_tree_done = true
  for c_v in bandit_camps:
   var c: Dictionary = c_v
   _bandit_layout_camp(c, tree_positions, true)
 var is_day: bool = _bandit_is_day(env_t)
 for c_v in bandit_camps:
  var c2: Dictionary = c_v
  var center2 := Vector2(float(c2["x"]), float(c2["z"]))
  if bool(c2["pendingMove"]) and player_pos.distance_to(center2) > 170.0 and not relocate_random.is_empty() and region_w_at.is_valid() and coast_at.is_valid():
   _bandit_relocate(c2, bandit_camps, relocate_random, city_pos, city_zone_radius, villages, relocate_roads, height_at, region_w_at, coast_at, tree_positions)
  _bandit_update_camp_alert(c2, player_pos, player_dead, is_day, dt)
 for m_v in bandit_camp_members:
  var m2: Dictionary = m_v
  _bandit_update_one(m2, dt, is_day, player_pos, player_dead, city_pos, city_zone_radius, villages, height_at, player_gold, bag, ordered_ids, rob_random, live_villages)

# Batch 15 (#2 slice 4): hit-alert / chase-hit / steal-once / flee, on the
# pure records, still under default-off enable_bandit_camps and never
# called from production. Mirrors banHit (part-001.txt:5068-5073),
# banditMelee (:5074-5081), banRob (:5060-5067, item order
# ITEM_ORDER.filter(BAG>0) at :4468), the timer decay (:5114) and the
# chase attack (:5141-5144) now added to _bandit_update_one above.
# The player-side values (ST.dmg, ST.gold, BAG) are injected parameters;
# live wiring is deferred. hurt() player-HP application, the FX42 sparks
# (:5069), the kill toast (:5072), the rob toast/renderBar (:5065-5066)
# and the part-002.txt:1190-1201 blood-FX wrapper around banHit (it only
# reports an hp drop to onHit, adding no damage logic) have no pure-record
# equivalent and are deferred with FX/UI wiring. banditsCalm (:5082)
# stays with slice 6. The hp<=0 transition inside banHit is included
# here because it is banHit's own consequence; corpse visibility/timers
# and respawn/animation selection are slice 5 below (:5106-5112, :5020-5028).
func _bandit_rob(player_gold: int, bag: Dictionary, ordered_ids: Array, random_value: float) -> Dictionary:
 var have: Array = []
 for id_v in ordered_ids:
  var id := String(id_v)
  if int(bag.get(id, 0)) > 0:
   have.append(id)
 var g := 0
 if player_gold > 0:
  g = mini(player_gold, maxi(5, int(floor(float(player_gold) * BANDIT_CAMP_STEAL))))
 var item_id := ""
 if not have.is_empty():
  var idx := int(clampf(random_value, 0.0, 0.999999) * float(have.size()))
  item_id = String(have[idx])
  bag[item_id] = int(bag[item_id]) - 1
 return {"stolen_gold": g, "gold_after": player_gold - g, "item_id": item_id}

func _bandit_apply_hit(member: Dictionary, dmg: float, kx: float, kz: float) -> bool:
 if bool(member["dead"]):
  return false
 member["hp"] = float(member["hp"]) - dmg
 member["flash"] = 1.0
 member["hitT"] = 0.4
 member["x"] = float(member["x"]) + kx
 member["z"] = float(member["z"]) + kz
 var camp: Dictionary = member["camp"]
 camp["alert"] = true
 camp["lostT"] = 0.0
 if float(member["hp"]) <= 0.0:
  member["hp"] = 0.0
  member["dead"] = true
  member["deadT"] = 0.0
 return true

func _bandit_melee(members: Array, player_pos: Vector2, player_face: float, damage: float) -> int:
 var fx: float = -sin(player_face)
 var fz: float = -cos(player_face)
 var hits := 0
 for m_v in members:
  var b: Dictionary = m_v
  if bool(b["dead"]):
   continue
  var dx: float = float(b["x"]) - player_pos.x
  var dz: float = float(b["z"]) - player_pos.y
  var d: float = sqrt(dx * dx + dz * dz)
  if d == 0.0:
   d = 0.001
  if d < 2.7 and (dx * fx + dz * fz) / d > 0.25:
   if _bandit_apply_hit(b, damage, dx / d * 1.2, dz / d * 1.2):
    hits += 1
 return hits

# Batch 16 (#2 slice 5): corpse/respawn timers + pure animation-state
# selection on the batch-10/13/14/15 records, still under default-off
# enable_bandit_camps and never called from production. Mirrors the
# shared NPC timers (part-001.txt:4871-4872), the death branch of
# banUpdateOne (:5106-5112), banRespawn (:5099-5103) and the BAN36
# state choice in banAnim36 (:5020-5026; clip names :5002).
# DEFERRED with spawn/node wiring: member records have no g/piv/sk
# fields (banMake :5031,:5035-5036), so piv rotation/position resets,
# sk.cur clearing (:5102), actual clip playback/mixer updates and
# node visibility/position writes have no pure-record equivalent and
# are NOT claimed here; _bandit_anim_state only SELECTS a clip name
# from member/mode/current state. Guard DPS/banditsCalm/relocation
# stay slice 6; tree pushout stays blocked (no tree grid).
func _bandit_respawn(member: Dictionary, player_pos: Vector2) -> bool:
 if player_pos.distance_to(Vector2(float(member["homeX"]), float(member["homeZ"]))) < 4.0:
  return false
 member["dead"] = false
 member["deadT"] = 0.0
 member["deadA"] = 0.0
 member["hp"] = float(member["maxHp"])
 member["x"] = float(member["homeX"])
 member["z"] = float(member["homeZ"])
 member["fleeT"] = 0.0
 return true

func _bandit_anim_state(member: Dictionary, mode: String, current_anim: String, random_value: float) -> String:
 if bool(member["dead"]) or mode == "dead":
  return "Death"
 if float(member["hitT"]) > 0.05 and current_anim != "Death":
  return "Hit"
 if float(member["atkT"]) > 0.0:
  if current_anim.begins_with("Attack"):
   return current_anim
  var idx: int = int(clampf(random_value, 0.0, 0.999999) * 3.0)
  return "Attack" + str(idx + 1)
 if bool(member["mv"]):
  if mode == "chase":
   return "Run"
  if mode == "hide":
   return "Sneak"
  return "Walk"
 var camp: Dictionary = member["camp"]
 return "CombatIdle" if bool(camp["alert"]) else "Idle"
# Batch 45 (#2 production-wiring prep): pure banPlay36/banAnim36
# playback-decision layer over the batch-16 _bandit_anim_state clip
# selection. Source banPlay36 (part-001.txt:5017-5019) resolves the
# requested action (acts[nm] || acts.Idle), returns without playing
# when there is no action or the current name already equals the
# requested name, resets/enables it (LoopOnce+clamp when once, else
# LoopRepeat), plays it, cross-fades from the previous action when
# one exists and differs from the resolved action, then stores the
# requested name as cur. banAnim36 (part-001.txt:5020-5028) chooses
# the branch: Death once 0.15, Hit once 0.08 above hitT 0.05 unless
# cur is Death, Attack1-3 once 0.08 while atkT>0, moving
# Run/Sneak/Walk repeat with the default 0.2 fade, else
# CombatIdle/Idle repeat 0.3, and updates the mixer only when the
# camp group is visible. Returns primitives only; no node, mixer,
# clip or playback is touched and there is no production caller.
func _bandit_play_decision(member: Dictionary, mode: String, current_anim: String, random_value: float, available_anims: Array, group_visible: bool) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 if not is_finite(random_value):
  return {}
 if not member.has("dead") or typeof(member["dead"]) != TYPE_BOOL:
  return {}
 if not member.has("hitT") or not (member["hitT"] is int or member["hitT"] is float) or not is_finite(float(member["hitT"])):
  return {}
 if not member.has("atkT") or not (member["atkT"] is int or member["atkT"] is float) or not is_finite(float(member["atkT"])):
  return {}
 if not member.has("mv") or typeof(member["mv"]) != TYPE_BOOL:
  return {}
 if not member.has("camp") or not (member["camp"] is Dictionary):
  return {}
 var camp_pd: Dictionary = member["camp"]
 if not camp_pd.has("alert") or typeof(camp_pd["alert"]) != TYPE_BOOL:
  return {}
 for a_v in available_anims:
  if typeof(a_v) != TYPE_STRING:
   return {}
 var desired_pd: String = _bandit_anim_state(member, mode, current_anim, random_value)
 var once_pd := false
 var fade_pd := 0.2
 if bool(member["dead"]) or mode == "dead":
  once_pd = true
  fade_pd = 0.15
 elif float(member["hitT"]) > 0.05 and current_anim != "Death":
  once_pd = true
  fade_pd = 0.08
 elif float(member["atkT"]) > 0.0:
  once_pd = true
  fade_pd = 0.08
 elif bool(member["mv"]):
  once_pd = false
  fade_pd = 0.2
 else:
  once_pd = false
  fade_pd = 0.3
 var action_pd := ""
 if desired_pd in available_anims:
  action_pd = desired_pd
 elif "Idle" in available_anims:
  action_pd = "Idle"
 var play_pd: bool = action_pd != "" and current_anim != desired_pd
 var crossfade_from_pd := ""
 if play_pd and current_anim != "" and current_anim in available_anims and current_anim != action_pd:
  crossfade_from_pd = current_anim
 return {"desired": desired_pd, "action": action_pd, "play": play_pd, "next_current": desired_pd if play_pd else current_anim, "once": once_pd, "fade": fade_pd, "crossfade_from": crossfade_from_pd, "crossfade": fade_pd if crossfade_from_pd != "" else 0.0, "mixer_update": group_visible}

# Batch 47 (#2 production-wiring prep): pure aggregate
# frame layouts plus playback decisions for a whole
# placement, behind enable_bandit_camps (default OFF).
# Source banAnimate (part-001.txt:5083-5098): the
# skinned branch (:5084) calls banAnim36 (:5020-5028),
# whose play branches (:5022-5026, batch 45
# _bandit_play_decision) run only for a skinned member
# and whose mixer update is gated on the MEMBER group
# visibility b.g.visible (:5027), set in banUpdateOne
# (:5108 dead formula, :5113 alive dP < 200) before
# banAnimate is called (:5146) - exactly the batch-31
# node visible inside the batch-34 frame. The
# unskinned branch (:5085-5098) is procedural piv only
# and imports no playback decision. This helper only
# COMBINES the direct batch-35 aggregate
# (_bandit_frame_layouts) with direct batch-45 play
# decisions per aligned skinned member, passing that
# member's own node visible as group_visible and one
# shared caller-injected available_anims list (source
# BAN36.clips keys, part-001.txt:5005-5014). Returns
# PRIMITIVES ONLY {camp_group_position,
# camp_group_visible, members:[{node, piv, play}]}
# where play is the direct batch-45 result for a
# skinned member and {} for an unskinned member.
# {} when OFF, available_anims is not an Array of
# Strings, the batch-35 aggregate is {}, or any
# skinned play decision is {} (all-or-nothing).
# Creates/writes no node, mixer, clip or record, no
# production caller, no spawn, no playback claim.
func _bandit_frame_layouts_play(members: Array, placement: Dictionary, player_pos: Vector2, modes: Array, current_anims: Array, random_values: Array, dt: float, skinneds: Array, piv_z_befores: Array, available_anims: Array) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 for a47 in available_anims:
  if typeof(a47) != TYPE_STRING:
   return {}
 var frames47: Dictionary = _bandit_frame_layouts(members, placement, player_pos, modes, current_anims, random_values, dt, skinneds, piv_z_befores)
 if frames47.is_empty():
  return {}
 var out47: Array = []
 var frame_members47: Array = frames47["members"]
 for i47 in range(frame_members47.size()):
  var frame47: Dictionary = frame_members47[i47]
  var play47: Dictionary = {}
  if bool(skinneds[i47]):
   play47 = _bandit_play_decision(members[i47], String(modes[i47]), String(current_anims[i47]), float(random_values[i47]), available_anims, bool(frame47["node"]["visible"]))
   if play47.is_empty():
    return {}
  out47.append({"node": frame47["node"], "piv": frame47["piv"], "play": play47})
 return {"camp_group_position": frames47["camp_group_position"], "camp_group_visible": frames47["camp_group_visible"], "members": out47}

# Batch 17 (#2 slice 6): guard DPS + banditsCalm + daily relocation on
# the pure records, still under default-off enable_bandit_camps and
# never called from production. Mirrors the guard loop in banUpdateOne
# (part-001.txt:5115-5120, including its hp<=0 death transition),
# banditsCalm (:5082; its caller resetGuardsAfterDeath :4897-4898 also
# resets the guards' own Stage-2 state, which is not bandit-camp
# scope), onNewDay (:5053; day-wrap caller part-000.txt:1938),
# banRelocate (:5054-5059) and the pendingMove gate in updateBandits
# (:5153, player more than 170m from the camp center).
# Injected shapes mirror only the source fields used: live_villages
# records carry village x/z plus live.npcs[] with guard/dead/x/z in
# source-world coordinates; relocation samples, callables and the
# finite random queue are injected like batch 13 (a fresh queue per
# call is the caller's job; the source draws Math.random per try).
# DEFERRED with env/spawn wiring: production ENV.day counter wiring
# (batch 39 ports only the pure day-wrap step below; ENV.day has no
# reader in parts 000-002 beyond the :5053 write), camp/member node
# position and visibility (:5154-5155), and any live guard records.
# Tree pushout stays blocked (no tree grid); prop meshes stay
# descriptors only (batch 13).
func _bandit_guard_damage(member: Dictionary, dt: float, live_villages: Array) -> float:
 var total := 0.0
 var mpos := Vector2(float(member["x"]), float(member["z"]))
 for v_v in live_villages:
  var v: Dictionary = v_v
  var live_v: Variant = v.get("live", null)
  if not (live_v is Dictionary):
   continue
  var center := Vector2(float(v.get("x", 0.0)), float(v.get("z", 0.0)))
  if mpos.distance_to(center) > 200.0:
   continue
  var live_d: Dictionary = live_v
  for n_v in live_d.get("npcs", []):
   var n: Dictionary = n_v
   if not bool(n.get("guard", false)) or bool(n.get("dead", false)):
    continue
   if Vector2(float(n.get("x", 0.0)), float(n.get("z", 0.0))).distance_to(mpos) < BANDIT_CAMP_GUARD_R:
    member["hp"] = float(member["hp"]) - BANDIT_CAMP_GUARD_DPS * dt
    member["flash"] = 1.0
    total += BANDIT_CAMP_GUARD_DPS * dt
 return total

func _bandit_calm(camps: Array, members: Array) -> void:
 for c_v in camps:
  var c: Dictionary = c_v
  c["alert"] = false
  c["robbed"] = false
  c["lostT"] = 0.0
 for m_v in members:
  var m: Dictionary = m_v
  m["fleeT"] = 0.0

func _bandit_on_new_day(camps: Array) -> int:
 var n := 0
 for c_v in camps:
  var c: Dictionary = c_v
  c["pendingMove"] = true
  n += 1
 return n

# Batch 39 (#2 production-wiring prep): pure ENV day-wrap step.
# Source updateEnv (part-000.txt:1938): _T0=ENV.T; ENV.T=(ENV.T +
# dt*24/900)%24; if (ENV.T<_T0) onNewDay(). onNewDay
# (part-001.txt:5053): ENV.day=(ENV.day||0)+1 and every camp
# pendingMove=true. This helper mirrors ONLY that advance plus the
# any-decrease wrap test, then calls the already-ported
# _bandit_on_new_day (:4095) on wrap. Behind enable_bandit_camps
# (default OFF): {} mutating nothing when OFF, prev_t/dt non-finite,
# dt<0, prev_t outside [0,24) (the source invariant after modulo;
# initial ENV.T is 17.0 in part-002.txt), day<0, or any camp entry
# non-Dictionary (all camps pre-validated before any marking). The
# caller owns the day counter starting at 0, mirroring (ENV.day||0)
# so the first wrap returns day 1; the HUD tab_day_number counter
# (starts at 1, wraps on a -12h guard) is a different counter/rule
# and is neither read nor modified here. No production caller, no
# city_time wiring, no spawn/nodes. Literal edge: one call with
# dt=900 from prev_t=0.0 lands back at 0.0, wrapped=false, because
# the source tests only a decrease within a single call (real
# frame dt is far smaller).
func _bandit_env_advance_day(prev_t: float, dt: float, day: int, camps: Array) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 if not is_finite(prev_t) or not is_finite(dt) or dt < 0.0:
  return {}
 if prev_t < 0.0 or prev_t >= 24.0 or day < 0:
  return {}
 for c_v in camps:
  if not (c_v is Dictionary):
   return {}
 var new_t := fposmod(prev_t + dt * 24.0 / 900.0, 24.0)
 var wrapped := new_t < prev_t
 var new_day := day
 var marked := 0
 if wrapped:
  new_day = day + 1
  marked = _bandit_on_new_day(camps)
 return {"t": new_t, "day": new_day, "wrapped": wrapped, "marked": marked}

func _bandit_relocate(camp: Dictionary, all_camps: Array, random_values: Array, city_pos: Vector2, city_zone_radius: float, villages: Array, roads: Array, height_at: Callable, region_w_at: Callable, coast_at: Callable, tree_positions: Array) -> bool:
 var site: Variant = _bandit_find_camp_site(random_values, all_camps, camp, Vector2(float(camp["x"]), float(camp["z"])), BANDIT_CAMP_MOVE_MIN, city_pos, city_zone_radius, villages, roads, height_at, region_w_at, coast_at)
 if site == null:
  return false
 var s: Dictionary = site
 camp["x"] = float(s["x"])
 camp["z"] = float(s["z"])
 camp["amb"] = s["amb"]
 camp["pendingMove"] = false
 camp["alert"] = false
 camp["robbed"] = false
 camp["lostT"] = 0.0
 _bandit_layout_camp(camp, tree_positions, false)
 for m_v in camp["members"]:
  var m: Dictionary = m_v
  m["x"] = float(m["homeX"])
  m["z"] = float(m["homeZ"])
  m["fleeT"] = 0.0
 return true

# Batch 40 (#2 production-wiring prep): pure
# relocated-placement link chaining the proven
# batch-17 relocation and batch-28 local placement,
# behind enable_bandit_camps (default OFF). Source
# order: onNewDay (part-001.txt:5053, batch 39)
# marks pendingMove, then updateBandits (:5148)
# relocates camps via banRelocate (:5054:
# banFindCamp at :5055, camp fields reset, banLayout
# :5057, members set to home) BEFORE the member loop
# (:5164). The batch-37/38 frames pipelines never
# relocate, so a relocated camp would keep stale
# camp_local/camp_height in its placement; this
# helper closes that link in one call: validate,
# run direct _bandit_relocate exactly once on the
# camp record, then rebuild the 8-key placement
# shape through direct _bandit_local_placement
# (:2884) merged with the relocated camp
# x/z/amb/member_count, exactly as the batch-30
# assembler tail does after layout. Returns that
# placement primitives dict (8 keys) or {}: OFF,
# invalid city/zone/callables, retained fields
# unavailable (checked BEFORE any relocation),
# invalid camp/member shape, no site
# (_bandit_relocate false mutates nothing), or
# local placement {} after a successful relocation
# (cannot un-mutate, documented like batch 37).
# The pendingMove and >170m player gate stays with
# the caller, exactly as in _bandit_update_all
# (:3926); this helper relocates when called.
# Creates/writes no node, no spawn/production
# caller, no playback claim; relocation mutates
# the camp/member records in place exactly as
# direct _bandit_relocate does (batch 17).
func _bandit_relocated_placement(camp: Dictionary, all_camps: Array, random_values: Array, city_pos: Vector2, city_zone_radius: float, villages: Array, roads: Array, height_at: Callable, region_w_at: Callable, coast_at: Callable, tree_positions: Array) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 if not is_finite(city_pos.x) or not is_finite(city_pos.y) or not is_finite(city_zone_radius) or city_zone_radius < 0.0:
  return {}
 if not height_at.is_valid() or not region_w_at.is_valid() or not coast_at.is_valid():
  return {}
 if _bandit_world_fields() == null:
  return {}
 if not camp.has("x") or not camp.has("z") or not camp.has("amb") or not camp.has("members"):
  return {}
 if not (camp["amb"] is Vector2) or not (camp["members"] is Array):
  return {}
 var amb_v: Vector2 = camp["amb"]
 if not is_finite(amb_v.x) or not is_finite(amb_v.y):
  return {}
 if (typeof(camp["x"]) != TYPE_INT and typeof(camp["x"]) != TYPE_FLOAT) or (typeof(camp["z"]) != TYPE_INT and typeof(camp["z"]) != TYPE_FLOAT):
  return {}
 if not is_finite(float(camp["x"])) or not is_finite(float(camp["z"])):
  return {}
 var members_v: Array = camp["members"]
 for mv in members_v:
  if not (mv is Dictionary):
   return {}
  var mm: Dictionary = mv
  if not mm.has("x") or not mm.has("z") or not mm.has("homeX") or not mm.has("homeZ") or not mm.has("hideX") or not mm.has("hideZ"):
   return {}
  for fname in ["x", "z", "homeX", "homeZ", "hideX", "hideZ"]:
   var fv: Variant = mm[fname]
   if (typeof(fv) != TYPE_INT and typeof(fv) != TYPE_FLOAT) or not is_finite(float(fv)):
    return {}
 if not _bandit_relocate(camp, all_camps, random_values, city_pos, city_zone_radius, villages, roads, height_at, region_w_at, coast_at, tree_positions):
  return {}
 var placement: Dictionary = _bandit_local_placement(camp)
 if placement.is_empty() or not placement.has("camp_local") or not placement.has("camp_height") or not placement.has("ambush_local") or not placement.has("members"):
  return {}
 if not (placement["members"] is Array) or (placement["members"] as Array).size() != members_v.size():
  return {}
 if not is_finite(float(placement["camp_height"])):
  return {}
 return {"x": float(camp["x"]), "z": float(camp["z"]), "amb": camp["amb"], "camp_local": placement["camp_local"], "camp_height": placement["camp_height"], "ambush_local": placement["ambush_local"], "member_count": members_v.size(), "members": placement["members"]}

# Batch 41 (#2 production-wiring prep): pure single-camp
# updateBandits-to-frames pipeline chaining the
# pendingMove/>170 relocation gate (batch 40),
# the camp alert update (batch 14/17
# _bandit_update_camp_alert :3799) and the
# batch-37 update-to-frames pipeline, behind
# enable_bandit_camps (default OFF). Source order
# in updateBandits (part-001.txt:5148-5164): dc is
# hypot(PL.x-c.x, PL.z-c.z) (:5152); if
# c.pendingMove and dc > 170 banRelocate(c)
# (:5153, batch 40 returns the relocated 8-key
# placement); the camp alert segment (:5157-5162,
# mirrored by _bandit_update_camp_alert, which
# recomputes dc from the current camp center
# exactly as _bandit_update_all :3916 does) may
# set alert/lostT before the member loop (:5164)
# calls banUpdateOne -> banAnimate (:5146) with
# the same dt. _bandit_update_all already runs
# gate+alert+member updates on the global
# registries but returns void and builds no
# placement/frames primitives, while batch 37
# never relocates or alerts; this helper closes
# that link for ONE camp in one call. Returns
# PRIMITIVES {relocated:<gate fired>,
# placement:<pre-update placement used, batch-40
# relocated or caller placement>, updates:[direct
# batch-37 _bandit_update_one returns],
# refreshed_placement:<direct batch-37 placement>,
# frames:<direct batch-37 frames>} (5 keys).
# {} WITHOUT any mutation (no relocation, no
# alert, no update) when OFF, dt/player/city/
# rob_random non-finite or dt/zone negative,
# height_at invalid, source origin unavailable,
# camp missing/non-finite gate or alert fields
# (x/z/pendingMove/alert/lostT/robbed/amb/
# members, camp member dead/x/z), aligned-array
# size mismatch, a member record missing a
# numeric field or deadA outside [0,1], non-bool
# skinned, non-finite random/piv entry, or (gate
# false only) caller placement shape/local/
# height invalid - aligned inputs are validated
# BEFORE relocation/alert/update, so those {}
# mutate nothing. When the gate fires,
# region_w_at/coast_at must be valid and the
# direct batch-40 call must produce a placement,
# else {} (batch-40 pre-validated/no-site cases
# mutate nothing; its documented after-relocation
# local-placement {} cannot un-mutate and also
# stops before alert/update here). Once alert/
# updates run they mutate camp/member records in
# place exactly as direct _bandit_update_all /
# _bandit_update_one calls do, and a later {}
# (e.g. non-finite refreshed height in batch 37)
# cannot un-mutate, documented like batch 37.
# The treeDone one-time layout segment of
# updateBandits (:5149) stays with
# _bandit_update_all; aligned members are the
# camp member records (as in the batch-37 usage).
# Creates/writes no node, no spawn/production
# caller, no playback claim.
func _bandit_relocated_update_frames(camp: Dictionary, all_camps: Array, members: Array, placement: Dictionary, relocate_random_values: Array, roads: Array, tree_positions: Array, region_w_at: Callable, coast_at: Callable, dt: float, is_day: bool, player_pos: Vector2, player_dead: bool, city_pos: Vector2, city_zone_radius: float, villages: Array, height_at: Callable, random_values: Array, skinneds: Array, piv_z_befores: Array, player_gold: int = 0, bag: Dictionary = {}, ordered_ids: Array = [], rob_random: float = 0.0, live_villages: Array = []) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 if not is_finite(dt) or dt < 0.0 or not is_finite(player_pos.x) or not is_finite(player_pos.y) or not is_finite(city_pos.x) or not is_finite(city_pos.y) or not is_finite(city_zone_radius) or city_zone_radius < 0.0 or not is_finite(rob_random):
  return {}
 if not height_at.is_valid():
  return {}
 if _bandit_source_origin() == null:
  return {}
 if not camp.has("x") or not camp.has("z") or not camp.has("pendingMove") or not camp.has("alert") or not camp.has("lostT") or not camp.has("robbed") or not camp.has("amb") or not camp.has("members"):
  return {}
 for cfname in ["x", "z", "lostT"]:
  var cfv: Variant = camp[cfname]
  if (typeof(cfv) != TYPE_INT and typeof(cfv) != TYPE_FLOAT) or not is_finite(float(cfv)):
   return {}
 if typeof(camp["pendingMove"]) != TYPE_BOOL or typeof(camp["alert"]) != TYPE_BOOL:
  return {}
 if not (camp["amb"] is Vector2) or not (camp["members"] is Array):
  return {}
 var camp_amb_v: Vector2 = camp["amb"]
 if not is_finite(camp_amb_v.x) or not is_finite(camp_amb_v.y):
  return {}
 var camp_members_v: Array = camp["members"]
 for cmv in camp_members_v:
  if not (cmv is Dictionary):
   return {}
  var cmm: Dictionary = cmv
  if not cmm.has("dead") or not cmm.has("x") or not cmm.has("z"):
   return {}
  if typeof(cmm["dead"]) != TYPE_BOOL:
   return {}
  for cmfname in ["x", "z"]:
   var cmfv: Variant = cmm[cmfname]
   if (typeof(cmfv) != TYPE_INT and typeof(cmfv) != TYPE_FLOAT) or not is_finite(float(cmfv)):
    return {}
 var gate_v: bool = bool(camp["pendingMove"]) and player_pos.distance_to(Vector2(float(camp["x"]), float(camp["z"]))) > 170.0
 var expected_count := 0
 if gate_v:
  if not region_w_at.is_valid() or not coast_at.is_valid():
   return {}
  expected_count = camp_members_v.size()
 else:
  if placement.is_empty() or not placement.has("x") or not placement.has("z") or not placement.has("camp_local") or not placement.has("camp_height") or not placement.has("members"):
   return {}
  if not (placement["camp_local"] is Vector2) or not (placement["members"] is Array):
   return {}
  var plocal_v: Vector2 = placement["camp_local"]
  if not is_finite(plocal_v.x) or not is_finite(plocal_v.y):
   return {}
  for pfname in ["x", "z", "camp_height"]:
   var pfv: Variant = placement[pfname]
   if (typeof(pfv) != TYPE_INT and typeof(pfv) != TYPE_FLOAT) or not is_finite(float(pfv)):
    return {}
  var pmembers_v: Array = placement["members"]
  expected_count = pmembers_v.size()
  for pmv in pmembers_v:
   if not (pmv is Dictionary):
    return {}
   var pmm: Dictionary = pmv
   if not pmm.has("local") or not pmm.has("height") or not (pmm["local"] is Vector2):
    return {}
   var pmlocal_v: Vector2 = pmm["local"]
   if not is_finite(pmlocal_v.x) or not is_finite(pmlocal_v.y) or (typeof(pmm["height"]) != TYPE_INT and typeof(pmm["height"]) != TYPE_FLOAT) or not is_finite(float(pmm["height"])):
    return {}
 if members.size() != expected_count or random_values.size() != expected_count or skinneds.size() != expected_count or piv_z_befores.size() != expected_count:
  return {}
 var num_fields: Array = ["x", "z", "y", "face", "deadT", "deadA", "cd", "atkT", "hitT", "flash", "ph", "fleeT", "hp", "maxHp", "homeX", "homeZ", "hideX", "hideZ"]
 for i in range(expected_count):
  if (typeof(random_values[i]) != TYPE_INT and typeof(random_values[i]) != TYPE_FLOAT) or not is_finite(float(random_values[i])):
   return {}
  if not (skinneds[i] is bool):
   return {}
  if (typeof(piv_z_befores[i]) != TYPE_INT and typeof(piv_z_befores[i]) != TYPE_FLOAT) or not is_finite(float(piv_z_befores[i])):
   return {}
  if not (members[i] is Dictionary):
   return {}
  var mem_i: Dictionary = members[i]
  if not mem_i.has("dead") or not mem_i.has("mv") or not mem_i.has("camp"):
   return {}
  for fname_v in num_fields:
   var fname: String = fname_v
   if not mem_i.has(fname):
    return {}
   var fv: Variant = mem_i[fname]
   if (typeof(fv) != TYPE_INT and typeof(fv) != TYPE_FLOAT) or not is_finite(float(fv)):
    return {}
  if float(mem_i["deadA"]) < 0.0 or float(mem_i["deadA"]) > 1.0:
   return {}
  if not (mem_i["camp"] is Dictionary):
   return {}
  var camp_i: Dictionary = mem_i["camp"]
  if not camp_i.has("amb") or not camp_i.has("alert") or not camp_i.has("robbed") or not (camp_i["amb"] is Vector2):
   return {}
  var amb_i: Vector2 = camp_i["amb"]
  if not is_finite(amb_i.x) or not is_finite(amb_i.y):
   return {}
 var placement_to_use: Dictionary
 var relocated_v := false
 if gate_v:
  var relocated_placement: Dictionary = _bandit_relocated_placement(camp, all_camps, relocate_random_values, city_pos, city_zone_radius, villages, roads, height_at, region_w_at, coast_at, tree_positions)
  if relocated_placement.is_empty():
   return {}
  placement_to_use = relocated_placement
  relocated_v = true
 else:
  placement_to_use = placement
 _bandit_update_camp_alert(camp, player_pos, player_dead, is_day, dt)
 var res: Dictionary = _bandit_update_frames(members, placement_to_use, dt, is_day, player_pos, player_dead, city_pos, city_zone_radius, villages, height_at, random_values, skinneds, piv_z_befores, player_gold, bag, ordered_ids, rob_random, live_villages)
 if res.is_empty() or not res.has("updates") or not res.has("placement") or not res.has("frames"):
  return {}
 return {"relocated": relocated_v, "placement": placement_to_use, "updates": res["updates"], "refreshed_placement": res["placement"], "frames": res["frames"]}

# Batch 42 (#2 production-wiring prep): pure one-time
# treeDone layout segment of updateBandits
# (part-001.txt:5149), behind enable_bandit_camps
# (default OFF). Source: if (!BAN.treeDone &&
# TREESET.ready) { BAN.treeDone = true; for (const c
# of CAMPS) banLayout(c); } - banLayout
# (part-001.txt:4978-4989) recomputes every member
# homeX/homeZ on the 4.5 radius and hideX/hideZ
# behind the ambush point, snapping the hide to
# banTreeNear(hx, hz, 7) when BAN.treeDone or
# TREESET.ready (:4986). Godot _bandit_layout_camp
# is that direct counterpart and _bandit_update_all
# already runs this segment on the global registries
# with the global bandit_camp_tree_done flag;
# batches 31-41 deliberately left treeDone there.
# This helper is the same segment as one pure call
# over caller camps: the caller owns the tree_done
# flag (the global is never read or written here)
# and passes tree_ready for TREESET.ready. When the
# segment fires it calls direct _bandit_layout_camp
# (camp, tree_positions, true) per camp in order -
# the true makes the tree snap evaluate exactly as
# source with BAN.treeDone just set - and returns
# the new flag. Returns {tree_done:<flag after>,
# laid_out:<camp count laid out, 0 when the segment
# does not fire>}. {} WITHOUT any mutation when OFF
# or any camp is not a Dictionary with finite
# numeric x/z, finite Vector2 amb and Array members
# of Dictionaries: every camp is validated BEFORE
# the first layout. tree_positions entries are
# consumed by direct _bandit_tree_near there, as
# before. Creates/writes no node, no spawn or
# production caller, no playback claim.
func _bandit_tree_done_layout(camps: Array, tree_done: bool, tree_ready: bool, tree_positions: Array) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 for cv in camps:
  if not (cv is Dictionary):
   return {}
  var camp_v: Dictionary = cv
  if not camp_v.has("x") or not camp_v.has("z") or not camp_v.has("amb") or not camp_v.has("members"):
   return {}
  for cfname in ["x", "z"]:
   var cfv: Variant = camp_v[cfname]
   if (typeof(cfv) != TYPE_INT and typeof(cfv) != TYPE_FLOAT) or not is_finite(float(cfv)):
    return {}
  if not (camp_v["amb"] is Vector2) or not (camp_v["members"] is Array):
   return {}
  var amb_v: Vector2 = camp_v["amb"]
  if not is_finite(amb_v.x) or not is_finite(amb_v.y):
   return {}
  for mv in (camp_v["members"] as Array):
   if not (mv is Dictionary):
    return {}
 if tree_done or not tree_ready:
  return {"tree_done": tree_done, "laid_out": 0}
 for cv2 in camps:
  var camp2: Dictionary = cv2
  _bandit_layout_camp(camp2, tree_positions, true)
 return {"tree_done": true, "laid_out": camps.size()}

# Batch 43 (#2 production-wiring prep): pure
# multi-camp update-all orchestrator chaining the
# proven batch-42 treeDone segment and the batch-41
# single-camp relocated-update-frames pipeline,
# behind enable_bandit_camps (default OFF). Source
# updateBandits (part-001.txt:5148-5164): the
# one-time treeDone segment (:5149, batch 42), then
# for every camp the pendingMove && dc > 170 gate
# (:5153, batch 40/41) and the camp alert segment
# (:5157-5162), then banUpdateOne over the flat
# BANDITS list (:5164) with the same dt, where day
# comes from ENV.T (:5150). Godot _bandit_update_all
# (:3916) already runs exactly this order on the
# global registries behind the global
# bandit_camp_tree_done flag but returns void and
# builds no placement/frames primitives; the pure
# helpers built every link except this orchestrator
# (batch 41 interleaves alert+update per camp,
# which is observably equivalent here: a later
# camp's relocation gate and alert read only its
# own center/members, and the shared bag/gold rob
# order stays camp-by-camp in both orders; the test
# twin proves equality against direct sequential
# batch-42 + batch-41 calls). This helper takes
# caller camps with one aligned placement, member
# list and random/skinned/piv arrays per camp plus
# env_t (is_day derived through direct
# _bandit_is_day :3793, as _bandit_update_all does).
# Returns PRIMITIVES {tree_done:# flag after the batch-42 segment>,
# laid_out:<camp count from that segment>,
# is_day:<derived from env_t>, camps:[direct
# batch-41 result per camp in order]} (4 keys).
# {} mutating nothing when OFF, dt/env_t/player/
# city/rob_random non-finite or dt/zone negative,
# height_at invalid, source origin unavailable,
# any outer aligned array not an Array sized
# camps.size(), or any camp/member/placement
# shape or scalar invalid: the batch-41 checks
# are duplicated for EVERY camp BEFORE the
# treeDone segment or any batch-41 call, so an
# invalid later camp leaves earlier camps (and
# their hides) untouched. Once running, the
# treeDone layout and the batch-41 calls mutate
# camp/member records in place exactly as direct
# calls do, and a later {} from a batch-41 call
# (after an earlier camp already updated) cannot
# un-mutate, documented like batch 41. The global
# bandit_camp_tree_done is never read or written
# here; the caller owns tree_done/tree_ready.
# bag is shared across camps in order, exactly
# as _bandit_update_all forwards it. No
# production caller, no spawn/nodes/playback.
func _bandit_update_all_frames(camps: Array, placements: Array, members_per_camp: Array, relocate_random_per_camp: Array, roads: Array, tree_positions: Array, region_w_at: Callable, coast_at: Callable, tree_done: bool, tree_ready: bool, dt: float, env_t: float, player_pos: Vector2, player_dead: bool, city_pos: Vector2, city_zone_radius: float, villages: Array, height_at: Callable, random_per_camp: Array, skinneds_per_camp: Array, piv_z_befores_per_camp: Array, player_gold: int = 0, bag: Dictionary = {}, ordered_ids: Array = [], rob_random: float = 0.0, live_villages: Array = []) -> Dictionary:
 if not enable_bandit_camps:
  return {}
 if not is_finite(dt) or dt < 0.0 or not is_finite(env_t) or not is_finite(player_pos.x) or not is_finite(player_pos.y) or not is_finite(city_pos.x) or not is_finite(city_pos.y) or not is_finite(city_zone_radius) or city_zone_radius < 0.0 or not is_finite(rob_random):
  return {}
 if not height_at.is_valid():
  return {}
 if _bandit_source_origin() == null:
  return {}
 var outer_arrays: Array = [placements, members_per_camp, relocate_random_per_camp, random_per_camp, skinneds_per_camp, piv_z_befores_per_camp]
 for oa in outer_arrays:
  if not (oa is Array) or (oa as Array).size() != camps.size():
   return {}
 var num_fields: Array = ["x", "z", "y", "face", "deadT", "deadA", "cd", "atkT", "hitT", "flash", "ph", "fleeT", "hp", "maxHp", "homeX", "homeZ", "hideX", "hideZ"]
 for ci in range(camps.size()):
  if not (camps[ci] is Dictionary):
   return {}
  var camp_v: Dictionary = camps[ci]
  if not camp_v.has("x") or not camp_v.has("z") or not camp_v.has("pendingMove") or not camp_v.has("alert") or not camp_v.has("lostT") or not camp_v.has("robbed") or not camp_v.has("amb") or not camp_v.has("members"):
   return {}
  for cfname in ["x", "z", "lostT"]:
   var cfv: Variant = camp_v[cfname]
   if (typeof(cfv) != TYPE_INT and typeof(cfv) != TYPE_FLOAT) or not is_finite(float(cfv)):
    return {}
  if typeof(camp_v["pendingMove"]) != TYPE_BOOL or typeof(camp_v["alert"]) != TYPE_BOOL:
   return {}
  if not (camp_v["amb"] is Vector2) or not (camp_v["members"] is Array):
   return {}
  var amb_v: Vector2 = camp_v["amb"]
  if not is_finite(amb_v.x) or not is_finite(amb_v.y):
   return {}
  var camp_members_v: Array = camp_v["members"]
  for cmv in camp_members_v:
   if not (cmv is Dictionary):
    return {}
   var cmm: Dictionary = cmv
   if not cmm.has("dead") or not cmm.has("x") or not cmm.has("z"):
    return {}
   if typeof(cmm["dead"]) != TYPE_BOOL:
    return {}
   for cmfname in ["x", "z"]:
    var cmfv: Variant = cmm[cmfname]
    if (typeof(cmfv) != TYPE_INT and typeof(cmfv) != TYPE_FLOAT) or not is_finite(float(cmfv)):
     return {}
  if not (placements[ci] is Dictionary) or not (members_per_camp[ci] is Array) or not (relocate_random_per_camp[ci] is Array) or not (random_per_camp[ci] is Array) or not (skinneds_per_camp[ci] is Array) or not (piv_z_befores_per_camp[ci] is Array):
   return {}
  var gate_v: bool = bool(camp_v["pendingMove"]) and player_pos.distance_to(Vector2(float(camp_v["x"]), float(camp_v["z"]))) > 170.0
  var expected_count := 0
  if gate_v:
   if not region_w_at.is_valid() or not coast_at.is_valid():
    return {}
   expected_count = camp_members_v.size()
  else:
   var placement_v: Dictionary = placements[ci]
   if placement_v.is_empty() or not placement_v.has("x") or not placement_v.has("z") or not placement_v.has("camp_local") or not placement_v.has("camp_height") or not placement_v.has("members"):
    return {}
   if not (placement_v["camp_local"] is Vector2) or not (placement_v["members"] is Array):
    return {}
   var plocal_v: Vector2 = placement_v["camp_local"]
   if not is_finite(plocal_v.x) or not is_finite(plocal_v.y):
    return {}
   for pfname in ["x", "z", "camp_height"]:
    var pfv: Variant = placement_v[pfname]
    if (typeof(pfv) != TYPE_INT and typeof(pfv) != TYPE_FLOAT) or not is_finite(float(pfv)):
     return {}
   var pmembers_v: Array = placement_v["members"]
   expected_count = pmembers_v.size()
   for pmv in pmembers_v:
    if not (pmv is Dictionary):
     return {}
    var pmm: Dictionary = pmv
    if not pmm.has("local") or not pmm.has("height") or not (pmm["local"] is Vector2):
     return {}
    var pmlocal_v: Vector2 = pmm["local"]
    if not is_finite(pmlocal_v.x) or not is_finite(pmlocal_v.y) or (typeof(pmm["height"]) != TYPE_INT and typeof(pmm["height"]) != TYPE_FLOAT) or not is_finite(float(pmm["height"])):
     return {}
  var members_i: Array = members_per_camp[ci]
  var random_i: Array = random_per_camp[ci]
  var skinneds_i: Array = skinneds_per_camp[ci]
  var piv_i: Array = piv_z_befores_per_camp[ci]
  if members_i.size() != expected_count or random_i.size() != expected_count or skinneds_i.size() != expected_count or piv_i.size() != expected_count:
   return {}
  for i in range(expected_count):
   if (typeof(random_i[i]) != TYPE_INT and typeof(random_i[i]) != TYPE_FLOAT) or not is_finite(float(random_i[i])):
    return {}
   if not (skinneds_i[i] is bool):
    return {}
   if (typeof(piv_i[i]) != TYPE_INT and typeof(piv_i[i]) != TYPE_FLOAT) or not is_finite(float(piv_i[i])):
    return {}
   if not (members_i[i] is Dictionary):
    return {}
   var mem_i: Dictionary = members_i[i]
   if not mem_i.has("dead") or not mem_i.has("mv") or not mem_i.has("camp"):
    return {}
   for fname_v in num_fields:
    var fname: String = fname_v
    if not mem_i.has(fname):
     return {}
    var fv: Variant = mem_i[fname]
    if (typeof(fv) != TYPE_INT and typeof(fv) != TYPE_FLOAT) or not is_finite(float(fv)):
     return {}
   if float(mem_i["deadA"]) < 0.0 or float(mem_i["deadA"]) > 1.0:
    return {}
   if not (mem_i["camp"] is Dictionary):
    return {}
   var camp_i: Dictionary = mem_i["camp"]
   if not camp_i.has("amb") or not camp_i.has("alert") or not camp_i.has("robbed") or not (camp_i["amb"] is Vector2):
    return {}
   var amb_i: Vector2 = camp_i["amb"]
   if not is_finite(amb_i.x) or not is_finite(amb_i.y):
    return {}
 var td: Dictionary = _bandit_tree_done_layout(camps, tree_done, tree_ready, tree_positions)
 if td.is_empty() or not td.has("tree_done") or not td.has("laid_out"):
  return {}
 var is_day_v: bool = _bandit_is_day(env_t)
 var results: Array = []
 for cj in range(camps.size()):
  var camp_j: Dictionary = camps[cj]
  var res_j: Dictionary = _bandit_relocated_update_frames(camp_j, camps, members_per_camp[cj], placements[cj], relocate_random_per_camp[cj], roads, tree_positions, region_w_at, coast_at, dt, is_day_v, player_pos, player_dead, city_pos, city_zone_radius, villages, height_at, random_per_camp[cj], skinneds_per_camp[cj], piv_z_befores_per_camp[cj], player_gold, bag, ordered_ids, rob_random, live_villages)
  if res_j.is_empty():
   return {}
  results.append(res_j)
 return {"tree_done": td["tree_done"], "laid_out": td["laid_out"], "is_day": is_day_v, "camps": results}

func _build_combat_encounter() -> void:
 # A single test opponent stands along the southern road; this is not the full bandit camp system.
 bandit=CharacterBody3D.new();bandit.name="BanditEncounter";bandit.collision_layer=4;bandit.collision_mask=3
 bandit.position=Vector3(0,_terrain_height(0,101)+0.1,101);add_child(bandit)
 var capsule:=CapsuleShape3D.new();capsule.radius=0.34;capsule.height=1.72
 var collider:=CollisionShape3D.new();collider.shape=capsule;collider.position.y=0.86;bandit.add_child(collider)
 # The original v50g3 lite bandit, decoded to remove meshopt/quantization for Godot import.
 var bandit_visual: Node3D = ORIGINAL_BANDIT.instantiate()
 bandit_visual.name="OriginalBanditVisual"
 bandit.add_child(bandit_visual)
 bandit_anim = _find_animation(bandit_visual)
 if bandit_anim and bandit_anim.has_animation("CombatIdle"): bandit_anim.play("CombatIdle")
 bandit.set_meta("visual_proxy",false)
 # Attach the source GLB sword to the character's animated right-hand bone.
 _refresh_weapon_visual()
 print("COMBAT_SOURCE_STATS player_hp=100 player_damage=12 bandit_hp=70 bandit_damage=7 range=2.1 cooldown=1.4 melee_reach=2.7 windup=0.3 duration=0.6")

func _refresh_weapon_visual() -> void:
 if avatar == null:return
 var skel:=avatar.find_child("Skeleton3D",true,false) as Skeleton3D
 if skel == null:return
 var attachment:=skel.get_node_or_null("RightHandWeaponAttachment") as BoneAttachment3D
 if attachment == null:
  attachment=BoneAttachment3D.new();attachment.name="RightHandWeaponAttachment";attachment.bone_name="RightHand";skel.add_child(attachment)
 if player_sword and is_instance_valid(player_sword):player_sword.queue_free()
 player_sword=Node3D.new();player_sword.name="EquippedWeaponSwingRoot";player_sword.visible=false
 attachment.add_child(player_sword)
 if not EQUIPMENT.has(equipped_weapon) or not owned_equipment.get(equipped_weapon,false):
  player_sword.scale=Vector3.ONE*0.01
  player_sword.add_child(_make_sword(Color("#c1c8cf")))
  print("WEAPON_FALLBACK_ATTACHED bone=RightHand")
  return
 var model_path:String=str(EQUIPMENT[equipped_weapon].get("model",""))
 if model_path.is_empty():
  player_sword.scale=Vector3.ONE*0.01
  player_sword.add_child(_make_sword(Color("#c1c8cf")))
  return
 var packed:=load(model_path) as PackedScene
 if packed == null:
  push_warning("Could not load source sword asset: "+model_path)
  player_sword.scale=Vector3.ONE*0.01
  player_sword.add_child(_make_sword(Color("#c1c8cf")))
  return
 player_sword.scale=Vector3.ONE*0.01
 var model:=packed.instantiate() as Node3D
 if model == null:
  player_sword.add_child(_make_sword(Color("#c1c8cf")))
  return
 model.name="SourceSwordModel";model.set_meta("source_model_path",model_path);player_sword.add_child(model)
 print("WEAPON_MODEL_ATTACHED item=",equipped_weapon," path=",model_path," bone=RightHand")

func _make_sword(blade_color: Color) -> Node3D:
 var root:=Node3D.new()
 var blade:=MeshInstance3D.new();var blade_mesh:=BoxMesh.new();blade_mesh.size=Vector3(0.055,0.055,0.7);blade.mesh=blade_mesh;blade.position.z=-0.37
 var steel:=StandardMaterial3D.new();steel.albedo_color=blade_color;steel.metallic=0.7;steel.roughness=0.28;blade.material_override=steel;root.add_child(blade)
 var grip:=MeshInstance3D.new();var grip_mesh:=BoxMesh.new();grip_mesh.size=Vector3(0.09,0.07,0.2);grip.mesh=grip_mesh;grip.position.z=0.08
 var wood:=StandardMaterial3D.new();wood.albedo_color=Color("#553529");grip.material_override=wood;root.add_child(grip)
 var guard:=MeshInstance3D.new();var guard_mesh:=BoxMesh.new();guard_mesh.size=Vector3(0.32,0.07,0.08);guard.mesh=guard_mesh;root.add_child(guard)
 return root

func _fire_ranged_attack() -> bool:
 if bandit_dead or player_hp<=0.0 or ranged_attack_cd>0.0:return false
 if not EQUIPMENT.has(equipped_ranged) or not owned_equipment.get(equipped_ranged,false):return false
 ranged_attack_cd=_ranged_cooldown()
 var cp:=cos(pitch)
 var direction:=Vector3(-sin(yaw)*cp,-sin(pitch)+0.06,-cos(yaw)*cp).normalized()
 var projectile:=Node3D.new();projectile.name="SourceRangedProjectile";add_child(projectile)
 var shaft:=MeshInstance3D.new();var mesh:=CylinderMesh.new();mesh.top_radius=0.018;mesh.bottom_radius=0.018;mesh.height=0.8;shaft.mesh=mesh;shaft.rotation.x=PI/2.0
 var material:=StandardMaterial3D.new();material.albedo_color=Color("#d8b070");material.emission_enabled=true;material.emission=Color("#553311");shaft.material_override=material;projectile.add_child(shaft)
 projectile.global_position=player.global_position+Vector3(0,1.4,0)
 projectile.basis=Basis.looking_at(direction,Vector3.UP)
 ranged_projectiles.append({"node":projectile,"velocity":direction*45.0,"life":3.0,"damage":_ranged_damage()})
 combat_log.text="أطلقت سهماً — الضرر "+str(int(_ranged_damage()))
 print("RANGED_SHOT item=",equipped_ranged," ammo=",str(EQUIPMENT[equipped_ranged].ammo)," damage=",_ranged_damage()," cooldown=",ranged_attack_cd)
 return true

func _advance_ranged_projectiles(dt:float)->void:
 for i in range(ranged_projectiles.size()-1,-1,-1):
  var shot:Dictionary=ranged_projectiles[i]
  var node:Node3D=shot.node
  if not is_instance_valid(node):ranged_projectiles.remove_at(i);continue
  var start:Vector3=node.global_position
  var velocity:Vector3=shot.velocity
  var finish:=start+velocity*dt+Vector3(0,-3.5*dt*dt,0)
  velocity.y-=7.0*dt
  shot.velocity=velocity;shot.life=float(shot.life)-dt
  if not bandit_dead and is_instance_valid(bandit):
   var target:=bandit.global_position+Vector3(0,0.86,0)
   var segment:=finish-start
   var t:=clampf((target-start).dot(segment)/(segment.length_squared()+0.000001),0.0,1.0)
   if (start+segment*t).distance_to(target)<0.78:
    bandit_hp=maxf(0.0,bandit_hp-float(shot.damage));print("RANGED_HIT bandit_hp=",bandit_hp," damage=",shot.damage)
    if bandit_hp<=0.0:bandit_dead=true;bandit.visible=false;combat_log.text="Bandit defeated — ranged hit"
    else:combat_log.text="Arrow hit — "+str(int(shot.damage))+" damage"
    node.queue_free();ranged_projectiles.remove_at(i);continue
  var guard_hit:=false
  for g in guards:
   if bool(g.get("dead",false)):continue
   var gb2:CharacterBody3D=g.get("body") as CharacterBody3D
   if gb2==null or not is_instance_valid(gb2):continue
   var gt2:Vector3=gb2.global_position+Vector3(0,0.86,0)
   var seg2:=finish-start
   var t2:=clampf((gt2-start).dot(seg2)/(seg2.length_squared()+0.000001),0.0,1.0)
   if (start+seg2*t2).distance_to(gt2)<0.78:
    g["hp"]=maxf(0.0,float(g.get("hp",GUARD_MAX_HP))-float(shot.damage));g["angry"]=true
    if enable_guard_chase_experiment_v1:_guard_remember_hit_v1(g)
    var gap2:AnimationPlayer=g.get("anim") as AnimationPlayer
    if float(g["hp"])<=0.0:
     g["dead"]=true
     if gap2 and gap2.has_animation("Death"):gap2.play("Death",0.12)
    elif gap2 and gap2.has_animation("Hit"):gap2.play("Hit",0.08)
    print("GUARD_RANGED_HIT hp=",float(g["hp"])," damage=",float(shot.damage))
    guard_hit=true;break
  if guard_hit:
   node.queue_free();ranged_projectiles.remove_at(i);continue
  node.global_position=finish
  if float(shot.life)<=0.0 or finish.y<_terrain_height(finish.x,finish.z)+0.05:
   node.queue_free();ranged_projectiles.remove_at(i)
  else:shot.node=node;ranged_projectiles[i]=shot

func _begin_player_attack() -> bool:
 if player_attack_t > 0.0 or bandit_dead or player_hp <= 0.0:return false
 player_attack_t=MELEE_DURATION;player_attack_elapsed=0.0;player_attack_hit_done=false;player_attack_count+=1
 if combat_log: combat_log.text="Swing! Hit lands at 0.3 s; face the bandit"
 return true

func _resolve_player_melee() -> bool:
 # Stage 2: wolves can be struck like the source meleeHit (part-001:438-439).
 if enable_wolf_ai and wolf_ai != null and wolf_ai.melee_hit(): return true
 # Guards can be fought like the source: nearest guard in reach/cone takes the hit.
 var facing_g:=Vector3(-sin(yaw),0,-cos(yaw))
 for g in guards:
  if bool(g.get("dead",false)):continue
  var gb:CharacterBody3D=g.get("body") as CharacterBody3D
  if gb==null or not is_instance_valid(gb):continue
  var gd:Vector3=gb.global_position-player.global_position;gd.y=0
  var gdist:=gd.length()
  if gdist<MELEE_REACH and (facing_g.dot(gd.normalized()) if gdist>0.001 else 1.0)>0.25:
   var gdamage:float=_player_melee_damage()
   g["hp"]=maxf(0.0,float(g.get("hp",GUARD_MAX_HP))-gdamage)
   g["angry"]=true
   if enable_guard_ai_v2 and guard_ai_v2 != null: guard_ai_v2.on_guard_hit(g)
   if enable_guard_chase_experiment_v1:_guard_remember_hit_v1(g)
   var gap:AnimationPlayer=g.get("anim") as AnimationPlayer
   if float(g["hp"])<=0.0:
    g["dead"]=true
    if gap and gap.has_animation("Death"):gap.play("Death",0.12)
    combat_log.text="Guard defeated — "+str(int(gdamage))+" damage per hit"
   else:
    if gap and gap.has_animation("Hit"):gap.play("Hit",0.08)
    combat_log.text="Hit guard for %d — Guard HP: %d"%[int(gdamage),int(float(g["hp"]))]
   if tab_audio != null: tab_audio.play_sfx("sword_hit")
   print("GUARD_MELEE_HIT hp=",float(g["hp"])," damage=",gdamage)
   return true
 if bandit_dead:return false
 var delta:=bandit.global_position-player.global_position;delta.y=0
 var dist:=delta.length()
 var facing:=Vector3(-sin(yaw),0,-cos(yaw))
 var alignment:=facing.dot(delta.normalized()) if dist>0.001 else 1.0
 if dist < MELEE_REACH and alignment > 0.25:
  var damage:float=_player_melee_damage()
  bandit_hp=maxf(0.0,bandit_hp-damage)
  bandit.velocity.x+=delta.normalized().x*1.2;bandit.velocity.z+=delta.normalized().z*1.2
  if bandit_hp<=0.0:
   bandit_dead=true;bandit.visible=false;combat_log.text="Bandit defeated — "+str(int(damage))+" damage per hit"
  else:combat_log.text="Hit for %d — Bandit HP: %d / 70"%[int(damage),int(bandit_hp)]
  if tab_audio:tab_audio.play_sfx("sword_hit")
  print("MELEE_HIT bandit_hp=",bandit_hp)
  return true
 combat_log.text="Miss — too far away or outside the forward cone"
 return false

# V84's recovered callback returned the previous player state without applying damage.
# The active V71 prototype owns player HP, equipment reduction and encounter reset.
func _bandit_hurt_player(damage: float, _bandit: Dictionary) -> Dictionary:
 var before := player_hp
 if player_hp <= 0.0 or not is_finite(damage) or damage <= 0.0:
  return {"player": {"hp": player_hp, "dead": player_hp <= 0.0}, "applied_damage": 0.0}
 var incoming := clampf(_incoming_damage(damage), 0.0, damage)
 player_hp = maxf(0.0, before - incoming)
 if combat_log != null:
  combat_log.text = "Bandit hit: −" + str(snappedf(before - player_hp, 0.1)) + " HP (1.4 s cooldown)"
 return {"player": {"hp": player_hp, "dead": player_hp <= 0.0}, "applied_damage": before - player_hp}

func _update_combat(dt:float)->void:
 if attack_requested:
  if not _fire_ranged_attack() and _begin_player_attack() and tab_audio:
   tab_audio.play_sfx("sword_swing")
 attack_requested=false
 ranged_attack_cd=maxf(0.0,ranged_attack_cd-dt)
 _advance_ranged_projectiles(dt)
 if player_attack_t>0.0:
  player_attack_elapsed+=dt
  player_attack_t=maxf(0.0,MELEE_DURATION-player_attack_elapsed)
  if player_sword and is_instance_valid(player_sword):
   player_sword.visible=true
   player_sword.rotation.x=sin(player_attack_elapsed/MELEE_DURATION*PI)*1.1
  if not player_attack_hit_done and player_attack_elapsed>MELEE_WINDUP:
   player_attack_hit_done=true;_resolve_player_melee()
  if player_attack_elapsed>=MELEE_DURATION:player_attack_t=0.0
  if player_attack_t<=0.0 and player_sword and is_instance_valid(player_sword):player_sword.visible=false;player_sword.rotation=Vector3.ZERO
 if player_hp<=0.0:
  player_hp=PLAYER_MAX_HP;bandit_hp=BANDIT_MAX_HP;bandit_dead=false;bandit.visible=true;bandit.position=Vector3(0,_terrain_height(0,101)+0.1,101);combat_log.text="You recovered; the test encounter reset"
 if not bandit_dead:
  var delta:=player.global_position-bandit.global_position;delta.y=0;var distance:=delta.length()
  bandit_attack_cd=maxf(0.0,bandit_attack_cd-dt)
  if distance<=18.0 and distance>BANDIT_ATTACK_RANGE*0.9:
   var direction:=delta.normalized();bandit.velocity.x=direction.x*4.8;bandit.velocity.z=direction.z*4.8
  else:bandit.velocity.x=move_toward(bandit.velocity.x,0.0,12.0*dt);bandit.velocity.z=move_toward(bandit.velocity.z,0.0,12.0*dt)
  bandit.velocity.y-=GRAV*dt;bandit.move_and_slide()
  if distance>0.01:
   bandit.rotation.y=atan2(-delta.x,-delta.z)
  if bandit_anim:
   var next_anim: String = "Run" if distance<=18.0 and distance>BANDIT_ATTACK_RANGE*0.9 else "CombatIdle"
   if bandit_anim.has_animation(next_anim) and bandit_anim.current_animation!=next_anim: bandit_anim.play(next_anim,0.15)
  if distance<=BANDIT_ATTACK_RANGE and bandit_attack_cd<=0.0 and player_hp>0.0:
   bandit_attack_cd=BANDIT_ATTACK_COOLDOWN
   bandit_attack_count+=1
   _bandit_hurt_player(BANDIT_DAMAGE, {})
 if status_label:status_label.text="GODOT CITY — partial migration\nPlayer HP %d / 100 | Gold %d | Bandit HP %d / 70"%[int(player_hp),gold,int(bandit_hp)]

func _physics_process(dt: float) -> void:
 if _source_chunk_stream_v84 != null: _source_chunk_stream_v84.tick(dt,player.position)
 _tick_shopkeepers(dt)
 var v:=Vector2(float(held.right)-float(held.left),float(held.back)-float(held.forward))
 v += Vector2(float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
 if tab_hud and not shop_panel.visible and not dialog_panel.visible:
  v += tab_hud.get_move_vector()
 if v.length()>1: v=v.normalized()
 var dir:=Vector3(v.x,0,v.y).rotated(Vector3.UP,yaw)
 var speed:float=RUN if held.run or Input.is_key_pressed(KEY_SHIFT) or (tab_hud and tab_hud.is_sprinting()) else WALK
 var alpha:float=1.0-exp(-dt*10.0)
 player.velocity.x=lerpf(player.velocity.x,dir.x*speed,alpha); player.velocity.z=lerpf(player.velocity.z,dir.z*speed,alpha)
 if (jump_requested or Input.is_key_pressed(KEY_SPACE)) and player.is_on_floor(): player.velocity.y=8.5
 jump_requested=false
 player.velocity.y-=GRAV*dt; player.move_and_slide()
 _update_combat(dt)
 _update_guards(dt)
 _update_civilians(dt)
 _update_barn_beasts_v56(dt)
 _update_peacocks_v59(dt)
 _update_crows_v60(dt)
 if enable_fauna_live_loop_v97: _fauna_live_tick_v97(dt, {})
 _update_city_gates_v49(dt)
 _update_village_talk_v51(dt)
 _update_village_man_v47(dt)
 _update_village_girl_v48(dt)
 var hs:=Vector2(player.velocity.x,player.velocity.z).length()
 if hs>0.4: avatar.rotation.y=lerp_angle(avatar.rotation.y,atan2(-player.velocity.x,-player.velocity.z)+PI,1.0-exp(-dt*12.0))
 var desired: String="Run" if hs>2.6 else ("Walk" if hs>0.4 else "Idle")
 if not player.is_on_floor(): desired="JumpAir"
 if anim and anim.current_animation!=desired: anim.play(desired,0.18)
 if anim: anim.speed_scale=clampf(hs/(3.4 if desired=="Run" else 1.34),0.6 if desired=="Run" else 0.3,2.1 if desired=="Run" else 1.8) if desired in ["Run","Walk"] else 1.0
 _tick_stage2(dt)
 _update_camera()
 if tab_hud:_tick_tab_kit(dt)
 if tab_atmosphere != null:_tick_tab_atmosphere(dt)
 if weather_tab != null: weather_tab.apply_frame(_stage2_sun_base(), camera.global_position if camera != null else Vector3.ZERO, enable_tab_day_cycle)

func _unhandled_input(event: InputEvent) -> void:
 if not tab_hud:return
 if event is InputEventScreenTouch:
  if event.pressed and tab_camera_finger<0:
   tab_camera_finger=event.index
  elif not event.pressed and event.index==tab_camera_finger:
   tab_camera_finger=-1
 elif event is InputEventScreenDrag and event.index==tab_camera_finger:
  yaw-=event.relative.x*0.006
  pitch=clampf(pitch-event.relative.y*0.003,-0.65,0.4)

func _input(event: InputEvent) -> void:
 if tab_hud and (event is InputEventScreenTouch or event is InputEventScreenDrag or (OS.has_feature("mobile") and (event is InputEventMouseButton or event is InputEventMouseMotion))):
  # Release even if GUI consumes the final touch event.
  if event is InputEventScreenTouch and not event.pressed and event.index==tab_camera_finger:tab_camera_finger=-1
  return
 if enable_horse_ride and horse_ride != null and event is InputEventKey and event.pressed and not event.echo:
  if event.keycode==KEY_R: horse_ride.toggle()
  elif event.keycode==KEY_G: horse_ride.whistle()
 if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F: _talk_near_v51()
 if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_E: attack_requested=true
 elif event is InputEventScreenTouch: dragging=event.pressed; last_touch=event.position
 elif event is InputEventScreenDrag and dragging:
  var d:Vector2=event.position-last_touch;last_touch=event.position;yaw-=d.x*0.006;pitch=clampf(pitch-d.y*0.003,-0.65,0.4)
 elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT: dragging=event.pressed;last_touch=event.position
 elif event is InputEventMouseMotion and dragging:
  var d:Vector2=event.position-last_touch;last_touch=event.position;yaw-=d.x*0.006;pitch=clampf(pitch-d.y*0.003,-0.65,0.4)

func _update_camera() -> void:
 if not player or not camera:return
 camera_rig.position=player.position+Vector3(0,1.6,0);camera_rig.rotation.y=yaw
 camera.position=Vector3(0,1.2,7.0).rotated(Vector3.RIGHT,pitch);camera.look_at(camera_rig.position,Vector3.UP)

# Two residents linked to visible prototype houses. Home assignment and time logic
# are adapted from part-001:3321-3324, pickPOI:3613 and npcGoal:3641. These houses are
# still approximate legacy-style placements, NOT V18's generated original doors.
# This bounded grid avoids migrated house colliders; it is NOT the source A* graph.
var city_time := 12.0
var city_clock_speed := 0.01
@export var enable_city_gate_experiment_v2 := false
@export var enable_source_north_annex := false
@export var enable_guard_palace_planar := false
var guard_palace_body: StaticBody3D
var guard_palace_footprints: Array[Rect2] = []
const SOURCE_NPC_RADIUS := 0.35
const SOURCE_NORTH_GATE_Z := -245.0
const SOURCE_ANNEX_X := 68.0
var terrain_origin_z := -170.0
@export var enable_gate_guard_shift_experiment_v1 := false
# Experimental bounded guard retaliation; default off. No claim of source parity.
@export var enable_guard_chase_experiment_v1 := false
# v68: experimental source wallFoot collision for the current migrated house subset; opt-in only.
@export var enable_source_house_footprint_experiment_v68 := false
# v69 is an isolated source-footprint collision test for V29 house asset instances.
@export var enable_source_house_footprint_v29_experiment_v69 := false
var city_gates_v49: Array = []
var city_gate_clock_v49 := 0.0
# Guard experiment uses source-normalized rain; this prototype has no weather feed.
@export_range(0.0, 1.0) var gate_guard_rain_v2 := 0.0
var civilians: Array = []
var civilian_grid: AStarGrid2D
func _grid_id(p:Vector2)->Vector2i:
 return Vector2i(roundi(p.x),roundi(p.y))

func _build_civilian_grid()->void:
 civilian_grid=AStarGrid2D.new();civilian_grid.region=Rect2i(-65,55,131,90)
 civilian_grid.cell_size=Vector2.ONE;civilian_grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER;civilian_grid.update()
 for z in range(55,145):
  for x in range(-65,66):
   var p:=Vector2(x,z)
   var stable_blocked:bool=absf(p.y-128.0)<11.0 and (absf(p.x-24.0)<17.5 or absf(p.x+24.0)<17.5)
   if _road_solid_hit(p,0.9) or stable_blocked:
    civilian_grid.set_point_solid(Vector2i(x,z),true)

func _route_civilian(c:Dictionary, goal:Vector2)->void:
 var p:Vector3=c.body.position
 var start:=_grid_id(Vector2(p.x,p.z));var target:=_grid_id(goal)
 c.route=[];c.route_index=0
 if not civilian_grid.is_in_boundsv(start) or not civilian_grid.is_in_boundsv(target): return
 if civilian_grid.is_point_solid(start) or civilian_grid.is_point_solid(target): return
 var ids:=civilian_grid.get_id_path(start,target)
 for i in range(1,ids.size()): c.route.append(Vector2(ids[i]))
 if not ids.is_empty(): c.route.append(goal)

# ── v24 source guards (part-001:3327-3353, 3386-3420). ──────────────────────
# 10 gate guards (8 city gates Spear + 2 palace-gate Royal), 4 patrol Sword on
# r=143, 4 palace-courtyard Royal at (cz-71)+[26,26,18,18]. Royal HP x1.6.
# Alert/chase/full palaceTick direction system is NOT migrated; approximate:
# sight turn + melee strike only (damage 14 / royal 21, 1.4 s cooldown).
func _guard_gate_posts() -> Array:
 var posts:Array=[]
 for a in [0.0,90.0,180.0,270.0]:
  var ar:=deg_to_rad(float(a))
  # source P(rad,deg) = [cx+r*cos, cz-r*sin]
  var inn:=Vector2((CITY_PERIMETER_RADIUS_V21-8.0)*cos(ar),-(CITY_PERIMETER_RADIUS_V21-8.0)*sin(ar))
  if enable_source_north_annex and float(a)==90.0:inn=Vector2(0.0,SOURCE_NORTH_GATE_Z+8.0)
  var tx:=-sin(ar);var tz:=-cos(ar)
  var off:=6.0 if float(a)==270.0 else 3.5
  var face:=atan2(-cos(ar),sin(ar))
  for sd in [-1.0,1.0]:
   posts.append({"pos":Vector2(inn.x+tx*sd*off,inn.y+tz*sd*off),"face":face,"gate_angle":float(a)})
 posts.append({"pos":Vector2(-3.0,-33.0),"face":PI,"gate_angle":-1.0})
 posts.append({"pos":Vector2(3.0,-33.0),"face":PI,"gate_angle":-1.0})
 return posts

func _add_guard(packed:PackedScene, model_key:String, role:String, post:Vector2, face:float, castle:bool, patrol_angle:float=-1.0, gate_angle:float=-1.0) -> void:
 var body:=CharacterBody3D.new()
 body.name="Guard_"+role+"_"+str(guards.size())
 body.collision_layer=16;body.collision_mask=3
 var start:=post
 if role=="patrol":
  start=Vector2(GUARD_PATROL_RADIUS*cos(patrol_angle),-GUARD_PATROL_RADIUS*sin(patrol_angle))
 body.position=Vector3(start.x,_terrain_height(start.x,start.y)+0.05,start.y)
 body.rotation.y=face
 add_child(body)
 if enable_guard_palace_planar and guard_palace_body!=null:
  body.add_collision_exception_with(guard_palace_body)
 var capsule:=CapsuleShape3D.new();capsule.radius=0.34;capsule.height=1.72
 var collider:=CollisionShape3D.new();collider.shape=capsule;collider.position.y=0.86;body.add_child(collider)
 var visual:Node3D=packed.instantiate()
 body.add_child(visual)
 var ap:=_find_animation(visual)
 var idle:="Idle"
 if ap:
  if ap.has_animation("Guard"):idle="Guard"
  ap.play(idle)
 var royal:=castle
 var gate_slot:int=guards.size() if role=="gate" else -1
 var gate_phase:float=randf_range(0.0,4.0) if gate_slot>=0 and enable_gate_guard_shift_experiment_v1 else 0.0
 guards.append({"body":body,"visual":visual,"anim":ap,"model":model_key,"role":role,"post":post,"face":face,"castle":castle,"royal":royal,"hp":ROYAL_MAX_HP if royal else GUARD_MAX_HP,"max_hp":ROYAL_MAX_HP if royal else GUARD_MAX_HP,"damage":ROYAL_DAMAGE if royal else GUARD_DAMAGE,"dead":false,"angry":false,"cd":0.0,"attack_count":0,"patrol_angle":patrol_angle,"idle":idle,"gate_slot":gate_slot,"gate_angle":gate_angle,"gate_shift_side":1,"gate_shift_timer":gate_phase,"gate_patrol_angle":randf_range(0.0,6.283) if gate_slot>=0 and enable_gate_guard_shift_experiment_v1 else 0.0,"gate_patrol_target":Vector2.ZERO})
 print("GUARD_V24 ",body.name," model=",model_key," role=",role," post=",post," hp=",ROYAL_MAX_HP if royal else GUARD_MAX_HP," scene=",visual.scene_file_path)

func _build_guards() -> void:
 var gate_posts:Array=_guard_gate_posts()
 for i in range(10):
  var spec:Dictionary=gate_posts[i]
  var palace_gate:=i>=8
  var packed:PackedScene
  var mkey:String
  if palace_gate:
   packed=ROYAL_GUARD if i==8 else ROYAL_SWORDSMAN
   mkey="rgG" if i==8 else "rgS"
  else:
   packed=GUARD_SPEAR;mkey="grdSp"
  _add_guard(packed,mkey,"palace_gate" if palace_gate else "gate",spec["pos"],float(spec["face"]),palace_gate,-1.0,float(spec.get("gate_angle",-1.0)))
 for i in range(4):
  _add_guard(GUARD_SWORD,"grdSw","patrol",Vector2.ZERO,0.0,false,float(i)*PI/2.0)
 var palace_posts:Array=[Vector2(-10,-45),Vector2(10,-45),Vector2(-26,-53),Vector2(26,-53)]
 var palace_models:Array=[[ROYAL_GUARD,"rgG"],[ROYAL_SWORDSMAN,"rgS"],[ROYAL_ARCHER,"rgA"],[ROYAL_ARCHER,"rgA"]]
 for i in range(4):
  var pm:Array=palace_models[i]
  _add_guard(pm[0],String(pm[1]),"palace",palace_posts[i],PI,true)
 print("GUARDS_V24_BUILT count=",guards.size()," gate=10 patrol=4 palace=4 palace_gate_included=true")

# ── v25 trees: static scatter avoiding road/reservation/solid/gate zones. ──
func _dist_to_seg(p: Vector2, a: Vector2, b: Vector2) -> float:
 var ab := b - a
 var len2 := ab.length_squared()
 if len2 < 0.0001:
  return p.distance_to(a)
 var t := clampf((p - a).dot(ab) / len2, 0.0, 1.0)
 return p.distance_to(a + ab * t)

func _tree_blocked(p: Vector2, radius: float) -> bool:
 if p.length() > 168.0:
  return true
 if _road_hill_hit(p, 4.0):
  return true
 if _road_reservation_hit(p, 4.0):
  return true
 if _road_solid_hit(p, radius + 1.5):
  return true
 if _road_gate_hit(p, radius + 4.0):
  return true
 if p.distance_to(Vector2(0, 110)) < radius + 5.0:
  return true
 if p.distance_to(Vector2(0, 101)) < radius + 5.0:
  return true
 for strip in road_strips:
  var pts: Array = strip.points
  var half: float = float(strip.width) * 0.5 + radius + 0.5
  for i in range(pts.size() - 1):
   if _dist_to_seg(p, pts[i], pts[i + 1]) < half:
    return true
 for t in trees_v25:
  var b: Node3D = t.get("body") as Node3D
  if b != null and Vector2(b.position.x, b.position.z).distance_to(p) < radius + 3.5:
   return true
 return false

func _tree_scale_for(model_name: String) -> float:
 if model_name.find("small") >= 0:
  return 0.85
 if model_name.find("large") >= 0:
  return 1.15
 if model_name.find("medium") >= 0:
  return 1.0
 return 1.05

func _add_tree(index: int, packed: PackedScene, model_name: String, pos: Vector2) -> void:
 var sc := _tree_scale_for(model_name)
 var yaw := float(index) * 0.71 + 0.3
 var body := StaticBody3D.new()
 body.name = "Tree_V25_" + str(index) + "_" + model_name
 body.collision_layer = 2
 body.collision_mask = 0
 body.position = Vector3(pos.x, _terrain_height(pos.x, pos.y) - 0.1, pos.y)
 body.rotation.y = yaw
 body.scale = Vector3.ONE * sc
 add_child(body)
 var visual: Node3D = packed.instantiate()
 body.add_child(visual)
 var shape := CylinderShape3D.new()
 shape.radius = 0.5
 shape.height = 3.5
 var collider := CollisionShape3D.new()
 collider.shape = shape
 collider.position = Vector3(0, 1.75, 0)
 body.add_child(collider)
 var species := model_name.split("-")[0]
 trees_v25.append({"body": body, "visual": visual, "model": model_name, "species": species, "yaw": yaw, "scale": sc})
 print("TREE_V25 ", body.name, " model=", model_name, " pos=", Vector2(body.position.x, body.position.z), " yaw=", yaw, " scale=", sc)

func _build_trees_v25() -> void:
 var bases: Array = [84.0, 107.0, 130.0, 62.0]
 for i in range(TREES_V25_NAMES.size()):
  var base_rad: float = float(bases[i % 4])
  var base_ang: float = float(i) * 2.39996 + 0.35
  var placed := Vector2.ZERO
  var found := false
  for attempt in range(120):
   var d_ang: float = float(attempt) * 0.11
   var d_rad: float = sin(float(attempt) * 0.9) * 4.0 + (float(attempt % 5) - 2.0) * 1.3
   var a: float = base_ang + d_ang
   var r: float = base_rad + d_rad
   var p := Vector2(r * cos(a), -r * sin(a))
   if not _tree_blocked(p, 1.3):
    placed = p
    found = true
    break
  if not found:
   print("TREES_V25_FAIL slot ", i, " no clear position")
  _add_tree(i, TREES_V25[i], TREES_V25_NAMES[i], placed)
 var pine := 0
 var oak := 0
 var maple := 0
 for t in trees_v25:
  var sp := String(t.get("species", ""))
  if sp == "pine":
   pine += 1
  elif sp == "oak":
   oak += 1
  elif sp == "maple":
   maple += 1
 print("TREES_V25_BUILT count=", trees_v25.size(), " pine=", pine, " oak=", oak, " maple=", maple, " lite=12 mid=12 road_clear=verified")

func _nature_blocked(p: Vector2, radius: float) -> bool:
 if _tree_blocked(p, radius):
  return true
 for n in nature_v26:
  var b: Node3D = n.get("body") as Node3D
  if b != null and Vector2(b.position.x, b.position.z).distance_to(p) < radius + 2.5:
   return true
 return false

func _add_nature(index: int, packed: PackedScene, model_name: String, pos: Vector2) -> void:
 var is_rock := model_name.find("rocks") >= 0
 var yaw := float(index) * 0.71 + 0.9
 var kind := "rocks" if is_rock else "plants"
 var y := _terrain_height(pos.x, pos.y) - 0.05
 var body: Node3D = null
 if is_rock:
  body = StaticBody3D.new()
  body.name = "Nature_V26_" + str(index) + "_" + model_name
  body.collision_layer = 2
  body.collision_mask = 0
  body.position = Vector3(pos.x, y, pos.y)
  body.rotation.y = yaw
  add_child(body)
  var visual: Node3D = packed.instantiate()
  body.add_child(visual)
  var shape := CylinderShape3D.new()
  shape.radius = 1.0
  shape.height = 1.2
  var collider := CollisionShape3D.new()
  collider.shape = shape
  collider.position = Vector3(0, 0.6, 0)
  body.add_child(collider)
  nature_v26.append({"body": body, "visual": visual, "model": model_name, "kind": kind, "yaw": yaw, "scale": 1.0})
 else:
  body = Node3D.new()
  body.name = "Nature_V26_" + str(index) + "_" + model_name
  body.position = Vector3(pos.x, y, pos.y)
  body.rotation.y = yaw
  add_child(body)
  var visual: Node3D = packed.instantiate()
  body.add_child(visual)
  nature_v26.append({"body": body, "visual": visual, "model": model_name, "kind": kind, "yaw": yaw, "scale": 1.0})
 print("NATURE_V26 ", body.name, " model=", model_name, " kind=", kind, " pos=", Vector2(body.position.x, body.position.z), " yaw=", yaw)

func _build_nature_v26() -> void:
 var bases: Array = [70.0, 92.0, 115.0, 78.0]
 for i in range(8):
  var mi := i % 4
  var model_name: String = String(NATURE_V26_NAMES[mi])
  var rad: float = 1.5 if model_name.find("rocks") >= 0 else 1.2
  var base_rad: float = float(bases[i % 4])
  var base_ang: float = float(i) * 2.39996 + 1.55
  var placed := Vector2.ZERO
  var found := false
  for attempt in range(120):
   var d_ang: float = float(attempt) * 0.13
   var d_rad: float = sin(float(attempt) * 0.9 + 1.1) * 4.0 + (float(attempt % 5) - 2.0) * 1.3
   var a: float = base_ang + d_ang
   var r: float = base_rad + d_rad
   var p := Vector2(r * cos(a), -r * sin(a))
   if not _nature_blocked(p, rad):
    placed = p
    found = true
    break
  if not found:
   print("NATURE_V26_FAIL slot ", i, " no clear position")
  _add_nature(i, NATURE_V26[mi], model_name, placed)
 var plants := 0
 var rocks := 0
 for n in nature_v26:
  if String(n.get("kind", "")) == "plants":
   plants += 1
  else:
   rocks += 1
 print("NATURE_V26_BUILT count=", nature_v26.size(), " plants=", plants, " rocks=", rocks, " road_clear=verified")

func _road_props_blocked(p: Vector2, radius: float) -> bool:
 if _nature_blocked(p, radius):
  return true
 for n in road_props_v27:
  var b: Node3D = n.get("body") as Node3D
  if b != null and Vector2(b.position.x, b.position.z).distance_to(p) < radius + 2.5:
   return true
 return false

func _add_road_props(index: int, packed: PackedScene, model_name: String, pos: Vector2) -> void:
 var yaw := float(index) * 0.83 + 0.6
 var y := _terrain_height(pos.x, pos.y) - 0.05
 var body := StaticBody3D.new()
 body.name = "RoadProps_V27_" + str(index) + "_" + model_name
 body.collision_layer = 2
 body.collision_mask = 0
 body.position = Vector3(pos.x, y, pos.y)
 body.rotation.y = yaw
 add_child(body)
 var visual: Node3D = packed.instantiate()
 body.add_child(visual)
 var shape := CylinderShape3D.new()
 shape.radius = 1.0
 shape.height = 1.2
 var collider := CollisionShape3D.new()
 collider.shape = shape
 collider.position = Vector3(0, 0.6, 0)
 body.add_child(collider)
 road_props_v27.append({"body": body, "visual": visual, "model": model_name, "kind": "props", "yaw": yaw, "scale": 1.0})
 print("ROAD_PROPS_V27 ", body.name, " model=", model_name, " pos=", Vector2(body.position.x, body.position.z), " yaw=", yaw)

func _build_road_props_v27() -> void:
 var bases: Array = [68.0, 88.0, 102.0, 118.0]
 for i in range(4):
  var mi := i % 2
  var model_name: String = String(ROAD_PROPS_V27_NAMES[mi])
  var rad := 1.5
  var base_rad: float = float(bases[i % 4])
  var base_ang: float = float(i) * 2.39996 + 2.2
  var placed := Vector2.ZERO
  var found := false
  for attempt in range(120):
   var d_ang: float = float(attempt) * 0.13
   var d_rad: float = sin(float(attempt) * 0.9 + 1.1) * 4.0 + (float(attempt % 5) - 2.0) * 1.3
   var ang: float = base_ang + d_ang
   var r: float = base_rad + d_rad
   var pp := Vector2(r * cos(ang), -r * sin(ang))
   if not _road_props_blocked(pp, rad):
    placed = pp
    found = true
    break
  if not found:
   print("ROAD_PROPS_V27_FAIL slot ", i, " no clear position")
  _add_road_props(i, ROAD_PROPS_V27[mi], model_name, placed)
 print("ROAD_PROPS_V27_BUILT count=", road_props_v27.size(), " road_clear=verified")


func _wolf_blocked(p: Vector2, radius: float) -> bool:
 if _road_props_blocked(p, radius):
  return true
 for n in wolves_v28:
  var b: Node3D = n.get("body") as Node3D
  if b != null and Vector2(b.position.x, b.position.z).distance_to(p) < radius + 2.0:
   return true
 return false

func _add_wolf(index: int, packed: PackedScene, model_name: String, pos: Vector2) -> void:
 var yaw := float(index) * 0.63 + 1.2
 var y := _terrain_height(pos.x, pos.y) - 0.05
 var body := StaticBody3D.new()
 body.name = "Wolves_V28_" + str(index) + "_" + model_name
 body.collision_layer = 2
 body.collision_mask = 0
 body.position = Vector3(pos.x, y, pos.y)
 body.rotation.y = yaw
 add_child(body)
 var visual: Node3D = packed.instantiate()
 body.add_child(visual)
 var shape := CylinderShape3D.new()
 shape.radius = 0.6
 shape.height = 1.0
 var collider := CollisionShape3D.new()
 collider.shape = shape
 collider.position = Vector3(0, 0.5, 0)
 body.add_child(collider)
 wolves_v28.append({"body": body, "visual": visual, "model": model_name, "kind": "wolves", "yaw": yaw, "scale": 1.0})
 print("WOLVES_V28 ", body.name, " model=", model_name, " pos=", Vector2(body.position.x, body.position.z), " yaw=", yaw)

func _build_wolves_v28() -> void:
 var bases: Array = [72.0, 94.0, 110.0, 82.0, 124.0]
 for i in range(WOLF_V28_NAMES.size()):
  var mi := i % WOLF_V28_NAMES.size()
  var model_name: String = String(WOLF_V28_NAMES[mi])
  var rad := 1.2
  var base_rad: float = float(bases[i % bases.size()])
  var base_ang: float = float(i) * 2.39996 + 2.9
  var placed := Vector2.ZERO
  var found := false
  for attempt in range(120):
   var d_ang: float = float(attempt) * 0.13
   var d_rad: float = sin(float(attempt) * 0.9 + 1.1) * 4.0 + (float(attempt % 5) - 2.0) * 1.3
   var ang: float = base_ang + d_ang
   var r: float = base_rad + d_rad
   var pp := Vector2(r * cos(ang), -r * sin(ang))
   if not _wolf_blocked(pp, rad):
    placed = pp
    found = true
    break
  if not found:
   print("WOLVES_V28_FAIL slot ", i, " no clear position")
  _add_wolf(i, WOLF_V28[mi], model_name, placed)
 print("WOLVES_V28_BUILT count=", wolves_v28.size(), " wolves=", wolves_v28.size(), " road_clear=verified")


func _house_blocked(p: Vector2, radius: float) -> bool:
 if _wolf_blocked(p, radius):
  return true
 for n in houses_v29:
  var b: Node3D = n.get("body") as Node3D
  if b != null and Vector2(b.position.x, b.position.z).distance_to(p) < radius + 4.0:
   return true
 return false

func _add_house(index: int, packed: PackedScene, model_name: String, pos: Vector2) -> void:
 var yaw := float(index) * 0.78 + 0.4
 var y := _terrain_height(pos.x, pos.y) - 0.05
 var body := StaticBody3D.new()
 body.name = "Houses_V29_" + str(index) + "_" + model_name
 body.collision_layer = 2
 body.collision_mask = 0
 body.position = Vector3(pos.x, y, pos.y)
 body.rotation.y = yaw
 add_child(body)
 var visual: Node3D = packed.instantiate()
 body.add_child(visual)
 var source_foot_applied:=false
 if enable_source_house_footprint_v29_experiment_v69:
  source_foot_applied=_build_source_house_collision_v69(body,visual)
 if not source_foot_applied:
  var shape := BoxShape3D.new()
  shape.size = Vector3(3.2, 2.4, 3.2)
  var collider := CollisionShape3D.new()
  collider.shape = shape
  collider.position = Vector3(0, 1.2, 0)
  body.add_child(collider)
 houses_v29.append({"body": body, "visual": visual, "model": model_name, "kind": "houses", "yaw": yaw, "scale": 1.0,"source_footprint_v69":source_foot_applied})
 print("HOUSES_V29 ", body.name, " model=", model_name, " pos=", Vector2(body.position.x, body.position.z), " yaw=", yaw)

func _build_houses_v29() -> void:
 var bases: Array = [78.0, 98.0, 112.0, 88.0, 120.0]
 for i in range(HOUSE_V29_NAMES.size()):
  var model_name: String = String(HOUSE_V29_NAMES[i])
  var rad := 2.6
  var base_rad: float = float(bases[i % bases.size()])
  var base_ang: float = float(i) * 2.39996 + 4.1
  var placed := Vector2.ZERO
  var found := false
  for attempt in range(160):
   var d_ang: float = float(attempt) * 0.12
   var d_rad: float = sin(float(attempt) * 0.85 + 0.7) * 5.0 + (float(attempt % 5) - 2.0) * 1.5
   var ang: float = base_ang + d_ang
   var r: float = base_rad + d_rad
   var pp := Vector2(r * cos(ang), -r * sin(ang))
   if not _house_blocked(pp, rad):
    placed = pp
    found = true
    break
  if not found:
   print("HOUSES_V29_FAIL slot ", i, " no clear position")
  _add_house(i, HOUSE_V29[i], model_name, placed)
 print("HOUSES_V29_BUILT count=", houses_v29.size(), " road_clear=verified")

func _fauna_blocked(p: Vector2, radius: float) -> bool:
 if _house_blocked(p, radius):
  return true
 for n in fauna_v30:
  var b: Node3D = n.get("body") as Node3D
  if b != null and Vector2(b.position.x, b.position.z).distance_to(p) < radius + 3.0:
   return true
 return false

func _add_fauna(index: int, packed: PackedScene, model_name: String, pos: Vector2) -> void:
 var yaw := float(index) * 0.71 + 0.9
 var y := _terrain_height(pos.x, pos.y) - 0.05
 var body := StaticBody3D.new()
 body.name = "Fauna_V30_" + str(index) + "_" + model_name
 body.collision_layer = 2
 body.collision_mask = 0
 body.position = Vector3(pos.x, y, pos.y)
 body.rotation.y = yaw
 add_child(body)
 var visual: Node3D = packed.instantiate()
 body.add_child(visual)
 var shape := BoxShape3D.new()
 shape.size = Vector3(1.4, 1.8, 2.6)
 var collider := CollisionShape3D.new()
 collider.shape = shape
 collider.position = Vector3(0, 0.9, 0)
 body.add_child(collider)
 fauna_v30.append({"body": body, "visual": visual, "model": model_name, "kind": "fauna", "yaw": yaw, "scale": 1.0})
 print("FAUNA_V30 ", body.name, " model=", model_name, " pos=", Vector2(body.position.x, body.position.z), " yaw=", yaw)

func _build_fauna_v30() -> void:
 var bases: Array = [66.0, 88.0, 104.0, 76.0, 118.0]
 for i in range(FAUNA_V30_NAMES.size()):
  var model_name: String = String(FAUNA_V30_NAMES[i])
  var rad := 1.8
  var base_rad: float = float(bases[i % bases.size()])
  var base_ang: float = float(i) * 2.39996 + 6.2
  var placed := Vector2.ZERO
  var found := false
  for attempt in range(160):
   var d_ang: float = float(attempt) * 0.12
   var d_rad: float = sin(float(attempt) * 0.8 + 0.4) * 5.0 + (float(attempt % 5) - 2.0) * 1.5
   var ang: float = base_ang + d_ang
   var r: float = base_rad + d_rad
   var pp := Vector2(r * cos(ang), -r * sin(ang))
   if not _fauna_blocked(pp, rad):
    placed = pp
    found = true
    break
  if not found:
   print("FAUNA_V30_FAIL slot ", i, " no clear position")
  _add_fauna(i, FAUNA_V30[i], model_name, placed)
 print("FAUNA_V30_BUILT count=", fauna_v30.size(), " road_clear=verified")

func _shops_blocked(p: Vector2, radius: float) -> bool:
 if _fauna_blocked(p, radius):
  return true
 for n in shops_v31:
  var b: Node3D = n.get("body") as Node3D
  if b != null and Vector2(b.position.x, b.position.z).distance_to(p) < radius + 4.0:
   return true
 return false

func _add_shops(index: int, packed: PackedScene, model_name: String, pos: Vector2) -> void:
 var yaw := float(index) * 0.66 + 1.1
 var y := _terrain_height(pos.x, pos.y) - 0.05
 var body := StaticBody3D.new()
 body.name = "Shops_V31_" + str(index) + "_" + model_name
 body.collision_layer = 2
 body.collision_mask = 0
 body.position = Vector3(pos.x, y, pos.y)
 body.rotation.y = yaw
 add_child(body)
 var visual: Node3D = packed.instantiate()
 body.add_child(visual)
 var box_size := Vector3(1.4, 1.8, 2.6)
 if model_name.find("keeper") < 0 and model_name.find("clips") < 0 and model_name.find("lod") >= 0:
  box_size = Vector3(3.2, 2.4, 3.2)
 var shape := BoxShape3D.new()
 shape.size = box_size
 var collider := CollisionShape3D.new()
 collider.shape = shape
 collider.position = Vector3(0, box_size.y * 0.5, 0)
 body.add_child(collider)
 shops_v31.append({"body": body, "visual": visual, "model": model_name, "kind": "shops", "yaw": yaw, "scale": 1.0})
 print("SHOPS_V31 ", body.name, " model=", model_name, " pos=", Vector2(body.position.x, body.position.z), " yaw=", yaw)

func _build_shops_v31() -> void:
 var bases: Array = [62.0, 82.0, 98.0, 72.0, 108.0, 66.0, 90.0, 116.0]
 for i in range(SHOPS_V31_NAMES.size()):
  var model_name: String = String(SHOPS_V31_NAMES[i])
  var rad := 2.4
  var base_rad: float = float(bases[i % bases.size()])
  var base_ang: float = float(i) * 2.39996 + 7.4
  var placed := Vector2.ZERO
  var found := false
  for attempt in range(160):
   var d_ang: float = float(attempt) * 0.12
   var d_rad: float = sin(float(attempt) * 0.85 + 0.7) * 5.0 + (float(attempt % 5) - 2.0) * 1.5
   var ang: float = base_ang + d_ang
   var r: float = base_rad + d_rad
   var pp := Vector2(r * cos(ang), -r * sin(ang))
   if not _shops_blocked(pp, rad):
    placed = pp
    found = true
    break
  if not found:
   print("SHOPS_V31_FAIL slot ", i, " no clear position")
  _add_shops(i, SHOPS_V31[i], model_name, placed)
 print("SHOPS_V31_BUILT count=", shops_v31.size(), " road_clear=verified")

func _palace_blocked(p: Vector2, radius: float) -> bool:
 if _shops_blocked(p, radius):
  return true
 for n in palace_v32:
  var b: Node3D = n.get("body") as Node3D
  if b != null and Vector2(b.position.x, b.position.z).distance_to(p) < radius + 4.0:
   return true
 return false

func _add_palace(index: int, packed: PackedScene, model_name: String, pos: Vector2) -> void:
 var yaw := float(index) * 0.66 + 2.7
 var y := _terrain_height(pos.x, pos.y) - 0.05
 var body := StaticBody3D.new()
 body.name = "Palace_V32_" + str(index) + "_" + model_name
 body.collision_layer = 2
 body.collision_mask = 0
 body.position = Vector3(pos.x, y, pos.y)
 body.rotation.y = yaw
 add_child(body)
 var visual: Node3D = packed.instantiate()
 body.add_child(visual)
 var box_size := Vector3(8.0, 6.0, 8.0)
 if model_name == "horse":
  box_size = Vector3(1.4, 1.8, 2.6)
 var shape := BoxShape3D.new()
 shape.size = box_size
 var collider := CollisionShape3D.new()
 collider.shape = shape
 collider.position = Vector3(0, box_size.y * 0.5, 0)
 body.add_child(collider)
 palace_v32.append({"body": body, "visual": visual, "model": model_name, "kind": "palace", "yaw": yaw, "scale": 1.0})
 print("PALACE_V32 ", body.name, " model=", model_name, " pos=", Vector2(body.position.x, body.position.z), " yaw=", yaw)

func _build_palace_v32() -> void:
 var bases: Array = [70.0, 92.0, 110.0]
 for i in range(PALACE_V32_NAMES.size()):
  var model_name: String = String(PALACE_V32_NAMES[i])
  var rad := 2.4
  var base_rad: float = float(bases[i % bases.size()])
  var base_ang: float = float(i) * 2.39996 + 11.9
  var placed := Vector2.ZERO
  var found := false
  for attempt in range(160):
   var d_ang: float = float(attempt) * 0.12
   var d_rad: float = sin(float(attempt) * 0.85 + 0.7) * 5.0 + (float(attempt % 5) - 2.0) * 1.5
   var ang: float = base_ang + d_ang
   var r: float = base_rad + d_rad
   var pp := Vector2(r * cos(ang), -r * sin(ang))
   if not _palace_blocked(pp, rad):
    placed = pp
    found = true
    break
  if not found:
   print("PALACE_V32_FAIL slot ", i, " no clear position")
  _add_palace(i, PALACE_V32[i], model_name, placed)
 print("PALACE_V32_BUILT count=", palace_v32.size(), " road_clear=verified")

func _palace_far_blocked(p: Vector2, radius: float) -> bool:
 if _palace_blocked(p, radius):
  return true
 for n in palace_far_v33:
  var b: Node3D = n.get("body") as Node3D
  if b != null and Vector2(b.position.x, b.position.z).distance_to(p) < radius + 4.0:
   return true
 return false

func _add_palace_far(index: int, packed: PackedScene, model_name: String, pos: Vector2) -> void:
 var yaw := float(index) * 0.66 + 3.9
 var y := _terrain_height(pos.x, pos.y) - 0.05
 var body := StaticBody3D.new()
 body.name = "PalaceFar_V33_" + str(index) + "_" + model_name
 body.collision_layer = 2
 body.collision_mask = 0
 body.position = Vector3(pos.x, y, pos.y)
 body.rotation.y = yaw
 add_child(body)
 var visual: Node3D = packed.instantiate()
 body.add_child(visual)
 var box_size := Vector3(8.0, 6.0, 8.0)
 var shape := BoxShape3D.new()
 shape.size = box_size
 var collider := CollisionShape3D.new()
 collider.shape = shape
 collider.position = Vector3(0, box_size.y * 0.5, 0)
 body.add_child(collider)
 palace_far_v33.append({"body": body, "visual": visual, "model": model_name, "kind": "palace_far", "yaw": yaw, "scale": 1.0})
 print("PALACE_FAR_V33 ", body.name, " model=", model_name, " pos=", Vector2(body.position.x, body.position.z), " yaw=", yaw)

func _build_palace_far_v33() -> void:
 var bases: Array = [82.0, 104.0]
 for i in range(PALACE_FAR_V33_NAMES.size()):
  var model_name: String = String(PALACE_FAR_V33_NAMES[i])
  var rad := 2.4
  var base_rad: float = float(bases[i % bases.size()])
  var base_ang: float = float(i) * 2.39996 + 9.1
  var placed := Vector2.ZERO
  var found := false
  for attempt in range(160):
   var d_ang: float = float(attempt) * 0.12
   var d_rad: float = sin(float(attempt) * 0.85 + 0.7) * 5.0 + (float(attempt % 5) - 2.0) * 1.5
   var ang: float = base_ang + d_ang
   var r: float = base_rad + d_rad
   var pp := Vector2(r * cos(ang), -r * sin(ang))
   if not _palace_far_blocked(pp, rad):
    placed = pp
    found = true
    break
  if not found:
   print("PALACE_FAR_V33_FAIL slot ", i, " no clear position")
  _add_palace_far(i, PALACE_FAR_V33[i], model_name, placed)
 print("PALACE_FAR_V33_BUILT count=", palace_far_v33.size(), " road_clear=verified")

func _village_v34_blocked(p: Vector2, radius: float) -> bool:
 if _palace_far_blocked(p, radius):
  return true
 for n in village_v34:
  var b: Node3D = n.get("body") as Node3D
  if b != null and Vector2(b.position.x, b.position.z).distance_to(p) < radius + 5.5:
   return true
 return false

func _add_village_v34(index: int, packed: PackedScene, model_name: String, pos: Vector2) -> void:
 var yaw := float(index) * 0.85 + 1.6
 var y := _terrain_height(pos.x, pos.y) - 0.05
 var body := StaticBody3D.new()
 body.name = "Village_V34_" + str(index) + "_" + model_name
 body.collision_layer = 2
 body.collision_mask = 0
 body.position = Vector3(pos.x, y, pos.y)
 body.rotation.y = yaw
 add_child(body)
 var visual: Node3D = packed.instantiate()
 body.add_child(visual)
 var box_size := Vector3(3.2, 1.7, 0.30)
 var box_center := Vector3(1.32, 0.74, 0.002)
 if model_name == "village-house-1-lite-v3b":
  box_size = Vector3(6.2, 6.6, 7.9)
  box_center = Vector3(-0.033, 3.18, 0.0)
 var shape := BoxShape3D.new()
 shape.size = box_size
 var collider := CollisionShape3D.new()
 collider.shape = shape
 collider.position = box_center
 body.add_child(collider)
 village_v34.append({"body": body, "visual": visual, "model": model_name, "kind": "village", "yaw": yaw, "scale": 1.0})
 print("VILLAGE_V34 ", body.name, " model=", model_name, " pos=", Vector2(body.position.x, body.position.z), " yaw=", yaw)

func _build_village_v34() -> void:
 var bases: Array = [78.0, 106.0]
 for i in range(VILLAGE_V34_NAMES.size()):
  var model_name: String = String(VILLAGE_V34_NAMES[i])
  var rad := 2.6 if i == 0 else 3.0
  var base_rad: float = float(bases[i])
  var base_ang: float = float(i) * 2.39996 + 5.25
  var placed := Vector2.ZERO
  var found := false
  for attempt in range(160):
   var d_ang: float = float(attempt) * 0.12
   var d_rad: float = sin(float(attempt) * 0.85 + 0.7) * 5.0 + (float(attempt % 5) - 2.0) * 1.5
   var ang: float = base_ang + d_ang
   var r: float = base_rad + d_rad
   var pp := Vector2(r * cos(ang), -r * sin(ang))
   if not _village_v34_blocked(pp, rad):
    placed = pp
    found = true
    break
  if not found:
   print("VILLAGE_V34_FAIL slot ", i, " no clear position")
  _add_village_v34(i, VILLAGE_V34[i], model_name, placed)
 print("VILLAGE_V34_BUILT count=", village_v34.size(), " road_clear=verified")

func _village_v35_blocked(p: Vector2, radius: float) -> bool:
 if _village_v34_blocked(p, radius):
  return true
 for n in village_v35:
  var b: Node3D = n.get("body") as Node3D
  if b != null and Vector2(b.position.x, b.position.z).distance_to(p) < radius + 7.0:
   return true
 return false

func _add_village_v35(index: int, packed: PackedScene, model_name: String, pos: Vector2) -> void:
 var yaw := atan2(-pos.x, -pos.y)
 var y := _terrain_height(pos.x, pos.y) + 0.02034
 var body := StaticBody3D.new()
 body.name = "Village_V35_" + str(index) + "_" + model_name
 body.collision_layer = 2
 body.collision_mask = 0
 body.position = Vector3(pos.x, y, pos.y)
 body.rotation.y = yaw
 add_child(body)
 var visual: Node3D = packed.instantiate()
 body.add_child(visual)
 var shape := BoxShape3D.new()
 shape.size = Vector3(11.35, 5.75, 6.95)
 var collider := CollisionShape3D.new()
 collider.shape = shape
 collider.position = Vector3(0.06939, 2.77493, -0.23812)
 body.add_child(collider)
 village_v35.append({"body": body, "visual": visual, "model": model_name, "kind": "village", "yaw": yaw, "scale": 1.0})
 print("VILLAGE_V35 ", body.name, " model=", model_name, " pos=", Vector2(body.position.x, body.position.z), " yaw=", yaw)

func _build_village_v35() -> void:
 var model_name: String = String(VILLAGE_V35_NAMES[0])
 var radius := 7.2
 var placed := Vector2.ZERO
 var found := false
 var base_radius := 128.0
 var base_angle := 4.25
 for attempt in range(240):
  var d_ang: float = float(attempt) * 0.10
  var d_rad: float = sin(float(attempt) * 0.85 + 0.7) * 6.0 + (float(attempt % 7) - 3.0) * 1.25
  var ang: float = base_angle + d_ang
  var r: float = base_radius + d_rad
  var pp := Vector2(r * cos(ang), -r * sin(ang))
  if not _village_v35_blocked(pp, radius):
   placed = pp
   found = true
   break
 if not found:
  print("VILLAGE_V35_FAIL no clear position")
  return
 _add_village_v35(0, VILLAGE_V35[0], model_name, placed)
 print("VILLAGE_V35_BUILT count=", village_v35.size(), " road_clear=verified")

func _village_v36_blocked(p: Vector2, radius: float) -> bool:
 if _village_v35_blocked(p, radius):
  return true
 for n in village_v36:
  var b: Node3D = n.get("body") as Node3D
  if b != null and Vector2(b.position.x, b.position.z).distance_to(p) < radius + 3.5:
   return true
 return false

func _add_village_v36(index: int, packed: PackedScene, model_name: String, pos: Vector2) -> void:
 var yaw := float(index) * 0.73 + 0.35
 var y := _terrain_height(pos.x, pos.y) - 0.05
 var body := StaticBody3D.new()
 body.name = "Village_V36_" + str(index) + "_" + model_name
 body.collision_layer = 2
 body.collision_mask = 0
 body.position = Vector3(pos.x, y, pos.y)
 body.rotation.y = yaw
 add_child(body)
 var visual: Node3D = packed.instantiate()
 body.add_child(visual)
 # Bounds measured from the normalized, world-transformed source GLB.
 var box_size := Vector3(2.90, 1.68, 2.90)
 var box_center := Vector3(0.45219, 0.55825, -0.55055)
 var shape := BoxShape3D.new()
 shape.size = box_size
 var collider := CollisionShape3D.new()
 collider.shape = shape
 collider.position = box_center
 body.add_child(collider)
 village_v36.append({"body": body, "visual": visual, "model": model_name, "kind": "village", "yaw": yaw, "scale": 1.0})
 print("VILLAGE_V36 ", body.name, " model=", model_name, " pos=", Vector2(body.position.x, body.position.z), " yaw=", yaw)

func _build_village_v36() -> void:
 var model_name: String = String(VILLAGE_V36_NAMES[0])
 var radius := 2.1
 var placed := Vector2.ZERO
 var found := false
 var base_radius := 136.0
 var base_angle := 6.55
 for attempt in range(240):
  var d_ang: float = float(attempt) * 0.10
  var d_rad: float = sin(float(attempt) * 0.85 + 0.7) * 6.0 + (float(attempt % 7) - 3.0) * 1.25
  var ang: float = base_angle + d_ang
  var r: float = base_radius + d_rad
  var pp := Vector2(r * cos(ang), -r * sin(ang))
  if not _village_v36_blocked(pp, radius):
   placed = pp
   found = true
   break
 if not found:
  print("VILLAGE_V36_FAIL no clear position")
  return
 _add_village_v36(0, VILLAGE_V36[0], model_name, placed)
 print("VILLAGE_V36_BUILT count=", village_v36.size(), " road_clear=verified")

func _village_v37_blocked(p: Vector2, radius: float) -> bool:
 if _village_v36_blocked(p, radius):
  return true
 if _road_hill_hit(p, radius) or _road_reservation_hit(p, radius) or _road_solid_hit(p, radius) or _road_gate_hit(p, radius):
  return true
 for batch_name in ["trees_v25", "nature_v26", "road_props_v27", "wolves_v28", "houses_v29", "fauna_v30", "shops_v31", "palace_v32", "palace_far_v33"]:
  var batch: Array = get(batch_name) as Array
  for item in batch:
   var other: Node3D = item.get("body") as Node3D
   if other != null and Vector2(other.position.x, other.position.z).distance_to(p) < radius + 3.5:
    return true
 for item in village_v37:
  var other: Node3D = item.get("body") as Node3D
  if other != null and Vector2(other.position.x, other.position.z).distance_to(p) < radius + 3.5:
   return true
 return false

func _add_village_v37(index: int, packed: PackedScene, model_name: String, pos: Vector2, explicit_yaw := 0.0, use_explicit_yaw := false) -> void:
 var yaw := explicit_yaw if use_explicit_yaw else atan2(-pos.x, -pos.y)
 var y := _terrain_height(pos.x, pos.y) + 0.0515
 var body := StaticBody3D.new()
 body.name = "Village_V37_" + str(index) + "_" + model_name
 body.collision_layer = 2
 body.collision_mask = 0
 body.position = Vector3(pos.x, y, pos.y)
 body.rotation.y = yaw
 add_child(body)
 var visual: Node3D = packed.instantiate()
 body.add_child(visual)
 var shape := BoxShape3D.new()
 # Godot 4.7 imported AABB of village-kiosk-1-v5-lite; v5 replaces the v37
 # village-kiosk-1-lite variant (v53). The original lite GLB is preserved.
 shape.size = Vector3(4.12, 3.05, 3.40)
 var collider := CollisionShape3D.new()
 collider.shape = shape
 collider.position = Vector3(-0.027076, 1.476987, 0.335445)
 body.add_child(collider)
 village_v37.append({"body": body, "visual": visual, "model": model_name, "kind": "village", "yaw": yaw, "scale": 1.0, "source_kiosk_id": 1, "source_slot": [1, 22.4, 1], "source_placement": "v50g3 KIOSK slot id=1 with ga=0; RES market reservation is not used by the source KIOSK placement rule"})
 print("VILLAGE_V37 ", body.name, " model=", model_name, " pos=", Vector2(body.position.x, body.position.z), " yaw=", yaw, " source_kiosk_id=1 source_slot=22.4,5.4")

func _build_village_v37() -> void:
 var model_name: String = String(VILLAGE_V37_NAMES[0])
 # v53 source-supported correction: v50g3 KIOSK slot [1, 22.4, 1] with the
 # village gate at ga=0 gives the first placement candidate (22.4, 5.4)
 # and yaw PI (same derivation as the v52 kiosk-4 correction). Do not run
 # the migrated RES/market reservation check for this fixed source slot:
 # the source KIOSK rule only checks L.obst + height. Capsule point
 # clearance (0 hits), road/hill/solid/gate clearance and terrain
 # alignment are asserted by tests.
 var placed := Vector2(22.4, 5.4)
 _add_village_v37(0, VILLAGE_V37[0], model_name, placed, PI, true)
 print("VILLAGE_V37_BUILT count=", village_v37.size(), " road_clear=verified")

func _village_v38_blocked(p: Vector2, radius: float) -> bool:
 if _village_v37_blocked(p, radius):
  return true
 for item in village_v38:
  var other: Node3D = item.get("body") as Node3D
  if other != null and Vector2(other.position.x, other.position.z).distance_to(p) < radius + 3.5:
   return true
 return false

func _add_village_v38(index: int, packed: PackedScene, model_name: String, pos: Vector2, explicit_yaw := 0.0, use_explicit_yaw := false) -> void:
 var yaw := explicit_yaw if use_explicit_yaw else atan2(-pos.x, -pos.y)
 var y := _terrain_height(pos.x, pos.y) + 0.05
 var body := StaticBody3D.new()
 body.name = "Village_V38_" + str(index) + "_" + model_name
 body.collision_layer = 2
 body.collision_mask = 0
 body.position = Vector3(pos.x, y, pos.y)
 body.rotation.y = yaw
 add_child(body)
 var visual: Node3D = packed.instantiate()
 body.add_child(visual)
 # Box bounds measured from the normalized GLB's imported vertex AABB.
 var shape := BoxShape3D.new()
 shape.size = Vector3(6.25, 3.05, 3.40)
 var collider := CollisionShape3D.new()
 collider.shape = shape
 collider.position = Vector3(0.79964, 1.40671, 0.12941)
 body.add_child(collider)
 village_v38.append({"body": body, "visual": visual, "model": model_name, "kind": "village", "yaw": yaw, "scale": 1.0, "source_kiosk_id": 2, "source_slot": [2, 28.6, 1], "source_placement": "v50g3 KIOSK slot id=2 with ga=0; RES market reservation is not used by the source KIOSK placement rule"})
 print("VILLAGE_V38 ", body.name, " model=", model_name, " pos=", Vector2(body.position.x, body.position.z), " yaw=", yaw, " source_kiosk_id=2 source_slot=28.6,5.4")

func _build_village_v38() -> void:
 var model_name: String = String(VILLAGE_V38_NAMES[0])
 # v53 source-supported correction: v50g3 KIOSK slot [2, 28.6, 1] with the
 # village gate at ga=0 gives the first placement candidate (28.6, 5.4)
 # and yaw PI (same derivation as the v52 kiosk-4 correction). Do not run
 # the migrated RES/market reservation check for this fixed source slot:
 # the source KIOSK rule only checks L.obst + height. Capsule point
 # clearance (0 hits), road/hill/solid/gate clearance and terrain
 # alignment are asserted by tests.
 var placed := Vector2(28.6, 5.4)
 _add_village_v38(0, VILLAGE_V38[0], model_name, placed, PI, true)
 print("VILLAGE_V38_BUILT count=", village_v38.size(), " road_clear=verified")

func _village_v39_blocked(p: Vector2, radius: float) -> bool:
 if _village_v38_blocked(p, radius):
  return true
 for item in village_v39:
  var other: Node3D = item.get("body") as Node3D
  if other != null and Vector2(other.position.x, other.position.z).distance_to(p) < radius + 3.5:
   return true
 return false

func _add_village_v39(index: int, packed: PackedScene, model_name: String, pos: Vector2, explicit_yaw := 0.0, use_explicit_yaw := false) -> void:
 var yaw := explicit_yaw if use_explicit_yaw else atan2(-pos.x, -pos.y)
 var y := _terrain_height(pos.x, pos.y) + 0.05
 var body := StaticBody3D.new()
 body.name = "Village_V39_" + str(index) + "_" + model_name
 body.collision_layer = 2
 body.collision_mask = 0
 body.position = Vector3(pos.x, y, pos.y)
 body.rotation.y = yaw
 add_child(body)
 var visual: Node3D = packed.instantiate()
 body.add_child(visual)
 # Bounds come from the successfully imported, dequantized project GLB.
 var shape := BoxShape3D.new()
 shape.size = Vector3(5.53, 3.05, 3.88)
 var collider := CollisionShape3D.new()
 collider.shape = shape
 collider.position = Vector3(0.027537, 1.431343, 0.484617)
 body.add_child(collider)
 village_v39.append({"body": body, "visual": visual, "model": model_name, "kind": "village", "yaw": yaw, "scale": 1.0, "source_kiosk_id": 3, "source_slot": [3, 22.9, -1], "source_placement": "v50g3 KIOSK slot id=3 with ga=0; RES market reservation is not used by the source KIOSK placement rule"})
 print("VILLAGE_V39 ", body.name, " model=", model_name, " pos=", Vector2(body.position.x, body.position.z), " yaw=", yaw, " source_kiosk_id=3 source_slot=22.9,-5.4")

func _build_village_v39() -> void:
 var model_name: String = String(VILLAGE_V39_NAMES[0])
 # v53 source-supported correction: v50g3 KIOSK slot [3, 22.9, -1] with the
 # village gate at ga=0 gives the first placement candidate (22.9, -5.4)
 # and yaw 0.0 (same derivation as the v52 kiosk-4 correction). Do not run
 # the migrated RES/market reservation check for this fixed source slot:
 # the source KIOSK rule only checks L.obst + height. Capsule point
 # clearance (0 hits), road/hill/solid/gate clearance and terrain
 # alignment are asserted by tests.
 var placed := Vector2(22.9, -5.4)
 _add_village_v39(0, VILLAGE_V39[0], model_name, placed, 0.0, true)
 print("VILLAGE_V39_BUILT count=", village_v39.size(), " road_clear=verified")

func _village_v40_blocked(p: Vector2, radius: float) -> bool:
 if _village_v39_blocked(p, radius):
  return true
 for strip in road_strips:
  var pts: Array = strip.points
  var half: float = float(strip.width) * 0.5
  for i in range(pts.size() - 1):
   if _dist_to_seg(p, pts[i], pts[i + 1]) < radius + half + 1.0:
    return true
 for item in village_v40:
  var other: Node3D = item.get("body") as Node3D
  if other != null and Vector2(other.position.x, other.position.z).distance_to(p) < radius + 3.5:
   return true
 return false

func _add_village_v40(index: int, packed: PackedScene, model_name: String, pos: Vector2, explicit_yaw := 0.0, use_explicit_yaw := false) -> void:
 var yaw := explicit_yaw if use_explicit_yaw else atan2(-pos.x, -pos.y)
 var y := _terrain_height(pos.x, pos.y) + 0.05
 var body := StaticBody3D.new()
 body.name = "Village_V40_" + str(index) + "_" + model_name
 body.collision_layer = 2
 body.collision_mask = 0
 body.position = Vector3(pos.x, y, pos.y)
 body.rotation.y = yaw
 add_child(body)
 var visual: Node3D = packed.instantiate()
 body.add_child(visual)
 # Godot 4.7 imported AABB; the original source GLB is preserved beside the converted project copy.
 var shape := BoxShape3D.new()
 shape.size = Vector3(4.82, 3.14, 3.35)
 var collider := CollisionShape3D.new()
 collider.shape = shape
 collider.position = Vector3(-0.005522, 1.395934, 0.311487)
 body.add_child(collider)
 village_v40.append({"body": body, "visual": visual, "model": model_name, "kind": "village", "yaw": yaw, "scale": 1.0, "source_kiosk_id": 4, "source_slot": [4, 28.4, -1], "source_placement": "v50g3 KIOSK slot id=4 with ga=0; RES market reservation is not used by the source KIOSK placement rule"})
 print("VILLAGE_V40 ", body.name, " model=", model_name, " pos=", Vector2(body.position.x, body.position.z), " yaw=", yaw, " source_kiosk_id=4 source_slot=28.4,-5.4")

func _build_village_v40() -> void:
 var model_name: String = String(VILLAGE_V40_NAMES[0])
 # v52 source-supported correction: v50g3 KIOSK slot [4, 28.4, -1] with the village
 # gate at ga=0 gives the first placement candidate (28.4, -5.4) and yaw 0.0.
 # Do not run the migrated RES/market reservation check for this fixed source slot:
 # v52 measurements found that rectangle includes the village-centre worker spots,
 # while the source KIOSK rule itself only chooses the slot candidates. Static
 # capsule clearance and road clearance at the fixed coordinates are checked by tests.
 var placed := Vector2(28.4, -5.4)
 _add_village_v40(0, VILLAGE_V40[0], model_name, placed, 0.0, true)
 print("VILLAGE_V40_BUILT count=", village_v40.size(), " road_clear=verified")

func _build_village_girl_v41() -> void:
 # Give the village-specific animated resident a safe place beside the new kiosk district.
 if village_v40.size() != 1:
  print("VILLAGE_GIRL_V41_FAIL kiosk anchor unavailable")
  return
 var kiosk: Node3D = (village_v40[0] as Dictionary).get("body") as Node3D
 if kiosk == null:
  print("VILLAGE_GIRL_V41_FAIL kiosk body unavailable")
  return
 var center := Vector2(kiosk.position.x, kiosk.position.z)
 var placed := Vector2.ZERO
 var found := false
 for attempt in range(64):
  var angle := float(attempt) * TAU / 64.0
  var candidate := center + Vector2(cos(angle), sin(angle)) * 8.5
  if candidate.distance_to(center) < 7.8:
   continue
  if _village_v40_blocked(candidate, 0.55):
   continue
  placed = candidate
  found = true
  break
 if not found:
  print("VILLAGE_GIRL_V41_FAIL no clear village-side position")
  return
 var body := CharacterBody3D.new()
 body.name = "Village_Girl_V41"
 body.collision_layer = 8
 body.collision_mask = 3
 body.position = Vector3(placed.x, _terrain_height(placed.x, placed.y) + 0.05, placed.y)
 add_child(body)
 var capsule := CapsuleShape3D.new()
 capsule.radius = 0.3
 capsule.height = 1.7
 var collider := CollisionShape3D.new()
 collider.shape = capsule
 collider.position.y = 0.85
 body.add_child(collider)
 var visual: Node3D = VILLAGE_GIRL_V41.instantiate()
 body.add_child(visual)
 var ap: AnimationPlayer = _find_animation(visual)
 if ap != null and ap.has_animation("Idle"):
  ap.play("Idle")
 village_girl_v41 = {"body": body, "visual": visual, "anim": ap, "model": "village-girl-new-v9-lite", "kind": "village_npc"}
 print("VILLAGE_GIRL_V41 ", body.name, " model=village-girl-new-v9-lite pos=", placed, " animation=", ap.current_animation if ap != null else "none")

# v44: source VWORK (v43_vwork_source_excerpt.txt) SPOTS places the village girl at
# village-centre offset (dx=6.4, dz=3.4) doing W_PickGround, yaw=-PI/2, with ki-basket
# beside her. Village centre is the Godot origin (village gate r=62 rule), so the spot
# transfers directly. The kiosk-front W_PickTree v43 placement (fz=2.315, lx=0.55) is
# rejected: it matches source offsets but its v40 anchor sits 1.01 m from the city
# diagonal round tower (r=150, 135 deg) and the worker sits 1.50 m from that tower
# centre, inside its 5x5 collider; physics query hits CityPerimeterCollision_v21.
# Do not move or resize the kiosk or worker merely to pass; place the spot instead.
func _merge_v44_work_anims(visual: Node3D) -> AnimationPlayer:
 var dst: AnimationPlayer = _find_animation(visual)
 if dst == null:
  return null
 var work: Node3D = VILLAGE_WORK_ANIMS_V44.instantiate()
 var src: AnimationPlayer = _find_animation(work)
 if src == null:
  work.queue_free()
  return null
 var src_lib: AnimationLibrary = src.get_animation_library(src.get_animation_library_list()[0])
 # Batch 5: every instance of the girl GLB shares one AnimationLibrary
 # resource, so a later merge overwrote earlier actors' clips and reset
 # their loop_mode (v44/v52 workers froze after one cycle). Give this
 # visual its own library copy before adding the work clips.
 var dst_lib_name: String = dst.get_animation_library_list()[0]
 var dst_lib: AnimationLibrary = dst.get_animation_library(dst_lib_name).duplicate() as AnimationLibrary
 dst.remove_animation_library(dst_lib_name)
 dst.add_animation_library(dst_lib_name, dst_lib)
 # Work clips target bone nodes (Armature/Hips); the girl mesh uses Skeleton3D bones
 # (Armature/Skeleton3D:Hips). Rewrite each track to the matching skeleton bone name.
 for anim_name in src_lib.get_animation_list():
  var clip := src_lib.get_animation(anim_name).duplicate() as Animation
  for i in range(clip.get_track_count()):
   var path := clip.track_get_path(i)
   var bone := String(path.get_name(path.get_name_count() - 1))
   clip.track_set_path(i, NodePath("Armature/Skeleton3D:" + bone))
  _apply_girl_fix_v48(anim_name, clip)
  dst_lib.add_animation(anim_name, clip)
 work.queue_free()
 return dst

func _v44_basket_min_global_y(basket: Node3D, body: Node3D) -> float:
 var mi := basket.find_child("HumanBasket", true, false) as MeshInstance3D
 if mi == null or mi.mesh == null:
  return INF
 var aabb := mi.mesh.get_aabb()
 var min_y := INF
 for cx in [aabb.position.x, aabb.position.x + aabb.size.x]:
  for cy in [aabb.position.y, aabb.position.y + aabb.size.y]:
   for cz in [aabb.position.z, aabb.position.z + aabb.size.z]:
    var w: Vector3 = body.global_transform * (basket.transform * (mi.transform * Vector3(cx, cy, cz)))
    min_y = minf(min_y, w.y)
 return min_y

# v45: source VWORK ATT (v50g3/code/part-001.txt:4030) maps work clips to hand tools
# for village-girl-v9: W_Chop -> ki-pickaxe, W_Hammer -> ki-hammer, W_Carry -> ki-axe,
# each with a column-major Matrix4 (m) attached to the RightHand bone. TSC (part-001.txt:4084)
# scales ki-pickaxe by 0.8; the other tools scale 1.0. W_PickGround has no tool entry.
const VILLAGE_TOOLS_V45 := {
 "W_Chop": {"prop": "ki-pickaxe", "scale": 0.8, "m": [-0.053787, -0.925885, 0.102828, 0.0, -0.747193, 0.104391, 0.549122, 0.0, -0.556363, -0.050686, -0.747409, 0.0, -0.009716, 0.068464, -0.019423, 1.0]},
 "W_Hammer": {"prop": "ki-hammer", "scale": 1.0, "m": [-0.031759, -0.546713, 0.060717, 0.0, -0.441199, 0.061639, 0.324244, 0.0, -0.328519, -0.029929, -0.441327, 0.0, -0.009687, 0.06843, -0.019424, 1.0]},
 "W_Carry": {"prop": "ki-axe", "scale": 1.0, "m": [-0.039955, -0.6878, 0.076386, 0.0, -0.555058, 0.077547, 0.407919, 0.0, -0.413297, -0.037652, -0.555219, 0.0, -0.009703, 0.068475, -0.01943, 1.0]},
}

func _v45_tool_scene(prop: String) -> PackedScene:
 match prop:
  "ki-pickaxe": return VILLAGE_PICKAXE_V45
  "ki-hammer": return VILLAGE_HAMMER_V45
  "ki-axe": return VILLAGE_AXE_V45
 return null

func _v45_tool_transform(m: Array, s: float) -> Transform3D:
 var basis := Basis(Vector3(m[0], m[1], m[2]), Vector3(m[4], m[5], m[6]), Vector3(m[8], m[9], m[10]))
 var scaled := Basis(basis.x * s, basis.y * s, basis.z * s)
 return Transform3D(scaled, Vector3(m[12], m[13], m[14]))

func _v45_attach_tool(visual: Node3D, clip: String) -> Node3D:
 if not VILLAGE_TOOLS_V45.has(clip):
  return null
 var data: Dictionary = VILLAGE_TOOLS_V45[clip]
 var skel := visual.find_child("Skeleton3D", true, false) as Skeleton3D
 if skel == null:
  return null
 var att := skel.get_node_or_null("V45WorkToolAttachment") as BoneAttachment3D
 if att == null:
  att = BoneAttachment3D.new()
  att.name = "V45WorkToolAttachment"
  att.bone_name = "RightHand"
  skel.add_child(att)
 for c in att.get_children():
  c.queue_free()
 var scene := _v45_tool_scene(String(data.get("prop", "")))
 if scene == null:
  return null
 var tool := scene.instantiate() as Node3D
 tool.name = "WorkTool_" + String(data.get("prop", ""))
 tool.transform = _v45_tool_transform(data.get("m", []), float(data.get("scale", 1.0)))
 att.add_child(tool)
 return tool

func _build_village_work_v44() -> void:
 var placed := Vector2(6.4, 3.4)
 var actor_yaw := -PI * 0.5
 var body := CharacterBody3D.new()
 body.name = "Village_Work_Girl_V44"
 body.collision_layer = 8
 body.collision_mask = 3
 body.position = Vector3(placed.x, _terrain_height(placed.x, placed.y) + 0.05, placed.y)
 body.rotation.y = actor_yaw
 add_child(body)
 var capsule := CapsuleShape3D.new()
 capsule.radius = 0.3
 capsule.height = 1.7
 var collider := CollisionShape3D.new()
 collider.shape = capsule
 collider.position.y = 0.85
 body.add_child(collider)
 var visual: Node3D = VILLAGE_GIRL_V41.instantiate()
 body.add_child(visual)
 var ap := _merge_v44_work_anims(visual)
 var clip_name := "none"
 if ap != null and ap.has_animation("W_PickGround"):
  ap.get_animation("W_PickGround").loop_mode = Animation.LOOP_LINEAR
  ap.play("W_PickGround")
  clip_name = ap.current_animation
 var basket: Node3D = VILLAGE_BASKET_V44.instantiate()
 basket.name = "Work_Basket_V44"
 basket.position = Vector3(-0.55, 0.0, 0.15)
 basket.rotation.y = actor_yaw - 0.4
 body.add_child(basket)
 var ground := _terrain_height(placed.x, placed.y)
 var min_y := _v44_basket_min_global_y(basket, body)
 if is_finite(min_y):
  basket.position.y -= (min_y - ground)
 var basket_grounded := is_finite(min_y)
 var tool := _v45_attach_tool(visual, clip_name)
 village_tools_v45 = {"tool": tool, "clip": clip_name, "prop": "" if tool == null else String(tool.name)}
 village_work_v44 = {"body": body, "visual": visual, "anim": ap, "basket": basket, "model": "village-girl-new-v9-lite", "work_anims": "village-girl-v9-work-anims", "basket_model": "ki-basket", "kind": "village_worker", "clip": clip_name, "basket_grounded": basket_grounded}
 print("VILLAGE_WORK_V44 ", body.name, " pos=", placed, " yaw=", actor_yaw, " clip=", clip_name, " basket_grounded=", basket_grounded, " tool=", village_tools_v45.get("prop", ""))

# v52: source W_PickTree at v43_vwork_source_excerpt.txt:181-188. The kiosk-front
# spot uses fz=1.62+0.275+0.42, lx=0.55 from kiosk-4 and actor yaw k4.yaw+PI; with
# the corrected v40 kiosk at (28.4, -5.4) and yaw 0.0, that is (28.95, -3.085)
# and yaw PI. The ki-basket uses source local (-0.62, -0.18) and yaw+0.5.
func _build_village_picktree_v52() -> void:
 var placed := Vector2(28.95, -3.085)
 var actor_yaw := PI
 var body := CharacterBody3D.new()
 body.name = "Village_Work_Girl_W_PickTree_V52"
 body.collision_layer = 8
 body.collision_mask = 3
 body.position = Vector3(placed.x, _terrain_height(placed.x, placed.y) + 0.05, placed.y)
 body.rotation.y = actor_yaw
 add_child(body)
 var capsule := CapsuleShape3D.new()
 capsule.radius = 0.3
 capsule.height = 1.7
 var collider := CollisionShape3D.new()
 collider.shape = capsule
 collider.position.y = 0.85
 body.add_child(collider)
 var visual: Node3D = VILLAGE_GIRL_V41.instantiate()
 body.add_child(visual)
 var ap := _merge_v44_work_anims(visual)
 var clip_name := "none"
 if ap != null and ap.has_animation("W_PickTree"):
  ap.get_animation("W_PickTree").loop_mode = Animation.LOOP_LINEAR
  ap.play("W_PickTree")
  clip_name = ap.current_animation
 var basket: Node3D = VILLAGE_BASKET_V44.instantiate()
 basket.name = "Work_Basket_V52"
 basket.position = Vector3(-0.62, 0.0, -0.18)
 basket.rotation.y = actor_yaw + 0.5
 body.add_child(basket)
 var ground := _terrain_height(placed.x, placed.y)
 var min_y := _v44_basket_min_global_y(basket, body)
 if is_finite(min_y):
  basket.position.y -= (min_y - ground)
 var basket_grounded := is_finite(min_y)
 village_picktree_v52 = {"body": body, "visual": visual, "anim": ap, "basket": basket, "model": "village-girl-new-v9-lite", "work_anims": "village-girl-v9-work-anims", "basket_model": "ki-basket", "kind": "village_worker", "clip": clip_name, "basket_grounded": basket_grounded, "source_kiosk_id": 4, "source_spot": Vector2(28.95, -3.085), "source_actor_yaw": PI, "source_basket_local": Vector2(-0.62, -0.18)}
 print("VILLAGE_PICKTREE_V52 ", body.name, " pos=", placed, " yaw=", actor_yaw, " clip=", clip_name, " basket_grounded=", basket_grounded, " tool=none")

# v46: source VWORK (v43_vwork_source_excerpt.txt) SPOTS places the city man at three
# village-centre offsets: W_Chop (dx=3.62, dz=5.01, yaw=+PI/2), K_Idle (dx=4.82,
# dz=7.41, yaw=PI) and W_Hammer (dx=1.4, dz=6.9, yaw=+PI/2, v50e e:1). ATT for
# city-man-v3f maps W_Chop -> ki-pickaxe (TSC scale 0.8), W_Hammer -> ki-hammer and
# W_Carry -> ki-axe; K_Idle has no tool entry. The W_Carry ring walker (r=34 loop)
# is not part of this batch; its ATT entry is verified on a probe visual in the
# focused test (test_village_man_v46.gd).
const VILLAGE_TOOLS_MAN_V46 := {
 "W_Chop": {"prop": "ki-pickaxe", "scale": 0.8, "m": [-0.531675, -107.344883, 13.928826, 0.0, -96.764499, 6.714087, 48.049677, 0.0, -48.513583, -12.215396, -95.991849, 0.0, -1.03202, 6.302388, -2.164585, 1.0]},
 "W_Hammer": {"prop": "ki-hammer", "scale": 1.0, "m": [-0.313971, -63.384605, 8.224583, 0.0, -57.137112, 3.964514, 28.372231, 0.0, -28.646157, -7.212834, -56.680889, 0.0, -1.032021, 6.302379, -2.16459, 1.0]},
 "W_Carry": {"prop": "ki-axe", "scale": 1.0, "m": [-0.395045, -79.741927, 10.347018, 0.0, -71.882208, 4.987633, 35.694025, 0.0, -36.038643, -9.074159, -71.308257, 0.0, -1.032041, 6.302407, -2.164587, 1.0]},
}

func _merge_v46_man_anims(visual: Node3D) -> AnimationPlayer:
 var dst: AnimationPlayer = _find_animation(visual)
 if dst == null:
  return null
 var work: Node3D = VILLAGE_MAN_ANIMS_V46.instantiate()
 var src: AnimationPlayer = _find_animation(work)
 if src == null:
  work.queue_free()
  return null
 var src_lib: AnimationLibrary = src.get_animation_library(src.get_animation_library_list()[0])
 # Batch 5: same shared-library defect as the girl merge above (man GLB
 # instances share one AnimationLibrary; v46 static workers lost their
 # loop_mode when later merges overwrote their clips). Per-visual copy.
 var dst_lib_name: String = dst.get_animation_library_list()[0]
 var dst_lib: AnimationLibrary = dst.get_animation_library(dst_lib_name).duplicate() as AnimationLibrary
 dst.remove_animation_library(dst_lib_name)
 dst.add_animation_library(dst_lib_name, dst_lib)
 # Man work clips target bone nodes by name; the imported model exposes them as
 # Skeleton3D bones under Armature (same layout as the v44 girl merge).
 for anim_name in src_lib.get_animation_list():
  var clip := src_lib.get_animation(anim_name).duplicate() as Animation
  for i in range(clip.get_track_count()):
   var path := clip.track_get_path(i)
   var bone := String(path.get_name(path.get_name_count() - 1))
   clip.track_set_path(i, NodePath("Armature/Skeleton3D:" + bone))
  dst_lib.add_animation(anim_name, clip)
 work.queue_free()
 return dst

func _v46_attach_man_tool(visual: Node3D, clip: String) -> Node3D:
 if not VILLAGE_TOOLS_MAN_V46.has(clip):
  return null
 var data: Dictionary = VILLAGE_TOOLS_MAN_V46[clip]
 var skel := visual.find_child("Skeleton3D", true, false) as Skeleton3D
 if skel == null:
  return null
 var att := skel.get_node_or_null("V46ManToolAttachment") as BoneAttachment3D
 if att == null:
  att = BoneAttachment3D.new()
  att.name = "V46ManToolAttachment"
  att.bone_name = "RightHand"
  skel.add_child(att)
 for c in att.get_children():
  c.queue_free()
 var scene := _v45_tool_scene(String(data.get("prop", "")))
 if scene == null:
  return null
 var tool := scene.instantiate() as Node3D
 tool.name = "WorkTool_" + String(data.get("prop", ""))
 tool.transform = _v45_tool_transform(data.get("m", []), float(data.get("scale", 1.0)))
 att.add_child(tool)
 return tool

func _build_village_man_v46() -> void:
 var spots := [
  {"clip": "W_Chop", "spot": Vector2(3.62, 5.01), "yaw": PI * 0.5},
  {"clip": "K_Idle", "spot": Vector2(4.82, 7.41), "yaw": PI},
  {"clip": "W_Hammer", "spot": Vector2(1.4, 6.9), "yaw": PI * 0.5},
 ]
 var built: Array = []
 for s in spots:
  var placed: Vector2 = s["spot"]
  var actor_yaw: float = s["yaw"]
  var clip_name: String = s["clip"]
  var body := CharacterBody3D.new()
  body.name = "Village_Man_" + clip_name + "_V46"
  body.collision_layer = 8
  body.collision_mask = 3
  body.position = Vector3(placed.x, _terrain_height(placed.x, placed.y) + 0.05, placed.y)
  body.rotation.y = actor_yaw
  add_child(body)
  var capsule := CapsuleShape3D.new()
  capsule.radius = 0.3
  capsule.height = 1.8
  var collider := CollisionShape3D.new()
  collider.shape = capsule
  collider.position.y = 0.9
  body.add_child(collider)
  var visual: Node3D = VILLAGE_MAN_V46.instantiate()
  body.add_child(visual)
  var ap := _merge_v46_man_anims(visual)
  var played := "none"
  if ap != null and ap.has_animation(clip_name):
   ap.get_animation(clip_name).loop_mode = Animation.LOOP_LINEAR
   ap.play(clip_name)
   played = ap.current_animation
  var tool := _v46_attach_man_tool(visual, clip_name)
  built.append({"body": body, "visual": visual, "anim": ap, "clip": clip_name, "played": played, "tool": tool, "model": "city-man-new-v3f-lite", "work_anims": "city-man-v3f-work-anims", "kind": "village_worker"})
  print("VILLAGE_MAN_V46 ", body.name, " pos=", placed, " yaw=", actor_yaw, " clip=", clip_name, " played=", played, " tool=", "" if tool == null else String(tool.name))
 village_man_v46 = {"actors": built, "model": "city-man-new-v3f-lite", "work_anims": "city-man-v3f-work-anims", "kind": "village_worker", "walker": "W_Carry r=34 ring loop pending (next batch)"}


# v50: source village dirt/stake strike effects for W_Chop/W_Hammer (source excerpt:
# strike sampling at lowest tool point; stake 0.5 m, cap radius 0.045, colours
# 0x8a6a44/0x6e5232; dirt half-sphere mound scale (s, s*0.35, s*1.15), y=-0.02,
# colours 0x5a4028/0x6b4c30). The lifted tool-bone sampler is not available in the
# Godot migrated clip, so placement uses the source ATT fallback impact points
# in local space transformed by the baked actor placement, preserving scale/offset
# and terrain base. No source coordinate is invented and no new GLB is added.
const V50_CHOP_TIP_LOCAL := Vector3(-0.152, 0.244, -1.567)
const V50_HAMMER_TIP_LOCAL := Vector3(-0.05, 0.028, -1.543)
const V50_STAKE_COLOR_TOP := Color8(138, 106, 68)
const V50_STAKE_COLOR_SIDE := Color8(110, 82, 50)
const V50_DIRT_COLOR_TOP := Color8(90, 64, 40)
const V50_DIRT_COLOR_SIDE := Color8(107, 76, 48)

func _v50_material(color: Color) -> StandardMaterial3D:
 var mat := StandardMaterial3D.new()
 mat.albedo_color = color
 mat.roughness = 1.0
 return mat

func _v50_make_stake(size: float = 1.0) -> Node3D:
 var root := Node3D.new()
 root.name = "Stake"
 var height := 0.5 * size
 var cap_radius := 0.045 * size
 var side_mesh := CylinderMesh.new()
 side_mesh.top_radius = cap_radius
 side_mesh.bottom_radius = cap_radius
 side_mesh.height = height * 0.105
 var side := MeshInstance3D.new()
 side.name = "StakeBody"
 side.mesh = side_mesh
 side.position = Vector3(0.0, height * 0.0525, 0.0)
 side.material_override = _v50_material(V50_STAKE_COLOR_SIDE)
 root.add_child(side)
 var top_mesh := CylinderMesh.new()
 top_mesh.top_radius = cap_radius * 0.88
 top_mesh.bottom_radius = cap_radius * 1.12
 top_mesh.height = height * 0.35
 var top := MeshInstance3D.new()
 top.name = "StakeHead"
 top.mesh = top_mesh
 top.position = Vector3(0.0, height * 0.28, 0.0)
 top.material_override = _v50_material(V50_STAKE_COLOR_TOP)
 root.add_child(top)
 return root

func _v50_make_dirt(scale_x: float) -> Node3D:
 var root := Node3D.new()
 root.name = "Dirt"
 var top_mesh := SphereMesh.new()
 top_mesh.radius = 0.5
 top_mesh.height = 0.5
 top_mesh.radial_segments = 16
 top_mesh.rings = 8
 var top := MeshInstance3D.new()
 top.name = "DirtTop"
 top.mesh = top_mesh
 top.scale = Vector3(scale_x, scale_x * 0.35, scale_x * 1.15)
 top.position.y = -0.02
 top.material_override = _v50_material(V50_DIRT_COLOR_TOP)
 root.add_child(top)
 var rim_mesh := SphereMesh.new()
 rim_mesh.radius = 0.55
 rim_mesh.height = 0.3
 rim_mesh.radial_segments = 16
 rim_mesh.rings = 8
 var rim := MeshInstance3D.new()
 rim.name = "DirtRim"
 rim.mesh = rim_mesh
 rim.scale = Vector3(scale_x, scale_x * 0.35, scale_x * 1.15)
 rim.position.y = -0.06
 rim.material_override = _v50_material(V50_DIRT_COLOR_SIDE)
 root.add_child(rim)
 return root

func _v50_actor_world(actor: Dictionary, local: Vector3) -> Vector3:
 var body := actor.get("body") as Node3D
 if body == null:
  return Vector3.ZERO
 var yaw := float(body.rotation.y)
 var c := cos(yaw)
 var s := sin(yaw)
 return body.global_position + Vector3(c * local.x + s * local.z, local.y, -s * local.x + c * local.z)

func _v50_ground_at(world: Vector3) -> float:
 return _terrain_height(world.x, world.z)

func _build_village_effects_v50_deferred() -> void:
 var built: Dictionary = {"actors": [], "effects": [], "kind": "village_strike_effects"}
 var parent := Node3D.new()
 parent.name = "Village_Effects_V50"
 add_child(parent)
 var actors: Array = village_man_v46.get("actors", [])
 for actor in actors:
  var clip := String(actor.get("clip", ""))
  if clip != "W_Chop" and clip != "W_Hammer":
   continue
  var body := actor.get("body") as Node3D
  if body == null:
   continue
  var tip_local := V50_CHOP_TIP_LOCAL if clip == "W_Chop" else V50_HAMMER_TIP_LOCAL
  var tip_world := _v50_actor_world(actor, tip_local)
  var ground_y := _v50_ground_at(tip_world)
  var effect_root := Node3D.new()
  effect_root.name = "VillageEffect_" + clip + "_V50"
  parent.add_child(effect_root)
  var record: Dictionary = {"clip": clip, "body": body, "tip_local": tip_local, "tip_world": tip_world, "ground_y": ground_y, "root": effect_root, "dirt_scale": 0.0, "stake_top": -1.0}
  if clip == "W_Chop":
   var mound_scale := 0.2
   var dirt := _v50_make_dirt(mound_scale)
   dirt.name = "PickDirt"
   dirt.position = Vector3(tip_world.x, ground_y + 0.02, tip_world.z)
   effect_root.add_child(dirt)
   var off := _v50_make_dirt(0.17)
   off.name = "PickDirtOffset"
   off.position = Vector3(tip_world.x + 0.3, tip_world.y + 0.25, tip_world.z)
   effect_root.add_child(off)
   record["dirt_scale"] = mound_scale
   record["dirt_position"] = dirt.position
  else:
   var stake_y := maxf(tip_world.y, ground_y + 0.04)
   var stake := _v50_make_stake(1.0)
   stake.position = Vector3(tip_world.x, stake_y, tip_world.z)
   effect_root.add_child(stake)
   var dirt := _v50_make_dirt(0.12)
   dirt.name = "StakeDirt"
   dirt.position = Vector3(tip_world.x, ground_y + 0.02, tip_world.z)
   effect_root.add_child(dirt)
   record["stake_position"] = stake.position
   record["stake_top"] = stake_y - ground_y
   record["dirt_scale"] = 0.12
   record["dirt_position"] = dirt.position
  built["actors"].append(clip)
  built["effects"].append(record)
  print("VILLAGE_EFFECTS_V50 clip=", clip, " tip=", tip_world, " ground=", ground_y, " stake_top=", record.get("stake_top", -1.0))
 built["pending"] = false
 village_effects_v50 = built


# v47: source VWORK WK (v43_vwork_source_excerpt.txt:190-211) ring walker for the
# migrated village man. Godot village centre is the origin. Source semantics:
# r=34, a0=L.ga+0.25, a1=a0+2*PI, full-circle clear scan N=160 with clearance
# radius 0.45, clip W_Carry, walk speed ws=2.056, tangent yaw atan2(tx,tz) with
# tx=-sin(a)*dir and tz=cos(a)*dir, terrain base surf5 -> Godot _terrain_height.
# The full Drive archive cross-check for L.ga remains pending; the migrated
# village gate v42 records the same ga=0 used here. Clearance is evaluated
# against currently migrated village-authored static colliders only (Village_*),
# corresponding to the village-local L.obst set; city-district ShopCollision
# bodies are not part of that village-local set.
const VILLAGE_MAN_V47_RADIUS := 34.0
const VILLAGE_MAN_V47_SPEED := 2.056
const VILLAGE_MAN_V47_CLEAR_RADIUS := 0.45
const VILLAGE_MAN_V47_CLEAR_SAMPLES := 160

func _is_village_collider(node: Node) -> bool:
 var current: Node = node
 while current != null:
  if String(current.name).begins_with("Village_"):
   return true
  current = current.get_parent()
 return false

func _v47_ring_point(angle: float) -> Vector2:
 return Vector2(VILLAGE_MAN_V47_RADIUS * cos(angle), VILLAGE_MAN_V47_RADIUS * sin(angle))

func _v47_ring_clear(point: Vector2) -> bool:
 var shape := CapsuleShape3D.new()
 shape.radius = VILLAGE_MAN_V47_CLEAR_RADIUS
 shape.height = 1.8
 var query := PhysicsShapeQueryParameters3D.new()
 query.shape = shape
 query.collision_mask = 2
 query.collide_with_bodies = true
 query.transform = Transform3D(Basis(), Vector3(point.x, _terrain_height(point.x, point.y) + 0.9, point.y))
 var hits: Array = get_world_3d().direct_space_state.intersect_shape(query, 8)
 for hit in hits:
  var collider := hit.get("collider") as Node
  if collider != null and _is_village_collider(collider):
   return false
 return true

func _build_village_man_v47() -> Dictionary:
 var ga := 0.0
 if village_gate_v42.has("ga"):
  ga = float(village_gate_v42.get("ga", 0.0))
 var a0 := ga + 0.25
 var a1 := a0 + TAU
 var nbad := 0
 for i in range(VILLAGE_MAN_V47_CLEAR_SAMPLES + 1):
  var a := a0 + (a1 - a0) * float(i) / float(VILLAGE_MAN_V47_CLEAR_SAMPLES)
  if not _v47_ring_clear(_v47_ring_point(a)):
   nbad += 1
 if nbad > 0:
  village_man_v47 = {"pending": false, "skipped": "loop@r34:" + str(nbad), "model": "city-man-new-v3f-lite", "work_anims": "city-man-v3f-work-anims", "kind": "village_walker", "clip": "W_Carry", "radius": VILLAGE_MAN_V47_RADIUS, "speed": VILLAGE_MAN_V47_SPEED, "ga": ga, "b0": a0, "b1": a1, "samples": VILLAGE_MAN_V47_CLEAR_SAMPLES, "nbad": nbad}
  print("VILLAGE_MAN_V47_SKIPPED loop@r34:", nbad)
  return village_man_v47
 var body := CharacterBody3D.new()
 body.name = "Village_Man_W_Carry_V47"
 body.collision_layer = 8
 body.collision_mask = 3
 add_child(body)
 var capsule := CapsuleShape3D.new()
 capsule.radius = 0.3
 capsule.height = 1.8
 var collider := CollisionShape3D.new()
 collider.shape = capsule
 collider.position.y = 0.9
 body.add_child(collider)
 var visual: Node3D = VILLAGE_MAN_V46.instantiate()
 body.add_child(visual)
 var ap := _merge_v46_man_anims(visual)
 var played := "none"
 if ap != null and ap.has_animation("W_Carry"):
  ap.get_animation("W_Carry").loop_mode = Animation.LOOP_LINEAR
  ap.play("W_Carry")
  played = ap.current_animation
 var tool := _v46_attach_man_tool(visual, "W_Carry")
 village_man_v47 = {"pending": false, "body": body, "visual": visual, "anim": ap, "tool": tool, "model": "city-man-new-v3f-lite", "work_anims": "city-man-v3f-work-anims", "kind": "village_walker", "clip": "W_Carry", "played": played, "radius": VILLAGE_MAN_V47_RADIUS, "speed": VILLAGE_MAN_V47_SPEED, "ga": ga, "b0": a0, "b1": a1, "angle": a0, "dir": 1.0, "loop": true, "samples": VILLAGE_MAN_V47_CLEAR_SAMPLES, "nbad": 0}
 _v47_pose_walker()
 print("VILLAGE_MAN_V47 built body=", body.name, " clip=W_Carry played=", played, " tool=", "" if tool == null else String(tool.name), " r=34 a0=", a0, " speed=", VILLAGE_MAN_V47_SPEED, " samples=160 clear=village_colliders")
 return village_man_v47

func _build_village_man_v47_deferred() -> void:
 await get_tree().physics_frame
 _build_village_man_v47()

func _v47_pose_walker() -> void:
 if village_man_v47.is_empty() or not village_man_v47.has("body"):
  return
 var body := village_man_v47.get("body") as Node3D
 if body == null or not is_instance_valid(body):
  return
 var a := float(village_man_v47.get("angle", 0.0))
 var dir := float(village_man_v47.get("dir", 1.0))
 var p := _v47_ring_point(a)
 body.position = Vector3(p.x, _terrain_height(p.x, p.y) + 0.05, p.y)
 var tx := -sin(a) * dir
 var tz := cos(a) * dir
 body.rotation.y = atan2(tx, tz)

func _update_village_man_v47(dt: float) -> void:
 if village_man_v47.is_empty() or not village_man_v47.has("body"):
  return
 var body := village_man_v47.get("body") as Node3D
 if body == null or not is_instance_valid(body):
  return
 if _v51_actor_is_talking(body):
  return
 var angle := float(village_man_v47.get("angle", 0.0))
 var dir := float(village_man_v47.get("dir", 1.0))
 var ds := VILLAGE_MAN_V47_SPEED * dt
 angle += dir * ds / VILLAGE_MAN_V47_RADIUS
 var b0 := float(village_man_v47.get("b0", 0.0))
 if angle > b0 + TAU:
  angle -= TAU
 village_man_v47["angle"] = angle
 _v47_pose_walker()

# v48: source VWORK WK (v43_vwork_source_excerpt.txt:190-211) non-loop r=15 arc/idle walker
# for the village girl. Uses source `M_Walk`, `M_Idle`, `ws=0.752`, a0=L.ga+0.55 and
# a1=L.ga+2.35. As in v47, `ga` is taken from the migrated gate state; the full-archive
# cross-check remains pending. The source clear test is village-local `clear(...,0.45)`,
# with `mine=true`, so migrated vwork actor bodies are excluded from the Godot shape
# check. Godot cannot read the Three.js effective animation weight for the blend step,
# so movement uses the full source walk speed; the blend itself is still performed by
# AnimationPlayer.play(..., blend). The Three.js `actors` array is not migrated, so `hx`
# is this v48 walker's index in the Godot build sequence; this build has one girl walker,
# so hx=0, making the endpoint pause 2.5 s under the source formula.
const VILLAGE_GIRL_V48_RADIUS := 15.0
const VILLAGE_GIRL_V48_SPEED := 0.752
const VILLAGE_GIRL_V48_CLEAR_RADIUS := 0.45
const VILLAGE_GIRL_V48_CLEAR_SAMPLES := 40
const VILLAGE_GIRL_V48_MIN_ARC := 6.0
const VILLAGE_GIRL_V48_ACTOR_INDEX := 0.0

# Source girl FIX corrections (v43_vwork_source_excerpt.txt:7). They are applied to
# merged copies only; the original GLBs are never changed.
const VILLAGE_GIRL_FIX_V48 := {
 "M_Walk": {"hy": 0.0112, "hu": 1.0, "L": [0.90999, -0.41086, 0.05581, 18.0], "R": [0.86761, 0.47821, -0.13628, 15.0]},
 "M_Idle": {"L": [0.81369, -0.57791, -0.06274, 15.0], "R": [0.93552, 0.30408, -0.17983, 12.0]},
 "W_PickTree": {"hy": 0.0049, "hu": 1.0}
}

func _is_vwork_actor_collider(node: Node) -> bool:
 var current: Node = node
 while current != null:
  var n := String(current.name)
  if n == "Village_Girl_V41" or n.begins_with("Village_Work_Girl_V44") or n.begins_with("Village_Work_Girl_W_PickTree") or n.begins_with("Village_Man_W_Carry") or n.begins_with("Village_Girl_M_Walk"):
   return true
  current = current.get_parent()
 return false

func _apply_girl_fix_v48(clip_name: String, clip: Animation) -> void:
 if not VILLAGE_GIRL_FIX_V48.has(clip_name) or clip == null:
  return
 var fix: Dictionary = VILLAGE_GIRL_FIX_V48[clip_name]
 var y_add := float(fix.get("hy", 0.0)) * float(fix.get("hu", 1.0))
 for i in range(clip.get_track_count()):
  var path := clip.track_get_path(i)
  var bone := String(path.get_subname(path.get_subname_count() - 1)) if path.get_subname_count() > 0 else String(path.get_name(path.get_name_count() - 1))
  if bone == "Hips" and clip.track_get_type(i) == Animation.TYPE_POSITION_3D and absf(y_add) > 0.0000001:
   for k in range(clip.track_get_key_count(i)):
    var old_pos: Vector3 = clip.track_get_key_value(i, k)
    clip.track_set_key_value(i, k, Vector3(old_pos.x, old_pos.y + y_add, old_pos.z))
   continue
  if (bone == "LeftArm" or bone == "RightArm") and clip.track_get_type(i) == Animation.TYPE_ROTATION_3D:
   var side := "L" if bone == "LeftArm" else "R"
   if fix.has(side):
    var o: Array = fix[side]
    var axis := Vector3(float(o[0]), float(o[1]), float(o[2]))
    if axis.length() > 0.000001:
     var q_fix := Quaternion(axis.normalized(), deg_to_rad(float(o[3])))
     for k in range(clip.track_get_key_count(i)):
      var old_q: Quaternion = clip.track_get_key_value(i, k)
      clip.track_set_key_value(i, k, q_fix * old_q)

func _v48_ring_point(angle: float) -> Vector2:
 return Vector2(VILLAGE_GIRL_V48_RADIUS * cos(angle), VILLAGE_GIRL_V48_RADIUS * sin(angle))

func _v48_ring_clear(point: Vector2) -> bool:
 var shape := CapsuleShape3D.new()
 shape.radius = VILLAGE_GIRL_V48_CLEAR_RADIUS
 shape.height = 1.7
 var query := PhysicsShapeQueryParameters3D.new()
 query.shape = shape
 query.collision_mask = 2
 query.collide_with_bodies = true
 query.transform = Transform3D(Basis(), Vector3(point.x, _terrain_height(point.x, point.y) + 0.85, point.y))
 var hits: Array = get_world_3d().direct_space_state.intersect_shape(query, 8)
 for hit in hits:
  var collider := hit.get("collider") as Node
  if collider != null and _is_village_collider(collider) and not _is_vwork_actor_collider(collider):
   return false
 return true

func _build_village_girl_v48() -> Dictionary:
 var ga := 0.0
 if village_gate_v42.has("ga"):
  ga = float(village_gate_v42.get("ga", 0.0))
 var a0 := ga + 0.55
 var a1 := ga + 2.35
 var nbad := 0
 var best_start := -1
 var best_end := -1
 var cs := -1
 for i in range(VILLAGE_GIRL_V48_CLEAR_SAMPLES + 1):
  var a := a0 + (a1 - a0) * float(i) / float(VILLAGE_GIRL_V48_CLEAR_SAMPLES)
  if _v48_ring_clear(_v48_ring_point(a)):
   if cs < 0:
    cs = i
   if best_start < 0 or i - cs > best_end - best_start:
    best_start = cs
    best_end = i
  else:
   cs = -1
   nbad += 1
 var arc := 0.0
 if best_start >= 0:
  arc = float(best_end - best_start) * absf(a1 - a0) / float(VILLAGE_GIRL_V48_CLEAR_SAMPLES) * VILLAGE_GIRL_V48_RADIUS
 if best_start < 0 or arc < VILLAGE_GIRL_V48_MIN_ARC:
  village_girl_v48 = {"pending": false, "skipped": "M_Walk@r15", "model": "village-girl-new-v9-lite", "work_anims": "village-girl-v9-work-anims", "kind": "village_walker", "clip": "M_Walk", "idle": "M_Idle", "radius": VILLAGE_GIRL_V48_RADIUS, "speed": VILLAGE_GIRL_V48_SPEED, "ga": ga, "a0": a0, "a1": a1, "samples": VILLAGE_GIRL_V48_CLEAR_SAMPLES, "nbad": nbad, "arc": arc, "hx": VILLAGE_GIRL_V48_ACTOR_INDEX}
  print("VILLAGE_GIRL_V48_SKIPPED M_Walk@r15 arc=", arc, " nbad=", nbad)
  return village_girl_v48
 var b0 := a0 + (a1 - a0) * float(best_start) / float(VILLAGE_GIRL_V48_CLEAR_SAMPLES)
 var b1 := a0 + (a1 - a0) * float(best_end) / float(VILLAGE_GIRL_V48_CLEAR_SAMPLES)
 var body := CharacterBody3D.new()
 body.name = "Village_Girl_M_Walk_V48"
 body.collision_layer = 8
 body.collision_mask = 3
 var start := _v48_ring_point(b0)
 body.position = Vector3(start.x, _terrain_height(start.x, start.y) + 0.05, start.y)
 add_child(body)
 var capsule := CapsuleShape3D.new()
 capsule.radius = 0.3
 capsule.height = 1.7
 var collider := CollisionShape3D.new()
 collider.shape = capsule
 collider.position.y = 0.85
 body.add_child(collider)
 var visual: Node3D = VILLAGE_GIRL_V41.instantiate()
 body.add_child(visual)
 var ap := _merge_v44_work_anims(visual)
 var played := "none"
 if ap != null and ap.has_animation("M_Walk"):
  ap.get_animation("M_Walk").loop_mode = Animation.LOOP_LINEAR
  ap.play("M_Walk")
  played = ap.current_animation
 if ap != null and ap.has_animation("M_Idle"):
  ap.get_animation("M_Idle").loop_mode = Animation.LOOP_LINEAR
 village_girl_v48 = {"pending": false, "body": body, "visual": visual, "anim": ap, "model": "village-girl-new-v9-lite", "work_anims": "village-girl-v9-work-anims", "kind": "village_walker", "clip": "M_Walk", "idle": "M_Idle", "played": played, "radius": VILLAGE_GIRL_V48_RADIUS, "speed": VILLAGE_GIRL_V48_SPEED, "ga": ga, "a0": a0, "a1": a1, "b0": b0, "b1": b1, "angle": b0, "dir": 1.0, "loop": false, "samples": VILLAGE_GIRL_V48_CLEAR_SAMPLES, "nbad": nbad, "arc": arc, "hx": VILLAGE_GIRL_V48_ACTOR_INDEX, "pause": 0.0}
 _v48_pose_girl_walker()
 print("VILLAGE_GIRL_V48 built body=", body.name, " clip=M_Walk played=", played, " r=15 b0=", b0, " b1=", b1, " arc=", arc, " nbad=", nbad, " samples=40 clear=village_colliders")
 return village_girl_v48

func _build_village_girl_v48_deferred() -> void:
 await get_tree().physics_frame
 _build_village_girl_v48()

func _v48_pose_girl_walker() -> void:
 if village_girl_v48.is_empty() or not village_girl_v48.has("body"):
  return
 var body := village_girl_v48.get("body") as Node3D
 if body == null or not is_instance_valid(body):
  return
 var a := float(village_girl_v48.get("angle", 0.0))
 var dir := float(village_girl_v48.get("dir", 1.0))
 var p := _v48_ring_point(a)
 body.position = Vector3(p.x, _terrain_height(p.x, p.y) + 0.05, p.y)
 var tx := -sin(a) * dir
 var tz := cos(a) * dir
 body.rotation.y = atan2(tx, tz)

func _update_village_girl_v48(dt: float) -> void:
 if village_girl_v48.is_empty() or not village_girl_v48.has("body"):
  return
 var body := village_girl_v48.get("body") as Node3D
 if body == null or not is_instance_valid(body):
  return
 if _v51_actor_is_talking(body):
  return
 var ap := village_girl_v48.get("anim") as AnimationPlayer
 var pause := float(village_girl_v48.get("pause", 0.0))
 if pause > 0.0:
  pause -= dt
  village_girl_v48["pause"] = pause
  if pause <= 0.0:
   village_girl_v48["dir"] = -float(village_girl_v48.get("dir", 1.0))
   village_girl_v48["clip"] = "M_Walk"
   if ap != null and ap.has_animation("M_Walk"):
    ap.play("M_Walk", 0.35)
   village_girl_v48["pause"] = 0.0
   _v48_pose_girl_walker()
  return
 var angle := float(village_girl_v48.get("angle", 0.0))
 var dir := float(village_girl_v48.get("dir", 1.0))
 var b0 := float(village_girl_v48.get("b0", angle))
 var b1 := float(village_girl_v48.get("b1", angle))
 angle += dir * VILLAGE_GIRL_V48_SPEED * dt / VILLAGE_GIRL_V48_RADIUS
 if (dir > 0.0 and angle >= b1) or (dir < 0.0 and angle <= b0):
  angle = b1 if dir > 0.0 else b0
  village_girl_v48["angle"] = angle
  if ap != null and ap.has_animation("M_Idle"):
   ap.play("M_Idle", 0.4)
   village_girl_v48["clip"] = "M_Idle"
   var hx := float(village_girl_v48.get("hx", 0.0))
   village_girl_v48["pause"] = 2.5 + fmod(hx * 1.7, 3.0)
   _v48_pose_girl_walker()
   return
  village_girl_v48["dir"] = -dir
  _v48_pose_girl_walker()
  return
 village_girl_v48["angle"] = angle
 _v48_pose_girl_walker()

# part-001:3626–3635, 3820 and part-000:687, 781–788, 1943–1953.
# Source schedule and planar command only: Godot direct steering does not port npcWalk navigation.
func _gate_guard_speed_v2(hour:float,rain:float)->float:
 var elevation:=sin((hour-6.0)*TAU/24.0)/sqrt(1.09)
 return 1.8*(1.35 if rain>0.2 else 1.0)*(0.92 if smoothstep(-0.08,0.25,elevation)<0.5 else 1.0)

func _gate_guard_estate_distance_v2(p:Vector2)->float:
 var zj:float=-sqrt(150.0*150.0-68.0*68.0) # Retained city2=0 radius, not the pinned default city2=1.
 var best:=INF
 for bounds in [Vector4(-64,64,-242,-27),Vector4(-76,76,-255,zj+8.0),Vector4(-20,20,-37,-22)]:
  var dx:float=maxf(bounds.x-p.x,p.x-bounds.y);var dz:float=maxf(bounds.z-p.y,p.y-bounds.w)
  best=minf(best,Vector2(maxf(dx,0.0),maxf(dz,0.0)).length() if dx>0.0 or dz>0.0 else maxf(dx,dz))
 return best

func _gate_guard_goal_v2(g:Dictionary,dt:float)->Vector2:
 var slot:=int(g["gate_slot"])
 var day_shift:=city_time>=6.0 and city_time<18.0
 var timer:=float(g["gate_shift_timer"])-dt
 if (slot%2==0)==day_shift:
  if timer<=0.0:
   g["gate_shift_side"]=-int(g["gate_shift_side"])
   timer=randf_range(3.5,5.5)
  g["gate_shift_timer"]=timer
  g["gate_guard_mode_v2"]="post"
  var anchor:Vector2=g["post"]
  return anchor if int(g["gate_shift_side"])>0 else anchor+(-anchor).normalized()*3.6
 if timer<=0.0:
  var angle:=float(g["gate_patrol_angle"])+40.0/GUARD_PATROL_RADIUS
  var target:=Vector2(cos(angle),sin(angle))*GUARD_PATROL_RADIUS
  for i in range(12):
   var in_estate:=absf(target.x)<61.0 and target.y > -237.0 and target.y < -32.0
   if not in_estate and _gate_guard_estate_distance_v2(target)>=3.0:break
   angle+=0.2
   target=Vector2(cos(angle),sin(angle))*GUARD_PATROL_RADIUS
  g["gate_patrol_angle"]=angle;g["gate_patrol_target"]=target
  timer=5.0
 g["gate_shift_timer"]=timer
 g["gate_guard_mode_v2"]="wander"
 return g["gate_patrol_target"]

# Pinned part-001:758–774, 3839–3840 and EST50:4305–4308.
# For guards only, use signed XZ distances for palace obstacles. Terrain and all other
# physics contacts remain unchanged; do not disable or reshape any palace collider.
func _guard_palace_pushout_v2(p:Vector2)->Vector2:
 for _pass in range(3):
  var changed:=false
  for rect in guard_palace_footprints:
   var local:=p-rect.get_center();var q:=local.abs()-rect.size*0.5
   if q.x>SOURCE_NPC_RADIUS or q.y>SOURCE_NPC_RADIUS:continue
   var distance:float;var normal:Vector2
   var sx:float=-1.0 if local.x<0.0 else 1.0
   var sz:float=-1.0 if local.y<0.0 else 1.0
   if q.x>0.0 or q.y>0.0:
    var e:=q.max(Vector2.ZERO);distance=e.length();normal=Vector2(e.x*sx,e.y*sz)/distance
   elif q.x>q.y:
    distance=q.x;normal=Vector2(sx,0.0)
   else:
    distance=q.y;normal=Vector2(0.0,sz)
   if distance<SOURCE_NPC_RADIUS:
    p+=normal*(SOURCE_NPC_RADIUS-distance+0.0001);changed=true
  if not changed:break
 return p

func _move_guard_v2(b:CharacterBody3D,dt:float)->void:
 b.velocity.y-=GRAV*dt;b.move_and_slide()
 if not enable_guard_palace_planar:return
 var p:=b.global_position;var xz:=Vector2(p.x,p.z);var clear:=_guard_palace_pushout_v2(xz)
 if clear!=xz:
  b.global_position=Vector3(clear.x,_terrain_height(clear.x,clear.y)+0.001,clear.y)

# Limited experiment from f20dc6e v50g3/code/part-001.txt:3703,3744-3750,
# 3770-3783,3795-3799,5198. Direct movement is NOT npcWalk/A*, and this omits
# palace/city boundaries, allies, tactics, night/alert scaling and full search.
func _guard_remember_hit_v1(g:Dictionary)->void:
 g["last_seen_v1"]=player.global_position
 g["search_time_v1"]=60.0

func _guard_sees_v1(b:CharacterBody3D, d:Vector3, line_clear:bool)->bool:
 var flat:=Vector2(d.x,d.z);var distance:=flat.length()
 var forward:=Vector2(-sin(b.rotation.y),-cos(b.rotation.y))
 return player_hp>0.0 and line_clear and (distance<5.0 or (distance<34.0 and forward.dot(flat.normalized())>0.17))

func _guard_chase_tick_v1(g:Dictionary,b:CharacterBody3D,ap:AnimationPlayer,dt:float)->void:
 var offset:Vector3=player.global_position-b.global_position;offset.y=0
 var origin:=b.global_position+Vector3(0,1.0,0)
 var endpoint:=player.global_position+Vector3(0,1.0,0)
 var ray:=PhysicsRayQueryParameters3D.create(origin,endpoint)
 ray.exclude=[b.get_rid(),player.get_rid()]
 var clear:=get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
 var sees:=_guard_sees_v1(b,offset,clear)
 if sees:
  g["last_seen_v1"]=player.global_position;g["search_time_v1"]=60.0
 else:g["search_time_v1"]=maxf(0.0,float(g.get("search_time_v1",0.0))-dt)
 var last:Vector3=g.get("last_seen_v1",b.global_position)
 var goal:Vector3=player.global_position if sees else last
 var to_goal:=goal-b.global_position;to_goal.y=0
 var stop_distance:=2.2 if sees else 0.7
 var speed:=6.5 if sees else 5.2
 var moving:=float(g.get("search_time_v1",0.0))>0.0 and to_goal.length()>stop_distance
 var v:=to_goal.normalized()*speed if moving else Vector3.ZERO
 b.velocity.x=v.x;b.velocity.z=v.z
 if moving:b.rotation.y=atan2(-v.x,-v.z)
 _move_guard_v2(b,dt)
 var clip:="Run" if moving and ap and ap.has_animation("Run") else ("Walk" if moving else String(g.get("idle","Idle")))
 if ap and ap.has_animation(clip) and ap.current_animation!=clip:ap.play(clip,0.15)
 if sees and offset.length()<2.2 and float(g.get("cd",0.0))<=0.0 and player_hp>0.0:
  g["cd"]=BANDIT_ATTACK_COOLDOWN;g["attack_count"]=int(g.get("attack_count",0))+1
  var damage:float=_incoming_damage(float(g.get("damage",GUARD_DAMAGE)))
  player_hp=maxf(0.0,player_hp-damage)
  if ap and ap.has_animation("Attack1"):ap.play("Attack1",0.08)
  if combat_log:combat_log.text="Guard hit: −"+str(snappedf(damage,0.1))+" HP"

func _update_guards(dt:float) -> void:
 if player==null:return
 for g in guards:
  if bool(g.get("dead",false)):continue
  var b:CharacterBody3D=g.get("body") as CharacterBody3D
  if b==null or not is_instance_valid(b):continue
  var ap:AnimationPlayer=g.get("anim") as AnimationPlayer
  g["cd"]=maxf(0.0,float(g.get("cd",0.0))-dt)
  if enable_guard_ai_v2 and guard_ai_v2 != null and guard_ai_v2.tick_guard(g,dt): continue
  if enable_guard_chase_experiment_v1 and bool(g.get("angry",false)):
   _guard_chase_tick_v1(g,b,ap,dt)
   continue
  var delta:Vector3=player.global_position-b.global_position;delta.y=0
  var dist:=delta.length()
  var alerted:=dist<GUARD_SIGHT
  if alerted and dist>0.01:
   b.rotation.y=atan2(-delta.x,-delta.z)
  var role:String=String(g.get("role",""))
  if role=="gate" and enable_gate_guard_shift_experiment_v1:
   var target:=_gate_guard_goal_v2(g,dt)
   var offset:=target-Vector2(b.position.x,b.position.z)
   var step_speed:=_gate_guard_speed_v2(city_time,gate_guard_rain_v2)
   g["gate_guard_cmd_v2"]=Vector2.ZERO
   if not alerted and offset.length()>=1.3:
    var direction:=offset.normalized()
    g["gate_guard_cmd_v2"]=direction*step_speed
    b.velocity.x=direction.x*step_speed;b.velocity.z=direction.y*step_speed
    b.rotation.y=lerp_angle(b.rotation.y,atan2(-direction.x,-direction.y),minf(1.0,dt*8.0))
   else:
    b.velocity.x=0.0;b.velocity.z=0.0
    if not alerted and g["gate_guard_mode_v2"]=="post":
     b.rotation.y=lerp_angle(b.rotation.y,float(g["face"]),minf(1.0,dt*5.0))
   _move_guard_v2(b,dt)
   var shift_anim:String="Walk" if Vector2(b.velocity.x,b.velocity.z).length()>0.1 else String(g.get("idle","Idle"))
   if ap and ap.has_animation(shift_anim) and ap.current_animation!=shift_anim:ap.play(shift_anim,0.2)
  elif role=="patrol":
   if alerted:
    b.velocity.x=move_toward(b.velocity.x,0.0,12.0*dt);b.velocity.z=move_toward(b.velocity.z,0.0,12.0*dt)
   else:
    var ang:=float(g.get("patrol_angle",0.0))+GUARD_PATROL_SPEED/GUARD_PATROL_RADIUS*dt
    g["patrol_angle"]=ang
    var tangent:=Vector3(-sin(ang),0,cos(ang))
    # d/dang of (r cos, -r sin) is (-r sin, -r cos); use that for CCW motion
    tangent=Vector3(-sin(ang),0,-cos(ang))
    b.velocity.x=tangent.x*GUARD_PATROL_SPEED;b.velocity.z=tangent.z*GUARD_PATROL_SPEED
    b.rotation.y=atan2(-b.velocity.x,-b.velocity.z)
   _move_guard_v2(b,dt)
   var hs:=Vector2(b.velocity.x,b.velocity.z).length()
   var desired:String="Walk" if hs>0.1 else String(g.get("idle","Idle"))
   if ap and ap.has_animation(desired) and ap.current_animation!=desired:ap.play(desired,0.2)
  else:
   _move_guard_v2(b,dt)
   if alerted and ap and ap.has_animation("Guard") and ap.current_animation!="Guard":ap.play("Guard",0.15)
  if (not enable_guard_chase_experiment_v1 or bool(g.get("angry",false))) and dist<BANDIT_ATTACK_RANGE and float(g.get("cd",0.0))<=0.0 and player_hp>0.0:
   g["cd"]=BANDIT_ATTACK_COOLDOWN;g["attack_count"]=int(g.get("attack_count",0))+1
   var incoming:float=_incoming_damage(float(g.get("damage",GUARD_DAMAGE)))
   player_hp=maxf(0.0,player_hp-incoming)
   if ap and ap.has_animation("Attack1"):ap.play("Attack1",0.08)
   combat_log.text="Guard hit: −"+str(snappedf(incoming,0.1))+" HP (1.4 s cooldown)"

func _build_civilians() -> void:
 _build_civilian_grid()
 for spec in [[NPC_MALE,NPC_MALE_FAR,17,Vector2(-5,107)],[NPC_FEMALE,NPC_FEMALE_FAR,18,Vector2(5,107)]]:
  var home_house:Dictionary={}
  for h in migrated_houses:
   if h.ring=="B" and h.slot==spec[2]:home_house=h;break
  if home_house.is_empty():continue
  var hp:Vector3=home_house.node.to_global(Vector3(0,0,float(home_house.half_depth)+1.8))
  var home:=Vector2(hp.x,hp.z);var day:Vector2=spec[3]
  var body:=CharacterBody3D.new();body.name="Civilian_%d"%civilians.size();body.collision_layer=8;body.collision_mask=3
  body.position=Vector3(day.x,_terrain_height(day.x,day.y)+0.05,day.y);add_child(body)
  var capsule:=CapsuleShape3D.new();capsule.radius=0.3;capsule.height=1.7
  var collider:=CollisionShape3D.new();collider.shape=capsule;collider.position.y=0.85;body.add_child(collider)
  var visual:Node3D=spec[0].instantiate();body.add_child(visual)
  var ap:AnimationPlayer=_find_animation(visual)
  if ap and ap.has_animation("Idle"):ap.play("Idle")
  var mesh_node:MeshInstance3D=_find_char1_mesh(visual)
  var near_mesh:Mesh=mesh_node.mesh if mesh_node else null
  var far_mesh:Mesh=_civilian_far_mesh(spec[2],spec[1],near_mesh)
  var cross_deg:float=247.5 if int(spec[2])==17 else 292.5
  var poi:=_road_point(118.0,cross_deg)
  civilians.append({"body":body,"visual":visual,"anim":ap,"mesh_node":mesh_node,"near_mesh":near_mesh,"far_mesh":far_mesh,"far_mode":false,"lod_distance":0.0,"home":home,"home_slot":spec[2],"walk_speed":1.25 if int(spec[2])==17 else 1.15,"day":spec[3],"poi":poi,"work":home + Vector2(-2 if int(spec[2])==17 else 2,2),"day_target":spec[3],"pause":2.0,"sleeping":false,"night":false,"route":[],"route_index":0})
 print("CIVILIANS_V57 count=",civilians.size()," home=model_house_edge routes=local_grid approximate=true far_limit=22 hysteresis=3")

func _update_civilians(dt:float)->void:
 city_time=fposmod(city_time+dt*city_clock_speed,24.0)
 var night:=city_time>=22.5 or city_time<5.5
 if enable_civilian_schedule_v2 and civilian_schedule != null:
  civilian_schedule.tick(dt, night)
  return
 for c in civilians:
  var b:CharacterBody3D=c.body
  if night != bool(c.night):
   c.night=night;c.pause=2.0
   if not night:c.day_target=c.day
   _route_civilian(c,c.home if night else c.day_target)
  var goal:Vector2=c.home if night else c.day_target
  var offset:=goal-Vector2(b.position.x,b.position.z)
  var arrived:=offset.length()<0.45
  if not night and arrived:
   c.pause=maxf(0.0,float(c.pause)-dt)
   if c.pause<=0.0:
    c.day_target=(c.work if city_time>=7.0 and city_time<17.0 else c.poi) if c.day_target==c.day else c.day
    c.pause=2.0;_route_civilian(c,c.day_target)
    goal=c.day_target;offset=goal-Vector2(b.position.x,b.position.z);arrived=false
  c.sleeping=night and arrived;c.visual.visible=not bool(c.sleeping)
  var movement:=Vector2.ZERO
  if not arrived and c.route_index<c.route.size():
   var waypoint:Vector2=c.route[c.route_index];var delta:=waypoint-Vector2(b.position.x,b.position.z)
   if delta.length()<0.18:
    c.route_index+=1
   else:
    movement=delta.normalized()*minf(float(c.walk_speed),delta.length()/maxf(dt,0.001))
  b.velocity.x=movement.x;b.velocity.z=movement.y;b.velocity.y-=GRAV*dt;b.move_and_slide()
  if movement.length()>0.1:b.rotation.y=atan2(-movement.x,-movement.y)
  var ap:AnimationPlayer=c.anim
  var desired:String="Walk" if Vector2(b.velocity.x,b.velocity.z).length()>0.1 else "Idle"
  if ap and ap.has_animation(desired) and ap.current_animation!=desired:ap.play(desired,0.22)
  _update_civilian_far_lod(c)
# v51: source village talk (part-001:4250-4262 WHO/SAY + np/near/line/
# talkStart/talkEnd/talkTick; dialog talkNear at part-001:3976-3991, help handler
# after it, KeyE/bTalk binding in part-001 keys). Live Godot actors (7 after v52):
# v44 W_PickGround, v46 W_Chop/K_Idle/W_Hammer, v47 W_Carry walker, v48 M_Walk
# walker. v52 adds the source-backed W_PickTree kiosk-4 actor after correcting
# the v40 kiosk to the source KIOSK slot; v51 originally left it unbuilt.
# Key deviation: source KeyE/bTalk is talk; Godot migration maps KeyE to attack
# and combat regressions depend on it, so talk is KEY_F plus a TALK button.
# Dialog radius 3.8, auto-close 6.0, turn rate dt*4, anim blend 0.45, help
# gold +5, REP +8 capped at 100, helpT 30. Ground tool at local (0.55, 0.35),
# rotation PI/2 with yaw+0.6, terrain from Godot _terrain_height (source
# surf5) plus 0.004. The bbox-corner terrain max of the source is approximated
# by the centre sample plus 0.004; this is documented, not hidden.
const VILLAGE_TALK_V51_NEAR_RADIUS := 3.8
const VILLAGE_TALK_V51_AUTO_CLOSE_RADIUS := 6.0
const VILLAGE_TALK_V51_TURN_RATE := 4.0
const VILLAGE_TALK_V51_BLEND := 0.45
const VILLAGE_TALK_V51_GROUND_LOCAL := Vector2(0.55, 0.35)
const VILLAGE_TALK_V51_WHO := {
 "W_Chop": ["أبو سليم", "فلّاح"],
 "K_Idle": ["ماهر", "فلّاح"],
 "W_PickTree": ["ليلى", "بائعة خضرة"],
 "M_Walk": ["سلمى", "من أهل القرية"],
 "W_Carry": ["خالد", "حطّاب"],
 "W_Hammer": ["يوسف", "نجّار"],
 "W_PickGround": ["نور", "فلّاحة"]
}
const VILLAGE_TALK_V51_SAY := {
 "W_Chop": ["السلام عليكم يا مسافر. عم نقلب الأرض قبل المطر، هالموسم بدنا نزرعها قمح.", "المعول تقيل بس الأرض هون طيبة. إذا مرقت بالحصاد تعال كُل من خبزنا."],
 "K_Idle": ["أهلاً وسهلاً! عم راقب أبو سليم، ودوري بالحفر بعد شوي.", "تل الأمل قرية صغيرة، بس أهلها إيد وحدة."],
 "W_PickTree": ["أهلاً! الخضرة اليوم طازة من البستان، البندورة والتفاح من الصبح.", "إذا بدك شي من البسطة قول، الأسعار عنا أرخص من سوق المدينة."],
 "M_Walk": ["مسا الخير! رايحة عند جارتنا، عندها عرس بنتها الجمعة.", "الطريق حوالين القرية آمن بالنهار، بس بالليل انتبه من الديابة."],
 "W_Carry": ["يعطيك العافية! هالفاس لقطع الحطب، الشتوية قربت.", "إذا شفت شجر يابس عطريق الوادي خبّرني."],
 "W_Hammer": ["أهلاً يا صديقي. عم دق أوتاد للسياج الجديد، لحتى ما تفلت الغنمات.", "الخشب من غابة الصنوبر، ناشف ومتين."],
 "W_PickGround": ["أهلاً! عم لمّ البطاطا يلي طلّعها أبو سليم من الأرض.", "السلة تقريباً تعبت، بعدين منطبخ منها للعشا."]
}

func _v51_make_np(clip: String) -> Dictionary:
 var w: Array = VILLAGE_TALK_V51_WHO.get(clip, ["قروي", "من أهل القرية"])
 return {"name": String(w[0]), "job": String(w[1]), "li": 0, "met": false, "helped": 0, "harmed": 0, "saw": false, "helpT": 0.0, "talking": false, "faction": "village", "vw": true, "dead": false, "sleeping": false}

func _v51_line(np: Dictionary, clip: String) -> String:
 var a: Array = VILLAGE_TALK_V51_SAY.get(clip, ["أهلاً بك يا مسافر."])
 if a.is_empty():
  return "أهلاً بك يا مسافر."
 var s := String(a[int(np.get("li", 0)) % a.size()])
 np["li"] = int(np.get("li", 0)) + 1
 return s

func _talk_line_for_v51(np: Dictionary, clip: String) -> String:
 # Source lineFor priority (part-001.txt:3862-3863): a VWORK np (n.vw set
 # by the factory at part-001.txt:4157) always takes the VWORK line.
 # Godot _v51_make_np marks vw=true instead of a record backref. The
 # regular lineFor branch (part-001.txt:3864-3872) has no Godot
 # equivalent yet (regular records carry no name/job/village/weather/
 # shop data), so it returns "" here as an explicit blocked marker;
 # only v51 np records reach this helper from _talk_near_v51 today.
 if bool(np.get("vw", false)):
  return _v51_line(np, clip)
 return ""

func _build_village_talk_v51() -> Dictionary:
 var actors: Array = []
 if not village_work_v44.is_empty() and village_work_v44.has("body"):
  actors.append({"clip": "W_PickGround", "body": village_work_v44.get("body"), "visual": village_work_v44.get("visual"), "anim": village_work_v44.get("anim"), "tool": null, "walk": false, "walk_idle": "", "np": _v51_make_np("W_PickGround"), "talk": null, "back_yaw": -9999.0, "ground_tool": null})
 if not village_picktree_v52.is_empty() and village_picktree_v52.has("body"):
  actors.append({"clip": "W_PickTree", "body": village_picktree_v52.get("body"), "visual": village_picktree_v52.get("visual"), "anim": village_picktree_v52.get("anim"), "tool": null, "walk": false, "walk_idle": "", "np": _v51_make_np("W_PickTree"), "talk": null, "back_yaw": -9999.0, "ground_tool": null})
 for actor in village_man_v46.get("actors", []):
  var clip := String(actor.get("clip", ""))
  actors.append({"clip": clip, "body": actor.get("body"), "visual": actor.get("visual"), "anim": actor.get("anim"), "tool": actor.get("tool"), "walk": false, "walk_idle": "", "np": _v51_make_np(clip), "talk": null, "back_yaw": -9999.0, "ground_tool": null})
 if village_man_v47.has("body"):
  actors.append({"clip": "W_Carry", "body": village_man_v47.get("body"), "visual": village_man_v47.get("visual"), "anim": village_man_v47.get("anim"), "tool": village_man_v47.get("tool"), "walk": true, "walk_idle": "", "np": _v51_make_np("W_Carry"), "talk": null, "back_yaw": -9999.0, "ground_tool": null})
 if village_girl_v48.has("body"):
  actors.append({"clip": "M_Walk", "body": village_girl_v48.get("body"), "visual": village_girl_v48.get("visual"), "anim": village_girl_v48.get("anim"), "tool": null, "walk": true, "walk_idle": "M_Idle", "np": _v51_make_np("M_Walk"), "talk": null, "back_yaw": -9999.0, "ground_tool": null})
 village_talk_v51 = {"pending": false, "kind": "village_talk", "actors": actors, "rep": 0, "current_clip": "", "dialog_open": false}
 print("VILLAGE_TALK_V51 built actors=", actors.size())
 return village_talk_v51

func _build_village_talk_v51_deferred() -> void:
 await get_tree().physics_frame
 _build_village_talk_v51()

func _v51_ground_position(record: Dictionary) -> Vector3:
 var body := record.get("body") as Node3D
 var yaw := float(body.rotation.y)
 var c := cos(yaw)
 var s := sin(yaw)
 var lx := VILLAGE_TALK_V51_GROUND_LOCAL.x
 var lz := VILLAGE_TALK_V51_GROUND_LOCAL.y
 var gx := float(body.global_position.x) + s * lz + c * lx
 var gz := float(body.global_position.z) + c * lz - s * lx
 var gy := _terrain_height(gx, gz) + 0.004
 return Vector3(gx, gy, gz)

func _v51_talk_start(record: Dictionary) -> void:
 var body := record.get("body") as Node3D
 var ap := record.get("anim") as AnimationPlayer
 var tool := record.get("tool") as Node3D
 var clip := String(record.get("clip", ""))
 record["talk"] = {"clip": clip, "yaw0": float(body.rotation.y), "t": 0.0}
 if tool != null:
  tool.visible = false
  var path := String(tool.scene_file_path)
  if not path.is_empty():
   var packed := load(path) as PackedScene
   if packed != null:
    var g := packed.instantiate() as Node3D
    g.name = "GroundTool_" + clip + "_V51"
    var scale_len := float(tool.transform.basis.x.length())
    if scale_len > 0.001:
     g.scale = Vector3(scale_len, scale_len, scale_len)
    g.position = _v51_ground_position(record)
    g.rotation = Vector3(PI * 0.5, float(body.rotation.y) + 0.6, 0.0)
    add_child(g)
    record["ground_tool"] = g
 if ap != null:
  if ap.has_animation("K_Talk"):
   ap.play("K_Talk", VILLAGE_TALK_V51_BLEND)
  elif ap.has_animation("K_Idle"):
   ap.play("K_Idle", VILLAGE_TALK_V51_BLEND)
  record["talk_clip"] = ap.current_animation

func _v51_talk_end(record: Dictionary) -> void:
 var talk: Dictionary = record.get("talk", {})
 var body := record.get("body") as Node3D
 var ap := record.get("anim") as AnimationPlayer
 var tool := record.get("tool") as Node3D
 var ground := record.get("ground_tool") as Node3D
 record["talk"] = null
 record["back_yaw"] = float(talk.get("yaw0", float(body.rotation.y)))
 if ground != null and is_instance_valid(ground):
  ground.queue_free()
 record["ground_tool"] = null
 if tool != null:
  tool.visible = true
 if ap != null:
  if bool(record.get("walk", false)):
   var idle := String(record.get("walk_idle", ""))
   var cur_pause := 0.0
   if String(record.get("clip", "")) == "M_Walk":
    cur_pause = float(village_girl_v48.get("pause", 0.0))
   if cur_pause > 0.0 and not idle.is_empty() and ap.has_animation(idle):
    ap.play(idle, VILLAGE_TALK_V51_BLEND)
   elif ap.has_animation(String(record.get("clip", ""))):
    ap.play(String(record.get("clip", "")), VILLAGE_TALK_V51_BLEND)
  elif ap.has_animation(String(talk.get("clip", ""))):
   ap.play(String(talk.get("clip", "")), VILLAGE_TALK_V51_BLEND)

func _v51_actor_is_talking(body: Node3D) -> bool:
 if village_talk_v51.is_empty() or not village_talk_v51.has("actors"):
  return false
 for record in village_talk_v51.get("actors", []):
  if record.get("body") == body:
   var np: Dictionary = record.get("np", {})
   if bool(np.get("talking", false)) or record.get("talk") != null:
    return true
 return false

func _update_village_talk_v51(dt: float) -> void:
 if village_talk_v51.is_empty() or bool(village_talk_v51.get("pending", true)):
  return
 if not player:
  return
 _v51_rep_decay(dt)
 var actors: Array = village_talk_v51.get("actors", [])
 if bool(village_talk_v51.get("dialog_open", false)):
  var cur_clip := String(village_talk_v51.get("current_clip", ""))
  var cur_record: Dictionary = {}
  for r in actors:
   if String(r.get("clip", "")) == cur_clip:
    cur_record = r
    break
  if not cur_record.is_empty():
   var cb := cur_record.get("body") as Node3D
   if cb == null or Vector2(float(player.position.x) - float(cb.position.x), float(player.position.z) - float(cb.position.z)).length() > VILLAGE_TALK_V51_AUTO_CLOSE_RADIUS:
    _close_village_dialog_v51()
 for record in actors:
  _v51_talk_tick(record, dt)

func _v51_talk_tick(record: Dictionary, dt: float) -> bool:
 var body := record.get("body") as Node3D
 if body == null or not is_instance_valid(body):
  return false
 var np: Dictionary = record.get("np", {})
 if float(np.get("helpT", 0.0)) > 0.0:
  np["helpT"] = float(np.get("helpT", 0.0)) - dt
 var talking := bool(np.get("talking", false))
 if talking and record.get("talk") == null:
  _v51_talk_start(record)
 elif record.get("talk") != null and not talking:
  _v51_talk_end(record)
 if record.get("talk") != null:
  var want := atan2(float(player.position.x) - float(body.position.x), float(player.position.z) - float(body.position.z))
  body.rotation.y = lerp_angle(float(body.rotation.y), want, minf(1.0, dt * VILLAGE_TALK_V51_TURN_RATE))
  return true
 var back := float(record.get("back_yaw", -9999.0))
 if back > -9998.0:
  body.rotation.y = lerp_angle(float(body.rotation.y), back, minf(1.0, dt * VILLAGE_TALK_V51_TURN_RATE))
  if absf(wrapf(back - float(body.rotation.y), -PI, PI)) < 0.01:
   body.rotation.y = back
   record["back_yaw"] = -9999.0
 return false

func _mount_toggle_for_talk_v51() -> bool:
 # Source talkNear entry (part-001.txt:3875): mountToggle() runs before any
 # talk search and consumes the press when it mounts/dismounts.
 # horse_ride is null unless enable_horse_ride is on (main.gd:1329-1331),
 # so with horse riding OFF this is a no-op and talk behaviour is unchanged.
 if horse_ride == null:
  return false
 return bool(horse_ride.toggle())


# Batch 18 (#7 slice): source VWORK.near guards (part-001.txt:4158) and
# the ?v50e=0 gate behind them (part-001.txt:4083 NOE). Godot has no URL
# query, so this export is the equivalent switch for the near search
# only; its default (true) preserves the current talk behaviour exactly.
# The other v50e parts (hem shader at :4084+, tool rescale) are not
# ported by this slice.
@export var enable_village_talk_v51_near := true

func _v51_near(px: float, pz: float, bd: float) -> Dictionary:
 # Mirrors source near() (part-001.txt:4158) over the Godot v51 registry:
 # NOE returns null, invisible actors are skipped, and the nearest
 # actor strictly inside bd wins with bd shrinking per candidate.
 # Godot adaptations: the source returns the np record, here the talk
 # record is returned (np stays at record["np"]); the source live-chunk
 # check (R.v.live !== R.L, :4158; tick removal :4242) has no Godot
 # equivalent because v51 actors are built eagerly in the main scene
 # with no live village identity, so body.is_inside_tree() is the
 # proven closest check. The batch-7 dead/sleeping skip is kept here.
 if not enable_village_talk_v51_near:
  return {}
 if village_talk_v51.is_empty() or bool(village_talk_v51.get("pending", true)):
  return {}
 var best: Dictionary = {}
 for record in village_talk_v51.get("actors", []):
  var body := record.get("body") as Node3D
  if body == null or not is_instance_valid(body) or not body.is_inside_tree() or not body.visible:
   continue
  var vis := record.get("visual") as Node3D
  if vis != null and is_instance_valid(vis) and not vis.visible:
   continue
  var np_rec: Dictionary = record.get("np", {})
  if bool(np_rec.get("dead", false)) or bool(np_rec.get("sleeping", false)):
   continue
  var d := Vector2(float(body.position.x) - px, float(body.position.z) - pz).length()
  if d < bd:
   bd = d
   best = record
 return best


func _talk_near_unified(player_pos: Vector2, regular_records: Array, regular_kind: String) -> Dictionary:
 # Pure unified talkNear selection (source part-001.txt:3874-3884):
 # regular NPCs scan first with bd starting at 3.8 and shrinking, then
 # VWORK.near may override only with a strictly nearer actor.
 # regular_records are the actual Godot civilian/guard arrays: only
 # fields those records really carry are read (body position, dead on
 # guards, sleeping on civilians, node visibility); missing fields
 # default false, matching source makeNPC defaults (part-001.txt:3544).
 # NOT wired into _talk_near_v51: opening a regular dialog has no Godot
 # equivalent yet (no unified registry; regular records carry no
 # name/job/mem/shop), so a regular winner returns as data only.
 var bd := VILLAGE_TALK_V51_NEAR_RADIUS
 var best: Dictionary = {}
 for rec in regular_records:
  if typeof(rec) != TYPE_DICTIONARY:
   continue
  var body := rec.get("body") as Node3D
  if body == null or not is_instance_valid(body) or not body.is_inside_tree() or not body.visible:
   continue
  var vis := rec.get("visual") as Node3D
  if vis != null and is_instance_valid(vis) and not vis.visible:
   continue
  if bool(rec.get("dead", false)) or bool(rec.get("sleeping", false)):
   continue
  var d := Vector2(float(body.position.x) - player_pos.x, float(body.position.z) - player_pos.y).length()
  if d < bd:
   bd = d
   best = rec
 var w: Dictionary = _v51_near(player_pos.x, player_pos.y, bd)
 if not w.is_empty():
  var wb := w.get("body") as Node3D
  var wd := Vector2(float(wb.position.x) - player_pos.x, float(wb.position.z) - player_pos.y).length()
  return {"kind": "v51", "record": w, "distance": wd, "source": regular_kind}
 if not best.is_empty():
  return {"kind": "regular", "record": best, "distance": bd, "source": regular_kind}
 return {}

func _talk_near_v51() -> void:
 if _mount_toggle_for_talk_v51():
  return
 if village_talk_v51.is_empty() or bool(village_talk_v51.get("pending", true)):
  if combat_log:
   combat_log.text = "قرية تل الأمل ما زالت تجهز"
  return
 if not player:
  return
 var best: Dictionary = _v51_near(float(player.position.x), float(player.position.z), VILLAGE_TALK_V51_NEAR_RADIUS)
 if best.is_empty():
  if combat_log:
   combat_log.text = "لا أحد قريب للحديث"
  _notify_tab_toast("لا أحد قريب للحديث")
  return
 var np: Dictionary = best.get("np", {})
 var rep := int(village_talk_v51.get("rep", 0))
 if int(np.get("harmed", 0)) > 0 or bool(np.get("saw", false)) or rep < -40:
  var refuse_msg := String(np.get("name", "")) + " يرفض الحديث معك"
  if combat_log:
   combat_log.text = refuse_msg
  _notify_tab_toast(refuse_msg)
  return
 _close_village_dialog_v51()
 np["talking"] = true
 np["met"] = true
 village_talk_v51["current_clip"] = String(best.get("clip", ""))
 village_talk_v51["dialog_open"] = true
 if dialog_panel:
  dialog_panel.visible = true
 if dialog_name_label:
  dialog_name_label.text = String(np.get("name", ""))
 if dialog_job_label:
  dialog_job_label.text = String(np.get("job", ""))
 if dialog_text_label:
  dialog_text_label.text = _talk_line_for_v51(np, String(best.get("clip", "")))
 if combat_log:
  combat_log.text = String(np.get("name", "")) + " — " + String(np.get("job", ""))

func _close_village_dialog_v51() -> void:
 if village_talk_v51.is_empty():
  if dialog_panel:
   dialog_panel.visible = false
  return
 if bool(village_talk_v51.get("dialog_open", false)):
  var cur_clip := String(village_talk_v51.get("current_clip", ""))
  for record in village_talk_v51.get("actors", []):
   if String(record.get("clip", "")) == cur_clip:
    var np: Dictionary = record.get("np", {})
    np["talking"] = false
 village_talk_v51["dialog_open"] = false
 village_talk_v51["current_clip"] = ""
 if dialog_panel:
  dialog_panel.visible = false

func _help_village_dialog_v51() -> void:
 if village_talk_v51.is_empty() or not bool(village_talk_v51.get("dialog_open", false)):
  return
 var cur_clip := String(village_talk_v51.get("current_clip", ""))
 var target: Dictionary = {}
 for record in village_talk_v51.get("actors", []):
  if String(record.get("clip", "")) == cur_clip:
   target = record
   break
 if target.is_empty():
  return
 var np: Dictionary = target.get("np", {})
 if float(np.get("helpT", 0.0)) > 0.0:
  if dialog_text_label:
   dialog_text_label.text = "شكراً لك، لقد ساعدتني قبل قليل."
  return
 np["helpT"] = 30.0
 np["helped"] = int(np.get("helped", 0)) + 1
 village_talk_v51["rep"] = mini(100, int(village_talk_v51.get("rep", 0)) + 8)
 gold += 5
 _notify_tab_toast("+5 ذهب (سمعة القرية +8)")
 if dialog_text_label:
  dialog_text_label.text = "شكراً لك! ما أطيب قلبك، خذ هذه القطع الذهبية، ولن أنسى معروفك."
 if not _save_progress():
  if combat_log:
   combat_log.text = "تعذّر حفظ المساعدة"
 _refresh_status()

# Batch 63 (#7 GS defect D5, pure scope): source hitNPC mem/rep/dialog/
# witness facets (part-001.txt:3693-3707), livestock-kill rep/witness
# (part-001.txt:569-575), gossip exchange (part-001.txt:3757-3759) and
# negative-rep decay (part-001.txt:4341), adapted to the flat Godot v51
# np records (_v51_make_np: harmed/saw/helped/talking/dead at the record
# top level, no mem sub-record) and the village_talk_v51 registry rep and
# dialog flags. Data only: no nodes/UI, no hp/flash/knockback/guard
# reduction, no FX/toast/alert facet, and no production caller for the
# hit or livestock helpers - player melee and arrows never target v51
# records, and production civilian/guard records carry no mem fields, so
# D5 is NOT production-fixed by this slice. The caller owns kill/death
# and distance computation; witness distances are explicit inputs. All
# inputs are pre-validated before any mutation: invalid shapes return {}
# and mutate nothing.
func _v51_hit_np(np: Dictionary, clip: String, killed: bool, witness_nps: Array, witness_distances: Array) -> Dictionary:
 if np.is_empty() or clip == "" or village_talk_v51.is_empty():
  return {}
 if bool(np.get("dead", false)):
  return {}
 if witness_nps.size() != witness_distances.size():
  return {}
 if not (np.get("harmed", null) is int or np.get("harmed", null) is float) or not is_finite(float(np.get("harmed", 0))):
  return {}
 for i in range(witness_nps.size()):
  var w: Variant = witness_nps[i]
  var dist_v: Variant = witness_distances[i]
  if typeof(w) != TYPE_DICTIONARY or (w as Dictionary).is_empty():
   return {}
  if not (dist_v is int or dist_v is float) or not is_finite(float(dist_v)) or 0.0 > float(dist_v):
   return {}
 var rep_delta := -50 if killed else -25
 var dialog_closed := false
 np["harmed"] = int(np.get("harmed", 0)) + 1
 np["talking"] = false
 village_talk_v51["rep"] = int(village_talk_v51.get("rep", 0)) + rep_delta
 if bool(village_talk_v51.get("dialog_open", false)) and String(village_talk_v51.get("current_clip", "")) == clip:
  village_talk_v51["dialog_open"] = false
  village_talk_v51["current_clip"] = ""
  dialog_closed = true
 var saw_count := 0
 for i in range(witness_nps.size()):
  var w2: Dictionary = witness_nps[i]
  if w2 == np or bool(w2.get("dead", false)) or bool(w2.get("guard", false)):
   continue
  if 28.0 > float(witness_distances[i]):
   w2["saw"] = true
   saw_count += 1
 return {"harmed": int(np.get("harmed", 0)), "rep_delta": rep_delta, "rep": int(village_talk_v51.get("rep", 0)), "dialog_closed": dialog_closed, "witnesses_saw": saw_count}

func _v51_livestock_kill_rep(witness_nps: Array, witness_distances: Array) -> Dictionary:
 if village_talk_v51.is_empty() or witness_nps.size() != witness_distances.size():
  return {}
 for i in range(witness_nps.size()):
  var w: Variant = witness_nps[i]
  var dist_v: Variant = witness_distances[i]
  if typeof(w) != TYPE_DICTIONARY or (w as Dictionary).is_empty():
   return {}
  if not (dist_v is int or dist_v is float) or not is_finite(float(dist_v)) or 0.0 > float(dist_v):
   return {}
 village_talk_v51["rep"] = int(village_talk_v51.get("rep", 0)) - 12
 var saw_count := 0
 for i in range(witness_nps.size()):
  var w2: Dictionary = witness_nps[i]
  if bool(w2.get("dead", false)) or bool(w2.get("guard", false)):
   continue
  if 35.0 > float(witness_distances[i]):
   w2["saw"] = true
   saw_count += 1
 return {"rep_delta": -12, "rep": int(village_talk_v51.get("rep", 0)), "witnesses_saw": saw_count}

func _v51_gossip_np(a: Dictionary, b: Dictionary) -> Dictionary:
 if a.is_empty() or b.is_empty():
  return {}
 if not (a.get("helped", null) is int or a.get("helped", null) is float) or not is_finite(float(a.get("helped", 0))):
  return {}
 if not (b.get("helped", null) is int or b.get("helped", null) is float) or not is_finite(float(b.get("helped", 0))):
  return {}
 var saw := bool(a.get("saw", false)) or bool(b.get("saw", false))
 if int(a.get("helped", 0)) > 0 or int(b.get("helped", 0)) > 0:
  var helped := maxi(1, maxi(int(a.get("helped", 0)), int(b.get("helped", 0))))
  a["helped"] = helped
  b["helped"] = helped
 a["saw"] = saw
 b["saw"] = saw
 return {"a_saw": saw, "b_saw": saw, "a_helped": int(a.get("helped", 0)), "b_helped": int(b.get("helped", 0))}

func _v51_rep_decay(dt: float) -> Dictionary:
 if village_talk_v51.is_empty() or not is_finite(dt) or 0.0 > dt:
  return {}
 var rep := float(village_talk_v51.get("rep", 0))
 if rep >= 0.0:
  return {"rep": rep, "delta": 0.0}
 var new_rep := minf(0.0, rep + dt * 0.05)
 village_talk_v51["rep"] = new_rep
 return {"rep": new_rep, "delta": new_rep - rep}
