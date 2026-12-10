include(EmbedResource)

sqlite_addons_embed_resource(embedded_db
  "${CMAKE_CURRENT_SOURCE_DIR}/resources/dbtemplate.db3"
  dbtemplate_db3
  dbtemplate_db3_i.hpp)

add_executable(sqlite_wrapper_tests
    src/binary_database_template.cpp
    src/main.cpp
    src/resources.cpp
    src/test_base.cpp
    src/test_open.cpp
    src/test_query.cpp
    src/test_records.cpp
    ${embedded_db})

target_include_directories(sqlite_wrapper_tests PRIVATE
    ${CMAKE_CURRENT_BINARY_DIR}
    ${CMAKE_CURRENT_SOURCE_DIR}/src)

target_link_libraries(sqlite_wrapper_tests PRIVATE sqlite_wrapper)

if(CMAKE_CXX_COMPILER_ID MATCHES "GNU|Clang")
  target_compile_options(sqlite_wrapper_tests PRIVATE -Wall)
endif()

add_test(NAME sqlite_wrapper_tests COMMAND sqlite_wrapper_tests)
set_tests_properties(sqlite_wrapper_tests PROPERTIES
    FAIL_REGULAR_EXPRESSION "FAILED"
    RUN_SERIAL TRUE)
