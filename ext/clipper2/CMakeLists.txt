cmake_minimum_required(VERSION 3.15)
project(clipper2_native LANGUAGES CXX)

set(VENDOR_DIR "${CMAKE_CURRENT_SOURCE_DIR}/vendor")
set(CLIPPER2_SOURCES
  "${VENDOR_DIR}/src/clipper.engine.cpp"
  "${VENDOR_DIR}/src/clipper.offset.cpp"
  "${VENDOR_DIR}/src/clipper.rectclip.cpp"
  "${VENDOR_DIR}/src/clipper.triangulation.cpp"
)

add_library(clipper2_native MODULE clipper2_native.cpp ${CLIPPER2_SOURCES})
target_compile_features(clipper2_native PRIVATE cxx_std_17)
target_include_directories(clipper2_native PRIVATE "${VENDOR_DIR}/include")
set_target_properties(clipper2_native PROPERTIES PREFIX "")

set(RUBY_EXTENSION_SUFFIX "" CACHE STRING "Ruby-loadable library suffix including the leading dot")
if(RUBY_EXTENSION_SUFFIX)
  set_target_properties(clipper2_native PROPERTIES SUFFIX "${RUBY_EXTENSION_SUFFIX}")
endif()

option(CLIPPER2_BUILD_MEMORY_CHECK "Build the native allocation disposal check" OFF)
if(CLIPPER2_BUILD_MEMORY_CHECK)
  add_executable(clipper2_memory_check memory_check.cpp ${CLIPPER2_SOURCES})
  target_compile_features(clipper2_memory_check PRIVATE cxx_std_17)
  target_include_directories(clipper2_memory_check PRIVATE "${VENDOR_DIR}/include")
endif()
