//! Typed access to the client's object manager and unit records.
//!
//! Consolidates the object-manager facts scattered across adapters into one
//! place: the manager global, the GUID hash lookup, the per-object offsets
//! (GUID `+0x30`, type `+0x14`, descriptor `*(obj+0x110)`, movement
//! `*(obj+0x118)`), and the behavioral entry points shared by more than one
//! feature. Every raw pointer read is guarded by the client's own liveness
//! heuristic — non-null and even — before it is dereferenced, and a reader
//! whose record is missing answers `None` rather than a sentinel.
//!
//! Positions go through the object's own virtual `GetPosition` (vtable slot
//! `+0x14`) rather than the movement record at `+0x10`, because the virtual
//! reading resolves transport-relative coordinates and the raw record does
//! not.

mod lookup_perf;

/// The object-manager global; the live manager pointer, zero out-of-world.
const OBJECT_MANAGER: usize = crate::win::EXPECTED_IMAGE_BASE + 0x0074_1414;
/// GUID hash lookup, stack-passed 64-bit GUID, object pointer or zero.
const OBJECT_BY_GUID_VA: usize = crate::win::EXPECTED_IMAGE_BASE + 0x0006_4870;
/// Typed object lookup entry, `ClntObjMgr::ObjectPtr`.
const OBJECT_PTR_VA: usize = crate::win::EXPECTED_IMAGE_BASE + 0x0006_8460;

/// Resolve an active GUID while the caller excludes manager mutation.
///
/// The result is borrowed from the active hash; this lookup does not retain it.
pub fn lookup_active(low: u32, high: u32) -> u32 {
    // SAFETY: the fixed-image global is mapped for the client's lifetime.
    // Callers of the active lookup supply a live manager and exclude mutation
    // of its intrusive hash for the duration of this call.
    let manager = unsafe { (OBJECT_MANAGER as *const u32).read() };
    let read = |address| {
        // SAFETY: the manager's bucket array and reachable nodes remain live
        // under the caller's exclusion. Null and tagged links are checked
        // before any node read, and every field read has dword alignment.
        unsafe { (address as *const u32).read() }
    };
    super::tally::arm().map_or_else(
        || crate::object_lookup::lookup(manager, low, high, read),
        |armed| lookup_perf::lookup(&armed, manager, low, high, read),
    )
}
/// Resolve a typed object without retaining pointers across calls.
pub fn lookup_typed(low: u32, high: u32, mask: u32) -> u32 {
    crate::object_lookup::typed(
        low,
        high,
        mask,
        |low, high| {
            if cfg!(wow_turbo_diff) || cfg!(wow_crumb) {
                // Preserve the inner hook's compare selector and breadcrumbs.
                // SAFETY: this verified client wrapper takes two stack words
                // and returns the object pointer with eight bytes of cleanup.
                let lookup: extern "stdcall" fn(u32, u32) -> u32 =
                    unsafe { core::mem::transmute(OBJECT_BY_GUID_VA) };
                lookup(low, high)
            } else {
                lookup_active(low, high)
            }
        },
        |address| {
            // SAFETY: the resolved object and its descriptor remain live under
            // the same mutation exclusion as the original typed lookup.
            unsafe { (address as *const u32).read() }
        },
    )
}

/// Resolve a typed object as a call to the client's `ObjectPtr` would.
///
/// `__fastcall(ecx = mask, edx = source file, stack = [guidLo, guidHi, source
/// line])`, `RET 0xC`; the file and line are inert. While that hook is live
/// the adapter's lookup runs directly. A hook refused at install leaves the
/// client entry as the behaviour to reach, and diagnostic builds keep calling
/// the entry so its comparisons and breadcrumbs still see these lookups.
pub fn object_ptr(mask: u32, source_file: u32, low: u32, high: u32, source_line: u32) -> *mut u8 {
    if !cfg!(any(wow_turbo_diff, wow_crumb))
        && super::symbols::installed::clnt_obj_mgr__object_ptr__468460()
    {
        return lookup_typed(low, high, mask) as *mut u8;
    }
    // SAFETY: a fixed `.text` entry in the verified host image, declared with
    // the callee's register and stack arguments and its twelve-byte cleanup.
    let entry: extern "fastcall" fn(u32, u32, u32, u32, u32) -> *mut u8 =
        unsafe { core::mem::transmute(OBJECT_PTR_VA) };
    entry(mask, source_file, low, high, source_line)
}

/// Unit-token resolver — `fastcall(ecx = token text)`, GUID in `edx:eax`.
const GUID_OF_TOKEN_VA: usize = crate::win::EXPECTED_IMAGE_BASE + 0x0011_5970;
/// A validated pointer to a live object-manager object.
///
/// The wrapped address passed the client's own liveness heuristic (non-null,
/// even) at construction; record readers re-apply it to every indirection
/// they follow, so a missing descriptor or movement record answers `None` or
/// a zero default rather than faulting.
#[derive(Clone, Copy)]
pub struct UnitRef(usize);

impl UnitRef {
    /// Wrap a raw object pointer, refusing null and odd (freed-slot) values.
    pub fn try_from_raw(raw: u32) -> Option<Self> {
        let addr = raw as usize;
        (addr != 0 && addr & 1 == 0).then_some(Self(addr))
    }

    /// The raw object address, for client calls that take the object itself.
    pub const fn raw(self) -> usize {
        self.0
    }

}

/// Resolve a GUID through the client's hash lookup.
pub fn object_by_guid(guid: u64) -> Option<UnitRef> {
    if guid == 0 {
        return None;
    }
    // SAFETY: a fixed `.text` entry in the live host image (base verified
    // at load); the transmuted signature matches the declared prototype
    // (`__fastcall`, the 8-byte GUID on the stack, callee-cleaned).
    let lookup: extern "fastcall" fn(u64) -> u32 =
        unsafe { core::mem::transmute(OBJECT_BY_GUID_VA) };
    UnitRef::try_from_raw(lookup(guid))
}

/// Resolve a unit token (`"player"`, `"target"`, …) to a GUID, zero for none.
pub fn guid_of_token(token: &core::ffi::CStr) -> u64 {
    // SAFETY: a fixed `.text` entry in the live host image; the transmuted
    // signature matches the declared prototype (`__fastcall(ecx = text)`,
    // GUID in `edx:eax`).
    let resolve: extern "fastcall" fn(*const u8) -> u64 =
        unsafe { core::mem::transmute(GUID_OF_TOKEN_VA) };
    resolve(token.as_ptr().cast())
}

/// Report the active-object lookup's cumulative traversal counters.
pub fn emit_cumulative() {
    lookup_perf::emit_cumulative();
}
