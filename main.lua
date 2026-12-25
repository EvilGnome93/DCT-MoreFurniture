-- More Furniture (ModRack / DCTModKit Lua version) by EvilGnome93
-- Handles:
--   1. Translucent M_DCT_Glass material on all Glass sections of ProceduralMeshComponents
--   2. Walk-over / walk-through Pawn collision on Office Rug and Auto-Opening Doors
--   3. Smooth proximity auto-opening doors (for players, staff, and Server Buddy)
--   4. Auto-snapping Wall Headers onto vanilla Glass Partitions (Z + 220 cm)

local GLASS_MAT_PATH = "/Game/DCT/Art/Materials/M_DCT_Glass.M_DCT_Glass"
local LP_MAT_PATH    = "/Game/DCT/Art/Materials/M_DCT_LowPoly.M_DCT_LowPoly"
local PMC_CLASS_PATH = "/Script/ProceduralMeshComponent.ProceduralMeshComponent"
local SNAP_CLASS_PATH = "/Script/BaquBuild.BaquSnapPointComponent"
local SNAP_TAG_STR   = '(GameplayTags=((TagName="DCT.Rack.Slot.Controller")))'

local GLASS_IDS = {
  "MF_GlassWall25cm", "MF_GlassWall50cm", "MF_GlassWall1m", "MF_GlassWall2m",
  "MF_WallWindow1m", "MF_WallWindow2m", "MF_DoorGlass", "MF_DoorGlassDouble",
}

local WALKABLE_SET = {
  MF_OfficeRug = true, MF_DoorSolid = true, MF_DoorGlass = true,
  MF_DoorCage = true, MF_DoorGlassDouble = true,
}

-- Exact measured hitboxes (half-extents & center in cm) for all 29 buildables.
-- Replaces the hidden base (Desk / WallShelf / GlassPartition) collider with a 100% accurate BoxComponent!
local HITBOXES = {
  MF_DoorSolid            = { ext = {  8.0,  38.7, 106.7 }, ctr = {   0.0,   0.2, 106.7 } },
  MF_DoorGlass            = { ext = {  7.4,  38.7, 106.7 }, ctr = {   0.0,   0.2, 106.7 } },
  MF_DoorCage             = { ext = {  5.0,  43.7, 104.7 }, ctr = {   0.0,   0.1, 104.7 } },
  MF_DoorGlassDouble      = { ext = {  8.5, 100.0, 125.0 }, ctr = {   0.0,   0.0, 125.0 } },
  MF_GlassWall25cm        = { ext = {  3.0,  12.5, 125.0 }, ctr = {   0.0,   0.0, 125.0 } },
  MF_GlassWall50cm        = { ext = {  3.0,  25.0, 125.0 }, ctr = {   0.0,   0.0, 125.0 } },
  MF_GlassWall1m          = { ext = {  3.0,  50.0, 125.0 }, ctr = {   0.0,   0.0, 125.0 } },
  MF_GlassWall2m          = { ext = {  3.0, 100.0, 125.0 }, ctr = {   0.0,   0.0, 125.0 } },
  MF_GlassWallPost        = { ext = {  3.8,   3.8, 125.0 }, ctr = {   0.0,   0.0, 125.0 } },
  MF_ConferenceTable      = { ext = { 48.0,  98.0,  47.0 }, ctr = {   0.0,   0.0,  47.0 } },
  MF_Bookshelf            = { ext = { 19.5,  49.5, 100.0 }, ctr = {   0.0,   0.0, 100.0 } },
  MF_FilingCabinet        = { ext = { 25.1,  24.0,  52.5 }, ctr = {   1.1,   0.0,  52.5 } },
  MF_Armchair             = { ext = { 41.5,  44.0,  39.4 }, ctr = {  -0.5,   0.0,  39.4 } },
  MF_CoffeeTable          = { ext = { 30.0,  55.0,  25.5 }, ctr = {   0.0,   0.0,  25.5 } },
  MF_Fridge               = { ext = { 36.5,  37.0,  92.5 }, ctr = {   2.5,   0.0,  92.5 } },
  MF_Lockers              = { ext = { 24.9,  50.0,  97.5 }, ctr = {   0.9,   0.0,  97.5 } },
  MF_ReceptionDesk        = { ext = { 42.0, 100.0,  65.7 }, ctr = {   2.0,   0.0,  65.7 } },
  MF_OfficeRug            = { ext = {100.0, 150.0,   1.5 }, ctr = {   0.0,   0.0,   1.5 } },
  MF_WallHeader1m         = { ext = {  6.6,  50.0,  15.0 }, ctr = {   0.0,   0.0,  15.0 } },
  MF_WallHeader25cm       = { ext = {  6.6,  12.5,  15.0 }, ctr = {   0.0,   0.0,  15.0 } },
  MF_WallWindow1m         = { ext = {  6.8,  50.0, 125.0 }, ctr = {   0.0,   0.0, 125.0 } },
  MF_WallWindow2m         = { ext = {  6.8, 100.0, 125.0 }, ctr = {   0.0,   0.0, 125.0 } },
  MF_KitchenSink          = { ext = { 32.0,  50.0,  50.0 }, ctr = { -12.0,   0.0,  50.0 } },
  MF_KitchenCounter       = { ext = { 32.0,  50.0,  50.0 }, ctr = { -12.0,   0.0,  50.0 } },
  MF_KitchenCounterEmpty  = { ext = { 32.0,  50.0,  50.0 }, ctr = { -12.0,   0.0,  50.0 } },
  MF_KitchenCorner        = { ext = { 40.8,  40.8,  50.0 }, ctr = {  -3.2,   3.2,  50.0 } },
  MF_KitchenIsland        = { ext = { 42.5,  80.0,  46.0 }, ctr = {   0.5,   0.0,  46.0 } },
  MF_BarStool             = { ext = { 19.7,  19.7,  42.0 }, ctr = {   0.0,   0.0,  42.0 } },
  MF_KitchenWallCabinet   = { ext = { 50.0,  19.2,  35.7 }, ctr = {   0.0, -37.3, 179.3 } },
}

local DOOR_CFG = {
  MF_DoorSolid       = { kind = "swing", hinge_y =  38.5, angle = 90.0, leaf = "models/SM_MF_DoorSolid_Leaf.obj" },
  MF_DoorGlass       = { kind = "swing", hinge_y =  38.5, angle = 90.0, leaf = "models/SM_MF_DoorGlass_Leaf.obj" },
  MF_DoorCage        = { kind = "swing", hinge_y =  43.5, angle = 90.0, leaf = "models/SM_MF_DoorCage_Leaf.obj" },
  MF_DoorGlassDouble = { kind = "slide", slide_y = 44.0,
                         leaf_l = "models/SM_MF_DoorGlassDouble_LeafL.obj",
                         leaf_r = "models/SM_MF_DoorGlassDouble_LeafR.obj" },
}

-- Load leaf OBJ models once
local leaf_models = {}
for id, cfg in pairs(DOOR_CFG) do
  if cfg.leaf then
    local ok, m = pcall(DCT.mesh.load, cfg.leaf, { up = "z", scale = 100 })
    if ok then leaf_models[id] = m else DCT.warn("load %s: %s", cfg.leaf, tostring(m)) end
  else
    local okL, mL = pcall(DCT.mesh.load, cfg.leaf_l, { up = "z", scale = 100 })
    local okR, mR = pcall(DCT.mesh.load, cfg.leaf_r, { up = "z", scale = 100 })
    if okL and okR then leaf_models[id] = { L = mL, R = mR } end
  end
end

-- Load standalone popcorn bucket OBJ for animated Microwave Popcorn
local popcorn_model = nil
do
  local ok, m = pcall(DCT.mesh.load, "models/SM_MF_Popcorn.obj", { up = "z", scale = 100 })
  if ok then popcorn_model = m end
end

local SEAT_TRANSFORMS = {
  MF_Armchair = { x = 17.0, y = 0.0, z = 42.0 },
  MF_BarStool = { x = 10.0, y = 0.0, z = 72.0 },
}
local seat_done = {}
local micro_state = {} -- actor addr -> { actor, pmc, light, timer, phase }
local micro_prompt_done = {}

local function apply_seat_offset(actor, id)
  local st = SEAT_TRANSFORMS[id]
  if not st then return end
  pcall(function()
    local seats = actor.Seats
    if seats and seats:GetArrayNum() > 0 then
      seats[1].Translation = { X = st.x, Y = st.y, Z = st.z }
    end
  end)
end

-- State tables (keyed by actor address)
local glass_done   = {}
local walk_done    = {}
local scale_done   = {}
local door_state   = {}   -- addr -> { actor, cfg, open, pmc, pmc_l, pmc_r }
local snap_done    = {}   -- partition addr -> true
local headers_tagged = false

local function addr_of(obj)
  local ok, a = pcall(function() return obj:GetAddress() end)
  return ok and a or nil
end

local function get_mat(path)
  local m = DCT.object(path)
  if m and DCT.valid(m) then return m end
  return nil
end

local function apply_glass_to_look(look)
  if not look or not look.component or not DCT.valid(look.component) then return false end
  local gm = get_mat(GLASS_MAT_PATH)
  if not gm then return false end
  for i, s in ipairs(look.model.sections) do
    if s.material == "Glass" then
      pcall(function() look.component:SetMaterial(i - 1, gm) end)
    end
  end
  return true
end

local function build_leaf_pmc(actor, model, rel_loc)
  local pmc_cls = DCT.object(PMC_CLASS_PATH)
  if not pmc_cls then return nil end
  local comp = actor:AddComponentByClass(pmc_cls, false, {
    Rotation = { X = 0, Y = 0, Z = 0, W = 1 },
    Translation = rel_loc,
    Scale3D = { X = 1, Y = 1, Z = 1 },
  }, false)
  if not comp or not DCT.valid(comp) then return nil end
  pcall(function() comp:SetCollisionEnabled(0) end)
  local lp = get_mat(LP_MAT_PATH)
  local gm = get_mat(GLASS_MAT_PATH)
  for i, s in ipairs(model.sections) do
    comp:CreateMeshSection_LinearColor(i - 1, s.vertices, s.triangles, s.normals, s.uvs, {}, {}, {}, s.colors, {}, false, false)
    if s.material == "Glass" and gm then
      pcall(function() comp:SetMaterial(i - 1, gm) end)
    elseif lp then
      pcall(function() comp:SetMaterial(i - 1, lp) end)
    end
  end
  return comp
end

local function apply_exact_hitbox(actor, id)
  local hb = HITBOXES[id]
  if not hb then return false end
  local box_cls = DCT.object("/Script/Engine.BoxComponent")
  local prim_cls = DCT.object("/Script/Engine.PrimitiveComponent")
  if not box_cls or not prim_cls then return false end

  -- 1. Disable ALL collision on the hidden vanilla base components (no phantom Desk/WallShelf/Partition box!)
  local ok, comps = pcall(function() return actor:K2_GetComponentsByClass(prim_cls) end)
  if ok and comps then
    for i = 1, #comps do
      local c = comps[i]
      if type(c) == "userdata" and c.get then c = c:get() end
      if c and DCT.valid(c) then
        pcall(function() c:SetCollisionEnabled(0) end)
      end
    end
  end

  -- 2. Add one clean BoxComponent matching this buildable's exact OBJ dimensions & center
  local box = actor:AddComponentByClass(box_cls, false, {
    Rotation = { X = 0, Y = 0, Z = 0, W = 1 },
    Translation = { X = hb.ctr[1], Y = hb.ctr[2], Z = hb.ctr[3] },
    Scale3D = { X = 1, Y = 1, Z = 1 },
  }, false)
  if not box or not DCT.valid(box) then return false end
  pcall(function()
    box:SetBoxExtent({ X = hb.ext[1], Y = hb.ext[2], Z = hb.ext[3] }, true)
    box:SetCollisionEnabled(3)                -- QueryAndPhysics
    box:SetCollisionResponseToAllChannels(2)  -- ECR_Block (solid & aimable to move/sell)
    if WALKABLE_SET[id] then
      box:SetCollisionResponseToChannel(2, 0) -- ECC_Pawn = 2 -> ECR_Ignore = 0 (walk over rugs / through doors!)
    end
  end)
  return true
end

local function setup_door(actor, id, cfg)
  local k = addr_of(actor)
  if not k or door_state[k] then return end
  local look = DCT.mesh.look_of(actor)
  if not look then return end   -- wait until DCTModKit finishes applying the OBJ look

  if cfg.kind == "swing" then
    local lm = leaf_models[id]
    if not lm then return end
    pcall(function() look:show("Leaf", false) end)
    local pmc = build_leaf_pmc(actor, lm, { X = 0, Y = cfg.hinge_y, Z = 0 })
    if pmc then
      door_state[k] = { actor = actor, cfg = cfg, open = 0.0, pmc = pmc }
    end
  else
    local lm = leaf_models[id]
    if not lm then return end
    pcall(function() look:show("LeafL", false) end)
    pcall(function() look:show("LeafR", false) end)
    local pmc_l = build_leaf_pmc(actor, lm.L, { X = 0, Y = -47.0, Z = 0 })
    local pmc_r = build_leaf_pmc(actor, lm.R, { X = 0, Y =  47.0, Z = 0 })
    if pmc_l and pmc_r then
      door_state[k] = { actor = actor, cfg = cfg, open = 0.0, pmc_l = pmc_l, pmc_r = pmc_r }
    end
  end
end

local PLACEMENT_RULES = {
  MF_OfficeRug          = { bSupportsBuilding = true, bCheckOverlap = false },
  MF_DoorSolid          = { bCheckOverlap = false },
  MF_DoorGlass          = { bCheckOverlap = false },
  MF_DoorCage           = { bCheckOverlap = false },
  MF_DoorGlassDouble    = { bCheckOverlap = false },
  MF_KitchenWallCabinet = { GridSubdivisions = 2, bRequireGround = false, bCheckOverlap = false },
  MF_WallHeader1m       = { bAllowStacking = true, bRequireGround = false, bCheckOverlap = false, SnapSearchRadius = 160, SnapTags = SNAP_TAG_STR },
  MF_WallHeader25cm     = { bAllowStacking = true, bRequireGround = false, bCheckOverlap = false, SnapSearchRadius = 160, SnapTags = SNAP_TAG_STR },
}

local function ensure_header_snap_tags()
  if headers_tagged then return end
  local ok_all = true
  for id, rules in pairs(PLACEMENT_RULES) do
    local def = DCT.buildable(id)
    if def and DCT.valid(def) then
      for k, v in pairs(rules) do
        pcall(function() DCT.set(def, "Placement." .. k, v) end)
      end
    else
      ok_all = false
    end
  end
  if ok_all then headers_tagged = true end
end

local function attach_glass_snaps()
  local snap_cls = DCT.object(SNAP_CLASS_PATH)
  if not snap_cls then return end
  for _, cname in ipairs({ "BP_DCT_GlassPartition_C", "BP_DCT_GlassPartition25cm_C" }) do
    for _, a in ipairs(DCT.find_all(cname) or {}) do
      local k = addr_of(a)
      if k and not snap_done[k] then
        local ok, comp = pcall(function()
          return a:AddComponentByClass(snap_cls, false, {
            Rotation = { X = 0, Y = 0, Z = 0, W = 1 },
            Translation = { X = 0, Y = 0, Z = 220.0 },
            Scale3D = { X = 1, Y = 1, Z = 1 },
          }, false)
        end)
        if ok and comp and DCT.valid(comp) then
          pcall(function() DCT.set(comp, "SnapTags", SNAP_TAG_STR) end)
          pcall(function() DCT.set(comp, "SearchExtent", { X = 60, Y = 60, Z = 220 }) end)
          snap_done[k] = true
        end
      end
    end
  end
end

local OUR_TITLES = {
  ["Conference Table"] = true, ["Office Bookshelf"] = true, ["Filing Cabinet"] = true,
  ["Lounge Armchair"] = true, ["Coffee Table"] = true, ["Breakroom Fridge"] = true,
  ["Employee Lockers"] = true, ["Reception Desk"] = true, ["Office Rug"] = true,
  ["Office Door (Auto)"] = true, ["Glass Office Door (Auto)"] = true,
  ["Cage Security Door (Auto)"] = true, ["Double Sliding Glass Door"] = true,
  ["Glass Wall 25 cm"] = true, ["Glass Wall 50 cm"] = true, ["Glass Wall 1 m"] = true,
  ["Glass Wall 2 m"] = true, ["Glass Wall Post"] = true, ["Wall Header 1 m"] = true,
  ["Wall Header 25 cm"] = true, ["Wall Window 1 m"] = true, ["Wall Window 2 m"] = true,
  ["Kitchen Sink Counter"] = true, ["Kitchen Counter (Micro)"] = true,
  ["Kitchen Counter (Empty)"] = true, ["Kitchen Corner Counter"] = true,
  ["Kitchen Island"] = true, ["Bar Stool"] = true, ["Kitchen Wall Cabinet"] = true,
}

local function hide_fallback_glyphs()
  for _, page in pairs(FindAllOf("DCTBuildPageWidget") or {}) do
    if DCT.valid(page) and DCT.valid(page.Grid) and page:IsVisible() then
      local grid = page.Grid
      for i = grid:GetChildrenCount() - 1, 0, -1 do
        local card = grid:GetChildAt(i)
        if DCT.valid(card) and DCT.valid(card.TitleText) and DCT.valid(card.FallbackGlyph) then
          if OUR_TITLES[card.TitleText:GetText():ToString()] then
            pcall(function() card.FallbackGlyph:SetVisibility(2) end)
          end
        end
      end
    end
  end
end

-- Periodic scan (every 500 ms): hide fallback glyphs, apply glass materials, walkable flags, door rigs, and window snap points
DCT.every(500, function()
  pcall(hide_fallback_glyphs)
  ensure_header_snap_tags()
  attach_glass_snaps()

  for _, id in ipairs(GLASS_IDS) do
    for _, a in ipairs(DCT.placed(id) or {}) do
      local k = addr_of(a)
      if k and not glass_done[k] then
        local look = DCT.mesh.look_of(a)
        if look and apply_glass_to_look(look) then
          glass_done[k] = true
        end
      end
    end
  end

  for id, _ in pairs(HITBOXES) do
    for _, a in ipairs(DCT.placed(id) or {}) do
      local k = addr_of(a)
      if k and not walk_done[k] then
        if apply_exact_hitbox(a, id) then
          walk_done[k] = true
        end
      end
    end
  end

  for id, _ in pairs(SEAT_TRANSFORMS) do
    for _, a in ipairs(DCT.placed(id) or {}) do
      local k = addr_of(a)
      if k and not seat_done[k] then
        apply_seat_offset(a, id)
        seat_done[k] = true
      end
    end
  end

  for id, cfg in pairs(DOOR_CFG) do
    for _, a in ipairs(DCT.placed(id) or {}) do
      setup_door(a, id, cfg)
    end
  end

  -- Attach dedicated Microwave Popcorn E-prompt to Kitchen Counter (Micro)
  for _, mc in ipairs(DCT.placed("MF_KitchenCounter") or {}) do
    local k = addr_of(mc)
    if k and not micro_prompt_done[k] then
      micro_prompt_done[k] = true
      local h = nil
      pcall(function()
        h = DCT.prompt(mc, {
          action = "Microwave",
          name = "Popcorn",
          fn = function()
            local ms = micro_state[k]
            if not ms and popcorn_model then
              local pmc = build_leaf_pmc(mc, popcorn_model, { X = -10.0, Y = -28.0, Z = 92.0 })
              local light = nil
              local light_cls = DCT.object("/Script/Engine.PointLightComponent")
              if light_cls then
                local okL, l = pcall(function()
                  return mc:AddComponentByClass(light_cls, false, {
                    Rotation = { X = 0, Y = 0, Z = 0, W = 1 },
                    Translation = { X = 8.0, Y = 23.0, Z = 105.0 },
                    Scale3D = { X = 1, Y = 1, Z = 1 },
                  }, false)
                end)
                if okL and l and DCT.valid(l) then
                  pcall(function()
                    l:SetLightColor({ R = 1.0, G = 0.65, B = 0.15, A = 1.0 }, true)
                    l:SetAttenuationRadius(140.0)
                    l:SetIntensity(1800.0)
                  end)
                  light = l
                end
              end
              if pmc then
                pcall(function() pmc:SetRelativeScale3D({ X = 0.05, Y = 0.05, Z = 0.05 }) end)
                micro_state[k] = { actor = mc, pmc = pmc, light = light, handle = h, timer = 0.0, phase = 1 }
                if h then pcall(function() h.text("Heating...", "Popcorn") end) end
              end
            elseif ms and ms.phase == 0 then
              ms.timer = 0.0
              ms.phase = 1
              pcall(function() ms.pmc:SetVisibility(true, false) end)
              if ms.light and DCT.valid(ms.light) then pcall(function() ms.light:SetIntensity(1800.0) end) end
              if ms.handle then pcall(function() ms.handle.text("Heating...", "Popcorn") end) end
            elseif ms and ms.phase == 2 then
              ms.phase = 3
              ms.timer = 0.0
              if ms.handle then pcall(function() ms.handle.text("Eating...", "Hot Popcorn") end) end
              pcall(function()
                local pcm = FindFirstOf("PlayerCameraManager")
                if pcm and DCT.valid(pcm) and DCT.valid(pcm.TransformComponent) then
                  ms.pmc:K2_AttachToComponent(pcm.TransformComponent, FName("None"), 0, 0, 0, false)
                  ms.pmc:K2_SetRelativeLocation({ X = 38.0, Y = 18.0, Z = -22.0 }, false, {}, false)
                  ms.pmc:K2_SetRelativeRotation({ Pitch = 0.0, Yaw = -20.0, Roll = 0.0 }, false, {}, false)
                  ms.pmc:SetRelativeScale3D({ X = 0.85, Y = 0.85, Z = 0.85 })
                end
              end)
            end
          end,
        })
      end)
    end
  end
end)

-- Smooth 30 ms animation loop for all placed auto-opening doors and Microwave Popcorn
local last_t = os.clock()
local pawn_cache = {}
local last_pawn_t = 0

local function ease(t) return t * t * (3.0 - 2.0 * t) end

DCT.every(30, function()
  if next(door_state) == nil and next(micro_state) == nil then return end
  local now = os.clock()
  local dt = math.min(0.1, math.max(0.001, now - last_t))
  last_t = now

  -- Refresh pawn positions every 150 ms (covers Player, Staff, and Server Buddy)
  if now - last_pawn_t >= 0.15 then
    last_pawn_t = now
    pawn_cache = {}
    for _, p in ipairs(DCT.find_all("Pawn") or {}) do
      local ok, loc = pcall(function() return p:K2_GetActorLocation() end)
      if ok and loc then pawn_cache[#pawn_cache + 1] = loc end
    end
  end

  for k, d in pairs(door_state) do
    if not DCT.valid(d.actor) then
      door_state[k] = nil
    else
      local ok, dloc = pcall(function() return d.actor:K2_GetActorLocation() end)
      if ok and dloc then
        local near = false
        for i = 1, #pawn_cache do
          local pl = pawn_cache[i]
          local dx, dy, dz = pl.X - dloc.X, pl.Y - dloc.Y, pl.Z - dloc.Z
          if (dx * dx + dy * dy) < (160.0 * 160.0) and math.abs(dz) < 180.0 then
            near = true
            break
          end
        end
        local target = near and 1.0 or 0.0
        if d.open ~= target then
          local step = dt / 0.45
          if target > d.open then
            d.open = math.min(1.0, d.open + step)
          else
            d.open = math.max(0.0, d.open - step)
          end
          local s = ease(d.open)
          if d.cfg.kind == "swing" and DCT.valid(d.pmc) then
            pcall(function()
              d.pmc:K2_SetRelativeRotation({ Pitch = 0.0, Yaw = d.cfg.angle * s, Roll = 0.0 }, false, {}, false)
            end)
          elseif d.cfg.kind == "slide" and DCT.valid(d.pmc_l) and DCT.valid(d.pmc_r) then
            local off = d.cfg.slide_y * s
            pcall(function()
              d.pmc_l:K2_SetRelativeLocation({ X = 0.0, Y = -47.0 - off, Z = 0.0 }, false, {}, false)
              d.pmc_r:K2_SetRelativeLocation({ X = 0.0, Y =  47.0 + off, Z = 0.0 }, false, {}, false)
            end)
          end
        end
      end
    end
  end
  -- Animate any active Microwave Popcorn buckets (3s spin & puff, then sit hot on counter for 12s)
  for mk, ms in pairs(micro_state) do
    if not DCT.valid(ms.actor) or not DCT.valid(ms.pmc) then
      micro_state[mk] = nil
    elseif ms.phase == 1 then
      ms.timer = ms.timer + dt
      local p = math.min(1.0, math.max(0.05, ms.timer / 3.0))
      pcall(function()
        ms.pmc:SetRelativeScale3D({ X = p, Y = p, Z = p })
        ms.pmc:K2_SetRelativeRotation({ Pitch = 0.0, Yaw = p * 720.0, Roll = 0.0 }, false, {}, false)
      end)
      if ms.timer >= 3.0 then
        ms.phase = 2
        ms.timer = 0.0
        if ms.light and DCT.valid(ms.light) then pcall(function() ms.light:SetIntensity(0.0) end) end
        if ms.handle then pcall(function() ms.handle.text("Eat", "Hot Popcorn") end) end
      end
    elseif ms.phase == 3 then
      ms.timer = ms.timer + dt
      if ms.timer >= 2.4 then
        ms.phase = 0
        ms.timer = 0.0
        if ms.handle then pcall(function() ms.handle.text("Microwave", "Popcorn") end) end
        pcall(function()
          local root = ms.actor:K2_GetRootComponent()
          if root and DCT.valid(root) then
            ms.pmc:K2_AttachToComponent(root, FName("None"), 0, 0, 0, false)
          end
          ms.pmc:SetVisibility(false, false)
          ms.pmc:K2_SetRelativeLocation({ X = -10.0, Y = -28.0, Z = 92.0 }, false, {}, false)
          ms.pmc:K2_SetRelativeRotation({ Pitch = 0.0, Yaw = 0.0, Roll = 0.0 }, false, {}, false)
          ms.pmc:SetRelativeScale3D({ X = 0.05, Y = 0.05, Z = 0.05 })
        end)
        pcall(function()
          local ch = DCT.find_all("BP_DCT_Character_C")[1]
          if ch and DCT.valid(ch) and DCT.valid(ch.CharacterMovement) then
            local mv = ch.CharacterMovement
            mv.GroundSpeed = 220.0
            mv.SprintSpeed = 540.0
            mv.MaxWalkSpeed = 220.0
            DCT.after(120000, function()
              pcall(function()
                if DCT.valid(mv) then
                  mv.GroundSpeed = 160.0
                  mv.SprintSpeed = 400.0
                  mv.MaxWalkSpeed = 160.0
                end
              end)
            end)
          end
        end)
        DCT.toast("Hot popcorn eaten! +35% speed boost for 2 minutes!", "success")
      else
        local ep = ms.timer / 2.4
        local lift = 4.0 * ep * (1.0 - ep)
        pcall(function()
          ms.pmc:K2_SetRelativeLocation({ X = 38.0 - 12.0 * lift, Y = 18.0 - 10.0 * lift, Z = -22.0 + 13.0 * lift }, false, {}, false)
          ms.pmc:K2_SetRelativeRotation({ Pitch = -24.0 * lift, Yaw = -20.0, Roll = -16.0 * lift }, false, {}, false)
        end)
      end
    end
  end
end)

-- Reset per-world caches when a save loads
DCT.on("save_loaded", function()
  glass_done        = {}
  walk_done         = {}
  scale_done        = {}
  seat_done         = {}
  door_state        = {}
  micro_state       = {}
  micro_prompt_done = {}
  snap_done         = {}
end)

DCT.log("More Furniture v1.1.0 loaded (29 buildables, usable furniture, microwave popcorn)")
