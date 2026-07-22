# frozen_string_literal: true

module Clipper2
  module Earcut
    class Node
      attr_accessor :index, :x, :y, :previous, :next, :steiner

      def initialize(index, x, y)
        @index = index
        @x = x
        @y = y
        @previous = nil
        @next = nil
        @steiner = false
      end
    end
  end
end
