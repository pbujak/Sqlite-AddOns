# SQLite AddOns

SQLite stub generator (database + C++ record headers) and a C++ wrapper library for using the generated code.

Detailed information is on the related wiki.

## Components

- `sqlite_wrapper/` — `libsqlite_wrapper.so`, a SQLite3 wrapper (`sqlw` namespace). Public API is in `src/*.hpp`; implementations are in `src/private/`.
- `sqlite_stub_maker/` — CLI that generates a SQLite template DB and C++ record headers from a SQL schema plus ORM XML.
- `sqlite_wrapper_tests/` — self-registering tests for the wrapper and generated-record contract.
- `sqlite_addon_examples/` — sample `symbols.sql` + `orm-symbols.xml` inputs (not built).
- `cmake/` — CMake resource-embedding helpers.

## Requirements

- CMake 3.30+
- C++17 compiler
- `xxd` (Unix resource embedding)
- SQLite3 development headers/libraries
- libxml2 development headers/libraries
- Boost headers (`boost/algorithm/string.hpp`)

## Build

CMake is the only build system. The generator and build directory are caller-supplied parameters (supported generators: Ninja, Unix Makefiles).

```bash
cmake -S . -B build -DCMAKE_BUILD_TYPE=<Debug|Release>
cmake --build build
```

`-G` is optional: pass `-G <generator>` to select one of the supported generators;
otherwise CMake uses the platform default. Replace `<Debug|Release>` with the
desired configuration. Release keeps `-O3` without `-DNDEBUG`, matching the
previous build semantics.

For multi-config generators, select the configuration at build/test time:

```bash
cmake --build build --config Debug
ctest --test-dir build -C Debug --output-on-failure
```

Outputs:

- `build/bin/sqlite_stub_maker`
- `build/lib/libsqlite_wrapper.so`
- `build/bin/sqlite_wrapper_tests` (when `BUILD_TESTING` is enabled, default)

The wrapper target sets a build-tree `RUNPATH`, so `LD_LIBRARY_PATH` is not required for normal build-tree runs.

## Tests

```bash
ctest --test-dir build --output-on-failure
```

Or run the test binary directly:

```bash
build/bin/sqlite_wrapper_tests
```

Notes:

- Tests self-register via `UNIT_TEST` and all tests run.
- The test runner returns `0` even on assertion failure; check `PASSED`/`FAILED` output. CTest uses `FAIL_REGULAR_EXPRESSION "FAILED"`.
- Tests share/delete a temporary database file and are configured with `RUN_SERIAL TRUE`.
- Current suite: 7 tests.

## Stub maker usage

```bash
build/bin/sqlite_stub_maker schema.sql [-o out.db3] [-c code-dir]
```

Example:

```bash
build/bin/sqlite_stub_maker sqlite_addon_examples/symbols.sql \
  -o /tmp/example.db3 -c /tmp/generated
```

The SQL file may start with an ORM mapping include directive:

```sql
--#include-orm-mappings "orm-symbols.xml"
```

The XML path is resolved relative to the SQL file.

## Resources and generation notes

- `sqlite_stub_maker/resources/code_gen_template.hpp` is a **resource file** embedded into the stub maker binary; it is not a normal C++ header.
- `sqlite_wrapper_tests/resources/dbtemplate.db3` is embedded into the test binary.
- On Unix, resources are embedded with `xxd -i -n <symbol>` via `cmake/EmbedResource.cmake` into the build tree (`gen/*_i.hpp`). Do not commit generated headers or create `src/gen/`.
- Windows is not supported. `cmake/EmbedResourceWindows.cmake` is an explicit stub that fails with a "not implemented" message.

## Migration

The previous Eclipse CDT/makefile build has been removed. See `MIGRATION_DETAILS.md` for migration details and acceptance criteria.
