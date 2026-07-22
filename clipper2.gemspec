# frozen_string_literal: true

require_relative "lib/clipper2/version"

Gem::Specification.new do |spec|
  precompiled = ENV["CLIPPER2_PRECOMPILED"] == "1"
  spec.name = "clipper2"
  spec.version = Clipper2::VERSION
  spec.authors = ["Yudai Takada"]
  spec.email = ["t.yudai92@gmail.com"]

  spec.summary = "Robust polygon clipping and offsetting for Ruby"
  spec.description = "Ruby FFI bindings for Clipper2 with scale-aware polygon value objects."
  spec.homepage = "https://github.com/ydah/clipper2"
  spec.licenses = ["MIT", "BSL-1.0", "ISC"]
  spec.required_ruby_version = ">= 3.2.0"
  spec.metadata["allowed_push_host"] = "https://rubygems.org"
  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "#{spec.homepage}/tree/main"
  spec.metadata["rubygems_mfa_required"] = "true"

  # Uncomment the line below to require MFA for gem pushes.
  # This helps protect your gem from supply chain attacks by ensuring
  # no one can publish a new version without multi-factor authentication.
  # See: https://guides.rubygems.org/mfa-requirement-opt-in/
  # spec.metadata["rubygems_mfa_required"] = "true"

  # Specify which files should be added to the gem when it is released.
  # The `git ls-files -z` loads the files in the RubyGem that have been added into git.
  gemspec = File.basename(__FILE__)
  spec.files = IO.popen(%w[git ls-files -z], chdir: __dir__, err: IO::NULL) do |ls|
    ls.readlines("\x0", chomp: true).reject do |f|
      (f == gemspec) || %w[.ruby-version Rakefile].include?(f) ||
        f.start_with?(*%w[bin/ Gemfile .gitignore .rspec spec/ .github/])
    end
  end
  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]
  if precompiled
    native_file = ENV.fetch("CLIPPER2_NATIVE_FILE")
    raise "precompiled native library is missing: #{native_file}" unless File.file?(File.join(__dir__, native_file))

    spec.files.reject! { |file| file.start_with?("ext/clipper2/") }
    spec.files << native_file
    local_platform = Gem::Platform.local
    spec.platform = if local_platform.os == "darwin"
                      Gem::Platform.new([local_platform.cpu, local_platform.os, nil])
                    else
                      local_platform
                    end
  else
    spec.extensions = ["ext/clipper2/extconf.rb"]
  end

  spec.add_dependency "ffi", ">= 1.17", "< 2"

  # For more information and examples about making a new gem, check out our
  # guide at: https://guides.rubygems.org/make-your-own-gem/
end
