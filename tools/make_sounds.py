#!/usr/bin/env python3
"""The game's own sound effects, worked out from scratch with numpy: no recordings, no samples,
nothing of FIFA 96's. Always the same files (seeded).

  python3 tools/make_sounds.py [out_dir]     # default game/brand/sounds

kick, pass, bounce: a thud whose pitch drops, plus the slap of the leather.
whistle, long_whistle: a pea whistle, two close tones chopped by the pea.
roar, ooh, crowd: many made-up voices (a buzz shaped by the mouth: its formants) over the hiss
of a full stand. crowd is a loop without a seam.
"""
import sys
import wave
from pathlib import Path

import numpy as np

RATE = 22050
AH = [(730, 130, 1.0), (1150, 160, 0.6), (2500, 250, 0.22)]  # formants: Hz, width, strength
OH = [(480, 110, 1.0), (850, 130, 0.5), (2400, 250, 0.08)]
OO = [(330, 90, 1.0), (800, 120, 0.35), (2300, 250, 0.04)]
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


def shout(length, voices, formants, contour, envelope, hiss):
    """`voices` people on one vowel, each a little early or late; contour(t): pitch, 1 = his own."""
    t = seconds(length)
    out = np.zeros(len(t))
    for _ in range(voices):
        late = rng.exponential(0.09)
        own = rng.uniform(120, 210) if rng.random() < 0.8 else rng.uniform(220, 330)
        pitch = own * contour(np.maximum(t - late, 0)) * (1 + 0.015 * wobble(len(t), 7))
        lips = [(c * rng.uniform(0.9, 1.12), w, a) for c, w, a in formants]
        out += voice(pitch, lips) * envelope(np.maximum(t - late, 0)) * rng.uniform(0.3, 1)
    out /= np.sqrt(voices)
    stand = shaped_noise(len(t), lambda f: mouth(f, [(c, w * 3, a) for c, w, a in formants]) * band(200, 3500)(f))
    out += hiss * stand * envelope(t)
    return out * np.clip((length - t) / 0.3, 0, 1)


def crowd(length, voices):
    """A full stand between the big moments: the murmur, and people calling out in it."""
    n = int(length * RATE)
    stand = shaped_noise(n, lambda f: mouth(f, [(450, 350, 1.0), (1100, 600, 0.45), (2600, 900, 0.12)]) * band(150, 3500)(f))
    out = stand * (1 + 0.16 * wobble(n, 0.6))
    for _ in range(voices):
        t = seconds(rng.uniform(0.25, 1.1))
        own = rng.uniform(110, 280)
        up = rng.uniform(-0.12, 0.18)
        call = voice(own * (1 + up * t / t[-1]) * (1 + 0.01 * wobble(len(t), 8)), [AH, OH, OO][rng.integers(3)])
        call *= np.abs(np.sin(np.pi * t / t[-1])) ** 0.7 * rng.exponential(0.11)
        np.add.at(out, (rng.integers(n) + np.arange(len(t))) % n, call)  # round the seam
    return out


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
    save(out / "roar.wav", shout(4.2, 90, AH, lambda t: 1 + 0.35 * np.clip(t / 0.35, 0, 1) - 0.12 * np.clip((t - 1.2) / 2, 0, 1),
                                 lambda t: fade(t, 0.22, 1.5, 0.75), 0.8), rms=0.20)
    save(out / "ooh.wav", shout(1.9, 60, OO, lambda t: 1.12 - 0.30 * np.clip((t - 0.25) / 1.1, 0, 1),
                                lambda t: fade(t, 0.16, 0.45, 0.33), 0.35), rms=0.17)
    save(out / "crowd.wav", crowd(16, 260), rms=0.16)


if __name__ == "__main__":
    main()
