# Windows support plan (SQLite AddOns)

## Goal
Add Windows support while keeping the existing Linux/CMake behavior intact. Keep CMake generator-neutral (Ninja/Unix Makefiles remain supported; Visual Studio becomes viable). Follow the existing project structure/stubs.

## Current state (confirmed)

- **CMake stubs already present**
  - `CMakeLists.txt`: `if(WIN32)` sets Windows output dirs to `bin/` (runtime+library) and `lib/` (archive) and notes Windows is not supported/verified.
  - `cmake/EmbedResource.cmake`: on `WIN32` delegates to `cmake/EmbedResourceWindows.cmake`; on Unix runs `xxd -i -n <symbol> <resource> <generated>` into `${CMAKE_CURRENT_BINARY_DIR}/gen/<generated_name>`.
  - `cmake/EmbedResourceWindows.cmake`: stub that fails with "Windows resource embedding is not implemented" and documents the required contract.
  - `sqlite_stub_maker/CMakeLists.txt` and `sqlite_wrapper_tests/CMakeLists.txt` both use `sqlite_addons_embed_resource(...)` and add the returned generated file to target sources.

- **Resource consumption (the main platform-specific code)**
  - `sqlite_stub_maker/src/resources.cpp` includes `gen/code_gen_template_i.hpp` (xxd C array) and maps `Resources::CodeGenTemplateHeader` -> `code_gen_template_hpp/code_gen_template_hpp_len`.
  - `sqlite_wrapper_tests/src/resources.cpp` includes `gen/dbtemplate_db3_i.hpp` and maps `Resources::Db3Template` -> `dbtemplate_db3/dbtemplate_db3_len`; also exposes `getBinary()`.
  - Callers depend only on `Resources::getString/getBinary` and the ID constants (`generate_code.cpp`, `binary_database_template.cpp`, tests) — keep this API unchanged.

- **Existing Windows-aware code**
  - `sqlite_stub_maker/src/config.hpp`: defines `Platform` for `_WIN32` (and Linux/Unix).
  - `sqlite_wrapper/src/dll_interface.hpp`: has `_WIN32` `dllimport`/`dllexport` branch, but it checks `_SQLITE_WRAPPER` while `sqlite_wrapper/CMakeLists.txt` defines `SQLITE_WRAPPER`. On GCC the `__GNUC__` visibility attribute path is used, so this mismatch matters on Windows/MSVC.

- **Other portability gap (outside resources)**
  - `sqlite_stub_maker/src/util.cpp::makePath()` expands `~` using `getenv("HOME")` (POSIX-only). Windows typically provides `USERPROFILE`.

## Proposed changes

### 1) CMake: implement Windows resource embedding (native Win32 resource policy)
Replace the Windows stub with a real backend; keep Unix `xxd` path unchanged.

- **`cmake/EmbedResourceWindows.cmake`** (implement `sqlite_addons_embed_resource_windows(resource output symbol)`)
  - Generate a per-resource `.rc` in `${CMAKE_CURRENT_BINARY_DIR}/gen/` (e.g. `${symbol}.rc`) that embeds the source file as `RCDATA`:
    - ` <ID> RCDATA "<absolute-resource-path>" ` (or equivalent). Use a stable numeric ID.
  - Generate a small C/C++ header in `${CMAKE_CURRENT_BINARY_DIR}/gen/` (e.g. `${symbol}_resource_id.hpp`) defining the resource ID/symbol mapping used by both the `.rc` and C++ (e.g. `#define SQLITE_ADDONS_RESOURCE_<SYMBOL> <id>` or a constexpr). This header is build-tree only (not committed).
  - Set `output` (PARENT_SCOPE via the caller) to the generated `.rc` so the existing target `add_executable(... ${embedded_*})` compiles it with the platform RC tool (MSVC `rc`, MinGW `windres` via CMake).
  - Do **not** use `xxd` / do **not** generate a C byte-array header on Windows.
  - Ensure the resource is byte-identical to the source file (it is the same file embedded).

- **`cmake/EmbedResource.cmake`**
  - Keep Unix behavior identical (`xxd -i -n`, generated `*_i.hpp`, depends on resource).
  - On `WIN32`, call the Windows backend and return the generated `.rc` as `${output_var}` (the caller already adds it to sources). Pass through enough info to keep IDs/names stable (`code_gen_template_hpp`, `dbtemplate_db3`).
  - Keep the function interface stable for callers; if a small signature/behavior adjustment is needed for the generated-name/ID, update callers in the same change.

- **`sqlite_stub_maker/CMakeLists.txt` / `sqlite_wrapper_tests/CMakeLists.txt`**
  - No structural change expected. Confirm `${embedded_template}`/`${embedded_db}` is an `.rc` on Windows and a generated `.hpp` on Unix; both are valid target sources.
  - `${CMAKE_CURRENT_BINARY_DIR}` is already a private include dir (covers generated ID header).

- **`CMakeLists.txt` (root)**
  - Keep existing `WIN32` output-dir stub. Keep `find_package`/targets generator-neutral.
  - No hard-coded generator/build dir (already satisfied).

Notes:
- This intentionally follows the Windows-native resource policy (Win32 resources) rather than reproducing `xxd` output on Windows.
- The Windows backend should fail with a clear `message(FATAL_ERROR ...)` only for unsupported toolchain cases it cannot handle (not the default path).

### 2) Code: platform-specific resource loading only in `resources.cpp`
Limit platform `#ifdef` to resource acquisition; keep public API/IDs unchanged.

- **`sqlite_stub_maker/src/resources.cpp`**
  - `#if defined(_WIN32)`: `#include <windows.h>` + include the generated resource-ID header for `code_gen_template_hpp`. Load `RCDATA` via `FindResource`/`LoadResource`/`LockResource`/`SizeofResource` from `GetModuleHandle(nullptr)`. Return string view/copy from pointer+size. Handle missing resource defensively (return empty / null as today).
  - `#else`: keep existing `#include <gen/code_gen_template_i.hpp>` and the current `xxd` symbol map.

- **`sqlite_wrapper_tests/src/resources.cpp`**
  - Same pattern for `dbtemplate_db3`.
  - `getBinary()` returns the resource pointer+size on Windows (same as Unix path does today).

- **Headers (`resources.hpp`)**: no API change.

### 3) Small Windows portability fixes (recommended, confirm scope)
Not resource.cpp, but required/low-risk for a real Windows build:

- **`sqlite_stub_maker/src/util.cpp`**: `makePath()` uses `getenv("HOME")` for `~` expansion. On `_WIN32`, use `USERPROFILE` (fallback `HOMEDRIVE`+`HOMEPATH`); keep Unix behavior unchanged.
- **`sqlite_wrapper/src/dll_interface.hpp`**: align export macro with CMake definition.
  - CMake defines `SQLITE_WRAPPER` (private). Header checks `_SQLITE_WRAPPER`.
  - On MSVC (`_WIN32` && not `__GNUC__`) the export branch is selected but currently picks the wrong side; fix the macro name/check and use `__declspec(dllexport/dllimport)`.
  - Keep GCC/Clang visibility attribute path for Linux.
- **No other platform code changes expected** (no POSIX headers/usages found outside the above).

### 4) Docs / repo hygiene
- Do not add generated headers or `src/gen/`.
- `README.md` / `AGENTS.md` currently say "Windows is not supported" / "stub fails" — update after implementation to reflect actual Windows support and the native resource policy (xxd on Unix, Win32 RC on Windows).
- Keep `sqlite_stub_maker/resources/code_gen_template.hpp` and `sqlite_wrapper_tests/resources/dbtemplate.db3` as the source resources.

## Verification / acceptance

Linux (regression):
- `cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Debug`
- `cmake --build build`
- `ctest --test-dir build --output-on-failure` (7 tests, all PASS; `FAIL_REGULAR_EXPRESSION "FAILED"` remains)
- `cmake -S . -B build-release -G Ninja -DCMAKE_BUILD_TYPE=Release && cmake --build build-release`
- Smoke: `build/bin/sqlite_stub_maker sqlite_addon_examples/symbols.sql -o /tmp/example.db3 -c /tmp/generated`

Windows (new, to run on a Windows machine/CI):
- Configure/build with MSVC (and optionally MinGW): `cmake -S . -B build -DCMAKE_BUILD_TYPE=Debug` then `cmake --build build --config Debug`
- `ctest --test-dir build -C Debug --output-on-failure`
- Confirm `sqlite_wrapper` builds/links as DLL and symbols export correctly.
- Confirm `sqlite_stub_maker` loads embedded template and generates identical outputs for the example schema.
- Confirm embedded resources are byte-identical to source files.

## Decisions to confirm before implementation
1. **Windows resource mechanism:** use native Win32 `.rc` + `RCDATA` + `FindResource/LoadResource/LockResource` (requires CMake backend + `resources.cpp` platform branches + small generated resource-id header). This matches "Windows-specific resource policy" but means more than `resources.cpp` alone.
2. **Scope of portability fixes:** include `util.cpp` `~`/`HOME` handling and `dll_interface.hpp` export-macro mismatch in the same change? (recommended for a working Windows build)
3. **Toolchain expectation:** support MSVC first (and MinGW if straightforward)? vcpkg/system packages provide SQLite3/libxml2/Boost.
