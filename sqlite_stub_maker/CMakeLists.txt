find_package(SQLite3 REQUIRED)
find_package(LibXml2 REQUIRED)
find_package(Boost REQUIRED)

include(EmbedResource)

sqlite_addons_embed_resource(embedded_template
  "${CMAKE_CURRENT_SOURCE_DIR}/resources/code_gen_template.hpp"
  code_gen_template_hpp
  code_gen_template_i.hpp)

add_executable(sqlite_stub_maker
    src/arguments.cpp
    src/build_sqlite_database.cpp
    src/code_macro_dictionary.cpp
    src/db_auxiliary.cpp
    src/db_object_extract.cpp
    src/db_schema_object_cache.cpp
    src/error_handling.cpp
    src/execute_assertion.cpp
    src/generate_code.cpp
    src/in_memory_sqlite_database.cpp
    src/load_orm_mappings.cpp
    src/load_sql_script.cpp
    src/orm_mappings_data.cpp
    src/resolve_orm_mappings.cpp
    src/resources.cpp
    src/run_generation_core.cpp
    src/split_sql_into_commands.cpp
    src/sql_analyzer.cpp
    src/sql_engine.cpp
    src/sql_lint.cpp
    src/sql_string_iterator.cpp
    src/sql_tokenizer.cpp
    src/sqlite_stub_maker.cpp
    src/util.cpp
    src/xml_node_analyzer.cpp
    src/xml_node_analyzer_impl.cpp
    ${embedded_template})

target_include_directories(sqlite_stub_maker PRIVATE
    ${CMAKE_CURRENT_BINARY_DIR}
    ${CMAKE_CURRENT_SOURCE_DIR}/src)

target_link_libraries(sqlite_stub_maker PRIVATE
    SQLite::SQLite3
    LibXml2::LibXml2
    Boost::headers)

if(CMAKE_CXX_COMPILER_ID MATCHES "GNU|Clang")
  target_compile_options(sqlite_stub_maker PRIVATE -Wall)
endif()

if(CMAKE_CXX_COMPILER_ID STREQUAL "GNU"
   AND CMAKE_CXX_COMPILER_VERSION VERSION_LESS 9)
  target_link_libraries(sqlite_stub_maker PRIVATE stdc++fs)
endif()
