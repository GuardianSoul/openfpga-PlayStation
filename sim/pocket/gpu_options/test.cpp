// SPDX-License-Identifier: GPL-2.0-only
#include "Vhandshake.h"
#include <cstdint>
#include <cstdio>
#include <stdexcept>
#include <vector>

#include <algorithm>
#include <string>
using Word = uint32_t;
using Packet = std::vector<Word>;
constexpr Word xy(int x, int y) { return (x & 65535u) | ((y & 65535u) << 16); }
constexpr Word uv(int u, int v, int page = 0) { return u | (v << 8) | (page << 16); }
static const Packet quad = {0x2d808080,  xy(0, 0),   uv(8, 8),   xy(64, 0),   uv(120, 8, 0x10d),
                            xy(-16, 80), uv(8, 120), xy(80, 80), uv(120, 120)};
#define CHECK(v)                                                                                        \
    do {                                                                                                \
        if (!(v))                                                                                       \
            throw std::runtime_error(std::string("at ") + std::to_string(__LINE__) + " " #v);           \
    } while (0)
static bool projection;
struct Test {
    Vhandshake d;
    int n = 0, next_beat = 0, remaining = 0, stall_count = 0;
    int requests = 0;
    bool wide = false;
    int latency = 5;
    bool expect_timeout = false;
    int extra = 0;
    std::vector<Word> series;
    int count = 0;
    int reads = 0;
    std::vector<int> pixel_addresses;
    Test() {
        d.clk1x = d.clk2x = d.clk2xindex = 0;
        d.bus_write = d.bus_addr = d.bus_datawrite = 0;
        d.vram_busy = d.vram_dout_ready = 0;
        d.ce = 1;
        d.paceon = 0;
        d.notexture = 0;
        d.texturefilter = projection;
        d.reset = 1;
        run(12);
        d.reset = 0;
        run(24);
    }
    void tick() {
        d.clk2x = 0;
        d.clk2xindex = n & 1;
        d.vram_dout_ready = remaining > 0 && n >= next_beat;
        d.vram_busy = remaining > 0;
        d.eval();
        if (d.vram_dout_ready)
            --remaining;
        if (!d.vram_busy && d.vram_rd) {
            ++reads;
            next_beat = n + latency;
            remaining = d.vram_burstcnt ? d.vram_burstcnt : 256;
        }
        if (d.pipeline_req)
            ++requests;
        extra = std::max(extra, int(d.wd_extra));
        CHECK(expect_timeout || !d.wd_sat);
        if (!wide && d.ce && d.pipe_new) {
            Word addr = Word(d.x) << 24 | Word(d.y) << 16;
            // This test viewport fits in 8-bit coordinates. UV has no meaning on bare draws.
            CHECK(d.x < 256 && d.y < 256);
            series.push_back(addr | (d.pipe_texture ? (d.u << 8) | d.v : 0));
        }
        if (d.ce && d.pixel) {
            ++count;
            pixel_addresses.push_back(d.pixel_addr);
        }
        stall_count += d.pipe_stall;
        d.clk1x = !(n & 1);
        d.clk2x = 1;
        d.eval();
        d.clk2x = 0;
        d.eval();
        ++n;
        CHECK((expect_timeout || !d.errorpoly) && !d.errorfifo);
    }
    void run(int clocks) {
        for (int k = 0; k < clocks; k++)
            tick();
    }
    void gp0(Word w, bool gap = true) {
        while (!(n & 1))
            tick();
        d.bus_addr = 0;
        d.bus_datawrite = w;
        d.bus_write = 1;
        tick();
        tick();
        d.bus_write = 0;
        if (gap) {
            tick();
            tick();
        }
    }
    void gp1(Word w) {
        while (n & 1)
            tick();
        d.bus_addr = 4;
        d.bus_datawrite = w;
        d.bus_write = 1;
        tick();
        d.bus_write = 0;
    }
    void submit(const Packet &p, int length = -1) {
        for (int i = 0; i < (length < 0 ? int(p.size()) : length); ++i)
            gp0(p[i]);
    }
    void area() {
        gp0(0xe3000000u | 24u | (28u << 10));
        gp0(0xe4000000u | 39u | (35u << 10));
    }
    bool quiet() const {
        return d.idle && d.fifo_empty && !d.fifo_valid && !d.fifo_wr && !d.pipe_busy && !d.pipe_new &&
               !d.busy && !d.active && !d.cmd_reset;
    }
    void wait() {
        int i = 0;
        for (; i < (wide ? 3000000 : 60000) && !quiet(); ++i)
            tick();
        if (!quiet()) {
            std::printf("timeout after %d clk: state %d idle %d FIFO empty %d valid %d shader %d/%d "
                        "phase %d pc %d hold %d stall %d busy %d\n",
                        i, d.state, d.idle, d.fifo_empty, d.fifo_valid, d.active, d.busy, d.phase, d.pc,
                        d.hold, d.pipe_stall, d.pipe_busy);
            CHECK(false);
        }
        run(32);
    }
};
// GP1(00h) drives soft_reset for two GPU clocks, starting one clock after write.
void reset_test(bool enabled) {
    for (int shift = 0; shift <= 1; shift++) {
        Test t;
        t.d.texturefilter = enabled && projection;
        t.area();
        t.submit(quad, 4);
        t.gp0(quad[4], false);
        t.run(shift * 2);
        t.gp1(0);
        t.run(16);
        CHECK((t.d.status & 0x1ff) == 0);
        std::printf("PASS UV1 GP1(00) setting %d skew %+d CPU clocks status %08x\n", enabled, shift,
                    t.d.status);
    }
    // Adjust the preceding draw's viewport to align queued UV1 with a CPU edge.
    for (int n = 0; n < 12; ++n) {
        Test t;
        t.d.texturefilter = enabled && projection;
        t.gp0(0xe3000000u | 24u | (28u << 10));
        t.gp0(0xe4000000u | (38u + (n % 4)) | ((34u + (n / 4)) << 10));
        auto first = quad;
        first[4] = uv(120, 8, 0x100);
        t.submit(first);
        t.submit(quad, 5);
        const int after = t.n;
        for (int j = 0; j < 20000; ++j) {
            if (t.d.new_uv && t.d.corner == 1)
                break;
            t.tick();
        }
        CHECK(t.d.new_uv && t.d.corner == 1 && t.d.fifo_data == quad[4]);
        if (t.n & 1)
            continue;
        CHECK(t.n - after > 100 && (t.d.mode & 0x1ff) == 0x100);
        int gap = t.n - after;
        t.gp1(0);
        CHECK(t.d.soft_reset && t.d.mode_new);
        t.run(2);
        CHECK(!t.d.soft_reset && !t.d.mode_new);
        CHECK((t.d.mode & 0x1ff) == 0);
        t.run(14);
        CHECK((t.d.status & 0x1ff) == 0);
        std::printf("PASS queued UV1 setting %d gap %d GPU clocks status %08x\n", enabled, gap,
                    t.d.status);
        return;
    }
    CHECK(false);
}
static Packet reversed() {
    Packet b = quad;
    for (int i = 2; i <= 8; i += 2)
        b[i] ^= 0x70;
    return b;
}
static Packet bare() { return {0x28808080, quad[1], quad[3], quad[5], quad[7]}; }
static Packet triangle() {
    Packet b(quad.begin(), quad.begin() + 7);
    b[0] = 0x25808080;
    return b;
}
static Packet shaded() {
    Packet p = {0x3d808080};
    for (int i = 1; i < 9; i += 2) {
        if (i != 1)
            p.push_back(0x818282);
        p.push_back(quad[i]);
        p.push_back(quad[i + 1]);
    }
    return p;
}
static Packet rejected() {
    Packet p = quad;
    p[5] = xy(-16, 60);
    p[7] = xy(80, 60);
    return p;
}
static Packet skewed() {
    Packet p = quad;
    p[8]--;
    return p;
}
Packet single(const Packet &p, bool enabled = true) {
    Test t;
    t.d.texturefilter = enabled && projection;
    t.area();
    t.submit(p);
    t.wait();
    CHECK(!t.series.empty());
    CHECK(t.count == int(t.series.size()));
    return t.series;
}

void queued_test() {
    const std::vector<Packet> jobs = {quad,       reversed(), triangle(), bare(),    shaded(),
                                      rejected(), skewed(),   quad,       reversed()};
    Packet expected;
    for (auto &p : jobs) {
        auto single_job = single(p);
        expected.insert(expected.end(), single_job.begin(), single_job.end());
    }
    Test t;
    t.area();
    for (auto &p : jobs)
        t.submit(p);
    t.wait();
    if (t.series != expected) {
        std::printf("queue discrepancy length %zu expected %zu pixel %d\n", t.series.size(),
                    expected.size(), t.count);
        int mismatch = 0;
        for (size_t n = 0; n < std::min(expected.size(), t.series.size()); ++n)
            if (t.series[n] != expected[n] && mismatch++ < 10)
                std::printf("index %zu expected %08x got %08x\n", n, expected[n], t.series[n]);
        std::printf("mismatches %d\n", mismatch);
        CHECK(false);
    }
    CHECK(t.count == int(expected.size()));
    std::printf("PASS queued %zu packets %zu identical (x,y,u,v) records, %d stalls\n", jobs.size(),
                expected.size(), t.stall_count);
}

void pause_and_modes() {
    const auto affine = single(quad, false), projected = single(quad, true);
    CHECK(affine != projected);
    for (bool enable : {false, true}) {
        Test t;
        t.area();
        t.d.texturefilter = !enable;
        t.submit(quad, 8);
        t.gp0(quad[8], false);
        for (int i = 0; i < 50 && !t.d.new_uv; ++i)
            t.tick();
        CHECK(t.d.new_uv && t.d.corner == 3);
        t.d.texturefilter = enable;
        t.tick();
        int stalls = 0;
        for (int k = 0; k < 20000 && !t.quiet(); ++k) {
            t.d.texturefilter = !(k & 1);
            if (k % 17 == 1 && (t.d.busy || t.d.state == 35)) {
                Word old = t.d.state * 1024 + t.d.pc;
                t.d.ce = 0;
                t.run(4);
                CHECK(t.d.state * 1024 + t.d.pc == old);
                t.d.ce = 1;
                ++stalls;
            }
            t.tick();
        }
        t.wait();
        CHECK(t.series == (enable ? projected : affine));
        CHECK(stalls > 0);
        std::printf("PASS final UV setting %d %d CE pauses %zu records\n", enable, stalls,
                    t.series.size());
    }
}

void setup_abort() {
    auto expected = single(reversed());
    int n = 0;
    for (Word cancel : {0u, 0x01000000u}) {
        for (int prefix = 1; prefix <= 8; ++prefix) {
            Test t;
            t.area();
            t.submit(quad, prefix);
            t.run(20);
            t.gp1(cancel);
            t.run(14);
            t.area();
            t.submit(reversed());
            t.wait();
            CHECK(t.series == expected);
            ++n;
        }
        if (!projection)
            continue;
        // Cancel at each CPU edge that reaches the setup engine. The PC
        // can stay fixed across a multiply or read several words ahead.
        for (int elapsed = 0;; elapsed += 2) {
            Test t;
            t.area();
            t.submit(quad);
            for (int j = 0; j < 5000 && !t.d.busy; ++j)
                t.tick();
            CHECK(t.d.busy);
            if (t.n & 1)
                t.tick();
            t.run(elapsed);
            if (!t.d.busy) {
                CHECK(elapsed >= 898 && elapsed <= 900);
                break;
            }
            CHECK(elapsed < 900);
            t.gp1(cancel);
            t.run(14);
            t.area();
            t.submit(reversed());
            t.wait();
            CHECK(t.series == expected);
            ++n;
        }
    }
    std::printf("PASS %d incomplete/aborted commands followed by clean replacement\n", n);
}

// Neither of these 15-bit direct texture packets should request a palette.
void partial_palette() {
    for (int shift = 0; shift <= 1; ++shift) {
        Test t;
        t.area();
        t.submit(quad, 6);
        t.gp0(quad[6], false);
        t.run(shift * 2);
        t.gp1(0);
        t.run(2);
        CHECK(!t.d.soft_reset && t.reads == 0);
        CHECK(t.d.poly_palette == 0);
        t.run(200);
        CHECK(t.reads == 0);
        std::printf("PASS UV2 GP1(00) skew %+d CPU clocks late palette reads %d\n", shift, t.reads);
    }
}

void pixel_abort() {
    int duplicates = 0, late_pixels = 0, replays = 0, stale_stages = 0, pending_pulses = 0;
    int stages = 0, stalls = 0, pulses = 0;
    for (bool bare_draw : {false, true})
        for (Word cancel : {0u, 0x01000000u}) {
            for (int delay = 0; delay < 11; ++delay) {
                Test t;
                t.area();
                t.submit(bare_draw ? bare() : quad);
                for (int j = 0; j < 10000 && !t.d.pipe_new; ++j)
                    t.tick();
                CHECK(t.d.pipe_new);
                t.run(delay * 2);
                t.gp1(cancel);
                bool pending = t.d.pipe_new;
                bool stage2 = t.d.stage_valid & 4;
                bool saved = t.d.stall_prev && t.d.saved_valid;
                CHECK(t.d.cmd_reset);
                t.run(2);
                CHECK(!t.d.soft_reset);
                int pending_after = t.d.pipe_new;
                int stage_after = t.d.stage_valid;
                int replay_after = t.d.stall_prev && t.d.saved_valid;
                int before = t.count;
                int requests = t.requests;
                t.tick();
                int first_stage = t.d.stage_valid;
                t.wait();
                auto pixels = t.pixel_addresses;
                std::sort(pixels.begin(), pixels.end());
                int uniq = std::unique(pixels.begin(), pixels.end()) - pixels.begin();
                int dup = t.count - uniq;
                if (cancel == 0) {
                    int late = t.count - before;
                    late_pixels += late;
                    replays += replay_after;
                    stale_stages += !!stage_after;
                    pending_pulses += pending_after;
                    CHECK(!stage_after && !pending_after && !replay_after);
                    CHECK(!first_stage && late == 0 && t.requests == requests);
                    if (bare_draw && !pending && stage2 && !saved)
                        ++stages;
                    if (bare_draw && pending && !stage2 && !saved)
                        ++pulses;
                    if (!bare_draw && !pending && !stage2 && saved)
                        ++stalls;
                } else {
                    // Command-buffer reset allows pixels already in flight to drain once.
                    duplicates += dup;
                    CHECK(dup == 0);
                    if (bare_draw && delay == 0) {
                        CHECK(pending);
                        std::printf("PASS first bare GP1(01) at slot 0 writes %d unique %d\n", t.count,
                                    uniq);
                    }
                }
            }
        }
    CHECK(stages > 0 && stalls > 0 && pulses > 0);
    CHECK(duplicates == 0);
    std::printf("PASS 22 GP1(00) phase cases, stale poly %d stage2 %d stall %d late writes %d\n",
                pending_pulses, stale_stages, replays, late_pixels);
    std::printf("PASS isolated GP1(00) cases poly %d stage2 %d stall %d\n", pulses, stages, stalls);
    std::printf("PASS 22 GP1(01) phase cases, duplicate writes %d\n", duplicates);
}

// A direct 15-bit texture is returned on every read. Check the complete
// destination, including pixels beyond the original polygon timeout.
void large_draw() {
    const Packet full = {0x2d000000,   0,           0, 640, uv(255, 0, 0x10c), xy(0, 480), uv(0, 255),
                         xy(640, 480), uv(255, 255)};
    for (int turbo = 0; turbo <= 1; ++turbo) {
        Test t;
        t.wide = true;
        // Stretch reads enough to cross at least one watchdog window.
        t.latency = 32;
        t.d.texturefilter = 0;
        t.d.paceon = !turbo;
        t.gp0(0xe3000000);
        t.gp0(0xe4000000 | 1023 | (511 << 10));
        t.submit(full);
        t.wait();
        std::sort(t.pixel_addresses.begin(), t.pixel_addresses.end());
        std::printf("640x480 Turbo %d GPU clocks %d extensions %d writes %d\n", turbo, t.n, t.extra,
                    t.count);
        CHECK(t.count == 640 * 480);
        for (int i = 0; i < t.count; ++i)
            CHECK(t.pixel_addresses[i] == 2 * ((i / 640) * 1024 + i % 640));
        if (!turbo)
            CHECK(t.extra >= 1);
    }
    std::printf("PASS large draw, all pixel addresses exactly once\n");
}

void timeout_test() {
    constexpr int window = (1 << 20) - 1;
    for (int extensions : {0, 1, 3}) {
        Test t;
        t.expect_timeout = true;
        t.d.texturefilter = 0;
        t.area();
        // Incomplete packet, frozen texture request, or occasional progress.
        t.latency = extensions == 3 ? window - 1024 : 5 * window;
        t.submit(quad, extensions ? 9 : 3);
        for (int i = 0; !t.d.errorpoly && i <= 4 * window + 512; ++i)
            t.tick();
        std::printf("watchdog at %d GPU clocks, extensions %d, reads %d\n", t.n, t.extra, t.reads);
        CHECK(t.d.errorpoly && t.extra == extensions);
        CHECK(std::abs(t.n - window * (extensions + 1)) < 512);
    }
    std::printf("PASS polygon watchdog remains bounded\n");
}

// Partially visible, masked and semi-transparent packets have different
// read requirements. Compare each against its normally paced counterpart.
void clip() {
    int n = 0;
    auto blend = quad;
    blend[0] |= 1u << 25;
    for (int enabled = 0; enabled <= int(projection); ++enabled)
        for (bool mask : {false, true}) {
            for (auto p : {quad, blend, reversed(), triangle(), bare(), shaded(), skewed()}) {
                Test original, fast;
                original.d.paceon = 1;
                for (Test *t : {&original, &fast}) {
                    t->d.texturefilter = enabled;
                    t->area();
                    t->gp0(0xe6000000 | (mask ? 2 : 0));
                    t->submit(p);
                    t->wait();
                }
                CHECK(!original.series.empty() && original.series == fast.series);
                CHECK(original.pixel_addresses == fast.pixel_addresses);
                ++n;
            }
        }
    std::printf("PASS %d Turbo clip cases with matching pixels and UV\n", n);
}

// Queue an indexed draw behind a direct draw. Align the CPU reset with the
// first CLUT pulse, or two GPU clocks later when wrap state can be live.
static void palette_retry(bool enabled, bool wrap, int delay) {
    for (int k = 0; k < 16; k++) {
        Test t;
        t.d.texturefilter = enabled;
        t.gp0(0xe3000000u | 24u | (28u << 10));
        t.gp0(0xe4000000u | (38u + k % 4) | ((34u + k / 4) << 10));
        auto first = quad, indexed = quad;
        first[4] = uv(120, 8, 0x100);
        indexed[2] = uv(8, 8, wrap ? 63 : 1);
        indexed[4] = uv(120, 8, 0x08d);
        t.submit(first);
        t.submit(indexed, 7);
        for (int i = 0; !t.d.poly_palette && i < 20000; i++)
            t.tick();
        CHECK(t.d.poly_palette);
        if (t.n & 1)
            continue;
        CHECK(!t.d.palette_request);
        t.run(delay);
        t.gp1(0);
        CHECK(t.d.soft_reset);
        t.run(2);
        CHECK(!t.d.soft_reset && !t.d.palette_request && !t.d.pal_fetched);
        int before = t.reads;
        t.run(512);
        CHECK(t.reads == before);
        // Either repeat the same 8-bit page, or replace the interrupted
        // 16+240 wrap at X=1008 with a single 4-bit fetch at X=16.
        if (wrap) {
            indexed[2] = uv(8, 8, 1);
            indexed[4] = uv(120, 8, 0x00d);
        }
        t.area();
        for (int attempt = 0; attempt < 2; ++attempt) {
            if (attempt) {
                t.gp1(0x01000000u);
                t.run(16);
                CHECK(!t.d.pal_fetched);
            }
            before = t.reads;
            t.submit(indexed, 7);
            t.run(512);
            CHECK(t.d.pal_fetched && t.d.pal8 == !wrap);
            CHECK(t.reads == before + 1 && t.d.req_x == 16);
            CHECK(t.d.req_words == (wrap ? 16 : 256));
            int pixels = t.count;
            t.gp0(indexed[7]);
            t.gp0(indexed[8]);
            t.wait();
            // A truncated CLUT loses pixels for the fixture's high indices.
            CHECK(t.count == pixels + 128);
        }
        return;
    }
    CHECK(false);
}

// Populate a texture entry in generation 1. Reusing that generation
// requires a complete 256-slot sweep, even if reset interrupts it.
static void rollover(bool enabled, int delay, Word command) {
    Test t;
    t.d.texturefilter = enabled;
    auto packet = quad;
    packet[4] = uv(120, 8, 0x100);
    auto draw = [&]() {
        t.gp0(0xe3000000u | 25u | (28u << 10));
        t.gp0(0xe4000000u | 25u | (28u << 10));
        t.submit(packet);
        t.wait();
    };
    draw();
    CHECK(t.d.generation == 1 && t.reads == 1 && t.count == 1 && t.d.tag_addr > 8);
    for (int i = 0; i < 254; i++) {
        t.gp0(0x01000000u);
        t.run(8);
    }
    CHECK(t.d.generation == 255);
    t.gp0(0x01000000u);
    for (int j = 0; j < 32 && t.d.generation == 255; j++)
        t.tick();
    CHECK(t.d.generation == 1);
    t.run(delay);
    t.gp1(command);
    t.run(330);
    CHECK(t.d.clear_addr == 0);
    int before = t.reads;
    draw();
    CHECK(t.reads == before + 1 && t.count == 2);
}

static void cache_reset(bool enabled) {
    for (bool wrap : {false, true})
        for (int delay : {0, 2})
            palette_retry(enabled, wrap, delay);
    for (Word cmd : {0u, 0x01000000u})
        for (int delay : {0, 127, 252, 280})
            rollover(enabled, delay, cmd);
    std::printf("PASS UV=%d indexed resets, 8 palette reloads and 8 texture tag sweeps\n", enabled);
}

int main(int argc, char **argv) {
    setbuf(stdout, nullptr);
    try {
        CHECK(argc == 2);
        projection = std::string(argv[1]) == "projection";
        CHECK(projection || std::string(argv[1]) == "basic");
        std::printf("MODE %s\n", argv[1]);
        reset_test(false);
        if (projection)
            reset_test(true);
        queued_test();
        setup_abort();
        if (projection)
            pause_and_modes();
        partial_palette();
        pixel_abort();
        cache_reset(false);
        if (projection)
            cache_reset(true);
        clip();
        large_draw();
        timeout_test();
        std::printf("PASS GPU regression\n");
    } catch (const std::exception &e) {
        std::printf("ERROR %s\n", e.what());
        return 1;
    }
}
