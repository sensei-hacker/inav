# .uf2 generation for RP2350 targets.
#
# Invoked from cmake/rp2350.cmake as a POST_BUILD step. The .uf2 is the only
# firmware image RP2350 targets publish (no .hex), so a failed conversion
# fails the build.
#
# Behaviour:
#   * If picotool is available and accepts --family rp2350-arm-s, use it.
#   * Otherwise (picotool missing, too old for RP2350, or it failed) fall back
#     to src/utils/elf2uf2.rb, which is byte-identical to picotool for this
#     image (the ELF carries the RP2350 IMAGE_DEF).
#   * If every path fails, the build fails.
#
# Usage:
#   cmake -DELF=<path> -DBIN=<path> -DOUT=<path>
#         [-DPICOTOOL=<path-or-empty>] -DRUBY=<path>
#         -P rp2350_uf2.cmake

set(converter_msg "")

# 1) picotool first (nicer diagnostics / handles the RP2350 IMAGE_DEF block).
if(PICOTOOL AND EXISTS "${ELF}")
    execute_process(
        COMMAND "${PICOTOOL}" uf2 convert "${ELF}" "${OUT}" --family rp2350-arm-s
        RESULT_VARIABLE picotool_rc
        OUTPUT_QUIET ERROR_QUIET
    )
    if(picotool_rc EQUAL 0)
        message(STATUS "rp2350 .uf2: generated ${OUT} via picotool")
        return()
    endif()
    set(converter_msg "picotool failed (rc=${picotool_rc}); ")
endif()

# 2) The in-tree elf2uf2.rb. The firmware build already needs ruby (cmake/settings.cmake).
if(RUBY AND EXISTS "${BIN}")
    execute_process(
        COMMAND "${RUBY}" "${CMAKE_CURRENT_LIST_DIR}/../src/utils/elf2uf2.rb" "${BIN}" "${OUT}"
        RESULT_VARIABLE elf2uf2_rc
    )
    if(elf2uf2_rc EQUAL 0)
        message(STATUS "rp2350 .uf2: generated ${OUT} via elf2uf2.rb")
        return()
    endif()
    string(APPEND converter_msg "elf2uf2.rb failed (rc=${elf2uf2_rc})")
else()
    string(APPEND converter_msg "no ruby or no .bin for elf2uf2.rb")
endif()

file(REMOVE "${OUT}")
message(FATAL_ERROR "rp2350 .uf2: ${converter_msg} — cannot produce ${OUT} (install ruby or picotool)")
