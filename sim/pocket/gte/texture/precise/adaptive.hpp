// SPDX-License-Identifier: GPL-2.0-only
// Optional fine positions for a renderer supplying more than 3+3+10 bits.
// The coordinates in each axis share a binary point for one primitive.
// The maximum edge sizes, determinant bound and precision of the three
// accumulators are identical to the native 3-bit-per-axis interpolator.
#ifndef PSX_ADAPTIVE_PHASE_HPP
#define PSX_ADAPTIVE_PHASE_HPP
#include <algorithm>
#include <array>
#include <cstdint>
#include <stdexcept>

namespace fine {
using I64 = std::int64_t;
using Wide = __int128_t;
struct Point {
    int x, y, u, v;
    struct {
        std::uint16_t fx, fy, z;
    } full;
};
struct UV {
    int u, v;
};
using Points = std::array<Point, 3>;
using Word = std::uint64_t;

inline int bits(Word x) { return x ? 64 - __builtin_clzll(x) : 0; }
inline Wide floor_div(Wide a, Wide b) { return a / b - (a % b < 0); }
inline int span(int a, int b, int c) { return std::max({a, b, c}) - std::min({a, b, c}); }
// Choose a binary point by testing all representable differences. This
// oracle does not depend on the RTL's extrema or priority encoder.
inline unsigned precision_for(const Points &v, bool y, int cap) {
    for (int k = cap; k >= 3; --k) {
        auto at = [&](int i) {
            return (y ? v[i].y : v[i].x) * (1 << k) + ((y ? v[i].full.fy : v[i].full.fx) >> (16 - k));
        };
        if (span(at(0), at(1), at(2)) < (y ? 4096 : 8192)) return unsigned(k);
    }
    throw std::runtime_error("span");
}
struct Plane {
    struct Axis {
        I64 a, b, c;
    };
    Axis p[3]{};
    int x0 = 0, y0 = 0;
    unsigned kx = 0, ky = 0;
    bool valid = false;
    explicit Plane(const Points &v) {
        int w = span(v[0].x, v[1].x, v[2].x), h = span(v[0].y, v[1].y, v[2].y);
        if (w >= 1024 || h >= 512) return;
        kx = precision_for(v, false, 8);
        ky = precision_for(v, true, 8);
        I64 x[3], y[3], z[3], q[3];
        for (int i = 0; i < 3; ++i) {
            x[i] = v[i].x * (1 << kx) + (v[i].full.fx >> (16 - kx));
            y[i] = v[i].y * (1 << ky) + (v[i].full.fy >> (16 - ky));
            z[i] = v[i].full.z;
            if (!z[i]) return;
        }
        x0 = x[0];
        y0 = y[0];
        int dx = span(x[0], x[1], x[2]), dy = span(y[0], y[1], y[2]);
        if (dx >= 8192 || dy >= 4096) throw std::runtime_error("coordinate overflow");
        for (int i = 0; i < 3; ++i)
            q[i] = z[(i + 1) % 3] * z[(i + 2) % 3];
        const I64 ex = x[1] - x0, ey = y[1] - y0, fx = x[2] - x0, fy = y[2] - y0;
        I64 det = ex * fy - fx * ey;
        if (!det) return;
        int sign = (det < 0) ? -1 : 1;
        det *= sign;
        if (det >= (I64(1) << 25)) throw std::runtime_error("determinant");
        int size = bits(det | (15 * (dx + dy) - 1)) + bits(std::max({q[0], q[1], q[2]}));
        auto scaled = [&](Wide n) { return I64(floor_div(n * 32768, Wide(1) << std::max(1, size - 18))); };
        for (int k = 0; k < 3; ++k) {
            auto num = [&](int i) -> I64 { return q[i] * (k == 0 ? 2 : (2 * (k == 1 ? v[i].u : v[i].v) + 1)); };
            I64 a = num(0), b = num(1) - a, c = num(2) - a;
            I64 gx = scaled(sign * (b * fy - c * ey)), gy = scaled(sign * (c * ex - b * fx));
            I64 origin = scaled(Wide(a) * det) + 16384 + I64(floor_div(-gx - gy, 2));
            p[k] = {origin, gx, gy};
        }
        valid = true;
    }
    // Row input is in half pixels, even when measuring native scanout.
    bool sample(int i, int j, UV &out) const {
        if (!valid) return false;
        int dx = i * (1 << (kx - 1)) - x0, dy = j * (1 << (ky - 1)) - y0;
        if (dx < -16384 || dx > 16383 || dy < -16384 || dy > 16383) throw std::runtime_error("row delta");
        auto dot = [&](const Axis &a) {
            return unsigned((Word(a.a) + Word(a.b) * Word(dx) + Word(a.c) * Word(dy)) >> 15) & ((1u << 28) - 1);
        };
        unsigned w = dot(p[0]), u = dot(p[1]), v = dot(p[2]);
        if (w < 256 || w >= (1u << 20) || u >= w * 256u || v >= w * 256u) return false;
        out = {int(u / w), int(v / w)};
        return true;
    }
};

} // namespace fine
#endif
