# frozen_string_literal: true

module Clipper2
  module NativeMemory
    MAX_COORD = (2**61) - 1
    MIN_COORD = -MAX_COORD

    module_function

    def paths_pointer(paths)
      return FFI::Pointer::NULL if paths.empty?

      paths.each { |path| validate_native_range(path) }
      pointer_from_bytes(CPaths64.pack(paths))
    end

    def path_pointer(path)
      validate_native_range(path)
      pointer_from_bytes(CPaths64.pack_path(path))
    end

    def int64_pointer(values)
      pointer_from_bytes(values.pack("q<*"))
    end

    def pointer_reference(pointer = FFI::Pointer::NULL)
      reference = FFI::MemoryPointer.new(:pointer)
      reference.write_pointer(pointer)
      reference
    end

    def read_paths(pointer, scale:)
      return Paths.new([], scale: scale) if pointer.null?

      total_length = pointer.read_int64
      raise CodecError, "native CPaths64 header has an invalid length" if total_length < 2

      CPaths64.unpack(pointer.read_bytes(total_length * 8), scale: scale)
    end

    def dispose_pointer(pointer)
      return if pointer.nil? || pointer.null?

      dispose_reference(pointer_reference(pointer))
    end

    def dispose_reference(reference)
      return if reference.nil? || reference.read_pointer.null?

      Native.send(:DisposeArray64, reference)
    end

    def validate_native_range(path)
      path.send(:quantized_coords).each do |coordinate|
        next if coordinate.between?(MIN_COORD, MAX_COORD)

        raise RangeError, "quantized coordinate exceeds Clipper2's supported range"
      end
    end

    def pointer_from_bytes(bytes)
      pointer = FFI::MemoryPointer.new(:int64, bytes.bytesize / 8)
      pointer.put_bytes(0, bytes)
      pointer
    end
    private_class_method :pointer_from_bytes
  end
end
