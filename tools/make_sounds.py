#!/usr/bin/env python3
"""The game's own sound effects: nothing of FIFA 96's. Always the same files (seeded).

  python3 tools/make_sounds.py [out_dir]     # default game/brand/sounds; needs numpy and ffmpeg

kick, pass, bounce: a thud whose pitch drops, plus the slap of the leather.
whistle, long_whistle: a pea whistle, two close tones chopped by the pea.
roar, ooh, crowd: real people, three CC0 recordings (tools/sounds/README.md) laid over each
other at other pitches and distances. Few layers: with many, voices melt into the sound of the
sea. crowd is a loop without a seam, with a supporters' drum and clapping in it.
"""
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

RATE = 22050
AH = [(730, 130, 1.0), (1150, 160, 0.6), (2500, 250, 0.22)]  # formants: Hz, width, strength
SOURCES = Path(__file__).parent / "sounds"
rng = np.random.default_rng(1996)


def seconds(n):
    return np.arange(int(n * RATE)) / RATE


def shaped_noise(n, gain):
    """n samples of noise with the spectrum gain(Hz). It runs round: its end meets its start."""
    spectrum = np.fft.rfft(rng.standard_normal(n)) * gain(np.fft.rfftfreq(n, 1 / RATE))
    out = np.fft.irfft(spectrum, n)
    return out / np.sqrt(np.mean(out ** 2))


def band(lo, hi):
    return lambda f: 1 / np.sqrt(1 + (lo / np.maximum(f, 1)) ** 4) / np.sqrt(1 + (f / hi) ** 4)


def mouth(f, formants):
    return sum(a / (1 + ((f - c) / w) ** 2) for c, w, a in formants) + 0.01


def voice(pitch, formants):
    """One voice holding a vowel; `pitch` is its Hz at every sample."""
    phase = 2 * np.pi * np.cumsum(pitch) / RATE
    out = np.zeros(len(pitch))
    for k in range(1, int(4000 / pitch.mean()) + 1):
        out += mouth(k * pitch.mean(), formants) / k ** 0.6 * np.sin(k * phase + rng.uniform(0, 6.28))
    return out / np.sqrt(np.mean(out ** 2))


def wobble(n, rate):
    """Slow random wander, about -1..1, running round."""
    return shaped_noise(n, lambda f: (f > 0) * (f < rate))


def fade(t, rise, hold, fall):
    """0 to 1 in `rise` s, held, then dying away with time constant `fall`."""
    up = np.clip(t / rise, 0, 1) ** 1.5
    return up * np.where(t < rise + hold, 1, np.exp(-(t - rise - hold) / fall))


def thud(length, start, end, drop, decay, slap, slap_hz, slap_decay):
    t = seconds(length)
    pitch = end + (start - end) * np.exp(-t / drop)
    body = np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * np.exp(-t / decay)
    leather = shaped_noise(len(t), band(*slap_hz)) * np.exp(-t / slap_decay)
    return (body + slap * leather) * np.clip(t / 0.0015, 0, 1)


def whistle(length):
    t = seconds(length)
    n = len(t)
    pea = 0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(38 + 4 * wobble(n, 6)) / RATE)
    blow = np.clip(t / 0.02, 0, 1) * np.clip((length - t) / 0.05, 0, 1)
    bend = 1 - 0.05 * np.exp(-t / 0.02) + 0.012 * (pea - 0.5)
    tone = sum(a * np.sin(2 * np.pi * np.cumsum(hz * bend) / RATE)
               for hz, a in [(3150, 1.0), (3420, 0.6), (6300, 0.08)])
    breath = 0.12 * shaped_noise(n, band(2500, 6000))
    return (tone * (0.35 + 0.65 * pea) + breath) * blow


def recording(name):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", SOURCES / name, "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"],
                         check=True, capture_output=True).stdout
    x = np.frombuffer(raw, "<f4").astype(float)
    return x / np.sqrt(np.mean(x ** 2))


def at_pitch(x, pitch):
    """x played `pitch` times as fast."""
    return np.interp(np.arange(0, len(x) - 1, pitch), np.arange(len(x)), x)


def loop(x, n, start):
    """n samples of x from `start` on, its end run into its beginning over half a second."""
    f = RATE // 2
    ramp = np.sqrt(np.linspace(0, 1, f))
    round_ = x[:-f].copy()  # x itself without a seam, to read past its end
    round_[:f] = x[:f] * ramp + x[-f:] * ramp[::-1]
    piece = np.take(round_, start + np.arange(n + f), mode="wrap")
    out = piece[:n].copy()
    out[:f] = piece[:f] * ramp + piece[n:] * ramp[::-1]
    return out


def filtered(x, gain):
    return np.fft.irfft(np.fft.rfft(x) * gain(np.fft.rfftfreq(len(x), 1 / RATE)), len(x))


def stadium(x, wet):
    """The echo of the stands, running round."""
    t = np.arange(len(x)) / RATE
    echo = rng.standard_normal(len(x)) * np.exp(-t / 0.22) * (t > 0.03) * (t < 1.5)
    echo /= np.sqrt(np.sum(echo ** 2))
    return x + wet * np.fft.irfft(np.fft.rfft(filtered(x, band(200, 2200))) * np.fft.rfft(echo), len(x))


def people(n, layers):
    """The shouting recording once per (pitch, loudness, how muffled in Hz)."""
    shouting = recording("crowd_shouting.ogg")
    out = np.zeros(n)
    for pitch, loud, muffled in layers:
        x = at_pitch(shouting, pitch)
        out += loud * filtered(loop(x, n, rng.integers(len(x))), band(180, muffled))
    return out


def clap(men):
    """`men` clapping together, nearly."""
    t = seconds(0.25)
    out = np.zeros(len(t))
    for _ in range(men):
        late = abs(rng.normal(0, 0.012))
        hz = rng.uniform(900, 1700)
        out += shaped_noise(len(t), band(hz * 0.7, hz * 1.5)) * np.exp(-np.maximum(t - late, 0) / 0.012) * (t > late) * rng.uniform(0.4, 1)
    return out / np.sqrt(men)


def crowd(length):
    n = int(length * RATE)
    out = people(n, [(1.0, 1.0, 5000), (0.88, 0.4, 3000), (1.12, 0.25, 2500)])
    out *= 1 + 0.18 * wobble(n, 0.4)
    drum = thud(0.45, 130, 72, 0.03, 0.12, 0.08, (300, 1200), 0.02)
    beat = 60 / 118
    for start in (4.0, 4.0 + 8 * beat):  # clap, clap, clap-clap-clap, clap-clap-clap-clap
        for b in (0, 1, 2, 2.5, 3, 4, 4.5, 5, 5.5):
            for sound, loud in ((drum, 2.2), (clap(40), 1.0)):
                i = int((start + b * beat) * RATE)
                out[i:i + len(sound)] += loud * sound
    return stadium(out, 0.2)


def roar(length):
    t = seconds(length)
    n = len(t)
    up = fade(t, 0.18, 1.5, 0.75)
    out = people(n, [(1.15, 1.0, 6000), (1.0, 0.6, 5000), (1.3, 0.35, 4000)]) * up
    for _ in range(14):  # a few long "yeah"s on top
        late = rng.exponential(0.12)
        pitch = rng.uniform(170, 330) * (1 + 0.3 * np.clip((t - late) / 0.3, 0, 1) - 0.15 * np.clip((t - 1) / 2, 0, 1))
        out += 0.22 * voice(pitch * (1 + 0.02 * wobble(n, 6)), AH) * fade(np.maximum(t - late, 0), 0.12, rng.uniform(0.6, 1.6), 0.4)
    clapping = recording("applause.ogg")
    out += 0.4 * clapping[5 * RATE:5 * RATE + n] * fade(t, 1.0, 1.4, 0.9)
    return stadium(out, 0.25) * np.clip((length - t) / 0.4, 0, 1)


def ooh(length, men):
    t = seconds(length)
    one = recording("ooh.ogg")
    out = np.zeros(len(t))
    for _ in range(men):
        late = rng.exponential(0.07)
        own = rng.uniform(0.8, 1.7)
        falls = 1.08 - 0.25 * np.clip((t - late) / 1.1, 0, 1)
        where = np.cumsum(own * falls) * (t > late)
        out += np.interp(where, np.arange(len(one)), one, right=0) * fade(np.maximum(t - late, 0), 0.12, 0.5, 0.3) * rng.uniform(0.4, 1)
    out = out / np.sqrt(men) + 0.35 * people(len(t), [(0.95, 1.0, 3000)]) * fade(t, 0.15, 0.4, 0.4)
    return stadium(out, 0.4) * np.clip((length - t) / 0.3, 0, 1)


def save(path, sound, peak=None, rms=None):
    sound = sound - sound.mean()
    if rms:
        sound = np.tanh(sound / np.sqrt(np.mean(sound ** 2)) * rms)
    else:
        sound = sound / np.abs(sound).max() * peak
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((sound * 32767).astype("<i2").tobytes())
    print(f"{path.name}: {len(sound) / RATE:.2f} s, peak {np.abs(sound).max():.2f}, rms {np.sqrt(np.mean(sound ** 2)):.2f}")


def main():
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).parent.parent / "game/brand/sounds"
    out.mkdir(parents=True, exist_ok=True)
    save(out / "kick.wav", thud(0.28, 260, 85, 0.022, 0.055, 0.55, (700, 3200), 0.014), peak=0.9)
    save(out / "pass.wav", thud(0.18, 250, 110, 0.014, 0.030, 0.35, (600, 2400), 0.008), peak=0.7)
    save(out / "bounce.wav", thud(0.22, 190, 118, 0.02, 0.040, 0.10, (350, 1500), 0.010), peak=0.7)
    save(out / "whistle.wav", whistle(0.38), peak=0.5)
    save(out / "long_whistle.wav", whistle(1.25), peak=0.5)
    save(out / "roar.wav", roar(4.2), rms=0.20)
    save(out / "ooh.wav", ooh(1.9, 22), rms=0.17)
    save(out / "crowd.wav", crowd(24), rms=0.10)


if __name__ == "__main__":
    main()
