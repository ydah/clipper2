# frozen_string_literal: true

RSpec.describe Clipper2::Path do
  subject(:square) { described_class[[0, 0], [10, 0], [10, 10], [0, 10]] }

  it "quantizes coordinates at the configured scale and exposes floats" do
    path = described_class[[0.0004, 0.0006], [1.2345, 2.3456]]

    expect(path.to_a).to eq([[0.0, 0.001], [1.235, 2.346]])
    expect(path.scale).to eq(1_000)
  end

  it "computes signed area, orientation, reversal, and bounds" do
    expect(square.area).to eq(100.0)
    expect(square.orientation).to eq(:ccw)
    expect(square.reverse.area).to eq(-100.0)
    expect(square.reverse.orientation).to eq(:cw)
    expect(square.bounds).to eq([0.0, 0.0, 10.0, 10.0])
  end

  it "tests interior, exterior, and boundary points" do
    expect(square.contains?([5, 5])).to be(true)
    expect(square.contains?([0, 5])).to be(true)
    expect(square.contains?([11, 5])).to be(false)
  end

  it "packs restored coordinates as little-endian float32 pairs" do
    expect(square.to_packed.unpack("e*")).to eq(square.to_a.flatten)
  end

  it "is immutable" do
    expect(square).to be_frozen
    expect(square.to_a).to eq([[0.0, 0.0], [10.0, 0.0], [10.0, 10.0], [0.0, 10.0]])
  end

  it "rejects invalid coordinates and int64 overflow" do
    expect { described_class[[Float::NAN, 0]] }.to raise_error(Clipper2::RangeError)
    expect { described_class[[(2**63), 0], scale: 1] }.to raise_error(Clipper2::RangeError)
    expect { described_class[[0, 0, 1]] }.to raise_error(ArgumentError)
  end
end
