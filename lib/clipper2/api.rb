# frozen_string_literal: true

module Clipper2
  class << self
    def boolean(type, subject, clip = nil, **options)
      Operations.boolean(type, subject, clip, **options)
    end

    def union(subject, clip = nil, **options)
      boolean(:union, subject, clip, **options).first
    end

    def intersect(subject, clip, **options)
      boolean(:intersection, subject, clip, **options).first
    end

    def difference(subject, clip, **options)
      boolean(:difference, subject, clip, **options).first
    end

    def xor(subject, clip, **options)
      boolean(:xor, subject, clip, **options).first
    end

    def inflate(paths, delta, **options)
      Operations.inflate(paths, delta, **options)
    end

    def rect_clip(paths, rect)
      Operations.rect_clip(paths, rect)
    end

    def rect_clip_lines(paths, rect)
      Operations.rect_clip(paths, rect, lines: true)
    end

    def minkowski_sum(pattern, path, **options)
      Operations.minkowski_sum(pattern, path, **options)
    end

    def minkowski_difference(pattern, path, **options)
      Operations.minkowski_difference(pattern, path, **options)
    end
  end
end
