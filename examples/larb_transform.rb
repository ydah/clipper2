# frozen_string_literal: true

require "clipper2"
require "larb"

vectors = [
  Larb::Vec2.new(0, 0),
  Larb::Vec2.new(10, 0),
  Larb::Vec2.new(10, 10),
  Larb::Vec2.new(0, 10)
]

path = Clipper2::Path.new(vectors.map(&:to_a))
outline = Clipper2.inflate(path, 1.5, join: :round)
larb_paths = outline.map { |ring| ring.map { |x, y| Larb::Vec2.new(x, y) } }

puts "#{larb_paths.sum(&:length)} transformed outline vertices"
