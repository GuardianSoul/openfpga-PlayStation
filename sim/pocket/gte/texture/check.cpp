// SPDX-License-Identifier: GPL-2.0-only
// Standalone port test. The reference computes planes directly, without a
// stepped accumulator, a serial multiply or a simulated divider.
#include "Vpsx_vertex_shader.h"
#include <algorithm>
#include <array>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <random>
#include <stdexcept>
#include <string>

using Wide = __int128;
struct Vertex {
    int x, y, phase, z, uv;
};
using Triangle = std::array<Vertex, 3>;
constexpr int scale = SCALE;
constexpr int unit = 8 / scale;
#ifdef PAIRED
constexpr int divider_edges = 4;
#else
constexpr int divider_edges = 8;
#endif
constexpr int short_wait = 11 + divider_edges;
constexpr int long_wait = 16 + divider_edges;

static void check(bool ok, const char *message) {
    if (!ok) throw std::runtime_error(message);
}

static int width(Wide x) {
    int n = 0;
    for (; x > 0; x /= 2)
        ++n;
    return n;
}

static Wide floor_div(Wide a, Wide b) { return a / b - (a % b < 0); }

struct Reference {
    struct Plane {
        Wide gx, gy, origin;
    };
    Plane p[3];
    int ax, ay;

    explicit Reference(const Triangle &t) {
        std::array<Wide, 3> x{}, y{}, q{};
        for (int i = 0; i < 3; ++i) {
            x[i] = 8 * t[i].x + (t[i].phase >> 3);
            y[i] = 8 * t[i].y + (t[i].phase & 7);
            q[i] = Wide(t[(i + 1) % 3].z) * t[(i + 2) % 3].z;
        }
        ax = int(x[0]);
        ay = int(y[0]);
        const Wide dx = x[1] - ax, dy = y[1] - ay, ex = x[2] - ax, ey = y[2] - ay;
        const Wide det = dx * ey - ex * dy;
        check(det != 0, "degenerate test vector");
        const int sign = det < 0 ? -1 : 1;
        auto span = [](auto a) {
            return *std::max_element(a.begin(), a.end()) - *std::min_element(a.begin(), a.end());
        };
        const int bits = std::max(width(det * sign), width(15 * (span(x) + span(y)) - 1)) +
                         width(*std::max_element(q.begin(), q.end()));
        auto scaled = [bits](Wide v) { return floor_div(v * 32768, Wide{1} << std::max(1, bits - 18)); };
        for (int k = 0; k < 3; ++k) {
            auto term = [&](int i) {
                int uv = t[i].uv;
                return q[i] * (k == 0 ? 2 : 2 * (k == 1 ? uv & 255 : uv >> 8) + 1);
            };
            const Wide a = term(0), b = term(1) - a, c = term(2) - a;
            Wide gx = scaled(sign * (b * ey - c * dy));
            Wide gy = scaled(sign * (c * dx - b * ex));
            p[k] = {gx, gy, scaled(a * det * sign) + 16384 + floor_div(-gx - gy, 2)};
        }
    }

    // x and y are absolute scan positions, expressed in eighths.
    int sample(int x, int y) const {
        auto dot = [=](const Plane &a) {
            Wide d = a.origin + a.gx * (x - ax) + a.gy * (y - ay);
            return unsigned(floor_div(d, 32768)) & ((1u << 28) - 1);
        };
        unsigned w = dot(p[0]), u = dot(p[1]), v = dot(p[2]);
        if (w < 256 || w >= (1u << 20) || u >= 256 * w || v >= 256 * w) return -1;
        return int((v / w) * 256 + u / w);
    }
};

struct Test {
    Vpsx_vertex_shader h;
    std::mt19937 jitter{7123};
    std::ofstream native, all;
    int clocks = 0, disabled = 0, stalls = 0, launches = 0, rows = 0, dots = 0;
    int mapped = 0, odd = 0, distinct = 0, common = 0;
    int fastest = 1000, slowest = 0, short_rows = 0, long_rows = 0;

    unsigned state() const {
        return (h.busy << 20) | (h.loaded << 19) | (h.reject << 18) | (h.hold << 17) | (h.use_uv << 16) |
               (h.v << 8) | h.u;
    }
    void tick(bool enable = true) {
        h.ce = enable;
        h.clk = 0;
        h.eval();
        h.clk = 1;
        h.eval();
        ++clocks;
    }
    void cycle() {
        if (jitter() % 13 == 0) {
            unsigned prev = state();
            tick(false);
            ++disabled;
            check(state() == prev, "clock-enable stall");
        }
        tick();
    }
    void cancel(bool reset) {
        unsigned prev = state();
        h.reset = reset;
        h.clear = !reset;
        tick(false);
        if (!reset) {
            check(state() == prev, "clear ignored clock enable");
            tick();
        }
        check(state() == 0, "stale output after flush");
        h.reset = h.clear = 0;
    }
    void submit(const Triangle &t) {
        h.x0 = t[0].x & 4095;
        h.y0 = t[0].y & 4095;
        h.ex1 = (t[1].x - t[0].x) & 8191;
        h.ey1 = (t[1].y - t[0].y) & 8191;
        h.ex2 = (t[2].x - t[0].x) & 8191;
        h.ey2 = (t[2].y - t[0].y) & 8191;
        h.phase0 = t[0].phase;
        h.phase1 = t[1].phase;
        h.phase2 = t[2].phase;
        h.z0 = t[0].z;
        h.z1 = t[1].z;
        h.z2 = t[2].z;
        h.uv0 = t[0].uv;
        h.uv1 = t[1].uv;
        h.uv2 = t[2].uv;
        h.start = 1;
        cycle();
        h.start = 0;
        // A caller may sort the raster edges immediately after issue.
        h.x0 = h.y0 = h.ex1 = h.ey1 = h.ex2 = h.ey2 = 0;
        h.uv0 = h.uv1 = h.uv2 = 0;
    }
    void launch(const Triangle &t, bool reject = false) {
        submit(t);
        int n = 1;
        while (h.busy) {
            check(++n <= 512, "setup timeout");
            cycle();
        }
        check(h.reject == reject && h.loaded != reject && !h.use_uv, "setup result");
        if (reject) return;
        fastest = std::min(fastest, n);
        slowest = std::max(slowest, n);
        ++launches;
        h.phase0 = h.phase1 = h.phase2 = h.z0 = h.z1 = h.z2 = 0;
    }
    void restart(int x, int y) {
        h.first_x = x;
        h.first_y = y;
        h.start_row = 1;
        cycle();
        h.start_row = 0;
        check(h.loaded && h.hold && !h.use_uv, "row flush");
    }
    void row(const Reference &ref, int start, int limit, int y, bool record = true) {
        restart(start, y);
        ++rows;
        int warm = 0;
        while (h.hold) {
            check(++warm <= 32, "warm-up timeout");
            cycle();
        }
        if (warm == short_wait)
            ++short_rows;
        else if (warm == long_wait)
            ++long_rows;
        else
            throw std::runtime_error("unexpected warm-up");
        for (int x = start; x < limit; ++x) {
            int expected = ref.sample(x * unit, y * unit);
            int observed = h.use_uv ? (h.v << 8) | h.u : -1;
            if (!h.loaded || h.hold || observed != expected) {
                std::cerr << "triangle " << launches << " at " << x << "," << y << " got " << observed
                          << " expected " << expected << "\n";
                throw std::runtime_error("texture mismatch");
            }
            ++dots;
            all.write(reinterpret_cast<const char *>(&observed), sizeof observed);
            mapped += observed >= 0;
            if (x % scale == 0 && y % scale == 0) {
                if (record) {
                    ++common;
                    native.write(reinterpret_cast<const char *>(&observed), sizeof observed);
                }
            } else {
                ++odd;
                int neighbor = ref.sample(x / scale * 8, y / scale * 8);
                distinct += observed >= 0 && neighbor >= 0 && observed != neighbor;
            }
            if (jitter() % 11 == 0) {
                auto prev = state();
                cycle();
                check(prev == state(), "step stall");
                ++stalls;
            }
            h.step = 1;
            cycle();
            h.step = 0;
        }
    }

    void first_row() {
        Triangle t{{{0, 0, 0, 64, 0}, {8, 0, 0, 64, 80}, {0, 8, 0, 64, 0}}};
        h.first_x = h.first_y = 2 * scale;
        launch(t);
        for (auto &v : t)
            ++v.x;
        launch(t);
        for (int i = 0; i < 32; ++i) {
            cycle();
            if (!h.hold || h.use_uv) {
                std::cerr << "U before first row = " << +h.u << "\n";
                throw std::runtime_error("unsolicited row");
            }
        }
        Reference ref(t);
        check(ref.sample(16, 16) == 9, "translated triangle control");
        row(ref, 2 * scale, 2 * scale + 1, 2 * scale, false);

        // Strictly interior sample with a positive but unsafe denominator.
        Triangle extreme{{{0, 0, 0, 1, 0}, {1000, 0, 0, 65535, 255}, {0, 500, 0, 65535, 0xff00}}};
        launch(extreme);
        Reference guard(extreme);
        check(guard.sample(998 * 8, 8) == -1, "interior fallback control");
        row(guard, 998 * scale, 998 * scale + 1, scale, false);

        // Independent rational witness. At (64,64) the barycentric weights
        // are (2050,1023,1023)/4096. Multiplying by reciprocal depths in
        // ratio 4:1:2 gives UV (23,46), while affine gives (64,64).
        Triangle slope{{{0, 0, 0, 512, 0}, {256, 0, 0, 2048, 255}, {0, 256, 0, 1024, 0xff00}}};
        launch(slope);
        Reference exact(slope);
        for (int sub = 0; sub < scale; ++sub) {
            int i = 64 * scale + sub;
            check(exact.sample(i * unit, i * unit) == ((46 + sub) << 8) + 23, "perspective witness");
            row(exact, i, i + 1, i, false);
        }
    }
    void run(const char *path) {
        native.exceptions(std::ios::badbit | std::ios::failbit);
        native.open(path, std::ios::binary);
        all.exceptions(std::ios::badbit | std::ios::failbit);
        all.open(std::string(path) + ".all", std::ios::binary);
        h.start = h.start_row = h.step = 0;
        h.first_x = h.first_y = 0;
        cancel(true);
        first_row();
        const Triangle screen{
            {{-31, -15, 39, 911, 0x0000}, {320, 11, 35, 65535, 0x00ff}, {12, 239, 53, 3421, 0xff12}}};
        for (bool reset : {false, true}) {
            submit(screen);
            for (int i = 0; i < 45; ++i)
                cycle();
            check(h.busy, "expected busy");
            cancel(reset);
            launch(screen);
            restart(9, 19);
            for (int i = 0; i < 18; ++i)
                cycle();
            cancel(reset);
        }
        for (int i = 0; i < 6; ++i) {
            Triangle bad = screen;
            if (i < 3) bad[i].z = 0;
            if (i == 3) bad[1].x = bad[0].x + 1024;
            if (i == 4) bad[2].y = bad[0].y - 512;
            if (i == 5) bad[2] = bad[1];
            launch(bad, true);
        }
        // Include points outside the triangle as extrapolation/fallback controls.
        for (int order = 0; order < 2; ++order) {
            Triangle t = screen;
            if (order) std::swap(t[1], t[2]);
            launch(t);
            Reference ref(t);
            for (int y = 0; y < 240 * scale; ++y)
                row(ref, 0, 320 * scale, y);
        }
        Triangle large{{{0, 0, 0, 1, 0}, {1023, 0, 56, 2, 0x00ff}, {0, 511, 7, 3, 0xff00}}};
        for (int i = 0; i < 6; ++i) {
            launch(large);
            Reference ref(large);
            for (int y : {0, 255, 511})
                for (int sub = 0; sub < scale; ++sub)
                    row(ref, 0, scale * 1024, y * scale + sub);
            std::swap(large[i & 1], large[1 + (i & 1)]);
        }
        // Keep stimulus independent of scale and stalls. Supply raw 16-bit
        // depths, without requiring a specific tag table or depth codec.
        std::mt19937 gen(7124);
        for (int i = 0; i < 1024; ++i) {
            auto next = [&](int n) { return int(gen() % n); };
            int x = next(960), y = next(480);
            Triangle t{{{x - 15, y, 0, 0, 0}, {x + 12, y + 31, 0, 0, 0}, {x + 76, y - 11, 0, 0, 0}}};
            for (auto &v : t) {
                v.phase = next(64);
                v.z = next(65535) + 1;
                v.uv = next(65536);
            }
            if (i < 16) t[1].z = 1 << i;
            if (i & 1) std::swap(t[1], t[2]);
            launch(t);
            Reference ref(t);
            restart(0, 0);
            for (int j = 0; j < i % 24; ++j)
                cycle();
            for (int sub = 0; sub < scale; ++sub) {
                row(ref, x * scale, (x + 64) * scale, y * scale + sub);
                if (scale == 2) row(ref, x * scale + 1, (x + 8) * scale, y * scale + sub, false);
            }
        }
        cancel(true);
        native.close();
        all.close();
        check(stalls && disabled && short_rows && long_rows && mapped && mapped < dots, "missing coverage");
        check(common == 237568 && (scale == 1 || (odd && distinct)), "missing sample positions");
        std::cout << "PASS scale=" << scale << " launches=" << launches << " setup=" << fastest << ".."
                  << slowest << " rows=" << rows << " warm" << short_wait << "=" << short_rows
                  << " warm" << long_wait << "=" << long_rows
                  << " dots=" << dots << " mapped=" << mapped << " common=" << common
                  << " subpixels=" << odd << " changed=" << distinct << " CE_stalls=" << disabled
                  << " held=" << stalls << "\n";
    }
};

int main(int argc, char **argv) {
    if (argc != 2) return 2;
    try {
        Test().run(argv[1]);
        return 0;
    } catch (const std::exception &e) {
        std::cerr << e.what() << "\n";
        return 1;
    }
}
