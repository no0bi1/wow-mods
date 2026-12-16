//! Reads a file out of the client's own game archives through its file layer.
//!
//! The client's stock fonts ship inside its data archives, not as loose files,
//! so a loose-file read alone finds nothing on a plain install. The file layer
//! searches every archive the client has open, which only exist once the
//! client has finished starting up: a read before then finds nothing and says
//! so with `None`, and a caller that caches the answer should not ask early.
//!
//! All four entries are `stdcall` and callee-clean their arguments. Reads are
//! made on the game thread only; the file layer is not documented as
//! thread-safe.

/// `SFileOpenFileEx` — `stdcall(archive = 0 for all, name, scope = 0, *handle)`, BOOL.
const OPEN_FILE_VA: usize = crate::win::EXPECTED_IMAGE_BASE + 0x0024_77c0;
/// `SFileGetFileSize` — `stdcall(handle, *high)`, the low dword of the size.
const GET_FILE_SIZE_VA: usize = crate::win::EXPECTED_IMAGE_BASE + 0x0024_87f0;
/// `SFileReadFile` — `stdcall(handle, buffer, length, *read, overlapped, unused)`, BOOL.
const READ_FILE_VA: usize = crate::win::EXPECTED_IMAGE_BASE + 0x0024_8460;
/// `SFileCloseFile` — `stdcall(handle)`, BOOL.
const CLOSE_FILE_VA: usize = crate::win::EXPECTED_IMAGE_BASE + 0x0024_8730;

/// Files above this size are refused; the largest stock font is well under it.
const MAX_FILE_BYTES: u32 = 16 * 1024 * 1024;

/// The whole file at `path` (backslash-separated, relative to the archive root).
pub fn read(path: &core::ffi::CStr) -> Option<Vec<u8>> {
    let mut handle: usize = 0;
    // SAFETY: a fixed `.text` entry in the live host image (base verified at
    // load); the transmuted signature matches the declared prototype.
    let open: extern "stdcall" fn(usize, *const u8, u32, *mut usize) -> i32 =
        unsafe { core::mem::transmute(OPEN_FILE_VA) };
    if open(0, path.as_ptr().cast(), 0, &raw mut handle) == 0 || handle == 0 {
        return None;
    }
    let bytes = read_open(handle);
    // SAFETY: a fixed `.text` entry in the live host image; the transmuted
    // signature matches the declared prototype.
    let close: extern "stdcall" fn(usize) -> i32 = unsafe { core::mem::transmute(CLOSE_FILE_VA) };
    close(handle);
    bytes
}

/// The contents of an already-open file, or `None` for an empty, oversized or short read.
fn read_open(handle: usize) -> Option<Vec<u8>> {
    // SAFETY: a fixed `.text` entry in the live host image; the transmuted
    // signature matches the declared prototype.
    let file_size: extern "stdcall" fn(usize, *mut u32) -> u32 =
        unsafe { core::mem::transmute(GET_FILE_SIZE_VA) };
    let size = file_size(handle, core::ptr::null_mut());
    if size == 0 || size > MAX_FILE_BYTES {
        return None;
    }
    let mut bytes = vec![0u8; size as usize];
    let mut got: u32 = 0;
    // SAFETY: a fixed `.text` entry in the live host image; the transmuted
    // signature matches the declared prototype.
    let read_file: extern "stdcall" fn(
        usize,
        *mut u8,
        u32,
        *mut u32,
        *mut core::ffi::c_void,
        i32,
    ) -> i32 = unsafe { core::mem::transmute(READ_FILE_VA) };
    let ok = read_file(
        handle,
        bytes.as_mut_ptr(),
        size,
        &raw mut got,
        core::ptr::null_mut(),
        0,
    );
    (ok != 0 && got == size).then_some(bytes)
}
