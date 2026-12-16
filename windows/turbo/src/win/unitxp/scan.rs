//! The `scan` command: object-manager sweeps that answer a table of hits.
//!
//! `rares` lists living rare and rare-elite creatures; `enemyPlayers` lists
//! living players the active player may attack, whether or not a nameplate is
//! drawn for them. Each hit is `{ guid = "0x…", distance = yards }`, plus
//! `classification = "rare" | "rareelite"` for creatures. Distances use the
//! ranged meter and the list runs nearest first, with unmeasurable distances
//! (-1) last. Out of world the answer is an empty table.
//!
//! The walk stops after ten thousand objects, so a corrupted list cannot hold
//! the game thread. No diff table is possible (the result is a Lua table);
//! verification is in-game observation.

use core::cmp::Ordering;

use crate::{
    math::reach::Meter,
    win::{
        lua::LuaState,
        objmgr::{self, UnitRef},
    },
};

/// Objects visited per sweep before the walk gives up.
const WALK_CAP: usize = 10_000;

/// One listed object.
struct Hit {
    guid: u64,
    distance: f32,
    rare_elite: bool,
}

/// Nearest first; a negative (unmeasurable) distance sorts after every real one.
fn nearest_first(a: &Hit, b: &Hit) -> Ordering {
    match (a.distance < 0.0, b.distance < 0.0) {
        (true, true) => Ordering::Equal,
        (true, false) => Ordering::Greater,
        (false, true) => Ordering::Less,
        (false, false) => a.distance.total_cmp(&b.distance),
    }
}

/// Call `visit(player, object)` for every object, or never when out of world.
fn walk(mut visit: impl FnMut(UnitRef, UnitRef)) {
    let Some(player) = objmgr::player() else {
        return;
    };
    for object in objmgr::objects().take(WALK_CAP) {
        visit(player, object);
    }
}

fn hit(player: UnitRef, unit: UnitRef, rare_elite: bool) -> Option<Hit> {
    let guid = unit.guid();
    (guid != 0).then(|| Hit {
        guid,
        distance: super::distance::between_units(player, unit, Meter::Ranged),
        rare_elite,
    })
}

/// `scan rares`: living rare and rare-elite creatures, nearest first.
pub fn rares(lua: &LuaState) -> i32 {
    let mut hits = Vec::new();
    walk(|player, unit| {
        if unit.object_type() != objmgr::TYPE_UNIT {
            return;
        }
        let rare_elite = match unit.classification() {
            Some(objmgr::CLASSIFICATION_RARE_ELITE) => true,
            Some(objmgr::CLASSIFICATION_RARE) => false,
            _ => return,
        };
        if unit.is_dead() == Some(false) {
            hits.extend(hit(player, unit, rare_elite));
        }
    });
    answer(lua, hits, true)
}

/// `scan enemyPlayers`: living players the active player may attack.
pub fn enemy_players(lua: &LuaState) -> i32 {
    let mut hits = Vec::new();
    walk(|player, unit| {
        if unit.raw() != player.raw()
            && unit.object_type() == objmgr::TYPE_PLAYER
            && unit.is_dead() == Some(false)
            && player.can_attack(unit)
        {
            hits.extend(hit(player, unit, false));
        }
    });
    answer(lua, hits, false)
}

/// Push the sorted hits as an array of records; answers the result count.
fn answer(lua: &LuaState, mut hits: Vec<Hit>, with_classification: bool) -> i32 {
    hits.sort_by(nearest_first);
    lua.new_table();
    for (slot, hit) in hits.iter().enumerate() {
        lua.push_number(f64::from(
            u32::try_from(slot + 1).expect("a sweep is bounded by the walk cap"),
        ));
        lua.new_table();
        set_text(lua, b"guid", format!("0x{:016X}", hit.guid).as_bytes());
        lua.push_bytes(b"distance");
        lua.push_number(f64::from(hit.distance));
        lua.set_table(-3);
        if with_classification {
            let class: &[u8] = if hit.rare_elite {
                b"rareelite"
            } else {
                b"rare"
            };
            set_text(lua, b"classification", class);
        }
        lua.set_table(-3);
    }
    1
}

/// Set `record[key] = value` on the record at the top of the stack.
fn set_text(lua: &LuaState, key: &[u8], value: &[u8]) {
    lua.push_bytes(key);
    lua.push_bytes(value);
    lua.set_table(-3);
}
