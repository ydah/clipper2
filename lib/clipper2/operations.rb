# frozen_string_literal: true

module Clipper2
  module Operations
    NATIVE_ERRORS = {
      -1 => "Clipper2 could not complete the clipping operation",
      -3 => "Clipper2 rejected the fill rule",
      -4 => "Clipper2 rejected the clip type"
    }.freeze

    module_function

    def boolean(type, subject, clip = nil, subject_open: nil, fill_rule: :non_zero,
                preserve_collinear: true, reverse_solution: false)
      scale = common_scale(subject, clip, subject_open)
      subjects = Paths.coerce(subject, scale: scale)
      clips = Paths.coerce(clip, scale: scale)
      open_subjects = Paths.coerce(subject_open, scale: scale)
      clip_type = enum_value(Generated::CLIP_TYPES, normalize_clip_type(type), "clip type")
      fill = enum_value(Generated::FILL_RULES, fill_rule, "fill rule")

      closed_reference = NativeMemory.pointer_reference
      open_reference = NativeMemory.pointer_reference
      status = Native.send(
        :BooleanOp64,
        clip_type,
        fill,
        NativeMemory.paths_pointer(subjects),
        NativeMemory.paths_pointer(open_subjects),
        NativeMemory.paths_pointer(clips),
        closed_reference,
        open_reference,
        preserve_collinear,
        reverse_solution
      )
      raise_native_error(status) unless status.zero?

      [
        NativeMemory.read_paths(closed_reference.read_pointer, scale: scale),
        NativeMemory.read_paths(open_reference.read_pointer, scale: scale)
      ]
    ensure
      NativeMemory.dispose_reference(closed_reference)
      NativeMemory.dispose_reference(open_reference)
    end

    def inflate(value, delta, join: :round, end_type: :polygon, miter_limit: 2.0,
                arc_tolerance: 0.25, reverse_solution: false)
      paths = Paths.coerce(value, scale: common_scale(value))
      return Paths.new([], scale: paths.scale) if paths.empty?

      scaled_delta = scaled_distance(delta, paths.scale, "delta")
      scaled_tolerance = scaled_distance(arc_tolerance, paths.scale, "arc_tolerance", allow_zero: true)
      miter = positive_float(miter_limit, "miter_limit")
      join_value = enum_value(Generated::JOIN_TYPES, join, "join type")
      end_value = enum_value(Generated::END_TYPES, end_type, "end type")

      pointer = Native.send(
        :InflatePaths64,
        NativeMemory.paths_pointer(paths),
        scaled_delta,
        join_value,
        end_value,
        miter,
        scaled_tolerance,
        reverse_solution
      )
      NativeMemory.read_paths(pointer, scale: paths.scale)
    ensure
      NativeMemory.dispose_pointer(pointer)
    end

    def rect_clip(value, rect, lines: false)
      paths = Paths.coerce(value, scale: common_scale(value))
      return Paths.new([], scale: paths.scale) if paths.empty?

      rectangle = quantize_rectangle(rect, paths.scale)
      rectangle_pointer = NativeMemory.int64_pointer(rectangle)
      function = lines ? :RectClipLines64 : :RectClip64
      pointer = Native.send(function, rectangle_pointer, NativeMemory.paths_pointer(paths))
      NativeMemory.read_paths(pointer, scale: paths.scale)
    ensure
      NativeMemory.dispose_pointer(pointer)
    end

    def minkowski_sum(pattern, path, closed: true)
      minkowski(:MinkowskiSum64, pattern, path, closed: closed)
    end

    def minkowski_difference(pattern, path, closed: true)
      minkowski(:MinkowskiDiff64, pattern, path, closed: closed)
    end

    def minkowski(function, pattern, path, closed:)
      scale = common_scale(pattern, path)
      pattern_path = single_path(pattern, scale, "pattern")
      target_path = single_path(path, scale, "path")
      return Paths.new([], scale: scale) if pattern_path.empty? || target_path.empty?

      pattern_reference = NativeMemory.pointer_reference(NativeMemory.path_pointer(pattern_path))
      path_reference = NativeMemory.pointer_reference(NativeMemory.path_pointer(target_path))
      pointer = Native.send(function, pattern_reference, path_reference, closed)
      NativeMemory.read_paths(pointer, scale: scale)
    ensure
      NativeMemory.dispose_pointer(pointer)
    end
    private_class_method :minkowski

    def single_path(value, scale, name)
      paths = Paths.coerce(value, scale: scale)
      raise ArgumentError, "#{name} must contain exactly one path" unless paths.size == 1

      paths.first
    end
    private_class_method :single_path

    def common_scale(*values)
      scales = []
      values.each { |value| collect_scales(value, scales) }
      scales.uniq!
      raise ScaleError, "all operands must use the same scale" if scales.length > 1

      scales.first || Clipper2.default_scale
    end
    private_class_method :common_scale

    def collect_scales(value, scales)
      case value
      when Path, Paths
        scales << value.scale
      when Array
        value.each { |entry| collect_scales(entry, scales) }
      end
    end
    private_class_method :collect_scales

    def normalize_clip_type(type)
      type.to_sym == :intersect ? :intersection : type
    rescue NoMethodError
      type
    end
    private_class_method :normalize_clip_type

    def enum_value(values, value, name)
      key = value.to_sym
      values.fetch(key)
    rescue NoMethodError, KeyError
      raise ArgumentError, "unknown #{name} #{value.inspect}; expected one of #{values.keys.join(', ')}"
    end
    private_class_method :enum_value

    def scaled_distance(value, scale, name, allow_zero: false)
      numeric = Float(value)
      valid_sign = allow_zero ? numeric >= 0 : !numeric.zero?
      unless numeric.finite? && valid_sign
        raise ArgumentError, "#{name} must be #{allow_zero ? 'non-negative' : 'non-zero'} and finite"
      end

      scaled = numeric * scale
      unless scaled.finite? && scaled.between?(NativeMemory::MIN_COORD, NativeMemory::MAX_COORD)
        raise RangeError, "#{name} exceeds Clipper2's supported coordinate range"
      end
      scaled
    rescue TypeError, ArgumentError => error
      raise error if error.is_a?(Clipper2::RangeError) || error.message.start_with?(name)

      raise ArgumentError, "#{name} must be numeric"
    end
    private_class_method :scaled_distance

    def positive_float(value, name)
      numeric = Float(value)
      raise ArgumentError, "#{name} must be positive and finite" unless numeric.finite? && numeric.positive?

      numeric
    rescue TypeError, ArgumentError
      raise ArgumentError, "#{name} must be positive and finite"
    end
    private_class_method :positive_float

    def quantize_rectangle(rect, scale)
      values = rect.respond_to?(:to_a) ? rect.to_a : []
      raise ArgumentError, "rect must be [min_x, min_y, max_x, max_y]" unless values.length == 4

      rectangle = values.map { |coordinate| Quantizer.quantize(coordinate, scale) }
      rectangle.each do |coordinate|
        unless coordinate.between?(NativeMemory::MIN_COORD, NativeMemory::MAX_COORD)
          raise RangeError, "rect exceeds Clipper2's supported coordinate range"
        end
      end
      unless rectangle[2] > rectangle[0] && rectangle[3] > rectangle[1]
        raise ArgumentError, "rect must have positive width and height"
      end

      rectangle
    end
    private_class_method :quantize_rectangle

    def raise_native_error(status)
      message = NATIVE_ERRORS.fetch(status, "Clipper2 returned an unknown native error")
      raise NativeError.new(message, code: status)
    end
    private_class_method :raise_native_error
  end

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
