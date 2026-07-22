# frozen_string_literal: true

RSpec.describe "path simplification" do
  it "removes collinear vertices without changing polygon area" do
    path = Clipper2::Path[[0, 0], [5, 0], [10, 0], [10, 10], [0, 10]]
    simplified = path.simplify(0)

    expect(simplified.size).to eq(4)
    expect(simplified.area).to eq(path.area)
    expect(simplified.scale).to eq(path.scale)
  end

  it "removes deviations within epsilon while retaining a valid polygon" do
    path = Clipper2::Path[[0, 0], [5, 0.05], [10, 0], [10, 10], [0, 10], scale: 1_000]

    expect(path.simplify(0.1).size).to eq(4)
    expect(path.simplify(0.01).size).to eq(5)
    expect(path.simplify(100).size).to eq(3)
  end

  it "simplifies every path in a collection" do
    first = Clipper2::Path[[0, 0], [1, 0], [2, 0], [2, 2], [0, 2]]
    second = Clipper2::Path[[3, 0], [4, 0], [5, 0], [5, 2], [3, 2]]

    expect(Clipper2::Paths[first, second].simplify(0).map(&:size)).to eq([4, 4])
  end

  it "rejects negative and non-finite tolerances" do
    path = Clipper2::Path[[0, 0], [1, 0], [0, 1]]

    expect { path.simplify(-1) }.to raise_error(ArgumentError)
    expect { path.simplify(Float::INFINITY) }.to raise_error(ArgumentError)
  end
end
