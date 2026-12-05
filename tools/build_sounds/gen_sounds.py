#!/usr/bin/env python3
"""Genere 4 sons courts PCM WAV pour A A Z GILOUS (Section 5)."""

from __future__ import annotations

import math
import struct
import wave
from pathlib import Path


def write_tone_wav(
    path: Path,
    notes: list[tuple[float, float, float]],
    sample_rate: int = 22050,
) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    frames = bytearray()
    for freq, dur, amp in notes:
        total = int(sample_rate * dur)
        for i in range(total):
            t = i / sample_rate
            env = min(1.0, i / (sample_rate * 0.01)) * max(
                0.0, 1.0 - (i / total) ** 1.6
            )
            sample = math.sin(2 * math.pi * freq * t) * amp * env
            val = max(-32767, min(32767, int(sample * 32767)))
            frames.extend(struct.pack("<h", val))

    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sample_rate)
        wf.writeframes(bytes(frames))


def main() -> None:
    out_dir = (
        Path(__file__).resolve().parents[2]
        / "apps"
        / "gilous_app"
        / "assets"
        / "sounds"
    )
    # Tuile : clic doux court
    write_tone_wav(out_dir / "tile.wav", [(660.0, 0.06, 0.35)])
    # Validation : double note montante
    write_tone_wav(
        out_dir / "valid.wav", [(523.25, 0.08, 0.35), (783.99, 0.14, 0.4)]
    )
    # Penalite : double note descendante grave
    write_tone_wav(
        out_dir / "penalty.wav", [(311.13, 0.11, 0.4), (220.0, 0.18, 0.45)]
    )
    # Victoire : arpege majeur joyeux
    write_tone_wav(
        out_dir / "victory.wav",
        [
            (523.25, 0.09, 0.35),
            (659.25, 0.09, 0.35),
            (783.99, 0.09, 0.38),
            (1046.5, 0.24, 0.42),
        ],
    )
    print("Sons generes dans", out_dir)


if __name__ == "__main__":
    main()
