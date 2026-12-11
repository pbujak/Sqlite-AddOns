# Embed a binary/text resource as a C array header.
#
# Usage:
#   sqlite_addons_embed_resource(
#       <output_variable> <resource_file> <symbol> <generated_file_name>)
#
# The generated header is written to ${CMAKE_CURRENT_BINARY_DIR}/gen and must be
# added to the target sources so the build system knows how to produce it.
#
# Unix: uses xxd -i -n <symbol>, matching the old prebuild.sh output.
# Windows: delegates to the not-implemented stub in EmbedResourceWindows.cmake.

function(sqlite_addons_embed_resource output_var resource symbol generated_name)
  get_filename_component(resource "${resource}" ABSOLUTE)
  set(gen_dir "${CMAKE_CURRENT_BINARY_DIR}/gen")
  set(generated "${gen_dir}/${generated_name}")

  if(WIN32)
    include("${CMAKE_CURRENT_FUNCTION_LIST_DIR}/EmbedResourceWindows.cmake")
    sqlite_addons_embed_resource_windows(
        "${resource}" "${generated}" "${symbol}")
    set(${output_var} "${generated}" PARENT_SCOPE)
    return()
  endif()

  find_program(XXD_EXECUTABLE NAMES xxd REQUIRED)

  add_custom_command(
    OUTPUT  "${generated}"
    COMMAND "${CMAKE_COMMAND}" -E make_directory "${gen_dir}"
    COMMAND "${XXD_EXECUTABLE}" -i -n "${symbol}" "${resource}" "${generated}"
    DEPENDS "${resource}"
    COMMENT "Embedding ${resource}"
    VERBATIM)

  set(${output_var} "${generated}" PARENT_SCOPE)
endfunction()
