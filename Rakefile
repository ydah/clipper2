# frozen_string_literal: true

require "bundler/gem_tasks"
require "fileutils"
require "rbconfig"
require "rspec/core/rake_task"
require "rake/clean"

ROOT = File.expand_path(__dir__)
NATIVE_SOURCE = File.join(ROOT, "ext", "clipper2")
NATIVE_BUILD = File.join(ROOT, "tmp", "native")
NATIVE_EXTENSION = "clipper2_native.#{RbConfig::CONFIG.fetch('DLEXT')}"

CLEAN.include(NATIVE_BUILD)
CLEAN.include(File.join(ROOT, "lib", "clipper2", NATIVE_EXTENSION))

namespace :native do
  desc "Build the Clipper2 FFI library with CMake"
  task :build do
    sh "cmake", "-S", NATIVE_SOURCE, "-B", NATIVE_BUILD, "-DCMAKE_BUILD_TYPE=Release",
       "-DRuby_EXECUTABLE=#{RbConfig.ruby}"
    sh "cmake", "--build", NATIVE_BUILD, "--config", "Release"

    candidates = Dir[File.join(NATIVE_BUILD, "**", NATIVE_EXTENSION)]
    raise "CMake did not produce #{NATIVE_EXTENSION}" unless candidates.one?

    FileUtils.cp(candidates.first, File.join(ROOT, "lib", "clipper2", NATIVE_EXTENSION))
  end
end

RSpec::Core::RakeTask.new(:spec) do |task|
  task.pattern = "spec/**/*_spec.rb"
end

task spec: "native:build"

task default: :spec
