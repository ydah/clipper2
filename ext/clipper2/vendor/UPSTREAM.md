# Vendored Clipper2

- Upstream: https://github.com/AngusJohnson/Clipper2
- Version: 2.0.1
- Commit: `f9c5eb6e14a59f6f5d65fbfb3564519a561cf4fd`
- License: Boost Software License 1.0 (see `LICENSE`)

Only `CPP/Clipper2Lib/include/clipper2` and `CPP/Clipper2Lib/src` are vendored. The exported C API
is compiled once by `clipper2_native.cpp`. That translation unit includes `clipper.h` before
`clipper.export.h` because the upstream export header uses Minkowski declarations without including
them itself.
