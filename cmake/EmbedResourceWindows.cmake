# Windows resource-embedding stub.
#
# Windows is not supported by this migration. This function exists so the
# extension point is defined and configure fails loudly instead of producing a
# broken or half-working build. A real implementation must generate a header
# with:
#
#   unsigned char <symbol>[] = { ... };
#   unsigned int <symbol>_len = <byte-count>;
#
# byte-identical to the Unix `xxd -i -n <symbol>` output.

function(sqlite_addons_embed_resource_windows resource output symbol)
  message(FATAL_ERROR
    "Windows resource embedding is not implemented. "
    "Implement the resource-to-C-array backend in "
    "cmake/EmbedResourceWindows.cmake (must define "
    "code_gen_template_hpp/_len and dbtemplate_db3/_len). "
    "Windows is not supported by this migration yet.")
endfunction()
