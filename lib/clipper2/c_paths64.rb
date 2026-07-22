# frozen_string_literal: true

module Clipper2
  module CPaths64
    MAX_ELEMENTS = 100_000_000

    module_function

    def pack(paths)
      non_empty_paths = paths.reject(&:empty?)
      values = [2 + non_empty_paths.sum { |path| 2 + (path.size * 2) }, non_empty_paths.size]
      non_empty_paths.each do |path|
        values << path.size << 0
        values.concat(path.send(:quantized_coords))
      end
      values.pack("q<*")
    end

    def pack_path(path)
      [path.size, 0, *path.send(:quantized_coords)].pack("q<*")
    end

    def unpack(bytes, scale:)
      raise CodecError, "CPaths64 data length must be a multiple of 8" unless (bytes.bytesize % 8).zero?

      decode(bytes.unpack("q<*"), scale: scale)
    end

    def read(pointer, scale:)
      return Paths.new([], scale: scale) if pointer.nil? || pointer.null?

      length = pointer.read_bytes(8).unpack1("q<")
      validate_length(length)
      unpack(pointer.read_bytes(length * 8), scale: scale)
    end

    def memory_pointer(bytes)
      pointer = FFI::MemoryPointer.new(:char, bytes.bytesize)
      pointer.put_bytes(0, bytes)
      pointer
    end

    def decode(values, scale:)
      raise CodecError, "CPaths64 header is missing" if values.length < 2

      total_length, path_count = values.first(2)
      validate_length(total_length)
      unless total_length == values.length && path_count.between?(0, total_length)
        raise CodecError, "invalid CPaths64 header"
      end

      cursor = 2
      paths_coords = Array.new(path_count) do
        vertex_count, reserved = values[cursor, 2]
        unless vertex_count && vertex_count >= 0 && reserved == 0
          raise CodecError, "invalid CPath64 header at element #{cursor}"
        end

        cursor += 2
        coordinate_count = vertex_count * 2
        coords = values[cursor, coordinate_count]
        raise CodecError, "truncated CPath64 coordinates" unless coords&.length == coordinate_count

        cursor += coordinate_count
        coords
      end

      raise CodecError, "trailing CPaths64 data" unless cursor == values.length

      Paths.from_coords(paths_coords, scale: scale)
    end

    def validate_length(length)
      return if length.is_a?(Integer) && length.between?(2, MAX_ELEMENTS)

      raise CodecError, "invalid CPaths64 element count: #{length.inspect}"
    end
    private_class_method :validate_length
  end
end
