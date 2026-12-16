//! Nameplate filters: veto plates at creation, cull them per frame.
//!
//! Two wrapper hooks drive this. The creation entry refuses a plate for a
//! unit the filters exclude; the per-frame render entry walks the live plate
//! list and removes plates whose units stopped qualifying, so the decision
//! tracks sight and combat state frame by frame. The filter order and every
//! quirk mirror the command set this stands in for — including that the
//! marked-plate prescan runs only while the marked-priority filter is on, so
//! the mark flag is deliberately stale otherwise.
//!
//! The distance rule is the headline feature: instead of the client's short
//! plate range, a plate exists wherever the camera can actually see the unit,
//! and inside ten yards even through a wall. The camera-sight test is served
//! by the cached trace in the sight module, which is what keeps this loop's
//! steady-state trace rate low.
//!
//! No diff table is possible (the effect is which plates exist on screen);
//! verification is the armed veto/remove counters and in-game observation.

use core::sync::atomic::{AtomicBool, AtomicU32, AtomicU64, Ordering};

use crate::win::tally::{self, Counter};

/// Head of the client's intrusive nameplate list.
const NAMEPLATE_LIST: usize = crate::win::EXPECTED_IMAGE_BASE + 0x0084_d92c;

/// Remove a unit's nameplate — `thiscall(ecx = unit)`.
const REMOVE_NAMEPLATE_VA: usize = crate::win::EXPECTED_IMAGE_BASE + 0x0020_8a10;

/// The client's squared native nameplate distance, an `f32` global.
const RANGE_SQUARED: usize = crate::win::EXPECTED_IMAGE_BASE + 0x0084_d988;

/// Bounds of the settable native nameplate range, in yards.
const RANGE_MIN: f64 = 1.0;
/// See [`RANGE_MIN`].
const RANGE_MAX: f64 = 41.0;

/// Plates are kept through walls inside this camera distance.
const SEE_THROUGH_WALL_DISTANCE: f32 = 10.0;

/// The near-player force-show radius of the in-combat filter.
const NEAR_PLAYER_DISTANCE: f32 = 8.0;

/// Whether any live plate's unit carries a raid mark.
///
/// Refreshed once per frame while the marked-priority filter is on, stale
/// otherwise — the original's exact behaviour, preserved.
static HAS_MARKED_PLATE: AtomicBool = AtomicBool::new(false);

/// The target a delayed hide is timing, zero for none.
static DELAYED_HIDE_TARGET: AtomicU64 = AtomicU64::new(0);
/// The engine tick at which [`DELAYED_HIDE_TARGET`] was first seen selected.
static TARGET_SELECTED_TICK: AtomicU32 = AtomicU32::new(0);
/// The plate being faded this frame, zero for none; cleared at every frame's cull.
static FADING_GUID: AtomicU64 = AtomicU64::new(0);
/// The fading plate's alpha, 0..=255.
static FADING_ALPHA: AtomicU32 = AtomicU32::new(255);
/// Set while the target-change pre-pass runs, before the client stores the target.
///
/// The filter reads [`TARGET_OVERRIDE_GUID`] instead of the `target` token then.
static TARGET_OVERRIDE_ACTIVE: AtomicBool = AtomicBool::new(false);
/// See [`TARGET_OVERRIDE_ACTIVE`].
static TARGET_OVERRIDE_GUID: AtomicU64 = AtomicU64::new(0);

/// The plate frame's alpha setter: vtable slot 10, `thiscall(ecx = frame)` plus the alpha.
const SET_ALPHA_SLOT: usize = 10;

/// Units evaluated in the per-frame walk (armed runs only).
static WALKED: Counter = Counter::zero();
/// See [`WALKED`].
static VETOED: Counter = Counter::zero();
/// See [`WALKED`].
static REMOVED: Counter = Counter::zero();

/// Per-evaluation state hoisted out of the filter chain.
///
/// The original re-resolves the target and player tokens inside every check;
/// neither can change within a frame, so they are read once per walk (and
/// once per creation veto).
struct FrameContext {
    target_guid: u64,
    player: Option<super::super::objmgr::UnitRef>,
}

/// The selected target's GUID, or the incoming one during the target-change pre-pass.
fn current_target_guid() -> u64 {
    if TARGET_OVERRIDE_ACTIVE.load(Ordering::Relaxed) {
        TARGET_OVERRIDE_GUID.load(Ordering::Relaxed)
    } else {
        super::super::objmgr::guid_of_token(c"target")
    }
}

fn frame_context() -> FrameContext {
    FrameContext {
        target_guid: current_target_guid(),
        player: super::super::objmgr::player(),
    }
}

/// The filter chain: 1 keep, 0 drop, -1 for a shape not modelled.
fn should_have_nameplate(unit: super::super::objmgr::UnitRef, ctx: &FrameContext) -> i32 {
    let guid = unit.guid();
    if super::settings::deprioritize_target_nameplate()
        && ctx.target_guid > 0
        && guid == ctx.target_guid
    {
        // The hide option always wins for the selected target; only a crowd
        // fight earns it a grace period first.
        return deprioritized_target(guid, ctx);
    }
    if !super::settings::deprioritize_target_nameplate() || ctx.target_guid == 0 {
        DELAYED_HIDE_TARGET.store(0, Ordering::Relaxed);
    }
    let prioritize_target = super::settings::prioritize_target_nameplate();
    let prioritize_marked = super::settings::prioritize_marked_nameplate();
    if (prioritize_marked || prioritize_target)
        && (ctx.target_guid > 0 || HAS_MARKED_PLATE.load(Ordering::Relaxed))
    {
        // The combination table is the original's, fall-throughs included: a
        // target-only priority with no target, and a marked-only priority
        // with no marked plate, both fall through to the normal filters.
        if prioritize_target && prioritize_marked {
            let keep = guid == ctx.target_guid || super::super::objmgr::target_mark_of(guid) > 0;
            return i32::from(keep);
        }
        if prioritize_target && ctx.target_guid > 0 {
            return i32::from(guid == ctx.target_guid);
        }
        if prioritize_marked && HAS_MARKED_PLATE.load(Ordering::Relaxed) {
            return i32::from(super::super::objmgr::target_mark_of(guid) > 0);
        }
    }
    if super::settings::hide_critter_nameplate()
        && unit.is_unit_or_player()
        && unit.creature_type() == super::super::objmgr::CREATURE_TYPE_CRITTER
        && !unit.in_combat()
    {
        return 0;
    }
    if super::settings::nameplate_combat_filter() {
        // A missing health record reads as the original's -1 sentinels, whose
        // compare then answers "full": preserved by mapping both to -1.
        let current = unit.current_hp().map_or(-1.0, f64::from);
        let maximum = unit.max_hp().map_or(-1.0, f64::from);
        let full_hp = current >= maximum;
        let in_combat = unit.in_combat()
            || (unit.object_type() == super::super::objmgr::TYPE_PLAYER
                && ctx.player.is_some_and(|player| player.can_attack(unit)));
        if full_hp && !in_combat {
            return 0;
        }
    }
    if super::settings::show_in_combat_nameplates_near_player()
        && unit.in_combat()
        && let Some(player) = ctx.player
    {
        let distance =
            super::distance::between_units(unit, player, crate::math::reach::Meter::Ranged);
        if (0.0..NEAR_PLAYER_DISTANCE).contains(&distance) {
            return 1;
        }
    }
    let cam = super::camera::translated_position();
    let pos = unit.position();
    let dx = cam[0] - pos[0];
    let dy = cam[1] - pos[1];
    let dz = cam[2] - pos[2];
    let camera_distance = (dx * dx + dy * dy + dz * dz).sqrt();
    // Inside the see-through-wall radius the distance decides the plate on its
    // own, so it is the operand that runs first and a near plate never spends
    // a trace. Such a plate also leaves the sight cache (and, in an
    // instrumented build, its counters) untouched, the sight question having
    // never been asked of it.
    i32::from(
        camera_distance <= SEE_THROUGH_WALL_DISTANCE || super::insight::camera_in_sight(unit) > 0,
    )
}

/// Whether the player is in combat with at least two attackable units also in combat.
///
/// Counted over the object manager rather than the live plates, which stays
/// stable after the target's own plate is removed.
fn multi_enemy_combat(ctx: &FrameContext) -> bool {
    let Some(player) = ctx.player else {
        return false;
    };
    if !player.in_combat() {
        return false;
    }
    let mut enemies = 0u32;
    for unit in super::super::objmgr::objects() {
        let object_type = unit.object_type();
        let admitted = (object_type == super::super::objmgr::TYPE_UNIT
            && unit.is_player_controlled() == Some(false))
            || object_type == super::super::objmgr::TYPE_PLAYER;
        if admitted && player.can_attack(unit) && unit.is_dead() == Some(false) && unit.in_combat()
        {
            enemies += 1;
            if enemies > 1 {
                return true;
            }
        }
    }
    false
}

/// The filter's answer for the selected target while the hide option is on.
///
/// The timer starts when the target changes, in or out of combat, so a later
/// combat or enemy-count flicker cannot restart it and bring an already-hidden
/// plate back. Inside a crowd fight the plate stays until the delay expires,
/// fading linearly from full alpha to none; outside one it hides at once.
fn deprioritized_target(guid: u64, ctx: &FrameContext) -> i32 {
    let now = super::super::objmgr::game_tick_ms();
    if DELAYED_HIDE_TARGET.load(Ordering::Relaxed) != guid {
        DELAYED_HIDE_TARGET.store(guid, Ordering::Relaxed);
        TARGET_SELECTED_TICK.store(now, Ordering::Relaxed);
    }
    if multi_enemy_combat(ctx) {
        let delay = super::settings::deprioritize_delay_ms();
        let elapsed = now.wrapping_sub(TARGET_SELECTED_TICK.load(Ordering::Relaxed));
        if elapsed >= delay {
            FADING_GUID.store(0, Ordering::Relaxed);
            return 0;
        }
        let fade = (1.0 - elapsed as f32 / delay as f32).clamp(0.0, 1.0);
        FADING_GUID.store(guid, Ordering::Relaxed);
        FADING_ALPHA.store((fade * 255.0) as u32, Ordering::Relaxed);
        return 1;
    }
    FADING_GUID.store(0, Ordering::Relaxed);
    0
}

/// Override the fading plate's alpha after the client's own frame update.
///
/// The client resets a plate's alpha whenever it differs from its own, so the
/// override has to follow the stock update every frame.
pub fn apply_fade(frame: usize) {
    let fading = FADING_GUID.load(Ordering::Relaxed);
    let alpha = FADING_ALPHA.load(Ordering::Relaxed);
    if fading == 0 || alpha >= 255 || frame == 0 || frame & 1 != 0 {
        return;
    }
    // SAFETY: `frame` is the live plate frame the client is updating; `+0x4e8`
    // is its unit GUID (unaligned by contract).
    let guid = unsafe { ((frame + 0x4e8) as *const u64).read_unaligned() };
    if guid != fading {
        return;
    }
    // SAFETY: `frame` is live and its first word is the vtable pointer.
    let vtable = unsafe { *(frame as *const usize) };
    // SAFETY: slot `SET_ALPHA_SLOT` of the plate frame vtable holds the alpha setter.
    let setter = unsafe { *((vtable + SET_ALPHA_SLOT * 4) as *const usize) };
    // SAFETY: the slot holds `thiscall(ecx = frame)` plus the alpha on the
    // stack, `RET 4`, void.
    let set_alpha: extern "thiscall" fn(usize, u32) = unsafe { core::mem::transmute(setter) };
    set_alpha(frame, alpha);
}

/// Cull plates against the incoming target, ahead of the client storing it.
///
/// Only runs while the hide option is on: it is the one setting whose answer
/// depends on which unit is selected.
pub fn before_set_target(guid: u64) {
    if !super::settings::modern_nameplate_distance()
        || !super::settings::deprioritize_target_nameplate()
    {
        return;
    }
    TARGET_OVERRIDE_GUID.store(guid, Ordering::Relaxed);
    TARGET_OVERRIDE_ACTIVE.store(true, Ordering::Relaxed);
    cull_pass();
    TARGET_OVERRIDE_ACTIVE.store(false, Ordering::Relaxed);
}

/// One pass over the live plate list looking for any raid-marked unit.
fn refresh_mark_status() {
    HAS_MARKED_PLATE.store(false, Ordering::Relaxed);
    // SAFETY: `NAMEPLATE_LIST` is a fixed host global at the verified image
    // base, holding the list head (zero when no plates exist).
    let mut item = unsafe { *(NAMEPLATE_LIST as *const usize) };
    while item != 0 && item & 1 == 0 {
        // SAFETY: `item` passed the liveness heuristic; `+0x4e0` is the next
        // link of the intrusive list.
        let next = unsafe { *((item + 0x4e0) as *const usize) };
        // SAFETY: `+0x4e8` is the plate's unit GUID (unaligned by contract).
        let guid = unsafe { ((item + 0x4e8) as *const u64).read_unaligned() };
        if super::super::objmgr::target_mark_of(guid) > 0 {
            HAS_MARKED_PLATE.store(true, Ordering::Relaxed);
            return;
        }
        item = next;
    }
}

/// The per-frame cull, run by the render wrapper before the frame draws.
///
/// The fade is cleared first; the walk sets it again while the delayed target
/// plate is still fading.
pub fn cull_before_render() {
    FADING_GUID.store(0, Ordering::Relaxed);
    cull_pass();
}

/// One walk of the live plate list, dropping plates the filters reject.
fn cull_pass() {
    if !super::settings::modern_nameplate_distance() {
        return;
    }
    if super::settings::prioritize_marked_nameplate() {
        refresh_mark_status();
    }
    // SAFETY: `NAMEPLATE_LIST` is a fixed host global at the verified image
    // base, holding the list head (zero when no plates exist).
    let mut item = unsafe { *(NAMEPLATE_LIST as *const usize) };
    // The head is tested before the context is built: the context is two
    // object-manager lookups read only inside the walk, so an empty list has
    // nothing to read them for. The mark prescan above stays where it is, so
    // an empty list still clears the mark flag.
    if item == 0 || item & 1 != 0 {
        return;
    }
    let ctx = frame_context();
    while item != 0 && item & 1 == 0 {
        // The next link is saved before the filter runs: dropping a plate
        // frees the current node.
        // SAFETY: `item` passed the liveness heuristic; `+0x4e0` is the next
        // link of the intrusive list.
        let next = unsafe { *((item + 0x4e0) as *const usize) };
        // SAFETY: `+0x4e8` is the plate's unit GUID (unaligned by contract).
        let guid = unsafe { ((item + 0x4e8) as *const u64).read_unaligned() };
        if let Some(unit) = super::super::objmgr::object_by_guid(guid)
            && unit.is_unit_or_player()
        {
            tally::bump(&WALKED);
            if should_have_nameplate(unit, &ctx) == 0 {
                tally::bump(&REMOVED);
                // SAFETY: a fixed `.text` entry in the live host image
                // (base verified at load); the transmuted signature
                // matches the declared prototype (`__thiscall(ecx =
                // unit)`, no return).
                let remove: extern "thiscall" fn(usize) =
                    unsafe { core::mem::transmute(REMOVE_NAMEPLATE_VA) };
                remove(unit.raw());
            }
        }
        item = next;
    }
}

/// Whether the creation wrapper should refuse this plate.
///
/// The odd-pointer veto is the original's: a half-formed unit gets no plate
/// rather than a crash. A null unit runs the displaced code unchanged.
pub fn should_veto_add(unit_raw: usize) -> bool {
    if !super::settings::modern_nameplate_distance() || unit_raw == 0 {
        return false;
    }
    if unit_raw & 1 != 0 {
        return true;
    }
    let Some(unit) = super::super::objmgr::UnitRef::try_from_raw(unit_raw as u32) else {
        return false;
    };
    if unit.is_unit_or_player() && should_have_nameplate(unit, &frame_context()) == 0 {
        tally::bump(&VETOED);
        return true;
    }
    false
}

/// One cumulative line for the plate cull, when it has walked anything.
pub fn emit_cumulative() {
    let walked = WALKED.get();
    if walked != 0 {
        crate::defer_log!(target: tally::TARGET, log::Level::Info,
            "unitxp plates: {walked} walked, {} vetoed, {} removed",
            VETOED.get(),
            REMOVED.get(),
        );
    }
}

/// The client's native nameplate range in yards.
pub fn range() -> f64 {
    // SAFETY: `RANGE_SQUARED` is a fixed host global at the verified image base.
    let squared = unsafe { core::ptr::read_volatile(RANGE_SQUARED as *const f32) };
    f64::from(squared).sqrt()
}

/// Set the client's native nameplate range, clamped to 1..41 yards.
///
/// The global holds the range squared. A non-finite request leaves it alone.
pub fn set_range(yards: f64) {
    if !yards.is_finite() {
        return;
    }
    let yards = yards.clamp(RANGE_MIN, RANGE_MAX);
    let squared = (yards * yards) as f32;
    // SAFETY: `RANGE_SQUARED` is a fixed host global at the verified image base.
    unsafe { core::ptr::write_volatile(RANGE_SQUARED as *mut f32, squared) };
}
