# frozen_string_literal: true

require_relative "clipper2/version"
require_relative "clipper2/generated"
require_relative "clipper2/native"
require_relative "clipper2/errors"
require_relative "clipper2/quantizer"
require_relative "clipper2/path"
require_relative "clipper2/paths"
require_relative "clipper2/c_paths64"
require_relative "clipper2/native_memory"
require_relative "clipper2/operations"
require_relative "clipper2/api"
require_relative "clipper2/path_simplifier"
require_relative "clipper2/earcut"
require_relative "clipper2/triangulation"

module Clipper2
  DEFAULT_SCALE = 1_000

  class << self
    attr_reader :default_scale

    def default_scale=(scale)
      @default_scale = Quantizer.validate_scale(scale)
    end
  end

  self.default_scale = DEFAULT_SCALE

  def self.native_version
    Native.version
  end
end
