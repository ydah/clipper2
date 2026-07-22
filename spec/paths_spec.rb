# frozen_string_literal: true

RSpec.describe Clipper2::Paths do
  let(:small) { Clipper2::Path[[0, 0], [1, 0], [1, 1], [0, 1], scale: 10] }
  let(:large) { Clipper2::Path[[2, 2], [4, 2], [4, 4], [2, 4], scale: 10] }

  it "constructs path collections with a shared scale" do
    paths = described_class[small, large]

    expect(paths.scale).to eq(10)
    expect(paths.size).to eq(2)
    expect(paths.area).to eq(5.0)
    expect(paths.bounds).to eq([0.0, 0.0, 4.0, 4.0])
  end

  it "coerces raw point and path arrays" do
    one = described_class.coerce([[0, 0], [1, 0], [0, 1]], scale: 100)
    two = described_class.coerce([[[0, 0], [1, 0], [0, 1]], [[2, 2], [3, 2], [2, 3]]], scale: 100)

    expect(one.size).to eq(1)
    expect(two.size).to eq(2)
    expect(two.scale).to eq(100)
  end

  it "rejects mixed scales instead of silently requantizing" do
    other_scale = Clipper2::Path[[0, 0], [1, 0], [0, 1], scale: 100]

    expect { described_class[small, other_scale] }.to raise_error(Clipper2::ScaleError)
    expect { described_class.coerce(described_class[small], scale: 100) }.to raise_error(Clipper2::ScaleError)
  end

  it "represents empty input without errors" do
    expect(described_class[].to_a).to eq([])
    expect(described_class[].bounds).to be_nil
    expect(described_class[].area).to eq(0)
  end
end
