"""Placeholder sounds for "Static Between Stations" (Sync Signal and the van
film), synthesised like tools/make_audio.py (whose helpers this reuses): no
samples, no AI.
  audio/music/static_ambient.wav  Sync Signal: cold drone, detuned pads,
                                  a slow carrier pulse (70 BPM, loops)
  audio/music/radio_detuned.wav   the film's van radio: a tune that drifts
                                  off station (loops)
  audio/sfx/*.wav                 the Signal Rewire minigame, the props and
                                  the film's cues (see EFFECTS below); van_*
                                  and steam_hiss: the Static map's arrival;
                                  freq_*, gun_*: the frequency gun
Re-run to rebuild: python3 tools/make_static_audio.py
"""
import math, os, random, sys

sys.path.insert(0, os.path.dirname(__file__))
from make_audio import RATE, ROOT, add, noise, note, sfx, write  # noqa: E402

random.seed(31)


def hiss(buf, start, length, vol, lowpass=0.6, swell=None):
    """Radio static: filtered noise with a slow flutter (`swell` s attack)."""
    n = int(length * RATE)
    last = 0.0
    for i in range(n):
        t = i / RATE
        last = last * lowpass + random.uniform(-1, 1) * (1 - lowpass)
        env = 0.6 + 0.4 * math.sin(2 * math.pi * 3.1 * t) * math.sin(2 * math.pi * 0.37 * t)
        if swell:
            env *= min(1.0, t / swell)
        env *= min(1.0, (length - t) / 0.08)
        k = start + i
        if 0 <= k < len(buf):
            buf[k] += last * vol * env


def static_ambient():
    bpm = 70
    beat = 60 / bpm
    bars = 8
    buf = [0.0] * int(bars * 4 * beat * RATE)
    length = len(buf) / RATE
    add(buf, 0, length, note(33), "sine", 0.22, 0.5, release=0.5, vib=0.002)        # A drone
    add(buf, 0, length, note(33) * 1.004, "tri", 0.10, 0.5, release=0.5)            # beating
    pads = [[57, 60, 64], [55, 58, 62], [53, 57, 60], [52, 55, 59]] * 2              # Am Gm F Em
    for bar, ch in enumerate(pads):
        t0 = bar * 4 * beat
        for n in ch:
            add(buf, int(t0 * RATE), 4 * beat, note(n), "sine", 0.05, 1.0, release=1.0, vib=0.006)
            add(buf, int(t0 * RATE), 4 * beat, note(n) * 1.007, "tri", 0.02, 1.2, release=1.0)
    for k in range(bars * 4):                                    # the carrier pulse
        add(buf, int(k * beat * RATE), 0.09, note(93), "sine", 0.05, 0.002, 0.03)
        if k % 8 == 6:
            add(buf, int((k + 0.5) * beat * RATE), 0.6, note(88), "pulse", 0.02, 0.05, 0.3, vib=0.01)
    hiss(buf, 0, length, 0.035, 0.85)
    return buf


def radio_detuned():
    bpm = 104
    beat = 60 / bpm
    bars = 4
    buf = [0.0] * int(bars * 4 * beat * RATE)
    mel = [72, 74, 76, 79, 76, 74, 72, 69, 71, 72, 74, 72, 71, 67, 69, 71]
    for i, m in enumerate(mel):
        drift = 1.0 + 0.012 * math.sin(i * 0.9)                    # off station
        add(buf, int(i * beat * RATE), beat * 0.85, note(m) * drift, "tri", 0.10, 0.01, 0.35, vib=0.015)
    for bar, r in enumerate([48, 45, 41, 43]):
        add(buf, int(bar * 4 * beat * RATE), 3.8 * beat, note(r - 12), "tri", 0.16, 0.02, 1.2)
    hiss(buf, 0, len(buf) / RATE, 0.10, 0.5)
    for k in range(6):                                           # dropouts
        s = int(random.uniform(0, len(buf) / RATE - 0.2) * RATE)
        for i in range(int(0.08 * RATE)):
            if s + i < len(buf):
                buf[s + i] *= 0.15
    return buf


def effects():
    out = {}
    # Signal Rewire minigame
    b = sfx(0.6)
    for i in range(6):
        add(b, int(i * 0.07 * RATE), 0.06, note(72 + i * 3), "pulse", 0.14, 0.001, 0.03)
    hiss(b, 0, 0.6, 0.08); out["hack_start"] = b
    b = sfx(0.08); add(b, 0, 0.06, note(88), "square", 0.18, 0.001, 0.02); out["wire_click"] = b
    b = sfx(0.25); add(b, 0, 0.22, 95, "square", 0.25, 0.002, 0.1, slide=-0.5); noise(b, 0, 0.1, 0.2, 0.03); out["wire_error"] = b
    b = sfx(0.9)
    for i, n in enumerate([72, 76, 79, 84]):
        add(b, int(i * 0.08 * RATE), 0.6, note(n), "pulse", 0.13, 0.002, 0.3)
    add(b, int(0.32 * RATE), 0.55, note(91), "sine", 0.15, 0.005, 0.25); out["hack_success"] = b
    # The props
    b = sfx(1.2)
    for n in (57, 64, 69, 73):
        add(b, 0, 1.1, note(n), "sine", 0.12, 0.02, 0.6, vib=0.004)
    out["sync_chord"] = b
    b = sfx(0.3); add(b, 0, 0.28, 1800, "saw", 0.12, 0.001, 0.08, slide=-1.8); noise(b, 0, 0.2, 0.3, 0.05); out["laser_hit"] = b
    b = sfx(0.7); add(b, 0, 0.6, note(69), "sine", 0.18, 0.15, 0.3, slide=-0.3, vib=0.05); hiss(b, 0, 0.7, 0.1, 0.4, 0.2); out["echo_spawn"] = b
    b = sfx(0.35); add(b, 0, 0.3, note(81), "tri", 0.2, 0.001, 0.1, slide=-1.5); hiss(b, 0, 0.3, 0.15, 0.2); out["echo_hit"] = b
    b = sfx(0.8); add(b, 0, 0.75, 70, "saw", 0.2, 0.02, 0.4, slide=0.8); noise(b, 0, 0.6, 0.12, 0.3, 0.9); out["gate_open"] = b
    b = sfx(0.6); add(b, 0, 0.5, 55, "sine", 0.6, 0.001, 0.2, slide=-0.6); hiss(b, 0, 0.5, 0.12, 0.7); out["damper"] = b
    b = sfx(1.6)
    noise(b, 0, 0.08, 0.5, 0.03)
    for i, n in enumerate([45, 52, 57, 64, 69]):
        add(b, int((0.1 + i * 0.1) * RATE), 1.2, note(n), "pulse" if i % 2 else "tri", 0.10, 0.01, 0.7)
    out["master_switch"] = b
    b = sfx(0.6)
    for i, n in enumerate([84, 88, 91, 96]):
        add(b, int(i * 0.06 * RATE), 0.35, note(n), "sine", 0.15, 0.002, 0.15)
    out["fragment"] = b
    b = sfx(1.0); hiss(b, 0, 1.0, 0.12, 0.7, 0.2); add(b, int(0.15 * RATE), 0.7, note(62), "tri", 0.12, 0.1, 0.4, vib=0.03); out["voice"] = b
    b = sfx(0.12); add(b, 0, 0.05, note(86), "pulse", 0.12, 0.001); hiss(b, int(0.05 * RATE), 0.06, 0.12, 0.3); out["radio_blip"] = b
    b = sfx(1.4)
    for i in range(3):
        add(b, int(i * 0.12 * RATE), 0.9, note(40 + i), "saw", 0.12, 0.05, 0.5, vib=0.04)
    hiss(b, 0, 1.4, 0.08, 0.5); out["elite_hunter"] = b
    b = sfx(2.0)
    for i, n in enumerate([69, 72, 76, 81]):
        add(b, int(i * 0.14 * RATE), 1.4 - i * 0.14, note(n), "pulse", 0.10, 0.003, 0.6)
        add(b, int(i * 0.14 * RATE), 1.4 - i * 0.14, note(n - 12), "tri", 0.10, 0.003, 0.6)
    out["victory_sting"] = b
    # The film
    b = sfx(0.5); noise(b, 0, 0.3, 0.7, 0.08, 0.6); add(b, 0, 0.3, 60, "sine", 0.7, 0.001, 0.1); out["door_slam"] = b
    b = sfx(1.6)
    for i in range(5):
        noise(b, int(i * 0.09 * RATE), 0.08, 0.3, 0.03, 0.7)
    add(b, int(0.45 * RATE), 1.1, 38, "saw", 0.25, 0.08, release=0.4, slide=0.3, vib=0.08); out["engine_start"] = b
    b = sfx(1.5); hiss(b, 0, 1.5, 0.35, 0.3, 0.3); out["radio_crackle"] = b
    b = sfx(1.2)
    for i in range(16):
        s = int(i * 0.07 * RATE)
        add(b, s, 0.05, random.choice([300, 900, 1700, 2600]), "square", 0.10, 0.001)
        noise(b, s, 0.05, 0.25, 0.02)
    out["radio_glitch"] = b
    b = sfx(2.5); add(b, 0, 2.4, note(93), "sine", 0.25, 0.3, release=0.6, vib=0.003); add(b, 0, 2.4, note(93) * 1.01, "sine", 0.12, 0.4, release=0.6); out["carrier_tone"] = b
    b = sfx(3.0); hiss(b, 0, 3.0, 0.3, 0.95, 1.2); out["static_wind"] = b
    b = sfx(1.4); add(b, 0, 1.2, 45, "saw", 0.25, 0.01, release=0.5, slide=-0.6, vib=0.06); noise(b, int(1.1 * RATE), 0.2, 0.3, 0.05, 0.6); out["engine_stop"] = b
    b = sfx(2.2)
    add(b, 0, 2.0, note(33), "saw", 0.3, 0.002, 1.0)
    add(b, 0, 2.0, note(45), "square", 0.12, 0.002, 0.8)
    add(b, 0, 2.0, note(57), "pulse", 0.08, 0.002, 0.6)
    noise(b, 0, 0.3, 0.5, 0.1, 0.3); out["title_hit"] = b
    out.update(van_effects())
    out.update(film_storm())
    out.update(freq_gun())
    return out


def engine(buf, start, length, rpm_hz, vol, misfire=0.0):
    """A worn diesel: a low saw thumping at the firing rate, a misfire now and then."""
    n = int(length * RATE)
    ph = 0.0
    fire = 0.0
    skip = False
    for i in range(n):
        t = i / RATE
        ph += rpm_hz * 2.0 / RATE
        fire += rpm_hz / RATE
        if fire >= 1.0:
            fire -= 1.0
            skip = random.random() < misfire
        thump = 0.0 if skip else math.exp(-fire * 5.0)
        v = (0.55 * (2 * (ph % 1.0) - 1) + 0.45 * math.sin(2 * math.pi * rpm_hz * 0.5 * t)) * (0.35 + 0.65 * thump)
        env = min(1.0, t / 0.05) * min(1.0, (length - t) / 0.05)
        k = start + i
        if 0 <= k < len(buf):
            buf[k] += v * vol * env


def van_effects():
    """The van in the Static map's arrival (StaticArrival)."""
    out = {}
    # the engine, idling along (loops: whole firing cycles, no fade at the ends)
    b = sfx(2.0)
    n = len(b)
    ph = 0.0
    for i in range(n):
        t = i / RATE
        ph += 44.0 / RATE
        fire = (t * 22.0) % 1.0
        b[i] = (0.5 * (2 * (ph % 1.0) - 1) + 0.5 * math.sin(2 * math.pi * 22.0 * t)) * (0.4 + 0.6 * math.exp(-fire * 5.0)) * 0.32
    hiss(b, 0, 2.0, 0.03, 0.85)
    out["van_engine"] = b
    # coughing: the engine stumbles, misfires, catches, stumbles
    b = sfx(1.6)
    engine(b, 0, 1.6, 20.0, 0.3, misfire=0.45)
    for at in (0.25, 0.7, 1.15):
        noise(b, int(at * RATE), 0.12, 0.55, 0.04, 0.5)
        add(b, int(at * RATE), 0.1, 70, "square", 0.25, 0.001, 0.04, slide=-2.0)
    out["van_sputter"] = b
    # a metal clunk in the engine bay, a rattle after it
    b = sfx(1.0)
    noise(b, 0, 0.25, 0.8, 0.06, 0.4)
    add(b, 0, 0.4, 120, "square", 0.35, 0.001, 0.12, slide=-1.2)
    add(b, 0, 0.6, 233, "tri", 0.2, 0.001, 0.2)
    add(b, 0, 0.6, 337, "tri", 0.14, 0.001, 0.15)
    for i in range(7):
        noise(b, int((0.3 + i * 0.07) * RATE), 0.04, 0.25 * (1 - i / 8), 0.015, 0.2)
    out["van_clunk"] = b
    # the weird one: a belt squealing off key, warbling down into the static
    b = sfx(2.4)
    add(b, 0, 2.2, 1400, "saw", 0.10, 0.02, release=0.5, slide=-0.32, vib=0.08)
    add(b, 0, 2.2, 1430, "sine", 0.14, 0.02, release=0.5, slide=-0.34, vib=0.11)
    add(b, int(0.4 * RATE), 1.8, 92, "square", 0.12, 0.05, release=0.6, slide=0.5, vib=0.2)
    hiss(b, 0, 2.4, 0.12, 0.3, 0.8)
    out["van_groan"] = b
    # dying: the engine winds down and stops, a last knock
    b = sfx(2.6)
    n = int(2.2 * RATE)
    ph = 0.0
    for i in range(n):
        t = i / RATE
        hz = 22.0 * (1 - t / 2.4)
        ph += hz * 2.0 / RATE
        fire = (ph / 2.0) % 1.0
        b[i] += (2 * (ph % 1.0) - 1) * (0.35 + 0.65 * math.exp(-fire * 5.0)) * 0.34 * (1 - t / 2.3)
    noise(b, int(2.2 * RATE), 0.2, 0.5, 0.05, 0.6)
    add(b, int(2.2 * RATE), 0.3, 60, "sine", 0.5, 0.001, 0.1)
    out["van_die"] = b
    # steam out from under the bonnet
    b = sfx(2.0)
    noise(b, 0, 2.0, 0.35, 1.2, 0.15)
    hiss(b, 0, 2.0, 0.12, 0.9, 0.1)
    out["steam_hiss"] = b
    return out


def film_storm():
    """The film's storm (StaticTransition): thunder, rain, the radio's noise
    turned all the way up. Made after the rest, so their sounds don't change."""
    rng = random.Random(77)
    out = {}
    # thunder: a crack, then a long rolling rumble
    b = sfx(4.0)
    last = 0.0
    for i in range(len(b)):
        t = i / RATE
        last = last * 0.985 + rng.uniform(-1, 1) * 0.015
        roll = 0.55 + 0.45 * math.sin(2 * math.pi * 1.3 * t) * math.sin(2 * math.pi * 0.41 * t + 1.0)
        b[i] += last * 9.0 * roll * min(1.0, t / 0.05) * math.exp(-t / 1.6)
    for i in range(int(0.35 * RATE)):
        t = i / RATE
        b[i] += rng.uniform(-1, 1) * 0.9 * math.exp(-t / 0.07)
    add(b, 0, 1.2, 42, "sine", 0.5, 0.002, 0.5, slide=-0.3)
    out["thunder"] = b
    # the radio's noise, flat out: clipped white noise with crackle
    b = sfx(1.4)
    for i in range(len(b)):
        t = i / RATE
        v = rng.uniform(-1, 1) * 2.2
        if rng.random() < 0.002:
            v *= 3
        env = min(1.0, t / 0.01) * min(1.0, (1.4 - t) / 0.15)
        b[i] = max(-1.0, min(1.0, v)) * env
    out["static_burst"] = b
    # rain on the roof and the street: soft noise and drops (loops)
    b = sfx(6.0)
    last = 0.0
    for i in range(len(b)):
        last = last * 0.7 + rng.uniform(-1, 1) * 0.3
        b[i] += last * 0.18
    for _ in range(900):
        at = rng.randrange(len(b) - 200)
        for j in range(160):
            b[at + j] += rng.uniform(-1, 1) * 0.12 * math.exp(-j / 30)
    out["rain_loop"] = b
    return out


def freq_gun():
    """The frequency gun (FreqGun): the shot, the hit, drawing and holstering.
    Made last, so the other sounds don't change."""
    rng = random.Random(91)
    out = {}
    # the shot: a bright wobbling "tzeew" falling fast, with crackle on top
    b = sfx(0.26)
    ph = 0.0
    for i in range(len(b)):
        t = i / RATE
        f = 1500 * math.exp(-t / 0.07) + 220 + 60 * math.sin(2 * math.pi * 55 * t)
        ph += f / RATE
        env = min(1.0, t / 0.003) * math.exp(-t / 0.08)
        b[i] += (1.0 if (ph % 1.0) < 0.5 else -1.0) * 0.32 * env
        if rng.random() < 0.08:
            b[i] += rng.uniform(-1, 1) * 0.5 * env
    add(b, 0, 0.18, 880, "sine", 0.18, 0.002, 0.05, slide=-2.0, vib=0.08)
    out["freq_shot"] = b
    # the hit: a sharp electric snap and a buzzing tail
    b = sfx(0.32)
    for i in range(len(b)):
        t = i / RATE
        buzz = 1.0 if math.sin(2 * math.pi * 120 * t) > 0 else -1.0
        b[i] += rng.uniform(-1, 1) * 0.8 * math.exp(-t / 0.025)
        b[i] += buzz * 0.18 * math.exp(-t / 0.09) * (0.5 + 0.5 * (rng.random() < 0.6))
    add(b, 0, 0.12, 2200, "sine", 0.15, 0.001, 0.03, slide=-3.0)
    out["freq_zap"] = b
    # drawing it: a click and the coil humming up
    b = sfx(0.34)
    noise(b, 0, 0.03, 0.5, 0.01, 0.2)
    add(b, int(0.03 * RATE), 0.3, 140, "saw", 0.16, 0.06, 0.2, slide=2.4, vib=0.03)
    add(b, int(0.03 * RATE), 0.3, 280, "sine", 0.1, 0.06, 0.2, slide=2.4)
    out["gun_draw"] = b
    # holstering: the hum winding down, then a click
    b = sfx(0.3)
    add(b, 0, 0.22, 360, "saw", 0.12, 0.005, 0.1, slide=-2.5)
    noise(b, int(0.22 * RATE), 0.04, 0.5, 0.012, 0.2)
    out["gun_holster"] = b
    return out


def main():
    write(os.path.join(ROOT, "audio/music/static_ambient.wav"), static_ambient())
    write(os.path.join(ROOT, "audio/music/radio_detuned.wav"), radio_detuned())
    for name, b in effects().items():
        write(os.path.join(ROOT, f"audio/sfx/{name}.wav"), b)


if __name__ == "__main__":
    main()
