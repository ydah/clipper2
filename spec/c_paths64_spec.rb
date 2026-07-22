# frozen_string_literal: true

RSpec.describe Clipper2::CPaths64 do
  let(:paths) do
    Clipper2::Paths[
      Clipper2::Path[[0, 0], [1, 0], [1, 1], scale: 10],
      Clipper2::Path[[2, 2], [3, 2], [2, 3], scale: 10]
    ]
  end

  it "packs the documented flat array layout" do
    expect(described_class.pack(paths).unpack("q<*")).to eq(
      [18, 2, 3, 0, 0, 0, 10, 0, 10, 10, 3, 0, 20, 20, 30, 20, 20, 30]
    )
  end

  it "round-trips paths in one pack and unpack pass" do
    expect(described_class.unpack(described_class.pack(paths), scale: 10)).to eq(paths)
  end

  it "round-trips an FFI pointer without per-coordinate reads" do
    bytes = described_class.pack(paths)
    pointer = described_class.memory_pointer(bytes)

    expect(described_class.read(pointer, scale: 10)).to eq(paths)
  end

  it "uses a valid two-element representation for empty paths" do
    bytes = described_class.pack(Clipper2::Paths.new([], scale: 10))

    expect(bytes.unpack("q<*")).to eq([2, 0])
    expect(described_class.unpack(bytes, scale: 10)).to be_empty
  end

  it "rejects malformed native data" do
    expect { described_class.unpack([5, 1, 1, 0].pack("q<*"), scale: 10) }
      .to raise_error(Clipper2::CodecError)
    expect { described_class.unpack([4, 1, 1, 7].pack("q<*"), scale: 10) }
      .to raise_error(Clipper2::CodecError)
    expect { described_class.unpack([described_class::MAX_ELEMENTS + 1, 0].pack("q<*"), scale: 10) }
      .to raise_error(Clipper2::CodecError, /element count/)
  end
end
