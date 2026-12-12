#!/usr/bin/env python3
"""Genere les sons courts et les musiques de 180s pour A à Z GILOUS (Phase 16).
Conforme aux spécifications du cahier des charges (Section 9 bis).
"""

from __future__ import annotations

import math
import struct
import wave
from pathlib import Path


def write_wav(
    path: Path,
    samples: list[float],
    sample_rate: int = 22050,
) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    frames = bytearray()
    for sample in samples:
        val = max(-32767, min(32767, int(sample * 32767)))
        frames.extend(struct.pack("<h", val))

    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sample_rate)
        wf.writeframes(bytes(frames))


def generate_short_tones(out_dir: Path, sample_rate: int = 22050) -> None:
    def make_tone(notes: list[tuple[float, float, float]]) -> list[float]:
        out = []
        for freq, dur, amp in notes:
            total = int(sample_rate * dur)
            for i in range(total):
                t = i / sample_rate
                env = min(1.0, i / (sample_rate * 0.01)) * max(
                    0.0, 1.0 - (i / total) ** 1.6
                )
                out.append(math.sin(2 * math.pi * freq * t) * amp * env)
        return out

    write_wav(out_dir / "opening.wav", make_tone([(220.0, 0.4, 0.3), (330.0, 0.4, 0.35), (440.0, 0.6, 0.4), (659.25, 0.6, 0.45)]), sample_rate)
    write_wav(out_dir / "start_match.wav", make_tone([(300.0, 0.2, 0.3), (450.0, 0.2, 0.35), (600.0, 0.3, 0.4), (900.0, 0.3, 0.45)]), sample_rate)
    write_wav(out_dir / "tile.wav", make_tone([(660.0, 0.15, 0.3)]), sample_rate)
    write_wav(out_dir / "valid.wav", make_tone([(523.25, 0.08, 0.35), (783.99, 0.14, 0.4)]), sample_rate)
    write_wav(out_dir / "penalty.wav", make_tone([(311.13, 0.11, 0.4), (220.0, 0.18, 0.45)]), sample_rate)
    write_wav(out_dir / "victory.wav", make_tone([(523.25, 0.2, 0.35), (659.25, 0.2, 0.35), (783.99, 0.2, 0.38), (1046.5, 0.6, 0.42)]), sample_rate)
    write_wav(out_dir / "defeat.wav", make_tone([(440.0, 0.3, 0.4), (370.0, 0.3, 0.4), (330.0, 0.4, 0.45), (220.0, 0.8, 0.5)]), sample_rate)
    write_wav(out_dir / "tiebreak_sound.wav", make_tone([(400.0, 0.25, 0.4), (415.0, 0.25, 0.4), (400.0, 0.25, 0.4), (550.0, 0.25, 0.45)]), sample_rate)
    
    rank_up = make_tone([(523.25, 0.2, 0.35), (587.33, 0.2, 0.35), (659.25, 0.2, 0.38), (783.99, 0.4, 0.42), (1046.5, 0.8, 0.45)])
    write_wav(out_dir / "rank_up.wav", rank_up, sample_rate)
    write_wav(out_dir / "reward.wav", rank_up, sample_rate)
    write_wav(out_dir / "tick.wav", make_tone([(1000.0, 0.05, 0.2)]), sample_rate)


def generate_long_music(is_tiebreak: bool, sample_rate: int = 6000) -> list[float]:
    duration = 180.0
    total_samples = int(sample_rate * duration)
    samples = [0.0] * total_samples
    base_freq = 146.83 if not is_tiebreak else 164.81
    chords = [[1.0, 1.25, 1.5], [1.0, 1.33, 1.6], [0.89, 1.12, 1.33], [0.75, 1.0, 1.25]]

    for i in range(total_samples):
        t = i / sample_rate
        if t < 90.0:
            tempo_factor, intensity = 1.0, 0.15
        elif t < 150.0:
            progress = (t - 90.0) / 60.0
            tempo_factor, intensity = 1.0 + 0.2 * progress, 0.25 + 0.1 * progress
        else:
            progress = (t - 150.0) / 30.0
            tempo_factor, intensity = 1.2 + 0.4 * progress, 0.35 + 0.2 * progress

        current_chord = chords[int(t / 8.0) % len(chords)]
        val = sum(math.sin(2 * math.pi * base_freq * mult * t) * 0.4 + math.sin(2 * math.pi * (base_freq * mult * 1.5) * t) * 0.2 for mult in current_chord)

        beat_phase = (t * (80.0 / 60.0) * tempo_factor) % 1.0
        if beat_phase < 0.15:
            val += math.sin(2 * math.pi * (60.0 if not is_tiebreak else 80.0) * t) * intensity * (1.0 - (beat_phase / 0.15))

        samples[i] = val * 0.12 * min(1.0, t / 2.0) * max(0.0, 1.0 - (t / duration) ** 2)

    return samples


def main() -> None:
    out_dir = Path(__file__).resolve().parents[2] / "apps" / "gilous_app" / "assets" / "audio"
    print("Génération des sons courts...")
    generate_short_tones(out_dir)
    print("Génération des musiques 180s...")
    write_wav(out_dir / "main_music.wav", generate_long_music(False), sample_rate=6000)
    write_wav(out_dir / "tiebreak_music.wav", generate_long_music(True), sample_rate=6000)
    print("Génération audio terminée dans", out_dir)




if __name__ == "__main__":
    main()
