# frozen_string_literal: true

require "clipper2"

left = Clipper2::Path[[0, 0], [100, 0], [100, 100], [0, 100]]
right = Clipper2::Path[[50, -20], [120, -20], [120, 80], [50, 80]]

500.times do
  union = Clipper2.union(left, right)
  Clipper2.intersect(left, right)
  Clipper2.difference(left, right)
  Clipper2.inflate(union, 2.5)
  Clipper2.rect_clip(union, [0, 0, 100, 100])
end

GC.start
