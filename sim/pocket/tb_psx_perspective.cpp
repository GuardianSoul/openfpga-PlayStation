// SPDX-License-Identifier: GPL-2.0-only
// Compare all screen-space tests and UV against independent geometry.
// No vertex, texture or image data is exported from sample replays.
#include "Vpsx_perspective.h"
#include <algorithm>
#include <array>
#include <cmath>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <random>
#include <stdexcept>
using namespace std;
struct Point {
    int x = 0, y = 0, u = 0, v = 0;
};
using Quad = array<Point, 4>;
#define CHECK(p)                                                                                        \
    do {                                                                                                \
        if (!(p))                                                                                       \
            throw runtime_error(string("line ") + to_string(__LINE__) + ": " #p);                       \
    } while (0)
static int area(Point a, Point b, Point c) {
    return (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x);
}
static array<int, 4> depth(const Quad &q) {
    return {area(q[1], q[3], q[2]), area(q[0], q[3], q[2]), area(q[0], q[1], q[3]),
            area(q[0], q[1], q[2])};
}
static bool eligible(const Quad &q) {
    auto [a, b, c, d] = q;
    if (!((a.u == b.u && c.u == d.u && a.v == c.v && b.v == d.v) ||
          (a.v == b.v && c.v == d.v && a.u == c.u && b.u == d.u)))
        return false;
    for (int n : {abs(a.u - d.u), abs(a.v - d.v)})
        if (n < 16 || n > 128)
            return false;
    if (max(abs(a.x + d.x - b.x - c.x), abs(a.y + d.y - b.y - c.y)) < 16)
        return false;
    auto z = depth(q);
    if (z[0] < 0)
        for (int &v : z)
            v = -v;
    int m = *min_element(z.begin(), z.end()), M = *max_element(z.begin(), z.end());
    if (m < 4096 || 4 * M < 5 * m || M > 2 * m)
        return false;
    for (auto p : q)
        for (auto s : q) {
            int x = abs(p.x - s.x), y = abs(p.y - s.y);
            if (x > 1023 || y > 511 || x * x + y * y > 8 * m)
                return false;
        }
    return true;
}
static bool inside(const Quad &q, Point p) {
    int sign = area(q[0], q[1], q[2]) < 0 ? -1 : 1;
    return area(q[0], q[1], p) * sign >= 0 && area(q[1], q[3], p) * sign >= 0 &&
           area(q[3], q[2], p) * sign >= 0 && area(q[2], q[0], p) * sign >= 0;
}
// Reference from exact opposite areas. Use the first triangle's plane
// everywhere, with signed extrapolation across the shared diagonal.
static array<double, 2> reference(const Quad &q, Point p) {
    auto z = depth(q);
    double num = 0, nvm = 0, w = 0;
    for (int i = 0; i < 3; i++) {
        double term = double(area(p, q[(i + 1) % 3], q[(i + 2) % 3])) / z[i];
        num += term * q[i].u;
        nvm += term * q[i].v;
        w += term;
    }
    CHECK(w > 0);
    return {num / w, nvm / w};
}
struct Summary {
    long long packets = 0, setup = 0, checked = 0, ids = 0, started = 0, draws = 0, probes = 0,
              exact = 0, unusable = 0, escaped = 0;
    int peak = 0, max_error = 0;
    array<long long, 1470> by_field{};
    void print(const string &s) {
        cout << "PASS " << s << " packets=" << packets << " started=" << started << " accepted=" << ids
             << " setup=" << setup << " worst_field=" << *max_element(by_field.begin(), by_field.end())
             << " peak=" << peak << " rows=" << draws << " pixels=" << probes << " exact=" << exact
             << " max_error=" << max_error << " outside=" << escaped << " invalid=" << unusable << "\n"
             << flush;
    }
};
struct Test {
    Vpsx_perspective d;
    mt19937 rng{0x42155343};
    bool exercise = false;
    Summary s;
    Test() {
        d.clk = 0;
        d.ce = 1;
        d.reset = 1;
        tick();
        d.reset = 0;
        d.enable = 1;
        CHECK(!d.busy && !d.active);
    }
    void tick() {
        d.clk = 0;
        d.eval();
        d.clk = 1;
        d.eval();
        d.clk = 0;
        d.eval();
    }
    void pause() {
        if (!exercise || rng() % 11)
            return;
        int a = d.active, b = d.busy, h = d.hold, u = d.u, v = d.v;
        d.ce = 0;
        tick();
        d.ce = 1;
        CHECK(d.active == a && d.busy == b && d.hold == h && d.u == u && d.v == v);
    }
    void issue(const Quad &q) {
        d.ce = 1;
        d.clear = 1;
        tick();
        d.clear = 0;
        CHECK(!d.active && !d.hold && !d.busy);
        for (int n = 0; n < 4; n++) {
            auto p = q[n];
            CHECK(p.x >= -2048 && p.x <= 2047 && p.y >= -2048 && p.y <= 2047);
            d.corner = n;
            d.position = (p.x & 4095) | ((p.y & 4095) << 12);
            d.texture_uv = p.u | (p.v << 8);
            d.load_pos = 1;
            pause();
            tick();
            d.load_pos = 0;
            d.load_uv = 1;
            pause();
            tick();
            d.load_uv = 0;
        }
    }
    int wait() {
        int busy = 0;
        while (d.busy) {
            pause();
            tick();
            CHECK(++busy < 2300);
        }
        return busy;
    }
    void row(const Quad &q, int y, int start) {
        d.first_x = start;
        d.first_y = y;
        d.start_row = 1;
        pause();
        tick();
        d.start_row = 0;
        CHECK(d.hold);
        s.draws++;
        int latency = 0;
        while (d.hold) {
            pause();
            tick();
            CHECK(++latency <= 19);
        }
#ifdef PSX_COMPACT_UV
        CHECK(latency == 17);
#else
        CHECK(latency == 19);
#endif
        int last = 0;
        for (auto p : q)
            last = max(last, p.x);
        int lo_u = min(q[0].u, q[3].u), hi_u = max(q[0].u, q[3].u);
        int lo_v = min(q[0].v, q[3].v), hi_v = max(q[0].v, q[3].v);
        for (int x = start; x <= last; x++) {
#ifdef PSX_COMPACT_UV
            // If the texture lookup stalls long enough, the buffered pair
            // may be ready even without the extra cycle.
            if (d.hold) {
                pause();
                tick();
            }
#endif
            CHECK(!d.hold);
            int u = d.u, v = d.v;
            if (exercise && rng() % 5 == 0) {
                int valid = d.use_uv;
                tick();
                CHECK(valid == d.use_uv && d.u == u && d.v == v && !d.hold);
            }
            Point p{x, y};
            if (inside(q, p)) {
                auto [ru, rv] = reference(q, p);
                int e = max(abs(int(floor(ru + 0.5)) - u), abs(int(floor(rv + 0.5)) - v));
                s.probes++;
                s.max_error = max(s.max_error, e);
                s.unusable += !d.use_uv;
                s.escaped += u < lo_u || u > hi_u || v < lo_v || v > hi_v;
                s.exact += !e;
                if ((e > 1 || !d.use_uv) && exercise) {
                    cerr << "at " << x << "," << y << " want " << ru << "," << rv << " got " << u << ","
                         << v << " usable=" << int(d.use_uv) << "\n";
                    for (auto a : q)
                        cerr << a.x << "," << a.y << "," << a.u << "," << a.v << " ";
                    cerr << "\n";
                }
                CHECK(d.use_uv && e <= 1);
            }
            d.step = 1;
            pause();
            tick();
            d.step = 0;
        }
    }
    void process(Quad q, int want, int field, bool extra = false) {
        bool ok = eligible(q);
        CHECK(want == int(ok));
        issue(q);
        ++s.packets;
        int cycles = wait();
        s.setup += cycles;
        s.started += bool(cycles);
        s.peak = max(s.peak, cycles);
        if (field)
            s.by_field.at(field - 6801) += cycles;
        if (bool(d.active) != ok && exercise) {
            cerr << "expected " << ok << " after " << cycles << "\n";
            for (auto a : q)
                cerr << a.x << "," << a.y << "," << a.u << "," << a.v << " ";
            cerr << "\n";
        }
        CHECK(bool(d.active) == ok);
        if (!ok)
            return;
        ++s.ids;
        int x0 = q[0].x, x1 = x0, y0 = q[0].y, y1 = y0;
        for (auto v : q) {
            x0 = min(x0, v.x);
            x1 = max(x1, v.x);
            y0 = min(y0, v.y);
            y1 = max(y1, v.y);
        }
        // Evaluate at a reproducible legal translation. The selection
        // decision above used the raw submitted coordinates.
        int w = x1 - x0, h = y1 - y0;
        int dx = int(rng() % (1024 - w)) - x0, dy = int(rng() % (512 - h)) - y0;
        for (auto &v : q) {
            v.x += dx;
            v.y += dy;
        }
        x0 += dx;
        y0 += dy;
        issue(q);
        CHECK(wait() == cycles && d.active);
        array<int, 6> sample{0, h, h / 4, h / 2, 3 * h / 4, int(rng() % (h + 1))};
        for (int offset : sample)
            row(q, y0 + offset, x0);
        if (extra) {
            row(q, y0 + h / 2, x0 + w / 2);
            for (int j = 1; j < h; ++j)
                row(q, y0 + j, x0);
        }
    }
    // Exercise every enabled edge of the overlapped instruction stream,
    // including scratch collisions, multi-cycle operations and ACCEPT.
    void interrupt_setup() {
        s = Summary{};
        Quad q = {Point{80, 0, 10, 12}, Point{240, 0, 106, 12}, Point{0, 240, 10, 108},
                  Point{320, 240, 106, 108}};
        Quad next = q;
        for (auto &p : next)
            p.u = 255 - p.u;
        constexpr int cycles = 899;
        for (int i = 0; i <= cycles; ++i) {
            issue(q);
            for (int j = 0; j < i; ++j)
                tick();
            CHECK(d.busy == (i < cycles) && d.active == (i == cycles));
            d.ce = 0;
            tick();
            CHECK(d.busy == (i < cycles) && d.active == (i == cycles));
            issue(next); // clear on the first re-enabled edge
            CHECK(wait() == cycles && d.active);
            row(next, 120, 160);
        }
        // The right edge at y=120 is x=280. Probe x=160..280 inclusive.
        CHECK(!s.escaped && !s.unusable && s.draws == cycles + 1);
        CHECK(s.probes == 121 * (cycles + 1));
        cout << "PASS setup clear and restart at " << cycles + 1 << " offsets, " << s.probes
             << " pixels\n";
    }
    void synthetic() {
        exercise = true;
        Quad q = {Point{80, 0, 10, 12}, Point{240, 0, 106, 12}, Point{0, 240, 10, 108},
                  Point{320, 240, 106, 108}};
        d.enable = 0;
        issue(q);
        CHECK(!d.active && !d.busy);
        d.enable = 1;
        issue(q);
        CHECK(d.busy);
        for (int i = 0; i < 605; i++)
            tick();
        d.ce = 0;
        d.reset = 1;
        tick();
        CHECK(!d.busy && !d.hold && !d.active);
        d.reset = 0;
        d.ce = 1;
        process(q, 1, 0, true);
        // Slanted or mirrored UV axes, ratio bounds and near misses.
        for (int i = 0; i < 1200; ++i) {
            Quad t = q;
            int w = 50 + int(rng() % 270), h = 30 + int(rng() % 335), a = int(rng() % 112),
                b = int(rng() % 112);
            t[0].x = a;
            t[1].x = w - b;
            t[2].y = h;
            t[3].y = h + int(rng() % 50);
            t[3].x = w;
            int du = (i % 11 == 0) ? 128 : int(rng() % 151);
            int dv = (i % 17 == 0) ? 16 : 16 + int(rng() % 113);
            for (auto &p : t) {
                p.u = p.u == 10 ? 0 : du;
                p.v = p.v == 12 ? 0 : dv;
                if (i & 1)
                    swap(p.u, p.v);
                if (i & 2)
                    p.u = 255 - p.u;
                if (i & 4)
                    p.v = 255 - p.v;
                if (i & 8)
                    p.x = -p.x;
                if (i & 16)
                    p.y = -p.y;
                if (i & 32)
                    swap(p.x, p.y);
            }
            if (i % 29 == 0)
                t[1].v ^= 1;
            if (i % 37 == 0)
                t[2].x = 1032;
            process(t, eligible(t), 0);
        }
        // Extreme coordinates, no bounds assumptions before the early gate.
        for (int i = 0; i < 512; i++) {
            Quad t = q;
            for (auto &p : t) {
                p.x = int(rng() % 4096) - 2048;
                p.y = int(rng() % 4096) - 2048;
            }
            process(t, eligible(t), 0);
        }
        s.print("synthetic");
        CHECK(s.ids > 35 && !s.escaped && !s.unusable);
        exercise = false;
    }
    void run(const string &path) {
        s = Summary{};
        ifstream f(path);
        CHECK(f.good());
        int want, frame;
        while (f >> want >> frame) {
            Quad q;
            for (auto &p : q)
                CHECK(f >> p.x >> p.y >> p.u >> p.v);
            process(q, want, frame);
        }
        CHECK(f.eof() && s.packets > 0);
        s.print(filesystem::path(path).stem().string());
        CHECK(!s.escaped && !s.unusable);
    }
};
int main(int argc, char **argv) try {
    Verilated::commandArgs(argc, argv);
    Test test;
    test.synthetic();
    test.interrupt_setup();
    for (int i = 1; i < argc; i++)
        test.run(argv[i]);
    return 0;
} catch (const exception &e) {
    cerr << "FAILED " << e.what() << "\n";
    return 1;
}
