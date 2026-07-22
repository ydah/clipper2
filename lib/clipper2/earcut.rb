# frozen_string_literal: true

# This is a dependency-free Ruby port of Mapbox Earcut 2.2.4's core algorithm.
# See licenses/EARCUT-ISC.txt for the upstream copyright and license.
require_relative "earcut/node"
require_relative "earcut/geometry"
require_relative "earcut/ring"
require_relative "earcut/engine"

module Clipper2
  module Earcut
    module_function

    def call(vertices, hole_indices = [])
      Engine.new(vertices, hole_indices).call
    end
  end
end
