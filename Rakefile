# frozen_string_literal: true

require "bundler/gem_tasks"
require "fileutils"
require "rbconfig"
require "rubygems/package"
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
       "-DRUBY_EXTENSION_SUFFIX=.#{RbConfig::CONFIG.fetch('DLEXT')}"
    sh "cmake", "--build", NATIVE_BUILD, "--config", "Release"

    candidates = Dir[File.join(NATIVE_BUILD, "**", NATIVE_EXTENSION)]
    raise "CMake did not produce #{NATIVE_EXTENSION}" unless candidates.one?

    FileUtils.cp(candidates.first, File.join(ROOT, "lib", "clipper2", NATIVE_EXTENSION))
  end

  desc "Build a precompiled gem for the current platform"
  task gem: "native:build" do
    native_file = File.join("lib", "clipper2", NATIVE_EXTENSION)
    previous_precompiled = ENV["CLIPPER2_PRECOMPILED"]
    previous_native_file = ENV["CLIPPER2_NATIVE_FILE"]
    ENV["CLIPPER2_PRECOMPILED"] = "1"
    ENV["CLIPPER2_NATIVE_FILE"] = native_file

    specification = Gem::Specification.load(File.join(ROOT, "clipper2.gemspec"))
    built_gem = Gem::Package.build(specification)
    FileUtils.mkdir_p(File.join(ROOT, "pkg"))
    FileUtils.mv(built_gem, File.join(ROOT, "pkg", File.basename(built_gem)), force: true)
  ensure
    ENV["CLIPPER2_PRECOMPILED"] = previous_precompiled
    ENV["CLIPPER2_NATIVE_FILE"] = previous_native_file
  end
end

namespace :bindings do
  desc "Regenerate enum and export metadata from the vendored headers"
  task :generate do
    ruby File.join(NATIVE_SOURCE, "generate_bindings.rb")
  end

  desc "Check that generated binding metadata is current"
  task :check do
    ruby File.join(NATIVE_SOURCE, "generate_bindings.rb"), "--check"
  end
end

RSpec::Core::RakeTask.new(:spec) do |task|
  task.pattern = "spec/**/*_spec.rb"
end

task spec: "native:build"

task default: ["bindings:check", :spec]
