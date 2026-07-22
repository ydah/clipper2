# frozen_string_literal: true

RSpec.describe Clipper2::Generated do
  it "contains enum values derived from the pinned C++ headers" do
    expect(described_class::UPSTREAM_VERSION).to eq(Clipper2.native_version)
    expect(described_class::CLIP_TYPES).to include(intersection: 1, union: 2, difference: 3, xor: 4)
    expect(described_class::FILL_RULES).to eq(even_odd: 0, non_zero: 1, positive: 2, negative: 3)
    expect(described_class::JOIN_TYPES).to eq(square: 0, bevel: 1, round: 2, miter: 3)
    expect(described_class::END_TYPES).to eq(polygon: 0, joined: 1, butt: 2, square: 3, round: 4)
  end
end
