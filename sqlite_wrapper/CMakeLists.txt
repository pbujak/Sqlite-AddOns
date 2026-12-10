find_package(SQLite3 REQUIRED)

add_library(sqlite_wrapper SHARED
    src/db_exception.cpp
    src/open_database.cpp
    src/private/bind_fields_as_parameters_visitor.cpp
    src/private/column_data_provider.cpp
    src/private/database_impl.cpp
    src/private/query_impl.cpp
    src/private/record_iterator_impl.cpp
    src/private/table_accessor_impl.cpp)

target_sources(sqlite_wrapper PUBLIC FILE_SET HEADERS
    BASE_DIRS ${CMAKE_CURRENT_SOURCE_DIR}/src
    FILES
        src/db_exception.hpp
        src/db_query.hpp
        src/db_record_iterator.hpp
        src/db_result.hpp
        src/db_table.hpp
        src/db_table_auxiliary.hpp
        src/dll_interface.hpp
        src/i_database.hpp
        src/i_database_template.hpp
        src/i_query.hpp
        src/i_record_iterator.hpp
        src/i_record_wrapper.hpp
        src/i_table_accessor.hpp
        src/open_database.hpp
        src/record_wrapper_impl.hpp
        src/visitors.hpp
        src/private/bind_fields_as_parameters_visitor.hpp
        src/private/bind_parameter.hpp
        src/private/column_data_provider.hpp
        src/private/database_impl.hpp
        src/private/query_impl.hpp
        src/private/record_iterator_impl.hpp
        src/private/sqlite_call.hpp
        src/private/sqlite_handle.hpp
        src/private/table_accessor_impl.hpp)

target_include_directories(sqlite_wrapper PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}/src)

# Preserve the existing makefile definition.
target_compile_definitions(sqlite_wrapper PRIVATE SQLITE_WRAPPER)

target_link_libraries(sqlite_wrapper PRIVATE SQLite::SQLite3)

if(CMAKE_CXX_COMPILER_ID MATCHES "GNU|Clang")
  target_compile_options(sqlite_wrapper PRIVATE -Wall)
endif()
