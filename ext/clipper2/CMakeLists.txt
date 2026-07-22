cmake_minimum_required(VERSION 3.15)
project(clipper2_native LANGUAGES CXX)

find_package(Ruby 3.2 REQUIRED COMPONENTS Development)

set(VENDOR_DIR "${CMAKE_CURRENT_SOURCE_DIR}/vendor")
set(CLIPPER2_SOURCES
  "${VENDOR_DIR}/src/clipper.engine.cpp"
  "${VENDOR_DIR}/src/clipper.offset.cpp"
  "${VENDOR_DIR}/src/clipper.rectclip.cpp"
  "${VENDOR_DIR}/src/clipper.triangulation.cpp"
)

add_library(clipper2_native MODULE clipper2_native.cpp ${CLIPPER2_SOURCES})
target_compile_features(clipper2_native PRIVATE cxx_std_17)
target_include_directories(clipper2_native PRIVATE "${VENDOR_DIR}/include" ${Ruby_INCLUDE_DIRS})
target_link_libraries(clipper2_native PRIVATE ${Ruby_LIBRARY})
set_target_properties(clipper2_native PROPERTIES PREFIX "")

execute_process(
  COMMAND "${Ruby_EXECUTABLE}" -rrbconfig -e "print RbConfig::CONFIG.fetch('DLEXT')"
  OUTPUT_VARIABLE RUBY_DLEXT
  OUTPUT_STRIP_TRAILING_WHITESPACE
  COMMAND_ERROR_IS_FATAL ANY
)
set_target_properties(clipper2_native PROPERTIES SUFFIX ".${RUBY_DLEXT}")
