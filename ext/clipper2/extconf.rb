# frozen_string_literal: true

require "mkmf"

vendor = File.expand_path("vendor", __dir__)
headers = File.join(vendor, "include")
sources = File.join(vendor, "src")

abort "Clipper2 vendored headers are missing" unless File.file?(File.join(headers, "clipper2", "clipper.export.h"))

$CPPFLAGS = "-I#{headers.shellescape} #{$CPPFLAGS}"
$VPATH << sources
$srcs = %w[
  clipper2_native.cpp
  clipper.engine.cpp
  clipper.offset.cpp
  clipper.rectclip.cpp
  clipper.triangulation.cpp
]

if /mswin|msvc/ =~ RUBY_PLATFORM
  $CXXFLAGS = "/std:c++17 /EHsc /utf-8 #{$CXXFLAGS}"
else
  $CXXFLAGS = "-std=c++17 #{$CXXFLAGS}"
end

create_makefile("clipper2/clipper2_native")
