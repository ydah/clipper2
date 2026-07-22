# frozen_string_literal: true

module Clipper2
  class Paths
    include Enumerable

    class << self
      def [](*paths, scale: nil)
        if paths.length == 1 && paths.first.is_a?(Array) && !Path.point_collection?(paths.first)
          paths = paths.first
        end
        new(paths, scale: scale)
      end

      def coerce(value, scale: nil)
        return new([], scale: scale) if value.nil?
        return coerce_paths(value, scale) if value.is_a?(Paths)
        return new([value], scale: scale) if value.is_a?(Path)
        return new([value], scale: scale) if Path.point_collection?(value)

        new(value, scale: scale)
      end

      def from_coords(paths_coords, scale:)
        paths = paths_coords.map { |coords| Path.from_coords(coords, scale: scale) }
        new(paths, scale: scale)
      end

      private

      def coerce_paths(value, scale)
        return value if scale.nil? || scale == value.scale

        raise ScaleError, "cannot use Paths at scale #{value.scale.inspect} with scale #{scale.inspect}"
      end
    end

    attr_reader :scale

    def initialize(paths = [], scale: nil)
      path_specs = normalize_input(paths)
      inferred_scale = infer_scale(path_specs)
      @scale = Quantizer.validate_scale(scale || inferred_scale || Clipper2.default_scale)
      @paths = path_specs.map { |path| coerce_path(path) }.freeze
      freeze
    end

    def each(&block)
      return enum_for(__method__) unless block

      @paths.each(&block)
      self
    end

    def [](index)
      @paths[index]
    end

    def size
      @paths.size
    end
    alias length size

    def empty?
      @paths.empty?
    end

    def area
      sum(&:area)
    end

    def absolute_area
      sum { |path| path.area.abs }
    end

    def bounds
      path_bounds = filter_map(&:bounds)
      return nil if path_bounds.empty?

      [
        path_bounds.map { |bounds| bounds[0] }.min,
        path_bounds.map { |bounds| bounds[1] }.min,
        path_bounds.map { |bounds| bounds[2] }.max,
        path_bounds.map { |bounds| bounds[3] }.max
      ]
    end

    def simplify(epsilon)
      self.class.new(map { |path| path.simplify(epsilon) }, scale: scale)
    end

    def ==(other)
      other.is_a?(self.class) && scale == other.scale && @paths == other.to_a
    end
    alias eql? ==

    def hash
      [self.class, scale, @paths].hash
    end

    def inspect
      "#<#{self.class.name} scale=#{scale.inspect} paths=#{@paths.inspect}>"
    end

    private

    def normalize_input(paths)
      return paths.to_a if paths.is_a?(Paths)
      return [] if paths.respond_to?(:empty?) && paths.empty?
      return [paths] if paths.is_a?(Path) || Path.point_collection?(paths)
      return paths.to_a if paths.respond_to?(:to_a)

      raise ArgumentError, "paths must be Path objects or point collections"
    end

    def infer_scale(paths)
      scales = paths.grep(Path).map(&:scale).uniq
      raise ScaleError, "all paths must use the same scale" if scales.length > 1

      scales.first
    end

    def coerce_path(path)
      return Path.new(path, scale: scale) unless path.is_a?(Path)
      return path if path.scale == scale

      raise ScaleError, "cannot use Path at scale #{path.scale.inspect} with scale #{scale.inspect}"
    end
  end
end
