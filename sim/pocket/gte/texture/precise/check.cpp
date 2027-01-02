// SPDX-License-Identifier: GPL-2.0-only
#include "Vpsx_precise_uv.h"
#include "adaptive.hpp"
#include <fstream>
#include <iostream>
#include <random>
#include <string>
#include <vector>

using namespace fine;
static void check(bool ok, const char *msg) {
    if (!ok) throw std::runtime_error(msg);
}
static Point point(int x, int y, int u, int v, int z, int fx = 0, int fy = 0) {
    return {x, y, u, v, {std::uint16_t(fx), std::uint16_t(fy), std::uint16_t(z)}};
}
struct Test {
    Vpsx_precise_uv h;
    Points input_vertices{};
    unsigned covered = 0, compared = 0, identical = 0, edge_fallback = 0;
    std::mt19937 noise{12371};
    int ticks = 0, pauses = 0, wait = 0, setup = 0, rows = 0, triangles = 0, samples = 0, projected = 0,
        full = 0, shared = 0;
    int shortest = 1000, longest = 0;
    std::uint64_t scales = 0;
    int grid = 1;
    int waits[2]{};
    std::ofstream trace;
    explicit Test(const char *out) : trace(out, std::ios::binary) {
        trace.exceptions(std::ios::badbit | std::ios::failbit);
        h.reset = h.clear = h.start_row = h.start = h.step = h.double_grid = 0;
        h.first_x = h.first_y = 0;
        cancel(true);
    }
    unsigned state() const {
        return (unsigned(h.busy) << 20) | (unsigned(h.loaded) << 19) | (unsigned(h.reject) << 18) |
               (unsigned(h.hold) << 17) | (unsigned(h.use_uv) << 16) | (h.v << 8) | h.u;
    }
    void tick(bool ce) {
        h.ce = ce;
        h.clk = 0;
        h.eval();
        h.clk = 1;
        h.eval();
        h.clk = 0;
        h.eval();
        ++ticks;
    }
    void cycle() {
        if (noise() % 15 == 0) {
            auto prev = state();
            tick(false);
            ++pauses;
            check(prev == state(), "clock-enable stall");
        }
        tick(true);
    }
    void cancel(bool reset) {
        h.reset = reset;
        h.clear = !reset;
        auto prev = state();
        tick(false);
        if (!reset) {
            check(prev == state(), "clear should respect CE");
            tick(true);
        }
        check(state() == 0, "stale after reset");
        h.reset = h.clear = 0;
    }
    void issue(const Points &t, int s) {
        check(!h.busy, "issue while busy");
        input_vertices = t;
        auto input = [](int x, unsigned f) { return (unsigned(x * 256) + (f >> 8)) & 0xfffffu; };
        auto word = [](Point p) { return (p.v << 8) | p.u; };
        grid = s;
        h.double_grid = s == 2;
        h.x0 = input(t[0].x, t[0].full.fx);
        h.y0 = input(t[0].y, t[0].full.fy);
        h.x1 = input(t[1].x, t[1].full.fx);
        h.y1 = input(t[1].y, t[1].full.fy);
        h.x2 = input(t[2].x, t[2].full.fx);
        h.y2 = input(t[2].y, t[2].full.fy);
        h.uv0 = word(t[0]);
        h.uv1 = word(t[1]);
        h.uv2 = word(t[2]);
        h.z0 = t[0].full.z;
        h.z1 = t[1].full.z;
        h.z2 = t[2].full.z;
        h.start = 1;
        cycle();
        h.start = 0;
        check(h.busy && !h.loaded && !h.reject && !h.use_uv, "launch");
    }
    void launch(const Points &t, int s, bool bad = false) {
        issue(t, s);
        int n = 1;
        while (h.busy) {
            check(++n < 540, "setup timeout");
            cycle();
        }
        if (h.reject != bad || h.loaded == bad || h.use_uv) {
            std::cerr << "unexpected setup result, clocks=" << n << " grid=" << grid
                      << " triangle=" << triangles << "\n";
            throw std::runtime_error("reject disagreement");
        }
        if (bad) return;
        // Prove the row state no longer needs the raw input pins.
        h.x0 = h.x1 = h.x2 = h.y0 = h.y1 = h.y2 = h.z0 = h.z1 = h.z2 = h.uv0 = h.uv1 = h.uv2 = 0;
        h.double_grid ^= 1;
        ++triangles;
        setup += n;
        shortest = std::min(shortest, n);
        longest = std::max(longest, n);
        if (triangles % 17 == 1)
            for (int j = 0; j < 36; ++j) {
                cycle();
                check(h.hold && !h.use_uv, "stale row");
            }
    }
    void begin(int x, int y) {
        h.first_x = x;
        h.first_y = y;
        h.start_row = 1;
        cycle();
        h.start_row = 0;
        check(h.loaded && h.hold && !h.use_uv, "row restart");
    }
    // Some rows deliberately run beyond the triangle to exercise stalls.
    // Check unmasked signed planes for samples covered either at Q12.8
    // or by a caller passing the upper bits of its finer positions.
    unsigned fine_only = 0;
    void rational(const Plane &r, int i, int j, int observed) {
        const auto &p = input_vertices;
        auto areas = [&](unsigned kx, unsigned ky, int bias) {
            I64 x[3], y[3];
            for (int a = 0; a < 3; ++a) {
                x[a] = (2 * p[a].x - i) * (1 << kx) + 2 * (p[a].full.fx >> (16 - kx)) + bias;
                y[a] = (2 * p[a].y - j) * (1 << ky) + 2 * (p[a].full.fy >> (16 - ky)) + bias;
            }
            return std::array<I64, 3>{x[1] * y[2] - x[2] * y[1], x[2] * y[0] - x[0] * y[2],
                                      x[0] * y[1] - x[1] * y[0]};
        };
        auto a = areas(8, 8, 0);
        auto inside = [](const auto &e) {
            return (std::min({e[0], e[1], e[2]}) >= 0 || std::max({e[0], e[1], e[2]}) <= 0) &&
                   e[0] + e[1] + e[2] != 0;
        };
        if (!inside(a)) {
            if (!inside(areas(16, 16, 0))) return;
            ++fine_only;
        }
        ++covered;
        auto lane = [&](Plane::Axis t) {
            return floor_div(Wide(t.a) + Wide(t.b) * (i * (1 << (r.kx - 1)) - r.x0) +
                                 Wide(t.c) * (j * (1 << (r.ky - 1)) - r.y0),
                             32768);
        };
        Wide w = lane(r.p[0]), u = lane(r.p[1]), v = lane(r.p[2]);
        bool ok = w >= 256 && w < (1 << 20) && u >= 0 && v >= 0 && u < 256 * w && v < 256 * w;
        check(ok == (observed >= 0), "covered coordinate wrap");
        if (!ok) {
            edge_fallback += w >= 256 && w < (1 << 20);
            return;
        }
        check(observed == (v / w) * 256 + u / w, "wrong unmasked result");
        // At most one texel of division error is allowed at the selected
        // bin centers. This is a separate test from XY quantization.
        a = areas(r.kx, r.ky, 1);
        Wide den = 0, su = 0, sv = 0;
        for (int k = 0; k < 3; ++k) {
            Wide t = Wide(a[k]) * p[(k + 1) % 3].full.z * p[(k + 2) % 3].full.z;
            den += 2 * t;
            su += (2 * p[k].u + 1) * t;
            sv += (2 * p[k].v + 1) * t;
        }
        check(den != 0, "zero rational denominator");
        if (den < 0) {
            den = -den;
            su = -su;
            sv = -sv;
        }
        int du = (observed & 255) - int(floor_div(su, den));
        int dv = (observed >> 8) - int(floor_div(sv, den));
        check(std::abs(du) <= 1 && std::abs(dv) <= 1, "rational error");
        ++compared;
        identical += !du && !dv;
    }
    void row(const Plane &ref, int x0, int x1, int y, std::vector<int> *common = nullptr) {
        check(x0 >= 0 && x1 <= grid * 1024 && y >= 0 && y < grid * 512 && x0 < x1, "bounds");
        begin(x0, y);
        ++rows;
        int n = 0;
        while (h.hold) {
            check(++n < 32, "row timeout");
            cycle();
        }
        constexpr int fast = PAIRED ? 15 : 19;
        check(n == fast || n == fast + 5, "row latency");
        ++waits[n == fast];
        for (int x = x0; x < x1; ++x) {
            UV pos{};
            int wanted = ref.sample(x * (2 / grid), y * (2 / grid), pos) ? (pos.v << 8) + pos.u : -1;
            int observed = h.use_uv ? (h.v << 8) + h.u : -1;
            if (!h.loaded || h.hold || observed != wanted) {
                std::cerr << "triangle=" << triangles << " rows=" << rows << " grid=" << grid << " first=" << x0
                          << " at=" << x << "," << y << " bits=" << ref.kx << "," << ref.ky
                          << " got=" << observed << " expected=" << wanted << "\n";
                throw std::runtime_error("coordinate mismatch");
            }
            rational(ref, x * (2 / grid), y * (2 / grid), observed);
            // Record validity separately. Invalid UV pins are don't-care.
            trace.put(char(h.use_uv));
            trace.put(h.use_uv ? char(h.u) : 0);
            trace.put(h.use_uv ? char(h.v) : 0);
            ++samples;
            projected += observed >= 0;
            if (common && (x % grid) == 0 && (y % grid) == 0) common->push_back(observed);
            if (noise() % 11 == 0) {
                unsigned held = state();
                cycle();
                ++wait;
                check(held == state(), "step stall");
            }
            h.step = 1;
            cycle();
            h.step = 0;
        }
    }
    void exercise(const Points &t, int x, int y, int size) {
        Plane ref(t);
        check(ref.valid, "test vector");
        scales |= std::uint64_t(1) << ((ref.kx - 3) * 6 + ref.ky - 3);
        std::vector<int> native, fine;
        for (int s : {1, 2}) {
            launch(t, s);
            begin(0, 0);
            for (unsigned i = 0, last = noise() % 25; i < last; ++i)
                cycle();
            auto *data = s == 1 ? &native : &fine;
            row(ref, s * x, s * (x + size), s * y, data);
            if (s == 2) {
                row(ref, s * x, s * (x + size), s * y + 1, data);
                row(ref, s * x + 1, s * (x + size), s * y + 1);
            }
        }
        check(native == fine && int(native.size()) == size, "native sample drift");
        shared += size;
    }
    void fractional_limit() {
        // Q12.8 vertices from a review counterexample. At (16,1) the
        // exact barycentric weights are (15,242,256)/513. The integer
        // X span is 32 but the eight-bit difference is only 8179.
        Points p = {point(0, 0, 0, 0, 256, 14 << 8, 0), point(0, 0, 0, 0, 256, 15 << 8, 0),
                    point(32, 2, 0, 0, 256, 1 << 8, 1 << 8)};
        Plane r(p);
        UV q{};
        check(r.valid && r.kx == 8 && r.ky == 8 && r.sample(32, 2, q) && q.u == 0 && q.v == 0,
              "fraction boundary");
        exercise(p, 16, 1, 1);
        // The original integer GP0 limit remains independent of the
        // local precision choice, even when the fixed difference fits.
        p[0].full.fx = 32768;
        p[2].x = 1024;
        launch(p, 2, true);
        std::cout << "PASS actual fractional span 8179 and GP0 upper-limit rejection\n";
    }
    void finer_coverage() {
        // Raw Q12.9 positions (-5,-1),(3,-1),(3,1) cover (0,0) with
        // weights (3,1,4)/8. Their Q12.8 floors exclude that sample.
        Points p = {point(-1, -1, 127, 67, 256, 507 << 7, 511 << 7),
                    point(0, -1, 127, 67, 256, 3 << 7, 511 << 7),
                    point(0, 0, 127, 67, 256, 3 << 7, 1 << 7)};
        Plane ref(p);
        UV q{};
        check(ref.valid && ref.sample(0, 0, q) && q.u == 127 && q.v == 67, "finer uniform UV");
        unsigned before = fine_only;
        for (int s : {1, 2}) {
            launch(p, s);
            row(ref, 0, 1, 0);
        }
        check(fine_only == before + 2, "finer coverage");
        std::cout << "PASS finer coverage at both grids, additional samples=" << fine_only << "\n";
    }
    void controls() {
        fractional_limit();
        Points t = {point(0, 0, 0, 0, 512), point(256, 0, 255, 0, 2048), point(0, 256, 0, 255, 1024)};
        for (int i = 0; i < 55; ++i) {
            issue(t, 1 + i % 2);
            for (int j = 0; j < i; ++j)
                cycle();
            cancel(i & 1);
        }
        for (int i = 0; i < 9; ++i) {
            auto p = t;
            if (i < 3) p[i].full.z = 0;
            if (i == 3) p[1].x = 1024;
            if (i == 4) p[2].y = -512;
            if (i == 5) {
                p[1].x = 511;
                p[2].x = -513;
            }
            if (i == 6) {
                p[1].y = -256;
                p[2].y = 256;
            }
            if (i == 7) p[1] = p[2];
            if (i == 8) {
                p[1].x = 2047;
                p[2].x = -2048;
            }
            launch(p, i % 2 + 1, true);
        }
        Plane ref(t);
        for (int s : {1, 2}) {
            launch(t, s);
            for (int y = 0; y < 256 * s; ++y)
                row(ref, 0, 256 * s, y);
            full += 256 * 256 * s * s;
            cancel(s == 1);
        }
        // Hit every scale pair and both sides of all transitions. Random
        // phases and vertex order include signed deltas and offscreen anchors.
        std::mt19937 rnd(41951);
        auto draw = [&](int n) { return int(rnd() % n); };
        auto a = [&](int x, int y) {
            return point(x, y, draw(256), draw(256), 1 + draw(65535), draw(65536), draw(65536));
        };
        for (int w : {1, 31, 32, 63, 64, 127, 128, 255, 256, 511, 512, 1023}) {
            for (int h : {1, 15, 16, 31, 32, 63, 64, 127, 128, 255, 256, 511}) {
                int x = 1023 - w, y = 511 - h;
                Points p = {a(x, y), a(x + w, y), a(x, y + h)};
                for (int k = 0; k < 6; ++k) {
                    exercise(p, x, y, w + 1);
                    exercise(p, 1023, 511, 1);
                    std::swap(p[k & 1], p[1 + (k & 1)]);
                }
            }
        }
        check(scales == (std::uint64_t(1) << 36) - 1, "scale coverage");
        for (int i = 0; i < 2048; ++i) {
            int x = draw(997), y = draw(491), w = 2 + draw(999), h = 2 + draw(489);
            Points p = {a(x - w / 2, y - h / 2), a(x - w / 2 + w, y - h / 2), a(x - w / 2, y - h / 2 + h)};
            if (i < 16) {
                p[0].full.z = 1 << i;
                p[1].full.z = 65535;
                p[2].full.z = 1;
            }
            std::swap(p[0], p[draw(3)]);
            exercise(p, x, y, std::min(w, 25));
        }
        check(pauses && wait && projected && projected < samples, "coverage");
        std::cout << "PASS 36 scale pairs, 55 interrupted launches, 9 rejections\n";
    }
    void boundaries() {
        for (int s : {1, 2}) {
            // This positive-area triangle collapses at the selected scale.
            Points thin = {point(0, 0, 0, 0, 256), point(0, 0, 255, 0, 256, 256), point(720, 320, 0, 255, 512)};
            check(!Plane(thin).valid, "collapse witness");
            launch(thin, s, true);
            std::uint64_t scales_seen = 0;
            for (int w : {24, 45, 90, 180, 360, 720})
                for (int height : {12, 24, 48, 96, 192, 384})
                    for (int z : {1, 255, 256, 65535}) {
                        Points t = {point(0, 0, 127, 67, z), point(w, 0, 127, 67, z),
                                    point(0, height, 127, 67, z)};
                        Plane r(t);
                        scales_seen |= std::uint64_t(1) << ((r.kx - 3) * 6 + r.ky - 3);
                        launch(t, s);
                        int x = s * w / 4, y = s * height / 4;
                        UV q{};
                        check(r.sample(2 * x / s, 2 * y / s, q) && q.u == 127 && q.v == 67, "uniform plane");
                        row(r, x, x + 3, y);
                        cancel((w + height + z) & 1);
                    }
            check(scales_seen == (std::uint64_t(1) << 36) - 1, "uniform coverage");
            for (int k = 0; k < 6; ++k) {
                // Hit 8191/4095 local units, depth ratio over 500:1, and
                // scissored runs near the farthest vertex in either winding.
                Points limit = {point(0, 0, 255, 255, 127), point(1023, 0, 0, 255, 65535, 65535),
                                point(0, 511, 255, 0, 65535, 0, 65535)};
                if (k & 1) std::swap(limit[1], limit[2]);
                std::swap(limit[0], limit[k / 2]);
                launch(limit, s);
                row(Plane(limit), 1000 * s, 1024 * s, 0);
                row(Plane(limit), 0, s, 511 * s);
            }
            // A negative offscreen anchor and a long, shallow triangle.
            Points clipped = {point(-1022, 1, 0, 127, 255), point(1, -510, 0, 255, 65535),
                              point(1, 1, 255, 0, 1)};
            launch(clipped, s);
            row(Plane(clipped), 0, s, 0);
            for (int j = 1; j <= 31; ++j) {
                Points t = {point(0, 0, 255, 0, 65535), point(720, 320, 0, 255, 65535),
                            point(360, 160, 255, 255, 255, 0, j * 2048)};
                // The first three offsets round down to the diagonal.
                launch(t, s, j < 4);
                if (j >= 4) row(Plane(t), 360 * s, 360 * s + 1, 160 * s);
            }
        }
        check(compared > 100000 && covered > compared && identical > 0, "rational coverage");
        std::cout << "PASS rational covered=" << covered << " mapped=" << compared << " exact=" << identical
                  << " out_of_range=" << edge_fallback << "\n";
    }
    void report() const {
        std::cout << "PASS triangles=" << triangles << " setup=" << shortest << ".." << longest
                  << " total_setup=" << setup << " rows=" << rows << " samples=" << samples
                  << " mapped=" << projected << " common=" << shared << " CE=" << pauses << " held=" << wait
                  << " ticks=" << ticks << "\n";
    }
};
int main(int argc, char **argv) {
    try {
        check(argc == 2, "missing output path");
        Test t(argv[1]);
        t.controls();
        t.boundaries();
        t.finer_coverage();
        t.trace.close();
        check(t.waits[0] && t.waits[1], "missing row sizes");
        t.report();
        return 0;
    } catch (const std::exception &e) {
        std::cerr << e.what() << "\n";
        return 1;
    }
}
